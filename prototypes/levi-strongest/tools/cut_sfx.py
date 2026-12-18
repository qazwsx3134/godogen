#!/usr/bin/env python3
"""Cuts game sounds out of the Flow clips: assets/video_vfx/<clip>.mp4 -> assets/sfx/<event>.ogg (needs ffmpeg).

  python3 tools/cut_sfx.py                 every event in CUTS
  python3 tools/cut_sfx.py step stomp      only these

Each cut starts on the contact, fades out, and is set to the loudness of the synth placeholder it replaces
(the loudest 100 ms), so the mix stays as it was; spiky ones (kill, blade, hurt) sit lower to keep the limiter under 7 dB. `jet` is crossfaded into a seamless loop; its .import has loop=true.
"""
import array, glob, math, os, subprocess, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
RATE = 48000
PEAK = 0.89  # limiter ceiling

# event: (clip, [(start, seconds), ...] joined in order, fade in, fade out, loudest-100-ms level in dBFS)
CUTS = {
	"hook_fire": ("Grappling*", [(0.314, 0.18)], 0, 0.08, -19.5),
	"reel": (14, [(0.660, 0.43)], 0.10, 0.01, -26.0),  # fishing reel: ends on the dead stop
	"launch": (2, [(0.500, 0.28)], 0, 0.14, -18.4),
	"turn": (2, [(0.500, 0.28)], 0, 0.14, -18.4),  # same blast as launch, on purpose
	"empty": (2, [(7.284, 0.62)], 0, 0.06, -21.4),  # two weak sputters
	"jet": (2, [(3.600, 2.25)], 0, 0, -34.2),  # 6 dB under the synth it replaced
	"hit": (3, [(1.145, 0.13)], 0.005, 0.07, -20.2),
	"heavy": (3, [(3.160, 0.22)], 0.005, 0.12, -17.1),
	"critical": (3, [(5.040, 0.24)], 0.005, 0.12, -18.4),
	"kill": (3, [(6.845, 0.30)], 0.005, 0.16, -17.0),
	"blade": (4, [(3.258, 0.38)], 0, 0.08, -21.0),
	"clang": (4, [(4.435, 0.32)], 0, 0.18, -21.0),
	"aim": (4, [(7.376, 0.06)], 0, 0.03, -28.1),
	"catch_wood": (5, [(1.446, 0.20)], 0, 0.12, -23.9),
	"catch_body": (5, [(3.122, 0.22)], 0, 0.12, -19.4),
	"tree": (5, [(5.140, 0.45)], 0, 0.25, -15.9),
	"bounce": (5, [(6.878, 0.14)], 0, 0.08, -26.9),
	"masonry": (6, [(1.270, 0.36)], 0, 0.18, -19.3),
	"body_bump": (6, [(3.331, 0.30)], 0, 0.16, -18.3),
	"land": (6, [(5.179, 0.30)], 0, 0.16, -18.7),
	"hurt": (6, [(7.526, 0.36)], 0, 0.14, -16.0),
	"pursuit": (7, [(3.686, 0.18)], 0, 0.10, -17.1),
	"magnet": (7, [(5.510, 0.75)], 0.45, 0.12, -19.4),  # vacuum spinning up, after its switch click
	"transition": (7, [(7.000, 0.50)], 0.08, 0.34, -24.4),  # the same vacuum running down
	"step": (8, [(0.546, 0.34)], 0, 0.20, -24.2),
	"stomp": (8, [(2.791, 0.50)], 0, 0.25, -13.1),
	"fall": (8, [(4.803, 0.60)], 0, 0.30, -16.7),
	"boss_slam": (8, [(6.829, 1.00)], 0, 0.70, -11.3),
	"dart": (9, [(3.600, 0.42)], 0.01, 0.20, -23.1),
	"rush_hit": (9, [(7.150, 0.34)], 0, 0.18, -17.7),
	"boss_warn": (10, [(3.420, 1.05)], 0.05, 0.10, -17.4),  # boss_attack_windup is 1.1 s
	"drop": (11, [(1.140, 0.14)], 0, 0.07, -23.3),
	"gear_drop": (11, [(3.701, 0.14), (4.532, 0.10)], 0, 0.05, -17.4),  # knock, then the latch
	"pickup": (11, [(6.213, 0.24)], 0, 0.06, -19.1),
	"slash": (12, [(1.675, 0.157)], 0.004, 0.02, -21.9),
	"spin": (12, [(2.920, 0.90)], 0.02, 0.30, -10.7),  # whirr rises through the 0.6 s cut-in
	"swipe": (12, [(6.750, 0.40)], 0.02, 0.20, -17.7),
	"warn": (13, [(1.470, 0.34)], 0.01, 0.08, -22.2),
	"boss_phase": (13, [(5.179, 1.00)], 0, 0.30, -16.4),
}

