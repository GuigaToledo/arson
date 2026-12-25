"""Prévia dos interiores sem abrir o jogo: python ferramentas/interiores_previa.py <saida.jpg> <id,id,...> [colunas]"""
import json, sys
from PIL import Image, ImageDraw
G = "godot/"; J = lambda p: json.load(open(G + p, encoding="utf8")); P = {b["id"]: b for b in J("data/predios.json")}; A = J("assets/objetos/ancoras.json"); O = G + "assets/objetos/"
iso = lambda x, y: ((x - y) * 64, (x + y) * 32); PISO = {"mov_tapete_g", "mov_tapete_p", "mov_pele_urso", "mov_palha_chao"}
BAN = {"joalheria": "mov_joalheria", "escrita": "mov_escrita", "livraria": "mov_prensa", "uniao": "mov_mesa_trabalho", "tear": "mov_tear", "corte": "mov_corte", "marcenaria": "mov_serra", "curtume": "mov_curtume"}
def casa(i):
    b = P[i]; W, H = b["w"], b["h"]; im = Image.new("RGB", ((W + H) * 64 + 80, (W + H) * 32 + 240), (40, 44, 40)); o = (H * 64 + 40, 200); d = ImageDraw.Draw(im); q = lambda x, y, z=0: (o[0] + iso(x, y)[0], o[1] + iso(x, y)[1] - z)
    a = A[b["tipo"] + "_fundo"]; s = a[2] if len(a) > 2 else .5; f = Image.open(O + b["tipo"] + "_fundo.png").convert("RGBA"); f = f.resize((int(f.width * s), int(f.height * s))); im.paste(f, (int(o[0] - a[0] * s), int(o[1] - a[1] * s)), f)
    L = [(m, m[0]) for m in b["moveis"]] + [(["", v[0], v[1], 1.6, .8, 1], BAN[k]) for k, v in b.get("bancadas", {}).items()]
    for m, n in sorted(L, key=lambda t: (t[1] not in PISO, t[0][1] + t[0][2] + (t[0][3] + t[0][4]) / 2)):
        t = Image.open(O + n + ".png").convert("RGBA"); an = A[n]; v = len(m) > 6 and m[6] == 1; w, h = (m[4], m[3]) if v else (m[3], m[4]); cx, cy = q(m[1] + m[3] / 2, m[2] + m[4] / 2); k = iso(-w / 2, -h / 2); t = t.resize((max(1, t.width // 2), max(1, t.height // 2)), Image.LANCZOS); x = k[0] - an[0] / 2; y = k[1] - an[1] / 2
        if v: t = t.transpose(Image.FLIP_LEFT_RIGHT); x = -x - t.width
        im.paste(t, (int(cx + x), int(cy + y)), t)
    if b.get("npc"): x, y = q(*b["npc"]); d.ellipse((x - 9, y - 5, x + 9, y + 5), fill=(80, 220, 255)); d.line((x, y, x, y - 78), fill=(80, 220, 255), width=5)
    d.text((8, 6), i, fill=(255, 255, 160)); return im
F = [casa(i) for i in sys.argv[2].split(",")]; c = int(sys.argv[3]) if len(sys.argv) > 3 else 3; w = max(f.width for f in F); h = max(f.height for f in F); o = Image.new("RGB", (w * c, h * ((len(F) + c - 1) // c)))
[o.paste(f, (i % c * w, i // c * h)) for i, f in enumerate(F)]; o.thumbnail((1900, 1900)); o.save(sys.argv[1], quality=88)
