"""Ball textures (equirect), flat icons, felt/wood/floor tiles and the reflection panorama.
usage: python tools/make_textures.py <path to @iconify-json/game-icons/icons.json>"""
import json, re, sys, io, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import resvg_py
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(ROOT, "assets")
rng = np.random.default_rng(8)

# ---- balls
COL = {1: "e8b21c", 2: "1f4fae", 3: "cf2b22", 4: "5b2c8a", 5: "e8691c", 6: "14714a", 7: "7d1a22", 8: "121114"}
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
W, H = 1024, 512
v, u = np.mgrid[0:H, 0:W]
th = (u + .5) / W * 2 * np.pi; ph = (v + .5) / H * np.pi
D = np.stack([np.sin(th) * np.sin(ph), np.cos(ph), np.cos(th) * np.sin(ph)], -1)
def aa(x, w=.012): return np.clip(x / w + .5, 0, 1)[..., None]
IV = rgb("f4ead2")
def find_font():
    from fontTools.ttLib import TTFont
    f = TTFont(os.path.join(A, "fonts/barlow700.woff2")); f.flavor = None
    b = io.BytesIO(); f.save(b); b.seek(0); return b
FB = find_font()
def glyph(t):
    im = Image.new("L", (512, 512)); d = ImageDraw.Draw(im); FB.seek(0)
    f = ImageFont.truetype(FB, 380 if len(t) == 1 else 330)
    d.text((256, 256), t, 255, font=f, anchor="mm")
    if t in "69": d.rectangle((190, 408, 322, 430), fill=255)
    return np.asarray(im, float) / 255
def ball(n):
    if n == 0:
        c = np.broadcast_to(rgb("f7f0de"), (H, W, 3)).copy()
        for ax in range(3):   # red measle dots so the spin reads
            r = np.sqrt(np.clip(1 - D[..., ax] ** 2, 0, 1))
            m = aa(.13 - r); c = c * (1 - m) + rgb("c8261f") * m
        return c
    base = rgb(COL[n if n < 9 else n - 8])
    c = np.broadcast_to(base, (H, W, 3)).copy()
    if n > 8:
        m = aa(np.abs(D[..., 1]) - .60); c = c * (1 - m) + IV * m
    r = np.sqrt(np.clip(1 - D[..., 2] ** 2, 0, 1))
    m = aa(.47 - r); c = c * (1 - m) + IV * m
    g = glyph(str(n)); s = np.sign(D[..., 2]); R = .40
    gx = ((D[..., 0] * s / R + 1) * 256).astype(int).clip(0, 511); gy = ((-D[..., 1] / R + 1) * 256).astype(int).clip(0, 511)
    k = (np.maximum(abs(D[..., 0]), abs(D[..., 1])) < R) * g[gy, gx]
    return c * (1 - k[..., None]) + rgb("17120f") * k[..., None]
for n in range(16):
    Image.fromarray(ball(n).clip(0, 255).astype("uint8")).save(f"{A}/textures/ball_{n}.png")

# ---- icons
icons = json.load(open(sys.argv[1]))["icons"]
src = open(f"{ROOT}/scripts/data.gd").read()
extra = ["eight-ball", "all-seeing-eye", "speaker", "coins", "flame", "candle-flame", "padlock", "rolling-dices", "heart-organ", "perspective-dice-six-faces-random", "pool-triangle", "shop", "crown-coin", "charm"]
for name in sorted(set(re.findall(r'"icon": "([^"]+)"', src)) | set(e for e in extra if e in icons)):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="256" height="256">{icons[name]["body"].replace("currentColor", "#ffffff")}</svg>'
    open(f"{A}/icons/{name}.png", "wb").write(bytes(resvg_py.svg_to_bytes(svg_string=svg)))

# ---- tiling noise textures
def fnoise(n, beta, sx=1, sy=1):
    fy = np.fft.fftfreq(n)[:, None] * sy; fx = np.fft.fftfreq(n)[None] * sx
    f = np.hypot(fx, fy); f[0, 0] = 1; a = f ** (-beta); a[0, 0] = 0
    x = np.fft.ifft2(a * np.exp(2j * np.pi * rng.random((n, n)))).real
    return (x - x.mean()) / x.std()
N = 1024
def save(n, a): Image.fromarray(a.clip(0, 255).astype("uint8")).save(f"{A}/textures/{n}.png")
felt = 205 + 9 * fnoise(N, 0) + 9 * fnoise(N, 1.2) + 8 * fnoise(N, .6, 1, 6)
save("felt", felt)
grain = fnoise(N, 1.1, 22, 1); rings = np.sin(fnoise(N, 1.9, 7, 1) * 5)
wood = 165 + 24 * grain + 22 * rings
save("wood", wood)
# floor: worn planks
pl = np.zeros((N, N)); k = 8
for i in range(k):
    y0, y1 = i * N // k, (i + 1) * N // k
    strip = 105 + 16 * fnoise(N, 1.2, 1, 20)[y0:y1] + rng.uniform(-22, 22)
    cut = rng.integers(0, N); strip[:, cut:cut + 3] = 22; strip = np.roll(strip, 0, 1); strip[:, cut:] += rng.uniform(-18, 18)
    strip[:4] = 20; pl[y0:y1] = strip
save("floor", pl)
save("noise", 128 + 42 * fnoise(512, 1.3))

# ---- reflection panorama: a dark room with hanging lamps and a warm bar
w, h = 1024, 512
vv, uu = np.mgrid[0:h, 0:w]; el = 90 - (vv + .5) / h * 180; az = (uu + .5) / w * 360 - 180
img = np.zeros((h, w, 3)); img += np.array([10, 7, 9]) + np.clip(el, 0, 90)[..., None] / 90 * np.array([16, 10, 9])
def box(a, e, sa, se, col, soft=3.):
    m = np.clip((sa - abs(az - a)) / soft + .5, 0, 1) * np.clip((se - abs(el - e)) / soft + .5, 0, 1)
    global img; img = img + m[..., None] * np.array(col, float)
for a in (-150, -90, -30, 30, 90, 150): box(a, 66, 17, 5, (255, 214, 150))
for a in range(-170, 180, 26): box(a, 9 + (a * 7 % 5), 3 + a % 3, 5, ((150, 60, 30), (60, 90, 80), (140, 100, 40))[a % 3], 2)
box(0, 18, 180, 1.2, (60, 26, 18)); box(180, 30, 25, 6, (150, 30, 24)); box(-180, 30, 25, 6, (150, 30, 24))
im = Image.fromarray(img.clip(0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.5)); im.save(f"{A}/textures/room.png")
