"""Árvores, arbustos, samambaias e flores em 3D: galho por galho, folha por folha. Usado por cenario.py (mesma câmera, mesma saída)."""
import base as Bs
from base import *
from base import _no
import __main__ as Cz
GX = (np.array([[-.5, 0], [0, -.5], [.5, 0], [0, .5]]))


def mat_casca(musgo=0.):
    mt = bpy.data.materials.new("casca"); mt.use_nodes = True; nt = mt.node_tree; L = nt.links.new; p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); p.inputs["Roughness"].default_value = .95; p.inputs["Specular IOR Level"].default_value = .15
    cor = _no(nt, "ShaderNodeAttribute", attribute_name="cor"); loc = _no(nt, "ShaderNodeAttribute", attribute_name="loc"); mp = _no(nt, "ShaderNodeMapping"); L(loc.outputs["Vector"], mp.inputs[0]); mp.inputs["Scale"].default_value = (1.4, 9, 9)
    n = _no(nt, "ShaderNodeTexNoise"); L(mp.outputs[0], n.inputs["Vector"]); n.inputs["Scale"].default_value = 2.; n.inputs["Detail"].default_value = 8; n.inputs["Roughness"].default_value = .68; r = _no(nt, "ShaderNodeMapRange"); L(n.outputs[0], r.inputs[0]); r.inputs[1].default_value = .33; r.inputs[2].default_value = .66; r.inputs[3].default_value = .28; r.inputs[4].default_value = 1.75
    s = _no(nt, "ShaderNodeVectorMath", operation="SCALE"); L(cor.outputs["Color"], s.inputs[0]); L(r.outputs[0], s.inputs["Scale"]); fim = s.outputs[0]
    if musgo:
        g = _no(nt, "ShaderNodeNewGeometry"); n2 = _no(nt, "ShaderNodeTexNoise"); L(g.outputs["Position"], n2.inputs["Vector"]); n2.inputs["Scale"].default_value = 3.; n2.inputs["Detail"].default_value = 6; r2 = _no(nt, "ShaderNodeMapRange"); L(n2.outputs[0], r2.inputs[0]); r2.inputs[1].default_value = .62 - musgo * .3; r2.inputs[2].default_value = .72 - musgo * .3
        mx = _no(nt, "ShaderNodeMix", data_type="RGBA"); L(r2.outputs[0], mx.inputs[0]); L(fim, mx.inputs[6]); mx.inputs[7].default_value = (.07, .13, .03, 1); fim = mx.outputs[2]
    L(fim, p.inputs["Base Color"]); b = _no(nt, "ShaderNodeBump"); b.inputs["Strength"].default_value = .9; b.inputs["Distance"].default_value = .05; L(n.outputs[0], b.inputs["Height"]); L(b.outputs[0], p.inputs["Normal"]); return mt


def mat_folha(trans=.45, brilho=.35):
    mt = bpy.data.materials.new("folha"); mt.use_nodes = True; nt = mt.node_tree; L = nt.links.new; p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); sai = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"); p.inputs["Roughness"].default_value = .55; p.inputs["Specular IOR Level"].default_value = brilho
    c = _no(nt, "ShaderNodeAttribute", attribute_name="cor"); L(c.outputs["Color"], p.inputs["Base Color"]); t = _no(nt, "ShaderNodeBsdfTranslucent"); v = _no(nt, "ShaderNodeVectorMath", operation="MULTIPLY"); L(c.outputs["Color"], v.inputs[0]); v.inputs[1].default_value = (1.5, 1.6, .7); L(v.outputs[0], t.inputs[0])
    m_ = _no(nt, "ShaderNodeMixShader"); m_.inputs[0].default_value = trans; L(p.outputs[0], m_.inputs[1]); L(t.outputs[0], m_.inputs[2]); L(m_.outputs[0], sai.inputs[0]); return mt


