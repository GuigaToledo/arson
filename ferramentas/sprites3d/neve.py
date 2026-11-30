# Cria assets/objetos/pinheiro_neve.png: neve assentada no alto de cada andar de galhos.
# uso: blender -b --factory-startup --python neve.py -- <godot/assets/objetos>
import bpy, sys, os
import numpy as np

D = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
im = bpy.data.images.load(os.path.join(D, "pinheiro.png"))
w, h = im.size
px = np.empty(w * h * 4, dtype=np.float32)
im.pixels.foreach_get(px)
px = px.reshape(h, w, 4)[::-1].copy()  # de cima para baixo
a = px[:, :, 3]
lum = px[:, :, :3] @ np.array([0.3, 0.59, 0.11], dtype=np.float32)


def borrar(m, r):
    for eixo in (0, 1):
        m = sum(np.roll(m, i, eixo) for i in range(-r, r + 1)) / (2 * r + 1)
    return m


rng = np.random.default_rng(7)
ruido = borrar(rng.random((h, w)).astype(np.float32), 3)
ruido = (ruido - ruido.mean()) / ruido.std()
fino = borrar(rng.random((h, w)).astype(np.float32), 1)
fino = (fino - fino.mean()) / fino.std()
# 1) beiradas de cima: o que tem céu logo acima
ceu = np.zeros((h, w), dtype=np.float32)
for k in range(1, 15):
    cima = np.roll(a, k, 0)
    cima[:k] = 0
    ceu = np.maximum(ceu, (1.0 - cima) * (1.0 - (k - 1) / 15.0))
# 2) andares sobrepostos: onde a folhagem clareia de baixo para cima
sl = borrar(lum, 4)
degrau = np.roll(sl, -9, 0) - np.roll(sl, 9, 0)  # (acima na imagem = índice menor)
degrau = -degrau
corte = np.percentile(degrau[a > 0.8], 86)
andar = np.clip((degrau - corte) / (corte + 1e-5), 0, 1)
# 3) os andares de baixo se encostam: a beirada deles é um arco, mais baixo no meio
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
arcos = np.zeros((h, w), dtype=np.float32)
for fy, curva in ((0.475, 0.05), (0.59, 0.06), (0.705, 0.06)):
    colunas = np.nonzero(a[int(h * fy)] > 0.5)[0]
    cx, meia = (colunas.min() + colunas.max()) / 2, (colunas.max() - colunas.min()) / 2
    dx = (xx - cx) / meia
    arco = h * (fy - curva * dx * dx) + ruido * 3.0
    faixa = h * 0.022 * np.clip(1.15 - 0.5 * dx * dx, 0, 1)
    t = (yy - arco) / (faixa + 1e-3)
    arcos = np.maximum(arcos, np.clip(1.0 - np.abs(t - 0.5) * 1.5, 0, 1) * (np.abs(dx) < 0.95))
mascara = np.maximum(np.maximum(ceu * 1.25, andar * 0.9), arcos * 0.95) + ruido * 0.12 + fino * 0.08
mascara = np.clip((mascara - 0.32) / 0.3, 0, 1) * (a > 0.05)
mascara[int(h * 0.86):] = 0  # o tronco fica sem neve
luz = np.clip(0.78 + fino * 0.07 + (ceu - 0.5) * 0.2, 0.6, 0.98)
neve = np.stack([luz * 0.93, luz * 0.97, np.clip(luz * 1.05, 0, 1)], axis=2)
base = np.clip(px[:, :, :3] * np.array([1.25, 1.45, 1.6], dtype=np.float32) + 0.025, 0, 1)
px[:, :, :3] = base * (1 - mascara[:, :, None]) + neve * mascara[:, :, None]
out = bpy.data.images.new("neve", w, h, alpha=True)
out.pixels.foreach_set(px[::-1].astype(np.float32).ravel())
out.file_format = "PNG"
out.save(filepath=os.path.join(D, "pinheiro_neve.png"))
print("FEITO")
