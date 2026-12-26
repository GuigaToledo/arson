# Peças que os monstros dividem sem ficarem iguais: esqueleto de duas pernas, mãos, pés, dentes, armas e jeitos de atacar.
from forja import *
E3 = lambda q, s: (q[0] * s, q[1], q[2])
def espelha(m, c, d, mat, preso, **k):
    """peça feita do lado +X, copiada para o outro; preso = junta sem o lado"""
    v, f = c.malha(d); m.liga(v, f, mat, preso=preso + ".e", **k); m.liga(v * (-1, 1, 1), f[:, ::-1], mat, preso=preso + ".d", **k)
def bipede(m, q):
    """q: bacia, lombo, peito, pesc(oço), cab(eça), om(bro), co(tovelo), pu(lso), qd (quadril), jo(elho), to(rnozelo), pt (ponta do pé); raios em q['r']. Devolve os pesos"""
    m.junta("bacia", q["bacia"]); m.junta("lombo", q["lombo"], "bacia"); m.junta("peito", q["peito"], "lombo"); m.junta("cabeca", q["pesc"], "peito"); m.junta("queixo", q.get("queixo", q["cab"]), "cabeca")
    m.par("braco", q["om"], "peito"); m.par("ante", q["co"], "braco"); m.par("mao", q["pu"], "ante"); m.par("coxa", q["qd"], "bacia"); m.par("canela", q["jo"], "coxa"); m.par("pe", q["to"], "canela")
    b, l, p, n, h = [np.array(q[k], float) for k in ("bacia", "lombo", "peito", "pesc", "cab")]; r = q["r"]; S = {"bacia": (b, b - (0, 0, .06), r[0]), "lombo": (l - (0, 0, .05), l + (0, 0, .03), r[1]), "peito": (p - (0, 0, .06), p + (n - p) * .5, r[2]), "cabeca": (n + (h - n) * .35, h, r[3])}
    for s, L in ((1, ".e"), (-1, ".d")):
        Q = {k: np.array(E3(q[k], s), float) for k in ("om", "co", "pu", "qd", "jo", "to", "pt")}; S.update({"braco" + L: (Q["om"], Q["co"], r[4]), "ante" + L: (Q["co"], Q["pu"], r[5]), "mao" + L: (Q["pu"], Q["pu"] + (Q["pu"] - Q["co"]) * .4, r[5]), "coxa" + L: (Q["qd"] + (Q["jo"] - Q["qd"]) * .25, Q["jo"], r[6]), "canela" + L: (Q["jo"], Q["to"], r[7]), "pe" + L: (Q["to"], Q["pt"], r[7])})
    return S
def mao(m, pu, s, P, U, garra=1., grosso=1., dedos=4, punho=False, lados=("e", "d")):
    """mão ossuda com garras, no tamanho s; punho = fechada, para segurar arma"""
    c = Campo((-.12, -.24, -.34), (.18, .16, .09), .0042); k = c; F = lambda *a, **q: k.linha(*a, m=False, **q); G = grosso
    g = une(.02, k.eli((.03, -.025, -.055), (.030 * G, .045, .055), False), k.cap((0, 0, .01), (.02, -.01, -.03), .024 * G, .028 * G, False)); un = np.full(g.shape, 9., "f4"); passo = .108 / max(1, dedos - 1)
    for i in range(dedos):
        y = -.075 + i * passo; x = .035 - abs(i - 1.3) * .006; L = 1. - .12 * abs(i - 1.2)
        a, b, e, u = ((x, y + .012, -.085), (x + .028, y - .008, -.145), (x + .008, y - .022, -.145 - .055 * L), (x - .022, y - .036, -.145 - .098 * L)) if not punho else ((x, y + .010, -.085), (x + .010, y, -.125), (x - .030, y - .003, -.138), (x - .045, y - .003, -.105))
        g = uni(g, F([a, b, e, u], [.0165 * G, .0140 * G, .0128 * G, .0105 * G]), .010); g = uni(g, k.eli(b, (.0158 * G,) * 3, False), .006); u = np.array(u)
        if garra: un = np.minimum(un, k.curva([u, u + (-.012, -.008, -.018), u + np.array((-.034, -.012, -.045)) * garra], .0095 * G, .0012, False) if not punho else k.curva([u, u + (.006, 0, .012), u + (.012, 0, .02)], .008 * G, .001, False))
    po = [(.02, -.05, -.04), (-.005, -.095, -.07), (-.02, -.115, -.115)] if not punho else [(.02, -.05, -.05), (-.015, -.085, -.085), (-.045, -.06, -.115)]
    g = uni(g, F(po, [.018 * G, .016 * G, .0115 * G]), .012); u = np.array(po[-1])
    if garra: un = np.minimum(un, k.curva([u, u + (-.01, -.01, -.02), u + np.array((-.025, -.005, -.05)) * (garra if not punho else .4)], .009 * G, .001, False))
    for l in lados:
        e = 1 if l == "e" else -1
        for dd, mt in ((g, P), (un, U)):
            v, f = c.malha(dd)
            if len(v): v = (v * s + pu) * (e, 1, 1); m.liga(v, f if e > 0 else f[:, ::-1], mt, preso="mao." + l, amassa=.001 if mt is P else 0)
