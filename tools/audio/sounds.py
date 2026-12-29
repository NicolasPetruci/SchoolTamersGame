"""Os efeitos (curtos e suaves) e as cinco vozes do dialogo, todos originais."""
import math

import synth
from synth import RATE


def _mix(parts, tail=0.0):
	"""parts: (inicio_s, amostras, volume)."""
	size = max(int(at * RATE) + len(data) for at, data, _ in parts) + int(tail * RATE)
	out = [0.0] * size
	for at, data, gain in parts:
		start = int(at * RATE)
		for i, v in enumerate(data):
			out[start + i] += v * gain
	return out


def _room(data, wet=0.5, tail=0.35):
	out = synth.reverb(data + [0.0] * int(tail * RATE), wet, circular=False)
	for i in range(min(1600, len(out))):
		out[len(out) - 1 - i] *= i / 1600.0
	return out


def _n(instr, midi, dur):
	return synth.note(instr, midi, dur)


def _bell(midi, dur):
	return synth.bell(midi, dur)


def menu():
	return _mix([(0.0, synth.bell(88, 0.06, ((1.0, 1.0, 70.0),)), 1.0)])


def amostra():
	return _room(_mix([(0.0, _n("harp", 74, 0.25), 1.0), (0.09, _n("harp", 81, 0.3), 0.8)]), 0.4, 0.15)


def dado():
	# Batidas de madeira que vao ficando mais espacadas, como um dado rolando.
	parts = []
	at = 0.0
	for i in range(8):
		parts.append((at, synth.noise(0.045, 110.0, 0.45, 0.08, 20 + i), 1.0 - i * 0.07))
		parts.append((at, synth.drum(67 + (i % 3) * 3, 0.05, 90.0, 0.1), 0.45))
		at += 0.05 + i * 0.012
	return _mix(parts)


def acerto():
	return _room(_mix([(0.0, synth.drum(45, 0.18, 22.0, 0.9), 1.0), (0.0, synth.noise(0.08, 60.0, 0.35, 0.05, 31), 0.7),
		(0.03, _n("harp", 74, 0.18), 0.55)]), 0.35, 0.12)


def erro():
	# Um sopro que passa e nao pega em nada.
	data = synth.noise(0.28, 4.0, 0.12, 0.03, 41, 0.09)
	return _mix([(0.0, data, 1.0), (0.02, _n("flute", 67, 0.08), 0.12), (0.1, _n("flute", 63, 0.1), 0.12)])


def critico():
	parts = [(0.0, synth.drum(40, 0.3, 12.0, 0.9), 0.8)]
	for i, midi in enumerate((74, 78, 81, 86)):
		parts.append((0.02 + i * 0.07, _bell(midi, 0.7), 0.6))
	parts.append((0.3, _n("horn", 74, 0.35), 0.35))
	return _room(_mix(parts))


def falha_critica():
	# Grave e descendente: duas notas de trompa e um baque surdo.
	return _room(_mix([(0.0, _n("horn", 46, 0.28), 0.9), (0.3, _n("horn", 41, 0.5), 1.0),
		(0.3, synth.drum(31, 0.6, 6.0, 0.4), 0.9)]))


def cura():
	parts = []
	for i, midi in enumerate((69, 73, 76, 81, 85)):
		parts.append((i * 0.075, _n("harp", midi, 0.35), 0.7))
	parts.append((0.1, _n("flute", 81, 0.45), 0.18))
	return _room(_mix(parts))


def vida_baixa():
	beat = synth.drum(36, 0.22, 16.0, 0.25)
	return _mix([(0.0, beat, 1.0), (0.2, beat, 0.65), (0.0, _n("clarinet", 57, 0.18), 0.12),
		(0.2, _n("clarinet", 56, 0.18), 0.1)])


def criatura_caida():
	parts = [(i * 0.11, _n("clarinet", midi, 0.14), 0.5) for i, midi in enumerate((67, 63, 58, 53))]
	parts.append((0.46, synth.drum(33, 0.45, 9.0, 0.5, 0.3), 1.0))
	return _room(_mix(parts))


def nascimento():
	parts = [(at, synth.noise(0.05, 90.0, 0.8, 0.3, 50 + i), 0.55) for i, at in enumerate((0.0, 0.09, 0.15))]
	for i, midi in enumerate((76, 81, 85, 88, 93)):
		parts.append((0.24 + i * 0.09, _bell(midi, 0.9), 0.5))
	parts.append((0.3, _n("strings", 69, 0.6), 0.3))
	return _room(_mix(parts))


