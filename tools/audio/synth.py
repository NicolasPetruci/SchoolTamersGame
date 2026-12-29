"""Sintetizador minimo (so a biblioteca padrao) das musicas e efeitos provisorios.

Tudo e deterministico: nenhuma fonte de acaso sem semente fixa, para gerar os
mesmos arquivos sempre. Usado por songs.py, sounds.py e build_audio.py.
"""
import math
import random
import struct
import wave
from array import array

RATE = 32000
TABLE = 4096
_TAU = 2.0 * math.pi


def freq(midi):
	return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def _table(harmonics):
	raw = [sum(a * math.sin(_TAU * n * i / TABLE) for n, a in harmonics) for i in range(TABLE)]
	top = max(abs(v) for v in raw)
	return [v / top for v in raw]


# nome: (harmonicos, ataque, decaimento exponencial por segundo, soltura, vibrato, vozes desafinadas)
_SPECS = {
	"strings": ([(n, 1.0 / n ** 1.3) for n in range(1, 9)], 0.28, 0.0, 0.45, 0.0, (-0.0025, 0.0025)),
	"low_strings": ([(n, 1.0 / n ** 1.1) for n in range(1, 8)], 0.05, 0.6, 0.12, 0.0, (-0.002, 0.002)),
	"flute": ([(1, 1.0), (2, 0.22), (3, 0.07)], 0.06, 0.15, 0.14, 0.004, (0.0,)),
	"clarinet": ([(1, 1.0), (3, 0.33), (5, 0.12), (7, 0.05)], 0.05, 0.1, 0.12, 0.002, (0.0,)),
	"horn": ([(1, 1.0), (2, 0.55), (3, 0.32), (4, 0.18), (5, 0.08)], 0.09, 0.12, 0.2, 0.0015, (-0.0015, 0.0015)),
	"oboe": ([(1, 0.7), (2, 1.0), (3, 0.5), (4, 0.25), (5, 0.12)], 0.05, 0.1, 0.12, 0.004, (0.0,)),
	"harp": ([(1, 1.0), (2, 0.4), (3, 0.18), (4, 0.08)], 0.004, 2.6, 0.08, 0.0, (0.0,)),
	"pizz": ([(1, 1.0), (2, 0.5), (3, 0.3), (4, 0.15), (5, 0.08)], 0.004, 7.0, 0.04, 0.0, (0.0,)),
	"bass": ([(1, 1.0), (2, 0.35), (3, 0.12)], 0.02, 0.9, 0.1, 0.0, (0.0,)),
}
_TABLES = {name: _table(spec[0]) for name, spec in _SPECS.items()}


def note(instr, midi, dur):
	"""Uma nota pronta (lista de floats), com envelope; `dur` sem a soltura."""
	_, attack, decay, release, vibrato, voices = _SPECS[instr]
	tab = _TABLES[instr]
	total = int((dur + release) * RATE)
	base = freq(midi) * TABLE / RATE
	out = [0.0] * total
	for v, detune in enumerate(voices):
		inc = base * (1.0 + detune)
		phase = v * 977.0
		if vibrato:
			vr = _TAU * 5.2 / RATE
			depth = vibrato * freq(midi) / 5.2 / _TAU * TABLE
			sin = math.sin
			# O vibrato entra devagar, como quem toca.
			wave_ = [tab[int(phase + i * inc + depth * min(1.0, i / (0.35 * RATE)) * sin(i * vr)) & 4095] for i in range(total)]
		else:
			wave_ = [tab[int(phase + i * inc) & 4095] for i in range(total)]
		out = [a + b for a, b in zip(out, wave_)]
	# Envelope: subida, decaimento e soltura.
	na = max(1, int(attack * RATE))
	nr = max(1, int(release * RATE))
	env = [1.0] * total
	if decay:
		k = math.exp(-decay / RATE)
		g = 1.0
		for i in range(total):
			env[i] = g
			g *= k
	for i in range(min(na, total)):
		env[i] *= i / na
	for i in range(min(nr, total)):
		env[total - 1 - i] *= i / nr
	scale = 1.0 / len(voices)
	return [a * e * scale for a, e in zip(out, env)]


def bell(midi, dur, partials=((1.0, 1.0, 2.2), (2.76, 0.45, 3.5), (5.4, 0.2, 6.0))):
	total = int(dur * RATE)
	out = [0.0] * total
	f = freq(midi)
	for ratio, amp, decay in partials:
		w = _TAU * f * ratio / RATE
		k = math.exp(-decay / RATE)
		g = amp
		if f * ratio > RATE * 0.45:
			continue
		for i in range(total):
			out[i] += g * math.sin(w * i)
			g *= k
	for i in range(min(96, total)):
		out[i] *= i / 96.0
	for i in range(min(1600, total)):
		out[total - 1 - i] *= i / 1600.0
	return [v * 0.7 for v in out]


