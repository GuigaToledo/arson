# Folhas do corpo do personagem a partir dos quadros de camadas.py (TAM=512): cada quadro cortado justo, em prateleiras.
# O tamanho no jogo não muda: "escala" compensa os pontos a mais. A máscara sai com metade dos pontos (o jogo usa o mesmo UV).
# uso: python montar_corpo.py <quadros> <quadros da máscara> <pasta em godot/assets/personagens> [lado do quadro no jogo]
import json, os, sys
import numpy as np
from PIL import Image
Q, M, S = sys.argv[1:4]; TAM = int(sys.argv[4]) if len(sys.argv) > 4 else 384
DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]; BASE = 256; K = TAM / BASE; LARG = 2048; FOLGA = 6
ANIMS = ["idle", "walk", "run", "cast", "damage", "death", "cast_walk", "cast_run", "sit", "ride", "mine", "craft", "collect"]
A = {}
for an in ANIMS:
    n = 0
    while os.path.exists(f"{Q}/{an}_E_{n:02d}.png"): n += 1
    if n == 0: continue
    qs = []; ms = []; rec = []
    for d in DIRS:
        for k in range(n):
            im = Image.open(f"{Q}/{an}_{d}_{k:02d}.png").convert("RGBA").convert("RGBa").resize((TAM, TAM), Image.LANCZOS)
            m = Image.open(f"{M}/{an}_{d}_{k:02d}.png").convert("RGBA"); a = np.asarray(m).astype(np.float32); a[..., :3] *= a[..., 3:] / 255
            m = Image.fromarray(a[..., :3].clip(0, 255).astype(np.uint8)).resize((TAM, TAM), Image.LANCZOS)
            bb = im.getchannel("a").point(lambda v: 255 if v > 3 else 0).getbbox()
            x0, y0 = (bb[0] - 1) // 2 * 2, (bb[1] - 1) // 2 * 2; x1, y1 = min(TAM, (bb[2] + 2) // 2 * 2), min(TAM, (bb[3] + 2) // 2 * 2)      # pares: a máscara tem a metade
            qs.append(im.crop((x0, y0, x1, y1))); ms.append(m.crop((x0, y0, x1, y1))); rec.append([0, 0, x1 - x0, y1 - y0, x0, y0])
    x = y = h = 0
    for i in sorted(range(len(qs)), key=lambda i: -rec[i][3]):
        w, a = rec[i][2:4]
        if x + w + FOLGA > LARG: x = 0; y += h + FOLGA; h = 0
        rec[i][0] = x; rec[i][1] = y; x += w + FOLGA; h = max(h, a)
    alt = (y + h + 7) // 8 * 8
    O = Image.new("RGBa", (LARG, alt)); N = Image.new("RGB", (LARG, alt))
    for i in range(len(qs)): O.paste(qs[i], tuple(rec[i][:2])); N.paste(ms[i], tuple(rec[i][:2]))
    O.convert("RGBA").save(f"{S}/{an}.webp", quality=93, method=6, exact=False)
    N.resize((LARG // 2, alt // 2), Image.BOX).save(f"{S}/{an}_m.webp", quality=90, method=6)
    A[an] = {"n": n, "quadro": [TAM, TAM], "pe": [128.0 * K, 200.5 * K], "ac": False, "recortes": rec}
    print(an, n, O.size, os.path.getsize(f"{S}/{an}.webp") // 1024, os.path.getsize(f"{S}/{an}_m.webp") // 1024, "KB")
topo = min(A["idle"]["recortes"], key=lambda r: r[5])[5]
json.dump({"tamanho": TAM, "pe_quadro": [128.0 * K, 200.5 * K], "escala": round(0.47 / K, 5), "topo": round((200.5 * K - topo) * 0.47 / K, 1), "acento": False, "anims": A}, open(f"{S}/sprites.json", "w"), separators=(",", ":"))
