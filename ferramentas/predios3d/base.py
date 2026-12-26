"""Peças para montar prédios medievais em 3D no Blender: pedra assentada uma a uma, vigas, telhas, palha, janelas, placas.
Coordenadas do jogo, em metros: x para a direita-baixo da tela, y para a esquerda-baixo (a frente da casa), z para cima.
1 tile = 1/0,643 m. A câmera repete a do jogo (losango 128x64, 46 px por metro na vertical)."""
import bpy, math, random, json, os
import numpy as np
from mathutils import Vector as V, noise

T = 0.643
ZK = 46.0 / (128 / (math.sqrt(2) / T) * math.cos(math.radians(30)))   # o jogo é um pouco mais baixo que a câmera de verdade
R = random.Random(1)
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def m(t): return t / T
def mist(a, b, t): return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))
def tom(c, var=.12, frio=.04):
    k = 1 + R.uniform(-var, var); f = R.uniform(-frio, frio)
    return (max(0, c[0] * k * (1 + f)), max(0, c[1] * k), max(0, c[2] * k * (1 - f)))


# ------------------------------------------------------------------ malhas
_C = [(sx, sy, sz) for sx in (0, 1) for sy in (0, 1) for sz in (0, 1)]
_I = {(c, k): ci * 3 + k for ci, c in enumerate(_C) for k in range(3)}


