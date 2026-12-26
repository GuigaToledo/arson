# Moradores da cidade e da vila: cada ofício com a sua roupa, ferramenta, cabelo e barba, no corpo do jogo (homem ou mulher).
# uso: blender -b --factory-startup --python moradores.py -- <saida> <nomes|todos> previa|jogo     (só processador; NUCLEOS=10 AMO=24)
#      previa = 3 direções por pessoa, numa imagem só por pessoa; jogo = parado e andando, 8 direções (depois: moradores_folhas.py)
import bpy, sys, os, math, json, glob
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.append(AQUI)
from mathutils import Vector as V, Matrix, Quaternion
A = sys.argv[sys.argv.index("--") + 1:]; OUT, QUAIS, MODO = A[0], A[1], A[2]
import conj_base as B, rig, maos, cabelos as cb
from conj_base import *
TOR0 = list(B.TOR); TORSO = {"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "neck_01"}
BRACO = {"upperarm_l", "upperarm_r"}; ANTE = {"lowerarm_l", "lowerarm_r"}; H, S3, S2, S1, P = "Head", "spine_03", "spine_02", "spine_01", "pelvis"
FR = rad(-90)


class G: pass                      # a pessoa que está sendo feita
E = G()


# ------------------------------------------------------------------ tecidos
def estampa(m, tipo, cor, esc=(10, 10, 10), larg=.5, forca=1.):
    """xadrez, listra ou poá por cima do pano, presa na roupa"""
    t = m.node_tree; N, L = t.nodes, t.links; p = next(x for x in N if x.type == "BSDF_PRINCIPLED"); de = p.inputs["Base Color"].links[0].from_socket
    tc = N.new("ShaderNodeTexCoord"); se = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Generated"], se.inputs[0])
    def onda(i, k):
        a = N.new("ShaderNodeMath"); a.operation = "MULTIPLY"; a.inputs[1].default_value = k; L.new(se.outputs[i], a.inputs[0]); f = N.new("ShaderNodeMath"); f.operation = "FRACT"; L.new(a.outputs[0], f.inputs[0])
        g = N.new("ShaderNodeMath"); g.operation = "LESS_THAN"; g.inputs[1].default_value = larg; L.new(f.outputs[0], g.inputs[0]); return g.outputs[0]
    e = [onda(i, k) for i, k in enumerate(esc) if k]
    s = e[0]
    for x in e[1:]:
        q = N.new("ShaderNodeMath"); q.operation = "ADD" if tipo == "xadrez" else "MULTIPLY"; L.new(s, q.inputs[0]); L.new(x, q.inputs[1]); s = q.outputs[0]
    k = N.new("ShaderNodeMath"); k.operation = "MULTIPLY"; k.inputs[1].default_value = forca * (.42 if tipo == "xadrez" else .9); k.use_clamp = True; L.new(s, k.inputs[0])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.inputs[7].default_value = (*cor, 1); L.new(k.outputs[0], mx.inputs[0]); L.new(de, mx.inputs[6]); L.new(mx.outputs[2], p.inputs["Base Color"]); return m


def pn(cor, nome=None, cor2=None, esc=7.): c = hx(cor, .03); return pano(nome or "pano" + cor + str(cor2), c, hx(cor2) if cor2 else vezes(c, .5), esc)
def cr(cor): return couro("couro" + cor, hx(cor, .03))
LATAO = lambda: ferro("latao", (.55, .36, .11)); ACO = lambda: ferro("aco", (.36, .37, .40)); PAU = lambda c=(.26, .14, .06): mat("pau%.2f" % c[0], c, vezes(c, .35), 9, .7, 0, .9, .012, .5, estica=(6, 6, .8))
PALHA = lambda: mat("palha", (.62, .44, .17), (.30, .18, .05), 38, .85, 0, 1., .010, .5, estica=(1, 1, 3)); VIME = lambda: mat("vime", (.42, .25, .10), (.14, .07, .025), 44, .75, 0, 1.3, .016, .7, estica=(1, 1, 2.4))
CORDA = lambda: mat("corda", (.45, .32, .16), (.16, .10, .045), 60, .9, 0, 1., .01, .5); PAPEL = lambda: mat("papel", (.72, .62, .42), (.45, .34, .18), 14, .8, 0, .3, .004, .3); BARRO = lambda: mat("barro", (.48, .20, .09), (.22, .08, .035), 10, .75, 0, .6, .01, .4)
VERDE = lambda: mat("verde", (.10, .24, .04), (.03, .08, .012), 14, .6, 0, .5, .008, .4); PAO = lambda: mat("pao", (.55, .29, .09), (.24, .09, .02), 12, .6, 0, .7, .012, .6)


# ------------------------------------------------------------------ medidas da pessoa
def J(n): return C.arm.matrix_world @ C.arm.data.bones[n].head_local


def medir():
    """contorno do tronco tirado do corpo em T (homem e mulher são diferentes), com a barriga somada"""
    me = C.body.data; nm = {g.index: g.name for g in C.body.vertex_groups}; vs = [(v.co.x, v.co.y, v.co.z) for v in me.vertices if sum(g.weight for g in v.groups if nm[g.group] in TORSO or nm[g.group].startswith("thigh")) > .45]; a = np.array(vs)
    a = (np.array(C.body.matrix_world)[:3, :3] @ a.T).T; T = []
    for z, *velho in TOR0:
        q = a[np.abs(a[:, 2] - z) < .025]
        if len(q) < 6 or z > 1.47: T.append((z, *(velho if not E.dz else {1.50: (.150, -.045, .128), 1.56: (.082, -.045, .112), 1.60: (.062, -.080, .098)}[z]))); continue
        T.append((z, float(np.abs(q[:, 0]).max()), float(q[:, 1].min()) - barr(z), float(q[:, 1].max())))
    B.TOR[:] = T


def cola(pts, off, larg=None):
    """encosta uma linha no corpo: alças, fitas e correias"""
    if E.bvh is None:
        from mathutils.bvhtree import BVHTree
        me = C.body.data; mw = C.body.matrix_world; me.calc_loop_triangles(); E.bvh = BVHTree.FromPolygons([mw @ v.co for v in me.vertices], [tuple(t.vertices) for t in me.loop_triangles])
    P_ = [V(p) for p in pts]; S_ = []
    for a, b in zip(P_, P_[1:]): S_ += [a.lerp(b, i / 4) for i in range(4)]
    S_.append(P_[-1]); q = []
    for p in S_:
        c, n, _, _ = E.bvh.find_nearest(p); q.append(c + n * (off + barr(c.z) * max(0, min(1, (.05 - c.y) / .12))))
    for _ in range(3): q = [q[0]] + [q[i] * .5 + (q[i - 1] + q[i + 1]) * .25 for i in range(1, len(q) - 1)] + [q[-1]]
    return q


def barr(z): return E.barriga * math.exp(-((z - 1.12) / .15) ** 2)


def pele(grupos, off, m, corta=None, mn=.3, forma=None, esp=.007, alisa=0, planos=()):
    def fo(co):
        k = barr(co.z) * max(0, min(1, (.05 - co.y) / .12)) if abs(co.x) < .24 else 0; return k + (forma(co) if forma else 0)
    return casca(grupos, off, m, planos, mn, fo, esp, None, alisa, corta)


# ------------------------------------------------------------------ roupas
def rugas(f=.004, e=16): return lambda co: f * noise.noise(co * e) + f * .8 * math.sin(co.z * 60 + 9 * noise.noise(co * 6))


def camisa(m, manga=.99, gola=1.545, barra=.97, off=.016, punho=None, fofa=0.):
    """manga: 0 = sem, .5 = arregaçada no cotovelo, 1 = até o punho"""
    om, ma = abs(J("upperarm_l").x), abs(J("hand_l").x); lim = om + .015 + (ma - om - .02) * manga if manga else om + .020; cot = abs(J("lowerarm_l").x)
    ft = rugas(); fo = (lambda co: ft(co) + fofa * max(0, math.sin(math.pi * min(1, max(0, (abs(co.x) - om) / (lim - om + 1e-6))))) if abs(co.x) > om else ft(co)) if manga else ft
    pele(TORSO | BRACO | ANTE | {"hand_l", "hand_r"} if manga > .9 else TORSO | BRACO | ANTE, off, m, lambda co: (co.z > gola - E.dz and abs(co.x) < .135) or co.z < barra or abs(co.x) > lim, forma=fo, alisa=6)
    E.corta_tronco = (barra + .04, gola - E.dz - .05, lim - .05)
    if manga:
        for s, x in (("l", 1), ("r", -1)):
            a, b = J("upperarm_" + s), J("lowerarm_" + s); c = J("hand_" + s); q = b.lerp(c, (lim - cot) / (ma - cot)) if lim > cot else a.lerp(b, (lim - om) / (cot - om)); d = ((c - b) if lim > cot else (b - a)).normalized()
            os_ = ("lowerarm_" if lim > cot else "upperarm_") + s; r = .040 + .012 * (1 - manga) + .010 * (manga < .6); membro(q - d * .030, q + d * .006, r + .002, r, punho or m, os_, 3, 18, esp=.009, borda=punho or m, rb=.0045)
    return lim


def calca(m, ate=.10, folga=.014, larga=0.):
    ft = rugas(.005, 13); E.calca = pele({P, "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"}, folga, m, lambda co: co.z > 1.04 or co.z < ate, forma=lambda co: ft(co) + larga * math.exp(-((co.z - .45) / .28) ** 2), alisa=4)


def botas(m, cano=.36, dobra=None, sola=None, off=.024):
    if E.calca: bm = bmesh.new(); bm.from_mesh(E.calca.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < cano - .11], context="VERTS"); bm.to_mesh(E.calca.data); bm.free()
    pele({"foot_l", "foot_r", "calf_l", "calf_r"}, off, m, lambda co: co.z > cano or co.z < .07, alisa=1); calcado(m, sola)
    for s in "lr":
        x = J("calf_" + s).lerp(J("foot_" + s), (J("calf_" + s).z - cano) / max(.01, J("calf_" + s).z - J("foot_" + s).z)) if cano > .12 else None
        if x: membro(x + V((0, .004, -.035)), x + V((0, .004, .012)), .058, .066, dobra or m, "calf_" + s, 3, 20, esp=.010, borda=dobra or m, rb=.005)