def dentes(m, c, cen, rx, ry, z, n, L, r, mat, preso, abre=1.25, cresce=None, sinal=-1, torto=.006, seed=5, grandes=(), ganho=1.6):
    """arcada em volta de cen: dente i tem raio r e comprimento L (min, max), para baixo (sinal=-1) ou para cima"""
    R = np.random.RandomState(seed); d = np.full(c.X.shape, 9., "f4")
    for i in range(n):
        a = -abre + 2 * abre * i / max(1, n - 1) + R.uniform(-.04, .04); x, y = rx * sin(a), -ry * cos(a); l = R.uniform(*L) * (ganho if i in grandes or n - 1 - i in grandes else 1); p = np.array((cen[0] + x, cen[1] + y, cen[2] + z)); t = R.uniform(-torto, torto, 2)
        d = np.minimum(d, c.cap(p, p + (x * .04 + t[0], -.004 + t[1], sinal * l), r, r * .16, False))
    m.peca(c, d, mat, preso=preso, amassa=0); return d
def haste(m, pts, rs, mat, preso, seg=10, no=.0, seed=2):
    """cabo, corda, chifre ou osso comprido: tubo pela lista de pontos"""
    pts = np.array(pts, float); rs = np.array(rs if hasattr(rs, "__len__") else [rs] * len(pts), float); R = np.random.RandomState(seed); v = []; f = []; up = np.array((0., 0, 1)); n = len(pts)
    for i in range(n):
        t = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]; t = t / (np.linalg.norm(t) + 1e-9); a = np.cross(t, up if abs(t[2]) < .95 else (1., 0, 0)); a /= np.linalg.norm(a); b = np.cross(t, a)
        for j in range(seg): w = 2 * pi * j / seg; v.append(pts[i] + (a * cos(w) + b * sin(w)) * rs[i] * (1 + no * R.uniform(-1, 1)))
    for i in range(n - 1):
        for j in range(seg): p, q, r, s_ = i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j; f += [(p, q, r), (p, r, s_)]
    for i0, o in ((0, 1), ((n - 1) * seg, -1)): v.append(pts[0] if i0 == 0 else pts[-1]); z = len(v) - 1; f += [((z, i0 + (j + 1) % seg, i0 + j) if o > 0 else (z, i0 + j, i0 + (j + 1) % seg)) for j in range(seg)]
    return m.liga(np.array(v), np.array(f)[:, ::-1], mat, preso=preso)
# ---------------------------------------------------------------- jeitos de se mexer. B = pose de guarda do bicho
def P_(B, **q): r = dict(B); r.update({n.replace("_", "."): v for n, v in q.items()}); return r
def soma(B, **q):
    r = dict(B)
    for n, v in q.items():
        n = n.replace("_", "."); r[n] = v if n == "chao" else tuple(np.array(B.get(n, (0, 0, 0)), float) + v)
    return r
def respira(B, u, f=1.):
    w = 2 * pi * u; s, c = sin(w), cos(w); return soma(B, peito=(3 * s * f, 0, 1.5 * c * f), cabeca=(-3 * s * f, 2 * c * f, 5 * s * f), queixo=(4 * max(0, sin(2 * w)) * f, 0, 0), braco_e=(2 * s * f, 2.5 * s * f, 0), braco_d=(-2 * s * f, -2.5 * s * f, 0), ante_e=(-4 * s * f, 0, 0), ante_d=(4 * s * f, 0, 0), raiz=(.006 * s * f, 0, 0))
