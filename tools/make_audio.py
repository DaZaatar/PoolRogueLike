"""The physical sounds (balls, rails, pockets, glass, coins), synthesised from scratch: numpy + scipy, ffmpeg for ogg.
Music and anything played on an instrument is in make_music.py, which shares the helpers here.
usage: python tools/make_audio.py"""
import numpy as np, os, subprocess, sys
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = f"{ROOT}/assets/audio"
SR = 44100; rng = np.random.default_rng(13)
def T(d): return np.arange(int(d * SR)) / SR
def noise(d): return rng.standard_normal(int(d * SR))
def filt(x, lo=None, hi=None, o=2):
    if lo and hi: s = butter(o, [lo, hi], "band", fs=SR, output="sos")
    elif lo: s = butter(o, lo, "high", fs=SR, output="sos")
    else: s = butter(o, hi, "low", fs=SR, output="sos")
    return sosfilt(s, x, axis=0)
def mix(*xs):
    out = np.zeros(max(len(x) for x in xs))
    for x in xs: out[:len(x)] += x
    return out
def at(x, t): return np.concatenate([np.zeros(int(t * SR)), x])
def modes(d, fs, ds, amps):
    t = T(d); return sum(a * np.sin(2 * np.pi * f * t + i) * np.exp(-t / dd) for i, (f, dd, a) in enumerate(zip(fs, ds, amps)))
def verb(x, d=1.2, wet=.25, hi=5000):
    n = int(d * SR); ir = rng.standard_normal((n, 2)) * np.exp(-np.arange(n) / SR / (d / 5))[:, None]; ir = filt(ir, hi=hi); ir /= np.sqrt((ir ** 2).sum(0))
    st = x if x.ndim == 2 else np.stack([x, x], 1); pad = np.concatenate([st, np.zeros((n, 2))])
    w = np.stack([fftconvolve(pad[:, c], ir[:, c])[:len(pad)] for c in (0, 1)], 1); return pad + w * wet
def save(name, x, peak=.85, q=5, fade=True):
    x = x / (np.abs(x).max() + 1e-9) * peak; f = 200
    x = x.copy(); ramp = np.linspace(1, 0, f) if fade else np.ones(f); x[-f:] = (x[-f:].T * ramp).T
    p = f"/tmp/{name}.wav"; wavfile.write(p, SR, (x * 32767).astype("int16"))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", str(q), f"{OUT}/{name}.ogg"], check=True); os.remove(p)
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def bell(f, d=1.2, b=1.): return modes(d, [f, f * 2.76, f * 5.4, f * 2.0], [d / 4, d / 9, d / 18, d / 6], [1, .35 * b, .15 * b, .2])

