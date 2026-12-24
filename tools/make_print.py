"""Ink texture, ball numerals and the app icon. Needs numpy, pillow and fonttools.
   python3 tools/make_print.py"""
import io, os
import numpy as np
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
rng = np.random.default_rng(8)

def noise(n, lo, hi):
    """Tileable band-passed noise, 0..1."""
    f = np.fft.fft2(rng.standard_normal((n, n)))
    k = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    f *= (k > lo) * np.exp(-(k / hi) ** 2)
    x = np.fft.ifft2(f).real
    x = np.argsort(np.argsort(x, axis=None)).reshape(n, n) / (n * n - 1)     # flat histogram
    return (x * 255).astype('uint8')

Image.fromarray(np.dstack([noise(512, 3, 26), noise(512, 3, 26), noise(512, 40, 210)])).save(f'{ROOT}/print/noise.png')

def font(name, size):
    t = TTFont(f'{ROOT}/fonts/{name}.woff2'); t.flavor = None
    b = io.BytesIO(); t.save(b); b.seek(0)
    return ImageFont.truetype(b, size)

im = Image.new('L', (512, 512), 0); d = ImageDraw.Draw(im)
for n in range(1, 16):
    d.text((n % 4 * 128 + 64, n // 4 * 128 + 66), str(n), 255, font=font('league', 112), anchor='mm')
Image.merge('RGBA', (Image.new('L', im.size, 255),) * 3 + (im,)).save(f'{ROOT}/print/digits.png')

P, K, R = '#ead9b8', '#1c1916', '#c4341f'
ic = Image.new('RGB', (512, 512), R)
fig = Image.open(f'{ROOT}/figures/scratch.png').crop((60, 0, 790, 730)).resize((512, 512), Image.LANCZOS)
ic.paste(fig, (0, 14), fig); ImageDraw.Draw(ic).rectangle((0, 0, 511, 511), outline=K, width=18)
ic.save(f'{ROOT}/icon.png')
