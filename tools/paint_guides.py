"""Paints the guide pictures: the goal's ground light, the trail that points the way, and the round
picture frame over the goal. Run: audio_gen/.venv-chatterbox/bin/python -I tools/paint_guides.py"""
import numpy as np
from PIL import Image, ImageFilter

N = 1024
OUT = "assets/ui/"
y, x = np.mgrid[0:N, 0:N] / (N / 2) - 1.0
r, a = np.hypot(x, y), np.arctan2(y, x)


def smooth(lo, hi, v):
    t = np.clip((v - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def save(name, alpha, size, soft=2.0, colour=(255, 184, 52)):
    img = np.zeros((N, N, 4), np.uint8)
    img[..., :3] = colour
    img[..., 3] = np.clip(alpha, 0, 1) * 255
    Image.fromarray(img).filter(ImageFilter.GaussianBlur(soft)).resize((size, size), Image.LANCZOS).save(OUT + name)


# The goal: a sun drawn in light. A ring, sixteen petals round it and a soft pool in the middle,
# so it reads by its shape in grey too.
petal = np.abs(np.cos(a * 8)) ** 0.8
long = 0.72 + 0.22 * petal
rays = smooth(0.66, 0.69, r) * (1 - smooth(long - 0.02, long + 0.02, r)) * smooth(0.68, 0.86, petal)
ring = smooth(0.46, 0.49, r) * (1 - smooth(0.55, 0.58, r))
pool = 0.10 * (1 - smooth(0.0, 0.95, r))
save("goal_light.png", np.maximum(np.maximum(rays * 0.85, ring), pool) * (0.72 + 0.28 * smooth(0.95, 0.4, r)), 512, 7.0)

# The way there: three arrowheads, the furthest the clearest (up in the picture is forwards).
trail = np.zeros((N, N))
for k, power in enumerate((0.55, 0.78, 1.0)):
    tip = 0.42 - k * 0.52
    d = y - tip - np.abs(x) * 0.62
    band = smooth(-0.02, 0.02, d) * (1 - smooth(0.20, 0.24, d)) * (1 - smooth(0.50, 0.56, np.abs(x)))
    trail = np.maximum(trail, band * power)
save("way_light.png", trail, 512, 9.0)

# The frame of the floating picture: cream linen in a wooden ring with a small point below.
wood = Image.open("assets/materials/wood/albedo.jpg").convert("RGB").resize((N, N))
w = np.asarray(wood, float) * 1.35
cy = y + 0.14
q = np.hypot(x, cy)
disc = 1 - smooth(0.80, 0.81, q)
point = (1 - smooth(0.0, 0.012, np.abs(x) - (0.97 - y) * 0.9)) * smooth(0.5, 0.51, y) * (1 - smooth(0.96, 0.97, y))
shape = np.maximum(disc, point)
bevel = 0.72 + 0.5 * np.clip(-(x + cy) * 0.7 * np.sign(q - 0.73) * 0.5 + 0.5, 0, 1)
img = np.clip(w * bevel[..., None], 0, 255)
inside = (1 - smooth(0.655, 0.665, q))[..., None]
linen = np.array([252, 243, 220]) * (0.86 + 0.14 * smooth(0.66, 0.52, q))[..., None]
img = img * (1 - inside) + linen * inside
Image.fromarray(np.dstack([img, shape * 255]).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(OUT + "goal_frame.png")
