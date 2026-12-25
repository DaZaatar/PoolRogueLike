"""The band. Writes every track and every played sound, with real recorded instruments from FluidR3 GM (MIT).
needs: numpy, scipy, ffmpeg, fluidsynth and fluid-soundfont-gm (apt). usage: python tools/make_music.py [track ...]

One tune runs through all of it: the one you whistled in the car. Every regular plays it their own way, Old Scratch
has it upside down, and only the way out plays it plain. Everything is in C, so the scoring chimes always fit.
Tracks that play over a table come in two layers: name.ogg, and name_hot.ogg which fades in when the 8 wakes."""
import numpy as np, os, struct, subprocess, sys, tempfile
from multiprocessing import Pool
from scipy.io import wavfile
from make_audio import SR, OUT, T, at, bell, filt, modes, noise, save, verb
SF = os.environ.get("SF2", "/usr/share/sounds/sf2/FluidR3_GM.sf2")
rng = np.random.default_rng(8)

# ---- the tune: (scale degree, beats). Four phrases of two bars -------------------------------
TUNE = [[(-3, 1), (1, 1), (2, .5), (3, 1.5), (2, 1), (1, 1), (-3, 2)],
        [(-3, 1), (1, 1), (2, .5), (3, 1.5), (4, 1), (3, 1), (2, 2)],
        [(5, 1.5), (4, .5), (3, 1), (1, 1), (4, 1.5), (3, .5), (2, 1), (-1, 1)],
        [(-3, 1), (1, 1), (2, .5), (3, .5), (2, 1), (1, 4)]]
MINOR = {-3: -5, -1: -1, 1: 0, 2: 2, 3: 3, 4: 5, 5: 7}
MAJOR = {**MINOR, 3: 4}
DEVIL = {-3: 7, -1: 1, 1: 0, 2: -1, 3: -4, 4: -5, 5: -7}      # upside down
def tune(scale=MINOR, k=1., phrases=(0, 1, 2, 3)):
    """[(beat, semitones from C, beats)]"""
    out = []; b = 0
    for p in phrases:
        for d, l in TUNE[p]: out.append((b, scale[d], l * k)); b += l * k
    return out

# ---- harmony ---------------------------------------------------------------------------------
Q = dict(s=[0, 4, 7, 10], m6=[3, 7, 9, 14], m7=[3, 7, 10, 14], m=[0, 3, 7, 12], M=[0, 4, 7, 12], d7=[4, 10, 13, 19], s7=[4, 10, 14, 21], M7=[4, 7, 11, 14], h7=[3, 6, 10, 12], o7=[0, 3, 6, 9], M6=[4, 7, 9, 14])
PC = dict(C=0, Db=1, D=2, Eb=3, E=4, F=5, Gb=6, G=7, Ab=8, A=9, Bb=10, B=11)
def ch(s): r, q = s.split(":"); return PC[r], Q[q], q
def prog(t): return [[ch(c) for c in bar.split()] for bar in t.split("|")]
A_MIN = "C:m6|G:d7|C:m6|F:m6 G:d7|Ab:M7|D:h7 G:d7|C:m6 G:d7|C:m6"
B_MIN = "F:m7|Bb:s7|Eb:M7|Ab:M7|D:h7|G:d7|C:m7|G:d7"
D_MIN = "C:m F:m|G:d7 C:m|C:m F:m|Ab:M G:d7|F:m|G:d7|C:m G:d7|C:m"      # fits the tune and its mirror image at once
A_MAJ = "C:M|G:s|C:M|F:M G:s|A:m|F:M G:s|C:M G:s|C:M"
KEY = [0, 2, 3, 5, 7, 8, 11]; BLUE = [0, 3, 5, 6, 7, 10]