def anda(B, u, passo=30, braco=28, joelho=36, gira=8, tomba=4, manca=0.):
    w = 2 * pi * u; s, c = sin(w), cos(w); d = 1 - manca
    return soma(B, bacia=(0, tomba * s, gira * s), lombo=(3, 0, -gira * .5 * s), peito=(4, -tomba * .7 * s, -gira * s), cabeca=(-4, 0, gira * .6 * s), coxa_e=(-passo * s, 0, 0), coxa_d=(passo * s * d, 0, 0), canela_e=(6 + joelho * max(0, c), 0, 0), canela_d=(6 + joelho * max(0, -c) * d, 0, 0), pe_e=(passo * .5 * s, 0, 0), pe_d=(-passo * .5 * s * d, 0, 0), braco_e=(braco * s, 0, 0), braco_d=(-braco * s, 0, 0), ante_e=(-8 - 8 * s, 0, 0), ante_d=(-8 + 8 * s, 0, 0))
def garrada(B, u):
    a = soma(B, bacia=(0, 0, 22), lombo=(-6, 0, 12), peito=(-10, 0, 20), cabeca=(4, 0, -36), queixo=(14, 0, 0), braco_d=(-74, -34, 0), ante_d=(-40, 0, 0), braco_e=(-24, 6, 0), coxa_e=(-22, 0, 0), canela_e=(24, 0, 0), coxa_d=(16, 0, 0)); b = soma(B, bacia=(8, 0, -22), lombo=(8, 0, -14), peito=(14, 0, -24), cabeca=(-20, 0, 34), queixo=(24, 0, 0), braco_d=(-76, 18, 0), ante_d=(18, 0, 0), braco_e=(30, 10, 0), coxa_e=(-34, 0, 0), canela_e=(30, 0, 0), coxa_d=(28, 0, 0), raiz=(0, -.08, 0)); return chaves([(0, B), (.33, a), (.55, b), (.72, b), (1, B)], u)
def esmaga(B, u):
    """as duas mãos (ou a arma) sobem acima da cabeça e descem"""
    a = soma(B, lombo=(-14, 0, 0), peito=(-20, 0, 0), cabeca=(4, 0, 0), queixo=(20, 0, 0), braco_e=(-158, 10, 0), braco_d=(-158, -10, 0), ante_e=(-20, 0, 0), ante_d=(-20, 0, 0), coxa_e=(-8, 0, 0), coxa_d=(10, 0, 0)); b = soma(B, bacia=(16, 0, 0), lombo=(20, 0, 0), peito=(26, 0, 0), cabeca=(-40, 0, 0), queixo=(28, 0, 0), braco_e=(-58, 6, 0), braco_d=(-58, -6, 0), ante_e=(10, 0, 0), ante_d=(10, 0, 0), coxa_e=(-38, 0, 0), coxa_d=(-22, 0, 0), canela_e=(40, 0, 0), canela_d=(34, 0, 0), raiz=(0, -.06, 0)); return chaves([(0, B), (.4, a), (.58, b), (.78, b), (1, B)], u)
def cortada(B, u):
    """golpe de arma da mão direita, de cima e de lado"""
    a = soma(B, bacia=(0, 0, 18), lombo=(-8, 0, 10), peito=(-10, 0, 22), cabeca=(4, 0, -34), queixo=(10, 0, 0), braco_d=(-140, -26, 0), ante_d=(-46, 0, 0), braco_e=(-30, 8, 0), coxa_e=(-18, 0, 0), canela_e=(20, 0, 0)); b = soma(B, bacia=(10, 0, -20), lombo=(12, 0, -12), peito=(18, 0, -28), cabeca=(-26, 0, 38), queixo=(24, 0, 0), braco_d=(-52, 22, 0), ante_d=(6, 0, 0), braco_e=(26, 12, 0), coxa_e=(-38, 0, 0), canela_e=(34, 0, 0), coxa_d=(26, 0, 0), raiz=(0, -.08, 0)); return chaves([(0, B), (.36, a), (.55, b), (.75, b), (1, B)], u)
