#!/usr/bin/env python3
"""Cuts the game's recorded sounds out of their CC0 sources, listed in tools/sounds/sounds.csv.

    python3 tools/sounds/build_sounds.py <folder with the source files>   (needs numpy scipy soundfile pyloudnorm)

Each row: out (under audio/), source file, start and longest length in seconds, loudness (LUFS), low_pass (Hz,
0 = none), loop ("" = plays once, "mono" or "stereo" = a seamless loop). All one-shots come out equally loud,
so how loud a sound is in the game is decided in one place: game/core/sfx.gd. Also writes audio/CREDITS.md.
"""
import csv
import pathlib
import sys

import numpy as np
import pyloudnorm
import soundfile
from scipy.signal import butter, resample_poly, sosfiltfilt

ROOT = pathlib.Path(__file__).resolve().parents[2]
RATE = 44100
PEAK = 10 ** (-3 / 20)
## A recording is over once it stays this far (dB) below its loudest moment.
QUIET = 34.0
CROSSFADE = 2.0


def load(path, mono):
    x, rate = soundfile.read(path, always_2d=True)
    if mono:
        x = x.mean(axis=1, keepdims=True)
    elif x.shape[1] == 1:
        x = np.repeat(x, 2, axis=1)
    g = np.gcd(rate, RATE)
    return resample_poly(x, RATE // g, rate // g, axis=0)


def save(path, x, quality):
    """In small pieces: libsndfile crashes when it gets a long Vorbis file at once."""
    path.parent.mkdir(parents=True, exist_ok=True)
    with soundfile.SoundFile(path, "w", RATE, x.shape[1], format="OGG", subtype="VORBIS", compression_level=1 - quality) as f:
        for i in range(0, len(x), RATE):
            f.write(x[i : i + RATE])


def level(x, lufs):
    """Equally loud, but never a peak above -3 dB; short sounds are measured as the ear adds them up."""
    pad = max(0, int(RATE * 0.5) - len(x))
    loud = pyloudnorm.Meter(RATE).integrated_loudness(np.pad(x, ((0, pad), (0, 0))))
    x = x * 10 ** ((lufs - loud) / 20)
    return x * min(1.0, PEAK / np.abs(x).max())


def once(x, start, seconds):
    x = x[int(start * RATE) : int((start + seconds) * RATE)]
    step = RATE // 100
    n = len(x) // step
    loud = 20 * np.log10(np.sqrt((x[: n * step].reshape(n, -1) ** 2).mean(axis=1)) + 1e-9)
    last = np.nonzero(loud > loud.max() - QUIET)[0][-1] + 1
    x = x[: min(len(x), last * step + RATE // 20)].copy()
    up, down = RATE // 250, min(len(x) // 3, int(RATE * 0.12))
    x[:up] *= np.linspace(0, 1, up)[:, None]
    x[-down:] *= (np.cos(np.linspace(0, np.pi, down)) / 2 + 0.5)[:, None]
    return x


def loop(x, start, seconds):
    fade = int(min(CROSSFADE, seconds / 4) * RATE)
    a, n = int(start * RATE), int(seconds * RATE)
    out = x[a : a + n].copy()
    k = np.linspace(0, np.pi / 2, fade)[:, None]
    # What comes after the end fades out over the beginning, so the end runs on into the start.
    out[:fade] = out[:fade] * np.sin(k) + x[a + n : a + n + fade] * np.cos(k)
    return out


def main():
    raw = pathlib.Path(sys.argv[1])
    credits = {}
    for row in csv.DictReader((ROOT / "tools/sounds/sounds.csv").open(encoding="utf-8")):
        x = load(raw / row["source"], row["loop"] != "stereo")
        x = sosfiltfilt(butter(2, 50, "high", fs=RATE, output="sos"), x, axis=0)
        if float(row["low_pass"]):
            x = sosfiltfilt(butter(1, float(row["low_pass"]), fs=RATE, output="sos"), x, axis=0)
        cut = loop if row["loop"] else once
        x = level(cut(x, float(row["start"]), float(row["seconds"])), float(row["lufs"]))
        path = ROOT / "audio" / (row["out"] + ".ogg")
        save(path, x, 0.3)
        credits.setdefault((row["page"], row["title"], row["author"]), []).append(row["out"].split("/")[-1])
    lines = (ROOT / "tools/sounds/credits_head.md").read_text(encoding="utf-8")
    for (page, title, author), names in credits.items():
        lines += f"| {', '.join(names)} | {title} | {author} | {page} |\n"
    (ROOT / "audio/CREDITS.md").write_text(lines, encoding="utf-8")


if __name__ == "__main__":
    main()
