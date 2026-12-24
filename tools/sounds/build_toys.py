#!/usr/bin/env python3
"""Makes the sounds of the toys out of nothing: splash, plip (a step in a puddle), the creak of the swing and
the clack of the push-along duck's wings.

    python3 tools/sounds/build_toys.py   (needs numpy scipy soundfile pyloudnorm)
"""
import numpy as np
from build_sounds import RATE, ROOT, level, save
from scipy.signal import butter, sosfilt


def band(x, low, high):
    return sosfilt(butter(2, [low, high], "band", fs=RATE, output="sos"), x)


def bubble(out, at, high, long, loud):
    """One drop falls in: a short tone that slides up while the bubble closes."""
    t = np.arange(int(long * RATE)) / RATE
    pitch = high * (1 + 0.55 * (t / long) ** 2)
    x = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t * 5 / long) * np.minimum(1, t / 0.002)
    a = int(at * RATE)
    out[a : a + len(x)] += loud * x[: len(out) - a]


def water(rng, seconds, body, drops, low):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    hiss = rng.standard_normal(n)
    if body:
        # The water parts with a deep slap, stands up, and falls back as a shower.
        out += 1.1 * band(hiss, 180, 900) * np.exp(-t * 17) * np.minimum(1, t / 0.006)
        out += 0.75 * band(hiss, 900, 5200) * np.exp(-((t - 0.10) ** 2) / 0.006)
        rough = np.interp(t * 100, np.arange(int(seconds * 100) + 2), rng.random(int(seconds * 100) + 2))
        out += 0.5 * band(hiss, 1500, 7500) * rough**2 * np.exp(-((t - 0.36) ** 2) / 0.03)
        out += 0.5 * np.sin(2 * np.pi * (95 * t - 40 * t**2)) * np.exp(-t * 20)
    else:
        out += 0.55 * band(hiss, 700, 4200) * np.exp(-t * 48) * np.minimum(1, t / 0.003)
    for _ in range(drops):
        at = rng.uniform(0.02, seconds * (0.75 if body else 0.4))
        bubble(out, at, rng.uniform(low, low * 3.4), rng.uniform(0.022, 0.06), rng.uniform(0.05, 0.24) * (1 - 0.6 * at / seconds))
    return out


def creak(rng, seconds, low):
    """Rope turning on wood: many tiny slips, slower at the end, through the beam's own tones."""
    n = int(seconds * RATE)
    clicks = np.zeros(n)
    at = 0.02
    while at < seconds - 0.06:
        clicks[int(at * RATE)] = rng.uniform(0.6, 1.0)
        at += rng.uniform(0.9, 1.1) / (low * (1.25 - 0.6 * at / seconds))
    out = sum(k * band(clicks, f * 0.93, f * 1.07) for f, k in ((430, 1.0), (910, 0.7), (1650, 0.35)))
    t = np.arange(n) / seconds / RATE
    return out * np.sin(np.pi * t) ** 0.8


def clack(rng, low):
    """A wooden wing drops back on its cam: two small knocks close together."""
    t = np.arange(int(0.22 * RATE)) / RATE
    out = np.zeros(len(t))
    for at, loud in ((0.004, 0.6), (0.062, 1.0)):
        k = np.maximum(0, t - at)
        for f, share, fast in ((low, 1.0, 60), (low * 2.62, 0.5, 95), (low * 4.9, 0.25, 150)):
            out += loud * share * np.sin(2 * np.pi * f * rng.uniform(0.98, 1.02) * k) * np.exp(-k * fast)
        out += loud * 0.25 * band(rng.standard_normal(len(t)) * (t >= at) * np.exp(-k * 320), 1200, 6000)
    return out


def write(name, x, quality=0.4):
    fade = RATE // 30
    x[-fade:] *= np.linspace(1, 0, fade)
    save(ROOT / "audio/sfx" / f"{name}.ogg", level(x[:, None], -20), quality)


if __name__ == "__main__":
    for i in range(3):
        rng = np.random.default_rng(20 + i)
        write(f"splash_{i + 1}", water(rng, 0.95, True, 26, 420 - 40 * i))
        write(f"plip_{i + 1}", water(rng, 0.24, False, 5, 620 + 90 * i))
        write(f"clack_{i + 1}", clack(rng, 540 + 50 * i))
        if i < 2:
            write(f"creak_{i + 1}", creak(rng, 0.55, 62 + 9 * i))
