"""Original mono Foley, loops and synthetic radio transmission. NumPy only."""
from pathlib import Path
import wave
import numpy as np

out = Path(__file__).resolve().parents[1] / "assets/audio"
out.mkdir(exist_ok=True, parents=True)
rng = np.random.default_rng(1978)
rate = 22050


def time(seconds):
    return np.arange(round(seconds * rate)) / rate


def tone(t, f):
    return np.sin(2 * np.pi * t * f)


def band(t, f, width):
    hz = np.fft.rfftfreq(len(t), 1 / rate)
    noise = np.fft.rfft(rng.standard_normal(len(t)))
    a = np.fft.irfft(noise * np.exp(-((hz-f)/width)**2), n=len(t))
    return a / np.std(a)


def save(name, a):
    fade = min(220, len(a)//4)
    a[:fade] *= np.linspace(0, 1, fade)
    a[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(out / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, rate, 0, "NONE", ""))
        stream.writeframes((a / np.max(abs(a)) * 22000).astype("<i2").tobytes())


t = time(9)
save("wind", band(t, 110, 75) + band(t, 570, 190)*(.23+.16*tone(t, 2/9))
     + band(t, 395, 11) * .16 * (1+tone(t, 1/9)))
save("room", band(t, 80, 60) + .25*tone(t, 100) + .4*band(t, 380, 110))
save("drone", tone(t, 55) + .29*tone(t, 55+2/9) + .2*tone(t, 82+1/3))
t = time(4)
save("radio", band(t, 1660, 930) * (.5+.25*tone(t, 2)) + .3*tone(t, 100)
     + .14*tone(t, 715 + 3*tone(t, .5)))
t = time(2.4)
save("signal", (.5+.43*tone(t, 3.2))*np.sin(np.pi*t/2.4)**2 *
     (band(t, 810, 410) + .52*band(t, 480, 28) + .38*band(t, 1320, 52) + tone(t, 180)))
t = time(.98)
save("door", band(t, 185, 90)*np.exp(-15*t) + .43*band(t, 940, 50)*np.sin(np.pi*t)**4
     + band(t, 110, 55)*np.exp(-28*abs(t-.68)))
t = time(.44)
save("snow", (band(t, 2810, 1620)*(.46+.31*tone(t, 41)) + band(t, 276, 195)) *
     (np.exp(-9*t)+.47*np.exp(-18*abs(t-.17))))
save("floor", band(t, 126, 87)*(np.exp(-15*t)+.36*np.exp(-35*abs(t-.14))) +
     .34*band(t, 860, 330)*np.exp(-26*t))
t = time(.18)
for name, f in [("click", 970), ("torch", 470), ("switch", 1730)]:
    save(name, (band(t, f, 580)+tone(t, f/2))*(np.exp(-80*t)+.5*np.exp(-82*abs(t-.075))))

# Timber footfall, a radiator cooling and a distant swing pivot.
t = time(.48)
save("wood", (band(t, 230, 120) + .5*tone(t, 153))*np.exp(-17*t)
     + .33*band(t, 470, 48)*np.exp(-14*abs(t-.15)))
t = time(.65)
save("pipe", (tone(t, 625)+.33*tone(t, 1450))*np.exp(-19*t)
     + .28*band(t, 260, 100)*np.exp(-10*abs(t-.22)))
t = time(1.6)
save("pivot", np.sin(np.pi*t/1.6)**3 * (band(t, 630, 31)
     + tone(t, 480 + 10*tone(t, .7)) + .3*band(t, 1810, 130)))
