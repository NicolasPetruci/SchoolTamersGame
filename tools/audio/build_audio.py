"""Gera os audios provisorios do jogo em assets/audio/.

Uso, na raiz do projeto:  python tools/audio/build_audio.py [music|sfx]
Precisa so do Python padrao e do ffmpeg no PATH. Sementes fixas: rodar de novo
da os mesmos sons.
"""
import re
import subprocess
import sys
import tempfile
from multiprocessing import Pool
from pathlib import Path

sys.dont_write_bytecode = True
import songs
import sounds
import synth

ROOT = Path(__file__).resolve().parents[2]
AUDIO = ROOT / "assets" / "audio"
TARGET_LUFS = -20.0
MAX_TRUE_PEAK = -1.5


def loudness(path):
	"""(volume percebido em LUFS, pico verdadeiro em dBTP) pelo ebur128."""
	text = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128=peak=true",
		"-f", "null", "-"], capture_output=True, text=True).stderr
	summary = text[text.rindex("Summary:"):]
	lufs = float(re.search(r"I:\s+(-?[\d.]+) LUFS", summary).group(1))
	peak = float(re.search(r"Peak:\s+(-?[\d.]+) dBFS", summary).group(1))
	return lufs, peak


def build_song(name):
	channels = songs.render(name)
	out = AUDIO / "music" / ("mus_%s.ogg" % name)
	with tempfile.TemporaryDirectory() as temp:
		wav = Path(temp) / "song.wav"
		synth.write_wav(wav, channels)
		lufs, peak = loudness(wav)
		gain = min(TARGET_LUFS - lufs, MAX_TRUE_PEAK - peak)
		# Sem metadados nem data: o mesmo codigo da o mesmo arquivo.
		subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav), "-af",
			"volume=%.2fdB" % gain, "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", "-fflags",
			"+bitexact", "-flags:a", "+bitexact", str(out)], check=True)
	return name


def build_sound(item):
	folder, function = item
	synth.write_wav(AUDIO / folder / ("sfx_%s.wav" % function), sounds.render(getattr(sounds, function)))
	return function


if __name__ == "__main__":
	what = sys.argv[1] if len(sys.argv) > 1 else "all"
	for folder in ("music", "sfx", "ui"):
		(AUDIO / folder).mkdir(parents=True, exist_ok=True)
	with Pool() as pool:
		jobs = []
		if what in ("all", "music"):
			jobs += [pool.apply_async(build_song, (name,)) for name in songs.SONGS]
		if what in ("all", "sfx"):
			jobs += [pool.apply_async(build_sound, ((folder, f.__name__),))
				for folder, list_ in sounds.SOUNDS.items() for f in list_]
		for job in jobs:
			print("ok", job.get(), flush=True)
