"""Genera las imágenes para redes sociales (Facebook) en docs/social/ con Pillow.

Uso: python3 app/tool/make_social_graphics.py

- facebook-portada-1640x624.png: portada de la página. El texto y las rayitas quedan en la zona
  central (~1110 px), que es lo que se ve en el celular, donde los lados se recortan.
- facebook-perfil-1024.png: foto de perfil (se muestra en círculo; el motivo queda dentro del círculo).
- facebook-enlace-1200x630.png: imagen para compartir el enlace o publicar.
- facebook-cuadrada-1080.png: publicación cuadrada con una captura real de la app.

Reutiliza el degradado, las rayitas y las fuentes de make_store_graphics.py.
"""
import os

from PIL import Image, ImageDraw, ImageFilter

import make_store_graphics as store

ROOT = store.ROOT
OUT = os.path.join(ROOT, "docs", "social")
SHOT = os.path.join(ROOT, "docs", "store", "screenshots", "es-419", "1-pantalla-principal.png")
WHITE = (255, 255, 255, 255)


def tally(height, bar_w, color=WHITE):
    """Como store.tally, pero con margen a los lados: la tachada sobresale y allí no se recorta."""
    ss = 3
    gw = int(height * 0.95)
    pad = int(gw * 0.3)
    w, h = (gw + 2 * pad) * ss, (height + 40) * ss
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x0, y0 = pad * ss, 20 * ss
    bw = bar_w * ss
    for i in range(4):
        x = x0 + (gw * ss) * (0.08 + 0.28 * i)
        d.line([(x, y0), (x, y0 + height * ss)], fill=color, width=bw)
        for cy in (y0, y0 + height * ss):
            d.ellipse([x - bw / 2, cy - bw / 2, x + bw / 2, cy + bw / 2], fill=color)
    a = (x0 - gw * ss * 0.12, y0 + height * ss * 0.78)
    b = (x0 + gw * ss * 1.05, y0 + height * ss * 0.2)
    d.line([a, b], fill=color, width=bw)
    for cx, cy in (a, b):
        d.ellipse([cx - bw / 2, cy - bw / 2, cx + bw / 2, cy + bw / 2], fill=color)
    shadow = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    shadow.putalpha(layer.getchannel("A").point(lambda v: int(v * 0.28)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(10 * ss))
    out = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    out.alpha_composite(shadow, (0, 8 * ss))
    out.alpha_composite(layer)
    return out.resize((w // ss, h // ss), Image.LANCZOS)


def base(w, h):
    bg = store.gradient(w, h).convert("RGBA")
    glow = Image.new("L", (w, h), 0)
    ImageDraw.Draw(glow).ellipse([-w * 0.2, -h * 0.5, w * 0.5, h * 0.5], fill=40)
    glow = glow.filter(ImageFilter.GaussianBlur(max(w, h) // 11))
    return Image.composite(Image.new("RGBA", (w, h), WHITE), bg, glow)


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    img.convert("RGB").save(path, optimize=True)
    return path


def cover():
    w, h = 1640, 624
    bg = base(w, h)
    d = ImageDraw.Draw(bg)
    # Zona segura: x entre 265 y 1375 (la vista de celular recorta los lados).
    d.text((330, 170), "Rayita", font=store.font(store.FONTS, 150), fill=WHITE)
    for i, line in enumerate(["Hábitos día a día,", "rayita por rayita"]):
        d.text((336, 350 + i * 56), line, font=store.font(store.FONTS_REGULAR, 44), fill=(255, 255, 255, 230))
    bg.alpha_composite(tally(220, 22), (820, 150))
    bg.alpha_composite(tally(150, 15), (1090, 225))
    return save(bg, "facebook-portada-1640x624.png")


def profile():
    s = 1024
    bg = base(s, s)
    g = tally(520, 52)
    bg.alpha_composite(g, ((s - g.width) // 2, (s - g.height) // 2 - 10))
    return save(bg, "facebook-perfil-1024.png")


def link_image():
    w, h = 1200, 630
    bg = base(w, h)
    d = ImageDraw.Draw(bg)
    d.text((80, 140), "Rayita", font=store.font(store.FONTS, 160), fill=WHITE)
    for i, line in enumerate(["Hábitos día a día,", "rayita por rayita"]):
        d.text((86, 336 + i * 60), line, font=store.font(store.FONTS_REGULAR, 48), fill=(255, 255, 255, 230))
    # Botón "Gratis en Google Play"
    f = store.font(store.FONTS, 36)
    label = "Gratis en Google Play"
    bw = int(d.textlength(label, font=f)) + 80
    d.rounded_rectangle([86, 500, 86 + bw, 576], radius=38, fill=WHITE)
    d.text((86 + 40, 516), label, font=f, fill=(0x5C, 0x5E, 0xDD, 255))
    bg.alpha_composite(tally(250, 24), (740, 190))
    return save(bg, "facebook-enlace-1200x630.png")


def square():
    s = 1080
    bg = base(s, s)
    d = ImageDraw.Draw(bg)
    d.text((s // 2, 120), "Rayita", font=store.font(store.FONTS, 120), fill=WHITE, anchor="mm")
    d.text((s // 2, 215), "Hábitos día a día, rayita por rayita", font=store.font(store.FONTS_REGULAR, 40),
           fill=(255, 255, 255, 235), anchor="mm")
    shot = Image.open(SHOT).convert("RGBA")
    tw = 560
    shot = shot.resize((tw, int(shot.height * tw / shot.width)), Image.LANCZOS)
    top = 290
    visible = s - top - 40
    shot = shot.crop((0, 0, tw, visible))
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, shot.width, shot.height + 80], radius=48, fill=255)
    frame = Image.new("RGBA", (tw + 24, visible + 12), (15, 22, 33, 255))
    fm = Image.new("L", frame.size, 0)
    ImageDraw.Draw(fm).rounded_rectangle([0, 0, frame.width, frame.height + 80], radius=58, fill=255)
    shadow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([(s - frame.width) // 2, top + 14, (s + frame.width) // 2, s + 60],
                                             radius=58, fill=(10, 12, 60, 110))
    bg.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(24)))
    bg.paste(frame, ((s - frame.width) // 2, top - 12), fm)
    bg.paste(shot, ((s - tw) // 2, top), mask)
    return save(bg, "facebook-cuadrada-1080.png")


if __name__ == "__main__":
    for p in (cover(), profile(), link_image(), square()):
        im = Image.open(p)
        print(p, im.size, f"{os.path.getsize(p) / 1024:.0f} KB")
