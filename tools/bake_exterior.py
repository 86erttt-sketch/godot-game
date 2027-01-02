#!/usr/bin/env python3
"""Offline CC0 surface bake. Run after audit_part3 on the verified source tree.

Not needed by the editor or CI. Outputs only game derivatives, never the inbox.
The receipt records every input map consumed by each of the output triplets.
"""
import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/materials/exterior"
DOC = ROOT / "docs/part03"
SEED = 170317
F = np.float32
TAU = 2 * np.pi
LANCZOS = Image.Resampling.LANCZOS


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def clip(t):
    return np.clip(t, 0., 1.)


def smooth(lo, hi, t):
    x = clip((t-lo)/(hi-lo))
    return x*x*(3-2*x)


def mix(a, b, t):
    return a+(b-a)*t


def rgb(v):
    return np.array(v, dtype=F)


def gray(a):
    return a.mean(axis=2, keepdims=True)


def unit(v):
    return v / np.maximum(1e-6, np.sqrt((v*v).sum(axis=2, keepdims=True)))


def slope(h):
    # Increasing image V is down, +Y in a GL normal is up.
    return np.concatenate((np.roll(h, 1, 1)-np.roll(h, -1, 1),
                           np.roll(h, -1, 0)-np.roll(h, 1, 0), np.zeros_like(h)), 2)