def evolucao():
	parts = []
	for i, midi in enumerate((62, 67, 69, 66, 74)):
		parts.append((i * 0.16, _n("strings", midi, 0.5), 0.55))
		parts.append((i * 0.16, _bell(midi + 12, 0.8), 0.3))
	for midi in (62, 69, 74, 78):
		parts.append((0.85, _n("horn", midi, 0.7), 0.25))
	return _room(_mix(parts), 0.6, 0.5)


def nivel():
	parts = [(i * 0.1, _n("harp", midi, 0.3), 0.8) for i, midi in enumerate((74, 81, 83, 78))]
	parts.append((0.3, _bell(90, 0.6), 0.25))
	return _room(_mix(parts))


def vitoria():
	# O motivo (1 5 6 3) em fanfarra, resolvendo no acorde.
	parts = [(0.0, _n("horn", 62, 0.22), 0.7), (0.24, _n("horn", 69, 0.22), 0.7),
		(0.48, _n("horn", 71, 0.22), 0.7), (0.72, _n("horn", 66, 0.2), 0.6)]
	for midi in (62, 66, 69, 74):
		parts.append((0.96, _n("horn", midi, 0.8), 0.35))
		parts.append((0.96, _n("strings", midi, 0.8), 0.3))
	parts.append((0.96, synth.drum(38, 0.8, 5.0, 0.1, 0.2), 0.7))
	parts.append((1.0, _bell(86, 0.9), 0.2))
	return _room(_mix(parts), 0.55, 0.45)


def derrota():
	parts = [(i * 0.36, _n("clarinet", midi, 0.38), 0.6) for i, midi in enumerate((69, 65, 64))]
	for midi in (50, 57, 62, 65):
		parts.append((1.08, _n("strings", midi, 0.9), 0.35))
	return _room(_mix(parts), 0.55, 0.45)


def compra():
	coin = ((1.0, 1.0, 14.0), (2.41, 0.5, 20.0))
	return _room(_mix([(0.0, synth.bell(91, 0.25, coin), 0.8), (0.08, synth.bell(96, 0.35, coin), 1.0)]), 0.3, 0.12)


def periodo():
	return _room(_mix([(0.0, _bell(74, 1.0), 0.8), (0.28, _bell(81, 1.2), 0.6),
		(0.0, _n("strings", 62, 0.7), 0.2)]), 0.6, 0.4)


def _voice(base, formants, bend, dur, seed):
	"""Um resmungo curto: onda rica passando por duas ressonancias (vogal)."""
	total = int(dur * RATE)
	phase = 0.0
	source = [0.0] * total
	for i in range(total):
		t = i / total
		phase += synth.freq(base) * (1.0 + bend * t) / RATE
		source[i] = sum(math.sin(2.0 * math.pi * phase * h) / h for h in range(1, 9))
	out = [0.0] * total
	for centre, width, gain in formants:
		r = math.exp(-math.pi * width / RATE)
		a1 = 2.0 * r * math.cos(2.0 * math.pi * centre / RATE)
		a2 = -r * r
		y1 = y2 = 0.0
		for i in range(total):
			y = source[i] * (1.0 - r) + a1 * y1 + a2 * y2
			out[i] += y * gain
			y2, y1 = y1, y
	for i in range(total):
		t = i / total
		out[i] *= min(1.0, t / 0.12) * min(1.0, (1.0 - t) / 0.35)
	return out


def voz_1():
	return _voice(50, ((500, 90, 1.0), (900, 120, 0.6)), -0.08, 0.14, 1)


def voz_2():
	return _voice(57, ((650, 100, 1.0), (1150, 140, 0.6)), 0.06, 0.12, 2)


def voz_3():
	return _voice(64, ((400, 80, 1.0), (2000, 200, 0.4)), 0.1, 0.11, 3)


def voz_4():
	return _voice(69, ((800, 120, 1.0), (1300, 160, 0.5)), -0.05, 0.10, 4)


def voz_5():
	return _voice(45, ((350, 70, 1.0), (750, 110, 0.7)), 0.04, 0.16, 5)


# pasta: efeitos.
SOUNDS = {
	"ui": [menu, amostra],
	"sfx": [dado, acerto, erro, critico, falha_critica, cura, vida_baixa, criatura_caida, nascimento, evolucao,
		nivel, vitoria, derrota, compra, periodo, voz_1, voz_2, voz_3, voz_4, voz_5],
}

# Todos com o mesmo pico; o volume de cada evento e ajustado no sound_catalog.gd.
PEAK_DB = -6.0


def render(function):
	return synth.normalize([function()], 10.0 ** (PEAK_DB / 20.0))
