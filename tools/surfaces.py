"""Rebuild original seamless 512px material tiles (optional NumPy + Pillow)."""
from pathlib import Path
import numpy as np
from PIL import Image

out = Path(__file__).resolve().parents[1] / "assets/textures"
out.mkdir(exist_ok=True, parents=True)
rng = np.random.default_rng(317)
y, x = np.mgrid[:512, :512]


def field(w, h=None):
    u, v = x * w / 512, y * (h or w) / 512
    a = rng.standard_normal((h or w, w))
    i, j = u.astype(int), v.astype(int)
    s, t = u - i, v - j
    return sum(a[(j + b) % len(a), (i + c) % w] *
               (t if b else 1 - t) * (s if c else 1 - s)
               for b in (0, 1) for c in (0, 1))


def tile(name, base, relief, tint=(1, 1, 1)):
    rgb = base[:, :, None] * np.array(tint)
    Image.fromarray(rgb.clip(0, 255).astype("uint8")).save(out / (name + ".png"))
    dx, dy = [np.roll(relief, 1, axis=k) - np.roll(relief, -1, axis=k) for k in (1, 0)]
    n = np.stack((dx, -dy, np.ones_like(dx)), axis=2)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n + 1) * 127.5).astype("uint8")).save(out / (name + "_normal.png"))


coarse = sum(field(2**i) for i in range(2, 7))
grain = field(256) + field(512)
pits = np.maximum(0, grain - 1.65)
stone = 182 + coarse * 11 + grain * 15 - pits * 32 + 11 * field(64, 5)
tile("stone", stone, stone / 190)
tile("snow", 226 + coarse * 6 + grain * 6, coarse / 5 + grain / 22)
rust = np.clip((coarse + grain * .5 - 1.1) / 1.6, 0, 1)
tile("paint", stone + 14 - 85 * rust, rust + grain / 19,
     np.stack((1 + rust, 1 - rust * .3, 1 - rust * .45), axis=2))
wood = field(4, 95) + field(8, 320) * .5
seam = (y % 64 < 2)
tile("timber", 162 + 24 * wood - 82 * seam + grain * 5, wood / 14 - seam * .4)
joint = (y % 32 < 3) | ((x + (y // 32) * 48) % 128 < 3)
tile("brick", stone * .85 + joint * 60, grain / 18 - joint * .45)
diamond = abs(x % 64 - 32) + abs(y % 64 - 32)
tile("paper", 208 - 24 * (abs(diamond-32)<2) - 48 * (diamond<7) + coarse * 7 + grain * 7, grain / 52)