def noise(dur, decay, low=1.0, high=0.0, seed=1, attack=0.002):
	"""Ruido filtrado: `low` e o coeficiente do passa-baixa (1 = aberto) e `high`
	o quanto de grave sai (passa-alta simples)."""
	rng = random.Random(seed)
	total = int(dur * RATE)
	out = [0.0] * total
	lp = 0.0
	slow = 0.0
	g = 1.0
	k = math.exp(-decay / RATE)
	na = max(1, int(attack * RATE))
	for i in range(total):
		lp += low * (rng.uniform(-1.0, 1.0) - lp)
		slow += high * (lp - slow)
		out[i] = (lp - slow) * g * min(1.0, i / na)
		g *= k
	for i in range(min(320, total)):
		out[total - 1 - i] *= i / 320.0
	return out


def drum(midi, dur, decay, drop=0.35, grit=0.0, seed=3):
	"""Tambor/timpano: seno que cai de altura, com um pouco de pele (ruido)."""
	total = int(dur * RATE)
	f = freq(midi)
	phase = 0.0
	out = [0.0] * total
	g = 1.0
	k = math.exp(-decay / RATE)
	skin = noise(dur, decay * 3.0, 0.25, 0.02, seed) if grit else None
	for i in range(total):
		phase += _TAU * f * (1.0 + drop * math.exp(-i / (0.03 * RATE))) / RATE
		out[i] = math.sin(phase) * g * min(1.0, i / 64.0)
		g *= k
	if skin:
		out = [a + grit * b for a, b in zip(out, skin)]
	for i in range(min(640, total)):
		out[total - 1 - i] *= i / 640.0
	return out


def add_wrapped(buf, data, start, gain):
	"""Soma `data` em `buf` a partir de `start`; o que passa do fim volta ao
	comeco. E isso que faz o laco nao ter emenda."""
	size = len(buf)
	pos = start % size
	i = 0
	while i < len(data):
		n = min(size - pos, len(data) - i)
		buf[pos:pos + n] = [a + b * gain for a, b in zip(buf[pos:pos + n], data[i:i + n])]
		i += n
		pos = 0


def _comb(x, delay, feedback, damp):
	line = [0.0] * delay
	out = [0.0] * len(x)
	j = 0
	store = 0.0
	for i, v in enumerate(x):
		y = line[j]
		store += damp * (y - store)
		line[j] = v + store * feedback
		out[i] = y
		j += 1
		if j == delay:
			j = 0
	return out


def _allpass(x, delay, gain=0.5):
	line = [0.0] * delay
	out = [0.0] * len(x)
	j = 0
	for i, v in enumerate(x):
		y = line[j]
		out[i] = y - v * gain
		line[j] = v + y * gain
		j += 1
		if j == delay:
			j = 0
	return out


def reverb(dry, wet, spread=0, circular=True):
	"""Sala pequena. Em laco, a cauda do fim entra no comeco (aquecimento com os
	ultimos segundos)."""
	warm = int(3.0 * RATE) if circular else 0
	x = (dry[-warm:] if warm else []) + dry
	acc = [0.0] * len(x)
	for delay, feedback in ((1117, 0.80), (1356, 0.79), (1491, 0.78), (1617, 0.77)):
		acc = [a + b for a, b in zip(acc, _comb(x, delay + spread, feedback, 0.6))]
	acc = _allpass(_allpass(acc, 225 + spread), 556 + spread)
	acc = acc[warm:]
	return [d + wet * 0.25 * w for d, w in zip(dry, acc)]


def normalize(channels, peak):
	top = max(max(abs(v) for v in c) for c in channels) or 1.0
	k = peak / top
	return [[v * k for v in c] for c in channels]


def write_wav(path, channels):
	frames = array("h")
	for values in zip(*channels):
		for v in values:
			frames.append(max(-32767, min(32767, int(round(v * 32767.0)))))
	with wave.open(str(path), "wb") as out:
		out.setnchannels(len(channels))
		out.setsampwidth(2)
		out.setframerate(RATE)
		out.writeframes(frames.tobytes())


def read_wav(path):
	with wave.open(str(path), "rb") as src:
		n = src.getnchannels()
		data = array("h", src.readframes(src.getnframes()))
	return [data[c::n] for c in range(n)]
