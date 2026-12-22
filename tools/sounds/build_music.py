#!/usr/bin/env python3
"""Plays the game's own music and its little musical signs into audio/music/ and audio/sfx/.

    python3 tools/sounds/build_music.py <Meta-open-sound checkout>   (needs numpy scipy soundfile pyloudnorm)

The tunes are written below: a bar is "note:beats note:beats ...", "-" rests. A nylon guitar and a piano play
them, both from the Meta Open Sound samples (CC0). The signs (chime, soft, ...) are played on the same guitar
and piano and stand in C, so they never clash with each other.
"""
import pathlib
import sys

import numpy as np
from build_sounds import RATE, ROOT, level, load, save
from scipy.signal import fftconvolve

NAMES = ["C", "Cs", "D", "Ds", "E", "F", "Fs", "G", "Gs", "A", "As", "B"]
STRINGS = [("LowE", 40, 59), ("A", 45, 63), ("D", 50, 68), ("G", 55, 73), ("B", 59, 77), ("HighE", 64, 83)]
RNG = np.random.default_rng(7)
SAMPLES = {}
META = pathlib.Path(".")


def midi(name):
    return NAMES.index(name[:-1]) + 12 * (int(name[-1]) + 1)


def sample(instrument, note):
    """One note, about equally loud all over the instrument. The guitar's highest notes are the piano's."""
    if note > 78:
        instrument = "piano"
    key = (instrument, note)
    if key not in SAMPLES:
        name = f"{NAMES[note % 12]}{note // 12 - 1}"
        if instrument == "guitar":
            string = [s for s, low, high in STRINGS if low <= note <= high][-1]
            path = f"meta-nylon-guitar/ogg/INSGuitarNylon_String{string}_Vel01Finger_{name}_01.ogg"
        else:
            path = f"meta-piano/ogg/INSPiano_Vel02_{name}_01.ogg"
        x = load(META / "systems/instruments" / path, True)[:, 0]
        x = x[max(0, np.argmax(np.abs(x) > np.abs(x).max() * 0.05) - 60) :]
        x = in_tune(x, note)
        SAMPLES[key] = x / np.sqrt((x[: RATE // 2] ** 2).mean())
    return SAMPLES[key]


def in_tune(x, note):
    """The guitar was recorded up to a third of a semitone flat: each note is measured and put right."""
    want = 440 * 2 ** ((note - 69) / 12)
    part = x[2000 : 2000 + RATE]
    loud = np.abs(np.fft.rfft(part * np.hanning(len(part)), 2**18))
    hz = np.fft.rfftfreq(2**18, 1 / RATE)
    near = (hz > want * 0.97) & (hz < want * 1.03)
    ratio = want / hz[near][loud[near].argmax()]
    return np.interp(np.arange(0, len(x) - 1, ratio), np.arange(len(x)), x)


class Song:
    def __init__(self, seconds):
        self.mix = np.zeros((int((seconds + 4) * RATE), 2))
        self.seconds = seconds

    def play(self, instrument, note, at, long, loud, pan=0.0):
        """`long`: how long the note is held; then it dies away softly."""
        x = sample(instrument, note)
        held, off = int(long * RATE), int(0.35 * RATE)
        x = x[: held + off].copy()
        tail = min(off, max(0, len(x) - held))
        if tail:
            x[-tail:] *= np.cos(np.linspace(0, np.pi / 2, tail)) ** 2
        a = max(0, int((at + RNG.normal(0, 0.006)) * RATE))
        x = x[: len(self.mix) - a] * loud * RNG.uniform(0.9, 1.08)
        self.mix[a : a + len(x), 0] += x * np.cos((pan + 1) * np.pi / 4)
        self.mix[a : a + len(x), 1] += x * np.sin((pan + 1) * np.pi / 4)

    def write(self, path, lufs, room=0.16):
        n = int(1.6 * RATE)
        hall = RNG.normal(size=(n, 2)) * np.exp(-np.linspace(0, 7, n))[:, None]
        # A soft, dark room: neighbouring samples are averaged.
        hall = np.apply_along_axis(lambda c: np.convolve(c, np.ones(12) / 12, "same"), 0, hall)
        wet = np.stack([fftconvolve(self.mix[:, c], hall[:, c])[: len(self.mix)] for c in (0, 1)], axis=1)
        x = self.mix + wet * room * np.sqrt((self.mix**2).mean() / (wet**2).mean())
        x = x[: int((self.seconds + 2.5) * RATE)]
        fade = int(np.clip(self.seconds / 2, 0.1, 1.5) * RATE)
        x[-fade:] *= np.linspace(1, 0, fade)[:, None]
        save(path, level(x, lufs), 0.35)


CHORDS = {
    "C": ["C3", "G3", "C4", "E4"], "Am": ["A2", "E3", "A3", "C4"], "Dm": ["D3", "A3", "D4", "F4"],
    "F": ["F2", "C3", "A3", "C4"], "E": ["E2", "B2", "Gs3", "B3"], "G": ["G2", "D3", "B3", "D4"],
    "Em": ["E2", "B2", "G3", "B3"], "D": ["D3", "A3", "D4", "Fs4"], "A": ["A2", "E3", "A3", "Cs4"],
    "Bm": ["B2", "Fs3", "B3", "D4"],
}  # fmt: skip
## Which string of the chord is plucked when: (beat, string).
WALTZ = [(0, 0), (1, 2), (1.5, 3), (2, 1), (2.5, 2)]
JIG = [(0, 0), (1, 2), (2, 3), (3, 1), (4, 2), (5, 3)]
LULLABY = [(0, 0), (1, 1), (2, 2)]
DANCE = [(0, 0), (0.5, 2), (0.5, 3), (1, 1), (1.5, 2), (1.5, 3)]


def perform(path, beat, beats, chords, plucks, tune, voices, lufs):
    """`voices`: for each bar, which instrument sings; a second voice only answers softly."""
    song = Song(len(tune) * beats * beat)
    for bar, (chord, line) in enumerate(zip(chords, tune)):
        at = bar * beats * beat
        for when, string in plucks:
            loud = 0.055 if string == 0 else 0.038
            song.play("guitar", midi(CHORDS[chord][string]), at + when * beat, (beats - when) * beat, loud, -0.25)
        when = 0.0
        for item in line.split():
            note, long = item.split(":")
            if note != "-":
                loud = 0.085 if when == 0.0 else 0.072
                song.play(voices[bar], midi(note), at + when * beat, float(long) * beat, loud, 0.2)
            when += float(long)
    song.write(ROOT / "audio/music" / f"{path}.ogg", lufs)


def village():
    a = ["A4:1 C5:1 E5:1", "E5:2 D5:.5 C5:.5", "D5:1 F5:1 D5:1", "C5:1.5 B4:.5 A4:1",
         "A4:1 C5:1 F5:1", "E5:2 D5:.5 C5:.5", "B4:1 D5:.5 C5:.5 B4:1", "A4:3"]  # fmt: skip
    b = ["G5:1.5 E5:.5 C5:1", "D5:2 B4:1", "C5:1.5 D5:.5 E5:1", "B4:3",
         "A4:1 C5:1 F5:1", "E5:1.5 D5:.5 C5:1", "D5:1 F5:1 A5:1", "Gs4:1 B4:1 E5:1"]  # fmt: skip
    ca, cb = "Am Am Dm Am F C E Am".split(), "C G Am Em F C Dm E".split()
    voices = ["guitar"] * 8 + ["piano"] * 8 + ["guitar"] * 8 + ["piano"] * 8
    perform("village", 60 / 84, 3, ca + ca + cb + ca, WALTZ, a + a + b + a, voices, -20)


def england():
    a = ["B4:2 D5:1 G5:3", "E5:2 D5:1 C5:3", "B4:2 D5:1 B4:2 G4:1", "A4:3 D5:3",
         "B4:2 D5:1 G5:3", "E5:2 Fs5:1 G5:2 E5:1", "D5:2 B4:1 A4:2 Fs4:1", "G4:6"]  # fmt: skip
    b = ["G5:2 Fs5:1 E5:3", "E5:2 D5:1 C5:3", "D5:2 B4:1 G4:2 B4:1", "A4:6",
         "G5:2 Fs5:1 E5:2 B4:1", "C5:2 D5:1 E5:3", "D5:2 C5:1 B4:2 A4:1", "G4:6"]  # fmt: skip
    ca, cb = "G C G D G C D G".split(), "Em C G D Em C D G".split()
    voices = ["piano"] * 8 + ["guitar"] * 8 + ["piano"] * 8 + ["guitar"] * 8
    perform("england", 0.345, 6, ca + ca + cb + ca, JIG, a + a + b + a, voices, -20)


def night():
    a = ["E5:2 G5:1", "C5:3", "A4:1 C5:1 F5:1", "D5:3", "E5:2 G5:1", "A5:2 G5:1", "F5:1 D5:1 B4:1", "C5:3"]
    b = ["A5:2 G5:1", "E5:3", "F5:2 E5:1", "C5:3", "A4:1 C5:1 F5:1", "E5:2 C5:1", "D5:2 B4:1", "D5:3"]
    ca, cb = "C Am F G C F G C".split(), "F C Dm Am F C G G".split()
    perform("night", 60 / 66, 3, ca + cb + ca, LULLABY, a + b + a, ["piano"] * 24, -21)


def festival():
    a = ["Fs5:.5 A5:.5 Fs5:.5 D5:.5", "G5:.5 B5:.5 G5:1", "E5:.5 G5:.5 E5:.5 Cs5:.5", "D5:1 Fs5:1"]
    b = ["Fs5:.5 A5:.5 Fs5:.5 D5:.5", "G5:.5 Fs5:.5 E5:.5 G5:.5", "Fs5:.5 E5:.5 D5:.5 Cs5:.5", "D5:2"]
    c = ["D5:.5 Fs5:.5 B5:1", "B5:.5 A5:.5 G5:1", "Fs5:.5 A5:.5 Fs5:.5 D5:.5", "E5:2"]
    d = [a[0], a[1], "E5:.5 Fs5:.5 G5:.5 Cs5:.5", "D5:2"]
    chords = "D G A D D G A D Bm G D A D G A D".split()
    perform("festival", 60 / 112, 2, chords, DANCE, a + b + c + d, ["piano"] * 16, -20)


def signs():
    """[instrument, note, when, how loud]"""
    def rise(notes, gap):
        both = [["guitar", n, i * gap, 0.08] for i, n in enumerate(notes)]
        return both + [["piano", n, i * gap, 0.05] for i, n in enumerate(notes)]

    played = {
        "chime_1": rise(["C5", "E5", "G5"], 0.09), "chime_2": rise(["E5", "G5", "C6"], 0.09),
        "chime_3": rise(["G4", "C5", "E5"], 0.09),
        "soft_1": [["guitar", "E4", 0, 0.08], ["guitar", "G4", 0.16, 0.06]],
        "soft_2": [["guitar", "G4", 0, 0.08], ["guitar", "A4", 0.16, 0.06]],
        "door_song_1": rise(["G4", "C5", "E5", "G5", "C6"], 0.11),
        "sparkle_1": [["piano", n, i * 0.07, 0.06] for i, n in enumerate(["G5", "C6", "E6", "G6", "E6", "C7"])],
        "tap_1": [["guitar", "C5", 0, 0.08]], "tap_2": [["guitar", "D5", 0, 0.08]],
        "tap_3": [["guitar", "E5", 0, 0.08]],
    }  # fmt: skip
    for name, notes in played.items():
        last = max(n[2] for n in notes)
        short = name.startswith("tap")
        song = Song(last + (0.0 if short else 0.9))
        for instrument, note, at, loud in notes:
            song.play(instrument, midi(note), at, 0.08 if short else 0.9, loud)
        song.mix = song.mix[: int((last + (0.45 if short else 1.6)) * RATE)]
        song.write(ROOT / "audio/sfx" / f"{name}.ogg", -20, 0.1)

    # A drop of water for a press, and a soft spring for a bump.
    t = np.arange(int(0.11 * RATE)) / RATE
    for i, high in enumerate([880.0, 960.0, 800.0]):
        pitch = 340 + (high - 340) * np.minimum(1, t / 0.07) ** 1.6
        x = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.minimum(1, t / 0.004) * np.exp(-t * 30)
        save_sign(f"pop_{i + 1}", x)
    t = np.arange(int(0.6 * RATE)) / RATE
    pitch = 170 - 50 * t + 45 * np.exp(-t * 5) * np.sin(2 * np.pi * 13 * t)
    turn = 2 * np.pi * np.cumsum(pitch) / RATE
    spring = (np.sin(turn) + 0.35 * np.sin(2 * turn) + 0.12 * np.sin(3 * turn)) * np.exp(-t * 7)
    thump = 0.8 * np.sin(2 * np.pi * 75 * t) * np.exp(-t * 28)
    save_sign("boing_1", (spring + thump) * np.minimum(1, t / 0.004))


def save_sign(name, x):
    x[-RATE // 100 :] *= np.linspace(1, 0, RATE // 100)
    save(ROOT / "audio/sfx" / f"{name}.ogg", level(x[:, None], -20), 0.4)


if __name__ == "__main__":
    META = pathlib.Path(sys.argv[1])
    village()
    england()
    night()
    festival()
    signs()
