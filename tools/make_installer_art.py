#!/usr/bin/env python3
"""Prépare les images de l'installateur Windows (installer/) à partir des captures du jeu et du logo."""
import os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SHOTS = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "installer", "src")
OUT = os.path.join(ROOT, "installer")
ORDER = ["w1_sanctuaire", "w1_vue", "w2_cite", "w3_caverne", "w4_desert", "w4_vue", "w5_arene", "w5_coeur"]

logo = Image.open(os.path.join(ROOT, "assets", "logo.png")).convert("RGBA")
icon = Image.open(os.path.join(ROOT, "icon.png")).convert("RGBA")


def cover(img, w, h, cx=0.5):
    s = max(w / img.width, h / img.height)
    img = img.resize((int(img.width * s + 0.5), int(img.height * s + 0.5)), Image.LANCZOS)
    x = int((img.width - w) * cx)
    y = (img.height - h) // 2
    return img.crop((x, y, x + w, y + h))


def paste_logo(base, width, y):
    lg = logo.resize((width, int(logo.height * width / logo.width)), Image.LANCZOS)
    base.alpha_composite(lg, ((base.width - lg.width) // 2, y))


def gradient(base, top, bottom, alpha_top, alpha_bottom):
    g = Image.new("RGBA", base.size)
    d = ImageDraw.Draw(g)
    for y in range(base.height):
        t = y / max(1, base.height - 1)
        a = int(alpha_top + (alpha_bottom - alpha_top) * t)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        d.line([(0, y), (base.width, y)], fill=c + (a,))
    base.alpha_composite(g)


shots = [Image.open(os.path.join(SHOTS, n + ".png")).convert("RGB") for n in ORDER]

# Galerie (16:9)
os.makedirs(os.path.join(OUT, "shots"), exist_ok=True)
for i, im in enumerate(shots):
    im = ImageEnhance.Sharpness(im.resize((640, 360), Image.LANCZOS)).enhance(1.2)
    im.save(os.path.join(OUT, "shots", "%d.bmp" % (i + 1)))

# Image latérale (accueil / fin) : collage vertical de trois mondes + logo
side = Image.new("RGBA", (328, 628))
for k, (idx, cx) in enumerate([(1, 0.45), (3, 0.5), (7, 0.5)]):
    part = cover(shots[idx], 328, 210, cx).convert("RGBA")
    side.alpha_composite(part, (0, k * 209))
gradient(side, (2, 6, 20), (2, 6, 20), 40, 150)
top = Image.new("RGBA", (328, 200))
gradient(top, (2, 6, 20), (2, 6, 20), 235, 0)
side.alpha_composite(top, (0, 0))
paste_logo(side, 300, 18)
side.convert("RGB").save(os.path.join(OUT, "welcome.bmp"))

# Bandeau du haut
head = Image.new("RGBA", (300, 114), (8, 14, 34, 255))
bg = cover(shots[1], 300, 114).convert("RGBA")
bg.putalpha(110)
head.alpha_composite(bg)
paste_logo(head, 200, 8)
head.convert("RGB").save(os.path.join(OUT, "header.bmp"))

# Écran de démarrage
splash = cover(shots[1], 640, 360).convert("RGBA")
gradient(splash, (2, 6, 20), (2, 6, 20), 120, 200)
paste_logo(splash, 520, 40)
splash.convert("RGB").save(os.path.join(OUT, "splash.bmp"))

# Icône
icon.save(os.path.join(OUT, "aether.ico"), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print("ok")
