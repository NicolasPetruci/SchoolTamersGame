"""As seis musicas provisorias. Melodias originais escritas aqui, em graus da
escala; um motivo de quatro notas (1 5 6 3) abre as secoes das seis.

Notacao da melodia, um compasso por texto: "grau:tempos", ' sobe uma oitava,
_ desce, r e pausa. Acorde por compasso: o grau; M ou m forca maior ou menor e
b abaixa a fundamental meio tom.
"""
import math
import random

import synth
from synth import RATE

MODES = {
	"major": [0, 2, 4, 5, 7, 9, 11],
	"mixolydian": [0, 2, 4, 5, 7, 9, 10],
	"dorian": [0, 2, 3, 5, 7, 9, 10],
	"minor": [0, 2, 3, 5, 7, 8, 10],
}

SONGS = {
	# Manha: clara, flauta sobre harpa. Re maior.
	"manha": {
		"tonic": 62, "mode": "major", "bpm": 96, "beats": 4, "seed": 11,
		"form": ["A", "A2", "B", "A3"],
		"chords": {
			"A": "1 1 4 5 1 6 4 5", "A2": "1 1 4 5 6 4 5 1",
			"B": "4 5 3 6 2 2 4 5", "A3": "1 1 4 5 6 2 5 1",
		},
		"melody": {
			"A": ["1:1 5:1 6:1 3:1", "5:2 3:1 2:1", "4:1 6:1 1':1.5 6:.5", "5:3 r:1",
				"1:1 5:1 6:1 3:1", "6:1.5 5:.5 3:1 1:1", "2:1 4:1 6:1 4:1", "2:2 5_:1 r:1"],
			"A2": ["1:1 5:1 6:1 3:1", "5:1 1':1 7:1 5:1", "6:2 4:1 6:1", "5:2 7:1 2':1",
				"1':1.5 6:.5 3:1 6:1", "4:1 6:1 1':1 4':1", "3':1 2':1 7:1 5:1", "1':3 r:1"],
			"B": ["6:2 1':1 6:1", "7:2 2':1 7:1", "5:1.5 3:.5 5:1 7:1", "6:3 r:1",
				"4:1 6:1 2':2", "1':1 6:1 4:1 2:1", "4:1 5:1 6:1 1':1", "2':2 5:1 r:1"],
			"A3": ["1':1 5':1 6':1 3':1", "5':2 3':1 2':1", "4':1 3':1 1':1 6:1", "7:2 5:2",
				"3':1 1':1 6:1 3:1", "4:1 6:1 2':1 4':1", "3':1 2':1 7:1 2':1", "1':3 r:1"],
		},
		"lead": {"A": "flute", "A2": "flute", "B": "clarinet", "A3": "flute"},
		"harp": [0, 2, 1, 2, 3, 2, 1, 2], "bass": [(0, 0, 2), (2, 4, 2)],
		"pad": 0.13, "perc": "light", "bells": ["A3"],
	},
	# Tarde: calorosa, em tres, clarineta e trompa. Fa mixolidio.
	"tarde": {
		"tonic": 65, "mode": "mixolydian", "bpm": 90, "beats": 3, "seed": 23,
		"form": ["A", "A2", "B", "A3"],
		"chords": {
			"A": "1 4 1 7 6 4 5 1", "A2": "1 4 1 7 4 2 5 1",
			"B": "6 3 4 1 2 6 7 5", "A3": "1 4 1 7 6 4 7 1",
		},
		"melody": {
			"A": ["1:1 5:1 6:1", "4:2 6:1", "3:2 5:1", "7_:3",
				"1:1 3:1 6:1", "4:1.5 5:.5 6:1", "5:2 2:1", "1:2 r:1"],
			"A2": ["1:1 5:1 6:1", "1':2 6:1", "5:1.5 3:.5 1:1", "2:2 4:1",
				"6:1 4:1 1':1", "4:2 2:1", "5:1 7:1 2':1", "1':2 r:1"],
			"B": ["3':2 1':1", "7:2 5:1", "6:1 4:1 6:1", "5:2 3:1",
				"4:1 6:1 2':1", "3':1.5 1':.5 6:1", "2':2 7:1", "5:2 r:1"],
			"A3": ["1:1 5:1 6:1", "4:1 6:1 4:1", "3:1 5:1 1':1", "7:2 4:1",
				"6:1 3:1 1:1", "4:1 6:1 1':1", "2':1 7:1 4:1", "1:3"],
		},
		"lead": {"A": "clarinet", "A2": "clarinet", "B": "horn", "A3": "oboe"},
		"harp": [0, 1, 2, 3, 2, 1], "bass": [(0, 0, 2), (2, 4, 1)],
		"pad": 0.16, "perc": "none", "bells": [],
	},
	# Noite: calma e misteriosa, sinos e harpa. Mi dorico.
	"noite": {
		"tonic": 64, "mode": "dorian", "bpm": 70, "beats": 4, "seed": 37,
		"form": ["A", "B", "A2"],
		"chords": {
			"A": "1 4 1 4 3 7 4 1", "B": "6b 7 1 1 3 4 7 5", "A2": "1 4 1 4 3 4 7 1",
		},
		"melody": {
			"A": ["1:1.5 5:.5 6:1 3:1", "4:3 r:1", "5:1 7:1 2':2", "6:3 r:1",
				"3:1 5:1 7:2", "2':1.5 7:.5 4:2", "6:1 4:1 2:1 4:1", "1:3 r:1"],
			"B": ["1':2 4':2", "2':3 r:1", "5':2 3':1 1':1", "5:3 r:1",
				"3':1.5 2':.5 7:2", "6:1 1':1 4':2", "2':2 7:1 4:1", "5:2 7:1 r:1"],
			"A2": ["1':1.5 5':.5 6':1 3':1", "4':3 r:1", "5:1 7:1 2':2", "6:2 4:2",
				"3:1 5:1 7:1 5:1", "6:1 4:1 1':2", "2':1 7:1 4:1 2:1", "1:4"],
		},
		"lead": {"A": "bell", "B": "flute", "A2": "bell"},
		"harp": [0, 2, 3, 2], "bass": [(0, 0, 4)],
		"pad": 0.17, "perc": "none", "bells": [],
	},
	# Combate: pulso, cordas curtas e tambor. Re menor.
	"combate": {
		"tonic": 62, "mode": "minor", "bpm": 132, "beats": 4, "seed": 41,
		"form": ["A", "A2", "B", "A3"],
		"chords": {
			"A": "1 1 6 7 1 1 6 5M", "A2": "1 1 6 7 4 6 5M 1",
			"B": "4 4 1 1 6 7 5M 5M", "A3": "1 1 6 7 4 7 5M 1",
		},
		"melody": {
			"A": ["1:1 5:1 6:.5 5:.5 3:1", "5:1.5 3:.5 1:1 3:1", "6:1 1':1 3':1.5 1':.5", "2':2 7:1 4:1",
				"1:1 5:1 6:.5 5:.5 3:1", "1':1.5 7:.5 5:1 3:1", "6:.5 5:.5 6:.5 1':.5 3':1 1':1", "2':2 5:1 r:1"],
			"A2": ["1':1 5':1 6':.5 5':.5 3':1", "5':1.5 3':.5 1':2", "6:1 1':1 6:1 3:1", "7:1 2':1 4':2",
				"6':1.5 4':.5 1':2", "3':1 1':1 6:1 3':1", "2':1 7:1 5:1 7:1", "1':3 r:1"],
			"B": ["4:1.5 6:.5 1':2", "4':2 1':2", "3:1.5 5:.5 1':2", "5:2 3':2",
				"6:1 3':1 1':1 6:1", "7:1 4':1 2':1 7:1", "5:.5 7:.5 2':1 5':2", "2':1 7:1 5:1 r:1"],
			"A3": ["1:1 5:1 6:.5 5:.5 3:1", "5:1 1':1 3':1 5':1", "6':1.5 5':.5 3':1 1':1", "4':1 2':1 7:2",
				"4:1 6:1 1':1 4':1", "2':1 4':1 7:1 4:1", "5:1 7:1 2':1 7:1", "1':2 1:1 r:1"],
		},
		"lead": {"A": "horn", "A2": "oboe", "B": "horn", "A3": "horn"},
		"harp": [0, 0, 2, 0, 1, 0, 2, 0], "harp_instr": "pizz",
		"bass": [(0, 0, .5), (.5, 0, .5), (1, 4, .5), (1.5, 0, .5), (2, 0, .5), (2.5, 0, .5), (3, 4, .5), (3.5, 2, .5)],
		"pad": 0.11, "perc": "battle", "bells": [],
	},
	# Provacao: solene e tensa, trompas e timpano. Do menor, com o bII.
	"provacao": {
		"tonic": 60, "mode": "minor", "bpm": 72, "beats": 4, "seed": 53,
		"form": ["A", "B", "A2"],
		"chords": {
			"A": "1 1 2b 1 4 6 5M 5M", "B": "6 3 4 1 6 2b 5M 5M", "A2": "1 1 2b 1 4 2b 5M 1",
		},
		"melody": {
			"A": ["1:2 5:2", "6:1 3:3", "4:1.5 2:.5 4:2", "3:3 r:1",
				"4:1 6:1 1':2", "3':2 1':1 6:1", "7:2 5:2", "2':3 r:1"],
			"B": ["1':3 6:1", "5:2 7:2", "6:1 4:1 6:1 1':1", "5:4",
				"3':2 1':2", "4':2 2':2", "7:1 2':1 5':2", "5:2 r:2"],
			"A2": ["1:2 5:2", "6:1 3:3", "4:1 6:1 2':2", "1':2 5:2",
				"4':1.5 3':.5 1':2", "2':2 4':2", "7:2 2':2", "1':4"],
		},
		"lead": {"A": "horn", "B": "oboe", "A2": "horn"},
		"harp": [0, 2, 3, 2], "bass": [(0, 0, 1.5), (1.5, 0, .5), (2, 0, 2)],
		"pad": 0.17, "perc": "solemn", "bells": ["A2"],
	},
	# PvP: competitivo, sincopado. Sol menor que abre para o relativo maior.
	"pvp": {
		"tonic": 67, "mode": "minor", "bpm": 140, "beats": 4, "seed": 67,
		"form": ["A", "A2", "B", "A3"],
		"chords": {
			"A": "1 6 3 7 1 6 4 5M", "A2": "1 6 3 7 4 6 7 1",
			"B": "3 7 6 3 4 1 6 5M", "A3": "1 6 3 7 4 5M 1 1",
		},
		"melody": {
			"A": ["1:.5 5:1 6:.5 r:.5 3:1.5", "6:1 1':.5 6:1 3:.5 6:1", "5:1.5 3:.5 7:2", "4:.5 7:1 2':.5 r:.5 4:1.5",
				"1:.5 5:1 6:.5 r:.5 3:1.5", "1':1 6:.5 3':1 1':.5 6:1", "4:1 6:1 1':1 4':1", "2':1.5 7:.5 5:1 r:1"],
			"A2": ["1':.5 5':1 6':.5 r:.5 3':1.5", "1':1 3':.5 6':1 3':.5 1':1", "5':1.5 3':.5 7:2", "2':1 4':1 7:2",
				"6:.5 1':1 4':.5 r:.5 1':1.5", "3':1 1':.5 6:1 1':.5 3':1", "4':1 2':1 7:1 2':1", "1':2 r:2"],
			"B": ["3:1 5:1 7:1 3':1", "2':1.5 7:.5 4:2", "1':1 6:1 3:1 6:1", "7:2 5:2",
				"4:1 6:1 1':1 6:1", "5:1 3:1 1:1 5:1", "6:.5 1':.5 3':1 6':2", "5':1 2':1 7:1 r:1"],
			"A3": ["1:.5 5:1 6:.5 r:.5 3:1.5", "6:1 1':.5 6:1 3:.5 6:1", "5:1 7:1 3':1 5':1", "4':1.5 2':.5 7:2",
				"6':1 4':1 1':1 4':1", "5':1 2':1 7:1 2':1", "1':1.5 5:.5 1':2", "1':2 r:2"],
		},
		"lead": {"A": "horn", "A2": "oboe", "B": "flute", "A3": "horn"},
		"harp": [0, 2, 0, 1, 0, 2, 3, 2], "harp_instr": "pizz",
		"bass": [(0, 0, .75), (.75, 0, .75), (1.5, 4, .5), (2, 0, .75), (2.75, 4, .75), (3.5, 2, .5)],
		"pad": 0.11, "perc": "duel", "bells": ["A3"],
	},
}