class Tile:
    def __init__(self, bank, name, size, metres, strength, specular=.28):
        self.bank = bank
        self.name = name
        self.used = {}
        self.width, self.height = size
        self.metres = metres
        self.strength = strength
        self.specular = specular
        self.u = (np.arange(self.width, dtype=F)[None, :, None]+.5)/self.width
        self.v = (np.arange(self.height, dtype=F)[:, None, None]+.5)/self.height
        self.rng = np.random.default_rng(SEED+sum(name.encode()))

    def get(self, num, role):
        folder, asset = self.bank[num]
        aliases = {"arm": "_arm_", "color": "_Color.", "gl": "_NormalGL.",
                   "r": "_Roughness.", "ao": "_AmbientOcclusion.", "mask": "_Opacity."}
        if asset["provider"] == "Poly Haven":
            aliases.update(color="_diff_", gl="_nor_gl_")
        m, = (f for f in asset["files"] if aliases[role] in f["path"])
        file = folder / "assets" / m["path"]
        if not file.resolve().is_relative_to(folder.resolve()) or digest(file) != m["sha256"]:
            raise ValueError(file)
        self.used[m["path"]] = [num, role, m["sha256"]]
        return Image.open(file)

    def sample(self, num, role, tiles=(1, 1), shift=(0, 0)):
        im = self.get(num, role)
        w, h = self.width // tiles[0], self.height // tiles[1]
        assert w <= im.width and h <= im.height, (self.name, num, w, h)
        im = im.convert("L" if role in ("r", "ao", "mask") else "RGB")
        a = np.asarray(im.resize((w, h), LANCZOS), dtype=F).reshape(h, w, -1)/255
        # Wrap instead of clamping the last pixel of a non-divisible tile.
        yi = ((np.arange(self.height)+shift[1])*tiles[1]*h//self.height) % h
        xi = ((np.arange(self.width)+shift[0])*tiles[0]*w//self.width) % w
        return a[yi[:, None], xi]

    def source(self, num, tiles=(1, 1), shift=(0, 0)):
        def read(role):
            return self.sample(num, role, tiles, shift)
        color, normal = read("color"), read("gl")*2-1
        if num in (2, 78):
            # Photogrammetry contains a persistent tilt. Centre X/Y before blending.
            normal[:, :, :2] -= normal[:, :, :2].mean((0, 1), dtype=np.float64)
        if self.bank[num][1]["provider"] == "Poly Haven":
            arm = read("arm")
            ao = arm[:, :, :1]
            rough = arm[:, :, 1:2]
            metal = arm[:, :, 2:] if num in (14, 16) else 0.
        else:
            rough = read("r")
            ao = read("ao") if num in (18, 22, 24) else 1.
            metal = 0.
        # Only indirect occlusion. Avoid multiplying baked dark albedo again.
        ao = 1-(1-ao)*(.18 if num in (2, 9, 78) else .48)
        return color, unit(normal), ao, rough, metal

    def noise(self, x, y):
        # Periodic, C1-continuous value field in tile coordinates.
        v = self.rng.uniform(-1, 1, (y, x)).astype(F)
        a, b = self.u*x, self.v*y
        i, j = a.astype(int), b.astype(int)
        p = smooth(0, 1, a-i.astype(F))
        q = smooth(0, 1, b-j.astype(F))
        return mix(mix(v[j, i], v[j, (i+1)%x], p),
                   mix(v[(j+1)%y, i], v[(j+1)%y, (i+1)%x], p), q)

    def write(self, color, normal, ao, rough, metal=0, turn=False):
        arm = np.stack(np.broadcast_arrays(ao, rough, metal), axis=-1).reshape(color.shape)
        receipt = {"size": [self.width, self.height], "metres": self.metres,
                   "normal": self.strength, "specular": self.specular,
                   "inputs": self.used, "maps": {}}
        directory = OUT / self.name
        directory.mkdir(parents=True, exist_ok=True)
        for role, data in (("color", color), ("nor_gl", unit(normal)*.5+.5), ("arm", arm)):
            if turn:
                # Grain follows U. Exchange tangent-space axes when rotating planks.
                data = np.rot90(data)
                if role == "nor_gl":
                    data = np.stack((1-data[:, :, 1], data[:, :, 0], data[:, :, 2]), -1)
                receipt["size"] = [self.height, self.width]
            assert np.isfinite(data).all()
            dst = directory / (self.name+"_"+role+".jpg")
            Image.fromarray(np.rint(clip(data)*255).astype("uint8")).save(
                dst, quality=94 if role != "arm" else 92, subsampling=0)
            receipt["maps"][role] = {"file": dst.relative_to(ROOT).as_posix(), "sha256": digest(dst)}
        print(self.name, receipt["size"], receipt["metres"], flush=True)
        return receipt


def loose_snow(t, tiles):
    grain, n, ao, r, _ = t.source(2, tiles)
    # Snow 03 contains exposed green grass. Retain granular relief, limit dark holes.
    c = .695+.267*gray(grain)+.021*t.noise(8, 8)
    return c*rgb([.985, .996, 1]), n, ao, .78+.19*r


def powder(t):
    return t.write(*loose_snow(t, (1,1)))


def fracture(field):
    # One texel = 4.7–4.9 mm on the road. The local gradient estimates
    # distance to a repair joint, keeping the groove narrow on slow slopes.
    grad = slope(field)
    distance = 2*np.abs(field) / np.maximum(.001, np.hypot(grad[:,:,:1],grad[:,:,1:2]))
    return smooth(1.7,.26,distance)


def road(t):
    x = (t.u-.5)*t.metres[0]
    z = t.v*t.metres[1]
    s, sn, sa, sr, _ = t.source(18, (3, 5))
    raw, kn, ka, kr, _ = t.source(78, (2, 3))
    churn = gray(raw)
    fine = t.noise(192, 256)
    grain = t.rng.normal(size=churn.shape).astype(F)
    mottled = t.noise(16, 28)*.45 + t.noise(53, 80)*.32 + fine*.2 + grain*.09
    ridge = t.noise(7, 9)*.25 + mottled*.3
    colour = .52*gray(s) + .33*churn + .145 + mottled*.063
    packed = colour * rgb([.99, 1, 1])
    bend = .083*np.sin(t.v*TAU+.2)+.041*np.sin(t.v*TAU*3)
    q = x-bend
    tyre = np.abs(q)-.766
    # Sidewalls, a worn secondary rut and broken transverse tread compression.
    jitter = .024*t.noise(7, 53)+.014*t.noise(23, 115)+.017*grain
    d = np.abs(tyre+jitter)
    width = .148 + .043*t.noise(6, 14) + .034*np.sin(3*x+TAU*t.v)
    track = smooth(.21,-.04,d-width+.145)
    old = smooth(.19,.022,np.abs(np.abs(q+.34)-.745+jitter))*(.45+.32*t.noise(4, 15))
    wheel = np.maximum(track, old)
    shoulder = smooth(2.16,3.28,np.abs(x)+ridge)
    rubbed = smooth(.45,-.17,d-width+.08)*.62+.36*wheel
    # Intermittent chevrons and grooves in the compressed snow. Patterns
    # dissolve into coarse ice away from the latest pair of tracks.
    tread = smooth(.1,.74,np.cos(TAU*(z*13+np.abs(tyre)*5.3+q*1.35+.057*fine)))
    groove = smooth(.013,.005,np.abs(np.abs(tyre)-.06+.0019*grain))
    tread = np.maximum(tread,groove)*smooth(.144,.079,d)*(.64+.36*t.noise(8,18))
    wet = clip(rubbed + .57*old + .05) * (.923+.075*t.noise(5,7))
    cover = smooth(.08,.58,churn*.36+.26+ridge + .52*shoulder-.43*wet + .13*tread)
    asphalt, an, aa, ar, _ = t.source(22,(2,3))
    damage, dn, da, dr, _ = t.source(6,(2,3))
    boundary = t.noise(3,4)-.39+.061*t.noise(24,22)+.024*t.noise(73,107)+.009*fine
    patch = smooth(-.017,.017,boundary)
    joint = fracture(boundary)
    stress = t.noise(7,10)+.14*t.noise(32,44)+.05*t.noise(111,157)+.019*fine
    cracked = np.maximum(joint,fracture(stress)*patch*.86)
    asphalt = mix(asphalt, gray(damage)*rgb([1.12,1.12,1.14]), patch)
    iced, ice_n, _, ir, _ = t.source(29,(4,6))
    ice = smooth(.26,.69,wet*.72+ridge-.06+old*.11)*.82
    stone = mix(asphalt*.94+.046, .32+gray(iced)*rgb([.39,.43,.47]),ice)
    reveal = smooth(.11,.84,wet)*(1.-cover)*(.94-.43*ice)
    damage_depth = cracked*reveal
    c = mix(stone, packed, cover)+.016*grain+.064*tread-.24*damage_depth
    n = mix(mix(an,dn,patch),ice_n,ice)
    n = mix(n,mix(kn,sn,.48),cover)
    n += slope(cover*.35+.46*tread-.20*track+churn*.17-.66*damage_depth)
    ao = mix(mix(aa,da,patch),mix(sa,ka,.35),cover)*(1-.44*damage_depth)
    r = mix(mix(.25+.64*ar,.25+.65*dr,patch), .23+.57*ir, ice)
    # Drifted dust at the outer edge is made from the same material as
    # the bank. Mask, roughness and normal are baked, including on Low.
    edge = smooth(1.95,2.7,np.abs(x)+.64*ridge+.042*grain)
    maps = (c,n,ao,mix(r,.57+.32*sr+.07*kr,cover))
    return tuple(mix(a,b,edge) for a,b in zip(maps,loose_snow(t,(3,4))))


def walk(t, lane, lane_data):
    snow, sn, sa, sr, _ = t.source(18,(1,3))
    ice, inn, _, ir, _ = t.source(29,(1,3))
    concrete, cn, ca, cr, _ = t.source(24,(1,3))
    edge = (2*np.abs(t.u-.5))**2
    flakes = t.rng.normal(0, .064, size=sr.shape).astype(F)
    patch = t.noise(4,11)*.42 + t.noise(13,38)*.19 + t.noise(39,126)*.13 + flakes
    cut = smooth(.97,.996,np.abs(np.cos(TAU*2*t.v)))**3
    bare = smooth(.29,.72,patch+.18-edge*.34)
    glaze = smooth(.03,.4,patch+.27-edge*.38)*(1-bare)
    c = mix(snow-.059+flakes*.67, .30+gray(ice)*rgb([.42,.46,.49]),glaze)
    c = mix(c,concrete*1.05+.075-.19*cut,bare)
    n = mix(mix(sn,inn,glaze),cn,bare)+slope(.27*bare-.23*cut*bare)
    path = (c, n, mix(sa,ca,bare), mix(mix(.62+.32*sr,.29+.6*ir,glaze),.35+.59*cr,bare))
    verge = smooth(.21,.71,edge+patch*.47)
    path = tuple(mix(a,b,verge) for a,b in zip(path,loose_snow(t,(1,2))))
    # Left half = footpath. Right half = apron, turned so U points up the
    # carriageway. Match the first row of the road exactly at world z=2.
    # A hand-shovelled, slightly meandering end to the ruts, not a straight cut.
    z = t.u*2.1-.05
    x = (0.5-t.v)*6.8
    blend = smooth(.91,1.93,z+patch*.47+t.noise(4,5)*.16)
    blend = mix(blend,1.,smooth(1.82,1.99,z))
    ii = ((x+3.6)*lane.width/7.2).astype(int) % lane.width
    jj = (z*lane.height/10.).astype(int) % lane.height
    combined = []
    for i, (walk_map, road_map) in enumerate(zip(path,lane_data)):
        part = road_map[jj[:,:,0],ii[:,:,0]]
        if i == 1:
            part = np.stack((-part[:,:,1],part[:,:,0],part[:,:,2]),2)
        combined.append(np.concatenate([walk_map, mix(walk_map,part,blend)],axis=1))
    t.used.update(lane.used)
    t.width *= 2
    t.metres = (4.2,6.15)
    return t.write(*combined)


def panels(t):
    # Four bays. Assign by integer cell UVs so the run-off always starts at a sill.
    c, cn, ca, cr, _ = t.source(8, (1, 1))
    dust, dn, da, dr, _ = t.source(38, (3, 2))
    pl, pn, _, pr, _ = t.source(9, (2, 2))
    x = ((t.u*2) % 1-.5)*4
    h = 3.4-((t.v*2) % 1)*3
    # Reuse the coarse cast mineral grain but suppress the source's decorative relief.
    dirt = t.noise(24, 14)*.046 + t.noise(97, 27)*.032 + t.noise(267, 7)*.023
    broken = t.noise(68,52)*.31+t.noise(152,114)*.25+t.noise(372,249)*.22
    stain = np.zeros_like(c[:, :, :1])
    for i, num in enumerate([39,40,40,39]):
        x0, y0 = (i%2)*1024, (i//2)*768
        w, depth = [574,548,515,535][i], [180,111,120,155][i]
        mask = t.get(num, "mask").convert("L").resize((w,depth),LANCZOS)
        if num == 40:
            mask = mask.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        if i >= 2:
            mask = mask.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        m = np.asarray(mask, dtype=F)/255
        edge = clip(np.sin(np.linspace(0,np.pi,w,dtype=F)))**.38
        yf = y0+577
        stain[yf:yf+depth, x0+(1024-w)//2:x0+(1024-w)//2+w, 0] = m*edge
    joint_dist = np.minimum(2-np.abs(x),1.5-np.abs(h-1.9))
    rim = joint_dist + broken*.014
    seam = smooth(.029, .008,rim)
    seal = smooth(.008,0,rim)
    chips = smooth(.05,-.28,broken + .3 + joint_dist*1.5)
    drip = smooth(.051,.0,np.abs(np.abs(x)-.91)+.025*broken)
    drip *= smooth(.45,1.15,h)*(h<1.15)
    reveal = np.maximum(np.abs(x)-.92, np.abs(h-1.88)-.846)
    ao = 1.-.36*smooth(.18,-.02,reveal) - .20*smooth(.13,.015,joint_dist)
    new = smooth(.43,.55,t.noise(5,4)+.41*broken)
    paint = mix(.47*c + .34*dust + .12 + .05*gray(pl),pl*.83+.098,new)
    tone = mix(gray(paint),paint,.48)+dirt
    tone *= 1-.41*seam+.12*seal-.14*chips-.35*stain-.22*drip
    tone -= .06*smooth(.095,0,reveal)
    n = mix(cn*.37+dn*.63,pn,new)+slope(.51*seam+.23*chips)*-1
    return t.write(tone,n,ca*da*ao,mix(cr*.5+dr*.5,.39+pr*.56,new)-.1*stain)


def plinth(t):
    c,n,a,r,_ = t.source(38,(2,1))
    mask = np.asarray(t.get(40,"mask").convert("L"), dtype=F)[:, :, None]/255
    tide = np.concatenate([mask, np.zeros_like(mask)])
    water = smooth(.18,.48,t.v+.11*t.noise(7,5)+.068*t.noise(115,6))
    tint = mix(rgb([.97,.95,.91]),rgb([.56,.69,.72]),smooth(.04,.064,t.v))
    salt = smooth(.21,.38,tide+.12*t.noise(46,23))
    return t.write(c*tint*(1-.26*water)+salt*.123,n,a,r-.22*water)


def simple(t, num):
    c,n,a,r,m = t.source(num)
    if num == 9:
        r = .35+.59*r
    if num == 16:
        c *= rgb([1.05,1.15,1.15])
        r = .27+.70*r
    if num in (14, 15):
        c = mix(gray(c),c,.69)
    if num == 24:
        c = c*1.23+.09
        r = .24+.74*r
    if num == 35:
        c = c*rgb([.80,.68,.56])
        r = .22+.75*r
    return t.write(c,n,a,r,m,turn=num==35)


def bake(src):
    bank = {}
    for part in ("03","04"):
        root = src / part
        for a in json.loads((root/"MANIFEST.json").read_text())["assets"]:
            bank[a["number"]] = (root,a)
    maps = {}
    for name,func,size,metres,strength,specular in (
            ("ruts",road,(1536,2048),(7.20,10),.59,.34),
            ("pavement",walk,(512,1536),(2.1,6.15),.38,.30),
            ("powder",powder,(1024,1024),(2.78,2.78),.23,.18),
            ("panels",panels,(2048,1536),(8,6),.61,.21),
            ("base",plinth,(1024,512),(3.6,1.8),.44,.27),
            ("render",9,(1024,1024),(2.75,2.75),.49,.26),
            ("redbrick",10,(512,512),(2.96,3.15),.49,.24),
            ("wear",14,(512,512),(1.1,1.1),.62,.31),
            ("paintbrick",15,(512,512),(1.9,1.49),.46,.22),
            ("sheet",16,(512,512),(2.15,2.15),.73,.33),
            ("cement",24,(512,512),(1.6,1.6),.40,.28),
            ("boards",35,(512,392),(1.3,1.7),.44,.26)):
        t = Tile(bank,name,size,metres,strength,specular)
        if func == road:
            lane = t
            lane_data = road(lane)
            maps[name] = t.write(*lane_data)
        elif func == walk:
            maps[name] = walk(t,lane,lane_data)
            del lane_data
        else:
            maps[name] = simple(t,func) if isinstance(func,int) else func(t)
    DOC.mkdir(exist_ok=True,parents=True)
    (DOC/"bake.json").write_text(json.dumps(maps, indent=2, ensure_ascii=False)+"\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("verified_source",type=Path,help="Audited 03/ and 04/ directories")
    bake(parser.parse_args().verified_source)
