"""Leva as fotos de cenario.py para o jogo: recorta, grava em godot/assets/cenario/*.webp e junta tudo em godot/data/cenario.json.
uso: python cenario_folhas.py <pasta das fotos>
cenario.json: nome -> [âncora x, âncora y, escala, corte (fração da altura onde a copa vira tronco; 0 = não é árvore), pegada (polígono em tiles a partir da âncora)]"""
import json, os, sys, glob, re
import numpy as np
from PIL import Image
P = sys.argv[1]; G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot"); D = G + "/assets/cenario"; os.makedirs(D, exist_ok=True)
MOD = open(G + "/assets/personagens/base/idle.webp.import", encoding="utf8").read(); arq = G + "/data/cenario.json"; J = json.load(open(arq, encoding="utf8")) if os.path.exists(arq) else {}; tot = 0
for f in sorted(glob.glob(P + "/*.json")):
    n = os.path.basename(f)[:-5]; j = json.load(open(f)); im = Image.open(f"{P}/{n}.png").convert("RGBA"); b = im.getchannel("A").point(lambda v: 255 if v > 5 else 0).getbbox(); b = (max(0, b[0] - 2), max(0, b[1] - 2), min(im.width, b[2] + 2), min(im.height, b[3] + 2)); im = im.crop(b); corte = 0
    if n.startswith(("arvore", "pinheiro")):                          # o tronco: a parte mais fina da metade de baixo; a copa começa onde alarga
        larg = (np.asarray(im)[..., 3] > 128).sum(1); H = im.height; pe = int(j["ancora"][1] - b[1]); m = max(range(int(H * .5), max(int(H * .5) + 1, pe - 6)), key=lambda y: (-larg[y], y)); y = m
        while y > 0 and larg[y] < larg[m] * 1.5 + 14: y -= 1
        corte = round(min(.95, max(.5, (y + 6) / H)), 3)
    im.save(f"{D}/{n}.webp", quality=88, alpha_quality=95, method=6); tot += os.path.getsize(f"{D}/{n}.webp")
    t = re.sub(r"^uid=.*\n", "", MOD, flags=re.M).replace("personagens/base/idle.webp", f"cenario/{n}.webp").replace("idle.webp", n + ".webp")
    if not os.path.exists(f"{D}/{n}.webp.import"): open(f"{D}/{n}.webp.import", "w", encoding="utf8", newline="\n").write(t)
    J[n] = [round(j["ancora"][0] - b[0], 1), round(j["ancora"][1] - b[1], 1), j["escala"], corte, j["pegada"]]
open(arq, "w", encoding="utf8", newline="\n").write("{\n" + ",\n".join(json.dumps(k) + ": " + json.dumps(v, separators=(",", ":")) for k, v in sorted(J.items())) + "\n}\n"); print(len(J), "peças", tot // 1024, "KB")
