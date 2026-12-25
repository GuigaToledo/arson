# Quadros de moradores.py (TAM=384) -> folhas do jogo em godot/assets/npcs/<nome>: cada quadro cortado justo, em prateleiras, com mipmaps.
# uso: python moradores_folhas.py <pasta dos quadros> [nomes]
import json, os, sys, glob, re
from PIL import Image
Q = sys.argv[1]; GODOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot"); NOMES = sys.argv[2].split(",") if len(sys.argv) > 2 else sorted(d for d in os.listdir(Q) if os.path.isdir(os.path.join(Q, d)))
DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]; LARG = 2048; FOLGA = 6
ALTURA = {"vo": .94, "aprendiz": .92, "escriba": .96, "prefeito": .97, "cozinheira": .98, "carregador": 1.02, "ferreiro": 1.02}      # gente de tamanhos diferentes
MODELO_IMPORT = open(os.path.join(GODOT, "assets", "personagens", "base", "idle.webp.import"), encoding="utf8").read()
for nome in NOMES:
    S = os.path.join(GODOT, "assets", "npcs", nome); os.makedirs(S, exist_ok=True); [os.remove(f) for f in glob.glob(S + "/*")]; A = {}; total = 0; k_ = ALTURA.get(nome, 1.)
    for an in ("idle", "walk", "mine"):
        n = len(glob.glob(f"{Q}/{nome}/{an}_E_*.png"))
        if n == 0: continue
        qs, rec = [], []
        for d in DIRS:
            for k in range(n):
                im = Image.open(f"{Q}/{nome}/{an}_{d}_{k:02d}.png").convert("RGBA"); T = im.width; b = im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox(); x0, y0, x1, y1 = max(0, b[0] - 1), max(0, b[1] - 1), min(T, b[2] + 1), min(T, b[3] + 1); qs.append(im.crop((x0, y0, x1, y1))); rec.append([0, 0, x1 - x0, y1 - y0, x0, y0])
        x = y = h = 0
        for i in sorted(range(len(qs)), key=lambda i: -rec[i][3]):
            w, a = rec[i][2:4]
            if x + w + FOLGA > LARG: x = 0; y += h + FOLGA; h = 0
            rec[i][0] = x; rec[i][1] = y; x += w + FOLGA; h = max(h, a)
        O = Image.new("RGBA", (LARG, (y + h + 7) // 8 * 8)); [O.paste(qs[i], tuple(rec[i][:2])) for i in range(len(qs))]
        O.save(f"{S}/{an}.webp", quality=86, method=6); total += os.path.getsize(f"{S}/{an}.webp"); A[an] = {"n": n, "quadro": [T, T], "pe": [T / 2, T * 200.5 / 256], "ac": False, "recortes": rec}
        t = re.sub(r"^uid=.*\n", "", MODELO_IMPORT, flags=re.M).replace("personagens/base/idle.webp", f"npcs/{nome}/{an}.webp").replace("idle.webp", an + ".webp"); open(f"{S}/{an}.webp.import", "w", encoding="utf8", newline="\n").write(t)
    esc = .47 * 256 / T * k_; topo = min(r[5] for r in A["idle"]["recortes"]); pe = T * 200.5 / 256
    json.dump({"tamanho": T, "pe_quadro": [T / 2, pe], "escala": round(esc, 5), "topo": round((pe - topo) * esc, 1), "acento": False, "anims": A}, open(f"{S}/sprites.json", "w"), separators=(",", ":")); print(nome, total // 1024, "KB")
