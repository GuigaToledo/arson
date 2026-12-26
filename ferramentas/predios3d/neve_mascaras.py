"""Máscaras de neve dos prédios.
1) NEVE=1 blender -b --factory-startup --python predios.py -- <pasta> todas     2) python neve_mascaras.py <pasta>   (em arson-servidor)
Recorta igual à casa (pela âncora) e grava godot/assets/predios/<casa>_neve.webp, na metade do tamanho (tons de cinza)."""
import sys, os, json, glob
import numpy as np
from PIL import Image
P = {n: (d["ancora"], f"godot/assets/predios/{n}.webp") for n, d in json.load(open("godot/data/peles_predio.json", encoding="utf8")).items()}; tot = 0
P |= {n: (a, f"godot/assets/objetos/{n}.png") for n, a in json.load(open("godot/assets/objetos/ancoras.json", encoding="utf8")).items() if n not in P}      # peças da cidade (pecas.py)
IMP = open("godot/assets/predios/alfaiate_luz.webp.import", encoding="utf8").read()
for f in sorted(glob.glob(sys.argv[1] + "/*.json")):
    n = os.path.basename(f)[:-5]; d = json.load(open(f)); im = Image.open(f[:-5] + ".png").convert("RGBA"); a = np.array(im).astype(np.float32); m = a[..., 0] * a[..., 3] / 255.
    w, h = Image.open(P[n][1]).size; ox, oy = (d["ancora"][k] - P[n][0][k] for k in (0, 1))
    r = Image.fromarray(m.clip(0, 255).astype(np.uint8)).transform(((w + 1) // 2, (h + 1) // 2), Image.AFFINE, (1, 0, ox / 2, 0, 1, oy / 2), Image.BILINEAR)
    s = f"godot/assets/predios/{n}_neve.webp"; r.convert("RGB").save(s, quality=55, method=6); tot += os.path.getsize(s)
    if not os.path.exists(s + ".import"): open(s + ".import", "w", newline="\n").write("\n".join(l.replace("_luz", "_neve").replace("alfaiate", n) for l in IMP.split("\n") if not l.startswith(("uid=", "path", "dest_files"))))
    print(n, (w, h), round(ox, 1), round(oy, 1), round(float(m.mean()), 1))
print(tot // 1024, "KB")
