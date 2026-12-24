"""Every sound and all the music, synthesised from scratch (numpy + scipy, ffmpeg for ogg).
usage: python tools/make_audio.py [sfx|music]"""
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
def save(name, x, peak=.85, q=5):
    x = x / (np.abs(x).max() + 1e-9) * peak; f = 200
    x = x.copy(); ramp = np.linspace(1, 0, f); x[-f:] = (x[-f:].T * ramp).T
    p = f"/tmp/{name}.wav"; wavfile.write(p, SR, (x * 32767).astype("int16"))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", str(q), f"{OUT}/{name}.ogg"], check=True); os.remove(p)
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def bell(f, d=1.2, b=1.): return modes(d, [f, f * 2.76, f * 5.4, f * 2.0], [d / 4, d / 9, d / 18, d / 6], [1, .35 * b, .15 * b, .2])

def sfx():
    for i in range(4):
        k = 1 + .05 * i; save(f"clack{i}", mix(modes(.09, [2350 * k, 3900 * k, 6100 * k, 1250 * k], [.010, .006, .004, .012], [1, .8, .5, .5]), filt(noise(.006), 1500) * .5))
    for i in range(3): save(f"rail{i}", mix(modes(.22, [105 + 9 * i, 190 + 12 * i, 330], [.05, .03, .015], [1, .6, .3]), filt(noise(.05), hi=700) * np.exp(-T(.05) / .012) * 1.2))
    for i in range(3):
        rattle = sum((at(modes(.1, [620 + 90 * rng.random(), 1500], [.018, .008], [1, .4]) * a, t) for t, a in [(.09, .5), (.15, .32), (.20, .2), (.26, .12)]), np.zeros(1)) if False else mix(*[at(modes(.1, [560 + 160 * rng.random(), 1400 + 200 * i], [.018, .008], [1, .4]) * a, t) for t, a in [(.09, .5), (.15, .32), (.20, .2), (.26, .12)]])
        save(f"pocket{i}", verb(mix(modes(.35, [92 + 6 * i, 150, 247], [.08, .06, .03], [1.2, .7, .4]), filt(noise(.08), hi=1200) * np.exp(-T(.08) / .02), rattle), .4, .15))
    save("strike", mix(modes(.12, [880, 1720, 2900, 310], [.012, .008, .005, .03], [1, .6, .3, .7]), filt(noise(.01), 800) * .6))
    save("hover", modes(.05, [1300, 2600], [.008, .005], [1, .3]), .25)
    save("click", mix(modes(.09, [520, 1040, 2300], [.02, .012, .006], [1, .5, .3]), at(modes(.05, [780], [.012], [.6]), .03)), .5)
    save("tick", bell(1318, .5, .5), .5); save("mult", mix(bell(880, .7), at(bell(1318, .7), .05)), .6)
    t = T(.5); save("xmult", verb(mix(np.tanh(3 * np.sin(2 * np.pi * (110 + 330 * (t / .5) ** 2) * t)) * np.exp(-t / .2) * .5, at(bell(660, .9), .05), at(bell(1980, .9), .1)), .8, .3))
    save("slam", verb(mix(modes(.7, [55, 82, 164, 247], [.2, .15, .08, .05], [1.4, .8, .4, .3]), filt(noise(.12), hi=2500) * np.exp(-T(.12) / .025), *[at(bell(f, 1.2, .6) * .25, .02 * i) for i, f in enumerate((523, 659, 784, 1046))]), 1, .25))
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
    save("toll", verb(modes(3, [98, 196, 233, 294, 392, 523], [1.1, .8, .7, .5, .4, .25], [1, .8, .7, .4, .3, .2]), 2.4, .5), .85)
    def brass(m, d, a=1):
        t = T(d); e = np.minimum(t / .03, 1) * np.exp(-t / (d * .8)); f = hz(m) * (1 + .004 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(t * 3, 1)); ph = 2 * np.pi * np.cumsum(f) / SR; return a * e * sum(np.sin(k * ph) / k ** 1.25 for k in range(1, 10))
    seq = [(60, 0, .16), (63, .15, .16), (67, .3, .16), (72, .45, .9), (75, .45, .9), (79, .45, .9), (48, .45, .9)]
    save("win", verb(mix(*[at(brass(m, d, .5), t) for m, t, d in seq]), 1.3, .35), .75)
    seq = [(60, 0, .3), (59, .3, .3), (58, .6, .3), (57, .9, 1.4), (53, .9, 1.4), (45, .9, 1.4)]
    save("lose", verb(mix(*[at(brass(m, d, .5), t) for m, t, d in seq]), 1.6, .4), .7)
    d = .9; t = T(d); save("heat", filt(noise(d), 200, 2200) * np.sin(np.pi * (t / d) ** .5) ** 2, .45)
    save("eight", verb(mix(*[at(bell(f, 1.8, .7) * .5, i * .11) for i, f in enumerate((311, 466, 622, 932))], modes(1.5, [78, 155], [.5, .4], [1, .6])), 1.8, .45), .75)
    save("card", filt(noise(.12), 1200, 7000) * np.exp(-T(.12) / .03), .35)
    save("chop", mix(modes(.25, [130, 210, 2900, 4400], [.05, .03, .05, .04], [1.2, .8, .3, .2]), filt(noise(.05), 600) * np.exp(-T(.05) / .01)), .85)
    d = 1.4; t = T(d); save("unlock", verb(mix(*[at(bell(hz(m), 1.4, .5) * .4, i * .08) for i, m in enumerate((60, 64, 67, 71, 74, 79))]), 1.8, .5), .7)

