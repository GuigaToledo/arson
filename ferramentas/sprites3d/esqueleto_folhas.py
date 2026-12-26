# Folhas do morto-vivo: os ossos (camadas.py com ESQUELETO=1, TAM=512) por cima do corpo de sempre bem escurecido, que tapa os
# vãos quando há roupa. A máscara (R) diz o que é esse fundo: sem roupa o jogo apaga e fica só o osso (shaders/aparencia_osso.gdshader).
# uso: python esqueleto_folhas.py <quadros dos ossos> <pasta do corpo: base ou base_escudo> <pasta de saída>
import json, os, sys
import numpy as np
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
Q, B, S = sys.argv[1:4]; DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]; LARG = 2048; FOLGA = 6
CAB = json.load(open(Q + "/cabeca.json"))["cabeca"]      # camadas.py com CABECA=1
M = json.load(open(B + "/sprites.json", encoding="utf8")); T = M["tamanho"]


def folha(an):
    a = M["anims"][an]; n = a["n"]; corpo = np.asarray(Image.open(f"{B}/{an}.webp").convert("RGBA")).astype(np.float32) / 255; qs, ms, rec = [], [], []
    for d in range(8):
        for k in range(n):
            x, y, w, h, x0, y0 = a["recortes"][d * n + k]; f = np.zeros((T, T, 4), np.float32)
            c, l_ = max(0, -y0), max(0, -x0); f[y0 + c:y0 + h, x0 + l_:x0 + w] = corpo[y + c:y + h, x + l_:x + w][:T - y0 - c, :T - x0 - l_]      # recorte que começa fora do quadro
            o = np.asarray(Image.open(f"{Q}/{an}_{DIRS[d]}_{k:02d}.png").convert("RGBa").resize((T, T), Image.LANCZOS)).astype(np.float32) / 255
            l = f[..., :3] @ np.array([.3, .5, .2], np.float32); fa = f[..., 3:] * (1 - o[..., 3:]); cor = np.stack([.030 + .16 * l, .022 + .11 * l, .022 + .10 * l], -1)
            s = np.concatenate([o[..., :3] + cor * fa, o[..., 3:] + fa], -1); m = fa[..., 0] / np.maximum(s[..., 3], 1e-3)
            cx, cy = CAB[f"{an}_{DIRS[d]}_{k:02d}"]; yy, xx = np.mgrid[0:T, 0:T]; r = np.hypot(xx - cx * T, (yy - cy * T)); m = np.stack([m, m * (r < .150 * T / 2.6)], -1)      # G: fundo da cabeça
            m[..., 0] = np.where(s[..., 3] < .03, 1, m[..., 0])      # fora do desenho conta como fundo: a borda do corpo não fica marcada
            ys, xs = np.where(s[..., 3] > .012); x0, y0 = xs.min() // 2 * 2, ys.min() // 2 * 2; x1, y1 = min(T, (xs.max() + 2) // 2 * 2), min(T, (ys.max() + 2) // 2 * 2)
            qs.append(s[y0:y1, x0:x1]); ms.append(m[y0:y1, x0:x1]); rec.append([0, 0, int(x1 - x0), int(y1 - y0), int(x0), int(y0)])
    x = y = h = 0
    for i in sorted(range(len(qs)), key=lambda i: -rec[i][3]):
        w, al = rec[i][2:4]
        if x + w + FOLGA > LARG: x = 0; y += h + FOLGA; h = 0
        rec[i][0] = x; rec[i][1] = y; x += w + FOLGA; h = max(h, al)
    alt = (y + h + 7) // 8 * 8; O = np.zeros((alt, LARG, 4), np.float32); N = np.ones((alt, LARG, 2), np.float32); N[..., 1] = 0
    for q, m, (x, y, w, h, _, _) in zip(qs, ms, rec): O[y:y + h, x:x + w] = q; N[y:y + h, x:x + w] = m
    O[..., :3] /= np.maximum(O[..., 3:], 1e-3); im = lambda v: (v.clip(0, 1) * 255 + .5).astype(np.uint8)
    Image.fromarray(im(O)).save(f"{S}/{an}.webp", quality=92, method=5, exact=False)
    Image.fromarray(im(np.dstack([N, N[..., 1] * 0]))).save(f"{S}/{an}_m.webp", quality=92, method=5)      # inteira: a borda do osso tem que casar com o desenho
    return an, {**a, "recortes": rec}, alt, (os.path.getsize(f"{S}/{an}.webp") + os.path.getsize(f"{S}/{an}_m.webp")) // 1024


if __name__ == "__main__":
    os.makedirs(S, exist_ok=True); A = {}
    with ProcessPoolExecutor(4) as p:
        for an, a, alt, kb in p.map(folha, list(M["anims"])): A[an] = a; print(an, a["n"], alt, kb, "KB", flush=True)
    json.dump({**M, "anims": {k: A[k] for k in M["anims"]}}, open(S + "/sprites.json", "w"), separators=(",", ":"))
