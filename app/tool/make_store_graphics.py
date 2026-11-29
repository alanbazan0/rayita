"""Genera los gráficos de la ficha de Google Play en docs/store/ con Pillow.

Uso: python3 app/tool/make_store_graphics.py

- icon-512.png: ícono de alta resolución (512 x 512, PNG de 32 bits, < 1 MB).
- feature-graphic-es.png / feature-graphic-en.png: gráfico de funciones (1024 x 500).

Mismo diseño que el ícono de la app: marcas de conteo (4 rayas y la tachada del 5.º)
sobre el degradado índigo. Las capturas de pantalla NO se generan aquí: salen de la app real.
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs", "store")
ICON = os.path.join(ROOT, "app", "assets", "icon", "app_icon.png")

TOP, BOTTOM = (0x7A, 0x90, 0xE8), (0x4A, 0x4C, 0xC9)
FONTS = [
    "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    "/System/Library/Fonts/Helvetica.ttc",
]
FONTS_REGULAR = [
    "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf",
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Helvetica.ttc",
]


def font(paths, size):
    for p in paths:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def gradient(w, h):
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        for x in range(w):
            t = (x + y) / (w + h - 2)
            px[x, y] = tuple(int(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3))
    return img


def tally(height, bar_w, color=(255, 255, 255, 255)):
    """Un grupo de 5: cuatro rayas y la tachada. Fondo transparente, con sombra suave."""
    ss = 3
    gw = int(height * 0.95)
    w, h = (gw + 40) * ss, (height + 40) * ss
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x0, y0 = 20 * ss, 20 * ss
    bw = bar_w * ss
    for i in range(4):
        x = x0 + (gw * ss) * (0.08 + 0.28 * i)
        d.line([(x, y0), (x, y0 + height * ss)], fill=color, width=bw)
        for cx, cy in ((x, y0), (x, y0 + height * ss)):
            d.ellipse([cx - bw / 2, cy - bw / 2, cx + bw / 2, cy + bw / 2], fill=color)
    d.line(
        [(x0 - gw * ss * 0.12, y0 + height * ss * 0.78), (x0 + gw * ss * 1.05, y0 + height * ss * 0.2)],
        fill=color,
        width=bw,
    )
    shadow = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    shadow.putalpha(layer.getchannel("A").point(lambda a: int(a * 0.28)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(10 * ss))
    out = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    out.alpha_composite(shadow, (0, 8 * ss))
    out.alpha_composite(layer)
    return out.resize((w // ss, h // ss), Image.LANCZOS)


def icon_512():
    img = Image.open(ICON).convert("RGBA").resize((512, 512), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "icon-512.png")
    img.save(path, optimize=True)
    return path


def feature(lang):
    w, h = 1024, 500
    bg = gradient(w, h).convert("RGBA")
    # Brillo suave arriba a la izquierda, como en el ícono.
    glow = Image.new("L", (w, h), 0)
    ImageDraw.Draw(glow).ellipse([-200, -260, 520, 240], fill=40)
    glow = glow.filter(ImageFilter.GaussianBlur(90))
    bg = Image.composite(Image.new("RGBA", (w, h), (255, 255, 255, 255)), bg, glow)

    # Dos grupos completos de rayitas (10 días) a la derecha, sin encimarse ni cortarse.
    for i in range(2):
        g = tally(210, 20)
        bg.alpha_composite(g, (545 + i * 225, 125))

    d = ImageDraw.Draw(bg)
    title = "Rayita"
    tagline = {
        "es": ["Hábitos día a día,", "rayita por rayita"],
        "en": ["One day at a time,", "one tally at a time"],
    }[lang]
    d.text((70, 120), title, font=font(FONTS, 130), fill=(255, 255, 255, 255))
    for i, line in enumerate(tagline):
        f = font(FONTS_REGULAR, 40)
        # Las rayitas empiezan en x = 545: el texto no puede llegar hasta ellas.
        assert 74 + d.textlength(line, font=f) < 520, f"el texto invade las rayitas: {line}"
        d.text((74, 280 + i * 52), line, font=f, fill=(255, 255, 255, 230))
    path = os.path.join(OUT, f"feature-graphic-{lang}.png")
    bg.convert("RGB").save(path, optimize=True)
    return path


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for p in (icon_512(), feature("es"), feature("en")):
        im = Image.open(p)
        print(p, im.size, f"{os.path.getsize(p) / 1024:.0f} KB")