# ---- music ---------------------------------------------------------------------------------
class Song:
    def __init__(s, bpm, bars, beats=4, swing=.64):
        s.spb = 60 / bpm; s.bars = bars; s.beats = beats; s.sw = swing; s.len = int(bars * beats * s.spb * SR); s.dry = np.zeros((s.len, 2)); s.wet = np.zeros((s.len, 2))
    def t(s, bar, beat):
        w = int(np.floor(beat)); f = beat - w; f = f / .5 * s.sw if f <= .5 else s.sw + (f - .5) / .5 * (1 - s.sw); return (bar * s.beats + w + f) * s.spb
    def add(s, x, t, g=1., pan=0., send=.3):
        i = int(max(0, t + rng.normal(0, .004)) * SR) % s.len; st = np.stack([x * np.cos((pan + 1) * np.pi / 4), x * np.sin((pan + 1) * np.pi / 4)], 1) * g * 1.3
        while len(st):    # wraps round so the loop is seamless
            n = min(len(st), s.len - i); s.dry[i:i + n] += st[:n]; s.wet[i:i + n] += st[:n] * send; st = st[n:]; i = 0
    def out(s, name, room=2.2, wet=.8, peak=.8):
        n = int(room * SR); ir = rng.standard_normal((n, 2)) * np.exp(-np.arange(n) / SR / (room / 5.5))[:, None]; ir = filt(filt(ir, hi=3800), lo=180); ir /= np.sqrt((ir ** 2).sum(0))
        w = np.stack([np.fft.irfft(np.fft.rfft(s.wet[:, c]) * np.fft.rfft(ir[:, c], s.len), s.len) for c in (0, 1)], 1)
        x = s.dry + w * wet; k = 120; h = np.stack([rng.standard_normal(s.len) for _ in (0, 1)], 1); x = x + filt(h, 1500, 6000) * .0025 * np.abs(x).max()
        x = np.tanh(x / np.percentile(np.abs(x), 99.7) * .85); p = f"/tmp/{name}.wav"; wavfile.write(p, SR, (x * peak * 32767).astype("int16"))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{name}.ogg"], check=True); os.remove(p); print(name, round(s.len / SR, 1), "s")
def bass(m, d, v=1.):
    f = hz(m); t = T(d + .12); g = np.exp(-t / (.55 + 30 / f)); x = sum(np.sin(2 * np.pi * f * k * t * (1 + .0004 * k * k)) * np.exp(-t * k * 1.7) / k ** 1.1 for k in range(1, 9)); x = x * g + filt(noise(d + .12), hi=900)[:len(t)] * np.exp(-t / .008) * .35
    e = np.minimum(t / .004, 1) * np.clip((d + .12 - t) / .1, 0, 1); return x * e * v
def ep(m, d, v=1.):
    f = hz(m); t = T(d + .4); mod = np.sin(2 * np.pi * f * t) * 1.1 * v * np.exp(-t / .5) + np.sin(2 * np.pi * f * 14 * t) * .12 * np.exp(-t / .04); e = np.minimum(t / .004, 1) * np.exp(-t / 1.5) * np.clip((d + .4 - t) / .35, 0, 1); return np.sin(2 * np.pi * f * t + mod) * e * v * (1 + .18 * np.sin(2 * np.pi * 4.6 * t))
def vibes(m, d, v=1.):
    f = hz(m); t = T(max(d, .3) + 1.3); return (np.sin(2 * np.pi * f * t) + .22 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t / .12) + .05 * np.sin(2 * np.pi * 10 * f * t) * np.exp(-t / .03)) * np.exp(-t / .7) * (1 + .35 * np.sin(2 * np.pi * 5.2 * t)) * np.minimum(t / .003, 1) * v