class Planta:
    def __init__(s, sem): Cz.semente(sem); s.rng = np.random.default_rng(sem); s.v, s.f, s.c, s.l, s.n = [], [], [], [], 0; s.pontas = []; s.fp, s.fd, s.fu, s.fw, s.fh, s.fc = [], [], [], [], [], []

    def tubo(s, P, r, cor, S=9, rug=0.):
        P = np.array([tuple(p) for p in P], float); k = len(P); r = np.asarray(r, float); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9; q = np.cross(d, [.31, .95, .1]); q /= np.linalg.norm(q, axis=1)[:, None] + 1e-9; w = np.cross(d, q); a = np.arange(S) * math.tau / S; comp = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); de = R.uniform(0, 40)
        rr = r[:, None] * (1 + (rug * np.sin(a * 3 + de)[None] + rug * .6 * np.sin(a * 5 + de * 2 + comp[:, None] * 1.3) if rug else 0) * np.ones((k, S))); vs = P[:, None] + q[:, None] * (np.cos(a)[None] * rr)[..., None] + w[:, None] * (np.sin(a)[None] * rr)[..., None]; i, j = np.meshgrid(np.arange(k - 1), np.arange(S), indexing="ij"); j2 = (j + 1) % S; b = s.n
        s.f.append(np.stack([b + i * S + j, b + i * S + j2, b + (i + 1) * S + j2, b + (i + 1) * S + j], -1).reshape(-1, 4)); s.v.append(vs.reshape(-1, 3)); s.c.append(np.tile(np.array(tom(cor, .08)), (k * S, 1))); s.l.append(np.stack([np.repeat(comp + de, S), np.tile(np.cos(a), k) * np.repeat(np.maximum(r, .03), S) * 2.2, np.tile(np.sin(a), k) * np.repeat(np.maximum(r, .03), S) * 2.2 + de], 1)); s.n += k * S

    def ramo(s, p, d, comp, r0, niv, cfg):
        """cfg: níveis, filhos por nível, abertura, puxa (para cima), torce, encolhe"""
        k = max(4, int(comp / .22)); P = [V(p)]; d = V(d).normalized(); passo = comp / k; tor = cfg["torce"][min(niv, len(cfg["torce"]) - 1)]
        for i in range(k): d = (d + V((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, .7))) * tor + Z * cfg["puxa"][min(niv, len(cfg["puxa"]) - 1)]).normalized(); P.append(P[-1] + d * passo)
        fim = .30 if niv < cfg["niveis"] else .25; rs = [r0 * (1 - (1 - fim) * (i / k) ** .9) for i in range(k + 1)]; s.tubo(P, rs, cfg["casca"], 12 if niv == 0 else 7 if niv == 1 else 5, .10 if niv == 0 else 0)
        if niv >= cfg["niveis"]: s.pontas += [(P[i], (P[i] - P[i - 1]).normalized(), i / k) for i in range(max(1, k // 3), k + 1)]; return P
        n = cfg["filhos"][niv]; t0 = cfg["comeca"][min(niv, len(cfg["comeca"]) - 1)]; g0 = R.uniform(0, 6.3)
        for q in range(n):
            t = t0 + (1 - t0) * (q + R.uniform(.2, .8)) / n; i = min(k - 1, int(t * k)); dd = (P[i + 1] - P[i]).normalized(); u = dd.cross(V((.3, .9, .2))).normalized(); w = dd.cross(u); a = g0 + q * 2.4 + R.uniform(-.4, .4); ab = cfg["abre"] * R.uniform(.75, 1.25)
            s.ramo(P[i] + (P[i + 1] - P[i]) * R.random(), dd * math.cos(ab) + (u * math.cos(a) + w * math.sin(a)) * math.sin(ab), comp * cfg["encolhe"] * R.uniform(.7, 1.2) * (1.15 - .5 * t), rs[i] * R.uniform(.5, .68), niv + 1, cfg)
        if niv: s.pontas.append((P[-1], d, 1.))
        return P

    def folhas(s, P, D, larg, comp, cor, U=None):
        """P, D (direção da folha) arrays n x 3; cor n x 3"""
        n = len(P); D = D / (np.linalg.norm(D, axis=1)[:, None] + 1e-9); U = s.rng.normal(size=(n, 3)) if U is None else U; W = np.cross(D, U); W /= np.linalg.norm(W, axis=1)[:, None] + 1e-9; s.fp.append(P); s.fd.append(D); s.fu.append(W); s.fw.append(np.broadcast_to(larg, n)); s.fh.append(np.broadcast_to(comp, n)); s.fc.append(cor)

    def tons(s, n, cores, var=.22): C = np.array(cores)[s.rng.integers(0, len(cores), n)]; return C * (1 + s.rng.uniform(-var, var, (n, 1))) * (1 + s.rng.uniform(-.08, .08, (n, 3)))

    def copa(s, por, sig, larg, comp, cores, cai=0., centro=None, escuro=.40, piso=0.):
        Q = [q for q in s.pontas if q[2] > .72 and q[0].z > piso]; T_ = np.array([tuple(p) for p, d, t in Q]); D = np.array([tuple(d) for p, d, t in Q]); n = len(T_) * por; i = np.repeat(np.arange(len(T_)), por); de = s.rng.normal(size=(n, 3)); de /= np.linalg.norm(de, axis=1)[:, None]; de *= (sig * 1.75 * s.rng.uniform(0, 1, n) ** .45)[:, None] * [1.15, 1.15, .72]; P = T_[i] + de; dr = D[i] * .6 + s.rng.normal(size=(n, 3)) * .75 + de / max(sig, 1e-3) * .35; dr[:, 2] += .1 - cai; c = s.tons(n, cores)
        # miolo mais escuro, de fora e de cima mais claro
        m0 = T_.mean(0) if centro is None else np.array(centro); e = (T_.max(0) - T_.min(0)) / 2 + .2; q = np.linalg.norm((P - m0) / e, axis=1); c *= np.clip(1 - escuro + escuro * 1.5 * q + .12 * (P[:, 2] - m0[2]) / e[2], .30, 1.5)[:, None] * (1 + .62 * np.clip(de[:, 2] / sig, -1.1, 1.1))[:, None] * (.88 + .24 * s.rng.random(len(T_)))[i][:, None]; s.folhas(P, dr, larg * s.rng.uniform(.7, 1.3, n), comp * s.rng.uniform(.7, 1.3, n), c)

    def raizes(s, r, n, casca, comp=.9):
        for i in range(n):
            a = i * math.tau / n + R.uniform(-.3, .3); L_ = comp * R.uniform(.6, 1.1); P = [(math.cos(a) * r * .35, math.sin(a) * r * .35, r * 1.7)] + [(math.cos(a + .25 * t * R.uniform(-1, 1)) * (r * .5 + L_ * t), math.sin(a) * (r * .5 + L_ * t), max(-.03, r * 1.0 * (1 - t) ** 2.2 - .02)) for t in (.15, .35, .6, .85, 1.)]; s.tubo(P, [r * .55, r * .5, r * .38, r * .27, r * .15, r * .05], casca, 7)

    def chao(s, n, raio, cores, tam=.10):
        a, q = s.rng.uniform(0, math.tau, n), raio * np.sqrt(s.rng.uniform(0, 1, n)); P = np.stack([np.cos(a) * q, np.sin(a) * q, np.full(n, .02)], 1); D = np.stack([np.cos(a * 7), np.sin(a * 7), s.rng.uniform(.0, .3, n)], 1); U = np.tile([0, 0, 1.], (n, 1)) + s.rng.normal(size=(n, 3)) * .25; s.folhas(P, D, tam * .8, tam, s.tons(n, cores), U)

    def fecha(s, centro, casca=None, folha=None):
        ce = np.array([centro, centro, 0.])
        if s.v: Cz.objeto("lenha", np.concatenate(s.v) + ce, np.concatenate(s.f), casca or mat_casca(), np.concatenate(s.c), True, np.concatenate(s.l))
        if s.fp:
            P, D, W, w, h, c = [np.concatenate(q) for q in (s.fp, s.fd, s.fu, s.fw, s.fh, s.fc)]; n = len(P); w = w[:, None]; h = h[:, None]; nn = np.cross(D, W)
            vs = np.stack([P, P + D * h * .45 - W * w * .5 + nn * h * .07, P + D * h - nn * h * .10, P + D * h * .45 + W * w * .5 + nn * h * .07], 1).reshape(-1, 3); vs[:, 2] = np.maximum(vs[:, 2], .0); b = np.arange(n)[:, None] * 4; Cz.objeto("folhas", vs + ce, np.concatenate([b + [0, 1, 2], b + [0, 2, 3]]), folha or mat_folha(), np.repeat(np.clip(c * CLARO, 0, 1), 4, 0), False)


CLARO = 1.32
L0 = 2.      # lado (tiles) da área fotografada em volta do pé
def fim(s, alto, r, larg=None, **k): s.fecha(L0 / T / 2, **k); return (L0, L0), alto, [(L0 / 2 + math.cos(i * math.tau / 8) * r * T, L0 / 2 + math.sin(i * math.tau / 8) * r * T) for i in range(8)], larg


VERDES = [(.085, .17, .028), (.11, .20, .035), (.065, .14, .03), (.14, .22, .04)]; ESCUROS = [(.030, .085, .030), (.040, .10, .038), (.025, .07, .034), (.055, .115, .035)]; OUTONO = [[(.52, .17, .025), (.62, .26, .03), (.42, .10, .02), (.68, .36, .05)], [(.45, .055, .025), (.56, .10, .03), (.36, .035, .02), (.60, .20, .035)]]
CASCA = (.115, .082, .055)


def frondosa(k, cores, alt=3.0, larga=1.0, grossa=.26, casca=CASCA, musgo=0., por=95, sig=.24, chao=None, tam=(.062, .098), abre=1.0):
    s = Planta(k); cf = dict(niveis=3, filhos=[7, 5, 4], abre=abre, puxa=[.05, .055, .03, 0], torce=[.09, .15, .2, .2], comeca=[.48, .4, .35], encolhe=.66 * larga, casca=casca)
    s.ramo((0, 0, -.05), (R.uniform(-.08, .08), R.uniform(-.08, .08), 1), alt, grossa, 0, cf); s.raizes(grossa * 1.05, 6, casca, grossa * 2.1); s.copa(por, sig, tam[0], tam[1], cores, piso=alt * .64)
    if chao: s.chao(chao[0], 1.25, chao[1])
    return fim(s, alt * 2.1, grossa + .08, 3.6, casca=mat_casca(musgo))


def morta(k, casca=(.085, .072, .062)):
    s = Planta(k); cf = dict(niveis=3, filhos=[6, 4, 3], abre=.95, puxa=[.02, .06, .03, -.02], torce=[.20, .26, .28, .3], comeca=[.38, .35, .3], encolhe=.60, casca=casca); s.ramo((0, 0, -.05), (R.uniform(-.2, .2), R.uniform(-.2, .2), 1), 2.9, .27, 0, cf); s.raizes(.27, 6, casca, .72); return fim(s, 5.4, .33, 3.)


def pinheiro(k, neve=False, alt=6.4):
    s = Planta(k); casca = (.085, .058, .042); P = [(R.gauss(0, .015) * i, R.gauss(0, .015) * i, alt * i / 12) for i in range(13)]; s.tubo(P, [.20 * (1 - i / 12.6) + .012 for i in range(13)], casca, 10, .08); s.raizes(.20, 5, casca, .5); cores = [(.028, .082, .034), (.038, .10, .036), (.022, .068, .036), (.05, .115, .035)]; z = alt * .17; rz = s.rng
    while z < alt * .985:
        f = 1 - z / alt; comp = (1.95 * f ** .95 + .06) * R.uniform(.88, 1.08); nb = 8 if f > .25 else 6; g = R.uniform(0, 6)
        for i in range(nb):
            a = g + i * math.tau / nb + R.uniform(-.2, .2); c = comp * R.uniform(.8, 1.12); m_ = 9; u = np.linspace(0, 1, m_); pts = np.stack([np.cos(a) * u * c, np.sin(a) * u * c, z + c * (.10 * u - (.46 - .40 * (1 - f)) * u ** 1.6 + .20 * u ** 4)], 1); s.tubo(pts, .028 * (1 - .8 * u) * (.5 + f), casca, 5)
            n = int(170 * c); t = rz.uniform(.10, 1, n) ** .85; p = np.stack([np.interp(t, u, pts[:, j]) for j in range(3)], 1); d0 = np.array([math.cos(a), math.sin(a), -.25]); la = np.array([-math.sin(a), math.cos(a), 0]); sg = rz.choice([-1, 1], n)[:, None]; abr = (.30 * (1 - t) + .10)[:, None] * c
            q = rz.uniform(0, 1, (n, 1)); p = p + la * sg * abr * q * 1.0 - np.array([0, 0, 1.]) * abr * q * .35 + d0 * abr * q * .5; dr = d0 * .7 + la * sg * .8 + rz.normal(size=(n, 3)) * .28; dr[:, 2] -= .12; cor = s.tons(n, cores) * (.45 + 1.15 * t[:, None]); al = rz.uniform(.13, .22, n)
            if neve: b = rz.random(n) < .60; cor[b] = np.array([.84, .90, .98]) * rz.uniform(.85, 1.05, (b.sum(), 1)); p[b, 2] += .035
            s.folhas(p, dr, .052 if not neve else .06, al, cor, np.tile([0, 0, 1.], (n, 1)) + rz.normal(size=(n, 3)) * .5)
        z += alt * (.030 + .046 * f)
    return fim(s, alt + .3, .27, 2.4, folha=mat_folha(.15, .2))


def selva(k):
    s = Planta(k); casca = (.13, .10, .07); cf = dict(niveis=3, filhos=[8, 6, 4], abre=1.12, puxa=[.04, .02, .02, 0], torce=[.07, .12, .16, .2], comeca=[.62, .35, .25], encolhe=.52, casca=casca); s.ramo((0, 0, -.05), (.05, -.04, 1), 4.4, .30, 0, cf); s.raizes(.40, 7, casca, .8); s.copa(80, .26, .075, .125, [(.05, .15, .03), (.07, .19, .035), (.04, .12, .035), (.11, .22, .03)], piso=2.6)
    for i in range(16):                                               # cipós pendurados
        p = V(R.choice(s.pontas)[0]); L_ = R.uniform(.9, 2.6); L_ = min(L_, p.z - .4); q = [p + V((math.sin(t * 2 + i) * .06, math.cos(t * 3 + i) * .06, -L_ * t)) for t in np.linspace(0, 1, 9)]; s.tubo(q, [.013] * 9, (.09, .11, .04), 4); n = int(L_ * 22); t = s.rng.uniform(0, 1, n); a = np.array([tuple(p)]) - np.stack([0 * t, 0 * t, L_ * t], 1); s.folhas(a, s.rng.normal(size=(n, 3)) + [0, 0, -.8], .07, .11, s.tons(n, [(.07, .18, .03), (.10, .22, .04)]))
    return fim(s, 7.6, .42, 3.4, casca=mat_casca(.55))


def palmeira(k):
    s = Planta(k); casca = (.16, .12, .08); n = 16; P = [(.75 * (i / n) ** 2, -.35 * (i / n) ** 2, 4.6 * i / n) for i in range(n + 1)]; s.tubo(P, [(.17 - .06 * i / n) * (1 + .10 * (i % 2)) + (.10 if i == 0 else 0) for i in range(n + 1)], casca, 10); topo = np.array(P[-1]); rz = s.rng
    for i in range(17):
        a = i * 2.4; el = 1.05 - 1.15 * i / 17; c = R.uniform(1.7, 2.15); u = np.linspace(0, 1, 14); r_ = c * (u * math.cos(el * .8)); z = c * (u * math.sin(el) - .72 * u ** 2.1); q = topo + np.stack([np.cos(a) * r_, np.sin(a) * r_, z], 1); s.tubo(q, .022 * (1 - .85 * u), (.12, .16, .04), 5); m_ = 80; t = np.repeat(np.linspace(.12, 1, m_), 2); p = np.stack([np.interp(t, u, q[:, j]) for j in range(3)], 1); d0 = np.stack([np.interp(t, u, np.gradient(q[:, j])) for j in range(3)], 1); d0 /= np.linalg.norm(d0, axis=1)[:, None]; la = np.array([-math.sin(a), math.cos(a), 0]); sg = np.tile([1., -1.], m_)[:, None]
        s.folhas(p, la * sg + d0 * .75 + np.array([0, 0, -.45]) + rz.normal(size=(len(t), 3)) * .08, .055, (.60 * np.sin(np.clip(t, .06, .97) * 3.1) ** .6 + .07), s.tons(len(t), [(.07, .17, .03), (.10, .21, .035), (.05, .13, .03)]) * (.75 + .5 * t[:, None]), np.tile([0, 0, 1.], (len(t), 1)))
    for i in range(6): a = i * 1.05; F_ = s.rng.normal(size=(60, 3)); F_ /= np.linalg.norm(F_, axis=1)[:, None]; s.folhas(topo + [math.cos(a) * .2, math.sin(a) * .2, -.16] + F_ * .09, F_, .09, .06, s.tons(60, [(.16, .09, .035)]))
    return fim(s, 6.2, .26, 2.8, folha=mat_folha(.3))


def samambaia(k):
    s = Planta(k); n = 20 + k % 5; rz = s.rng
    for i in range(n):
        a = i * 2.4; el = 1.35 - .95 * (i / n); c = R.uniform(.55, .85); u = np.linspace(0, 1, 12); q = np.stack([np.cos(a) * c * u * math.cos(el * .85), np.sin(a) * c * u * math.cos(el * .85), .03 + c * (u * math.sin(el) - .55 * u ** 2.3)], 1); s.tubo(q, .010 * (1 - .8 * u), (.10, .14, .03), 4); m_ = 34; t = np.repeat(np.linspace(.12, 1, m_), 2); p = np.stack([np.interp(t, u, q[:, j]) for j in range(3)], 1); la = np.array([-math.sin(a), math.cos(a), 0]); sg = np.tile([1., -1.], m_)[:, None]; d0 = np.array([math.cos(a), math.sin(a), 0])
        s.folhas(p, la * sg + d0 * .45 + rz.normal(size=(len(t), 3)) * .06, .045, .20 * np.sin(np.clip(t * .92 + .08, 0, .97) * 3.1) ** .8 + .02, s.tons(len(t), [(.08, .20, .035), (.11, .24, .04), (.06, .16, .03)]) * (.6 + .6 * t[:, None]), np.tile([0, 0, 1.], (len(t), 1)))
    return fim(s, 1.1, .1, .8, folha=mat_folha(.4))


def arbusto(k, cores=VERDES, flor=None):
    s = Planta(k); cf = dict(niveis=2, filhos=[5, 4], abre=.8, puxa=[.03, .04, .02], torce=[.14, .18, .2], comeca=[.2, .25], encolhe=.65, casca=CASCA)
    for i in range(7): a = i * .9; s.ramo((math.cos(a) * .12, math.sin(a) * .12, 0), (math.cos(a) * .75, math.sin(a) * .75, .9), .52, .028, 0, cf)
    s.copa(42, .13, .045, .072, cores)
    if flor:
        T_ = np.array([tuple(p) for p, d, t in s.pontas]); T_ = T_[s.rng.integers(0, len(T_), 34)] + s.rng.normal(size=(34, 3)) * .07; T_ += (T_ - T_.mean(0)) * [.22, .22, .30] + [0, 0, .10]
        for p in T_: petalas(s, p, .068, flor)
    return fim(s, 1.3, .3, 1.)


def petalas(s, p, r, cor, n=6):
    a = np.arange(n) * math.tau / n; D = np.stack([np.cos(a), np.sin(a), np.full(n, .45)], 1); s.folhas(np.tile(p, (n, 1)), D, r * .8, r, s.tons(n, [cor], .12), np.tile([0, 0, 1.], (n, 1))); s.folhas(np.tile(p, (3, 1)) + [0, 0, .008], np.array([[1, 0, .6], [-.5, .8, .6], [-.5, -.8, .6]]), r * .4, r * .35, s.tons(3, [(.75, .50, .06)], .1), np.tile([0, 0, 1.], (3, 1)))


def flores(k, cor):
    s = Planta(k); rz = s.rng; n = 420; a, q = rz.uniform(0, 6.3, n), .48 * np.sqrt(rz.uniform(0, 1, n)); P = np.stack([np.cos(a) * q, np.sin(a) * q, 0 * a], 1); s.folhas(P, np.stack([np.cos(a) * .35, np.sin(a) * .35, 1 + 0 * a], 1) + rz.normal(size=(n, 3)) * .22, .022, rz.uniform(.14, .32, n), s.tons(n, [(.10, .19, .035), (.13, .23, .045), (.075, .15, .03)]))
    for i in range(15):
        b, r_ = i * 2.4, .42 * math.sqrt((i + .5) / 15); h = R.uniform(.24, .42); p = np.array([math.cos(b) * r_, math.sin(b) * r_, 0]); t = p + [math.cos(b) * .06, math.sin(b) * .06, h]; s.tubo([p, (p + t) / 2, t], [.008, .007, .006], (.08, .17, .03), 4); petalas(s, t, R.uniform(.055, .08), cor if i % 5 else (.85, .82, .75), 7)
    return fim(s, .6, .1, .6, folha=mat_folha(.35))


NOMES = {"arvore": lambda: frondosa(11, VERDES), "arvore2": lambda: frondosa(25, VERDES, 3.3, .92, .28), "arvore3": lambda: frondosa(37, [(.12, .20, .03), (.16, .24, .04), (.09, .17, .03)], 2.8, 1.12, .24),
         "arvore_outono": lambda: frondosa(41, OUTONO[0], 3.0, chao=(260, OUTONO[0])), "arvore_outono2": lambda: frondosa(58, OUTONO[1], 3.1, .95, chao=(260, OUTONO[1])),
         "arvore_escura": lambda: frondosa(63, ESCUROS, 3.5, .95, .36, (.075, .058, .045), .5, 30), "arvore_escura2": lambda: frondosa(77, ESCUROS, 3.2, 1.08, .34, (.075, .058, .045), .5, 30),
         "arvore_morta": lambda: morta(81), "arvore_morta2": lambda: morta(97), "pinheiro": lambda: pinheiro(5), "pinheiro2": lambda: pinheiro(16, False, 5.6), "pinheiro_neve": lambda: pinheiro(6, True), "pinheiro_neve2": lambda: pinheiro(18, True, 5.6),
         "arvore_selva": lambda: selva(21), "arvore_selva2": lambda: palmeira(22), "samambaia": lambda: samambaia(1), "samambaia2": lambda: samambaia(13), "arbusto": lambda: arbusto(4), "arbusto2": lambda: arbusto(9, ESCUROS + VERDES[:1], (.62, .10, .16)),
         "flores": lambda: flores(1, (.70, .08, .10)), "flores2": lambda: flores(2, (.30, .16, .72)), "flores3": lambda: flores(3, (.85, .60, .08))}
