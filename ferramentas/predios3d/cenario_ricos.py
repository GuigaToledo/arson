"""O que se colhe no mundo, em 3D: rochas com o metal à mostra (veios e pepitas, ou cristais), rocha vazia, árvores de madeira rara e o toco. Usado por cenario.py."""
from base import *
from base import _no
import __main__ as Cz, cenario_mato as M
hexa = lambda c: tuple((int(c[i:i + 2], 16) / 255) ** 2.2 for i in (1, 3, 5))
_g = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "data"); METAIS = {m["id"]: m for m in json.load(open(_g + "/metais.json", encoding="utf8"))}; MADEIRAS = {m["id"]: m for m in json.load(open(_g + "/madeiras.json", encoding="utf8"))}
CRISTAL = ("obsidiana", "draconio", "ecoita", "cronita", "umbrita", "glacita", "caosita")


def mat_metal(cor):
    mt = bpy.data.materials.new("metal"); mt.use_nodes = True; nt = mt.node_tree; p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); p.inputs["Base Color"].default_value = (*[min(1, c * 1.25 + .02) for c in cor], 1); p.inputs["Metallic"].default_value = .80; p.inputs["Roughness"].default_value = .32; p.inputs["Emission Color"].default_value = (*cor, 1); p.inputs["Emission Strength"].default_value = .22
    n = _no(nt, "ShaderNodeTexNoise"); g = _no(nt, "ShaderNodeNewGeometry"); nt.links.new(g.outputs["Position"], n.inputs["Vector"]); n.inputs["Scale"].default_value = 16; b = _no(nt, "ShaderNodeBump"); b.inputs["Strength"].default_value = .6; b.inputs["Distance"].default_value = .03; nt.links.new(n.outputs[0], b.inputs["Height"]); nt.links.new(b.outputs[0], p.inputs["Normal"]); return mt


def mat_cristal(cor, escuro=False):
    mt = bpy.data.materials.new("cristal"); mt.use_nodes = True; p = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); p.inputs["Base Color"].default_value = (*[min(1, c * 1.1 + .03) for c in cor], 1); p.inputs["Roughness"].default_value = .10; p.inputs["Specular IOR Level"].default_value = .9; p.inputs["Emission Color"].default_value = (*cor, 1); p.inputs["Emission Strength"].default_value = .30 if escuro else .55; p.inputs["Coat Weight"].default_value = .8; return mt


def cristal(mt, p, d, comp, r):
    """Prisma de seis lados com a ponta lapidada torta, como quartzo."""
    p, d = V(p), V(d).normalized(); u = d.cross(V((.3, .8, .2))).normalized(); w = d.cross(u); g = R.uniform(0, 1); an = [(u * math.cos(i * math.tau / 6 + g) + w * math.sin(i * math.tau / 6 + g)) * R.uniform(.8, 1.15) for i in range(6)]; vs = []; f = []
    for t, k in ((-.12, .92), (0, 1.), (.70, .86)):
        for a in an: vs.append(tuple(p + d * comp * t * (1 if t < .5 else R.uniform(.90, 1.08)) + a * r * k))
    vs.append(tuple(p + d * comp + an[0] * r * .25))
    for j in range(2):
        for i in range(6): k = (i + 1) % 6; f += [[j * 6 + i, j * 6 + k, j * 6 + 6 + k], [j * 6 + i, j * 6 + 6 + k, j * 6 + 6 + i]]
    f += [[12 + i, 12 + (i + 1) % 6, 18] for i in range(6)]; Cz.objeto("cristal", vs, f, mt)