def estoca(B, u):
    a = soma(B, bacia=(0, 0, 30), peito=(-4, 0, 24), cabeca=(2, 0, -48), braco_d=(34, -8, 0), ante_d=(-52, 0, 0), coxa_e=(-20, 0, 0), canela_e=(20, 0, 0)); b = soma(B, bacia=(10, 0, -22), lombo=(8, 0, -10), peito=(16, 0, -26), cabeca=(-22, 0, 44), queixo=(24, 0, 0), braco_d=(-72, 8, 0), ante_d=(12, 0, 0), braco_e=(30, 10, 0), coxa_e=(-44, 0, 0), canela_e=(38, 0, 0), coxa_d=(34, 0, 0), raiz=(0, -.14, 0)); return chaves([(0, B), (.35, a), (.52, b), (.72, b), (1, B)], u)
def morde(B, u):
    a = soma(B, lombo=(-10, 0, 0), peito=(-14, 0, 0), cabeca=(-10, 0, 0), queixo=(32, 0, 0), braco_e=(-26, -26, 0), braco_d=(-26, 26, 0), coxa_e=(12, 0, 0)); b = soma(B, bacia=(14, 0, 0), lombo=(18, 0, 0), peito=(24, 0, 0), cabeca=(-26, 0, 0), queixo=(4, 0, 0), braco_e=(-62, 10, 0), braco_d=(-62, -10, 0), ante_e=(-24, 0, 0), ante_d=(-24, 0, 0), coxa_e=(-40, 0, 0), canela_e=(36, 0, 0), coxa_d=(24, 0, 0), raiz=(0, -.14, 0)); return chaves([(0, B), (.36, a), (.56, b), (.74, b), (1, B)], u)
def pisao(B, u):
    a = soma(B, bacia=(-6, 8, 0), lombo=(-6, 0, 0), peito=(6, 0, 10), coxa_e=(-86, 0, 0), canela_e=(70, 0, 0), braco_e=(24, -22, 0), braco_d=(-34, 26, 0)); b = soma(B, bacia=(10, 0, 0), lombo=(10, 0, 0), peito=(18, 0, 0), cabeca=(-22, 0, 0), queixo=(22, 0, 0), coxa_e=(-30, 0, 0), canela_e=(26, 0, 0), braco_e=(16, 24, 0), braco_d=(16, -24, 0)); return chaves([(0, B), (.42, a), (.58, b), (.76, b), (1, B)], u)
def ruge(B, u):
    a = soma(B, lombo=(-10, 0, 0), peito=(-18, 0, 0), cabeca=(-10, 0, 0), queixo=(28, 0, 0), braco_e=(-14, -42, 0), braco_d=(-14, 42, 0), ante_e=(-48, 0, 0), ante_d=(-48, 0, 0)); return chaves([(0, B), (.42, a), (.8, mist(a, B, .15)), (1, B)], u)
def conjura(B, u):
    a = soma(B, peito=(8, 0, 0), cabeca=(-4, 0, 0), braco_e=(-40, 14, 0), braco_d=(-40, -14, 0), ante_e=(-70, 0, 0), ante_d=(-70, 0, 0)); b = soma(B, lombo=(-6, 0, 0), peito=(-14, 0, 0), cabeca=(-14, 0, 0), queixo=(24, 0, 0), braco_e=(-112, -22, 0), braco_d=(-112, 22, 0), ante_e=(-22, 0, 0), ante_d=(-22, 0, 0)); return chaves([(0, B), (.35, a), (.62, b), (.82, b), (1, B)], u)
