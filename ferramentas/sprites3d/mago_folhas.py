# Folhas do Mago Esqueleto para o jogo, a partir dos quadros de mago_esqueleto.py (corpo e cabeça em camadas separadas).
# uso (raiz do repositório): python ferramentas/sprites3d/mago_folhas.py <pasta dos quadros>
import json, os, sys
import numpy as np
from PIL import Image
E = sys.argv[1]; S = "godot/assets/summons/mago_esqueleto/"; HD = float(os.environ.get("HD", "1")); K = .75 if HD == 1 else .7636; ESC = .00235 * 84 / 126 * 1.2 * 234 / HD      # pixels do mundo por pixel do desenho
TAM = round(640 * HD * K); PE = (320 * HD * K, 461.9 * HD * K); ANIMS = {"idle": 8, "walk": 8, "arremessa": 12}; LARG = 2048 if HD == 1 else 4096
ler = lambda f: Image.open(f).convert("RGBA").convert("RGBa").resize((TAM, TAM), Image.LANCZOS)

def folha(camada, pasta):
    os.makedirs(pasta, exist_ok=True); A = {}
    for an, n in ANIMS.items():
        rec = []; q = []
        for d in range(8):
            for k in range(n):
                f = f"{E}/{camada}_{an}_{d}_{k:02d}.png"; im = ler(f) if os.path.exists(f) else None
                bb = im.getchannel("a").point(lambda v: 255 if v > 4 else 0).getbbox() if im else None
                if bb: bb = (max(0, bb[0] - 1), max(0, bb[1] - 1), min(TAM, bb[2] + 1), min(TAM, bb[3] + 1)); q.append(im.crop(bb))
                else: bb = (0, 0, 2, 2); q.append(Image.new("RGBa", (2, 2)))
                rec.append([0, 0, bb[2] - bb[0], bb[3] - bb[1], bb[0], bb[1]])
        x = y = h = 0                                                                       # prateleiras, da mais alta para a mais baixa
        for i in sorted(range(len(q)), key=lambda i: -rec[i][3]):
            w, a = rec[i][2:4]
            if x + w + 2 > LARG: x = 0; y += h + 2; h = 0
            rec[i][0] = x; rec[i][1] = y; x += w + 2; h = max(h, a)
        O = Image.new("RGBa", (LARG, (y + h + 3) // 4 * 4))
        for i, im in enumerate(q): O.paste(im, (rec[i][0], rec[i][1]))
        O.convert("RGBA").save(f"{pasta}{an}.webp", quality=90, method=5); print(camada, an, O.size, os.path.getsize(f"{pasta}{an}.webp") // 1024, "KB")
        A[an] = {"n": n, "quadro": [TAM, TAM], "pe": list(PE), "recortes": rec}
    json.dump({"tamanho": TAM, "pe_quadro": list(PE), "anims": A, "escala": round(ESC / K, 4), "sombra": [26, 11], "nitidez": round(.5866 * K / ESC, 4)}, open(pasta + "sprites.json", "w"), separators=(",", ":"))

folha("corpo", S); folha("cabeca", S + "cabeca/")
a = Image.open(f"{E}/corpo_idle_2_00.png").convert("RGBA"); a.alpha_composite(Image.open(f"{E}/cabeca_idle_2_00.png").convert("RGBA")); a = a.resize((TAM, TAM), Image.LANCZOS)
a.crop(a.getbbox()).save(S + "foto.webp", quality=92)
P = {an: json.load(open(f"{E}/pontos_{an}.json")) for an in ANIMS}
json.dump({an: [[[round(v * ESC, 1) for v in q[:8]] for q in d] for d in p] for an, p in P.items()}, open("godot/data/mago_pontos.json", "w"), separators=(",", ":"))
