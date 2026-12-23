"""Draws the app icon and writes it in every size the platforms ask for.

    python3 tool/icon.py      (needs Pillow)

A leaf with a red phi for "folio", as a rubricator would have set it.
"""

import json
import pathlib

from PIL import Image, ImageDraw, ImageFont

APP = pathlib.Path(__file__).parent.parent / 'app'
FONT = str(APP / 'assets/fonts/GentiumPlus-Regular.ttf')
BLUE, PAPER, SHADE, RED = '#26506E', '#FFFFFF', '#C9D3DB', '#A42A22'
N = 2048


def leaf(scale):
    """The leaf on a transparent ground, [scale] of the icon high."""
    image = Image.new('RGBA', (N, N))
    draw = ImageDraw.Draw(image)
    h = N * scale
    w = h * 0.76
    x, y, fold = (N - w) / 2, (N - h) / 2, w * 0.24
    r, b = x + w, y + h
    draw.polygon([(x, y), (r - fold, y), (r, y + fold), (r, b), (x, b)], fill=PAPER)
    draw.polygon([(r - fold, y), (r, y + fold), (r - fold, y + fold)], fill=SHADE)
    font = ImageFont.truetype(FONT, int(h * 0.92))
    left, top, right, bottom = draw.textbbox((0, 0), 'φ', font=font)
    middle = (x + w / 2 - (left + right) / 2, y + h * 0.54 - (top + bottom) / 2)
    draw.text(middle, 'φ', font=font, fill=RED)
    return image


def icon(scale=0.66, radius=0):
    image = Image.new('RGBA', (N, N))
    ImageDraw.Draw(image).rounded_rectangle([0, 0, N - 1, N - 1], N * radius, fill=BLUE)
    image.alpha_composite(leaf(scale))
    return image


def save(image, path, size, alpha=True):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.resize((size, size), Image.LANCZOS).convert('RGBA' if alpha else 'RGB').save(path, optimize=True)


def main():
    square, rounded = icon(), icon(radius=0.22)
    for folder in ('ios/Runner', 'macos/Runner'):
        icons = APP / folder / 'Assets.xcassets/AppIcon.appiconset'
        for entry in json.loads((icons / 'Contents.json').read_text())['images']:
            if 'filename' in entry:
                size = float(entry['size'].split('x')[0]) * int(entry['scale'][0])
                ios = folder.startswith('ios')
                save(square if ios else rounded, icons / entry['filename'], round(size), alpha=not ios)
    res = APP / 'android/app/src/main/res'
    for name, factor in dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4).items():
        save(rounded, res / f'mipmap-{name}/ic_launcher.png', round(48 * factor))
        # Launchers cut an adaptive icon to its middle two thirds.
        save(leaf(0.42), res / f'mipmap-{name}/ic_launcher_foreground.png', round(108 * factor))
    save(rounded, APP / 'web/favicon.png', 48)
    save(rounded, APP / 'assets/icon.png', 224)
    for size in (192, 512):
        save(rounded, APP / f'web/icons/Icon-{size}.png', size)
        save(icon(0.52), APP / f'web/icons/Icon-maskable-{size}.png', size)
    rounded.resize((256, 256), Image.LANCZOS).save(
        APP / 'windows/runner/resources/app_icon.ico', sizes=[(s, s) for s in (16, 32, 48, 64, 128, 256)]
    )


main()