def rocha(qual):
    k = sorted(METAIS).index(qual) if qual else 99; Cz.semente(900 + k % 3); vazia = not qual; mt = Cz.mat_pedra("cinza" if vazia else "verde"); L_ = 2.4; c = L_ / 2; V_ = []; h = .55 if vazia else 1.12
    for i, (w, d, hh) in enumerate([(1.05, .95, h), (.75, .7, h * .72), (.6, .65, h * .5)]): a = .9 + i * 2.3; q = .36 * (i > 0); V_.append(Cz.penhasco(mt, c + math.cos(a) * q, c + math.sin(a) * q, w, d, hh, 40 + (k % 3) * 7.1 + i * 2.3, R.uniform(0, 1.5), 3.4, .12, .32, .04, .5)[1])
    for i in range(6): a = R.uniform(0, 6.3); V_.append(Cz.seixo(mt, c + math.cos(a) * .72, c + math.sin(a) * .66, R.uniform(.06, .13), i * 3.3 + k))
    peg = Cz.casco(V_, .3)
    if qual:
        cor = hexa(METAIS[qual]["cor"]); R.seed(k * 11 + 5); P = np.concatenate(V_[:3]); de = P - [c, c, 0]; frente = P[(de[:, 0] + de[:, 1] > .12) & (P[:, 2] > .18)]; cima = P[(P[:, 2] > h * .55) & (de[:, 0] + de[:, 1] > -.25)]; fora = lambda p: V((p[0] - c, p[1] - c, .35 + p[2] * .5)).normalized()
        if qual in CRISTAL:
            m_ = mat_cristal(cor, qual == "obsidiana")
            for g in range(5):                                            # touceiras de cristais
                p = V(R.choice(cima if g < 3 else frente)); d = fora(p)
                for i in range(6): cristal(m_, p + V((R.gauss(0, .07), R.gauss(0, .07), -.02)), d + V((R.gauss(0, .38), R.gauss(0, .38), R.uniform(0, .5))), R.uniform(.20, .52) * (1.15 if i == 0 else .8), R.uniform(.035, .068))
        else:
            m_ = mat_metal(cor)
            for g in range(8):                                            # veios: pepitas em fila, subindo pela rachadura
                p = V(R.choice(frente if g < 6 else cima)); d = fora(p); lado = d.cross(Z).normalized() * R.uniform(-.6, .6) + Z * R.uniform(-1, 1)
                for i in range(7):
                    q = p + lado.normalized() * (i - 3) * .075; j = np.argmin(((P - tuple(q)) ** 2).sum(1)); q = P[j]; Cz.seixo(m_, q[0], q[1], R.uniform(.035, .085) * (1.2 - .12 * abs(i - 3)), g * 7 + i, (1, 1, .9), 7, .9 - 0); o = bpy.context.scene.collection.objects[-1]; o.location.z = (q[2] - .05) * ZK
    return (L_ * T, L_ * T), 1.9, peg


COPAS = {"salgueiro": "chorao", "pinho_gelo": "pinheiro", "cristalina": "pinheiro", "ebano": "escura", "umbral": "escura", "fim": "escura", "assombro": "morta", "cinzaviva": "morta"}


def luzes(s, n, cor, r=.045):
    mt = bpy.data.materials.new("luz"); mt.use_nodes = True; p = next(q for q in mt.node_tree.nodes if q.type == "BSDF_PRINCIPLED"); p.inputs["Base Color"].default_value = (*cor, 1); p.inputs["Emission Color"].default_value = (*[c * .7 + .3 for c in cor], 1); p.inputs["Emission Strength"].default_value = 2.2; s.frutos = (n, mt, r)


def rara(qual):
    cor = hexa(MADEIRAS[qual]["cor"]); m_ = max(cor); cor = tuple(max(.02, c / m_ * min(m_, .34)) for c in cor); tons = [mist(cor, (0, 0, 0), .15), cor, mist(cor, (1, 1, 1), .10), mist(cor, (.02, .05, .02), .45)]; sem = 300 + sorted(MADEIRAS).index(qual) * 7; tipo = COPAS.get(qual, "comum"); casca = mist((.10, .075, .055), cor, .22)
    fecha = M.Planta.fecha
    def com_frutos(s, centro, **k):                                      # frutos de luz pendurados na copa
        fecha(s, centro, **k); mt = bpy.data.materials.new("luz"); mt.use_nodes = True; p = next(q for q in mt.node_tree.nodes if q.type == "BSDF_PRINCIPLED"); p.inputs["Emission Color"].default_value = (*[min(1, c / max(cor) * .8 + .2) for c in cor], 1); p.inputs["Emission Strength"].default_value = 1.15
        pts = [q[0] for q in s.pontas] or [V((math.cos(i * 2.4) * 1.5 * (1 - i / 34), math.sin(i * 2.4) * 1.5 * (1 - i / 34), 1.2 + i * .15)) for i in range(32)]
        for i in range(26): q = R.choice(pts); e = V((q.x, q.y, 0)); e = e.normalized() * .22 if e.length > .05 else V(); r = R.uniform(.035, .06); n = 8; vs = []; Cz.objeto("fruto", [tuple(q + e + V((R.gauss(0, .02), R.gauss(0, .02), -.10)) + V((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))) * r + V((centro, centro, 0))) for b in np.linspace(-1.57, 1.57, n + 1) for a in np.arange(n) * math.tau / n], [[j * n + a, j * n + (a + 1) % n, (j + 1) * n + (a + 1) % n, (j + 1) * n + a] for j in range(n) for a in range(n)], mt, None, True)
    M.Planta.fecha = com_frutos
    try:
        if tipo == "chorao": return chorao(sem, tons, casca)
        if tipo == "pinheiro": return pinheiro_raro(sem, tons)
        if tipo == "escura": return M.frondosa(sem, tons, 3.4, 1.0, .36, casca, 0., 95)
        if tipo == "morta": return M.frondosa(sem, tons, 3.1, 1.02, .34, mist(casca, (.05, .05, .05), .5), 0., 34, .30)
        return M.frondosa(sem, tons, 3.0, 1.05, .30, casca)
    finally: M.Planta.fecha = fecha