def apanha(B, u): return mist(B, soma(B, lombo=(-14, 0, 8), peito=(-16, 0, 14), cabeca=(-6, 0, 22), queixo=(20, 0, 0), braco_e=(-24, -20, 0), braco_d=(-30, 22, 0)), .55 + .45 * (1 - u))
def morre(B, u, frente=False):
    Z = {n: (0, 0, 0) for n in B}
    if frente: c = soma(B, bacia=(26, 0, 0), lombo=(14, 0, 6), peito=(14, 0, 8), cabeca=(20, 0, 16), coxa_e=(-50, 0, 0), coxa_d=(-40, 0, 0), canela_e=(88, 0, 0), canela_d=(80, 0, 0)); f = P_(Z, bacia=(84, 0, 6), peito=(4, 0, 4), cabeca=(-10, 0, 46), braco_e=(-60, -46, 0), braco_d=(16, 34, 0), ante_e=(-24, 0, 0), coxa_e=(8, -12, 0), coxa_d=(-6, 12, 0), canela_e=(8, 0, 0), canela_d=(24, 0, 0))
    else: c = soma(B, bacia=(-28, 0, 8), lombo=(-10, 0, 0), peito=(-4, 0, 8), cabeca=(-10, 0, 16), queixo=(20, 0, 0), coxa_e=(-40, 0, 0), coxa_d=(-20, 0, 0), canela_e=(58, 0, 0), canela_d=(48, 0, 0), braco_e=(-46, -28, 0), braco_d=(-36, 28, 0)); f = P_(Z, bacia=(-86, 0, 8), lombo=(-4, 0, 0), cabeca=(6, 0, 34), queixo=(26, 0, 0), coxa_e=(-26, -14, 0), coxa_d=(-6, 14, 0), canela_e=(42, 0, 0), canela_d=(14, 0, 0), braco_e=(8, -44, 0), braco_d=(14, 38, 0), ante_e=(-12, 0, 0), ante_d=(-8, 0, 0))
    return chaves([(0, B), (.35, c), (.75, f), (1, f)], u)
def jeito(B, idle=1., anda_=None, punch=garrada, kick=morde, cast=ruge, frente=False):
    """devolve a função de poses do monstro"""
    def pose(an, u):
        if an == "idle": return respira(B, u, idle)
        if an == "walk": return anda(B, u, **(anda_ or {}))
        if an == "death": return morre(B, u, frente)
        return {"punch": punch, "kick": kick, "cast": cast, "damage": apanha}[an](B, u)
    return pose
def membros(k, q, mb=1., mp=1., seco=0.):
    """braços e pernas com músculo; mb/mp = grossura, seco = quanto o osso aparece nas juntas"""
    A = {n: np.array(q[n], float) for n in ("om", "co", "pu", "qd", "jo", "to", "pt")}; ent = lambda a, b, t, dx=0, dy=0, dz=0: tuple(A[a] + (A[b] - A[a]) * t + (dx, dy, dz)); f = 1 - .35 * seco
    b = une(.03, k.linha([A["om"], ent("om", "co", .45), A["co"]], [.068 * mb, .060 * mb * f, .040 * mb]), k.eli(ent("om", "co", .12), (.075 * mb,) * 3), k.eli(ent("om", "co", .55, 0, -.018 * mb), (.040 * mb * f, .042 * mb * f, .085)), k.eli(ent("om", "co", .5, 0, .020 * mb), (.040 * mb * f, .040 * mb * f, .10)))
    b = une(.02, b, k.linha([A["co"], ent("co", "pu", .35), A["pu"]], [.041 * mb, .048 * mb * f, .027 * mb]), k.eli(ent("co", "pu", .28, .006, .004), (.042 * mb * f, .040 * mb * f, .085)), k.eli(A["co"] + (0, .016, 0), (.030 * mb, .028 * mb, .034)))
    p = une(.035, k.linha([A["qd"], ent("qd", "jo", .5), A["jo"]], [.095 * mp, .080 * mp * f, .050 * mp]), k.eli(ent("qd", "jo", .5, .012, -.028 * mp), (.058 * mp * f, .055 * mp * f, .15)), k.eli(ent("qd", "jo", .5, -.01, .030 * mp), (.052 * mp * f, .050 * mp * f, .14)), k.eli(A["jo"] + (0, -.022 * mp, 0), (.042 * mp, .034 * mp, .048)))
    p = une(.022, p, k.linha([A["jo"], ent("jo", "to", .35), A["to"]], [.048 * mp, .050 * mp * f, .030 * mp]), k.eli(ent("jo", "to", .3, 0, .030 * mp), (.040 * mp * f, .042 * mp * f, .10)))
    m_ = A["to"] * .4 + A["pt"] * .6; p = une(.022, p, k.linha([A["to"], (m_[0], m_[1], m_[2] + .02), A["pt"]], [.036 * mp, .040 * mp, .030 * mp], ach=(2, 1.2)), k.eli(A["to"] + (0, .035, -.045), (.030 * mp, .036 * mp, .038 * mp))); return b, p
