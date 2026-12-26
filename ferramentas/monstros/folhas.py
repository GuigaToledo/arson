# Junta os quadros da forja nas folhas do jogo: python folhas.py <temp/nome> <godot/assets/monstros/nome> [qualidade]
import sys, os, json, numpy as np
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
T, D = sys.argv[1:3]; QUAL = int(sys.argv[3]) if len(sys.argv) > 3 else 86; M = json.load(open(os.path.join(T, "meta.json"))); S = M["S"]; pe = M["pe"]; DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
alvo = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "alta.json"))).get(os.path.basename(T.rstrip("/\\")), M["pxm"]); alvo = min(alvo, .47 * 256 / 2.6 * M.get("fator", 1) / (.52 if "fly" in M["Q"] else .36))      # 0,36 de esticamento já é mais nítido que a tela no zoom normal
K = min(1., alvo / M["pxm"]); S0 = S
if K < .97: S = round(S * K); K = S / S0; pe = [p * K for p in pe]; M["pxm"] *= K      # desenhado mais nítido do que a tabela pede: reduz e poupa a placa de vídeo
else: K = 1.
os.makedirs(D, exist_ok=True); s = {"tamanho": S, "pe_quadro": [round(p, 1) for p in pe], "anims": {}, "escala": round(.47 * 256 / 2.6 / M["pxm"] * M.get("fator", 1), 4), "sombra": M["sombra"]}; tot = vid = 0
for an, n in M["Q"].items():
    ch = [(d, k) for d in DIRS for k in range(n)]
    with ThreadPoolExecutor(8) as p: ims = list(p.map(lambda c: Image.open(os.path.join(T, "%s_%s_%02d.png" % (an, *c))).convert("RGBA").resize((S, S), Image.LANCZOS) if K < 1 else Image.open(os.path.join(T, "%s_%s_%02d.png" % (an, *c))).convert("RGBA"), ch))
    ims = [Image.fromarray(np.where(np.asarray(i)[..., 3:] < 7, 0, np.asarray(i)).astype("u1")) for i in ims]; bb = [i.getbbox() for i in ims]; assert all(bb), "quadro vazio " + an
    x0, y0, x1, y1 = min(b[0] for b in bb), min(b[1] for b in bb), max(b[2] for b in bb), max(b[3] for b in bb)
    if x0 == 0 or y0 == 0 or x1 == S or y1 == S: print("CORTADO", an, x0, y0, x1, y1, S)
    x0, y0, x1, y1 = max(0, x0 - 2), max(0, y0 - 2), min(S, x1 + 2), min(S, y1 + 2); w, h = x1 - x0, y1 - y0
    # cada quadro vai recortado justo no corpo e encaixado em prateleiras: metade do peso na placa de vídeo
    cr = [(max(0, b[0] - 2), max(0, b[1] - 2), min(S, b[2] + 2), min(S, b[3] + 2)) for b in bb]; ordem = sorted(range(len(cr)), key=lambda i: cr[i][1] - cr[i][3]); melhor = None
    for L in range(512, 8193, 128):
        if L < max(c[2] - c[0] for c in cr) + 2: continue
        x = y = l = 0; pos = {}
        for i in ordem:
            a, b = cr[i][2] - cr[i][0], cr[i][3] - cr[i][1]
            if x + a + 2 > L: x = 0; y += l + 2; l = 0
            pos[i] = (x, y); x += a + 2; l = max(l, b)
        H = (y + l + 3) // 4 * 4
        if H <= 8192 and (melhor is None or L * H < melhor[0] * melhor[1]): melhor = (L, H, pos)
    L, H, pos = melhor; f = Image.new("RGBA", (L, H)); R = []
    for i, m in enumerate(ims): f.paste(m.crop(cr[i]), pos[i]); R.append([pos[i][0], pos[i][1], cr[i][2] - cr[i][0], cr[i][3] - cr[i][1], cr[i][0] - x0, cr[i][1] - y0])
    a = os.path.join(D, an + ".webp"); f.save(a, quality=QUAL, method=5, alpha_quality=85); tot += os.path.getsize(a); vid += L * H * 4 / 1e6; s["anims"][an] = {"n": n, "quadro": [w, h], "pe": [round(pe[0] - x0, 1), round(pe[1] - y0, 1)], "recortes": R}
json.dump(s, open(os.path.join(D, "sprites.json"), "w"), separators=(",", ":")); print("FOLHAS", os.path.basename(D), "%.1f MB, %.0f MB de video" % (tot / 1e6, vid), s["escala"])
