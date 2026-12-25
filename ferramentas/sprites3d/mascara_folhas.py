# Junta as máscaras do corpo (camadas.py com MASCARA=1) nas mesmas folhas do corpo: idle.png ganha idle_m.webp, quadro a quadro.
# uso: python mascara_folhas.py <pasta dos quadros> <godot/assets/personagens/base>
import sys, os, json
import numpy as np
from PIL import Image
SRC, DST = sys.argv[1:3]; DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
d = json.load(open(os.path.join(DST, "sprites.json"))); PE = d["pe_quadro"]
for an, i in d["anims"].items():
    if not os.path.exists(os.path.join(SRC, "%s_E_00.png" % an)): print("falta", an); continue
    n, (w, h) = i["n"], i["quadro"]; x0, y0 = int(round(PE[0] - i["pe"][0])), int(round(PE[1] - i["pe"][1])); o = Image.new("RGB", (w * n, h * 8))
    for r, dd in enumerate(DIRS):
        for k in range(n):
            q = Image.open(os.path.join(SRC, "%s_%s_%02d.png" % (an, dd, k))).convert("RGBA"); a = np.asarray(q).astype(np.float32); a[..., :3] *= a[..., 3:] / 255
            o.paste(Image.fromarray(a[..., :3].clip(0, 255).astype(np.uint8)).crop((x0, y0, x0 + w, y0 + h)), (k * w, r * h))
    ref = Image.open(os.path.join(DST, an + ".png")); assert ref.size == o.size, (an, ref.size, o.size)
    o.save(os.path.join(DST, an + "_m.webp"), quality=90, method=6); print(an, o.size, os.path.getsize(os.path.join(DST, an + "_m.webp")) // 1024, "KB")