def calcado(m, sola=None):
    me = C.body.data; nm = {g.index: g.name for g in C.body.vertex_groups}; mw = C.body.matrix_world; sola = sola or cr("#1c120c")
    for s, x in (("l", 1), ("r", -1)):
        q = np.array([mw @ v.co for v in me.vertices if v.co.z < .13 and v.co.x * x > 0 and any(nm[g.group] in ("foot_" + s, "ball_" + s) and g.weight > .3 for g in v.groups)]); y0, y1 = q[:, 1].min() - .012, q[:, 1].max() + .010; ys = np.linspace(y0, y1, 15); L = []
        for y in ys:
            k = q[np.abs(q[:, 1] - y) < .022]; L.append((k[:, 0].min(), k[:, 0].max(), k[:, 2].max()))
        L = np.array(L)
        for _ in range(2): L[1:-1] = (L[:-2] + 2 * L[1:-1] + L[2:]) / 4
        def F(u, v):
            t = v * 14; i = min(13, int(t)); a, b, h = L[i] + (L[i + 1] - L[i]) * (t - i); p = max(0, 1 - (1 - v) ** 9) if False else 1.; ex = min(1, (v + .0) / .10) ** .5 * min(1, (1 - v) / .05) ** .5 if 0 < v < 1 else 0; c = (a + b) / 2; r = (b - a) / 2 + .010; an = math.pi * u; h = min(h, .115) + .012
            return V((c + math.cos(an) * r * (.25 + .75 * ex), y0 + (y1 - y0) * v, .012 + max(.0, math.sin(an)) ** .7 * (h - .012) * (.45 + .55 * ex)))
        o = grade(F, 14, 22, m, None, .008); pesa(o, lambda co: {"ball_" + s: max(0, min(1, (-.055 - co.y) / .04 + .5)), "foot_" + s: 1 - max(0, min(1, (-.055 - co.y) / .04 + .5))})
        b = [F(u, v) for u, v in [(0, t) for t in np.linspace(.02, .98, 12)] + [(1, t) for t in np.linspace(.98, .02, 12)]]; n_ = len(b); vs = [V((p.x, p.y, 0)) for p in b] + [V((p.x, p.y, .018)) for p in b]; o = malha(vs, [tuple(range(n_)), tuple(range(2 * n_ - 1, n_ - 1, -1))] + [(i, n_ + i, n_ + (i + 1) % n_, (i + 1) % n_) for i in range(n_)], sola, False); pesa(o, lambda co: {"ball_" + s: float(co.y < -.055), "foot_" + s: float(co.y >= -.055)})


def sapato(m): pele({"foot_l", "foot_r"}, .010, m, lambda co: co.z > .115 or co.z < .07, alisa=1); calcado(m)


def raio(z, off): r = B._em(B.TOR, z); return (r[0] + off, (r[2] - r[1]) / 2 + off), (r[1] + r[2]) / 2


def saia(m, ate=.10, roda=.30, off=.022, z0=1.05, barra=None, dob=.06, nd=11, a0=0., a1=TAU, ras=0., rb=.007, sem=0, nome="p_saia"):
    if ate < .2 and nome == "p_saia": saiafecha(ate + .06)
    (rx, ry), yc = raio(z0, off); q, yq = raio(.92, off); rx = max(rx, q[0] * .94)
    if a1 - a0 > 6: [prende(grade(lambda u, v: tronco(TAU * u, 1.085, .006, 1.).lerp(V((math.cos(TAU * u) * rx, yc + math.sin(TAU * u) * (ry + .004), z0)), v), 40, 3, m, None, .006, None, True), S1)]      # fecha a cintura por cima
    k = roda / .30; return saiote(m, z0, ate, (rx, ry + .004), (rx + .13 * k, ry + .15 * k), ras, sem, a0, a1, dob, nd, barra, yc=yc, rb=rb, nome=nome, segue=.36)


def avental(m, ate=.42, peito=True, meia=62, barra=None, tira=None, off=.034, larg=.105, z1=None):
    z1 = z1 or 1.36 - E.dz
    saia(m, ate, .30, off, 1.045, barra or m, .035, 7, FR - rad(meia), FR + rad(meia), rb=.0055, nome="p_saia_av"); anel(B.TOR, 1.028, 1.058, off, off - .004, tira or m, S1, esp=.007)
    if peito:
        def F(u, v): z = 1.045 + (z1 - 1.045) * v; r = B._em(B.TOR, z); a = (u - .5) * 2; w = larg * (1.12 - .22 * v) / r[0]; return tronco(FR + a * math.asin(min(.98, w)), z, off - .008, 1.)
        grade(F, 14, 14, m, S2, .007, borda=barra or m, rb=.005)
        for s in (0, 1):
            p = V(F(s, 1)); x = (s * 2 - 1); tubo([p] + cola([(p.x, p.y + .01, z1 + .03), (x * (.10 - E.dz * .6), -.08, 1.46 - E.dz), (x * (.095 - E.dz * .6), .0, 1.56 - E.dz), (x * .075, .10, 1.50 - E.dz), (x * .05, .16, 1.42), (0, .17, 1.36)], .022), .010, tira or m, S3, 6, chato=.45)["fixo"] = 1
    if E.lac: laco((0, B._em(B.TOR, 1.04)[2] + off + .008, 1.045), .075, tira or m, S1, 1)


def laco(p, t, m, osso, s=-1):
    p = V(p)
    for x in (-1, 1): tubo([p, p + V((x * t * .55, s * .012, t * .30)), p + V((x * t, s * .014, t * .05)), p + V((x * t * .55, s * .012, -t * .16)), p], [.007, .013, .014, .012, .006], m, osso, 7, chato=.6); tubo(bez([p, p + V((x * t * .2, s * .014, -t * .8)), p + V((x * t * .5, s * .010, -t * 1.7))], 8), [.006, .009, .010, .011, .012, .012, .013, .013][:8] if False else .009, m, osso, 6, chato=.5)
    bola(p + V((0, s * .010, 0)), .014, m, osso)


def cinto(m, fiv=None, off=.026, z=1.03, larg=.045):
    anel(B.TOR, z - larg / 2, z + larg / 2, off, off, m, S1, esp=.009, borda=m, rb=.004); p = tronco(FR, z, off + .010, 1.)
    for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1)): caixa(p + V((a * .024, 0, b * .021)), (.009 if a else .056, .010, .050 if a else .009), fiv or LATAO(), S1, .002)


def bolsinha(a, z, m, t=.055, off=.045):
    p = tronco(rad(a), z, off, 1.); bola(p, t * .62, m, P, (1, .72, 1.05), .05); bola(p + V((0, 0, t * .30)), t * .60, m, P, (1.02, .78, .62)); bola(p + (p - V((0, .02, p.z))).normalized() * t * .46 + V((0, 0, t * .08)), .007, LATAO(), P)


