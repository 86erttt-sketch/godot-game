"""Original window atlas used on opaque panes. No third-party inputs."""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "assets/materials/exterior/glazing"
rng = np.random.default_rng(170317)
W, H = 384, 320
x = np.linspace(0, 1, W)[None, :, None]
y = np.linspace(0, 1, H)[:, None, None]


def noise(w, h):
    a = rng.normal(128, 35, size=(h, w)).clip(0, 255).astype("uint8")
    return np.asarray(Image.fromarray(a).resize((W, H), Image.Resampling.BICUBIC))[:, :, None]/35.-3.65


def fade(lo, hi, t):
    s = ((t-lo)/(hi-lo)).clip(0, 1)
    return s*s*(3-2*s)


def pane(i):
    # Dark apartment shapes reflected across the street through dusty glass.
    sky = (1.1-y*.53)*np.array([61, 76, 93])
    roof = fade(.08,.09,y-.07*i+.04*x-.023*noise(9,1))
    block = fade(.36,.32,np.abs((x*3.32+.11*i)%1-.5))*fade(.28,.23,np.abs((y*4+.07*i)%1-.5))
    outside = sky*(1-.44*roof)+block*roof*(4+noise(4,4)*6)
    grain = noise(W,H)
    dirt = noise(19,17)*.027 + noise(140,4)*.016+grain*.018
    bevel = np.minimum(np.minimum(x,1-x),np.minimum(y,1-y))
    border = fade(0,.09,bevel)*.63+.37
    folds = x*(37+4*i)+.08*noise(40,1)+.15*np.sin(y*5+1)
    drape = .81+.23*np.cos(folds)+.10*np.cos(2.1*folds)+dirt
    cut = np.abs(x-(.48+.1*np.sin(i)))-.025*np.sin(4*y+.32)
    curtain = fade(.12+i%3*.08,.13+i%3*.08,cut)
    if i in (3,5):
        curtain = 1-fade(.56,.58,y+.02*np.cos(folds))
    # Reflected sky, curtains, distant warm bulbs. Mask sits inside the frame,
    # with a wide dark gutter to prevent emission bleeding into adjacent panes.
    outside = outside*(1+dirt)+curtain*drape*[.5,1.5,1.,.85][i%4]*17
    out = outside * border
    if i >= 4:
        cone = np.exp(-3*(x-.28-.17*(i%3))**2-1.6*(y-.27)**2)
        falloff = (.48+cone*.8)*(.97-.4*curtain*drape)
        net = np.cos(x*193+y*5)*np.sin(y*131)*.05 if i != 6 else 0.
        sill = .72-.48*fade(.81,.99,y+.136*noise(11,5))
        bulb = np.array([[249,190,124],[237,174,109],[241,206,155],[153,184,196]])[i-4]
        lit = bulb*border*(sill*falloff+net+dirt)
    else:
        lit = np.zeros_like(out)
    return np.concatenate([out,lit],2)


def main():
    OUT.mkdir(exist_ok=True, parents=True)
    grid = np.vstack([np.hstack([pane(i+j) for i in range(4)]) for j in [0,4]])
    for name, image in zip(["glass", "glow"],np.split(grid,2,2)):
        Image.fromarray(image.clip(0,255).astype("uint8")).save(OUT/(name+".jpg"),quality=94,subsampling=0)


if __name__ == "__main__":
    main()
