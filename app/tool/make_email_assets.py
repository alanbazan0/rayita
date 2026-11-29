"""Genera el logo de los correos (app/web/email/logo.png) con Pillow.

Uso: python3 app/tool/make_email_assets.py

Mismas marcas de conteo que el ícono de la app (cuatro rayas blancas y la tachada dorada), sobre fondo
transparente y al doble de resolución para pantallas retina. Se publica con la web y los correos lo
cargan desde https://rayita.alanbazan.com.mx/email/logo.png.
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "app", "web", "email", "logo.png")

W, H, SS = 160, 96, 4  # 2x del tamaño con el que se muestra (80 x 48)
GOLD = (255, 209, 102, 255)
WHITE = (255, 255, 255, 255)


def main():
    img = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bar = 11 * SS
    xs = [34, 62, 90, 118]
    top, bottom = 14, 82
    for x in xs:
        d.line([(x * SS, top * SS), (x * SS, bottom * SS)], fill=WHITE, width=bar)
        for y in (top, bottom):
            d.ellipse([x * SS - bar / 2, y * SS - bar / 2, x * SS + bar / 2, y * SS + bar / 2], fill=WHITE)
    d.line([(16 * SS, 70 * SS), (138 * SS, 28 * SS)], fill=GOLD, width=bar)
    for p in ((16, 70), (138, 28)):
        d.ellipse([p[0] * SS - bar / 2, p[1] * SS - bar / 2, p[0] * SS + bar / 2, p[1] * SS + bar / 2], fill=GOLD)
    img = img.resize((W, H), Image.LANCZOS)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT, optimize=True)
    print(OUT, img.size, f"{os.path.getsize(OUT) / 1024:.1f} KB")


if __name__ == "__main__":
    main()