def trumpet(m, d, v=1.):   # muted
    t = T(d + .08); e = np.minimum(t / .035, 1) * np.clip((d + .08 - t) / .08, 0, 1); vib = 1 + .006 * np.sin(2 * np.pi * 5.3 * t) * np.clip((t - .15) * 5, 0, 1) - .02 * np.exp(-t / .03); ph = 2 * np.pi * np.cumsum(hz(m) * vib) / SR; x = sum(np.sin(k * ph) / k ** .75 for k in range(1, 14)); return filt(x, 750, 3200) * e * v
def organ(m, d, v=1.):
    f = hz(m); t = T(d + .15); e = np.minimum(t / .02, 1) * np.clip((d + .15 - t) / .14, 0, 1); return sum(a * np.sin(2 * np.pi * f * h * t * (1 + .0008 * np.sin(2 * np.pi * 6 * t)) + h) for h, a in [(.5, .5), (1, 1), (1.5, .35), (2, .7), (3, .35), (4, .4), (6, .18), (8, .2)]) * e * v * .4
def ride(v=1.): t = T(.9); return (filt(noise(.9), 6500) * np.exp(-t / .16) * .35 + modes(.9, [3170, 4410, 5630, 7210], [.3, .25, .2, .15], [.1] * 4)) * v
def brush(d=.22, v=1.): t = T(d); return filt(noise(d), 1400, 7500) * np.sin(np.pi * t / d) ** 1.5 * v * .5
def snap(v=1.): return mix(filt(noise(.14), 1200, 5000) * np.exp(-T(.14) / .035), modes(.1, [190, 330], [.03, .02], [.7, .4])) * v
def kick(v=1.): t = T(.3); return np.sin(2 * np.pi * (48 * t + 5 * (1 - np.exp(-t * 35)))) * np.exp(-t / .1) * v
def hat(v=1.): return filt(noise(.05), 7500) * np.exp(-T(.05) / .012) * v * .6
def timp(m, v=1.): return modes(1.4, [hz(m), hz(m) * 1.5, hz(m) * 2], [.5, .3, .2], [1, .5, .3]) * v

Cm, F7, G7, Ab, Db, Dh, Eb, Bb, Fm = [("Cm", 36, [58, 62, 63, 67]), ("F7", 41, [57, 60, 63, 67]), ("G7", 43, [59, 63, 65, 68]), ("Ab", 44, [60, 63, 67, 70]), ("Db", 37, [60, 63, 65, 68]), ("Dh", 38, [60, 65, 68, 72]), ("Eb", 39, [58, 62, 65, 67]), ("Bb", 46, [56, 60, 62, 67]), ("Fm", 41, [56, 60, 63, 67])]
BLUES = [0, 3, 5, 6, 7, 10]
def tones(ch): return sorted({(n % 12) for n in ch[2]} | {ch[1] % 12})
def walk(s, prog, v=1., half=False):
    cur = prog[0][1]
    for i, ch in enumerate(prog):
        nx = prog[(i + 1) % len(prog)]; root = ch[1]; T_ = [m for m in range(33, 53) if m % 12 in tones(ch)]
        if half:
            for b, m in ((0, root), (2, min(T_, key=lambda z: abs(z - root - 7)))): s.add(bass(m, s.spb * 1.8, v), s.t(i, b), .9, 0, .08)
            if rng.random() < .4: s.add(bass(nx[1] + rng.choice([-1, 1]), s.spb * .4, v * .8), s.t(i, 3.5), .9, 0, .08)
            continue
        line = [root]
        for b in (1, 2): c = [m for m in T_ if 0 < abs(m - line[-1]) <= 5] or T_; line.append(int(rng.choice(c)))
        line.append(nx[1] + int(rng.choice([-1, 1, 1])))
        for b, m in enumerate(line): s.add(bass(m, s.spb * .92, v * (1.05 if b % 2 == 0 else .9)), s.t(i, b), .9, 0, .08)
def comp(s, prog, inst, v, pats, pan=-.3, send=.35):
    for i, ch in enumerate(prog):
        for b, d in pats[rng.integers(len(pats))]:
            for k, m in enumerate(ch[2]): s.add(inst(m, d * s.spb, v * rng.uniform(.8, 1)), s.t(i, b) + k * .006, .3, pan + k * .1, send)
def melody(s, bars, inst, v, base, dens, scale=BLUES, key=0, pan=.3, send=.6, motif_len=2):
    pool = [base + o + n for o in (0, 12) for n in scale]; pos = len(pool) // 2; motifs = []
    for _ in range(3):
        mo = []; b = float(rng.choice([0, .5, 1]))
        while b < motif_len * s.beats - 1:
            d = float(rng.choice([.5, .5, 1, 1.5, 2])); 
            if rng.random() < dens: mo.append((b, d, int(rng.choice([-2, -1, -1, 1, 1, 2]))))
            b += d
        motifs.append(mo)
    for i, bar in enumerate(bars):
        for b, d, st in motifs[[0, 0, 1, 0, 2, 0, 1, 2][i % 8]]:
            pos = min(len(pool) - 1, max(0, pos + st)); s.add(inst(pool[pos] + key, d * s.spb * .95, v * rng.uniform(.75, 1)), s.t(bar, b), .33, pan, send)