class Track:
    def __init__(s, bpm, bars, beats=4, swing=.5, wobble=0., seed=1):
        s.spb = 60 / bpm; s.bars, s.beats, s.sw, s.wob = bars, beats, swing, wobble; s.n = int(round(bars * beats * s.spb * SR)); s.L = s.n / SR; s.st = {}; s.r = np.random.default_rng(seed); s.extra = []
    def part(s, name, prg, lvl, pan=0., send=.2, hot=False, drums=False, lead=False, lo=None, hi=None, bend=0.):
        s.st[name] = dict(prg=prg, lvl=lvl, pan=pan, send=send, hot=hot, drums=drums, lead=lead, lo=lo, hi=hi, bend=bend, ev=[])
    def t(s, bar, beat):
        w = np.floor(beat + 1e-6); f = beat - w; f = f / .5 * s.sw if f <= .5 else s.sw + (f - .5) / .5 * (1 - s.sw); x = (bar * s.beats + w + f) * s.spb
        return x + s.wob * np.sin(2 * np.pi * x / s.L * round(s.bars / 4))
    def n_(s, name, bar, beat, m, d, v=80, late=0.):
        a = s.t(bar, beat) + late + abs(s.r.normal(0, .006)); s.st[name]["ev"].append((a, int(m), max(.05, d * s.spb), int(np.clip(v + s.r.normal(0, 5), 12, 127))))
    def play(s, name, bar, notes, base, v=88, leg=.95, late=.0, orn=0.):
        for b, m, d in notes:
            if orn and d >= 1 and s.r.random() < orn: s.n_(name, bar, b - .12 if b else 0, base + m + (1 if s.r.random() < .5 else -1), .12, v - 22, late); 
            s.n_(name, bar, b, base + m, d * leg, v + (6 if b % s.beats == 0 else 0), late)
    def chord_at(s, p, bar, beat): c = p[bar % len(p)]; return c[min(len(c) - 1, int(beat // (s.beats / len(c))))]
    def comp(s, name, p, bars, pats, c=60, v=62, strum=.008, leg=.9, tri=False):
        prev = [c - 6, c - 1, c + 3, c + 8]
        for i in bars:
            for b, d in pats[s.r.integers(len(pats))]:
                r, q, _ = s.chord_at(p, i, b); best = None
                if tri: q = [0, 3 if 3 in q else 4, 6 if 6 in q else 7, 0]        # pads stay out of the way
                for k in range(len(q)):
                    x = sorted([(r + o) % 12 for o in q]); x = x[k:] + [y + 12 for y in x[:k]]
                    for o in range(3, 7):
                        z = [y + 12 * o for y in x]; cost = sum(abs(a - e) for a, e in zip(z, prev)) + .5 * abs(np.mean(z) - c) * 2
                        if best is None or cost < best[0]: best = (cost, z)
                prev = best[1]
                for k, m in enumerate(prev): s.n_(name, i, b, m, d * leg, v + s.r.integers(-6, 7) + (4 if k == len(prev) - 1 else 0), k * strum)
    def walk(s, name, p, bars, v=88, two=False):
        last = 40
        for i in bars:
            c = p[i % len(p)]; nx = p[(i + 1) % len(p)][0]
            def near(pc, to): return min((m for m in range(28, 52) if m % 12 == pc % 12), key=lambda m: abs(m - to) + (3 if m > 47 else 0))
            for j, (r, q, _) in enumerate(c):
                half = len(c) == 2; root = near(r, last); span = s.beats // len(c)
                if two:
                    s.n_(name, i, j * span, root, span * .9 if half else 1.8, v); last = root
                    if not half:
                        f = near(r + q[1] if q[1] in (6, 7) else r + 7, root); s.n_(name, i, 2, f, 1.4, v - 8); last = f
                        if s.r.random() < .45: s.n_(name, i, 3.5, near(nx[0], f) + s.r.choice([-1, 1]), .4, v - 14)
                    continue
                seq = [root]; tones = [(r + o) % 12 for o in q] + [r]
                for b in range(1, span - 1): seq.append(min((m for m in range(max(28, seq[-1] - 6), min(50, seq[-1] + 7)) if m % 12 in tones and m not in seq), key=lambda m: s.r.random(), default=root))
                target = near(nx[0] if j == len(c) - 1 else c[j + 1][0], seq[-1]); seq.append(target + s.r.choice([-1, 1]))
                for b, m in enumerate(seq): s.n_(name, i, j * span + b, m, .92, v + (5 if b % 2 == 0 else 0))
                if s.r.random() < .22: s.n_(name, i, j * span + 1.5, seq[1], .3, v - 24)
                last = seq[-1]
    def solo(s, name, p, bars, lo, hi, v=84, dens=.8, scale=KEY):
        """Two-bar phrases: chord tones on the beat, steps between, a held last note, room to breathe."""
        R = [[0, .5, 1, 1.5, 2, 3, 3.5, 4, 5], [.5, 1, 2, 2.5, 3, 3.5, 4], [1, 1.5, 2, 2.5, 3, 4, 4.5, 5], [0, 1.5, 2, 3.5, 4, 5.5], [2, 2.5, 3, 3.5, 4, 4.5, 5, 6], [0, .5, 1, 2, 4, 4.5, 5]]
        bars = list(bars); m = (lo + hi) // 2; d = 1; rh = None
        for k in range(0, len(bars) - 1, 2):
            if s.r.random() > dens and k: continue
            if rh is None or (k // 2) % 2 == 0: rh = [b for b in R[s.r.integers(len(R))] if b < 2 * s.beats - 1]
            for j, b in enumerate(rh):
                bar = bars[k] + int(b // s.beats); r, q, _ = s.chord_at(p, bar, b % s.beats); tones = {(r + o) % 12 for o in q}; on = b % 1 == 0 or j == len(rh) - 1
                if m > hi - 4: d = -1
                elif m < lo + 4: d = 1
                elif s.r.random() < .25: d = -d
                ok = [x for x in range(lo, hi + 1) if x != m and (x % 12 in tones if on else x % 12 in scale or x % 12 in tones)]
                m = min(ok, key=lambda x: abs(x - (m + d * (3 if on else 2))) + s.r.random() * 1.5)
                gap = (rh[j + 1] - b) if j + 1 < len(rh) else 1.8
                s.n_(name, bar, b % s.beats, m, min(gap, 1.8) * .92, v + (8 if b % 1 else 0))
    def drum(s, name, bars, pat, fill=None):
        """pat: {key: [(beat, vel, chance)]}"""
        for i in bars:
            use = fill if fill and i % 8 == 7 else pat
            for k, hits in use.items():
                for h in hits:
                    if s.r.random() <= (h[2] if len(h) > 2 else 1): s.n_(name, i, h[0], k, .2, h[1])

# ---- rendering -------------------------------------------------------------------------------
def vlq(n):
    o = [n & 127]; n >>= 7
    while n: o.insert(0, n & 127 | 128); n >>= 7
    return bytes(o)
def synth(ev, prg, dur, drums=False, lead=False, bend=0., period=1.):
    """ev: (time s, midi, length s, velocity). Returns stereo audio."""
    c = 9 if drums else 0; q = [(0, 0, bytes([0xC0 | c, prg]))]
    for t, m, d, v in ev:
        t = max(0, t); q += [(t, 2, bytes([0x90 | c, m, v])), (t + d, 1, bytes([0x80 | c, m, 0]))]
        if lead:        # breath in, then vibrato on the long ones
            q += [(t, 1, bytes([0xB0 | c, 1, 0])), (t, 1, bytes([0xB0 | c, 11, 104]))] + [(t + min(d, .5) * k / 5, 3, bytes([0xB0 | c, 11, 104 + int(4.6 * k)])) for k in range(1, 6)]
            if d > .45: q += [(t + .28 + .06 * k, 3, bytes([0xB0 | c, 1, 14 * k])) for k in range(1, 4)]
    if bend:
        for t in np.arange(0, dur, .04): x = int(8192 + 8191 * bend / 200 * np.sin(2 * np.pi * t / period)); q.append((t, 0, bytes([0xE0 | c, x & 127, x >> 7])))
    q.sort(key=lambda e: (e[0], e[1])); b = b""; last = 0
    for t, _, x in q: k = int(t * 1920); b += vlq(k - last) + x; last = k
    b += vlq(int(max(0, dur * 1920 - last))) + b"\xff\x2f\x00"
    with tempfile.TemporaryDirectory() as D:
        open(D + "/a.mid", "wb").write(b"MThd" + struct.pack(">IHHH", 6, 0, 1, 960) + b"MTrk" + struct.pack(">I", len(b) + 7) + b"\x00\xff\x51\x03\x07\xa1\x20" + b)
        subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-g", ".5", "-r", str(SR), "-O", "float", "-T", "wav", "-F", D + "/a.wav", SF, D + "/a.mid"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        p = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", D + "/a.wav", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], check=True, capture_output=True).stdout
    x = np.frombuffer(p, "<f4").reshape(-1, 2).astype(float); n = int(dur * SR); return np.concatenate([x, np.zeros((max(0, n - len(x)), 2))])[:n]
def kw(x):      # roughly what the ear weighs: less bass, a little more presence
    return filt(x, lo=90) + .5 * filt(x, lo=1800)
def level(x):   # loudness of the parts where it's actually playing, dB
    n = int(.4 * SR); y = kw(x); e = np.array([(y[i:i + n] ** 2).mean() for i in range(0, len(y) - n, n // 2)]); e = e[e > e.max() * .02]; return 10 * np.log10(e.mean() + 1e-12)
def room(x, d=1.9, circ=True, seed=4):
    r = np.random.default_rng(seed); n = int(d * SR); t = np.arange(n) / SR; ir = np.zeros((n, 2))
    for lo, hi, dd in ((150, 600, 1.), (600, 2400, .85), (2400, 7000, .5)): ir += filt(r.standard_normal((n, 2)), lo, hi) * np.exp(-t * 6.9 / (d * dd))[:, None]
    ir[:int(.012 * SR)] = 0
    for a in range(9): ir[int(r.uniform(.009, .06) * SR), a % 2] += 9 * r.uniform(.4, 1) * (-1) ** a
    ir /= np.sqrt((ir ** 2).sum(0)); m = len(x) if circ else len(x) + n
    k = np.zeros((m, 2)); k[:min(m, n)] = ir[:m]
    return np.stack([np.fft.irfft(np.fft.rfft(x[:, c], m) * np.fft.rfft(k[:, c]), m) for c in (0, 1)], 1)
def ogg(name, x, q=4):
    with tempfile.TemporaryDirectory() as D:
        wavfile.write(D + "/a.wav", SR, (np.clip(x, -1, 1) * 32767).astype("int16")); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", D + "/a.wav", "-c:a", "libvorbis", "-q:a", str(q), f"{OUT}/{name}.ogg"], check=True)
def render(name, tr, size=1.9, wet=.9, loud=-20.):
    lay = {False: [np.zeros((tr.n, 2)), np.zeros((tr.n, 2))], True: [np.zeros((tr.n, 2)), np.zeros((tr.n, 2))]}
    def put(x, lvl, pan, send, hot):
        x = x * 10 ** ((lvl - level(x)) / 20); a = (pan + 1) * np.pi / 4; x = np.stack([x[:, 0] * np.cos(a), x[:, 1] * np.sin(a)], 1) * 1.414
        while len(x) % tr.n: x = np.concatenate([x, np.zeros((tr.n - len(x) % tr.n, 2))])
        x = x.reshape(-1, tr.n, 2).sum(0); lay[hot][0] += x; lay[hot][1] += x * send        # tails wrap round, so it loops clean
    for k, s in tr.st.items():
        if not s["ev"]: continue
        x = synth(s["ev"], s["prg"], tr.L + 3.5, s["drums"], s["lead"], s["bend"], tr.L / round(tr.L / 3.1))
        if s["lo"] or s["hi"]: x = filt(x, s["lo"], s["hi"])
        put(x, s["lvl"], s["pan"], s["send"], s["hot"])
    for x, lvl, pan, send, hot in tr.extra: put(x if x.ndim == 2 else np.stack([x, x], 1), lvl, pan, send, hot)
    b, h = (filt(d + room(w, size) * wet, lo=32) for d, w in (lay[False], lay[True]))
    g = 10 ** ((loud - level(b)) / 20); b, h = b * g, h * g; full = b + h
    # one limiter gain for both layers, worked out on the full band, so fading a layer never pumps the other
    e = np.abs(full).max(1); w = int(.012 * SR); from_ = np.concatenate([e[-w:], e, e[:w]]); pk = np.lib.stride_tricks.sliding_window_view(from_, 2 * w + 1)[:, ::16].max(1); gr = np.minimum(1, .74 / np.maximum(pk, 1e-6))
    ker = np.hanning(w); ker /= ker.sum(); gr = np.convolve(np.concatenate([gr[-w:], gr, gr[:w]]), ker, "same")[w:-w]
    ogg("music_" + name, b * gr[:, None])
    if any(s["hot"] for s in tr.st.values()): ogg(f"music_{name}_hot", h * gr[:, None], 3)
    print(f"{name:8s} {tr.L:5.1f}s  limiter {20 * np.log10(gr.min()):.1f} dB", flush=True)

def whistle(notes, spb, tail=.6):
    """Somebody whistling to themselves: sliding between notes, breathy, not quite steady."""
    end = max((b + d) for b, _, d in notes) * spb; n = int((end + tail) * SR); f = np.zeros(n); a = np.zeros(n); r = np.random.default_rng(5); t = np.arange(n) / SR
    for i, (b, m, d) in enumerate(notes):
        i0 = int(b * spb * SR); i1 = min(n, int((b + d) * spb * SR)); last = i == len(notes) - 1 or d >= 2
        f[i0:] = 440 * 2 ** ((m - 69 + r.normal(0, .06)) / 12); u = np.arange(i1 - i0) / SR; L = (i1 - i0) / SR
        a[i0:i1] = np.minimum(u / .05, 1) * (.72 + .28 * np.sin(np.pi * np.clip(u / L, 0, 1))) * np.clip((L - u) / (.3 if last else .06), 0, 1) ** .7
    k = np.hanning(int(.075 * SR)); k /= k.sum(); f = np.convolve(np.pad(f, len(k), "edge"), k, "same")[len(k):-len(k)]; k = np.hanning(int(.03 * SR)); k /= k.sum(); a = np.convolve(a, k, "same")
    drift = filt(np.random.default_rng(6).standard_normal(n), hi=4); drift /= drift.std(); f = f * (1 + .0016 * drift + .0065 * np.sin(2 * np.pi * 5.4 * t) * np.clip(a - .55, 0, 1) * 2); ph = 2 * np.pi * np.cumsum(f) / SR
    br = filt(np.random.default_rng(7).standard_normal(n), 1500, 5000); return a * (np.sin(ph) + .05 * np.sin(2 * ph) + .015 * np.sin(3 * ph) + br * .035 * (1 + np.sin(ph)))

# ---- grooves ---------------------------------------------------------------------------------
BRUSH = {40: [(0, 58), (2, 58)], 38: [(1, 46), (3, 50), (1.5, 26, .4), (3.5, 28, .5)], 44: [(1, 60), (3, 60)], 51: [(0, 34), (1, 42), (1.5, 26, .7), (2, 34), (3, 42), (3.5, 26, .7)], 36: [(0, 40), (2.5, 30, .3)]}
SWING = {51: [(0, 70), (1, 84), (1.5, 56), (2, 70), (3, 84), (3.5, 56)], 44: [(1, 78), (3, 78)], 36: [(0, 50), (2, 42), (2.5, 46, .2)], 38: [(1.5, 38, .25), (2.5, 34, .2), (3.5, 42, .35)], 37: [(3, 48, .4)]}
SFILL = {51: [(0, 70), (1, 84), (1.5, 56)], 38: [(2, 62), (2.5, 72), (3, 80), (3.5, 88)], 45: [(2.5, 70), (3.5, 82)], 36: [(0, 60), (3, 70)], 44: [(1, 78), (3, 78)]}
STAB = [[(.5, .4), (2.5, .4)], [(1.5, .7)], [(0, .5), (1.5, .4)], [(1, .3), (3.5, .4)], [(0, 1.4), (2.5, .5)]]
HOLD = [[(0, 3.6)], [(0, 1.8), (2, 1.8)], [(0, 1.5), (2.5, 1.3)]]

# ---- the tracks ------------------------------------------------------------------------------
def bar():          # after midnight: brushes, vibes, one tired saxophone
    t = Track(74, 32, swing=.64, seed=3); p = prog("|".join([A_MIN, A_MIN, B_MIN, A_MIN])); R = range
    t.part("bass", 32, -28, 0, .06); t.part("piano", 0, -27, -.35, .25); t.part("kit", 40, -31, .1, .2, drums=True); t.part("vibes", 11, -23, .3, .4); t.part("sax", 66, -22.5, -.05, .4, lead=True, hi=5200); t.part("gtr", 26, -29, .45, .25)
    t.walk("bass", p, R(32), 84, two=True); t.comp("piano", p, R(32), HOLD, 60, 52, .02); t.drum("kit", R(32), BRUSH); t.comp("gtr", p, R(16, 32), [[(1, .5), (3, .5)]], 57, 46)
    t.play("vibes", 0, tune(), 72, 72); t.solo("vibes", p, R(8, 14), 67, 86, 62, .9); t.solo("sax", p, R(16, 24), 55, 74, 82, .9, BLUE + [2]); t.play("sax", 24, tune(), 60, 84, orn=.4, late=.03)
    t.solo("vibes", p, R(26, 32), 74, 88, 48, .5); return t, dict(size=1.7, loud=-21)
def table0():       # The Upstairs Room: a trio that likes you
    t = Track(118, 32, swing=.65, seed=5); p = prog("|".join([A_MIN, A_MIN, B_MIN, A_MIN])); R = range
    t.part("bass", 32, -25.5, 0, .06); t.part("kit", 32, -28, .1, .15, drums=True); t.part("gtr", 26, -23, .3, .25); t.part("piano", 0, -26, -.35, .2); t.part("tpt", 59, -23, .05, .35, lead=True)
    t.part("sax", 65, -24, -.2, .3, True, lead=True); t.part("bone", 57, -25, .25, .3, True, lead=True); t.part("kit2", 32, -28, 0, .2, True, True)
    t.walk("bass", p, R(32)); t.comp("piano", p, R(32), STAB, 60, 58); t.drum("kit", R(32), SWING, SFILL)
    t.play("gtr", 0, tune(), 60, 84); t.solo("gtr", p, R(8, 16), 57, 79, 80, .95); t.solo("tpt", p, R(16, 24), 60, 80, 84, .85, BLUE + [2]); t.play("tpt", 24, tune(), 72, 86, orn=.3)
    for o in (0, 8, 16, 24):        # the horns answer the ends of the phrases
        for b, m, d in ((o + 1, (67, 63), .4), (o + 3, (65, 59), .4), (o + 5, (68, 62), .4), (o + 7, (67, 63), .6)):
            for x, d2 in ((2.5, d), (3.5, .4)): t.n_("sax", b, x, m[0], d2, 92); t.n_("bone", b, x, m[1], d2, 92)
    t.drum("kit2", R(32), {53: [(0, 60), (1, 74), (2, 60), (3, 74)], 38: [(1, 70), (3, 74)], 36: [(0, 70), (1.5, 60), (2.5, 64)]}); return t, dict(size=1.3)
def table1():       # The Velvet Basement: organ, bongos, something in the drapes
    t = Track(104, 32, swing=.54, seed=7); p = prog("C:m6|C:m6|F:m7|F:m7|Ab:M7|G:d7|C:m6|G:d7|" + A_MIN + "|" + B_MIN + "|" + A_MIN); R = range
    t.part("bass", 32, -22.5, 0, .06); t.part("kit", 32, -29, 0, .2, drums=True); t.part("perc", 0, -31, -.45, .25, drums=True); t.part("org", 17, -27, .35, .3); t.part("flute", 73, -23.5, .1, .4, lead=True); t.part("vibes", 11, -25, -.3, .4)
    t.part("str", 48, -26, 0, .4, True); t.part("pno", 0, -26, -.2, .25, True); t.part("perc2", 0, -29, .4, .2, True, True)
    for i in R(32):
        r, q, _ = t.chord_at(p, i, 0); r2 = t.chord_at(p, i, 3)[0]; root = 36 + r if r < 8 else 24 + r; f = root + (6 if q[1] == 6 else 7)
        for b, m, d in ((0, root, 1.4), (1.5, f, .5), (2, root + 12 if root < 40 else root, .9), (3, 36 + r2 if r2 < 8 else 24 + r2, .5), (3.5, f, .4)): t.n_("bass", i, b, m, d, 90)
    t.comp("org", p, R(32), [[(.5, .4), (1.5, 1), (3, .3)], [(1, .3), (2.5, 1.2)]], 60, 60, 0)
    t.drum("kit", R(32), {42: [(b / 2, 60 if b % 2 else 44) for b in range(8)], 37: [(1, 66), (2.5, 60), (3.5, 40, .4)], 36: [(0, 62), (1.5, 52), (2, 60), (3.5, 46)]}); t.drum("perc", R(32), {60: [(0, 70), (.75, 46), (1.5, 72), (2.5, 60), (3.25, 50, .6)], 61: [(1, 64), (2, 58), (3, 70), (3.5, 58)]})
    t.play("vibes", 8, tune(), 60, 76); t.solo("flute", p, R(0, 8), 67, 86, 76, .8); t.solo("vibes", p, R(16, 24), 62, 82, 70, .85); t.play("flute", 24, tune(), 72, 86, orn=.5)
    t.comp("str", p, R(32), [[(0, 3.9)]], 67, 70, 0, 1., True); t.comp("pno", p, R(32), [[(0, .3), (.75, .3), (1.5, .3), (2.5, .3), (3.5, .3)]], 72, 78); t.drum("perc2", R(32), {70: [(b / 4, 74 if b % 4 == 2 else 46) for b in range(16)], 56: [(0, 60), (1.5, 52), (3, 56)]}); return t, dict(size=1.6)
def table2():       # The Bottom: slow, heavy, and the piano knows something
    t = Track(92, 24, swing=.66, seed=9); p = prog("C:m6|C:m6|Db:M7|C:m6|Ab:M7|D:h7|G:d7|G:d7|" + A_MIN + "|" + A_MIN); R = range
    t.part("bass", 32, -22, 0, .08); t.part("bcl", 71, -25, -.3, .4, lead=True); t.part("bari", 67, -26, .3, .35, lead=True); t.part("kit", 32, -28, 0, .3, drums=True); t.part("pno", 0, -24, -.25, .45); t.part("bone", 57, -23, .15, .45, lead=True); t.part("cello", 42, -27, .4, .5, lead=True)
    t.part("trem", 44, -26, 0, .5, True); t.part("hit", 47, -25, 0, .4, True); t.part("tpt", 59, -23, .1, .4, True, lead=True); t.part("kit2", 32, -27, 0, .3, True, True)
    riff = [(0, 0, .9), (1.5, 3, .4), (2, 6, .9), (3, 5, .4), (3.5, 3, .4)]
    for i in R(32 - 8):
        r, q, _ = t.chord_at(p, i, 0); b0 = 36 + r - (12 if r > 7 else 0); th = 3 if 3 in q else 4; r2, q2, _ = t.chord_at(p, i, 3)
        for b, m, d in riff if r == 0 and r2 == 0 else [(0, 0, .9), (1.5, th, .4), (2, 6 if 6 in q else 7, .9), (3, r2 - r, .4), (3.5, r2 - r + (6 if 6 in q2 else 7) - 12 * (r2 - r > 3), .4)]: t.n_("bass", i, b, b0 + m, d, 92); t.n_("bari", i, b, b0 + 12 + m, d, 78)
    t.comp("pno", p, R(24), [[(3.5, .4)], [(1, .3), (3.5, .4)], [(2.5, 1)]], 74, 60, .03); t.drum("kit", R(24), {**{k: v for k, v in SWING.items() if k != 38}, 36: [(0, 80), (2.5, 60)], 40: [(2, 70)]})
    t.play("bone", 8, tune(), 60, 84, late=.03); t.solo("bcl", p, R(0, 8), 55, 72, 76, .8); t.play("cello", 16, tune(), 60, 84); t.solo("pno", p, R(16, 24), 74, 94, 58, .8)
    t.comp("trem", p, R(24), [[(0, 3.9)]], 66, 74, 0, 1., True); t.solo("tpt", p, R(0, 16), 66, 84, 88, .75, BLUE + [2]); t.play("tpt", 16, tune(), 72, 84);
    for i in R(24): t.n_("hit", i, 0, 36 + (t.chord_at(p, i, 0)[0] % 12), 1, 90); t.n_("hit", i, 3.5, 43, .5, 66)
    t.drum("kit2", R(24), {38: [(1, 60), (3, 84), (3.5, 50)], 41: [(0, 70), (1.5, 56), (2.5, 66)], 53: [(b, 66) for b in range(4)]}); return t, dict(size=2.4)
def shark():        # Lefty: a baritone sax going round and round you
    t = Track(128, 32, swing=.66, seed=11); p = prog("|".join(["C:m7|C:m7|C:m7|C:m7|F:s7|F:s7|C:m7|G:d7", A_MIN, "C:m7|C:m7|C:m7|C:m7|F:s7|F:s7|C:m7|G:d7", A_MIN])); R = range
    t.part("bass", 32, -23, 0, .06); t.part("bari", 67, -22, -.25, .25, lead=True); t.part("kit", 32, -27.5, .1, .2, drums=True); t.part("snap", 0, -29, .3, .5, drums=True); t.part("tpt", 59, -22.5, .2, .35, lead=True); t.part("gtr", 26, -27, .4, .2)
    t.part("brass", 61, -24, 0, .3, True); t.part("kit2", 25, -29, 0, .2, True, True); t.part("tnr", 66, -23.5, .1, .3, True, lead=True)
    circ = [(0, 0, .45), (.5, 3, .45), (1, 4, .45), (1.5, 5, .9), (2.5, 6, .45), (3, 5, .45), (3.5, 3, .45)]
    for i in R(32):
        r = t.chord_at(p, i, 0)[0]; b0 = 36 + r - (12 if r > 7 else 0)
        if (i // 8) % 2 == 0:
            for b, m, d in circ: t.n_("bari", i, b, b0 + 12 + m, d, 92); t.n_("bass", i, b, b0 + m, d, 92)
    t.walk("bass", p, [i for i in R(32) if (i // 8) % 2]); t.drum("kit", R(32), SWING, SFILL); t.drum("snap", R(32), {37: [(1, 90), (3, 90)]}); t.comp("gtr", p, R(32), STAB, 62, 56)
    t.play("tpt", 8, tune(), 72, 88, orn=.4); t.solo("tpt", p, R(16, 24), 63, 82, 86, .9, BLUE); t.play("bari", 24, tune(), 48, 94); t.solo("tpt", p, R(26, 32), 70, 84, 66, .6, BLUE)
    t.comp("brass", p, R(32), [[(1.5, .3), (3.5, .5)], [(0, .3), (1.5, .6)], [(3, .3), (3.5, .4)]], 67, 92, 0); t.solo("tnr", p, R(0, 8), 55, 76, 90, 1, BLUE); t.solo("tnr", p, R(16, 32), 58, 79, 88, .8, BLUE); t.drum("kit2", R(32), {38: [(1, 80), (3, 88)], 36: [(0, 80), (1.5, 60), (2.5, 70)], 49: [(0, 60, .12)]}); return t, dict(size=1.4)
def widow():        # Madame Recluse: a tango, with nobody else on the floor
    t = Track(116, 32, seed=13); p = prog("|".join([A_MIN, A_MIN, B_MIN, A_MIN])); R = range
    t.part("bass", 32, -23, 0, .1); t.part("band", 23, -25, -.3, .3); t.part("vln", 40, -21.5, .15, .45, lead=True); t.part("pizz", 45, -27, .35, .35); t.part("pno", 0, -26, -.1, .3); t.part("cello", 42, -25, -.2, .4, lead=True)
    t.part("str", 48, -24, 0, .4, True); t.part("perc", 48, -28, 0, .35, True, True); t.part("lead", 23, -23, -.2, .35, True, lead=True)
    for i in R(32):
        r, q, _ = t.chord_at(p, i, 0); r2 = t.chord_at(p, i, 3)[0]; b0 = 36 + r - (12 if r > 7 else 0); f = b0 + (6 if q[1] == 6 else 7)
        for b, m, d, v in ((0, b0, .8, 100), (1.5, f, .4, 84), (2, b0, .7, 92), (3, 36 + r2 - (12 if r2 > 7 else 0), .7, 90)): t.n_("bass", i, b, m, d, v); t.n_("pno", i, b, m + 12, d * .6, v - 14)
    t.comp("band", p, R(32), [[(0, .3), (1.5, .3), (2, .3), (3, .3)], [(0, .3), (1, .2), (2, .3), (3, .3), (3.5, .2)]], 62, 80, 0); t.comp("pizz", p, R(8, 32), [[(.5, .3), (1, .3), (2.5, .3), (3.5, .3)]], 70, 70, .012)
    t.play("vln", 0, tune(), 72, 88, orn=.6); t.play("cello", 8, tune(), 60, 90, orn=.3); t.solo("vln", p, R(9, 16), 74, 92, 70, .7); t.solo("vln", p, R(16, 24), 67, 91, 92, 1.); t.play("vln", 24, tune(), 84, 90, orn=.5)
    t.comp("str", p, R(32), [[(0, .3), (.5, .3), (1, .3), (1.5, .3), (2, .3), (2.5, .3), (3, .3), (3.5, .3)], [(0, 2), (2, 2)]], 67, 88, 0); t.drum("perc", R(32), {38: [(0, 88), (1.5, 70), (2, 80), (3, 80), (3.5, 60), (3.75, 66)], 36: [(0, 90), (2, 80)]}); t.solo("lead", p, R(0, 8), 60, 79, 84, .9); t.play("lead", 8, tune(), 72, 90, orn=.4); t.solo("lead", p, R(16, 32), 60, 82, 86, .8); return t, dict(size=2.1)
def drunk():        # Barnaby: a waltz that can't find the wall
    t = Track(138, 48, 3, wobble=.07, seed=17); p = prog("|".join([A_MIN, A_MIN, B_MIN] * 2)); R = range; W = tune(k=.75)
    t.part("tuba", 58, -23, -.1, .2, bend=22); t.part("honk", 3, -25, .25, .25, bend=16); t.part("clar", 71, -22, .05, .35, lead=True, bend=34); t.part("acc", 21, -28, -.35, .3, bend=14); t.part("kit", 40, -31, .1, .2, drums=True)
    t.part("bone", 57, -23.5, -.2, .3, True, lead=True, bend=40); t.part("pic", 72, -27, .3, .35, True, bend=26); t.part("kit2", 0, -28, 0, .2, True, True)
    for i in R(48):
        r, q, _ = t.chord_at(p, i, 0); b0 = 36 + r - (12 if r > 7 else 0); t.n_("tuba", i, 0, b0 + (7 if i % 2 and q[1] != 6 else 0), .9, 96, .02 * (i % 3))
    t.comp("honk", p, R(48), [[(1, .5), (2, .4)], [(1, .5), (2, .4)], [(1, .4), (2, .3), (2.5, .3)]], 62, 74); t.comp("acc", p, R(8, 48), [[(0, 2.8)]], 66, 54, 0); t.drum("kit", R(48), {40: [(0, 50)], 38: [(1, 50), (2, 44)], 44: [(1, 50), (2, 50)]})
    t.play("clar", 0, W, 72, 88, late=.06, orn=.3); t.solo("clar", p, R(16, 24), 62, 84, 82, .9); t.play("honk", 8, W, 72, 96, late=.05); t.play("clar", 24, W, 60, 86, late=.09); t.solo("honk", p, R(32, 40), 70, 91, 90, .9); t.solo("clar", p, R(40, 48), 65, 86, 84, 1.)
    t.play("bone", 0, W, 48, 92, late=.12); t.play("bone", 8, W, 60, 92, late=.05); t.solo("bone", p, R(16, 48), 48, 65, 90, .75); t.play("pic", 24, W, 84, 80); t.solo("pic", p, R(32, 48), 79, 96, 76, .7); t.drum("kit2", R(48), {36: [(0, 90)], 38: [(1, 60), (2, 66)], 49: [(0, 60, .15)], 56: [(2.5, 60, .2)]}); return t, dict(size=1.4)
def banker():       # Mr. Crane: a harpsichord, a clock, and nothing out of place
    t = Track(108, 32, seed=19); p = prog("|".join([A_MIN, A_MIN, B_MIN, A_MIN])); R = range
    t.part("hps", 6, -23, -.15, .3); t.part("hpl", 6, -25, -.3, .3); t.part("clock", 0, -31, .35, .4, drums=True); t.part("pizz", 45, -26, .3, .35); t.part("bsn", 70, -22.5, .1, .35, lead=True); t.part("oboe", 68, -23, .25, .4, lead=True)
    t.part("vlns", 48, -24, .2, .4, True); t.part("vcs", 42, -24, -.2, .35, True); t.part("glk", 9, -28, .3, .4, True); t.part("timp", 47, -26, 0, .4, True)
    for i in R(32):
        for h in (0, 2):
            r, q, _ = t.chord_at(p, i, h); a = sorted({(r + o) % 12 + 60 for o in q} | {60 + r}); a += [a[0] + 12]; pat = [0, 2, 1, 3, 2, 4, 3, 1] if i % 2 == 0 else [4, 3, 2, 1, 3, 2, 1, 0]
            for k in range(8): t.n_("hps", i, h + k / 4, a[pat[k] % len(a)], .22, 74 + (10 if k % 4 == 0 else 0))
            b0 = 36 + r - (12 if r > 7 else 0); t.n_("hpl", i, h, b0 + 12, .9, 82); t.n_("hpl", i, h + 1, b0 + 19 if q[1] != 6 else b0 + 18, .9, 74); t.n_("pizz", i, h, b0 + 12, .4, 84); t.n_("vcs", i, h, b0 + 12, .45, 92); t.n_("vcs", i, h + 1, b0 + 12, .45, 78); t.n_("vcs", i, h + 1.5, b0 + 14 if q[0] != 4 else b0 + 16, .4, 74)
            t.n_("timp", i, h, b0 + (0 if b0 > 35 else 12), .5, 84 if h == 0 else 62)
    t.drum("clock", R(32), {76: [(0, 84), (1, 70), (2, 78), (3, 70)], 77: [(.5, 62), (1.5, 62), (2.5, 62), (3.5, 62)]})
    t.play("bsn", 0, tune(), 48, 88); t.play("oboe", 8, tune(), 72, 86, orn=.4); t.play("bsn", 9, tune(phrases=(0, 1, 2)), 48, 74); t.solo("oboe", p, R(16, 24), 67, 86, 84, .9); t.play("bsn", 24, tune(), 60, 90, orn=.2)
    t.play("vlns", 0, tune(), 72, 90, orn=.3); t.play("vlns", 8, tune(), 84, 86); t.solo("vlns", p, R(16, 32), 70, 91, 88, .9); t.play("glk", 24, tune(), 84, 70); t.play("glk", 0, tune(), 84, 60); return t, dict(size=1.8)
def butcher():      # Olga: a polka with a cleaver in it
    t = Track(126, 32, seed=23); p = prog("|".join(["C:m|G:d7|G:d7|C:m|C:m|F:m6|G:d7|C:m", A_MIN, B_MIN, A_MIN])); R = range
    t.part("tuba", 58, -22, -.1, .15); t.part("acc", 21, -24.5, .3, .25); t.part("bone", 57, -22, -.15, .3, lead=True); t.part("clar", 71, -23.5, .2, .3, lead=True); t.part("kit", 0, -28, 0, .2, drums=True)
    t.part("tpts", 56, -23, .1, .3, True); t.part("horn", 60, -25, -.3, .35, True); t.part("kit2", 48, -27, 0, .3, True, True); t.part("choir", 52, -26, 0, .4, True)
    for i in R(32):
        r, q, _ = t.chord_at(p, i, 0); r2, q2, _ = t.chord_at(p, i, 2); b0 = 36 + r - (12 if r > 7 else 0); b2 = 36 + r2 - (12 if r2 > 7 else 0); f = b0 + (6 if q[1] == 6 else 7) if r == r2 else b2
        t.n_("tuba", i, 0, b0, .7, 104); t.n_("tuba", i, 2, f, .7, 96); t.n_("horn", i, 0, b0 + 24, 1.8, 84); t.n_("horn", i, 2, b2 + 24, 1.8, 80)
        if i % 4 == 3: t.n_("tuba", i, 3, f + 2 if f + 2 < 48 else f - 2, .4, 88); t.n_("tuba", i, 3.5, f + 3, .4, 88)
    t.comp("acc", p, R(32), [[(1, .3), (3, .3)], [(1, .3), (3, .3)], [(1, .25), (1.5, .25), (3, .3)]], 64, 92, 0); t.drum("kit", R(32), {36: [(0, 92), (2, 84)], 38: [(1, 74), (3, 78), (3.5, 46, .5)], 42: [(b + .5, 50) for b in range(4)]}, {36: [(0, 92), (2, 92)], 38: [(1, 74), (2, 60), (2.5, 70), (3, 84), (3.25, 70), (3.5, 90)]})
    run = [0, 2, 3, 5, 7, 8, 11, 12]
    for i in R(0, 8):       # a stamping dance of her own before she gives in and plays the tune
        r, q, _ = t.chord_at(p, i, 0); c = sorted({(r + o) % 12 for o in q})[:3]
        for b, m, d in ((0, c[0], .5), (.5, c[1], .5), (1, c[2], .9), (2, c[2], .5), (2.5, c[1], .5), (3, c[0], .9)) if i % 4 != 3 else ((0, 12, .5), (1, 7, .5), (2, 0, 1.5)): t.n_("clar", i, b, 72 + m, d * .8, 92)
    t.play("bone", 8, tune(), 48, 100, leg=.8); t.solo("clar", p, R(10, 16), 72, 91, 78, .7); t.solo("clar", p, R(16, 24), 67, 91, 94, 1.); t.play("bone", 24, tune(), 60, 100, leg=.8)
    t.comp("tpts", p, R(32), [[(1, .25), (3, .25)], [(0, .25), (1, .25), (1.5, .25), (3, .25)]], 70, 96, 0); t.drum("kit2", R(32), {38: [(0, 70), (.5, 50), (1, 84), (1.5, 56), (2, 70), (2.5, 50), (3, 90), (3.5, 60), (3.75, 64)], 35: [(0, 100), (2, 90)], 49: [(0, 70, .25)]}); t.comp("choir", p, R(8, 32), [[(0, 1.6), (2, 1.6)]], 64, 88, 0, tri=True)
    c = mixdown([(modes(.7, [2210, 3480, 5120, 6890], [.16, .12, .08, .05], [1, .7, .5, .3]) + np.pad(modes(.12, [140, 233], [.03, .02], [2, 1]), (0, int(.7 * SR) - int(.12 * SR))), t.t(i, 3)) for i in range(3, 32, 4)], t.L + 1.5); t.extra.append((c, -29, .3, .35, False)); return t, dict(size=1.3)
def scratch():      # Old Scratch: church organ, and your tune upside down
    t = Track(146, 32, seed=29); p = prog(D_MIN + "|" + D_MIN + "|F:m|F:m|C:m|C:m|Db:M|Db:M|G:d7|G:d7|" + D_MIN); R = range
    t.part("org", 19, -24, 0, .5); t.part("low", 48, -23, -.2, .3); t.part("cb", 32, -24, 0, .1); t.part("timp", 47, -24, .1, .45); t.part("kit", 48, -28, .1, .4, drums=True); t.part("lead", 19, -22.5, .15, .5); t.part("vln", 44, -25, .3, .5); t.part("bell", 14, -27, -.3, .6)
    t.part("choir", 52, -22.5, 0, .6, True); t.part("brass", 61, -22.5, 0, .4, True); t.part("kit2", 48, -26, -.1, .4, True, True); t.part("arp", 6, -25, .4, .4, True)
    for i in R(32):
        for h in (0, 2):
            r, q, _ = t.chord_at(p, i, h); b0 = 36 + r - (12 if r > 7 else 0)
            for k in range(4): t.n_("low", i, h + k / 2, b0 + (12 if k in (1, 2) else 0) + 12, .4, 100 if k == 0 else 82); t.n_("cb", i, h + k / 2, b0, .4, 92)
            a = [x for x in sorted({(r + o) % 12 for o in q} | {r})]; a = [60 + x for x in a] + [72 + x for x in a]
            for k in range(8): t.n_("arp", i, h + k / 4, a[[0, 1, 2, 3, 4, 3, 2, 1][k] % len(a)] + 12, .2, 84)
        r = t.chord_at(p, i, 0)[0]; t.n_("timp", i, 0, 36 + r, 1, 104); t.n_("timp", i, 2.5, 43, .4, 70); t.n_("timp", i, 3, 36, .4, 80)
        if i % 4 == 0: t.n_("bell", i, 0, 60 + r if r < 8 else 48 + r, 2, 80)
    t.comp("org", p, R(32), [[(0, 3.8)]], 60, 86, 0, 1.); t.comp("choir", p, R(32), [[(0, 3.8)], [(0, 1.8), (2, 1.8)]], 67, 96, 0, 1., True); t.drum("kit", R(32), {38: [(1, 72), (3, 76), (3.5, 46)], 35: [(0, 92), (1.5, 60), (2, 84)]}, {38: [(k / 4, 40 + 3.4 * k) for k in range(16)], 35: [(0, 90), (2, 90)]})
    t.play("lead", 0, tune(DEVIL), 72, 94, leg=1.); t.play("lead", 8, tune(DEVIL), 84, 94, leg=1.); t.solo("vln", p, R(16, 24), 67, 91, 90, 1., [0, 1, 3, 5, 7, 8, 11]); t.play("vln", 8, tune(DEVIL), 72, 86)
    t.play("lead", 24, tune(), 72, 88, leg=1.); t.play("brass", 0, tune(), 60, 100); t.play("brass", 24, tune(), 60, 108); t.comp("brass", p, R(8, 24), [[(0, .4), (1.5, .4), (3, .4)], [(0, 1), (2.5, .4)]], 62, 98, 0); t.drum("kit2", R(32), {38: [(b / 2, 80 if b % 4 == 2 else 50) for b in range(8)], 41: [(0, 96), (.75, 70), (1.5, 84), (2.5, 80), (3, 90)], 49: [(0, 84, .25)]}); return t, dict(size=3.2, loud=-19.5)
def out():          # the way out: the tune, plain, in the major, whistled by somebody who's going home
    t = Track(80, 24, seed=31); p = prog("|".join([A_MAJ, "F:M|G:s|E:m|A:m|D:m|G:s|C:M|G:s", A_MAJ])); R = range
    t.part("pno", 0, -23, -.1, .35); t.part("bass", 32, -26, 0, .08); t.part("str", 49, -26, 0, .5); t.part("cello", 42, -24, -.25, .45, lead=True); t.part("gtr", 24, -28, .35, .3)
    for i in R(24):
        for h in (0, 2):
            r, q, _ = t.chord_at(p, i, h); b0 = 36 + r - (12 if r > 7 else 0); a = sorted((r + o) % 12 + 60 - (12 if (r + o) % 12 > 7 else 0) for o in q); t.n_("pno", i, h, b0 + 12, 1.9, 62)
            for k, b in enumerate((.5, 1, 1.5)): t.n_("pno", i, h + b, a[[0, 2, 1][k]], 1.4, 46 + 4 * k); t.n_("pno", i, h + b, a[[1, 3, 2][k]], 1.4, 44)
            if i >= 8: t.n_("bass", i, h, b0, 1.8, 74)
    t.comp("str", p, R(8, 24), [[(0, 3.95)]], 66, 60, 0, 1., True); t.comp("gtr", p, R(16, 24), [[(0, 1), (1.5, 1), (2.5, 1)]], 62, 50, .03, tri=True)
    t.play("cello", 8, [(0, 9, 3), (3, 7, 1), (4, 5, 2), (6, 7, 2), (8, 4, 3), (11, 2, 1), (12, 4, 4), (16, 5, 3), (19, 4, 1), (20, 2, 4), (24, 4, 2), (26, 2, 2), (28, 2, 4)], 48, 80)
    w = [(b, 84 + m, d) for b, m, d in tune(MAJOR)]; s = whistle(w, t.spb); x = np.zeros(t.n + SR * 2); i = t.n * 16 // 24; x[:len(s)] += s; x[i:i + len(s)] += s[:len(x) - i]; t.extra.append((x, -25, .1, .55, False))
    n = t.n; r = np.random.default_rng(2).standard_normal((n + SR, 2)); r = filt(r, 700, 7000); f = np.linspace(0, 1, SR)[:, None]; r[:SR] = r[:SR] * np.sqrt(f) + r[n:] * np.sqrt(1 - f); t.extra.append((r[:n], -41, 0, 0, False)); return t, dict(size=2.4, loud=-21)
def low(r, q): b = 36 + r - (12 if r > 7 else 0); return b, b + (6 if q[1] == 6 else 7)
def undertaker():   # Ezra: the slow half of a New Orleans funeral. When the 8 wakes, they start walking home
    t = Track(84, 24, swing=.62, seed=37); p = prog("|".join([A_MIN, A_MIN, A_MIN])); R = range
    t.part("tuba", 58, -22, -.1, .2); t.part("kit", 48, -28, .1, .35, drums=True); t.part("cnt", 56, -22, .1, .4, lead=True); t.part("bone", 57, -24, -.3, .4, lead=True); t.part("clar", 71, -24.5, .35, .4, lead=True); t.part("reed", 20, -28, 0, .4)
    t.part("kit2", 32, -25, 0, .25, True, True); t.part("bjo", 105, -25, .4, .25, True); t.part("tnr", 66, -23.5, -.2, .3, True, lead=True)
    for i in R(24):
        r, q, _ = t.chord_at(p, i, 0); r2, q2, _ = t.chord_at(p, i, 2); a, f = low(r, q); c = low(r2, q2)[0]; t.n_("tuba", i, 0, a, 1.5, 98); t.n_("tuba", i, 2, f if r == r2 else c, 1.5, 90)
    t.drum("kit", R(24), {35: [(0, 100), (2, 80)], 38: [(1, 54), (1.5, 40), (2, 50), (3, 58), (3.25, 40), (3.5, 48), (3.75, 44)]}); t.comp("reed", p, R(24), [[(0, 3.9)]], 60, 54, 0, 1., True)
    t.play("cnt", 0, tune(), 60, 90, orn=.2, late=.03); t.play("bone", 8, tune(), 48, 90); t.solo("clar", p, R(8, 16), 70, 88, 76, .8); t.play("cnt", 16, tune(), 72, 88, orn=.5); t.solo("bone", p, R(17, 24), 46, 62, 74, .6)
    t.comp("bjo", p, R(24), [[(0, .4), (1, .4), (2, .4), (3, .4)], [(0, .4), (1, .4), (1.5, .3), (2, .4), (3, .4), (3.5, .3)]], 62, 88, .012); t.drum("kit2", R(24), {38: [(0, 60), (.5, 78), (1, 60), (1.5, 88), (2.5, 80), (3, 94), (3.5, 70)], 36: [(0, 90), (1.5, 70), (3, 86)], 54: [(1, 60), (3, 64)]}); t.solo("tnr", p, R(24), 58, 78, 88, .85, BLUE + [2]); return t, dict(size=2.2)
def tailor():       # Ansel: a sewing machine, a clarinet, and pins held in the teeth
    t = Track(112, 32, seed=41); p = prog("|".join([A_MIN, B_MIN, A_MIN, A_MIN])); R = range
    t.part("pizz", 45, -23, -.2, .3); t.part("bass", 32, -25, 0, .08); t.part("sew", 0, -30, .3, .2, drums=True); t.part("clar", 71, -22, .1, .35, lead=True); t.part("harp", 46, -26, -.35, .4); t.part("celli", 42, -26, .3, .35, lead=True)
    t.part("str", 48, -24, 0, .4, True); t.part("snare", 40, -27, 0, .3, True, True); t.part("vln", 40, -23, .2, .4, True, lead=True)
    for i in R(32):
        for h in (0, 2):
            r, q, _ = t.chord_at(p, i, h); a, f = low(r, q); t.n_("bass", i, h, a if h == 0 else f, .7, 86); x = sorted((r + o) % 12 + 60 for o in q)
            for k in range(4): t.n_("pizz", i, h + k / 2, x[[0, 2, 1, 3][k]] + (12 if k == 3 else 0), .3, 84 - 6 * (k % 2))
            if i % 2: [t.n_("harp", i, h + k / 4, x[k % 4] + 12, .6, 62 + 3 * k) for k in range(4)]
    t.drum("sew", R(32), {42: [(b / 4, 66 if b % 4 == 0 else 44) for b in range(14)], 37: [(3.5, 70)], 75: [(0, 50, .5), (2, 46, .5)]})
    t.play("clar", 0, tune(), 72, 84, orn=.5); t.solo("clar", p, R(8, 16), 70, 90, 80, 1.); t.play("celli", 16, tune(), 48, 90); t.solo("clar", p, R(18, 24), 74, 91, 72, .6); t.play("clar", 24, tune(), 60, 88, orn=.3)
    t.comp("str", p, R(32), [[(0, .3), (1, .3), (1.5, .3), (2.5, .3), (3, .3)], [(0, 1.8), (2, .4), (3, .4)]], 67, 86, 0); t.drum("snare", R(32), {38: [(b / 2, 74 if b % 2 else 48) for b in range(8)], 36: [(0, 80), (2, 74)]}); t.solo("vln", p, R(0, 16), 70, 91, 86, .8); t.play("vln", 16, tune(), 84, 88, orn=.4); t.solo("vln", p, R(24, 32), 74, 91, 86, .8); return t, dict(size=1.5)
def auctioneer():   # Gideon: banjo and fiddle, too fast to think, which is the idea
    t = Track(152, 32, seed=43); p = prog("|".join(["C:m|C:m|F:m|C:m|C:m|Ab:M|G:d7|C:m", A_MIN, "C:m|C:m|F:m|C:m|C:m|Ab:M|G:d7|C:m", A_MIN])); R = range
    t.part("bjo", 105, -22.5, -.25, .2); t.part("bass", 32, -23.5, 0, .06); t.part("fid", 110, -22, .2, .3, lead=True); t.part("chop", 25, -26, .35, .2); t.part("spoon", 0, -30, -.4, .2, drums=True)
    t.part("mando", 24, -25, .3, .25, True); t.part("kit", 25, -27, 0, .2, True, True); t.part("harm", 22, -24, -.2, .3, True, lead=True)
    for i in R(32):
        for h in (0, 2):
            r, q, _ = t.chord_at(p, i, h); a, f = low(r, q); t.n_("bass", i, h, a if h == 0 else f, .8, 96); x = sorted((r + o) % 12 + 60 for o in q)
            for k in range(4): t.n_("bjo", i, h + k / 2, ([x[0], x[2], x[1], x[-1] + (0 if x[-1] > 70 else 12)] if (i + h) % 4 else [x[1], x[-1], x[2], x[0] + 12])[k], .4, 92 - 10 * (k % 2))
    t.comp("chop", p, R(32), [[(1, .2), (3, .2)]], 60, 86, .01); t.drum("spoon", R(32), {75: [(.5, 60), (1, 80), (1.5, 56), (2.5, 60), (3, 84), (3.5, 60), (3.75, 50, .5)]})
    t.play("fid", 0, tune(), 72, 94, orn=.6); t.solo("fid", p, R(8, 16), 67, 88, 90, 1.); t.play("bjo", 16, tune(), 72, 104); t.solo("fid", p, R(17, 24), 67, 84, 70, .6); t.play("fid", 24, tune(), 84, 88, orn=.6)
    t.comp("mando", p, R(32), [[(b / 2, .2) for b in range(8)]], 74, 74, 0); t.drum("kit", R(32), {38: [(.5, 70), (1, 88), (1.5, 60), (2.5, 72), (3, 92), (3.5, 74)], 36: [(0, 96), (2, 92)]}); t.solo("harm", p, R(32), 63, 82, 86, .85, BLUE); return t, dict(size=1.1)
def twins():        # Dot and Dash: one piano, four hands, and an argument about who starts
    t = Track(126, 32, swing=.58, seed=47); p = prog("|".join([A_MIN, A_MIN, B_MIN, A_MIN])); R = range
    t.part("dot", 3, -23, -.45, .2); t.part("dash", 0, -23, .45, .2); t.part("left", 3, -24, 0, .2); t.part("block", 0, -31, 0, .3, drums=True)
    t.part("kit", 0, -27, 0, .2, True, True); t.part("tub", 58, -23, 0, .2, True); t.part("pic", 72, -26, -.3, .3, True); t.part("xyl", 13, -26, .3, .3, True)
    for i in R(32):
        for h in (0, 2):
            r, q, _ = t.chord_at(p, i, h); a, f = low(r, q); b = a if h == 0 else f; t.n_("left", i, h, b, .5, 94); t.n_("left", i, h, b + 12, .5, 80); t.n_("tub", i, h, b, .7, 96)
            for o in q[:3]: t.n_("left", i, h + 1, 48 + (r + o) % 12 + (12 if (r + o) % 12 < 5 else 0), .3, 74)
    for i, (b, m, d) in enumerate(tune()): t.n_("dot" if i % 2 == 0 else "dash", int(b // 4), b % 4, 72 + m, d * .9, 96)         # a note each
    t.play("dot", 8, tune(), 72, 94); t.play("dash", 8, [(b + 1, m, d) for b, m, d in tune()[:-1]], 84, 74); t.solo("dash", p, R(16, 24), 72, 91, 90, 1., BLUE + [2]); t.solo("dot", p, R(17, 24), 60, 76, 84, .8, BLUE + [2]); t.play("dash", 24, tune(), 72, 94); t.play("dot", 24, [(b + 1, m, d) for b, m, d in tune()[:-1]], 60, 78)
    t.drum("block", R(32), {76: [(0, 60), (1.5, 50), (2, 60)], 77: [(1, 56), (3, 60)]}); t.drum("kit", R(32), {38: [(1, 80), (3, 84), (3.5, 60)], 36: [(0, 92), (2, 84)], 42: [(b / 2, 56) for b in range(8)], 56: [(1.5, 60, .4)]}); t.solo("pic", p, R(0, 32), 79, 96, 80, .7); t.solo("xyl", p, R(1, 32), 72, 91, 84, .7); return t, dict(size=1.2)
def hustler():      # Ruby: walking bass, a mute in the trumpet, and all night
    t = Track(132, 32, swing=.67, seed=53); p = prog("|".join(["C:m7|F:s7|C:m7|C:m7|F:s7|F:s7|D:h7|G:d7", A_MIN, B_MIN, A_MIN])); R = range
    t.part("bass", 32, -21.5, 0, .06); t.part("snap", 0, -29, .35, .4, drums=True); t.part("tpt", 59, -21.5, .1, .4, lead=True); t.part("gtr", 26, -25, -.35, .25); t.part("kit", 40, -29, .1, .2, drums=True)
    t.part("saxes", 65, -24, -.2, .3, True); t.part("bones", 57, -25, .3, .3, True); t.part("kit2", 32, -26, 0, .2, True, True); t.part("alto", 65, -22.5, 0, .3, True, lead=True)
    t.walk("bass", p, R(32), 94); t.drum("snap", R(32), {39: [(1, 78), (3, 82)]}); t.comp("gtr", p, R(8, 32), STAB, 60, 60); t.drum("kit", R(8, 32), BRUSH)
    t.solo("tpt", p, R(0, 8), 62, 80, 84, .8, BLUE); t.play("tpt", 8, tune(), 72, 88, orn=.5, late=.05); t.solo("gtr", p, R(16, 24), 60, 81, 82, 1., BLUE + [2]); t.play("tpt", 24, tune(), 60, 90, orn=.4, late=.05)
    t.comp("saxes", p, R(32), [[(0, .3), (1.5, .4)], [(1.5, .3), (2, .3), (3.5, .4)], [(.5, .3), (3, .9)]], 65, 94, 0); t.comp("bones", p, R(32), [[(1.5, .4)], [(2.5, .3), (3.5, .4)]], 55, 92, 0); t.drum("kit2", R(32), SWING, SFILL); t.solo("alto", p, R(32), 62, 84, 92, .9, BLUE); return t, dict(size=1.4)
def clockmaker():   # Adelaide: two ticks to the second, a music box, and less time than there was
    t = Track(120, 32, seed=59); p = prog("|".join([A_MIN, A_MIN, B_MIN, A_MIN])); R = range
    t.part("tick", 0, -27, .2, .3, drums=True); t.part("box", 10, -22, -.15, .45); t.part("cel", 8, -25, .3, .45); t.part("cb", 43, -24, 0, .25); t.part("bell", 14, -29, -.3, .6); t.part("vla", 41, -26, .3, .4, lead=True)
    t.part("str", 48, -23, 0, .4, True); t.part("timp", 47, -24, .1, .4, True); t.part("tick2", 0, -27, -.3, .3, True, True); t.part("glk", 9, -26, .2, .4, True)
    for i in R(32):
        for h in (0, 2):
            r, q, _ = t.chord_at(p, i, h); a, f = low(r, q); t.n_("cb", i, h, a + 12 if a < 32 else a, 1.2, 86); x = sorted((r + o) % 12 + 72 for o in q); t.n_("timp", i, h, a if a > 35 else a + 12, .5, 90 if h == 0 else 66); t.n_("timp", i, h + 1.5, a if a > 35 else a + 12, .3, 60)
            for k in range(4): t.n_("cel", i, h + k / 2, x[[0, 1, 2, 3][k] if h == 0 else [3, 2, 1, 0][k]], .5, 66); t.n_("str", i, h + k / 2, x[k] - 12, .3, 92 if k == 0 else 76); t.n_("str", i, h + k / 2 + .25, x[0] - 12, .2, 64)
        if i % 4 == 0: t.n_("bell", i, 0, 60 if t.chord_at(p, i, 0)[0] != 1 else 61, 3, 74)
    t.drum("tick", R(32), {76: [(0, 88), (2, 84)], 77: [(1, 76), (3, 74)]}); t.drum("tick2", R(32), {76: [(b + .5, 70) for b in range(4)], 77: [(b / 2 + .25, 50) for b in range(8)], 37: [(b / 4, 44) for b in range(16)]})
    t.play("box", 0, tune(), 72, 90); t.play("vla", 8, tune(), 60, 84); t.play("box", 16, tune(k=.5), 84, 84); t.play("box", 20, tune(k=.5), 84, 84); t.play("box", 24, tune(), 72, 92); t.solo("vla", p, R(17, 24), 58, 76, 78, .8); t.play("glk", 0, tune(), 84, 74); t.solo("glk", p, R(8, 32), 79, 94, 76, .8); return t, dict(size=2.3)
def lamplighter():  # Cornelius: the lights are off, and something in the room is humming your tune
    t = Track(88, 24, seed=61); p = prog("|".join(["C:m6|Db:M7|C:m6|Ab:M7|F:m6|D:h7|G:d7|C:m6", A_MIN, A_MIN])); R = range
    t.part("bass", 32, -24, 0, .2); t.part("hum", 79, -22, .1, .6, lead=True, bend=10); t.part("vib", 11, -25, -.35, .6); t.part("pad", 52, -29, 0, .6); t.part("drip", 0, -32, .45, .7, drums=True); t.part("harp", 46, -27, .35, .5)
    t.part("trem", 44, -24, 0, .5, True); t.part("cel", 42, -23, -.2, .5, True, lead=True); t.part("tom", 48, -25, 0, .5, True, True); t.part("pno", 0, -26, .2, .5, True)
    for i in R(24):
        r, q, _ = t.chord_at(p, i, 0); a, f = low(r, q); t.n_("bass", i, 0, a, 2.6, 82); t.n_("bass", i, 3, f, .8, 66); x = sorted((r + o) % 12 + 60 for o in q)
        for k in range(4): t.n_("vib", i, 1 + k * .5, x[k] + 12 * (i % 2), 2, 54 + 5 * k)
        if i % 2: [t.n_("harp", i, 2 + k / 4, x[k % 4] + 12 + 12 * (k // 4), 1.5, 50 + 3 * k) for k in range(7)]
        for k in range(8): t.n_("pno", i, k / 2, a + 12 + (0 if k % 2 == 0 else 12), .35, 86 if k % 4 == 0 else 66)
    t.comp("pad", p, R(24), [[(0, 3.95)]], 62, 60, 0, 1., True); t.drum("drip", R(24), {76: [(1.75, 50, .5), (3.25, 60, .4)], 81: [(0, 44, .25)]})
    t.play("hum", 0, tune(), 72, 80, late=.05); t.solo("hum", p, R(9, 16), 67, 84, 74, .7); t.play("hum", 16, tune(), 72, 86, orn=.3, late=.05)
    t.comp("trem", p, R(24), [[(0, 3.95)]], 66, 88, 0, 1., True); t.play("cel", 0, tune(), 48, 94); t.solo("cel", p, R(8, 16), 48, 67, 92, .9); t.play("cel", 16, tune(), 60, 96); t.drum("tom", R(24), {41: [(0, 92), (1.5, 66), (2, 84), (3.5, 70)], 45: [(3, 70)], 38: [(2, 54)]}); return t, dict(size=3.)
def pickpocket():   # Nimble Jack: on tiptoe, all the way behind you
    t = Track(116, 32, swing=.6, seed=67); p = prog("|".join(["C:m6|C:m6|G:d7|C:m6|F:m6|C:m6|G:d7|C:m6", A_MIN, B_MIN, A_MIN])); R = range
    t.part("pizz", 45, -21.5, -.2, .3); t.part("bsn", 70, -22, .2, .3, lead=True); t.part("brush", 40, -31, 0, .2, drums=True); t.part("vib", 12, -25, .35, .35); t.part("bcl", 71, -24, -.35, .3, lead=True)
    t.part("xyl", 13, -24, .25, .25, True); t.part("hrn", 56, -25, -.1, .3, True); t.part("kit", 32, -26, 0, .2, True, True); t.part("gtr", 26, -25, .4, .2, True)
    for i in R(32):
        r, q, _ = t.chord_at(p, i, 0); a, f = low(r, q); r2, q2, _ = t.chord_at(p, i, 2); c, g = low(r2, q2)
        for b, m, v in ((0, a + 12, 96), (.5, f + 12, 66), (1.5, a + 24, 78), (2, c + 12, 90), (3, g + 12, 76), (3.5, g + 13, 64)): t.n_("pizz", i, b, m, .25, v)
    t.drum("brush", R(32), {40: [(0, 40)], 38: [(1, 44), (3, 48), (3.5, 30, .4)], 37: [(2.5, 50, .4)]}); t.comp("vib", p, R(8, 32), [[(1, .2), (3, .2)], [(1.5, .2)]], 70, 68, 0)
    t.solo("bsn", p, R(0, 8), 43, 60, 90, 1.); t.play("bsn", 8, tune(), 48, 92, leg=.6, orn=.3); t.play("bcl", 8, [(b + 2, m, d) for b, m, d in tune()[:-1]], 60, 70, leg=.5); t.solo("bcl", p, R(16, 24), 58, 77, 84, 1.); t.play("bsn", 24, tune(), 60, 92, leg=.6)
    t.play("xyl", 0, tune(), 84, 92, leg=.5); t.solo("xyl", p, R(8, 32), 74, 94, 88, .9); t.comp("hrn", p, R(32), [[(1.5, .2), (3.5, .3)], [(0, .2), (3, .2), (3.5, .2)]], 65, 90, 0); t.drum("kit", R(32), {**SWING, 38: [(1, 74), (3, 80), (3.5, 50)]}, SFILL); t.comp("gtr", p, R(32), [[(1, .2), (3, .2)]], 60, 76); return t, dict(size=1.2)
def you():          # you: a piano, and the same piano a moment later
    t = Track(76, 24, seed=71); p = prog("|".join([A_MIN, D_MIN, A_MIN])); R = range; late = lambda n: [(b + 1, m, d) for b, m, d in n if b < 30]
    t.part("pno", 0, -21, -.3, .5); t.part("ghost", 0, -28, .55, .9, hi=1800); t.part("low", 42, -27, 0, .5); t.part("air", 91, -32, 0, .6)
    t.part("str", 49, -23, 0, .5, True); t.part("cel", 42, -23, -.25, .5, True, lead=True); t.part("timp", 47, -28, 0, .5, True); t.part("hrn", 60, -25, .3, .5, True, lead=True)
    for i in R(24):
        for h in (0, 2):
            r, q, _ = t.chord_at(p, i, h); a, f = low(r, q); t.n_("pno", i, h, a + 12, 1.8, 64); t.n_("low", i, h, a + 12 if a < 36 else a, 1.9, 70); x = sorted((r + o) % 12 + 60 - (12 if (r + o) % 12 > 7 else 0) for o in q); t.n_("timp", i, h, a if a > 35 else a + 12, 1, 60)
            for k, b in enumerate((.5, 1, 1.5)): t.n_("pno", i, h + b, x[[1, 2, 3][k]], 1., 44); t.n_("ghost", i, h + b, x[[2, 1, 0][k]] + 12, 1., 40)
    for bar, n, o in ((0, tune(), 72), (8, tune(DEVIL), 72), (16, tune(), 72)): t.play("pno", bar, n, o, 84, leg=1.); t.play("ghost", bar, late(n), o, 78, leg=1.); t.play("cel", bar, n, o - 24, 92, leg=1.)
    t.comp("air", p, R(24), [[(0, 3.95)]], 66, 60, 0, 1., True); t.comp("str", p, R(24), [[(0, 1.95), (2, 1.95)]], 66, 84, 0, 1., True); t.play("hrn", 16, tune(), 60, 88, leg=1.); return t, dict(size=3.2)
TRACKS = dict(bar=bar, table0=table0, table1=table1, table2=table2, shark=shark, widow=widow, drunk=drunk, banker=banker, butcher=butcher, scratch=scratch, out=out, undertaker=undertaker, tailor=tailor, auctioneer=auctioneer, twins=twins, hustler=hustler, clockmaker=clockmaker, lamplighter=lamplighter, pickpocket=pickpocket, you=you)

# ---- played sounds ---------------------------------------------------------------------------
def mixdown(parts, dur):
    x = np.zeros((int(dur * SR), 2))
    for y, t in parts:
        y = y if y.ndim == 2 else np.stack([y, y], 1); i = int(t * SR); y = y[:max(0, len(x) - i)]; x[i:i + len(y)] += y
    return x
def I(prg, notes, dur, g=1., drums=False, lead=False):
    x = synth(notes, prg, dur, drums, lead); return x / np.abs(x).max() * g
def wet(x, size=1.2, w=.35): y = room(x, size, False); return np.concatenate([x, np.zeros((len(y) - len(x), 2))]) + y * w
def played():
    n = lambda ms, t=0., d=1., v=100, st=0.: [(t + i * st, m, d, v) for i, m in enumerate(ms)]
    save("tick", wet(I(11, n([72], 0, .5, 96), 1.6) + .35 * I(9, n([84], 0, .5, 70), 1.6), .8, .2), .5)
    save("mult", wet(I(11, n([67, 72], 0, .7, 104, .045), 1.8) + .4 * I(8, n([84, 91], 0, .6, 90, .045), 1.8), .9, .25), .6)
    save("xmult", wet(I(61, n([60, 63, 67, 72], 0, .22, 116), 1.2) + .5 * I(0, [(0, 49, .3, 70)], 1.2, drums=True) + .5 * I(47, n([36], 0, .6, 110), 1.2), 1.1, .35), .8)
    save("slam", wet(I(61, n([48, 55, 60, 63, 67, 72], 0, .5, 122), 2.2) + .8 * I(47, n([36, 36], 0, 1, 120, .09), 2.2) + .45 * I(0, [(0, 49, 1, 100), (0, 36, .3, 120)], 2.2, drums=True) + .3 * I(9, n([84, 87, 91, 96], .05, .8, 90, .035), 2.2), 1.5, .35))
    save("toll", wet(I(14, n([48], 0, 4, 116), 4.) + .5 * I(47, n([36], 0, 2, 100), 4.) + .35 * I(43, n([36], .02, 2.2, 90), 4.), 2.6, .5), .85)
    save("eight", wet(I(46, n([48, 55, 60, 63, 67, 72, 75, 79, 84], 0, 1.4, 90, .055), 3.6) + .55 * I(52, n([60, 63, 67], .35, 2, 84), 3.6) + .5 * I(47, [(k * .055, 36, .2, 36 + 5 * k) for k in range(12)], 3.6) + .5 * I(14, n([72], .55, 2, 90), 3.6), 2.2, .45), .75)
    s = .17; T4 = [(0, 67, 1), (1, 72, 1), (2, 74, .5), (2.5, 76, .5), (3, 74, 1), (4, 72, 4)]      # winning is the tune's last phrase, in the major
    w = [(b * s, m, d * s * .9, 112) for b, m, d in T4]
    save("win", wet(I(56, w, 2.8, .8) + .7 * I(57, [(t, m - 12, d, v) for t, m, d, v in w], 2.8) + .6 * I(61, n([48, 60, 64, 67], 4 * s, 4 * s, 116), 2.8) + .5 * I(0, [(3 * s + k * s / 4, 38, .1, 60 + 12 * k) for k in range(4)] + [(4 * s, 49, 1, 110), (4 * s, 36, .3, 120)], 2.8, drums=True) + .3 * I(32, n([36], 4 * s, .7, 110), 2.8), 1.5, .3), .8)
    s = .3; w = [(b * s, m, d * s * .95, v) for b, m, d, v in ((0, 55, 1, 100), (1, 60, 1, 96), (2, 62, .5, 92), (2.5, 63, 1.5, 100), (4, 61, 1, 90), (5, 60, 3.5, 84))]        # losing is the first, and it gives up
    save("lose", wet(I(57, w, 3.6, .8, lead=True) + .6 * I(58, [(0, 36, .5, 90), (4 * s, 37, .5, 90), (5 * s, 36, 1.2, 92)], 3.6) + .4 * I(0, n([51, 55, 57, 62], 5 * s, 1.4, 70), 3.6) + .3 * I(40, [(5 * s, 40, 1, 80)], 3.6, drums=True), 1.8, .35), .7)
    save("unlock", wet(I(8, n([72, 76, 79, 83, 86, 91], 0, 1.2, 96, .075), 2.6) + .5 * I(46, n([48, 55, 60, 64], 0, 1.6, 84, .03), 2.6) + .4 * I(49, n([60, 64, 67, 71], .3, 1.3, 70), 2.6), 1.8, .4), .7)
    w = [(b, 84 + m, d) for b, m, d in tune()]; x = whistle(w, 60 / 104); save("whistle", wet(np.stack([x, x], 1), 2.2, .4), .6)
    voices()
def voices():       # everybody talks on their own instrument
    n = lambda m, d: [(0., m, d, 104)]
    for k, (prg, m) in dict(shark=(67, 43), widow=(45, 67), drunk=(58, 38), banker=(6, 60), butcher=(70, 43), scratch=(43, 36), undertaker=(57, 38), tailor=(71, 67), auctioneer=(105, 60),
            twins=(3, 72), hustler=(59, 60), clockmaker=(10, 72), lamplighter=(79, 67), pickpocket=(12, 60), you=(0, 60)).items():
        save("voice_" + k, wet(I(prg, n(m, .10), .5), .5, .12), .6)
    x = I(115, [(0, 76, .1, 110)], .4); save("tock", wet(x, .5, .15), .5)       # the last seconds on the Clockmaker's clock

def job(n):
    if n == "played": return played()
    if n == "voices": return voices()
    t, o = TRACKS[n](); render(n, t, **o)
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); names = sys.argv[1:] or [*TRACKS, "played"]
    with Pool(min(4, os.cpu_count() or 1)) as pool: pool.map(job, names, chunksize=1)