# (tempo no compasso, som, volume), por tipo de percussao.
PERC = {
	"light": [(0, "soft", .10), (1, "shaker", .05), (2, "shaker", .07), (3, "shaker", .05)],
	"battle": [(0, "kick", .34), (.5, "shaker", .07), (1, "snare", .16), (1.5, "shaker", .07), (2, "kick", .28),
		(2.5, "kick", .18), (3, "snare", .18), (3.5, "shaker", .09)],
	"solemn": [(0, "timpani", .34), (2.5, "timpani", .12), (3, "timpani", .2)],
	"duel": [(0, "kick", .32), (.75, "kick", .18), (1, "snare", .17), (1.5, "shaker", .09), (2, "kick", .28),
		(2.5, "shaker", .08), (3, "snare", .17), (3.5, "snare", .09), (3.75, "shaker", .07)],
	"none": [],
}


def pitch(song, degree, octave=0):
	steps = MODES[song["mode"]]
	o, d = divmod(degree - 1, 7)
	return song["tonic"] + steps[d] + 12 * (o + octave)


def chord(song, symbol):
	"""Notas MIDI da triade (fundamental, terca, quinta)."""
	degree = int(symbol[0])
	notes = [pitch(song, degree), pitch(song, degree + 2), pitch(song, degree + 4)]
	if "M" in symbol:
		notes[1] = notes[0] + 4
	if "m" in symbol:
		notes[1] = notes[0] + 3
	if "b" in symbol:
		notes = [notes[0] - 1, notes[0] + 3, notes[0] + 6]
	return notes