def colete(m, z0=.97, abre=.045, off=.024, borda=None, bot=0, manga=0.):
    om = abs(J("upperarm_l").x); pele(TORSO | BRACO, off, m, lambda co: co.z > 1.53 - E.dz or co.z < z0 or abs(co.x) > om - .012 + manga or (co.y < 0 and abs(co.x) < abre * (.6 + .9 * max(0, (co.z - 1.15) / .3))), forma=rugas(.003, 12), alisa=6, esp=.009)
    for s in (-1, 1):
        zs = np.linspace(z0 + .008, 1.44, 16); f = lambda z: tronco(FR + s * math.asin(min(.95, (abre * (.6 + .9 * max(0, (z - 1.15) / .3)) + .006) / B._em(B.TOR, z)[0])), z, off + .006, 1.); tubo([f(z) for z in zs], .0055, borda or m, S2, 6)
        for i in range(bot): bola(f(1.08 + i * .075) + V((s * .020, -.004, 0)), .009, LATAO(), S2, seg=10)


def baixo(cor): camisa(pn(cor), 0, off=.004)      # camisa que só aparece na gola, por baixo de um casaco


_manto = manto
def manto(m, **k): k["z0"] = 1.50 - E.dz; return _manto(m, **k)


def corpete(m, fio, z0=1.03, z1=1.31, off=.022):
    pele(TORSO, off, m, lambda co: co.z > z1 + .035 * abs(math.sin(co.x * 16)) or co.z < z0, esp=.008, alisa=6)
    for i in range(6):
        z = z0 + .025 + i * (z1 - z0 - .04) / 5
        for s in (-1, 1): tubo([tronco(FR - s * .16, z, off + .010, 1.), tronco(FR + s * .16, z + .034, off + .011, 1.)], .0042, fio, S2, 6)


def gola(m, z0=1.49, z1=1.575, o0=.022, o1=.012, b=None, a=26): anel(B.TOR, z0, z1, o0, o1, m, S3, FR + rad(a), FR + TAU - rad(a), 40, 4, .009, b or m, .005)
def decote(m, z=1.47, off=.018):
    P_ = cola([(math.cos(a) * .15, .02 + math.sin(a) * .12, z + .055 * (1 + math.sin(a)) / 2 + .04 * abs(math.cos(a))) for a in np.linspace(FR, FR + TAU, 33)], off); P_[-1] = P_[0]; tubo([p + V((0, 0, .006 * math.sin(i * 1.6))) for i, p in enumerate(P_)], [.011 + .003 * math.sin(i * 1.6) for i in range(len(P_))], m, S3, 7)["fixo"] = 1


def afasta(o, off):
    """não deixa a peça entrar no corpo"""
    cola([(0, -.2, 1.3), (0, -.2, 1.2)], 0); dz = V((0, 0, E.dz))
    for v in o.data.vertices:
        q, n, _, _ = E.bvh.find_nearest(v.co - dz); d = (v.co - dz - q).dot(n)
        if d < off: v.co += n * (off - d)


def xale(m, barra=None, z0=1.27, franja=True):
    fo = .066 + E.dz * .8
    F_ = lambda a, v: (0, -.012 * (1 - v) * (math.sin(a) < 0), (.028 * math.sin(a * 7) - .13 * max(0, math.sin(a - math.pi)) ** 6 * 0 - .10 * max(0, math.sin(a)) ** 3) * (1 - v)); L0 = len(C.lista); anel(B.TOR, z0, 1.555, fo, .026, m, S3, nu=64, nv=9, esp=.010, borda=barra or m, rb=.007, forma=F_); [afasta(o, .048) for o in C.lista[L0:]]
    p = tronco(FR, 1.36, fo + .004, 1.); bola(p, .022, barra or m, S3, (1.2, .8, 1)); 
    if franja: [tubo([V(tronco(a, z0, fo, .88)) + V(F_(a, 0)), V(tronco(a, z0, fo + .004, .88)) + V(F_(a, 0)) + V((0, 0, -.045))], [.005, .003], barra or m, S3, 5) for a in np.linspace(0, TAU, 46, endpoint=False)]


def casaco(m, ate=.50, borda=None, gl=None, off=.028, abre=.035, manga=.97, bot=5, punho=None, roda=.31):
    camisa(m, manga, 1.50, 1.0, off - .006, punho or borda); colete(m, 1.0, abre, off, borda, bot); ab = 11; saia(m, ate, roda, off + .004, 1.05, borda, .05, 9, FR + rad(ab), FR + TAU - rad(ab), rb=.0065); gola(gl or m, b=borda)


def suspensorio(m):
    for s in (-1, 1): pesa(tubo(cola([tronco(FR + s * .46, z, .0, 1.) for z in np.linspace(1.04, 1.42, 7)] + [V((s * .10, -.03, 1.555)), V((s * .09, .06, 1.555))] + [tronco(rad(90) - s * (.55 - .40 * k), 1.45 - k * .40, .0, 1.) for k in np.linspace(0, 1, 6)], .020), .012, m, None, 6, chato=.4), lambda co: {S1: max(0, min(1, (1.20 - co.z) / .12)), S3: max(0, min(1, (co.z - 1.26) / .12)), S2: max(0, 1 - abs(co.z - 1.23) / .15) + .01})


def saiafecha(z=.16):
    """perna que a saia comprida esconde sai do corpo, para não furar o pano"""
    E.corta_perna = z


def luvas(m, ate=.05): pele({"hand_l", "hand_r", "lowerarm_l", "lowerarm_r"} | {"%s_0%d_%s" % (d, i, s) for d in ("index", "middle", "ring", "pinky", "thumb") for i in (1, 2, 3) for s in "lr"}, .006, m, lambda co: abs(co.x) < abs(J("hand_l").x) - ate, mn=.2, esp=.004)
def pulseira(m, n=2): [membro(J("hand_" + s) + V((-x * (.035 + i * .016), 0, 0)), J("hand_" + s) + V((-x * (.027 + i * .016), 0, 0)), .038, .038, m, "lowerarm_" + s, 1, 18, esp=.006) for s, x in (("l", 1), ("r", -1)) for i in range(n)]


# ------------------------------------------------------------------ cabeça
def cupula(m, frente=1.765, atras=1.60, off=.020, alto=.035, borda=None, onda=0., abre=0., rb=.006, volume=0.):
    """pano que cobre a cabeça: a borda passa pela testa e desce até a nuca"""
    def F(u, v):
        a = FR + TAU * u; t = .5 - .5 * math.cos(TAU * u); z0 = frente + (atras - frente) * t ** .8; z = z0 + (1.80 - z0) * v; q = max(0, (v - .55) / .45); k = math.cos(q * math.pi / 2) ** .8; p = volta(CAB, a, min(1.775, z), off + onda * math.sin(a * 12) * (1 - v) + abre * (1 - v) ** 3 + volume * math.sin(math.pi * min(1, v * 1.1)) ** .8)
        return V((p.x * k, (p.y - .015) * k + .015, z + (alto + volume * .7) * math.sin(q * math.pi / 2)))
    grade(F, 56, 16, m, H, .008, None, True); tubo([F(i / 60, 0) for i in range(61)], rb, borda or m, H, 7); return F


def lenco(m, borda=None, no=True):
    F = cupula(m, 1.772, 1.60, .022, .034, borda, .002)
    if no: p = V(F(.5, .10)) + V((0, .012, -.01)); bola(p, .020, m, H, (1.3, .8, 1)); [grade(lambda u, v, s=s: p + V((s * (.010 + .055 * v) + (u - .5) * (.02 + .05 * v), .012 + .02 * v, -.02 - .13 * v)), 6, 8, m, H, .007, borda=borda) for s in (-1, 1)]


def touca(m, fita): cupula(m, 1.77, 1.68, .020, .045, fita, .004, .012, volume=.040); F = [volta(CAB, a, 1.772 - .05 * (.5 - .5 * math.cos(a - FR)), .028) for a in np.linspace(FR, FR + TAU, 50)]; tubo(F, .010, fita, H, 6)
def capuz(m, borda=None):
    def F(u, v):
        a = FR + rad(44) + rad(272) * u; z = 1.49 + .36 * v; p = volta(CAB, a, min(1.785, z), .030 + .010 * math.sin(a * 5) * (1 - v)); q = max(0, (v - .60) / .40); k = math.cos(q * math.pi / 2) ** .75; b = (abs(u - .5) * 2) ** 8
        return V((p.x * k * (1 + .10 * (1 - v)), (p.y - .02) * k + .02 - .024 * b + .055 * q ** 2.2, min(z, 1.80) + .055 * math.sin(q * math.pi / 2)))
    grade(F, 46, 24, m, H, .010); [tubo([F(u, v) for v in np.linspace(0, 1, 25)], .008, borda or m, H, 7) for u in (0, 1)]


