# Junta os quadros do Ceifador em folhas (linhas = direções, colunas = quadros). uso: python ceifador_folhas.py <quadros> <alma> <saida>
import sys, json, glob, os
from PIL import Image
Q, AL, O = sys.argv[1:4]; HD = float(os.environ.get("HD", "1")); PE = (320.0 * HD, 461.9 * HD); os.makedirs(O, exist_ok=True); J = {"px_por_metro": 126 * HD, "anims": {}, "pontos": {}}
for an in ("idle", "walk", "ceifa", "solta"):
    n = len(glob.glob("%s/%s_0_*.png" % (Q, an))); I = [[Image.open("%s/%s_%d_%02d.png" % (Q, an, d, k)).convert("RGBA") for k in range(n)] for d in range(8)]
    bs = [i.getchannel("A").point(lambda v: 255 if v > 6 else 0).getbbox() for l in I for i in l]; x0, y0, x1, y1 = min(b[0] for b in bs) - 2, min(b[1] for b in bs) - 2, max(b[2] for b in bs) + 2, max(b[3] for b in bs) + 2
    if x0 < 0 or y0 < 0 or x1 > I[0][0].width or y1 > I[0][0].height: print("CORTADO", an, x0, y0, x1, y1)
    x0, y0 = max(0, x0), max(0, y0); x1, y1 = min(I[0][0].width, x1), min(I[0][0].height, y1); w, h = x1 - x0, y1 - y0; F = Image.new("RGBA", (w * n, h * 8))
    for d in range(8):
        for k in range(n): F.paste(I[d][k].crop((x0, y0, x1, y1)), (k * w, d * h))
    F.save("%s/%s.webp" % (O, an), quality=86, method=5); J["anims"][an] = {"n": n, "quadro": [w, h], "pe": [round(PE[0] - x0, 1), round(PE[1] - y0, 1)]}; J["pontos"][an] = json.load(open("%s/pontos_%s.json" % (Q, an))); print(an, n, w, h, F.size, os.path.getsize("%s/%s.webp" % (O, an)) // 1024, "KB")
A = Image.new("RGBA", (1024, 128))
for d in range(8): A.paste(Image.open("%s/alma_%d.png" % (AL, d)), (d * 128, 0))
A.save(O + "/alma.webp", quality=90); json.dump(J, open(O + "/ceifador.json", "w"), separators=(",", ":"))
