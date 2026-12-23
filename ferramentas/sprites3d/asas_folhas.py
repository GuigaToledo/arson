# Junta os quadros de "primordial_vento_mago.py asasjogo" em uma folha por animação (linhas = direções) e o
# asas.json com o tamanho do quadro e o ponto do pé. Só precisa de numpy e do ffmpeg.
# uso: python asas_folhas.py <pasta_dos_quadros> <pasta_saida> <escala do jogo por pixel>
import json, os, subprocess, sys
import numpy as np

SRC, DST, ESC = sys.argv[1], sys.argv[2], float(sys.argv[3])
ANIMS = {"idle": 8, "walk": 8, "run": 8, "cast": 6, "cast_walk": 8, "cast_run": 8, "abrir": 8, "sit": 8}
meta = {"escala": ESC, "anims": {}}
for a, n in ANIMS.items():
    arqs = [os.path.join(SRC, "asasj_%s_%d_%02d.png" % (a, d, k)) for d in range(8) for k in range(n)]
    with open(arqs[0], "rb") as f:
        c = f.read(24)
    w, h = int.from_bytes(c[16:20], "big"), int.from_bytes(c[20:24], "big")
    q = []
    for p in arqs:
        r = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-f", "rawvideo", "-pix_fmt", "rgba", "-"], capture_output=True)
        q.append(np.frombuffer(r.stdout, np.uint8).reshape(h, w, 4))
    q = np.stack(q)
    ys, xs = np.nonzero(q[..., 3].max(0) > 4)
    x0, x1, y0, y1 = max(0, xs.min() - 2), min(w, xs.max() + 3), max(0, ys.min() - 2), min(h, ys.max() + 3)
    q = q[:, y0:y1, x0:x1]
    fh, fw = q.shape[1:3]
    im = q.reshape(8, n, fh, fw, 4).transpose(0, 2, 1, 3, 4).reshape(8 * fh, n * fw, 4)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", "%dx%d" % (n * fw, 8 * fh), "-i", "-", "-update", "1", "-c:v", "libwebp", "-quality", "90",
        os.path.join(DST, "primvento_asas_%s.webp" % a)], input=im.tobytes(), check=True)
    meta["anims"][a] = {"n": n, "quadro": [int(fw), int(fh)], "pe": [round(w * .5 - x0, 1), round(h * .8 - y0, 1)]}
    print(a, fw, fh, "bordas", int(q[:, 0, :, 3].max()), int(q[:, :, 0, 3].max()))
json.dump(meta, open(os.path.join(DST, "primvento_asas.json"), "w"))
