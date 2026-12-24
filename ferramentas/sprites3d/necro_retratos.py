"""Retratos das invocações do Necromancer e gota de sangue, para as runas do Grimório: 11 quadros de 96 px lado a lado.
Uso: python necro_retratos.py saida.webp [linha]   (linha = direção nas folhas; 2 é de frente)"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFilter
BASE = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "summons")
QUEM = ["ceifador", "natureza", "agua", "vento", "fogo", "terra", "gelo", "raio", "lava", "rei_abismo"]
L = 96


def retrato(q, linha):
    d = json.load(open(os.path.join(BASE, q, "sprites.json"), encoding="utf-8"))["anims"]["idle"]
    im = Image.open(os.path.join(BASE, q, "idle.webp")).convert("RGBA")
    if "recortes" in d:
        x, y, w, h = d["recortes"][linha * d["n"]][:4]
    else:
        w, h = d["quadro"]; x, y = 0, linha * h
    f = im.crop((x, y, x + w, y + h))
    f = f.crop(f.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox())
    # cabeça e peito: um quadrado no alto do corpo, centrado na massa do terço de cima
    lado = int(f.height * 0.52)
    alto = f.crop((0, 0, f.width, lado)).getchannel("A").resize((f.width, 1), Image.BOX)
    px = list(alto.getdata()); cx = sum(i * v for i, v in enumerate(px)) / max(1, sum(px))
    o = Image.new("RGBA", (lado, lado)); o.paste(f, (int(lado / 2 - cx), int(lado * 0.04)))
    o = o.resize((L, L), Image.LANCZOS)
    return o.point(lambda v: v) if q == "ceifador" else o


def gota():
    k = 8; g = Image.new("L", (L * k, L * k)); dr = ImageDraw.Draw(g); c = L * k / 2
    pts = []
    import math
    for i in range(200):
        t = 2 * math.pi * i / 200
        pts.append((c + 0.27 * L * k * math.sin(t) * math.sin(t / 2) ** 1.5 * 1.25, c + 0.06 * L * k - 0.38 * L * k * math.cos(t)))
    dr.polygon(pts, fill=255); g = g.resize((L, L), Image.LANCZOS)
    cor = Image.new("RGBA", (L, L))
    for y in range(L):
        for x in range(L):
            luz = max(0.0, 1 - math.hypot(x - L * 0.42, y - L * 0.62) / (L * 0.34)); br = max(0.0, 1 - math.hypot((x - L * 0.41) * 1.5, y - L * 0.60) / (L * 0.09))
            cor.putpixel((x, y), (int(95 + 125 * luz + 35 * br), int(4 + 14 * luz + 190 * br), int(14 + 14 * luz + 180 * br), 255))
    cor.putalpha(g); return cor


if __name__ == "__main__":
    ln = int(sys.argv[2]) if len(sys.argv) > 2 else 2
    s = Image.new("RGBA", (L * 11, L))
    for i, q in enumerate(QUEM):
        s.paste(retrato(q, ln), (i * L, 0))
    s.paste(gota(), (10 * L, 0)); s.save(sys.argv[1], quality=92)