def dedos_pe(k, d, pt, n=5, larg=.085, L=.05, r=.014, junta=.004):
    for i in range(n):
        x = pt[0] + (i / (n - 1) - .42) * larg; g = r * (1.35 if i == 0 else 1); d = uni(d, k.linha([(x, pt[1] + .02, pt[2] + .004), (x * 1.0 + (x - pt[0]) * .15, pt[1] - L * (.75 + .5 * (1 - i / n)), pt[2] - .008)], [g, g * .8]), junta)
    return d
def leva(m, i0, de, para, esc=1., gira=0.):
    """pega as peças feitas a partir da i0 e as leva do ponto `de` para o ponto `para`, no tamanho esc (número ou 3 números); gira = inclinação em graus (x)"""
    a = math.radians(gira); R = np.array([[1, 0, 0], [0, cos(a), -sin(a)], [0, sin(a), cos(a)]])
    for o in m.pecas[i0:]: o["v"] = ((o["v"] - np.array(de)) * np.array(esc)) @ R.T + np.array(para)
def folha(k, s, grosso):
    """pano de espessura constante em volta de s = 0, mesmo onde as pregas são íngremes"""
    g = np.sqrt(sum(q * q for q in np.gradient(s, k.h))); return np.abs(s) / np.clip(g, .5, 12) - max(grosso, k.h * .78)
def saiote(m, k, cz, topo, fim, rx, ry, cy, mat, S, ondas=7, abre=.35, rasgo=.05, grosso=.006, preso_extra=None, seed=1):
    """pano em volta da cintura, do topo até fim, com pregas e barra rasgada"""
    an = np.arctan2(k.X, -k.Y); f = np.clip(topo - k.Z, 0, 2); ond = (.006 + .03 * f) * np.sin(an * ondas + seed) + .005 * np.sin(an * ondas * 2.3 + 2 + k.Z * 9); r = np.sqrt((k.X / (rx + abre * f)) ** 2 + ((k.Y - cy) / (ry + abre * .85 * f)) ** 2)
    d = folha(k, (r - 1) * (rx + ry) * .5 - ond, grosso); barra = fim + rasgo * (np.sin(an * 3 + seed) + .8 * np.sin(an * 11 + 2 * seed) + .5 * np.sin(an * 23)); return m.peca(k, np.maximum(np.maximum(d, k.Z - topo), barra - k.Z), mat, S, amassa=.006, esc=26, macio=.06)
def segs_saia(q, rb=.16, rc=.10, fim=.7):
    b = np.array(q["bacia"]); S = {"bacia": (b + (0, 0, .06), b - (0, 0, .04), rb)}
    for s, l in ((1, ".e"), (-1, ".d")): a, j = np.array(E3(q["qd"], s)), np.array(E3(q["jo"], s)); S["coxa" + l] = (a + (j - a) * .45, a + (j - a) * (fim + .35), rc)
    return S
def pelos(m, linha, comp, n, cores, preso, raio=.04, larg=.0055, cai=.9, seed=6, fora=None, segs=None):
    """tufos de pelo ao longo de uma lista de pontos: cada tufo é uma lâmina fina que cai"""
    R = np.random.RandomState(seed); linha = np.array(linha); cen = linha.mean(0) if fora is None else np.array(fora); V = [[], [], []]; F = [[], [], []]
    for _ in range(n):
        b = linha[R.randint(len(linha))] + R.normal(0, 1, 3) * raio * .5; o = b - cen; o[2] *= .3; o /= np.linalg.norm(o) + 1e-9; o = o + R.normal(0, .35, 3); L = comp * R.uniform(.6, 1.3); la = np.cross(o, (0, 0, 1.)); la /= np.linalg.norm(la) + 1e-9; q = R.randint(3); i0 = len(V[q]); w = larg * R.uniform(.7, 1.4)
        for t in (0, .35, .7, 1): p = b + o * L * t * (1 - .35 * t) + np.array((0, 0, -cai)) * L * t * t; ww = w * (1.05 - t); V[q] += [p - la * ww, p + la * ww, p + o * ww * .8 + (0, 0, ww * .6)]
        for i in range(3):
            for j in range(3): a, c = i0 + i * 3 + j, i0 + i * 3 + (j + 1) % 3; F[q] += [(a, c, c + 3), (a, c + 3, a + 3)]
    for q in range(3):
        if V[q]: m.liga(np.array(V[q]), np.array(F[q]), liso("pelo%s%d" % (preso, q), cores[q], .75, cor2=cores[1], esc=40), segs, preso if not segs else None, macio=.05)