INC = Matrix.Rotation(rad(-7), 3, "X"); TOPO = (0, .008, 1.775)
def chapeu(m, aba=.19, copa=.105, h=.105, fita=None, cai=.020, onda=.0, giro=None, ponta=0.):
    def on(a, i): return 1 + (onda * math.sin(a * 3 + 1) if i > 5 else 0)
    pf = [(.001, h), (copa * .55, h + .004), (copa * .88, h - .008), (copa, h * .55), (copa * 1.03, .008), (copa * 1.10, .0), (aba * .8, -.004 - cai * .4), (aba, -cai), (aba * .985, -cai - .006), (copa * 1.04, -.008)]
    torno(pf, m, H, TOPO, (.94, 1.08), 44, giro or INC, onda=on)
    if fita: torno([(copa * 1.045, .006), (copa * 1.045, .030), (copa * 1.02, .032)], fita, H, TOPO, (.94, 1.08), 40, giro or INC, esp=.004)


def gorro(m, borda, cai=1): cupula(m, 1.765, 1.70, .022, .060, borda, volume=.018, rb=.013); bola((cai * .055, .03, 1.835), .045, m, H, (1.1, 1.3, .7), .15)
def boina(m): torno([(.001, .062), (.07, .060), (.125, .040), (.138, .018), (.112, -.002), (.100, -.006)], m, H, (0, .012, 1.782), (.95, 1.1), 40, Matrix.Rotation(rad(-10), 3, "X") @ Matrix.Rotation(rad(8), 3, "Y")); bola((0, .02, 1.846), .010, m, H)
def turbante(m, joia=None):
    for i in range(7): z = 1.765 + .013 * i; r = .030 + .018 * math.sin(math.pi * (i + .6) / 7); tubo([volta(CAB, a, min(1.775, z), r) + V((0, 0, z - min(1.775, z) + .018 * math.sin(a * 1 + i * 1.9))) for a in np.linspace(0, TAU, 40)], .020, m, H, 9, .04)
    bola((0, .008, 1.845), .075, m, H, (1, 1.15, .55), .06)
    if joia: bola((0, -.150, 1.80), .017, joia, H, (1, .6, 1.3)); pena((0, -.140, 1.815), (0, .15, 1), .15, pn("#f0ead8"), H, (0, -1, 0))
def oculos(m, z=1.683):
    for s in (-1, 1): c = V((s * .034, -.128, z)); tubo([c + V((math.cos(a) * .023, 0, math.sin(a) * .021)) for a in np.linspace(0, TAU, 22)], .0034, m, H, 6); tubo([c + V((s * .022, 0, .004)), (s * .086, -.06, z + .006), (s * .095, .01, z + .004)], .003, m, H, 5)
    tubo([(-.012, -.129, z + .004), (0, -.133, z + .008), (.012, -.129, z + .004)], .003, m, H, 5)
def brincos(m): [bola((s * .094, .004, 1.632), .011, m, H, seg=10) for s in (-1, 1)]
def colar(m, g=None, z=1.44): P_ = [tronco(a, z + .10 * (1 + math.sin(a)) / 2, .022, 1.) for a in np.linspace(FR - 1.5, FR + 1.5, 26)]; tubo(P_, .0055, m, S3, 6); bola(P_[13] + V((0, -.010, -.012)), .018, g or m, S3, (1, .7, 1.2))


