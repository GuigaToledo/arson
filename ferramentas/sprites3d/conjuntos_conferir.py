# conjuntos_conferir.py [nomes...]: confere os pacotes .conj prontos: todas as peças, 8 direções por quadro, quadro vazio e reflexo branco na mochila
import sys, os, glob, json, struct, io
import numpy as np
from PIL import Image
PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "assets", "classe", "pacotes")
PECAS = {"cabeca", "peito", "ombros", "maos", "pernas", "pes", "capa", "completo", "arma", "secundaria", "mochila", "maos_b"}; SEM_MAO = {"mine", "craft", "collect"}
for f in sorted(glob.glob(os.path.join(PASTA, "*.conj"))):
    nome = os.path.basename(f)[:-5]
    if len(sys.argv) > 1 and nome not in sys.argv[1:]: continue
    b = open(f, "rb").read(); n = struct.unpack("<I", b[4:8])[0]; F = json.loads(b[8:8 + n])["folhas"]; ruim = ["falta " + p for p in PECAS - set(F)]; pior = (0, "")
    for p, v in F.items():
        ims = [np.asarray(Image.open(io.BytesIO(b[8 + n + a:8 + n + a + q])).convert("RGBA")).astype(int) for a, q in v["imagens"]]
        for an, d in v["anims"].items():
            if len(d["recortes"]) != d["n"] * 8: ruim.append("%s %s: %d de %d quadros" % (p, an, len(d["recortes"]), d["n"] * 8))
            vazios = 0
            for i, r in enumerate(d["recortes"]):
                c = ims[d["img"]][r[1]:r[1] + r[3], r[0]:r[0] + r[2]] if r and len(r) > 5 else np.zeros((0, 0, 4)); o = c[..., 3] > 200 if c.size else np.zeros(0, bool)
                if not o.any(): vazios += 1; continue
                if p == "mochila" and o.sum() > 120: pior = max(pior, (round(float(((c[..., :3].min(-1) > 175) & o).sum() / o.sum()), 3), "%s %d" % (an, i)))
            if p == "completo" and vazios: ruim.append("completo %s: %d vazios" % (an, vazios))
    print(nome, "%.1f MB" % (len(b) / 1e6), "OK" if not ruim else "RUIM " + "; ".join(ruim[:6]), "| mochila branca", *pior)