# laid over the cut above: [(clip, start, seconds, delay, speed, fade out, level against the cut in dB), ...]; speed < 1 = lower and longer
LAYERS = {
	"catch_body": [(4, 4.435, 0.16, 0, 0.75, 0.11, -3)],  # the clang, pitched down to stay apart from an armour block
	"hook_fire": [(14, 3.560, 0.24, 0.06, 1, 0.02, -5)],  # the line slides and snaps tight at 0.24 s
}

# extra filters: cinematic rumble, room rumble under faint takes, and the tick of the rope handle on every turn
FILTERS = {"hook_fire": ",highpass=f=200:p=2,highpass=f=200:p=2", "reel": ",highpass=f=400", "slash": ",highpass=f=800", "warn": ",highpass=f=300", "spin": ",lowpass=f=4000,lowpass=f=4000"}


def ffmpeg(args: list, data: bytes = b"") -> bytes:
	return subprocess.run(["ffmpeg", "-v", "error", "-y", *args], input=data, stdout=subprocess.PIPE, check=True).stdout


def samples(clip, extra: str) -> list:
	raw = array.array("f")
	raw.frombytes(ffmpeg(["-i", glob.glob(f"{ROOT}/video_vfx/{clip}.mp4")[0], "-vn", "-ac", "1", "-ar", str(RATE), "-af", "highpass=f=60" + extra, "-f", "f32le", "-"]))
	return list(raw)


def level(x: list) -> float:
	win, acc, best = RATE // 10, 0.0, 0.0
	for i, v in enumerate(x):
		acc += v * v - (x[i - win] ** 2 if i >= win else 0.0)
		best = max(best, acc)
	return 10 * math.log10(best / win)


def cut(source: list, parts: list, fade_in: float, fade_out: float) -> list:
	out = []
	for start, seconds in parts:
		part = source[round(start * RATE):round((start + seconds) * RATE)]
		ease = round(0.001 * RATE)  # 1 ms at both ends: no click
		a, b = max(round(fade_in * RATE), ease), max(round(fade_out * RATE), ease)
		for i in range(a):
			part[i] *= (i / a) ** 2 if fade_in else i / a
		for i in range(b):
			part[-1 - i] *= (i / b) ** 2 if fade_out else i / b
		out += part
	return out


def layer(x: list, source: list, start: float, seconds: float, delay: float, speed: float, fade_out: float, db: float) -> list:
	raw = source[round(start * RATE):round((start + seconds) * RATE)]
	y = [raw[int(i * speed)] * (1 - i * speed % 1) + raw[int(i * speed) + 1] * (i * speed % 1) for i in range(int((len(raw) - 1) / speed))]
	y = cut(y, [(0, len(y) / RATE)], 0, fade_out)
	gain = 10 ** ((level(x) + db - level(y)) / 20)
	y = [0.0] * round(delay * RATE) + y
	size = max(len(x), len(y))
	return [a + b * gain for a, b in zip(x + [0.0] * (size - len(x)), y + [0.0] * (size - len(y)))]


def loop(source: list, start: float, seconds: float, fade: float = 0.25) -> list:
	x, f = source[round(start * RATE):round((start + seconds) * RATE)], round(fade * RATE)
	seam = [x[len(x) - f + i] * math.cos(i / f * math.pi / 2) + x[i] * math.sin(i / f * math.pi / 2) for i in range(f)]
	return x[f:len(x) - f] + seam


def main() -> None:
	names = sys.argv[1:] or list(CUTS)
	clips = {}
	for name in names:
		clip, parts, fade_in, fade_out, target = CUTS[name]
		key = (clip, FILTERS.get(name, ""))
		for need in [key] + [(other[0], "") for other in LAYERS.get(name, [])]:
			if need not in clips:
				clips[need] = samples(*need)
		x = loop(clips[key], *parts[0]) if name == "jet" else cut(clips[key], parts, fade_in, fade_out)
		for other, *rest in LAYERS.get(name, []):
			x = layer(x, clips[(other, "")], *rest)
		gain = target - level(x)
		x = [v * 10 ** (gain / 20) for v in x]
		peak = max(map(abs, x))
		path = f"{ROOT}/sfx/{name}.ogg"
		ffmpeg(["-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-af", f"alimiter=limit={PEAK}:attack=1:release=40:level=0:latency=1",
			"-c:a", "libvorbis", "-q:a", "6", path], array.array("f", x).tobytes())
		over = 20 * math.log10(peak / PEAK)
		print(f"{name:11} {len(x) / RATE:.2f} s  gain {gain:+5.1f} dB" + (f"  limited {over:.1f} dB" if over > 0 else ""))


if __name__ == "__main__":
	main()
