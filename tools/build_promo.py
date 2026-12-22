"""Baut Spiel-Icon (512x512) und Titelbild (1920x1080) aus den Spielgrafiken.

Aufruf: python tools/build_promo.py   -> ../out/promo/Icon.png, ../out/promo/Titelbild.png
Grafiken: chierit "Elementals" (CC BY 4.0), LuizMelo (CC0), ansimuz (CC0).
"""
import math
import pathlib
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

OUT = pathlib.Path(__file__).resolve().parents[2] / "out"
FONT = r"C:\Windows\Fonts\ariblk.ttf"
NEAREST, BICUBIC = Image.Resampling.NEAREST, Image.Resampling.BICUBIC


def sprite(sheet, box, scale, flip=False):
    x, y, w, h = box
    im = Image.open(OUT / sheet).convert("RGBA").crop((x, y, x + w, y + h))
    im = im.resize((round(w * scale), round(h * scale)), NEAREST)
    return im.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip else im


def add_light(base, light):
    """Licht addieren (light = RGB auf Schwarz)."""
    return Image.merge("RGBA", (*ImageChops.add(base.convert("RGB"), light).split(), Image.new("L", base.size, 255)))


def glow_spot(size, center, radius, color, power=1.0):
    small = (size[0] // 8, size[1] // 8)
    mask = Image.new("L", small, 0)
    px = mask.load()
    for y in range(small[1]):
        for x in range(small[0]):
            d = math.hypot(x * 8 - center[0], y * 8 - center[1]) / radius
            if d < 1:
                px[x, y] = int(255 * power * (1 - d) ** 2)
    mask = mask.resize(size, BICUBIC)
    return Image.composite(Image.new("RGB", size, color), Image.new("RGB", size), mask)


def rays(size, center, color, count, strength, seed):
    rng = random.Random(seed)
    mask = Image.new("L", size, 0)
    d = ImageDraw.Draw(mask)
    far = max(size) * 1.5
    for i in range(count):
        a = 2 * math.pi * (i + rng.random() * 0.5) / count
        w = rng.uniform(0.25, 0.55) * math.pi / count
        d.polygon([center] + [(center[0] + far * math.cos(a + s), center[1] + far * math.sin(a + s)) for s in (-w, w)],
                  fill=int(255 * strength * rng.uniform(0.5, 1)))
    mask = mask.filter(ImageFilter.GaussianBlur(size[1] / 270))
    return Image.composite(Image.new("RGB", size, color), Image.new("RGB", size), mask)


def grow(alpha, px):
    """Umriss: Maske um px vergroessern."""
    small = alpha
    while px > 0:
        step = min(px, 4)
        small = small.filter(ImageFilter.MaxFilter(step * 2 + 1))
        px -= step
    return small


def place(base, im, pos, glow, outline, blur):
    """Figur mit dunklem Umriss, hellem Rand und farbigem Leuchten einsetzen."""
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    layer.paste(im, pos)
    a = layer.getchannel("A").point(lambda v: 255 if v > 90 else 0)
    halo = grow(a, outline * 2).filter(ImageFilter.GaussianBlur(blur))
    base = add_light(base, Image.composite(Image.new("RGB", base.size, glow), Image.new("RGB", base.size), halo))
    base.paste(glow, (0, 0), grow(a, outline * 2))
    base.paste((12, 6, 24), (0, 0), grow(a, outline))
    base.alpha_composite(layer)
    return base


def sparks(base, center, spread, colors, count, size, seed):
    rng = random.Random(seed)
    light = Image.new("RGB", base.size)
    d = ImageDraw.Draw(light)
    for _ in range(count):
        x, y = rng.gauss(center[0], spread[0]), rng.gauss(center[1], spread[1])
        s = rng.choice((1, 1, 2, 3)) * size
        d.rectangle((x, y, x + s, y + s), fill=rng.choice(colors))
    return add_light(add_light(base, light.filter(ImageFilter.GaussianBlur(size * 2))), light)


def title(text, height, top, bottom, stroke):
    """Schraeges Logo mit Farbverlauf."""
    font = ImageFont.truetype(FONT, height)
    l, t, r, b = font.getbbox(text, stroke_width=stroke)
    pad = height // 2
    size = (r - l + pad * 2, b - t + pad)
    pos = (pad - l, pad // 2 - t)

    def mask(width, dy=0):
        m = Image.new("L", size, 0)
        ImageDraw.Draw(m).text((pos[0], pos[1] + dy), text, font=font, fill=255, stroke_width=width)
        return m

    fill = Image.new("RGB", (1, size[1]))
    y0, y1 = pad // 2 + stroke, size[1] - pad // 2 - stroke
    for y in range(size[1]):
        k = min(1, max(0, (y - y0) / (y1 - y0)))
        c = [round(p + (q - p) * k) for p, q in zip(top, bottom)]
        if 0.47 < k < 0.53:
            c = [min(255, v + 45) for v in c]
        fill.putpixel((0, y), tuple(c))
    im = Image.new("RGBA", size, (0, 0, 0, 0))
    im.paste((10, 4, 22), (0, 0), mask(stroke, stroke // 2))
    im.paste((10, 4, 22), (0, 0), mask(stroke))
    im.paste((255, 255, 255), (0, 0), mask(stroke // 3))
    im.paste(fill.resize(size), (0, 0), mask(0))
    shear = 0.18
    extra = int(size[1] * shear)
    return im.transform((size[0] + extra, size[1]), Image.Transform.AFFINE, (1, shear, -extra, 0, 1, 0), BICUBIC)


def put_title(base, im, center, glow, blur):
    pos = (center[0] - im.width // 2, center[1] - im.height // 2)
    m = Image.new("L", base.size, 0)
    m.paste(im.getchannel("A"), pos)
    halo = m.filter(ImageFilter.GaussianBlur(blur))
    base = add_light(base, Image.composite(Image.new("RGB", base.size, glow), Image.new("RGB", base.size), halo))
    base.alpha_composite(im, pos)
    return base


def vignette(base, strength):
    w, h = base.size
    light = glow_spot((w, h), (w / 2, h / 2), math.hypot(w, h) * 0.75, (255, 255, 255)).convert("L")
    dark = ImageChops.invert(light).point(lambda v: int(max(0, v - 90) * strength))
    base.paste((6, 2, 18), (0, 0), dark)
    return base


def cover():
    size = (1920, 1080)
    base = Image.new("RGBA", size, (10, 0, 30, 255))
    for x in (0, 512):
        layer = sprite("Backgrounds.png", (x, 612, 384, 204), 5.4)
        base.alpha_composite(layer.crop((77, 0, 77 + 1920, 1080)))
    moon = (955, 370)
    base = add_light(base, rays(size, moon, (120, 50, 200), 26, 0.45, 3))
    base = add_light(base, glow_spot(size, moon, 760, (170, 70, 255), 0.8))
    base = add_light(base, glow_spot(size, (260, 760), 900, (255, 90, 10), 0.75))
    base = add_light(base, glow_spot(size, (1660, 760), 900, (0, 130, 255), 0.75))
    # Schattengeist gross hinter den Helden
    ghost = sprite("Bosses.png", (123, 360, 40, 90), 8)
    base = place(base, ghost, (moon[0] - ghost.width // 2, 15), (170, 40, 255), 4, 45)

    feet = 800
    fire = sprite("Mythic_Fire.png", (860, 46, 83, 89), 8.5)
    base = place(base, fire, (70, feet - fire.height), (255, 120, 20), 5, 34)
    tide = sprite("Mythic_Tide.png", (455, 0, 65, 39), 11, flip=True)
    base = place(base, tide, (1210, feet - tide.height), (60, 190, 255), 5, 34)
    rock = sprite("Mythic_Crystal.png", (0, 0, 43, 39), 11)
    base = place(base, rock, (770, feet + 25 - rock.height), (90, 255, 220), 5, 28)
    base = sparks(base, (420, 520), (330, 260), [(255, 170, 40), (255, 90, 10), (255, 230, 120)], 130, 4, 1)
    base = sparks(base, (1500, 520), (330, 260), [(80, 200, 255), (30, 120, 255), (200, 240, 255)], 130, 4, 2)
    base = vignette(base, 0.45)
    base = put_title(base, title("AWAKENED", 165, (255, 250, 200), (255, 140, 10), 20), (960, 845), (190, 60, 0), 26)
    base = put_title(base, title("HUNTERS", 165, (230, 250, 255), (120, 60, 255), 20), (960, 985), (80, 30, 220), 26)
    return base.convert("RGB")


def icon():
    size = (1024, 1024)
    base = Image.new("RGBA", size, (40, 6, 70, 255))
    for x in (0, 512):
        layer = sprite("Backgrounds.png", (x, 612, 384, 204), 6)
        base.alpha_composite(layer.crop((640, 0, 1664, 1024)))
    c = (512, 470)
    base = add_light(base, rays(size, c, (190, 60, 255), 22, 0.6, 5))
    base = add_light(base, glow_spot(size, c, 640, (200, 70, 255), 0.95))
    base = add_light(base, glow_spot(size, (640, 300), 520, (255, 110, 10), 0.8))
    base = place(base, sprite("Bosses.png", (123, 360, 40, 90), 10.5), (590, 385), (190, 50, 255), 6, 40)
    base = place(base, sprite("Mythic_Fire.png", (860, 46, 83, 89), 14), (-40, -95), (255, 150, 30), 7, 36)
    base = sparks(base, (560, 420), (300, 280), [(255, 170, 40), (255, 90, 10), (255, 230, 120)], 90, 6, 4)
    base = vignette(base, 0.5)
    return base.convert("RGB").resize((512, 512), Image.Resampling.LANCZOS)


if __name__ == "__main__":
    (OUT / "promo").mkdir(exist_ok=True)
    icon().save(OUT / "promo" / "Icon.png")
    cover().save(OUT / "promo" / "Titelbild.png")
    print("fertig:", OUT / "promo")
