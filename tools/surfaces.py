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
rust = np.clip((coarse + grain * .5 - 4.1) / 1.9, 0, 1)
tile("paint", 193 + coarse * 7 + grain * 6 - 85 * rust, rust + grain / 19,
     np.stack((1 + rust, 1 - rust * .3, 1 - rust * .45), axis=2))
wood = field(4, 95) + field(8, 320) * .5
seam = (y % 64 < 2)
tile("timber", 162 + 24 * wood - 82 * seam + grain * 5, wood / 14 - seam * .4)
joint = (y % 32 < 3) | ((x + (y // 32) * 48) % 128 < 3)
tile("brick", stone * .85 + joint * 60, grain / 18 - joint * .45)
diamond = abs(x % 64 - 32) + abs(y % 64 - 32)
tile("paper", 208 - 24 * (abs(diamond-32)<2) - 48 * (diamond<7) + coarse * 7 + grain * 7, grain / 52)

# X=0 is the road centre in world triplanar coordinates.
lateral = (x + 256) % 512 - 256
wander = 9*np.sin(y*np.pi/256) + 4*np.sin(y*np.pi/64)
distance = abs(abs(lateral - wander) - 73) + coarse*.82
rut = np.exp(-(distance/13)**2)
tread = rut * (np.sin(y*.98 + abs(lateral)*.51)>0)
mud = np.clip(field(6,15)*.36+.56,0,1)
packed = np.exp(-(lateral / 169)**4)
prints = np.zeros_like(mud)
for i in range(13):
    xp = 13*(-1)**i + rng.uniform(-5,5) + 24*np.sin(i*.48)
    yp = i*38 + 18
    for offset, length in [(0,6),(8,3)]:
        prints += np.exp(-((lateral-xp)/5)**4 - ((y-yp-offset)/length)**4)
height = coarse*.13 + grain*.045 - rut*1.6 - prints*.8 - tread*.14
tile("tracks", 227 + coarse*6 + grain*6 - packed*19 - rut*(32+mud*43)
     - tread*11 - prints*39, height)
weave = np.cos(x*np.pi/2)*np.cos(y*np.pi/2)
tile("cloth", 182 + weave*24 + grain*10 + coarse*4, weave*.1+grain*.052)
tile("lime", 206 + field(9)*5 + field(49,6)*4 + grain*5, grain/46)
tile("grain", 181 + field(90,4)*10 + field(220,7)*7 + grain*2, grain/80)
