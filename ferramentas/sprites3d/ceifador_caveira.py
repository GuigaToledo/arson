# Caveira do Ceifador esculpida por campos de distância. uso: blender -b --factory-startup --python ceifador_caveira.py -- <saida.npz>
import sys, numpy as np
import openvdb
SAIDA = sys.argv[sys.argv.index("--") + 1]
N = 150; L = .19
g = np.linspace(-L, L, N); X, Y, Z = np.meshgrid(g, g, g, indexing="ij")      # rosto olha para -Y
X = np.abs(X)
def eli(c, r):
    p = ((X - c[0]) / r[0]) ** 2 + ((Y - c[1]) / r[1]) ** 2 + ((Z - c[2]) / r[2]) ** 2; k = np.sqrt(p) + 1e-9
    k2 = np.sqrt(((X - c[0]) / r[0] ** 2) ** 2 + ((Y - c[1]) / r[1] ** 2) ** 2 + ((Z - c[2]) / r[2] ** 2) ** 2) + 1e-9
    return k * (k - 1) / k2
def cap(a, b, r1, r2):
    a, b = np.array(a), np.array(b); d = b - a; t = np.clip(((X - a[0]) * d[0] + (Y - a[1]) * d[1] + (Z - a[2]) * d[2]) / d.dot(d), 0, 1)
    return np.sqrt((X - a[0] - t * d[0]) ** 2 + (Y - a[1] - t * d[1]) ** 2 + (Z - a[2] - t * d[2]) ** 2) - (r1 + (r2 - r1) * t)
def uni(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def tira(a, b, k): h = np.clip(.5 - .5 * (a + b) / k, 0, 1); return a + (-b - a) * h + k * h * (1 - h)
d = eli((0, .018, .045), (.078, .098, .083))                                   # crânio
d = uni(d, eli((0, -.050, .035), (.062, .045, .055)), .03)                     # testa
d = uni(d, cap((0, -.086, .022), (.060, -.066, .020), .013, .012), .014)       # sobrancelha
d = uni(d, cap((.030, -.075, -.032), (.068, -.040, -.018), .014, .012), .016)  # maçã do rosto
d = uni(d, cap((.068, -.040, -.018), (.076, .010, -.008), .009, .007), .010)   # arco até a orelha
d = uni(d, eli((0, -.066, -.048), (.034, .030, .030)), .018)                   # maxilar de cima
d = uni(d, cap((0, -.090, .015), (0, -.098, -.006), .007, .006), .008)         # osso do nariz
d = tira(d, eli((.033, -.092, -.002), (.0225, .034, .021)), .008)              # órbitas
d = tira(d, eli((.036, -.070, -.004), (.018, .030, .017)), .006)
d = tira(d, cap((.004, -.104, -.018), (.010, -.100, -.034), .0045, .0075), .005)  # nariz
d = tira(d, eli((.078, -.030, .020), (.018, .030, .030)), .02)                 # têmporas fundas
d = tira(d, eli((.058, -.050, -.052), (.020, .030, .018)), .012)               # bochecha seca
j = cap((.062, -.008, -.040), (.052, -.030, -.092), .012, .012)                # mandíbula
j = uni(j, cap((.052, -.030, -.092), (.012, -.086, -.112), .013, .015), .012)
j = uni(j, eli((0, -.088, -.110), (.026, .016, .017)), .012)
d = np.minimum(d, j)
for i in range(5):                                                              # dentes de cima e de baixo
    x = .0055 + i * .0098; y = -.094 + 9.0 * x * x
    d = uni(d, cap((x, y, -.064), (x, y - .001, -.081), .0056, .0046), .002)
    d = uni(d, cap((x * .95, y + .003, -.087), (x * .95, y + .004, -.100), .0046, .0056), .002)
h = g[1] - g[0]; G = openvdb.FloatGrid(background=.02); G.copyFromArray(np.clip(d, -.02, .02).astype("f4"), tolerance=0)
v, tr, qu = G.convertToPolygons(isovalue=0.0, adaptivity=0.0); v = v * h - L; f = np.concatenate([qu[:, [0, 1, 2]], qu[:, [0, 2, 3]]] + ([tr] if len(tr) else []))
# metade espelhada já sai simétrica; um pouco de irregularidade tira a cara de molde
r = np.random.RandomState(3); A = r.randn(6, 3) * 22; B = r.rand(6) * 6; v += sum(np.sin(v @ A[i] + B[i])[:, None] * A[(i + 1) % 6][None] / 50 for i in range(6)) * .0011
np.savez_compressed(SAIDA, v=v.astype("f4"), f=f.astype("i4")); print(len(v), len(f))
