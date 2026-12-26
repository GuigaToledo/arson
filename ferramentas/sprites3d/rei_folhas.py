# Junta os quadros do Rei do Abismo em folhas (linhas = direções, colunas = quadros). uso: python rei_folhas.py <quadros> <saida>
import sys, json, glob, os
from PIL import Image
Q, O = sys.argv[1:3]; HD = float(os.environ.get("HD", "1")); PE = (384.0 * HD, 534.8 * HD); os.makedirs(O, exist_ok=True); J = {"px_por_metro": 120 * HD, "anims": {}, "pontos": {}}
for an in ("idle", "walk", "golpe", "ruge", "surge", "conjura", "crava"):
    n = len(glob.glob("%s/%s_0_*.png" % (Q, an))); I = [[Image.open("%s/%s_%d_%02d.png" % (Q, an, d, k)).convert("RGBA") for k in range(n)] for d in range(8)]; L = I[0][0].width
    bs = [i.getchannel("A").point(lambda v: 255 if v > 6 else 0).getbbox() for l in I for i in l]; x0, y0, x1, y1 = min(b[0] for b in bs) - 2, min(b[1] for b in bs) - 2, max(b[2] for b in bs) + 2, max(b[3] for b in bs) + 2
    if x0 < 0 or y0 < 0 or x1 > L or y1 > L: print("CORTADO", an, x0, y0, x1, y1)
    x0, y0, x1, y1 = max(0, x0), max(0, y0), min(L, x1), min(L, y1); w, h = x1 - x0, y1 - y0; F = Image.new("RGBA", (w * n, h * 8))
    for d in range(8):
        for k in range(n): F.paste(I[d][k].crop((x0, y0, x1, y1)), (k * w, d * h))
    F.save("%s/%s.webp" % (O, an), quality=86, method=5); J["anims"][an] = {"n": n, "quadro": [w, h], "pe": [round(PE[0] - x0, 1), round(PE[1] - y0, 1)]}; J["pontos"][an] = json.load(open("%s/pontos_%s.json" % (Q, an))); print(an, n, w, h, F.size, os.path.getsize("%s/%s.webp" % (O, an)) // 1024, "KB")
json.dump(J, open(O + "/rei.json", "w"), separators=(",", ":"))