def kit(s, style, bars):
    for i in range(bars):
        if style == "brush":
            for b in range(s.beats): s.add(brush(s.spb * .7, .55 if b % 2 else .35), s.t(i, b), .35, .15, .2)
            for b in (1, 3): s.add(hat(.8), s.t(i, b), .3, .3, .1)
            if i % 4 == 3: s.add(snap(.4), s.t(i, 3.5), .3, 0, .3)
        elif style == "swing":
            for b in (0, 1, 1.5, 2, 3, 3.5): s.add(ride(1 if b in (1, 3) else .7), s.t(i, b), .22, .35, .15)
            for b in (1, 3): s.add(hat(1), s.t(i, b), .4, -.2, .1)
            for b in (0, 2): s.add(kick(.5), s.t(i, b), .5, 0, .05)
            for b in (.5, 1.5, 2.5, 3.5):
                if rng.random() < .28: s.add(snap(rng.uniform(.25, .5)), s.t(i, b), .4, -.1, .25)
        elif style == "march":
            for b in (0, 1.5, 2): s.add(kick(1), s.t(i, b), .8, 0, .1)
            for b in (1, 3): s.add(snap(.9), s.t(i, b), .5, 0, .4)
            for b in np.arange(0, 4, .5): s.add(hat(.8 if b % 1 else .5), s.t(i, b), .4, .3, .1)
            if i % 4 == 3:
                for b in (3, 3.25, 3.5, 3.75): s.add(snap(.5 + b * .1), s.t(i, b), .4, 0, .3)
def music():
    slow = [[(0, 3.4)], [(0, 1.4), (2.5, 1.2)], [(.5, 2.4)]]; stab = [[(.5, .4), (2.5, .4)], [(1.5, .6)], [(0, .5), (1.5, .4), (3, .5)], [(1, .3), (3.5, .4)]]
    p = [Cm, Fm, Cm, Cm, Fm, Fm, Cm, Ab, Dh, G7, Cm, G7]; p = (p + p)
    s = Song(76, 24); walk(s, p, half=True); comp(s, p, ep, .8, slow); kit(s, "brush", 24); melody(s, range(0, 24, 2), vibes, .75, 60, .5); s.out("music_bar", 2.8, .9)
    p = ([Cm, F7, Cm, Cm, Fm, F7, Cm, Eb, Ab, G7, Cm, G7]) * 3
    s = Song(116, 36); walk(s, p); comp(s, p, ep, .7, stab); kit(s, "swing", 36); melody(s, range(4, 20, 2), vibes, .7, 60, .55); melody(s, range(22, 36, 2), trumpet, .55, 60, .5, pan=.1); s.out("music_table", 1.8, .6)
    p = ([Cm, Db, Cm, G7, Fm, Db, Ab, G7]) * 4
    s = Song(138, 32, swing=.6); walk(s, p, 1.1); comp(s, p, organ, .55, stab, -.2, .4); kit(s, "swing", 32); melody(s, range(4, 32, 2), trumpet, .6, 60, .6, [0, 1, 3, 5, 7, 8, 11], pan=.15); s.out("music_boss", 1.8, .6)
    p = ([Cm, Cm, Db, Cm, Ab, Fm, Dh, G7]) * 4
    s = Song(150, 32, swing=.5)
    for i, ch in enumerate(p):
        for b in np.arange(0, 4, .5): s.add(bass(ch[1] + (12 if b % 1 else 0), s.spb * .42, 1.1), s.t(i, b), .85, 0, .05)
        s.add(timp(ch[1], .9), s.t(i, 0), .5, 0, .5)
        for m in ch[2] + [ch[1], ch[1] + 12]: s.add(organ(m, s.spb * 3.6, .7), s.t(i, 0), .2, -.1, .6)
        if i % 8 >= 4 or i >= 16:
            ar = sorted(ch[2]) + [ch[2][0] + 12]
            for j, b in enumerate(np.arange(0, 4, .5)): s.add(organ(ar[[0, 1, 2, 3, 4, 3, 2, 1][j]] + 12, s.spb * .4, .5), s.t(i, b), .22, .35, .5)
    kit(s, "march", 32); melody(s, range(8, 32, 2), trumpet, .65, 60, .6, [0, 1, 3, 5, 7, 8, 11], pan=.1); s.out("music_scratch", 3, .8)
os.makedirs(OUT, exist_ok=True); w = sys.argv[1:] or ["sfx", "music"]
if "sfx" in w: sfx()
if "music" in w: music()