def cabelo(estilo, cor, barba=None):
    """fios de verdade (os mesmos da criação de personagem), pintados e presos à cabeça"""
    me = C.body.data; v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", v); M = np.array(C.body.matrix_world); v = v.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3] + [0, 0, E.dz]; me.calc_loop_triangles(); t = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("vertices", t); t = t.reshape(-1, 3)
    todo = cb.Pele(v, t, np.where(v[:, 2] > 1.57, 0, .004 + .024 * np.clip((1.57 - v[:, 2]) / .06, 0, 1))); cab = cb.Pele(v, t[v[t][:, :, 2].min(1) > 1.50]); bl = []
    for f in ([cb.CABELOS[estilo]] if estilo else []) + ([cb.BARBAS[barba]] if barba else []): bl += [b for g in f(cab, todo, np.eye(4), (0, 0, 0)).values() for b in g]
    if not bl: return
    for b in bl: b["P"] = b["P"] - [0, 0, E.dz]
    c = hx(cor, .012); m = bpy.data.materials.new("fio"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); o = nt.nodes.new("ShaderNodeOutputMaterial"); at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "tom"; mu = nt.nodes.new("ShaderNodeVectorMath"); mu.operation = "SCALE"; mu.inputs[0].default_value = c; nt.links.new(at.outputs["Fac"], mu.inputs["Scale"])
    p = nt.nodes.new("ShaderNodeBsdfPrincipled"); nt.links.new(mu.outputs[0], p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .45; nt.links.new(p.outputs[0], o.inputs[0])
    cu = bpy.data.hair_curves.new("fios"); cu.add_curves([b["P"].shape[1] for b in bl for _ in range(len(b["P"]))]); cu.attributes["position"].data.foreach_set("vector", np.concatenate([b["P"].reshape(-1, 3) for b in bl]).astype(np.float32).ravel())
    for nm, k in (("radius", "raio"), ("tom", "tom")): a = cu.attributes.get(nm) or cu.attributes.new(nm, "FLOAT", "POINT"); a.data.foreach_set("value", (np.concatenate([b[k].ravel() for b in bl]) * (1.25 if k == "raio" else 1)).astype(np.float32))
    cu.materials.append(m); ob = bpy.data.objects.new("fios", cu); bpy.context.scene.collection.objects.link(ob); prende(ob, H)


def pintar_pele(tom, rosto=None):
    for o in bpy.data.objects:
        if o.type != "MESH": continue
        if o.name.startswith("Eyebrows"):
            pr = next(x for x in o.data.materials[0].node_tree.nodes if x.type == "BSDF_PRINCIPLED"); [o.data.materials[0].node_tree.links.remove(l) for l in list(pr.inputs["Base Color"].links)]; pr.inputs["Base Color"].default_value = (*hx(E.sobr, .01), 1); pr.inputs["Roughness"].default_value = .8
    t = C.body.data.materials[0].node_tree; p = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED"); de = p.inputs["Base Color"].links[0].from_socket; mx = t.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1; mx.inputs[7].default_value = (*tom, 1); t.links.new(de, mx.inputs[6]); t.links.new(mx.outputs[2], p.inputs["Base Color"])


# ------------------------------------------------------------------ o que carregam (feito em volta da origem: +Z para cima, frente = -Y)
def grupo(f, *a):
    n = len(C.lista); f(*a); g = bpy.data.objects.new("grupo", None); bpy.context.scene.collection.objects.link(g)
    for o in C.lista[n:]: o.parent = g
    return g


def cesto(r=.15, h=.11, cheio=None, alca=False, m=None):
    m = m or VIME(); torno([(.001, 0), (r * .74, 0), (r * .86, h * .4), (r, h), (r * 1.05, h * 1.02), (r * .94, h * .96), (r * .72, h * .2)], m, None, (0, 0, 0), (1.15, .92), 30, onda=lambda a, i: 1 + .02 * math.sin(a * 15 + i * 3.14))
    for z, k in ((h * .33, .86), (h * .66, .94), (h, 1.04)): tubo([(math.cos(a) * r * 1.15 * k, math.sin(a) * r * .92 * k, z + .004 * math.sin(a * 12)) for a in np.linspace(0, TAU, 40)], .008, m, None, 7, .1)
    if alca: tubo([(math.cos(a) * r * 1.12, 0, h + math.sin(a) * r * 1.2) for a in np.linspace(0, math.pi, 20)], .009, m, None, 7, .1)
    if cheio: cheio(r, h)


def monte(r, h, cores, t, n=16, esc=(1, 1, 1), f=None):
    R = random.Random(5); GA = 2.4
    for i in range(n):
        q = math.sqrt((i + .5) / n); a = i * GA; p = V((math.cos(a) * r * .95 * q, math.sin(a) * r * .74 * q, h + t * .15 + t * 1.2 * (1 - q * q))); f(p, i, R) if f else bola(p, t * (.85 + .3 * R.random()), cores[i % len(cores)], None, esc, .06, seg=12)


def paes(r, h): monte(r, h, [PAO()], .046, 11, f=lambda p, i, R: bola(p, .044, PAO(), None, (1.7, .9, .8) if i % 3 else (1.1, 1.1, .8), .08, giro=(0, 0, i * 1.3)))
def frutas(r, h): cs = [mat("maca", (.55, .04, .02), (.35, .12, .02), 6, .3, 0, .2, .004, .3, verniz=.4), mat("laranja", (.75, .28, .03), (.55, .15, .01), 30, .5, 0, .5, .004, .3), mat("pera", (.42, .46, .08), (.25, .30, .04), 8, .4), mat("uva", (.13, .03, .18), (.05, .01, .08), 6, .3, verniz=.4)]; monte(r, h, cs, .034, 17); [folha((math.cos(a) * r, math.sin(a) * r * .8, h + .02), (math.cos(a), math.sin(a), .4), .07, VERDE()) for a in np.linspace(0, 6, 7)]
def ervas(r, h): R = random.Random(2); [folha((R.uniform(-r, r) * .7, R.uniform(-r, r) * .6, h), (R.uniform(-.7, .7), R.uniform(-.7, .7), 1), R.uniform(.09, .15), VERDE(), None, (0, -1, 0)) for _ in range(26)]; [flor((R.uniform(-r, r) * .7, R.uniform(-r, r) * .6, h + R.uniform(.04, .10)), (R.uniform(-.4, .4), -.4, 1), .034, m, LATAO()) for m in (pn("#c9a5e6"), pn("#f2e6b0"), pn("#d8577a")) for _ in range(3)]
def roupas_(r, h): R = random.Random(3); [bola((R.uniform(-.6, .6) * r, R.uniform(-.5, .5) * r, h + .01 + .02 * (i % 3)), .062, pn(c), None, (1.4, 1, .6), .35, seg=22) for i, c in enumerate(("#e8e2d0", "#9fb9cf", "#e8e2d0", "#c98a78", "#d9d3c2", "#7f9a80", "#efe9da"))]; grade(lambda u, v: V(((u - .5) * .16 + .04, -r * .92 - .012 - .01 * math.sin(u * 9), h + .02 - v * .13 + .01 * math.sin(u * 7))), 12, 6, pn("#e8e2d0"), None, .006)
def peixe(p=(0, 0, 0), t=.30, d=(0, -1, 0), n=0):
    m = mat("peixe", (.38, .44, .48), (.12, .17, .20), 40, .25, .35, .5, .004, .5, verniz=.6); p = V(p); d = V(d).normalized(); q = [p + d * t * (k - .5) for k in np.linspace(0, 1, 12)]; tubo(q, [t * .17 * (math.sin(math.pi * (.08 + .88 * k)) ** .8) * (1 - .45 * (1 - k)) + .003 for k in np.linspace(0, 1, 12)], m, None, 12, chato=.6); lado = d.cross(V((0, 0, 1))) if abs(d.z) < .9 else V((1, 0, 0)); c = d.cross(lado).normalized()
    [folha(q[0] + d * .01, -d + c * s * .7, t * .26, m, None, lado, .5) for s in (-1, 1)]; folha(q[6], c - d * .5, t * .2, m, None, lado, .6); [bola(q[10] + lado * s * t * .062, .008, preto(), None, seg=8) for s in (-1, 1)]
def peixes(r, h): [peixe((x, y, h + .02 + .02 * i % .05), .25, (1, .35 * (-1) ** i, .1)) for i, (x, y) in enumerate(((0, -.05), (.02, .04), (-.03, 0), (0, .0)))]


def haste(comp, m, r=.014): tubo([(0, 0, -comp * .32), (.003, 0, 0), (0, .002, comp * .68)], [r, r * 1.05, r * .95], m, None, 9, .05)
def machado(): haste(.86, PAU()); a = ACO(); chapa([(-.02, -.035), (.02, -.045), (.05, -.075), (.13, -.10), (.152, 0), (.13, .10), (.05, .06), (.02, .045), (-.045, .04), (-.05, -.03)], .030, a, Matrix.Translation((0, 0, .52)) @ Matrix.Rotation(rad(-90), 4, "Z"), fio=.28); [tubo([(0, 0, z), (0, 0, z + .02)], .018, cr("#3a2416"), None, 9) for z in (-.20, -.14, .44)]
def martelo(): haste(.44, PAU()); caixa((0, -.01, .30), (.075, .16, .085), ACO(), None, .012); [caixa((0, -.09 * s - .01, .30), (.086, .022, .096), ACO(), None, .008) for s in (-1, 1)]
def cajado_(m=None, topo=None): haste(1.55, m or PAU(), .017); tubo(bez([(0, 0, 1.05), (0, .02, 1.16), (0, -.07, 1.22), (0, -.10, 1.12)], 12), [.018, .018, .017, .017, .016, .015, .014, .013, .012, .011, .010, .008], m or PAU(), None, 9, .06) if not topo else topo()
def bengala(): haste(.80, PAU((.16, .07, .03)), .012); tubo(bez([(0, 0, .54), (0, -.01, .60), (0, -.09, .61), (0, -.10, .55)], 10), .012, PAU((.16, .07, .03)), None, 9)
def rolo(): tubo([(0, 0, -.13), (0, 0, .13)], .030, PAU((.45, .28, .13)), None, 14); [tubo([(0, 0, s * .13), (0, 0, s * .20)], .011, PAU((.30, .16, .07)), None, 9) for s in (-1, 1)]
def colherpau(): haste(.52, PAU((.40, .24, .11)), .011); bola((0, -.004, .39), .042, PAU((.40, .24, .11)), None, (1, .45, 1.35))
def caneca(): torno([(.001, 0), (.050, 0), (.055, .05), (.052, .125), (.044, .125), (.044, .10), (.001, .10)], PAU(), None, (0, 0, -.06), (1, 1), 22); [torno([(.056, z), (.056, z + .014)], ACO(), None, (0, 0, -.06), esp=.004) for z in (.015, .095)]; bola((0, 0, .058), .047, mat("espuma", (.85, .80, .68), (.6, .5, .35), 30, .8, 0, .8, .01), None, (1, 1, .45), .25); tubo([(.052, 0, .04), (.090, 0, .03), (.090, 0, -.02), (.052, 0, -.035)], .009, PAU(), None, 7)
def jarra(e=1., m=None): m = m or BARRO(); torno([(.001, 0), (.05 * e, 0), (.10 * e, .08 * e), (.115 * e, .16 * e), (.085 * e, .24 * e), (.045 * e, .29 * e), (.045 * e, .33 * e), (.062 * e, .355 * e), (.050 * e, .355 * e), (.03 * e, .30 * e)], m, None, (0, 0, 0), (1, 1), 30); [tubo(bez([(s * .045 * e, 0, .32 * e), (s * .13 * e, 0, .34 * e), (s * .15 * e, 0, .24 * e), (s * .105 * e, 0, .19 * e)], 12), .012 * e, m, None, 8) for s in (-1, 1)]; [torno([(k * e, z * e), (k * e, (z + .012) * e)], pn("#e8d2a0"), None, esp=.003) for z, k in ((.13, .114), (.17, .1155))]
def livro(aberto=True, m=None):
    m = m or cr("#5a1f1a")
    for s in (-1, 1): grade(lambda u, v, s=s: V((s * u * .115, (v - .5) * .17, .012 + .020 * math.sin(math.pi * u * .55) + .035 * u)), 10, 4, PAPEL(), None, .016); grade(lambda u, v, s=s: V((s * u * .122, (v - .5) * .185, .030 * u - .003)), 4, 3, m, None, .008); [tubo([(s * .02, -.06 + .022 * i, .052), (s * .098, -.06 + .022 * i, .066)], .0016, preto(), None, 4) for i in range(6)]
def pergaminho(p=(0, 0, 0), d=(1, 0, 0), t=.26, fita="#8c2a22"): p = V(p); d = V(d).normalized(); tubo([p - d * t / 2, p + d * t / 2], .021, PAPEL(), None, 14); tubo([p - d * .012, p + d * .012], .0235, pn(fita), None, 12); [tubo([p + d * s * t * .5, p + d * s * (t * .5 + .003)], .013, PAPEL(), None, 10) for s in (-1, 1)]
def pergaminhos(): [pergaminho((0, y, z), (1, k, 0), .30, c) for y, z, k, c in ((-.03, 0, .05, "#8c2a22"), (.025, 0, -.08, "#2a4a7c"), (0, .040, .0, "#2f6b35"), (-.035, .062, .15, "#8c2a22"), (.03, .070, -.1, "#b08a2a"))]
def pena_escrever(): pena((0, 0, -.05), (0, .25, 1), .24, pn("#f1ead9"), None, (0, -1, 0), .22)
def caixote(e=1.):
    m = PAU((.34, .20, .09)); w, d, h = .34 * e, .24 * e, .20 * e; caixa((0, 0, h / 2), (w * .94, d * .94, h * .94), PAU((.13, .07, .03)), None, .002)
    for i in range(3): z = h * (.17 + .33 * i); [caixa((0, s * d / 2, z), (w, .016, h * .29), m, None, .004) for s in (-1, 1)]; [caixa((s * w / 2, 0, z), (.016, d, h * .29), m, None, .004) for s in (-1, 1)]; caixa((0, -d / 3 + d / 3 * i, h), (w, d * .30, .014), m, None, .004)
    [caixa((a * w / 2, b * d / 2, h / 2), (.030, .030, h * 1.04), m, None, .004) for a in (-1, 1) for b in (-1, 1)]
def saco(e=1., m=None): m = m or pn("#cdbb93", esc=26.); torno([(.001, 0), (.10 * e, .004), (.135 * e, .06 * e), (.14 * e, .16 * e), (.115 * e, .27 * e), (.045 * e, .33 * e), (.040 * e, .345 * e), (.075 * e, .40 * e), (.055 * e, .405 * e), (.001, .39 * e)], m, None, (0, 0, 0), (1, .78), 30, onda=lambda a, i: 1 + .05 * math.sin(a * 5 + i)); tubo([(math.cos(a) * .046 * e, math.sin(a) * .036 * e, .338 * e) for a in np.linspace(0, TAU, 16)], .009, CORDA(), None, 6)
def tecido_(cor="#7b2f52", cor2="#c9a04a"): tubo([(-.24, 0, 0), (.24, 0, 0)], .052, pn(cor), None, 22, .02); tubo([(-.25, 0, 0), (.25, 0, 0)], .014, PAU(), None, 8); [tubo([(x, 0, 0), (x + .012, 0, 0)], .0535, pn(cor2), None, 20) for x in (-.20, .19)]; grade(lambda u, v: V(((u - .5) * .44, -.052 - .006 * math.sin(v * 5), .02 - v * .20 + .008 * math.sin(u * 14) * v)), 20, 10, pn(cor), None, .006, borda=pn(cor2), rb=.005)
def corda_(r=.10): [tubo([(math.cos(a) * r * (1 + .06 * i), .012 * (i - 1), math.sin(a) * r * 1.35 * (1 + .04 * i)) for a in np.linspace(0, TAU, 30)], .011, CORDA(), None, 7, .15) for i in range(4)]
def alaude(): m = mat("alaude", (.45, .20, .06), (.20, .07, .02), 8, .3, 0, .4, .006, .5, estica=(1, 6, 1), verniz=.6); bola((0, 0, 0), .135, m, None, (1.15, .50, .92), seg=30); grade(lambda u, v: V((math.cos(u * TAU) * .150 * v, -.052, math.sin(u * TAU) * .118 * v)), 30, 4, PAU((.55, .36, .16)), None, .012, None, True, borda=m); bola((-.02, -.060, 0), .032, preto(), None, (1, .15, 1)); tubo([(.13, -.045, 0), (.43, -.045, 0)], [.022, .017], m, None, 9); tubo([(.43, -.045, 0), (.50, .02, 0)], .016, m, None, 8); [tubo([(-.10, -.066, z), (.43, -.066, z * .7)], .0018, LATAO(), None, 4) for z in (-.013, -.004, .005, .014)]
def bandeja(): torno([(.001, 0), (.15, 0), (.158, .012), (.15, .006), (.001, .006)], PAU((.36, .20, .09)), None, (0, 0, 0), (1.1, .9), 34); [grupo_em(caneca, (x, y, .066)) for x, y in ((-.075, .01), (.06, -.05), (.05, .06))]
def grupo_em(f, p): n = len(C.lista); f(); [setattr(o, "location", V(o.location) + V(p)) for o in C.lista[n:]]
def balde(): m = PAU((.34, .20, .10)); torno([(.001, 0), (.085, 0), (.115, .19), (.103, .19), (.095, .15), (.001, .15)], m, None, (0, 0, -.42), (1, 1), 24, onda=lambda a, i: 1 + .015 * math.sin(a * 12)); [torno([(k, z), (k + .002, z + .018)], ACO(), None, (0, 0, -.42), esp=.004) for z, k in ((.03, .091), (.14, .110))]; tubo([(math.cos(a) * .115, 0, -.23 + math.sin(a) * .22) for a in np.linspace(0, math.pi, 18)], .006, ACO(), None, 6)
def manta_sela(): grade(lambda u, v: V(((u - .5) * .22, -.10 * math.cos((v - .5) * 5) * 0 + (v - .5) * .44, .02 - .9 * abs(v - .5) ** 1.7 + .006 * math.sin(u * 12))), 14, 22, estampa(pn("#9a2f24"), "listra", hx("#e0b860"), (0, 7, 0), .35), None, .016, borda=pn("#e0b860"), rb=.008)


# ------------------------------------------------------------------ poses dos braços (eixos da pessoa; ombro -> punho)
v3 = lambda *a: V(a); ABERTA, FECHADA = (10, 18, 14), (62, 78, 55)
# ferramentas de quem se contrata (game/empregados.gd)
def enxada(): haste(1.12, PAU((.40, .24, .11)), .015); a = ACO(); tubo([(0, 0, .74), (0, -.05, .765), (0, -.09, .75)], .013, a, None, 9); chapa([(-.075, -.0), (.075, -.0), (.095, -.17), (0, -.185), (-.095, -.17)], .007, a, None, None) if False else caixa((0, -.10, .665), (.16, .016, .19), a, None, .006)
def picareta(): haste(.92, PAU((.36, .21, .10)), .016); a = ACO(); caixa((0, 0, .60), (.05, .07, .06), a, None, .010); [tubo(bez([(0, s * .02, .61), (0, s * .14, .625), (0, s * .25, .56), (0, s * .30, .50)], 14), np.linspace(.024, .005, 14).tolist(), a, None, 8) for s in (-1, 1)]
def concha(): haste(.60, PAU((.40, .24, .11)), .012); bola((0, -.004, .42), .050, PAU((.40, .24, .11)), None, (1, .5, 1.3))
def frasco(cor=(.55, .05, .42)): torno([(.001, -.05), (.042, -.046), (.058, 0), (.040, .045), (.018, .065), (.018, .115), (.026, .12)], gema("poc" + str(cor), cor, .35), None, seg=18); bola((0, 0, .125), .018, PAU(), None, seg=10)
def escova(): caixa((0, 0, 0), (.06, .055, .15), PAU((.45, .26, .12)), None, .016); [tubo([(x, -.02, z), (x * 1.1, -.065, z)], .007, pn("#d9c79a"), None, 5) for x in (-.02, 0, .02) for z in np.linspace(-.06, .06, 8)]
def novelo_(): bola((0, 0, .02), .075, pn("#e8e6ee", "teia", "#b9b4cc", 30), None, (1, 1, .9)); [tubo([(math.cos(a) * .077, math.sin(a) * .077 * math.cos(b), .02 + math.sin(a) * .070 * math.sin(b)) for a in np.linspace(0, TAU, 26)], .004, pn("#ffffff"), None, 5) for b in np.linspace(0, 3, 9)]
def vara_pesca():
    """caniço de bambu com carretilha, passadores e a linha esticada até a ponta"""
    m = PAU((.52, .36, .16)); tubo([(0, 0, -.30), (.002, 0, .2), (0, -.01, .70), (0, -.05, 1.12)], [.016, .014, .010, .005], m, None, 9, .05); [tubo([(0, -.0 - .012 * (z > .6), z), (0, -.0 - .012 * (z > .6), z + .012)], .017 - .009 * z, cr("#3a2212"), None, 9) for z in (-.12, .12, .34, .56, .78)]
    tubo([(-.035, -.045, .06), (.035, -.045, .06)], .034, LATAO(), None, 16); tubo([(.035, -.045, .06), (.060, -.045, .06), (.060, -.075, .06)], .006, ACO(), None, 6); tubo([(0, -.05, .09), (0, -.045, .5), (0, -.075, 1.12)], .0022, pn("#f4f2ea"), None, 5)
def curva(g):
    """tronco inclinado para a frente, em graus"""
    for n, q in ((S1, .5), (S2, .5)): pb = C.arm.pose.bones[n]; c = pb.head.copy(); ax = pb.id_data.matrix_world.to_quaternion().inverted() @ (Matrix.Rotation(0, 3, "Z") @ E.eixo_x); pb.matrix = Matrix.Translation(c) @ Matrix.Rotation(rad(g * q), 4, ax) @ Matrix.Translation(-c) @ pb.matrix; bpy.context.view_layer.update()


def frente(M, Q, s, y=-.33, z=-.30, larg=.0, bal=0.):
    """as duas mãos por baixo de alguma coisa na frente do corpo: devolve o meio"""
    pr, _, _ = M.braco("r", Q, v3(.045 - larg, y, z + bal), v3(-.55, .55, -.5), v3(.35, -.9, .05), v3(0, 0, 1)); M.dedos("r", ABERTA, (0, 8, 8)); pl, _, _ = M.braco("l", Q, v3(-.045 + larg, y, z + bal), v3(.55, .55, -.5), v3(-.35, -.9, .05), v3(0, 0, 1)); M.dedos("l", ABERTA, (0, 8, 8)); return (pr + pl) / 2
def segura(M, Q, s, punho, eixo, polo=None):
    """punho fechado num cabo com a direção `eixo`: devolve onde o cabo passa e o eixo no mundo"""
    x = -1 if s == "r" else 1; e = v3(*eixo).normalized(); f = v3(0, -1, 0) - e * e.dot(v3(0, -1, 0)); f = f if f.length > .2 else v3(-x * .6, 0, -1) - e * e.dot(v3(-x * .6, 0, -1)); f.normalize(); pal = e.cross(f) * (1 if s == "r" else -1); W, dq, pq = M.braco(s, Q, v3(*punho), v3(*(polo or (x * .3, .8, -.5))), f, pal); M.dedos(s, FECHADA, (14, 30, 30)); return W + dq * .072 + pq * .03, (Q @ e).normalized()
def poe(g, p, Q, R3=None, e=1.): g.matrix_world = Matrix.Translation(p) @ (Q @ (R3 or Matrix.Identity(3))).to_4x4() @ Matrix.Scale(e, 4)
def eixado(g, p, d, Q, fio=(0, -1, 0)):
    y = -(Q @ v3(*fio)); y = (y - d * y.dot(d)).normalized(); g.matrix_world = Matrix.Translation(p) @ Matrix((y.cross(d), y, d)).transposed().to_4x4()
def osso_m(n): return C.arm.matrix_world @ C.arm.pose.bones[n].matrix


def pose(M, Q, jogo, k, n):
    ob = jogo == "mine"; E.eixo_x = Q @ V((1, 0, 0)); u = [0, .35, .75, 1, .85, .25, 0, 0][k % 8] if n == 8 else 0      # u: ferramenta no alto (1) ou no chão (0)
    if ob: curva({"golpe": 30 - 32 * u, "mexe": 9, "colhe": 14, "escova": 10, "malha": 13 - 9 * u, "pesca": 3, "anuncia": 5}.get(E.obra, 0))
    an = jogo == "walk"; f = TAU * k / n; s, c = math.sin(f), math.cos(f); bal = .010 * abs(c) if an else .005 * s; sw = .05 * s if an else 0; g = E.grupos
    for tipo, i in E.poses:
        if ob and tipo == "ombro" and E.obra == "golpe":        # as duas mãos no cabo, do alto da cabeça até o chão
            m_ = lambda a, b: a + (b - a) * u; o_ = V((m_(.13, .10), m_(-.36, -.20), m_(-.30, .10))); d_ = V((m_(.05, .0), m_(-.78, .66), m_(-.62, .75))).normalized()
            p, d = segura(M, Q, "r", tuple(o_), tuple(d_), (-.8, .4, -.5)); eixado(g[i], p, d, Q, tuple(V((0, -.5, -.85)) * (1 - u) + V((0, -.89, .45)) * u)); segura(M, Q, "l", tuple(o_ + V((-.36, 0, 0)) - d_ * .24), tuple(d_), (.8, .4, -.5)); continue
        if ob and tipo == "ergue" and E.obra == "mexe": p, d = segura(M, Q, "r", (.13 + .07 * c, -.33 + .06 * s, -.13), (.05 - .16 * c, -.12 - .10 * s, 1 if E.pe else -1)); eixado(g[i], p, d, Q); continue
        if ob and tipo == "ergue" and E.obra == "pesca":        # as duas mãos no caniço, com puxões curtos
            q_ = .5 - .5 * c; d_ = V((.04, -.92 + .22 * q_, .40 + .30 * q_)).normalized(); o_ = V((.07, -.27, -.30 + .05 * q_)); p, d = segura(M, Q, "r", tuple(o_), tuple(d_), (-.8, .4, -.5)); eixado(g[i], p, d, Q, (0, -.4, -.9)); segura(M, Q, "l", tuple(o_ + V((-.18, 0, 0)) + d_ * .17), tuple(d_), (.8, .4, -.5)); continue
        if ob and tipo == "martelo" and E.obra == "malha":      # martelada curta na altura da bigorna
            m_ = lambda a, b: a + (b - a) * u; d_ = V((m_(.10, -.05), m_(-.95, -.25), m_(-.28, .95))).normalized(); p, d = segura(M, Q, "r", (m_(.02, -.08), m_(-.38, -.24), m_(-.30, .08)), tuple(d_), (-.8, .4, -.5)); eixado(g[i], p, d, Q, tuple(V((0, -.28, -.95)) * (1 - u) + V((0, -.95, .28)) * u)); continue
        if ob and tipo == "ergue" and E.obra == "escova": p, d = segura(M, Q, "r", (.08, -.40, -.08 + .17 * c), (.1, .1, 1), (-.7, .4, -.5)); eixado(g[i], p, d, Q); continue
        if ob and tipo == "ergue" and E.obra == "colhe": q_ = .5 - .5 * c; p, d = segura(M, Q, "r", (.05 + .10 * q_, -.42 + .20 * q_, .16 - .40 * q_), (0, -.2, 1), (-.7, .4, -.5)); eixado(g[i], p, d, Q); continue
        if tipo == "frente": p = frente(M, Q, 0, bal=bal, **E.kw); poe(g[i], p + Q @ v3(0, -.075, .032), Q)
        elif tipo == "ombro":            # cabo apoiado no ombro direito
            p, d = segura(M, Q, "r", (.02, -.17 , -.17 + bal), (-.16, .62, .78), (-.6, .5, -.8)); eixado(g[i], p, d, Q, (0, .78, -.62) if E.fio_cima else (0, -.7, .6))
        elif tipo == "cajado": p, d = segura(M, Q, "r", (-.06, -.24 - sw, -.26 + bal), (-.10, -.12 - sw, 1)); eixado(g[i], p, d, Q)
        elif tipo == "bengala": p, d = segura(M, Q, "r", (-.05, -.17 - sw, -.44 + bal), (-.06, -.05 - sw * 1.4, 1)); eixado(g[i], p, d, Q)
        elif tipo == "martelo": p, d = segura(M, Q, "r", (-.06, -.20 - sw, -.38 + bal), (.05, -.72, .55)); eixado(g[i], p, d, Q)
        elif tipo == "ergue": p, d = segura(M, Q, "r", (-.02, -.30 - sw * .5, -.20 + bal), (0, -.10, 1)); eixado(g[i], p, d, Q)
        elif tipo == "ergue_l": p, d = segura(M, Q, "l", (.02, -.30 + sw * .5, -.22 + bal), (0, -.10, 1)); eixado(g[i], p, d, Q)
        elif tipo == "livro": W, dq, pq = M.braco("l", Q, v3(-.02, -.30, -.25 + bal), v3(.35, .75, -.5), v3(-.25, -.95, .10), v3(0, .1, 1)); M.dedos("l", ABERTA, (0, 8, 8)); poe(g[i], W + dq * .085 + Q @ v3(0, 0, .030), Q, Matrix.Rotation(rad(24), 3, "X"))
        elif tipo == "escreve": p, d = segura(M, Q, "r", (.07 + (.012 * math.sin(f * 3) if not an else 0), -.32, -.20 + bal), (-.3, .1, 1)); eixado(g[i], p, d, Q)
        elif tipo == "quadril":          # cesto apoiado no quadril esquerdo, com o braço em volta
            q = osso_m(P).translation; W, dq, pq = M.braco("l", Q, v3(.13, -.17, -.40 + bal), v3(.8, .55, .1), v3(-.3, -.8, -.45), v3(-.9, .1, .3)); M.dedos("l", (30, 40, 30), (0, 10, 10)); poe(g[i], q + Q @ v3(.26, -.05, .015 + bal), Q, Matrix.Rotation(rad(80), 3, "Z"))
        elif tipo == "debaixo":          # rolo debaixo do braço esquerdo
            W, dq, pq = M.braco("l", Q, v3(.03, -.20, -.30 + bal), v3(.7, .7, -.2), v3(-.3, -.95, .0), v3(-.4, 0, .9)); M.dedos("l", (30, 40, 30), (0, 10, 10)); poe(g[i], W + Q @ v3(.045, .07, .075), Q, Matrix.Rotation(rad(74), 3, "Z") @ Matrix.Rotation(rad(-10), 3, "Y"))
        elif tipo == "carga":            # caixote ou saco no ombro direito, com a mão por baixo e na frente
            o = osso_m("upperarm_r").translation; W, dq, pq = M.braco("r", Q, v3(-.10, -.17, .10 + bal), v3(-.9, -.1, -.6), v3(.5, .35, .8), v3(.55, .7, .3)); M.dedos("r", (20, 28, 20), (0, 8, 8)); poe(g[i], o + Q @ v3(*E.carga), Q, E.giro)
        elif tipo == "baldes": [poe(g[i + j], (C.arm.matrix_world @ C.arm.pose.bones["middle_01_" + x].head), Q) for j, x in enumerate("lr")]; [M.dedos(x, FECHADA, (14, 30, 30)) for x in "lr"]
        elif tipo == "alaude": o = osso_m(S2).translation; p = o + Q @ v3(-.03, -.225, -.02); R3 = Matrix.Rotation(rad(-22), 3, "Y"); poe(g[i], p, Q, R3); M.braco("r", Q, v3(.13, -.25, -.33 + (.02 * math.sin(f * 2))), v3(-.8, .5, -.2), v3(.75, -.35, .1), v3(0, .95, -.1)); M.dedos("r", (20, 30, 20), (5, 10, 10)); M.braco("l", Q, v3(.10, -.27, -.15), v3(.7, .3, -.6), v3(-.3, -.4, .8), v3(-.5, .7, .3)); M.dedos("l", (40, 50, 40), (5, 10, 10))
        elif tipo == "cintura": M.braco("l", Q, v3(.055, -.05, -.40), v3(1, .35, .1), v3(-.7, -.6, -.35), v3(-.75, .5, .1)); M.dedos("l", (25, 35, 30), (0, 8, 8))
        elif tipo == "fecha": [M.dedos(x, (45, 60, 45), (10, 24, 24)) for x in "lr"]
    bpy.context.view_layer.update()


def olha(Q, g):
    """rosto erguido"""
    for n, q in (("neck_01", g * .4), (H, g * .6)): pb = C.arm.pose.bones[n]; c = pb.head.copy(); pb.matrix = Matrix.Translation(c) @ Matrix.Rotation(rad(-q), 4, Q @ V((1, 0, 0))) @ Matrix.Translation(-c) @ pb.matrix; bpy.context.view_layer.update()


def postura(k):
    """pernas menos abertas que as do herói: volta parte do caminho para a pose em pé"""
    z0 = min(osso_m("foot_" + s).translation.z for s in "lr")
    for n in ("thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"): pb = C.arm.pose.bones[n]; q = pb.matrix_basis.to_quaternion(); pb.matrix_basis = Quaternion().slerp(q, 1 - k).to_matrix().to_4x4()
    bpy.context.view_layer.update(); d = z0 - min(osso_m("foot_" + s).translation.z for s in "lr"); pb = C.arm.pose.bones["pelvis"]; pb.matrix = Matrix.Translation((0, 0, d)) @ pb.matrix; bpy.context.view_layer.update()


exec(open(os.path.join(AQUI, "moradores_lista.py"), encoding="utf8").read())


# ------------------------------------------------------------------ foto
def fazer(nome):
    sexo, f = GENTE[nome]; bpy.ops.wm.read_factory_settings(use_empty=True); B._M.clear(); B.TOR[:] = TOR0; C.lista = []; C.n = 1; C.t = 0; C.enf = []; C.R = random.Random(3)
    R = rig.carregar("Superhero_" + ("Female" if sexo == "F" else "Male")); C.arm, C.body = R.arm, R.body; B.C = C; sc = bpy.context.scene; E.barriga = 0.; E.grupos = []; E.poses = []; E.kw = {}; E.lac = sexo == "F"; E.bvh = None; E.calca = None; E.dz = .043 if sexo == "F" else 0.; E.corta_perna = 0; E.corta_tronco = None; E.sobr = "#2a1a10"; E.fio_cima = False; E.obra = None; E.pe = False; E.carga = (-.02, .02, .06); E.giro = None
    R.pivot.rotation_euler = (0, 0, 0); C.arm.data.pose_position = "REST"; bpy.context.view_layer.update(); f(); 
    if E.dz:        # a cabeça e os ombros dela ficam mais baixos que os do molde
        for o in C.lista:
            if o.parent_type == "BONE" and o.parent_bone in (H, S3) and "fixo" not in o: o.matrix_world = Matrix.Translation((0, .003, -E.dz)) @ o.matrix_world
        bpy.context.view_layer.update()
    if E.corta_tronco:      # a pele que a camisa cobre sai, para não furar o pano
        za, zb, xl = E.corta_tronco; bm = bmesh.new(); bm.from_mesh(C.body.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if za < v.co.z < zb and abs(v.co.x) < xl], context="VERTS"); bm.to_mesh(C.body.data); bm.free()
    if E.corta_perna:
        bm = bmesh.new(); bm.from_mesh(C.body.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if E.corta_perna < v.co.z < .93 and abs(v.co.x) < .25], context="VERTS"); bm.to_mesh(C.body.data); bm.free()
    C.arm.data.pose_position = "POSE"; bpy.context.view_layer.update(); M = maos.Maos(R, [], "base", False)
    sc.render.engine = "CYCLES"; c = sc.cycles; c.device = "CPU"; c.samples = int(os.environ.get("AMO", 20)); c.use_denoising = True; c.denoiser = "OPENIMAGEDENOISE"; c.max_bounces = 4; sc.render.use_persistent_data = True; sc.render.film_transparent = True; sc.render.threads_mode = "FIXED"; sc.render.threads = int(os.environ.get("NUCLEOS", 10))
    T = int(os.environ.get("TAM", 512)); sc.render.resolution_x = sc.render.resolution_y = T; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.view_settings.view_transform = "Filmic"; sc.view_settings.look = "None"
    cd = bpy.data.cameras.new("cam"); cd.type = "ORTHO"; cd.ortho_scale = 2.6; cam = bpy.data.objects.new("cam", cd); sc.collection.objects.link(cam); el = rad(30); cam.location = (0, -10 * math.cos(el), 10 * math.sin(el) + .85); cam.rotation_euler = (rad(90) - el, 0, 0); sc.camera = cam
    for en, cor, gi, ta in ((4.5, (1, .86, .68), (50, 0, -55), 6), (3., (.55, .65, 1), (60, 0, 150), 4), (.6, (.7, .6, .55), (70, 0, 40), 30)): ld = bpy.data.lights.new("sol", "SUN"); ld.energy = en; ld.color = cor; ld.angle = rad(ta); lo = bpy.data.objects.new("sol", ld); lo.rotation_euler = [rad(a) for a in gi]; sc.collection.objects.link(lo)
    w = bpy.data.worlds.new("w"); w.use_nodes = True; next(x for x in w.node_tree.nodes if x.type == "BACKGROUND").inputs[1].default_value = .18; sc.world = w
    pasta = os.path.join(OUT, nome); os.makedirs(pasta, exist_ok=True); fila = [("idle", "Idle_Loop", 6), ("walk", "Walk_Loop", 8)] if MODO == "jogo" else [("idle", "Idle_Loop", 8)]
    if E.obra and MODO == "jogo": fila.append(("mine", "Idle_Loop", 8))
    if E.obra and MODO == "previa": fila = [("idle", "Idle_Loop", 8), ("mine", "Idle_Loop", 8)]
    for jogo, an, n in fila:
        fim = R.animacao(an)
        for di, d in enumerate(("E", "SE", "S", "SW", "W", "NW", "N", "NE")):
            if MODO == "previa" and d not in ("SE", "S", "NW"): continue
            a = di * math.pi / 4; R.pivot.rotation_euler = (0, 0, math.atan2(-math.sin(a) * 2, math.cos(a)) + math.pi / 2)
            for k in (range(n) if MODO == "jogo" else (0, 3) if jogo == "mine" else (0,)):
                arq = os.path.join(pasta, "%s_%s_%02d.png" % (jogo, d, k))
                if MODO == "jogo" and os.path.exists(arq): continue
                R.quadro(1 + round(k * (fim - 1) / n)); jogo != "walk" and postura(.62 if sexo == "F" else .45); olha(Matrix.Rotation(R.pivot.rotation_euler.z, 3, "Z"), 15); pose(M, Matrix.Rotation(R.pivot.rotation_euler.z, 3, "Z"), jogo, k, n); sc.render.filepath = arq; bpy.ops.render.render(write_still=True)
    print("MORADOR", nome, "pronto", flush=True)


import traceback
for nome in (list(GENTE) if QUAIS == "todos" else QUAIS.split(",")):
    try: fazer(nome)
    except Exception: traceback.print_exc(); print("MORADOR", nome, "ERRO", flush=True)
print("PRONTO")