def caveirinha(m, preso, cor="#b9a97e"):
    """crânio humano de 16 cm, com a base em 0,0,0; use leva() para pôr no lugar"""
    c = Campo((-.10, -.13, -.11), (.10, .12, .12), .0045); k = c; h = une(.02, k.eli((0, .015, .035), (.068, .082, .068)), k.eli((0, -.040, -.020), (.050, .045, .045))); h = uni(h, k.linha([(.028, -.074, -.018), (.056, -.040, -.012), (.064, .01, -.005)], [.010, .012, .008]), .010); h = tira(h, k.eli((.026, -.080, .006), (.018, .026, .016)), .006); h = tira(h, k.eli((.006, -.088, -.024), (.007, .02, .012)), .003); h = tira(h, k.eli((.052, -.034, -.050), (.016, .03, .02)), .008)
    for i in range(6): x = .004 + i * .0085; h = uni(h, k.cap((x, -.080 + 7 * x * x, -.048), (x, -.080 + 7 * x * x, -.072), .0048, .0038), .003)
    j = une(.01, k.linha([(.054, .0, -.050), (.048, -.020, -.092), (.024, -.070, -.098), (0, -.078, -.096)], [.009, .011, .012, .013])); m.peca(c, np.minimum(h, j), liso("cav" + preso, cor, .55, cor2="#4e3d20", esc=35, relevo=.7), preso=preso, amassa=.0015, esc=50)
def pelos_em(m, v, W, I, comp, cores, larg=.0065, cai=.9, seed=2, arrepio=.35):
    """pelo sobre a pele: um tufo em cada vértice sorteado, preso com o mesmo peso do vértice"""
    R = np.random.RandomState(seed); cen = np.stack([v[:, 0] * 0, v[:, 1] * 0 + .05, v[:, 2]], 1); i_ = np.array(I); p0 = v[i_]; from_ = p0 - cen[i_]
    lado = np.abs(p0[:, 0]) > .30; ex = np.stack([np.sign(p0[:, 0]) * .8, np.zeros(len(p0)), np.zeros(len(p0))], 1); n = np.where(lado[:, None], from_ * (.3, 1.6, 0) + ex * .12, from_); n[:, 2] = .05; n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9; n += R.normal(0, arrepio, n.shape); L = comp * R.uniform(.6, 1.3, len(p0)); la = np.cross(n, (0, 0, 1.)); la /= np.linalg.norm(la, axis=1)[:, None] + 1e-9; w = larg * R.uniform(.7, 1.4, len(p0)); an = []
    for t in (0, .35, .7, 1): p = p0 + n * (L * t * (1 - .45 * t))[:, None] + np.array((0, 0, -cai)) * (L * t * t)[:, None]; ww = (w * (1.05 - t))[:, None]; an += [p - la * ww, p + la * ww, p + n * ww * .8 + (0, 0, .003)]
    V = np.stack(an, 1); g = R.randint(3, size=len(p0)); base = np.array([(a, c, c + 3, a, c + 3, a + 3) for i in range(3) for j in range(3) for a, c in [(i * 3 + j, i * 3 + (j + 1) % 3)]]).reshape(-1, 3)
    for q in range(3):
        s = np.flatnonzero(g == q); f = (base[None] + (np.arange(len(s)) * 12)[:, None, None]).reshape(-1, 3); m.liga(V[s].reshape(-1, 3), f, liso("pel%d%s" % (q, cores[q][1:]), cores[q], .8, cor2=cores[1], esc=40), preso="peito"); m.pecas[-1]["W"] = np.repeat(W[i_[s]], 12, 0)