def parse_bar(song, text, chord_notes):
	out = []
	at = 0.0
	for token in text.split():
		degree, beats = token.split(":")
		beats = float(beats)
		if degree != "r":
			octave = degree.count("'") - degree.count("_")
			midi = pitch(song, int(degree[0]), octave)
			# A nota segue o acorde alterado (V maior em tom menor, bII).
			for c in chord_notes:
				if abs((midi - c) % 12) in (1, 11) and (midi - pitch(song, 1)) % 12 != 0:
					if beats >= 1.0 or (midi - c) % 12 == 11:
						midi += 1 if (c - midi) % 12 == 1 else -1
					break
			out.append((at, beats, midi))
		at += beats
	assert abs(at - song["beats"]) < 1e-6, "compasso com %s tempos: %s" % (at, text)
	return out


def render(name):
	song = SONGS[name]
	beat = 60.0 / song["bpm"]
	bars = sum(len(song["melody"][s]) for s in song["form"])
	size = int(round(bars * song["beats"] * beat * RATE))
	left = [0.0] * size
	right = [0.0] * size
	rng = random.Random(song["seed"])
	cache = {}

	def put(instr, midi, at_beat, beats, gain, pan):
		dur = beats * beat
		key = (instr, midi, round(dur, 4))
		if key not in cache:
			if instr == "bell":
				cache[key] = synth.bell(midi + 12, max(dur, 1.6))
			else:
				cache[key] = synth.note(instr, midi, dur)
		# Um atraso minimo, de gente tocando (menos na primeira nota do laco).
		start = int(at_beat * beat * RATE) + (int(rng.uniform(0, 0.006) * RATE) if at_beat else 0)
		vel = gain * rng.uniform(0.92, 1.0)
		angle = (pan + 1.0) * math.pi / 4.0
		synth.add_wrapped(left, cache[key], start, vel * math.cos(angle))
		synth.add_wrapped(right, cache[key], start, vel * math.sin(angle))

	drums = {
		"kick": synth.drum(36, 0.35, 14.0, 0.8), "soft": synth.drum(43, 0.4, 12.0, 0.3),
		"snare": synth.noise(0.16, 28.0, 0.55, 0.12, 5), "shaker": synth.noise(0.07, 55.0, 0.95, 0.5, 9, 0.008),
		"timpani": synth.drum(synth_tonic(song), 1.4, 3.0, 0.06, 0.25),
	}

	bar_at = 0.0
	for section in song["form"]:
		symbols = song["chords"][section].split()
		melody = song["melody"][section]
		assert len(symbols) == len(melody), "%s %s" % (name, section)
		for index, symbol in enumerate(symbols):
			notes = chord(song, symbol)
			beats = song["beats"]
			# Cordas: o acorde inteiro, na regiao do meio.
			voicing = [n - 12 if n - 12 >= 50 else n for n in notes]
			for i, n in enumerate(voicing):
				put("strings", n, bar_at, beats, song["pad"], -0.6 + 0.6 * i)
			# Baixo.
			for (at, step, length) in song["bass"]:
				n = {0: notes[0], 2: notes[1], 4: notes[2]}[step] - 24
				while n < 38:
					n += 12
				instr = "low_strings" if song["perc"] in ("battle", "duel") else "bass"
				put(instr, n, bar_at + at, length, 0.26, 0.05)
			# Harpa (ou pizzicato) em colcheias pelo acorde.
			pool = [notes[0], notes[1], notes[2], notes[0] + 12]
			step = beats / len(song["harp"])
			if step < 0.5:
				step = 0.5
			for i in range(int(round(beats / step))):
				n = pool[song["harp"][i % len(song["harp"])]]
				put(song.get("harp_instr", "harp"), n, bar_at + i * step, step, 0.15 if i % 2 == 0 else 0.11, 0.45)
			# Melodia.
			lead = song["lead"][section]
			for (at, length, midi) in parse_bar(song, melody[index], notes):
				gain = {"bell": 0.2, "horn": 0.24, "oboe": 0.17, "flute": 0.27, "clarinet": 0.23}[lead]
				# Na luta a melodia precisa passar por cima do tambor.
				if song["perc"] in ("battle", "duel"):
					gain *= 1.3
				put(lead, midi, bar_at + at, length * (0.95 if lead != "bell" else 1.0), gain, -0.15)
			# Contracanto longo nas secoes B: a terca e a quinta do acorde.
			if section == "B":
				second = "clarinet" if lead != "clarinet" else "flute"
				put(second, notes[1], bar_at, beats / 2.0, 0.09, 0.3)
				put(second, notes[2], bar_at + beats / 2.0, beats / 2.0, 0.09, 0.3)
			if section in song["bells"]:
				put("bell", notes[2], bar_at, beats, 0.07, 0.6)
			# Percussao; na ultima barra da secao, um rufo curto de chamada.
			for (at, kind, gain) in PERC[song["perc"]]:
				start = int((bar_at + at) * beat * RATE)
				synth.add_wrapped(left, drums[kind], start, gain)
				synth.add_wrapped(right, drums[kind], start, gain * 0.92)
			if index == len(symbols) - 1 and song["perc"] in ("battle", "duel"):
				for i in range(8):
					start = int((bar_at + 2.0 + i * 0.25) * beat * RATE)
					synth.add_wrapped(left, drums["snare"], start, 0.04 + 0.012 * i)
					synth.add_wrapped(right, drums["snare"], start, 0.04 + 0.012 * i)
			bar_at += beats

	left = synth.reverb(left, 0.55)
	right = synth.reverb(right, 0.55, 23)
	return synth.normalize([left, right], 0.7)


def synth_tonic(song):
	"""A tonica na regiao do timpano."""
	n = song["tonic"]
	while n > 47:
		n -= 12
	return n
