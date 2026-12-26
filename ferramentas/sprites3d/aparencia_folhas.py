# Junta as poses de aparencia_pecas.py num pacote só, no mesmo formato dos conjuntos (.conj, ver scripts/equipment/conj_arte.gd):
# uma "peça" por penteado e folha (curto_topo, longo_tras...). Os canais são números, não cores: R difuso, G brilho, B luz fria.
# uso: python aparencia_folhas.py <pasta das poses> <godot/assets/classe/pacotes/aparencia.conj> [qualidade]
import sys, os, io, glob, json, struct
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image
SRC, DST = sys.argv[1:3]; QUAL = int(sys.argv[3]) if len(sys.argv) > 3 else 88; ESC, T, PE, LADO = 1.5, 640, (320, 450), 2048
def limpa(a):
    """tira os pontos brancos do desenho (brilho muito acima dos vizinhos) e segura o reflexo do alto da cabeça"""
    if min(a.shape[:2]) < 3: return a
    a = a.copy()
    for c in (0, 1):
        v = a[..., c].astype(np.float32); p = np.pad(v, 1, mode="edge"); viz = np.sort(np.stack([p[1 + i:p.shape[0] - 1 + i, 1 + j:p.shape[1] - 1 + j] for i in (-1, 0, 1) for j in (-1, 0, 1) if i or j]), 0)
        v = np.minimum(v, viz[5] * 1.15 + 6)
        if c == 1: v = np.where(v > 80, 80 + (v - 80) * 0.45, v)
        a[..., c] = v.clip(0, 255)
    return a
def une(t, tx, ty, b, bx, by, macio, sob=False):
    """a cabeleira das costas por cima do topo. A raiz dela sai na sombra do topo, como uma faixa preta: recebe os fios logo de baixo"""
    x0, y0 = min(tx, bx), min(ty, by); w, h = max(tx + t.shape[1], bx + b.shape[1]) - x0, max(ty + t.shape[0], by + b.shape[0]) - y0
    o = np.zeros((h, w, 4), np.float32); o[ty - y0:ty - y0 + t.shape[0], tx - x0:tx - x0 + t.shape[1]] = t; al = b[..., 3].astype(np.float32) / 255; b = b.astype(np.float32)
    if sob: al = al * (1 - o[by - y0:by - y0 + b.shape[0], bx - x0:bx - x0 + b.shape[1], 3] / 255)      # o topo cobre a raiz
    if macio:
        n = b.shape[0]; tem = al > .25; ini = np.where(tem.any(0), tem.argmax(0), n); FX = 9
        for c in range(b.shape[1]):
            i = int(ini[c])
            if i >= n: continue
            for y in range(i, min(i + FX, n)):
                q = min(i + 2 * FX - (y - i), n - 1); f = min(1.0, (i + FX - y) / 4)
                if al[q, c] > .2: b[y, c, :3] = b[y, c, :3] * (1 - f) + b[q, c, :3] * f
            al[i:i + 2, c] *= (.35, .7)[:len(al[i:i + 2, c])]
    al = al[..., None]; s = o[by - y0:by - y0 + b.shape[0], bx - x0:bx - x0 + b.shape[1]]; f = al + s[..., 3:] / 255 * (1 - al)
    s[..., :3] = (b[..., :3] * al + s[..., :3] * s[..., 3:] / 255 * (1 - al)) / np.maximum(f, 1e-4); s[..., 3:] = f * 255; return (o + .5).clip(0, 255).astype(np.uint8), x0, y0
poses = sorted(os.path.basename(f)[:-4] for f in glob.glob(os.path.join(SRC, "*_??.npz"))); quadros = defaultdict(int); cel = defaultdict(dict)
for p in poses:
    an, k = p.rsplit("_", 1); quadros[an] = max(quadros[an], int(k) + 1); z = np.load(os.path.join(SRC, p + ".npz"))
    for c in z.files:
        if c[0] == "@" or "|sombra|" in c: continue
        nome, folha, d = c.split("|"); a = limpa(z[c]); x, y = [int(v) for v in z["@" + c]]
        if int(d) not in (1, 2, 3) and "%s|tras|%s" % (nome, d) in z.files:      # de lado e de costas as duas folhas viram uma só
            if folha == "topo": a, x, y = une(a, x, y, limpa(z["%s|tras|%s" % (nome, d)]), *[int(v) for v in z["@%s|tras|%s" % (nome, d)]], nome in ("longo", "ondulado"), nome in ("cacheado", "chanel", "meio_preso", "dreads"))
            else: a = a[:1, :1] * 0
        m = a[..., 3] > 5
        if m.any():
            ys, xs = np.where(m.any(1))[0], np.where(m.any(0))[0]; a = a[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]; x += int(xs[0]); y += int(ys[0])
        else: a = a[:1, :1] * 0
        cel["%s_%s" % (nome, folha)][(an, int(k), int(d))] = (a, x + PE[0], y + PE[1])
def junta(peca):
    fs = cel[peca]; ordem = sorted(fs, key=lambda c: -fs[c][0].shape[0]); imgs, onde = [[]], {}; x = y = h = 0
    for c in ordem:
        b, l = fs[c][0].shape[:2]
        if x + l + 2 > LADO: x, y, h = 0, y + h + 2, 0
        if y + b + 2 > LADO: imgs.append([]); x = y = h = 0
        imgs[-1].append((c, x, y)); onde[c] = (len(imgs) - 1, x, y); x += l + 2; h = max(h, b)
    out = []
    for g in imgs:
        alt = max(y0 + fs[c][0].shape[0] for c, _, y0 in g); alt = (alt + 3) // 4 * 4; t = np.zeros((alt, LADO, 4), np.uint8)
        for c, x0, y0 in g: a = fs[c][0]; t[y0:y0 + a.shape[0], x0:x0 + a.shape[1]] = a
        b = io.BytesIO(); Image.fromarray(t).save(b, "WEBP", quality=QUAL, method=5, alpha_quality=90, exact=False); out.append(b.getvalue())
    return peca, onde, out
corpo, folhas = b"", {}
with ThreadPoolExecutor(6) as ex:
    for peca, onde, out in ex.map(junta, sorted(cel)):
        ini = []
        for b in out: ini.append([len(corpo), len(b)]); corpo += b
        anims = {}; fs = cel[peca]
        for an, n in quadros.items():                              # cada animação pode cair em mais de uma imagem: a imagem vai no recorte
            anims[an] = {"n": n, "img": 0, "recortes": [[onde[(an, k, d)][1], onde[(an, k, d)][2], fs[(an, k, d)][0].shape[1], fs[(an, k, d)][0].shape[0], fs[(an, k, d)][1], fs[(an, k, d)][2], onde[(an, k, d)][0]] for d in range(8) for k in range(n)]}
        folhas[peca] = {"tamanho": T, "pe_quadro": list(PE), "reducao": ESC, "imagens": ini, "anims": anims}; print(peca, len(out), sum(map(len, out)) // 1024, "KB", flush=True)
cab = json.dumps({"folhas": folhas}, separators=(",", ":")).encode()
open(DST, "wb").write(b"CNJ1" + struct.pack("<I", len(cab)) + cab + corpo); print("PACOTE", round(os.path.getsize(DST) / 1e6, 1), "MB", dict(quadros))