def _topologia():
    F = []
    for k in range(3):                                        # 6 faces
        a, b = [j for j in range(3) if j != k]
        for s in (0, 1):
            q = []
            for (p, r) in ((0, 0), (1, 0), (1, 1), (0, 1)):
                c = [0, 0, 0]; c[k] = s; c[a] = p; c[b] = r; q.append(_I[tuple(c), k])
            F.append(q)
    for k in range(3):                                        # 12 arestas
        a, b = [j for j in range(3) if j != k]
        for p in (0, 1):
            for r in (0, 1):
                c0 = [0, 0, 0]; c0[a] = p; c0[b] = r; c1 = list(c0); c1[k] = 1
                F.append([_I[tuple(c0), a], _I[tuple(c1), a], _I[tuple(c1), b], _I[tuple(c0), b]])
    for c in _C: F.append([_I[c, 0], _I[c, 1], _I[c, 2]])      # 8 cantos
    P = np.array([V(c) for c in _C for k in range(3)])
    O = []
    for f in F:                                               # todas viradas para fora
        q = [np.array([(.5 if i % 3 == j else .4) * (1 if _C[i // 3][j] else -1) for j in range(3)]) for i in f]
        n = np.cross(q[1] - q[0], q[2] - q[0]); O.append(f if np.dot(n, sum(q)) > 0 else f[::-1])
    return O


_F = _topologia()


class Malha:
    todas = []

    def __init__(s, nome, mat, liso=False):
        s.n, s.mat, s.liso = nome, mat, liso; s.v, s.f, s.c, s.u = [], [], [], []; Malha.todas.append(s)

    def _poe(s, vs, fs, cor, us):
        b = len(s.v); s.v += vs; s.f += [[b + i for i in f] for f in fs]; s.c += [cor] * len(vs) if isinstance(cor, tuple) else cor; s.u += us

    def bloco(s, o, a, b, c, cor, ch=.015, torto=0.):
        """Bloco de quinas chanfradas: canto o e as três arestas a, b, c."""
        o, E = V(o), [V(a), V(b), V(c)]; L = [max(e.length, 1e-5) for e in E]; ordem = sorted(range(3), key=lambda i: -L[i])
        ds = V((R.uniform(0, 50), R.uniform(0, 50), R.uniform(0, 50))); vs, us = [], []
        jt = [[1 + 0 * k for k in range(3)] for _ in _C] if not torto else None
        for ci, cc in enumerate(_C):
            dj = V((R.uniform(-torto, torto), R.uniform(-torto, torto), R.uniform(-torto, torto))) if torto else None
            for k in range(3):
                p = o.copy(); q = [0, 0, 0]
                for j in range(3):
                    i = min(ch, L[j] * .45) / L[j] if j != k else 0.
                    t = (1 - i) if cc[j] else i; p += E[j] * t; q[j] = t * L[j]
                vs.append(p + dj if torto else p); us.append((q[ordem[0]] + ds.x, q[ordem[1]] + ds.y, q[ordem[2]] + ds.z))
        inv = E[0].cross(E[1]).dot(E[2]) < 0
        s._poe(vs, [f[::-1] for f in _F] if inv else _F, cor, us)

    def caixa(s, x, y, z, w, d, h, cor, ch=.015, torto=0.): s.bloco((x, y, z), (w, 0, 0), (0, d, 0), (0, 0, h), cor, ch, torto)

    def viga(s, a, b, l, e, cor, para=Z, ch=.02):
        """Viga de a até b, com largura l e grossura e ('para' = lado da grossura)."""
        a, b = V(a), V(b); d = b - a; q = V(para); q = q if q.normalized().cross(d.normalized()).length > .02 else V((0, 1, 0)); q = (q - d * (q.dot(d) / max(d.length_squared, 1e-9))).normalized(); r = d.cross(q).normalized()
        s.bloco(a - r * l / 2 - q * e / 2, d, r * l, q * e, cor, ch)

    def prisma(s, pts, n, cor):
        """Polígono pts (em ordem) com grossura n."""
        n = V(n); k = len(pts); P = [V(p) for p in pts]; c = sum(P, V()) / k; nn = (P[1] - P[0]).cross(P[2] - P[0])
        if nn.dot(n) < 0: P = P[::-1]
        ds = V((R.uniform(0, 50), R.uniform(0, 50), 0)); vs = P + [p + n for p in P]
        fs = [list(range(k))[::-1], [k + i for i in range(k)]] + [[i, (i + 1) % k, k + (i + 1) % k, k + i] for i in range(k)]
        s._poe(vs, fs, cor, [tuple((p - c) + ds) for p in vs])

    def tubo(s, P, r, cor, S=10, tampa=True):
        P = [V(p) for p in P]; r = r if isinstance(r, list) else [r] * len(P); vs, us, fs = [], [], []; ds = R.uniform(0, 50); comp = 0
        for i, p in enumerate(P):
            d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); q = (Z if abs(d.z) < .9 else X).cross(d).normalized(); w = d.cross(q); comp += (p - P[i - 1]).length if i else 0
            for j in range(S): a = j * math.tau / S; vs.append(p + q * math.cos(a) * r[i] + w * math.sin(a) * r[i]); us.append((comp + ds, j * r[i] * 6.28 / S, r[i]))
        for i in range(len(P) - 1):
            for j in range(S): k = (j + 1) % S; fs.append([i * S + j, i * S + k, (i + 1) * S + k, (i + 1) * S + j])
        if tampa: fs += [list(range(S))[::-1], [(len(P) - 1) * S + j for j in range(S)]]
        s._poe(vs, fs, cor, us)

    def grade(s, F, nu, nv, cor):
        ds = R.uniform(0, 50); vs = [V(F(i / nu, j / nv)) for i in range(nu + 1) for j in range(nv + 1)]
        fs = [[i * (nv + 1) + j, (i + 1) * (nv + 1) + j, (i + 1) * (nv + 1) + j + 1, i * (nv + 1) + j + 1] for i in range(nu) for j in range(nv)]
        cs = [cor(i / nu, j / nv) for i in range(nu + 1) for j in range(nv + 1)] if callable(cor) else cor
        s._poe(vs, fs, cs, [(p.x + ds, p.y, p.z) for p in vs])

    def bola(s, c, r, cor, esc=(1, 1, 1), n=10, rug=0.):
        c = V(c); sd = R.uniform(0, 90)
        def F(u, v):
            a, b = u * math.tau, (v - .5) * math.pi; d = V((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))); k = r * (1 + (noise.noise(d * 2.2 + V((sd, 0, 0))) * rug if rug else 0)); return c + V((d.x * k * esc[0], d.y * k * esc[1], d.z * k * esc[2]))
        s.grade(F, n * 2, n, cor)

    def fecha(s):
        if not s.v: return None
        me = bpy.data.meshes.new(s.n); me.from_pydata([(p[0], -p[1], p[2] * ZK) for p in s.v], [], [f[::-1] for f in s.f])
        a = me.attributes.new("cor", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.array([(*c[:3], 1) for c in s.c], np.float32).ravel())
        b = me.attributes.new("loc", "FLOAT_VECTOR", "POINT"); b.data.foreach_set("vector", np.array([tuple(u) for u in s.u], np.float32).ravel())
        if s.liso: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.materials.append(s.mat); o = bpy.data.objects.new(s.n, me); bpy.context.scene.collection.objects.link(o); return o


# ------------------------------------------------------------------ materiais (a cor vem de cada peça)
def _no(nt, tipo, **k):
    n = nt.nodes.new(tipo)
    for a, b in k.items(): setattr(n, a, b)
    return n


def material(nome, asp=.85, grao=(3, 14), forca=.35, veio=None, contraste=.5, suja=.0, emite=0., metal=0.):
    """veio=(ao longo, através): estica o grão no comprido da peça (madeira). suja: escurece perto do chão."""
    mt = bpy.data.materials.new(nome); mt.use_nodes = True; nt = mt.node_tree; L = nt.links.new
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); p.inputs["Roughness"].default_value = asp; p.inputs["Metallic"].default_value = metal
    cor = _no(nt, "ShaderNodeAttribute", attribute_name="cor"); loc = _no(nt, "ShaderNodeAttribute", attribute_name="loc")
    mp = _no(nt, "ShaderNodeMapping"); L(loc.outputs["Vector"], mp.inputs[0]); mp.inputs["Scale"].default_value = (veio[0], veio[1], veio[1]) if veio else (1, 1, 1)
    n1 = _no(nt, "ShaderNodeTexNoise"); n1.inputs["Scale"].default_value = grao[0]; n1.inputs["Detail"].default_value = 6; n1.inputs["Roughness"].default_value = .62; L(mp.outputs[0], n1.inputs["Vector"])
    n2 = _no(nt, "ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = grao[1]; n2.inputs["Detail"].default_value = 5; L(mp.outputs[0], n2.inputs["Vector"])
    so = _no(nt, "ShaderNodeMath", operation="ADD"); L(n1.outputs[0], so.inputs[0]); L(n2.outputs[0], so.inputs[1])
    r = _no(nt, "ShaderNodeMapRange"); L(so.outputs[0], r.inputs[0]); r.inputs[1].default_value = .62; r.inputs[2].default_value = 1.38; r.inputs[3].default_value = 1 - contraste; r.inputs[4].default_value = 1 + contraste
    fim = r.outputs[0]
    if suja:
        g = _no(nt, "ShaderNodeNewGeometry"); sx = _no(nt, "ShaderNodeSeparateXYZ"); L(g.outputs["Position"], sx.inputs[0]); q = _no(nt, "ShaderNodeMapRange"); L(sx.outputs[2], q.inputs[0])
        q.inputs[1].default_value = 0; q.inputs[2].default_value = 1.5; q.inputs[3].default_value = 1 - suja; q.inputs[4].default_value = 1; mu = _no(nt, "ShaderNodeMath", operation="MULTIPLY"); L(fim, mu.inputs[0]); L(q.outputs[0], mu.inputs[1]); fim = mu.outputs[0]
    vm = _no(nt, "ShaderNodeVectorMath", operation="SCALE"); L(cor.outputs["Color"], vm.inputs[0]); L(fim, vm.inputs["Scale"]); L(vm.outputs[0], p.inputs["Base Color"])
    bp = _no(nt, "ShaderNodeBump"); bp.inputs["Strength"].default_value = forca; bp.inputs["Distance"].default_value = .03; L(so.outputs[0], bp.inputs["Height"]); L(bp.outputs[0], p.inputs["Normal"])
    if emite: L(vm.outputs[0], p.inputs["Emission Color"]); p.inputs["Emission Strength"].default_value = emite
    return mt


def limpa():
    bpy.ops.wm.read_factory_settings(use_empty=True); Malha.todas.clear()


class Obra:
    """Uma peça sendo montada: guarda as malhas por material."""

    def __init__(s, semente=1):
        R.seed(semente); s.sem = semente
        s.pedra = Malha("pedra", material("pedra", .9, (2.6, 17), .55, contraste=.42, suja=.35)); s.massa = Malha("massa", material("massa", .95, (2, 24), .4, contraste=.3, suja=.3))
        s.reboco = Malha("reboco", material("reboco", .92, (.9, 9), .22, contraste=.34, suja=.25)); s.mad = Malha("mad", material("mad", .72, (2.2, 7), .5, veio=(.35, 5.5), contraste=.55, suja=.25))
        s.telha = Malha("telha", material("telha", .8, (4, 22), .35, contraste=.38)); s.palha = Malha("palha", material("palha", .95, (2, 9), .3, veio=(.4, 6), contraste=.45))
        s.ferro = Malha("ferro", material("ferro", .45, (6, 30), .25, contraste=.3, metal=.75)); s.ouro = Malha("ouro", material("ouro", .32, (6, 26), .15, contraste=.2, metal=.85), True)
        s.pano = Malha("pano", material("pano", .95, (3, 40), .2, contraste=.2), True); s.luz = Malha("luz", material("luz", .4, (3, 9), .05, contraste=.45, emite=.95)); s.folha = Malha("folha", material("folha", .75, (5, 20), .2, contraste=.35))
        s.liso = Malha("liso", material("liso", .55, (4, 20), .15, contraste=.2), True); s.agua = Malha("agua", material("agua", .08, (3, 9), .12, contraste=.2), True); s.brilho = Malha("brilho", material("brilho", .4, (3, 9), 0., contraste=.1, emite=5.))
        s.lampadas = []

    def lampada(s, p, cor=(1, .55, .2), w=30, r=.12): s.lampadas.append((V(p), cor, w, r))


# ------------------------------------------------------------------ paredes
class Face:
    """Plano de parede: canto o, direção u (horizontal), normal n; vaos = [(u0, u1, z0, z1, arco)]; lim(z) = (a, b)."""

    def __init__(s, o, u, n, larg, z0, z1, vaos=(), lim=None):
        s.o, s.u, s.n = V(o), V(u), V(n); s.w, s.z0, s.z1 = larg, z0, z1; s.vaos = list(vaos); s.lim = lim or (lambda z: (0., larg))

    def p(s, u, z, n=0.): return s.o + s.u * u + s.n * n + Z * z

    def livres(s, z, folga=0.):
        a, b = s.lim(z); I = [(a, b)] if b > a else []
        for (u0, u1, v0, v1, arco) in s.vaos:
            if not v0 - 1e-6 <= z <= v1: continue
            c, h = (u0 + u1) / 2, (u1 - u0) / 2
            if arco:
                mola = v1 - h
                if z > mola: h = math.sqrt(max(h * h - (z - mola) ** 2, 0))
            q0, q1 = c - h - folga, c + h + folga; I = [t for (x, y) in I for t in ((x, min(y, q0)), (max(x, q1), y)) if t[1] - t[0] > .015]
        return I

    def cortes(s, passo):
        Zs = {s.z0, s.z1}
        for (u0, u1, v0, v1, arco) in s.vaos: Zs |= {min(max(v0, s.z0), s.z1), min(max(v1, s.z0), s.z1)}
        Zs = sorted(Zs); out = []
        for a, b in zip(Zs, Zs[1:]):
            n = max(1, round((b - a) / passo)); out += [(a + (b - a) * i / n, a + (b - a) * (i + 1) / n) for i in range(n)]
        return [q for q in out if q[1] - q[0] > 1e-4]


def fundo(ob, f, cor, malha=None, g=.06, passo=.12, sobe=0.):
    """Painel contínuo (reboco ou massa das pedras), com os vãos recortados."""
    ml = malha or ob.reboco; ds = (R.uniform(0, 50), R.uniform(0, 50))
    for a, b in f.cortes(passo):
        for (x, y) in f.livres((a + b) / 2):
            q = [f.p(x, a, sobe), f.p(y, a, sobe), f.p(y, b, sobe), f.p(x, b, sobe)]; k = [tuple(V(cor) * 1.0)] * 8
            vs = q + [p - f.n * g for p in q]; us = [(ds[0] + (p - f.o).dot(f.u), ds[1] + p.z, 0) for p in vs]
            F = [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
            if f.u.cross(Z).dot(f.n) < 0: F = [t[::-1] for t in F]
            ml._poe(vs, F, cor, us)


def pedras(ob, f, cor, alt=(.20, .34), larg=(.30, .72), g=.10, sai=.05, var=.2, massa=(.16, .15, .13), torto=.012, musgo=0.):
    """Pedra assentada em fiadas, uma por uma."""
    fundo(ob, f, massa, ob.massa, .08); z = f.z0; fi = 0
    while z < f.z1 - .04:
        h = min(R.uniform(*alt), f.z1 - z); h = f.z1 - z if f.z1 - z - h < alt[0] * .6 else h; x = -R.uniform(0, larg[1]); fi += 1
        while x < f.w:
            w = R.uniform(*larg)
            for (a, b) in f.livres(z + h / 2):
                p, q = max(a, x), min(b, x + w)
                if q - p < .07: continue
                c = tom(cor, var, .06)
                if musgo and R.random() < musgo * (1.6 if z < .8 else .5): c = mist(c, (.13, .19, .07), R.uniform(.3, .8))
                ob.pedra.bloco(f.p(p + .012, z + .012, -g + .02), f.u * (q - p - .024), f.n * (g - .02 + sai * R.uniform(.35, 1)), Z * (h - .024), c, R.uniform(.018, .034), torto)
            x += w
        z += h


def tijolos(ob, f, cor, **k): pedras(ob, f, cor, (.115, .125), (.24, .27), .08, .025, .22, (.42, .38, .32), .004, **k)


def tabuas(ob, f, cor, larg=.24, deitada=True, var=.2):
    """Forro de tábuas: deitadas (sobrepostas) ou em pé."""
    fundo(ob, f, tuple(c * .4 for c in cor), ob.mad, .05)
    if deitada:
        z = f.z0
        while z < f.z1 - .02:
            h = min(larg, f.z1 - z)
            for (a, b) in f.livres(z + h / 2):
                x = a
                while x < b - .02: w = min(R.uniform(1.6, 3.4), b - x); ob.mad.bloco(f.p(x + .004, z, 0), f.u * (w - .008), f.n * .045 - Z * 0, Z * (h * 1.02) - f.n * .028, tom(cor, var), .006); x += w
            z += h
    else:
        x = 0.
        while x < f.w - .02:
            w = min(larg * R.uniform(.8, 1.2), f.w - x); z = f.z0; livre = []
            for a, b in f.cortes(.2):
                ok = any(p <= x + w * .5 <= q for (p, q) in f.livres((a + b) / 2))
                if ok and livre and abs(livre[-1][1] - a) < 1e-4: livre[-1][1] = b
                elif ok: livre.append([a, b])
            for a, b in livre: ob.mad.bloco(f.p(x + .005, a, 0), f.u * (w - .01), f.n * R.uniform(.025, .045), Z * (b - a), tom(cor, var), .007)
            x += w


def toras(ob, f, cor, r=.17):
    """Parede de troncos deitados, com as pontas cruzadas de fora."""
    z = f.z0 + r
    while z < f.z1:
        for (a, b) in f.livres(z): n = max(3, int((b - a) / .5)); ob.mad.tubo([f.p(a - (.28 if a < .01 else 0) + (b - a + (.28 if a < .01 else 0) + (.28 if b > f.w - .01 else 0)) * i / n, z + noise.noise(V((i * .5, z * 3, 1))) * .02, -.02) for i in range(n + 1)], [r * R.uniform(.96, 1.06) for i in range(n + 1)], tom(cor, .16), 12)
        z += r * 1.86


def enxaimel(ob, f, reboco, mad, vao=1.25, bitola=.17, meio=.5, desenho="x", montantes=None):
    """Reboco com vigas de carvalho em relevo. desenho: x (cruz), v, k (mão-francesa), reto."""
    fundo(ob, f, reboco); H = f.z1 - f.z0; rel = .055; M = ob.mad
    def V_(a, b, l=bitola, k=rel): M.viga(a, b, l, .10, tom(mad, .16), f.n, .018)
    def livre(u, z): return any(p - .01 <= u <= q + .01 for (p, q) in f.livres(z))
    def trecho(p, q, l=bitola):                                    # viga cortada nos vãos
        n = max(2, int((q - p).length / .06)); ini = None
        for i in range(n + 1):
            c = p.lerp(q, i / n); u = (c - f.o).dot(f.u); ok = livre(u, min(max(c.z - f.o.z, f.z0 + .02), f.z1 - .02))
            if ok and ini is None: ini = c
            if ini is not None and (not ok or i == n):
                fim = c if ok else p.lerp(q, (i - 1) / n)
                if (fim - ini).length > .12: V_(ini, fim, l)
                ini = None
    n = max(1, round(f.w / vao)); us = montantes or [bitola / 2 + (f.w - bitola) * i / n for i in range(n + 1)]
    for z in (f.z0 + bitola / 2, f.z0 + H * meio, f.z1 - bitola / 2): trecho(f.p(0, z, rel - .05), f.p(f.w, z, rel - .05))
    for u in us: trecho(f.p(u, f.z0, rel - .055), f.p(u, f.z1, rel - .055))
    for i, (a, b) in enumerate(zip(us, us[1:])):
        za, zb = f.z0 + bitola, f.z0 + H * meio; zc = f.z1 - bitola; lado = i in (0, len(us) - 2); c = (a + b) / 2
        if any(v[0] < b - .1 and v[1] > a + .1 for v in f.vaos): continue
        if desenho == "x": trecho(f.p(a, za, rel - .06), f.p(b, zb, rel - .06), bitola * .8); trecho(f.p(b, za, rel - .062), f.p(a, zb, rel - .062), bitola * .8)
        elif desenho == "v" and lado: s = i == 0; trecho(f.p(b if s else a, zc, rel - .06), f.p(a if s else b, zb, rel - .06), bitola * .85); trecho(f.p(a if s else b, za, rel - .06), f.p(b if s else a, zb, rel - .06), bitola * .85)
        elif desenho == "k": trecho(f.p(a, f.z0 + H * .28, rel - .06), f.p(c, f.z0 + H * meio, rel - .06), bitola * .75); trecho(f.p(b, f.z0 + H * .28, rel - .06), f.p(c, f.z0 + H * meio, rel - .06), bitola * .75)
        elif desenho == "arco":
            for s in (a, b): trecho(f.p(s, zc - .5, rel - .06), f.p(c, zc, rel - .06), bitola * .7)
            trecho(f.p(a, za, rel - .06), f.p(b, zb, rel - .06), bitola * .75)


def quinas(ob, x, y, z0, z1, cor, l=.42, c=.26):
    """Pedras grandes alternadas na quina (canto em x, y; as paredes ficam para trás)."""
    z = z0; i = 0
    while z < z1 - .05: h = min(R.uniform(.28, .38), z1 - z); a, b = (l, c) if i % 2 else (c, l); ob.pedra.caixa(x - a, y - b, z + .008, a + .055, b + .055, h - .016, tom(cor, .14, .05), .03, .008); z += h; i += 1


def arco_pedra(ob, f, u0, u1, z1, cor, esp=.26, sai=.09, z0=0.):
    """Moldura de pedra de uma porta em arco: ombreiras e aduelas."""
    c, r = (u0 + u1) / 2, (u1 - u0) / 2; mola = z1 - r; z = z0; i = 0
    while z < mola - .02:
        h = min(R.uniform(.26, .36), mola - z); w = esp + (.10 if i % 2 else 0)
        for a, s in ((u0 - w, 1), (u1, -1)): ob.pedra.bloco(f.p(a, z + .006, -.12), f.u * w, f.n * (.12 + sai), Z * (h - .012), tom(cor, .13, .04), .024, .005)
        z += h; i += 1
    n = max(7, int(math.pi * r / .26) | 1)
    for i in range(n):
        a, b = math.pi * i / n + .012, math.pi * (i + 1) / n - .012; k = esp * (1.35 if i == n // 2 else 1); s = sai + (.05 if i == n // 2 else 0)
        q = [f.p(c + math.cos(t) * d, mola + math.sin(t) * d, -.12) for t, d in ((a, r), (a, r + k), (b, r + k), (b, r))]; ob.pedra.prisma(q, f.n * (.12 + s), tom(cor, .13, .04))


# ------------------------------------------------------------------ janelas
def janela(ob, f, u, z, w=.9, h=1.05, tipo="quadro", mad=(.12, .07, .04), folhas=None, flores=None, luz=(1., .40, .085), moldura=None):
    """Abre o vão em f antes de levantar a parede: chamar com f.vaos já contendo a janela (ver vao())."""
    a, b = u - w / 2, u + w / 2; M = ob.mad; fu = lambda x, y, n=0.: f.p(x, y, n)
    if tipo == "redonda":
        r = w / 2; c = fu(u, z + h / 2, -.10); n = 28; P = [c + f.u * math.cos(i * math.tau / n) * r + Z * math.sin(i * math.tau / n) * r for i in range(n)]
        ob.luz.prisma(P, f.n * .02, luz)
        for i in range(n):
            t0, t1 = i * math.tau / n, (i + 1) * math.tau / n; q = [fu(u + math.cos(t) * d, z + h / 2 + math.sin(t) * d, -.10) for t, d in ((t0, r * .97), (t0, r * 1.2), (t1, r * 1.2), (t1, r * .97))]; M.prisma(q, f.n * .17, tom(mad, .12))
        for t in (0, math.pi / 2): d = f.u * math.cos(t) * r + Z * math.sin(t) * r; M.viga(c - d + f.n * .04, c + d + f.n * .04, .05, .05, mad, f.n)
        return
    if tipo == "arco":                                                  # gótica: ponta em cima, vidro colorido e chumbo
        n = 9; ponta = h * .30 + w * .35; mola = z + h - ponta
        lado = lambda s: [(u + s * w / 2 * math.cos(t * math.pi / 2) ** .8, mola + ponta * math.sin(t * math.pi / 2)) for t in [i / n for i in range(n + 1)]]
        P = [(a, z), (b, z)] + lado(1) + lado(-1)[::-1][1:]; ob.luz.prisma([fu(x, y, -.10) for x, y in P], f.n * .02, luz)
        cores = [(1., .20, .10), (.15, .42, 1.), (1., .72, .15), (.2, .85, .35)]
        for i in range(int(h / .28)):
            for s in (-1, 1): ob.luz.bloco(fu(u + s * w * .24 - w * .15, z + .1 + i * .28, -.085), f.u * w * .30, f.n * .012, Z * .20, cores[(i + (s > 0)) % 4], .002)
        ob.ferro.viga(fu(u, z, -.06), fu(u, z + h, -.06), .045, .04, (.05, .05, .06), f.n)
        cont = [(a, z)] + [q for q in lado(-1)] ; cont2 = [(b, z)] + lado(1)
        for C in (cont, cont2):
            for p, q in zip(C, C[1:]): ob.pedra.viga(fu(*p, -.01), fu(*q, -.01), .17, .20, tom(moldura or (.42, .40, .37), .1), f.n, .02)
        ob.pedra.bloco(fu(a - .16, z - .14, -.10), f.u * (w + .32), f.n * .28, Z * .14, tom(moldura or (.42, .40, .37), .1), .02); return
    ob.luz.bloco(fu(a, z, -.12), f.u * w, f.n * .02, Z * h, luz, .001)
    for x in (a + .035, b - .035): M.viga(fu(x, z, -.05), fu(x, z + h, -.05), .08, .14, tom(mad, .1), f.n, .012)
    for y in (z + .035, z + h - .035): M.viga(fu(a, y, -.05), fu(b, y, -.05), .08, .14, tom(mad, .1), f.n, .012)
    if tipo == "losango":                                              # vidro de chumbo em losangos
        k = .17; n = int((w + h) / k) + 1
        for s in (1, -1):
            for i in range(-n, n + 1):
                P = []
                for j in range(41):
                    x = a + w * j / 40; y = z + h / 2 + s * (x - u) * 1.35 + i * k * 1.5
                    if z + .05 <= y <= z + h - .05: P.append((x, y))
                if len(P) > 2: ob.ferro.viga(fu(*P[0], -.09), fu(*P[-1], -.09), .014, .014, (.05, .05, .05), f.n, .001)
        M.viga(fu(u, z, -.06), fu(u, z + h, -.06), .07, .08, tom(mad, .1), f.n)
    else:
        M.viga(fu(u, z, -.07), fu(u, z + h, -.07), .05, .05, tom(mad, .1), f.n, .008)
        for k in range(1, 3 if h > 1.2 else 2): y = z + h * k / (3 if h > 1.2 else 2); M.viga(fu(a, y, -.07), fu(b, y, -.07), .05, .05, tom(mad, .1), f.n, .008)
    ob.mad.bloco(fu(a - .12, z - .10, -.06), f.u * (w + .24), f.n * .24, Z * .09, tom(mad, .1), .015); ob.mad.bloco(fu(a - .10, z + h, -.06), f.u * (w + .20), f.n * .15, Z * .12, tom(mad, .1), .015)
    if folhas:
        for s in (-1, 1):
            x0 = a - .06 if s < 0 else b + .06; L = w * .46; d = (f.u * s * .97 + f.n * .24).normalized()
            for i in range(3): ob.mad.bloco(fu(x0, z, .02) + d * L * i / 3, d * (L / 3 - .012), f.n * .035, Z * h, tom(folhas, .12), .006)
            for y in (.18, .78): ob.mad.bloco(fu(x0, z + h * y, .055) + d * .02, d * (L - .05), f.n * .025, Z * .09, tom(folhas, .1), .006)
    if flores: floreira(ob, f, u, z - .12, w + .1, flores)


def floreira(ob, f, u, z, w, cores):
    ob.mad.bloco(f.p(u - w / 2, z - .22, .04), f.u * w, f.n * .24, Z * .22, tom((.16, .09, .05), .1), .015)
    for i in range(int(w * 70)):
        p = f.p(u + R.uniform(-w / 2, w / 2), z + R.uniform(-.12, .16), .10 + R.uniform(0, .22)); c = (.08, .20, .05) if i % 3 else R.choice(cores); folhinha(ob, p, .055 if i % 3 else .045, tom(c, .25))


def folhinha(ob, p, r, cor, para=None):
    d = V((R.gauss(0, 1), R.gauss(0, 1) + .6, R.gauss(0, 1) + .5)).normalized() if para is None else (V(para) + V((R.gauss(0, .45), R.gauss(0, .45), R.gauss(0, .45)))).normalized()
    a = d.cross(V((R.random(), R.random(), R.random()))).normalized(); b = d.cross(a); p = V(p); n = 5
    vs = [p + a * math.cos(i * math.tau / n) * r + b * math.sin(i * math.tau / n) * r * .7 for i in range(n)]; ob.folha._poe(vs, [list(range(n))], cor, [tuple(v) for v in vs])


def hera(ob, f, u0, u1, z0, z1, n=900, sem=0, cor=(.07, .16, .04), flor=None):
    """Hera agarrada à parede: densa embaixo, rala em cima."""
    k = 0
    for i in range(n * 4):
        u, t = R.uniform(u0, u1), R.random() ** 1.3; z = z0 + (z1 - z0) * t; d = noise.noise(V((u * .9 + sem, z * .7, sem))) + .5 - t * .55 - .5 * abs((u - (u0 + u1) / 2) / (u1 - u0) * 2) ** 2
        if d < .12 or not any(a <= u <= b for a, b in f.livres(min(max(z, f.z0 + .01), f.z1 - .01), .04)): continue
        folhinha(ob, f.p(u, z, R.uniform(.05, .17)), R.uniform(.045, .09), tom(flor if flor and R.random() < .12 else cor, .4), f.n + Z * .5); k += 1
        if k >= n: break


# ------------------------------------------------------------------ telhados
def telhas(ob, o, u, larg, v, comp, n, tipo, cor, lim=None, var=.24, musgo=.08):
    """Cobre um pano de telhado: canto o (beiral), u ao longo do beiral, v subindo, n para fora. lim(t metros) = (a, b)."""
    o, u, v, n = V(o), V(u).normalized(), V(v).normalized(), V(n).normalized(); lim = lim or (lambda t: (0., larg)); G = ob.telha
    # forro escuro por baixo
    k = 24
    for i in range(k):
        a, b = comp * i / k, comp * (i + 1) / k; (p0, p1), (q0, q1) = lim(a), lim(b); vs = [o + u * p0 + v * a, o + u * p1 + v * a, o + u * q1 + v * b, o + u * q0 + v * b]
        if p1 - p0 < .02: continue
        F = [[0, 1, 2, 3]] if u.cross(v).dot(n) > 0 else [[3, 2, 1, 0]]; G._poe([p - n * .02 for p in vs], F, tuple(c * .28 for c in cor), [tuple(p) for p in vs])
    if tipo == "palha": return palha(ob, o, u, v, n, comp, lim, cor)
    P = {"bico": (.27, .30, .05), "ardosia": (.34, .26, .03), "tabuinha": (.20, .34, .035), "canal": (.24, .42, .07)}[tipo]; w, passo, esp = P; nf = max(1, round(comp / passo)); passo = comp / nf
    for i in range(nf):
        t = passo * i; a, b = lim(t + passo * .5); x = a - (w * .5 if i % 2 and tipo != "canal" else 0)
        while x < b - .02:
            l = w * (R.uniform(.7, 1.35) if tipo == "tabuinha" else 1.); x0, x1 = max(x, a), min(x + l, b)
            if x1 - x0 < .04: x += l; continue
            c = tom(cor, var, .06); s = o + u * x0 + v * (t - (R.uniform(0, .07) if tipo == "tabuinha" else R.uniform(0, .015))) + n * (esp * .9 + R.uniform(0, .012)); L = x1 - x0; comp_ = passo * 1.45
            if musgo and noise.noise(s * .7) + R.uniform(-.25, .25) > .44 - musgo: c = mist(c, (.075, .115, .035), R.uniform(.25, .7))
            desce = v * comp_ - n * esp * 1.25                                      # sobe por baixo da fiada de cima
            if tipo == "bico":
                q = [s + u * L * .5 + (-u * math.cos(k * math.pi / 6) * L * .485) - v * math.sin(k * math.pi / 6) * L * .36 + v * .10 for k in range(7)]; q = q[::-1] + [s + desce, s + u * L + desce]; q = [q[-2]] + q[:-2][::-1] + [q[-1]]; G.prisma(q, n * esp, c)
            elif tipo == "canal":
                r = L * .56; cen = s + u * L / 2; vs = []; S = 6
                for e in (0, 1):
                    for k in range(S + 1): g = math.pi * k / S; vs.append(cen + desce * e * 1. - u * math.cos(g) * r * (1 - .12 * e) + n * (math.sin(g) * r * .72 - .02))
                F = [[k, k + 1, S + 2 + k, S + 1 + k] for k in range(S)] + [list(range(S + 1))]; inv = u.cross(v).dot(n) < 0; F = [q[::-1] for q in F] if inv else F; G._poe(vs, F, c, [tuple(p) for p in vs])
            else: G.bloco(s + u * .006, u * (L - .012), desce, n * esp * (R.uniform(.7, 1.3) if tipo == "tabuinha" else 1), c, .008, .006 if tipo == "tabuinha" else .002)
            x += l


def palha(ob, o, u, v, n, comp, lim, cor, esp=.30):
    """Palha em camadas grossas, com as pontas soltas no beiral."""
    cam = max(3, round(comp / .75))
    for i in range(cam):
        t0 = comp * i / cam; a0, b0 = lim(t0)
        def F(p, q, t0=t0): t = min(t0 + (comp / cam + .22) * p, comp); a, b = lim(t); x = a + (b - a) * q; h = esp * (1.0 - .62 * p) * (.35 + .65 * min(1, p * 9)); s = o + u * x + v * (t - .05 * (1 - p)); return s + n * (h + noise.noise(V((x * 1.7, t * 1.7, i))) * .045 + noise.noise(V((x * 9, t * 2.5, i))) * .025)
        ob.palha.grade(F, 7, max(8, int((b0 - a0) / .16)), lambda p, q: tom(cor, .16, .05))
        for k in range(int((b0 - a0) * (95 if i == 0 else 48))):               # fios na borda de cada camada
            x = R.uniform(a0, b0); s = o + u * x + v * (t0 + R.uniform(0, .5)) + n * (esp * R.uniform(.45, .98)); d = (-v + n * R.uniform(-.18, .10) + u * R.uniform(-.12, .12)).normalized(); L = R.uniform(.30, .62); w = u * R.uniform(.008, .017)
            c = tom(cor, .38, .08); vs = [s - w, s + w, s + d * L + w * .3, s + d * L - w * .3]; ob.palha._poe(vs, [[0, 1, 2, 3], [3, 2, 1, 0]], c, [(0, 0, 0), (0, .02, 0), (L, .02, 0), (L, 0, 0)])


def duas_aguas(ob, x0, x1, y0, y1, z, alt, tipo, cor, mad, e=.5, eixo="x", empena=True, cume=True, **k):
    """Telhado de duas águas sobre o retângulo; eixo da cumeeira x ou y. Beiral e."""
    if eixo == "x": P = lambda a, b, c: V((a, b, c)); a0, a1, b0, b1 = x0, x1, y0, y1
    else: P = lambda a, b, c: V((b, a, c)); a0, a1, b0, b1 = y0, y1, x0, x1
    U = P(1, 0, 0); bm = (b0 + b1) / 2; meia = (b1 - b0) / 2; desc = alt / meia * e; comp = math.hypot(meia + e, alt + desc); L = a1 - a0 + 2 * e
    for s in (1, -1):
        b = b1 + e if s > 0 else b0 - e; v = (P(0, bm, z + alt) - P(0, b, z - desc)); nn = P(0, s * (alt + desc), meia + e).normalized(); o = P(a0 - e, b, z - desc); telhas(ob, o, U, L, v, comp, nn, tipo, cor, **k)
        for a in (a0 - e, a1 + e):                                                # tábua da ponta (empena)
            ob.mad.viga(P(a, b, z - desc) - nn * .05, P(a, bm, z + alt) - nn * .05, .09, .24, tom(mad, .1), nn, .015)
        ob.mad.viga(P(a0 - e, b, z - desc) - nn * .06, P(a1 + e, b, z - desc) - nn * .06, .08, .14, tom(mad, .1), Z, .015)
        n = max(2, int((a1 - a0) / .8))
        for i in range(n + 1): a = a0 + (a1 - a0) * i / n; ob.mad.viga(P(a, b + -s * .02, z - desc) - nn * .13, P(a, b - s * (e + .1), z + .08) - nn * .13, .10, .13, tom(mad, .14), Z, .015)   # caibros à mostra
    if cume:
        if tipo == "palha":
            n = int(L / .30)
            for i in range(n): c = P(a0 - e + L * (i + .5) / n, bm, z + alt + .20); ob.palha.bloco(c - U * L / n * .56 - P(0, .32, .13), U * L / n * 1.1, P(0, .64, 0), Z * .24, tom(cor, .2), .07, .03)
            for s in (-1, 1): ob.mad.viga(P(a0 - e, bm + s * .27, z + alt + .22), P(a1 + e, bm + s * .27, z + alt + .22), .045, .045, tom(mad, .1))
        else:
            n = int(L / .42)
            for i in range(n): c = P(a0 - e + L * i / n, bm, z + alt + .03); ob.telha.tubo([c, c + U * L / n * 1.08], [.13, .155], tom(tuple(q * .82 for q in cor), .16), 9)
    return lambda zz: (b0 + (bm - b0) * max(0, (zz - z) / alt), b1 - (b1 - bm) * max(0, (zz - z) / alt))


def quatro_aguas(ob, x0, x1, y0, y1, z, alt, tipo, cor, mad, e=.5, cume=None, **k):
    """Telhado de quatro águas (só os panos que aparecem mais o topo dos de trás)."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; hx, hy = (x1 - x0) / 2 + e, (y1 - y0) / 2 + e; m_ = min(hx, hy) if cume is None else cume; topo = z + alt; zb = z - alt / m_ * e
    for (nx, ny, larg, fundo_, out) in ((0, 1, hx, m_ if hy <= hx or cume else m_, hy), (1, 0, hy, m_, hx), (0, -1, hx, m_, hy), (-1, 0, hy, m_, hx)):
        rec = m_; h = topo - zb; u = V((-ny, nx, 0)) * -1; o = V((cx, cy, zb)) + V((nx, ny, 0)) * out - u * larg; v = V((-nx * rec, -ny * rec, h)); comp = v.length; nn = V((nx * h, ny * h, rec)).normalized()
        telhas(ob, o, u, larg * 2, v, comp, nn, tipo, cor, lim=lambda t, larg=larg, comp=comp, rec=rec: (rec * t / comp, 2 * larg - rec * t / comp), **k)
        ob.mad.viga(o - nn * .06, o + u * larg * 2 - nn * .06, .08, .15, tom(mad, .1), Z)
    a, b = hx - m_, hy - m_; q = [V((cx + sx * a, cy + sy * b, topo + .04)) for sx, sy in ((-1, -1), (1, 1))]
    for (sx, sy) in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        p0 = V((cx + sx * hx, cy + sy * hy, zb + .05)); p1 = V((cx + sx * a, cy + sy * b, topo + .06)); n = max(3, int((p1 - p0).length / .40))
        for i in range(n): ob.telha.tubo([p0.lerp(p1, i / n), p0.lerp(p1, (i + 1.08) / n)], [.135, .115], tom(tuple(c * .8 for c in cor), .15), 9)
    if (q[1] - q[0]).length > .1:
        n = max(1, int((q[1] - q[0]).length / .42))
        for i in range(n): ob.telha.tubo([q[0].lerp(q[1], i / n), q[0].lerp(q[1], (i + 1.08) / n)], [.135, .155], tom(tuple(c * .8 for c in cor), .15), 9)
    return topo


def cone(ob, c, r, z, alt, tipo, cor, curva=.0, S=None, ponta=True, e=.35):
    """Telhado pontudo de torre redonda, coberto telha por telha."""
    cx, cy = c; r = r + e; comp = math.hypot(r, alt); nf = int(comp / .27); raio = lambda t: r * (1 - t) * (1 - curva * math.sin(math.pi * t)); ob.telha.grade(lambda u, v: V((cx + math.cos(v * math.tau) * (raio(u) - .05), cy + math.sin(v * math.tau) * (raio(u) - .05), z + alt * u - .05)), 16, 40, tuple(q * .25 for q in cor))
    for i in range(nf):
        t, t2 = i / nf, min(1, (i + 1.45) / nf); r0, r1 = raio(t), raio(t2); n = max(5, int(math.tau * r0 / .26))
        for j in range(n):
            a = (j + .5 * (i % 2)) * math.tau / n
            if math.sin(a) + math.cos(a) < -.75: continue
            w = math.pi / n * .96; d = lambda g, q, h, so=0.: V((cx + math.cos(g) * (q + so), cy + math.sin(g) * (q + so), h)); z0, z1 = z + alt * t + R.uniform(0, .012), z + alt * t2; cc = tom(cor, .22, .06)
            q = [d(a - w, r0, z0 + .05, .03), d(a - w * .5, r0, z0 - .02, .035), d(a + w * .5, r0, z0 - .02, .035), d(a + w, r0, z0 + .05, .03), d(a + w * r0 / max(r0, .01), r1, z1, -.01), d(a - w, r1, z1, -.01)]; ob.telha.prisma(q, V((math.cos(a) * alt, math.sin(a) * alt, r)).normalized() * .04, cc)
    if ponta: ob.ouro.tubo([(cx, cy, z + alt - .15), (cx, cy, z + alt + .55)], [.07, .02], (.75, .52, .16)); ob.ouro.bola((cx, cy, z + alt + .10), .13, (.8, .55, .18))


def torre_redonda(ob, c, r, z0, z1, cor, vaos=(), var=.2, musgo=0.):
    """Parede redonda de pedra. vaos = [(ângulo em graus, z, largura, altura)] viram janelas acesas."""
    cx, cy = c; ob.massa.tubo([(cx, cy, z0), (cx, cy, z1)], r - .05, (.15, .14, .13), 40); z = z0; k = 0
    while z < z1 - .03:
        h = min(R.uniform(.22, .34), z1 - z); a = R.uniform(0, 1); fim = a + math.tau; k += 1
        while a < fim:
            w = R.uniform(.32, .62) / r; b = min(a + w, fim); am = (a + b) / 2; a_, a = a, b
            if math.sin(am) + math.cos(am) < -.5: continue
            if any(abs(((math.degrees(am) - g + 180) % 360) - 180) * math.pi / 180 * r < wl / 2 + .10 and zv - .05 < z + h / 2 < zv + hv + .05 for (g, zv, wl, hv) in vaos): continue
            d = lambda g, q, h_: V((cx + math.cos(g) * q, cy + math.sin(g) * q, h_)); s = .02 + R.uniform(0, .045); cc = tom(cor, var, .06); cc = mist(cc, (.12, .18, .07), R.uniform(.3, .8)) if musgo and R.random() < musgo else cc; g0, g1 = a_ + .012 / r, b - .012 / r
            ob.pedra.bloco(d(g0, r - .08, z + .012), d(g1, r - .08, z) - d(g0, r - .08, z), V((math.cos(am), math.sin(am), 0)) * (.08 + s), Z * (h - .024), cc, .028, .01)
        z += h
    for (g, zv, wl, hv) in vaos:
        t = math.radians(g); n = V((math.cos(t), math.sin(t), 0)); u = V((-n.y, n.x, 0)); f = Face(V((cx, cy, 0)) + n * r - u * wl / 2, u, n, wl, zv, zv + hv); janela(ob, f, wl / 2, zv, wl, hv, "arco" if hv > wl * 1.35 else "quadro")


def ameias(ob, f, z, cor, larg=.55, alt=.65, g=.45, vao=.42):
    n = max(1, int((f.w + vao) / (larg + vao))); passo = (f.w - larg) / max(1, n - 1)
    ob.pedra.bloco(f.p(-.08, z - .30, -g), f.u * (f.w + .16), f.n * (g + .12), Z * .26, tom(cor, .1), .03)
    for i in range(n): ob.pedra.bloco(f.p(passo * i, z - .05, -g + .02), f.u * larg, f.n * (g + .06), Z * alt, tom(cor, .15, .05), .035, .01); ob.pedra.bloco(f.p(passo * i - .04, z - .05 + alt, -g - .02), f.u * (larg + .08), f.n * (g + .14), Z * .10, tom(cor, .12), .025)


def chamine(ob, x, y, z0, z1, cor, l=.62, fumo=False):
    for f in (Face((x, y + l, 0), X, Y, l, z0, z1), Face((x + l, y, 0), Y, X, l, z0, z1)): pedras(ob, f, cor, (.16, .22), (.2, .36), .08, .03)
    ob.massa.caixa(x + .03, y + .03, z0, l - .06, l - .06, z1 - z0, (.1, .09, .08)); ob.pedra.caixa(x - .08, y - .08, z1, l + .16, l + .16, .14, tom(cor, .1), .03)
    for s in (0, 1): ob.telha.tubo([(x + l * (.3 + .4 * s), y + l / 2, z1 + .1), (x + l * (.3 + .4 * s), y + l / 2, z1 + .46)], [.13, .10], tom((.36, .15, .08), .1), 12)
    if fumo: ob.brilho.bola((x + l * .3, y + l / 2, z1 + .44), .07, (1, .35, .06)); ob.brilho.bola((x + l * .7, y + l / 2, z1 + .44), .07, (1, .35, .06))


# ------------------------------------------------------------------ enfeites
def barril(ob, x, y, z=0, r=.30, h=.78, cor=(.22, .12, .06), deitado=None):
    n = 14; ax = V(deitado).normalized() if deitado else Z; q = ax.cross(X if abs(ax.x) < .9 else Y).normalized(); w = ax.cross(q); c = V((x, y, z))
    for j in range(n):
        a, b = j * math.tau / n + .01, (j + 1) * math.tau / n - .01; cc = tom(cor, .16); vs = []; S = 6
        for i in range(S + 1):
            t = i / S; k = r * (.80 + .20 * math.sin(math.pi * t)); vs += [c + ax * h * t + (q * math.cos(g) + w * math.sin(g)) * k for g in (a, b)]
        ob.mad._poe(vs, [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(S)] + [[2 * i + 2, 2 * i + 3, 2 * i + 1, 2 * i] for i in range(S)], cc, [(i // 2 * h / S, i % 2 * .1 + j, 0) for i in range(len(vs))])
    for t in (.16, .36, .64, .84): k = r * (.80 + .20 * math.sin(math.pi * t)) + .006; ob.ferro.tubo([c + ax * h * (t - .025), c + ax * h * (t + .025)], k, (.10, .09, .08), 24, False)
    for t in (.03, .97): ob.mad.tubo([c + ax * h * t, c + ax * (h * t + .01)], r * .82, tom(cor, .1), 20)


def caixote(ob, x, y, z=0, l=.6, giro=0., cor=(.30, .18, .09), h=None):
    h = h or l; a = V((math.cos(giro), math.sin(giro), 0)); b = V((-a.y, a.x, 0)); o = V((x, y, z)) - a * l / 2 - b * l / 2; ob.mad.bloco(o + a * .02 + b * .02 + Z * .02, a * (l - .04), b * (l - .04), Z * (h - .04), tuple(c * .6 for c in cor), .005)
    for i in range(4):
        zz = h * i / 4 + .01
        ob.mad.bloco(o + b * (l - .015) + Z * zz, a * l, b * .03, Z * (h / 4 - .02), tom(cor, .2), .006); ob.mad.bloco(o + a * (l - .015) + Z * zz, b * l, a * .03, Z * (h / 4 - .02), tom(cor, .2), .006); ob.mad.bloco(o + a * l * i / 4 + Z * (h - .02), a * (l / 4 - .015), b * l, Z * .03, tom(cor, .2), .006)
    for (p, n) in ((o + b * (l + .012), a), (o + a * (l + .012), b)):
        for t in (0, l - .09): ob.mad.bloco(p + n * t, n * .09, (b if n is a else a) * .025, Z * h, tom(cor, .15), .006)


def saco(ob, x, y, z=0, r=.28, cor=(.40, .32, .20)): ob.pano.bola((x, y, z + r * .75), r, cor, (1, .9, 1.05), 12, .35); ob.pano.bola((x, y, z + r * 1.75), r * .32, tuple(c * .8 for c in cor), (1, 1, .8), 8, .5); ob.pano.tubo([(x, y, z + r * 1.52), (x, y, z + r * 1.60)], r * .24, (.2, .13, .06), 12)


def tronco(ob, a, b, r, cor=(.17, .10, .055)): n = 6; P = [V(a).lerp(V(b), i / n) for i in range(n + 1)]; ob.mad.tubo(P, [r * R.uniform(.94, 1.06) for _ in P], tom(cor, .15), 14, False); [ob.mad.tubo([p, p + d * .012], [r * .93, r * .9], tom((.46, .31, .17), .1), 14) for p, d in ((V(b), (V(b) - V(a)).normalized()), (V(a), (V(a) - V(b)).normalized()))]


def moita(ob, x, y, r=.4, n=260, cor=(.07, .15, .045), flor=None, z=0.):
    for i in range(n): d = V((R.gauss(0, 1), R.gauss(0, 1), abs(R.gauss(0, 1)))).normalized() * r * R.uniform(.7, 1.02); d.z *= .85; folhinha(ob, V((x, y, z)) + d, R.uniform(.045, .085), tom(flor if flor and R.random() < .16 else mist(tuple(c * .45 for c in cor), cor, d.z / r + .25), .3), d)


def lanterna(ob, p, n, braco=.42, cor=(1., .62, .22)):
    """Lampião de ferro pendurado num braço da parede."""
    p, n = V(p), V(n); q = p + n * braco; ob.ferro.viga(p, q, .035, .035, (.05, .05, .055)); ob.ferro.tubo([p - Z * .26, p + n * braco * .55 - Z * .05, q], .013, (.05, .05, .055), 6); c = q - Z * .32
    ob.ferro.tubo([q, q - Z * .1], .01, (.05, .05, .05), 6); ob.brilho.caixa(c.x - .05, c.y - .05, c.z - .09, .10, .10, .19, cor, .02); ob.ferro.tubo([c + Z * .12, c + Z * .24], [.125, .02], (.06, .055, .055), 6); ob.ferro.tubo([c - Z * .14, c - Z * .11], .10, (.06, .055, .055), 6)
    for i in range(4): a = i * math.pi / 2 + .785; d = V((math.cos(a), math.sin(a), 0)) * .09; ob.ferro.viga(c + d - Z * .12, c + d + Z * .13, .015, .015, (.05, .05, .055))
    ob.lampada(c + n * .22 + Z * .02, cor, 26)


def toldo(ob, f, u0, u1, z, avanco, cai, c1, c2, n=None, barra=True):
    """Toldo de pano listrado, com barriga e barra recortada, preso em duas hastes."""
    n = n or max(5, round((u1 - u0) / .34)); L = (u1 - u0) / n
    for i in range(n):
        c = c1 if i % 2 == 0 else c2; a = u0 + L * i
        ob.pano.grade(lambda p, q: f.p(a + L * q, z - cai * p - .10 * math.sin(math.pi * p) + .025 * math.sin(q * math.pi) , avanco * p + .02), 10, 5, c)
        if barra: ob.pano.grade(lambda p, q: f.p(a + L * q, z - cai - p * (.13 + .10 * math.sin(math.pi * q)), avanco + .025), 4, 8, tuple(k * .85 for k in c))
    ob.mad.viga(f.p(u0 - .05, z - cai, avanco), f.p(u1 + .05, z - cai, avanco), .06, .06, (.16, .10, .05))
    for u in (u0 + .05, u1 - .05): ob.ferro.tubo([f.p(u, z - cai - .55, .02), f.p(u, z - cai, avanco)], .018, (.06, .055, .05), 6)


def estandarte(ob, f, u, z, w, h, cor, ouro=(.75, .55, .18), n=.10, simbolo=None):
    """Bandeira comprida de ponta dupla, com franja dourada e um símbolo em relevo."""
    ob.mad.tubo([f.p(u - w / 2 - .12, z, n), f.p(u + w / 2 + .12, z, n)], .03, (.14, .08, .04), 8)
    for s in (-1, 1): ob.ouro.bola(f.p(u + s * (w / 2 + .14), z, n), .055, ouro)
    corta = lambda q: .22 * w * (1 - abs(2 * q - 1))
    def F(p, q): return f.p(u - w / 2 + w * q, z - (h - corta(q) * 1.6) * p, n + .03 + .05 * math.sin(q * 9 + p * 2.4) * p)
    ob.pano.grade(F, 16, 16, lambda p, q: ouro if q < .07 or q > .93 or p > .955 else cor)
    if simbolo: emblema(ob, f, u, z - h * .42, w * .30, simbolo, n + .09, ouro)


def emblema(ob, f, u, z, r, tipo, n=.1, cor=(.85, .60, .20), malha=None):
    """Símbolos entalhados em relevo (placas e bandeiras)."""
    M = malha or ob.ouro; P = lambda x, y, k=0.: f.p(u + x * r, z + y * r, n + k); g = f.n * .035
    pol = lambda pts, c=cor, k=0., e=1.: M.prisma([P(x, y, k) for x, y in pts], g * e, c)
    circ = lambda x, y, q, c=cor, k=0., S=20: pol([(x + math.cos(i * math.tau / S) * q, y + math.sin(i * math.tau / S) * q) for i in range(S)], c, k)
    def anel(x, y, q0, q1, c=cor, S=22):
        for i in range(S): a, b = i * math.tau / S, (i + 1) * math.tau / S; pol([(x + math.cos(t) * d, y + math.sin(t) * d) for t, d in ((a, q0), (a, q1), (b, q1), (b, q0))], c)
    esc = tuple(c * .45 for c in cor)
    if tipo == "bigorna": pol([(-.95, .35), (-.55, .55), (.8, .55), (.8, .25), (.3, .05), (.25, -.35), (.6, -.6), (-.5, -.6), (-.15, -.35), (-.2, .05), (-.6, .15)]); M.viga(P(.1, .75), P(.75, 1.15), .10 * r / .3, .05, (.35, .2, .1), f.n); pol([(.55, .95), (.85, 1.35), (1.05, 1.2), (.75, .8)], (.55, .56, .6))
    elif tipo == "espadas":
        for s in (1, -1): M.viga(P(-.8 * s, -.8), P(.7 * s, .85), .09, .04, (.66, .68, .74), f.n, .01); M.viga(P(-.85 * s, -.35), P(-.35 * s, -.85), .07, .06, cor, f.n, .01); ob.ouro.bola(P(-.95 * s, -.95), .05, cor)
        pol([(-.42, .42), (.42, .42), (.42, -.05), (0, -.55), (-.42, -.05)], (.45, .06, .05), .03)
    elif tipo == "pao": pol([(-.9, -.1), (-.75, .25), (-.35, .45), (.35, .45), (.75, .25), (.9, -.1), (.75, -.4), (-.75, -.4)], (.78, .48, .18)); [M.viga(P(x - .15, .3, .04), P(x + .12, -.2, .04), .05, .03, (.42, .22, .07), f.n) for x in (-.45, 0, .45)]
    elif tipo == "carretel": [pol([(-.6, y), (.6, y), (.6, y + .2), (-.6, y + .2)], (.45, .27, .12)) for y in (-.8, .6)]; [pol([(-.42, y), (.42, y), (.42, y + .14), (-.42, y + .14)], (.62, .06, .09), .01 * (i % 2)) for i, y in enumerate([-.58 + .17 * k for k in range(7)])]; M.viga(P(.55, -.9, .05), P(.95, .95, .05), .035, .03, (.8, .8, .85), f.n)
    elif tipo == "livro": pol([(-.95, -.5), (0, -.7), (0, .55), (-.95, .7)], (.86, .80, .62)); pol([(.95, -.5), (0, -.7), (0, .55), (.95, .7)], (.80, .73, .55)); [M.viga(P(s * .8, y + .1, .04), P(s * .15, y, .04), .035, .02, (.25, .17, .1), f.n) for s in (-1, 1) for y in (-.3, -.02, .26)]
    elif tipo == "pocao": pol([(-.2, .9), (.2, .9), (.2, .45), (.7, -.2), (.6, -.7), (.3, -.9), (-.3, -.9), (-.6, -.7), (-.7, -.2), (-.2, .45)], (.72, .80, .84)); pol([(-.62, -.15), (.62, -.15), (.52, -.65), (.27, -.8), (-.27, -.8), (-.52, -.65)], (.75, .06, .12), .03); pol([(-.26, .85), (.26, .85), (.22, 1.1), (-.22, 1.1)], (.4, .24, .1), .01)
    elif tipo == "caneca": pol([(-.6, .55), (.4, .55), (.35, -.75), (-.55, -.75)], (.5, .3, .13)); anel(.55, -.05, .22, .38, (.5, .3, .13)); [circ(x, .62, .24, (.93, .90, .80), .02) for x in (-.45, -.1, .25)]; [pol([(-.62, y), (.42, y), (.42, y + .1), (-.62, y + .1)], (.2, .19, .18), .03) for y in (-.55, .25)]
    elif tipo == "gema": pol([(-.8, .3), (-.4, .75), (.4, .75), (.8, .3), (0, -.85)], (.10, .55, .75)); pol([(-.4, .3), (-.2, .65), (.2, .65), (.4, .3), (0, -.7)], (.35, .85, 1.), .03)
    elif tipo == "serra": pol([(-.95, .1), (.6, .45), (.65, .1), (-.9, -.2)], (.62, .63, .66)); [pol([(-.85 + .19 * i, -.18 + .037 * i), (-.68 + .19 * i, -.15 + .037 * i), (-.78 + .19 * i, -.36 + .037 * i)], (.55, .56, .6)) for i in range(8)]; anel(.8, .3, .13, .27, (.42, .24, .1))
    elif tipo == "carta": pol([(-.9, .55), (.9, .55), (.9, -.55), (-.9, -.55)], (.86, .78, .60)); pol([(-.9, .55), (.9, .55), (0, -.1)], (.72, .62, .44), .02); circ(0, -.05, .22, (.60, .05, .05), .04)
    elif tipo == "folha": pol([(0, 1.), (.5, .55), (.62, .0), (.35, -.45), (0, -.7), (-.35, -.45), (-.62, 0), (-.5, .55)], (.20, .48, .14)); M.viga(P(0, .8, .04), P(0, -1., .04), .045, .03, (.55, .75, .35), f.n); [M.viga(P(0, y, .04), P(s * .4, y + .25, .04), .03, .02, (.45, .66, .3), f.n) for s in (-1, 1) for y in (-.35, -.05, .25)]
    elif tipo == "peixe": pol([(-.95, 0), (-.4, .42), (.35, .3), (.65, .05), (1., .4), (1., -.4), (.65, -.05), (.35, -.3), (-.4, -.42)], (.45, .62, .72)); circ(-.55, .1, .08, (.05, .05, .06), .03)
    elif tipo == "anfora": pol([(-.25, .9), (.25, .9), (.2, .55), (.6, .15), (.5, -.45), (.2, -.9), (-.2, -.9), (-.5, -.45), (-.6, .15), (-.2, .55)], (.66, .30, .13)); [pol([(-.58, y), (.58, y), (.56, y - .1), (-.56, y - .1)], (.95, .85, .62), .02) for y in (.12, -.12)]
    elif tipo == "oficio":                                                                   # enxada e picareta cruzadas
        M.viga(P(-.75, -.95), P(.65, .85), .11 * r / .3, .05, (.42, .26, .12), f.n); M.viga(P(.75, -.95), P(-.65, .85), .11 * r / .3, .05, (.42, .26, .12), f.n); pol([(.40, .98), (.92, .52), (1.12, .74), (.60, 1.18)]); pol([(-1.18, .42), (-.95, .82), (-.60, 1.05), (-.10, 1.12), (-.45, .84), (-.78, .56)])
    elif tipo == "trigo":                                                                    # espiga
        M.viga(P(0, .5), P(0, -1.), .05, .035, cor, f.n)
        for k in range(5): [pol([(s * .06, -.35 + k * .24), (s * .42, -.10 + k * .24), (s * .36, .14 + k * .24), (s * .05, -.08 + k * .24)], cor, .01 * k) for s in (-1, 1)]
        pol([(0, .55), (.15, .8), (0, 1.12), (-.15, .8)], cor, .03)
    elif tipo == "ferradura":
        for i in range(12): a, b = -.9 + i * .413, -.9 + (i + 1) * .413; pol([(math.cos(t) * d, math.sin(t) * d) for t, d in ((a, .55), (a, .95), (b, .95), (b, .55))], (.55, .56, .6))
    elif tipo == "estrela": pol([(math.sin(i * math.pi / 5) * (1 if i % 2 == 0 else .42), math.cos(i * math.pi / 5) * (1 if i % 2 == 0 else .42)) for i in range(10)])
    elif tipo == "sol": circ(0, 0, .45); [pol([(math.cos(a - .13) * .55, math.sin(a - .13) * .55), (math.cos(a) * 1., math.sin(a) * 1.), (math.cos(a + .13) * .55, math.sin(a + .13) * .55)]) for a in [i * math.tau / 12 for i in range(12)]]
    elif tipo == "moeda": circ(0, 0, .9); anel(0, 0, .62, .72, esc); M.viga(P(0, .4, .04), P(0, -.4, .04), .06, .03, esc, f.n)
    elif tipo == "coroa": pol([(-.85, -.5), (.85, -.5), (1., .5), (.5, .0), (0, .75), (-.5, .0), (-1., .5)]); [circ(x, y, .12, (.75, .05, .08), .02) for x, y in ((-.5, -.3), (0, -.3), (.5, -.3))]
    elif tipo == "ancora": M.viga(P(0, .7), P(0, -.8), .08, .04, cor, f.n); M.viga(P(-.45, .4), P(.45, .4), .07, .04, cor, f.n); anel(0, .85, .12, .24); [M.viga(P(math.cos(a) * .75, -.1 + math.sin(a) * .75), P(math.cos(a + .35) * .75, -.1 + math.sin(a + .35) * .75), .08, .04, cor, f.n) for a in [math.pi + .15 + .35 * i for i in range(8)]]
    elif tipo == "maca": M.viga(P(0, .9), P(0, -.9), .05, .04, (.45, .27, .12), f.n)


def placa(ob, p, f, simbolo, lado=.92, cor=(.27, .15, .075), forma="escudo", aro=(.09, .085, .09)):
    """Placa entalhada pendurada num braço de ferro batido: p é o ponto na parede (Face f), virada para a rua."""
    p = V(p); q = p + f.n * (lado + .25); F = ob.ferro; ferro = (.075, .07, .075); F.viga(p, q, .05, .05, ferro); F.bloco(p - f.u * .07 - Z * .30, f.u * .14, f.n * .03, Z * .55, ferro, .01)
    vol = [p + f.n * (.10 + .75 * t) - Z * (.28 * (1 - t) ** 2) + V((0, 0, 0)) for t in [i / 12 for i in range(13)]]; F.tubo(vol, .018, ferro, 7)
    for (c0, s, t0) in ((.32, .11, 0), (.60, .08, 1)): F.tubo([p + f.n * (c0 + math.cos(a) * s * (1 - a / 9)) + Z * (.17 * (1 - t0 * .1) + math.sin(a) * s * (1 - a / 9)) for a in [i * .45 for i in range(15)]], .013, ferro, 6)
    F.bola(q + f.n * .04, .055, ferro); g = Face(p + f.n * .20 - Z * 0, f.n, f.u, lado, 0, 1); c = lado / 2; z = -.16 - lado / 2
    esc = {"escudo": [(-1, 1), (1, 1), (1, .0), (.62, -.68), (0, -1.12), (-.62, -.68), (-1, .0)], "redonda": [(math.cos(i * math.tau / 24), math.sin(i * math.tau / 24)) for i in range(24)], "tabua": [(-1, .85), (-.8, 1), (.8, 1), (1, .85), (1, -.85), (.8, -1), (-.8, -1), (-1, -.85)]}[forma]
    r = lado / 2
    for s in (-1, 1): F.tubo([g.p(c + s * r * .72, 0, 0), g.p(c + s * r * .72, -.17, 0)], .012, ferro, 6)
    P = [(c + x * r, z + y * r) for x, y in esc]; ob.mad.prisma([g.p(a, b, -.045) for a, b in P], g.n * .09, cor)
    for a, b in zip(P, P[1:] + P[:1]):
        F.viga(g.p(*a, 0), g.p(*b, 0), .065, .13, aro, g.n, .012)
        F.bola(g.p(*a, .055), .035, (.55, .42, .18))
    emblema(ob, g, c, z + (.06 * r if forma == "escudo" else 0), r * .62, simbolo, .05); emblema(ob, Face(g.o, g.u, -g.n, lado, 0, 1), c, z + (.06 * r if forma == "escudo" else 0), r * .62, simbolo, .05)


# ------------------------------------------------------------------ neve
def so_neve(sc):
    """NEVE=1: em vez da casa, fotografa onde a neve para (branco = virado para cima). Vira a máscara <casa>_neve.webp (neve_mascaras.py)."""
    mt = bpy.data.materials.new("neve"); mt.use_nodes = True; nt = mt.node_tree; nt.nodes.clear(); N = nt.nodes.new; L = nt.links.new
    g = N("ShaderNodeNewGeometry"); x = N("ShaderNodeSeparateXYZ"); L(g.outputs["Normal"], x.inputs[0])
    r = N("ShaderNodeMapRange"); r.interpolation_type = "SMOOTHSTEP"; r.inputs["From Min"].default_value = .18; r.inputs["From Max"].default_value = .62; L(x.outputs[2], r.inputs["Value"])
    e = N("ShaderNodeEmission"); L(r.outputs[0], e.inputs["Strength"]); o = N("ShaderNodeOutputMaterial"); L(e.outputs[0], o.inputs["Surface"])
    bpy.context.view_layer.material_override = mt; sc.view_settings.view_transform = "Raw"; sc.cycles.samples = 8; sc.cycles.use_denoising = False; sc.render.resolution_percentage = 50


# ------------------------------------------------------------------ foto
def tira_foto(ob, arq, W, H, topo, res=1.3333, sombra=True, vazio=None, margem=(1.6, 1.6, .6), amostras=96, sol=2.15, sem_sombra_em=None):
    """Fotografa com a câmera do jogo. Devolve a âncora (px da imagem onde fica o canto 0,0 do prédio)."""
    sc = bpy.context.scene; [M.fecha() for M in Malha.todas]; Malha.todas.clear()
    for (p, c, w, r) in ob.lampadas: d = bpy.data.lights.new("l", "POINT"); d.energy = w; d.color = c; d.shadow_soft_size = r; o = bpy.data.objects.new("l", d); sc.collection.objects.link(o); o.location = (p.x, -p.y, p.z * ZK)
    wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True; bg = next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.46, .55, .72, 1); bg.inputs[1].default_value = .40
    d = bpy.data.lights.new("sol", "SUN"); d.energy = sol; d.color = (1, .90, .74); d.angle = .06; o = bpy.data.objects.new("sol", d); sc.collection.objects.link(o); o.rotation_euler = V((-.34, .78 * 1, -.92)).to_track_quat("-Z", "Y").to_euler()
    L, D = m(W), m(H); sombra = sombra and not os.environ.get("NEVE")
    if sombra:                                                       # chão invisível que só recebe a sombra, do lado de fora
        me = bpy.data.meshes.new("ch"); q = 3.; vs = [(0, D), (L + q, D), (L + q, D + q), (0, D + q), (L, 0), (L + q, 0), (L + q, D), (L, D)]; me.from_pydata([(a, -b, 0) for a, b in vs], [], [[3, 2, 1, 0], [7, 6, 5, 4]]); c = bpy.data.objects.new("ch", me); sc.collection.objects.link(c); c.is_shadow_catcher = True
    t = 64 * T; pr = lambda x, y, z: ((x - y) * t, (x + y) * t / 2 - z * 46)
    mx, my, mz = margem; cant = [pr(x, y, z) for x in (-mx, L + mx) for y in (-my, D + my) for z in (0, topo + mz)]; x0, x1 = min(c[0] for c in cant), max(c[0] for c in cant); y0, y1 = min(c[1] for c in cant), max(c[1] for c in cant)
    w, h = int(math.ceil((x1 - x0) * res)), int(math.ceil((y1 - y0) * res)); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; e = 128 / (math.sqrt(2) / T); cam.ortho_scale = max(w, h) / res / e; cam.clip_end = 500; co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    el = math.radians(30); frente = V((-math.cos(el) / math.sqrt(2), math.cos(el) / math.sqrt(2), -math.sin(el))); co.rotation_euler = frente.to_track_quat("-Z", "Y").to_euler()
    dirx = V((1, 1, 0)).normalized(); cima = dirx.cross(frente).normalized(); alvo = dirx * (cx / e) - cima * (cy / e); co.location = alvo - frente * 120
    sc.render.engine = "CYCLES"; pf = bpy.context.preferences.addons["cycles"].preferences
    for t_ in ("OPTIX", "CUDA"):
        try: pf.compute_device_type = t_; pf.get_devices(); break
        except TypeError: continue
    for q in pf.devices: q.use = q.type != "CPU"
    sc.cycles.device = "GPU" if not os.environ.get("CPU") else "CPU"; sc.cycles.samples = amostras; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, 100; sc.view_settings.view_transform = "Standard"; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.render.filepath = arq; os.environ.get("NEVE") and so_neve(sc); bpy.ops.render.render(write_still=True)
    return [round(-x0 * res, 1), round(-y0 * res, 1), round(1 / res, 4)]