def pinheiro_raro(sem, tons):
    velho = M.Planta.tons; M.Planta.tons = lambda s, n, cores, var=.22: velho(s, n, tons if len(cores) == 4 else cores, var)
    try: return M.pinheiro(sem, False, 6.2)
    finally: M.Planta.tons = velho


def chorao(sem, tons, casca):
    s = M.Planta(sem); cf = dict(niveis=2, filhos=[8, 5], abre=1.05, puxa=[.05, .07, .0], torce=[.10, .13, .15], comeca=[.55, .3], encolhe=.62, casca=casca); s.ramo((0, 0, -.05), (.06, -.05, 1), 3.2, .30, 0, cf); s.raizes(.32, 6, casca, .65); rz = s.rng; P0 = [q for q in s.pontas if q[0].z > 2.]
    s.copa(40, .22, .055, .10, tons, piso=2.4)
    for i in range(230):                                                 # ramos que caem até perto do chão
        p = V(R.choice(P0)[0]) + V((R.gauss(0, .14), R.gauss(0, .14), 0)); f = V((p.x, p.y, 0)); L_ = min(p.z - .35, R.uniform(1.1, 2.7)); n = int(L_ * 34); t = np.sort(rz.uniform(0, 1, n)); fo = np.array([f.x, f.y, 0]) * .12; q = np.array([tuple(p)]) + fo * np.sin(t * 1.6)[:, None] - np.stack([0 * t, 0 * t, L_ * t], 1) + np.stack([np.sin(t * 3 + i) * .04, np.cos(t * 3 + i) * .04, 0 * t], 1); s.folhas(q, rz.normal(size=(n, 3)) * .42 + [0, 0, -1.], .030, .13, s.tons(n, tons) * (.62 + .55 * (t[:, None] * .5 + min(1, f.length / 1.8) * .5)))
    return M.fim(s, 5.8, .36, 3.4)


def toco():
    s = M.Planta(7); casca = (.115, .082, .055); s.tubo([(0, 0, -.05), (0, 0, .12), (.01, 0, .34), (.02, 0, .46)], [.36, .31, .27, .265], casca, 26, .06); s.raizes(.30, 7, casca, .55); n = 26; a = np.arange(n) * math.tau / n
    ce = M.L0 / T / 2; mt = material('miolo', .9, (3, 20), .3, contraste=.3); k = 40
    for j in range(8): r = .272 * (1 - j / 8); an = np.arange(k) * math.tau / k; Cz.objeto('anel', [(ce + .02, ce, .468 + j * .002)] + [(ce + .02 + math.cos(a) * r, ce + math.sin(a) * r, .466 + j * .002) for a in an], [[0, 1 + i, 1 + (i + 1) % k] for i in range(k)], mt, [(.40, .27, .15) if j % 2 else (.24, .15, .08)] * (k + 1), False, [(0, 0, 0)] + [(math.cos(a) * r, math.sin(a) * r, 0) for a in an])
    return M.fim(s, .8, .1, 1.)


NOMES = {f"rocha_{q}": (lambda q=q: rocha(q)) for q in METAIS} | {"rocha_vazia": lambda: rocha(""), "rara_toco": toco} | {f"rara_{q}": (lambda q=q: rara(q)) for q in MADEIRAS}