def sfx():
    for i in range(6):      # phenolic on phenolic: a very short, bright click with a little body
        k = 1 + .035 * (i - 2.5); f = [2280 * k, 3710 * k, 5420 * k, 7900 * k, 1190 * k]
        save(f"clack{i}", verb(mix(modes(.09, f, [.009, .006, .004, .002, .012], [1, .8, .55, .3, .45]), at(modes(.05, [x * 1.013 for x in f[:3]], [.006, .004, .003], [.4, .3, .2]), .0011), filt(noise(.004), 2500) * .5), .35, .10))
    for i in range(2):      # the break: many contacts inside a few milliseconds
        save(f"crack{i}", verb(mix(*[at(modes(.1, [q * rng.uniform(.9, 1.12) for q in (2300, 3700, 5400, 1200)], [.011, .007, .004, .016], [1, .8, .5, .7]) * a, d) for d, a in [(0, 1.2)] + [(abs(rng.normal(0, .035)), rng.uniform(.25, .8)) for _ in range(16)]], modes(.25, [96, 171], [.05, .03], [1.3, .7])), .7, .22), .95)
    x = noise(4.0 + .5); x = filt(x, 90, 520) + .25 * filt(noise(4.5), 900, 2600); n = int(.5 * SR); r = np.linspace(0, 1, n)     # balls running over cloth, seamless
    y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(r) + x[-n:] * np.sqrt(1 - r); save("roll", np.tile(y * (1 + .12 * np.sin(2 * np.pi * 3.25 * T(4.0))), 1), .6, 4, fade=False)
    save("chalk", mix(*[at(filt(noise(.11), 1800, 6500) * np.sin(np.pi * T(.11) / .11) ** 2 * a, d) for d, a in ((0, .7), (.13, 1), (.27, .6))]), .4)
    for i in range(3): save(f"rail{i}", mix(modes(.22, [105 + 9 * i, 190 + 12 * i, 330], [.05, .03, .015], [1, .6, .3]), filt(noise(.05), hi=700) * np.exp(-T(.05) / .012) * 1.2))
    for i in range(3):
        knock = mix(*[at(modes(.1, [560 + 160 * rng.random(), 1400 + 200 * i], [.018, .008], [1, .4]) * a, t) for t, a in [(.09, .5), (.15, .32), (.20, .2), (.26, .12)]])
        d = .9; t = T(d); run = filt(noise(d), 140, 900 - 120 * i) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .7 * np.exp(-t / .4) * (1 + .5 * np.sin(2 * np.pi * (17 - 7 * t) * t)) * .22
        save(f"pocket{i}", verb(mix(modes(.35, [92 + 6 * i, 150, 247], [.08, .06, .03], [1.2, .7, .4]), filt(noise(.08), hi=1200) * np.exp(-T(.08) / .02), knock, at(run, .22), at(modes(.08, [900, 2100], [.01, .006], [.35, .2]), .98)), .5, .16))
    save("strike", mix(modes(.12, [880, 1720, 2900, 310], [.012, .008, .005, .03], [1, .6, .3, .7]), filt(noise(.01), 800) * .6))
    save("hover", modes(.05, [1300, 2600], [.008, .005], [1, .3]), .25)
    save("click", mix(modes(.09, [520, 1040, 2300], [.02, .012, .006], [1, .5, .3]), at(modes(.05, [780], [.012], [.6]), .03)), .5)
    save("coin", mix(bell(1975, .3) * .7, at(bell(2637, .7), .07)), .5)
    save("buy", mix(*[at(bell(f, .5) * .6, i * .05) for i, f in enumerate((1318, 1760, 2093, 2637))]), .5)
    save("deny", mix(modes(.2, [150, 158, 300], [.08, .08, .04], [1, 1, .3]), at(modes(.2, [120, 127, 240], [.08, .08, .04], [1, 1, .3]), .1)), .6)
    d = 1.6; t = T(d); save("boom", verb(mix(np.sin(2 * np.pi * (38 * t + 14 * (1 - np.exp(-t * 14)))) * np.exp(-t / .35) * 1.4, filt(noise(d), hi=900) * np.exp(-t / .22), filt(noise(.05), 1000) * .5), 1.2, .3), .95)
    save("bumper", mix(bell(1046, .35, 1.3), modes(.1, [240, 480], [.03, .02], [1, .5])), .6)
    t = T(.7); save("portal", verb(np.sin(2 * np.pi * (300 * t + 60 * np.sin(2 * np.pi * 7 * t) + 500 * t ** 2)) * np.sin(np.pi * t / .7) ** 2, 1, .5), .5)
    t = T(.35); save("zap", filt(np.sign(np.sin(2 * np.pi * (900 - 1500 * t) * t)) * rng.random(len(t)), 700) * np.exp(-t / .08), .5)
    save("glass", verb(mix(*[at(bell(1800 + 4200 * rng.random(), .4, 1.5) * rng.random(), rng.random() * .16) for _ in range(26)], filt(noise(.06), 3000) * .8), .6, .2), .7)
    d = 1.7; t = T(d); f = 74 * (1 - .28 * t / d); s = np.tanh(4 * sum(np.sin(2 * np.pi * np.cumsum(f * k * (1 + .012 * np.sin(2 * np.pi * 5 * t))) / SR) / k for k in range(1, 9))); trem = .35 + .65 * np.clip(np.sin(2 * np.pi * 5.6 * t), 0, 1) ** .6
    save("scratch", verb(filt(s, 90, 1300) * trem * np.exp(-t / .9), 1.4, .45), .8)     # a low, unfriendly chuckle
    d = .9; t = T(d); save("heat", filt(noise(d), 200, 2200) * np.sin(np.pi * (t / d) ** .5) ** 2, .45)
    save("card", filt(noise(.12), 1200, 7000) * np.exp(-T(.12) / .03), .35)
    save("chop", mix(modes(.25, [130, 210, 2900, 4400], [.05, .03, .05, .04], [1.2, .8, .3, .2]), filt(noise(.05), 600) * np.exp(-T(.05) / .01)), .85)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); sfx()
