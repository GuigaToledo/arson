# Junta os quadros da forja nas folhas do jogo: python folhas.py <temp/nome> <godot/assets/monstros/nome> [qualidade]
import sys, os, json, numpy as np
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
T, D = sys.argv[1:3]; QUAL = int(sys.argv[3]) if len(sys.argv) > 3 else 86; M = json.load(open(os.path.join(T, "meta.json"))); S = M["S"]; pe = M["pe"]; DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
os.makedirs(D, exist_ok=True); s = {"tamanho": S, "pe_quadro": [round(p, 1) for p in pe], "anims": {}, "escala": round(.47 * 256 / 2.6 / M["pxm"] * M.get("fator", 1), 4), "sombra": M["sombra"]}; tot = 0
for an, n in M["Q"].items():
    ch = [(d, k) for d in DIRS for k in range(n)]
    with ThreadPoolExecutor(8) as p: ims = list(p.map(lambda c: Image.open(os.path.join(T, "%s_%s_%02d.png" % (an, *c))).convert("RGBA"), ch))
    ims = [Image.fromarray(np.where(np.asarray(i)[..., 3:] < 7, 0, np.asarray(i)).astype("u1")) for i in ims]; bb = [i.getbbox() for i in ims]; assert all(bb), "quadro vazio " + an
    x0, y0, x1, y1 = min(b[0] for b in bb), min(b[1] for b in bb), max(b[2] for b in bb), max(b[3] for b in bb)
    if x0 == 0 or y0 == 0 or x1 == S or y1 == S: print("CORTADO", an, x0, y0, x1, y1, S)
    x0, y0, x1, y1 = max(0, x0 - 2), max(0, y0 - 2), min(S, x1 + 2), min(S, y1 + 2); w, h = x1 - x0, y1 - y0; f = Image.new("RGBA", (w * n, h * 8))
    for (d, k), i in zip(ch, ims): f.paste(i.crop((x0, y0, x1, y1)), (k * w, DIRS.index(d) * h))
    a = os.path.join(D, an + ".webp"); f.save(a, quality=QUAL, method=5, alpha_quality=85); tot += os.path.getsize(a); s["anims"][an] = {"n": n, "quadro": [w, h], "pe": [round(pe[0] - x0, 1), round(pe[1] - y0, 1)]}
    if max(f.size) > 8192: print("GRANDE", an, f.size)
json.dump(s, open(os.path.join(D, "sprites.json"), "w")); print("FOLHAS", os.path.basename(D), "%.1f MB" % (tot / 1e6), s["escala"])
