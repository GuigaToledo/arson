"""Cenário do mundo em 3D: maciços de rocha que enchem exatamente os tiles bloqueados, pedras soltas, árvores e mato.
uso: blender -b --factory-startup --python cenario.py -- <pasta de saída> <nome,nome...|grupo>   (CPU=1 usa só o processador; NUCLEOS=n)
Cada peça sai como <nome>.png + <nome>.json: âncora (px da imagem no meio da base), escala e a pegada (polígono em tiles, a partir da âncora) que vira a colisão."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base as Bs
from base import *
from base import _no
PH = os.environ.get("POLYHAVEN", "E:/Claude Jobs/modelos-cc0/polyhaven"); RNG = np.random.default_rng(1)
BIOMA = {   # cor da pedra (multiplica a foto), do que cobre o alto, quanto cobre
    "verde": ((1.75, 1.72, 1.66), (.055, .095, .022), .62), "neve": ((1.45, 1.6, 1.85), (.86, .92, 1.0), .80), "cinza": ((.72, .64, .66), (.10, .085, .085), .30), "terra": ((2.0, 1.55, 1.12), (.23, .155, .085), .35)}


def semente(k): R.seed(k); globals()["RNG"] = np.random.default_rng(k)
UM = V((1, 1, 1))


def liga(nt): return nt.links.new


def objeto(nome, v, f, mat, cor=None, liso=False, loc=None):
    """v em metros do jogo (x, y, z); f lista de faces ou array (n, 3 ou 4)."""
    v = np.asarray(v, np.float64); w = np.empty_like(v); w[:, 0] = v[:, 0]; w[:, 1] = -v[:, 1]; w[:, 2] = v[:, 2] * ZK; f = np.asarray(f, np.int32)[:, ::-1]
    me = bpy.data.meshes.new(nome); n, k = f.shape; me.vertices.add(len(w)); me.vertices.foreach_set("co", w.astype(np.float32).ravel()); me.loops.add(n * k); me.loops.foreach_set("vertex_index", f.ravel()); me.polygons.add(n); me.polygons.foreach_set("loop_start", np.arange(n, dtype=np.int32) * k)
    if liso: me.polygons.foreach_set("use_smooth", np.ones(n, bool))
    if cor is not None: a = me.attributes.new("cor", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.concatenate([np.asarray(cor, np.float32), np.ones((len(w), 1), np.float32)], 1).ravel())
    if loc is not None: a = me.attributes.new("loc", "FLOAT_VECTOR", "POINT"); a.data.foreach_set("vector", np.asarray(loc, np.float32).ravel())
    me.update(calc_edges=True); me.materials.append(mat); o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); return o


# ------------------------------------------------------------------ pedra
def mat_pedra(bio):
    cor, alto, quanto = BIOMA[bio]; mt = bpy.data.materials.new("pedra_" + bio); mt.use_nodes = True; nt = mt.node_tree; L = liga(nt); p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); p.inputs["Roughness"].default_value = .92; p.inputs["Specular IOR Level"].default_value = .25
    g = _no(nt, "ShaderNodeNewGeometry"); im = bpy.data.images.load(PH + "/boulder_01/textures/boulder_01_diff_1k.jpg", check_existing=True)
    def foto(esc, des):
        mp = _no(nt, "ShaderNodeMapping"); L(g.outputs["Position"], mp.inputs[0]); mp.inputs["Scale"].default_value = (esc,) * 3; mp.inputs["Location"].default_value = des; mp.inputs["Rotation"].default_value = (.3, .2, .5)
        t = _no(nt, "ShaderNodeTexImage", image=im, projection="BOX", projection_blend=.35); L(mp.outputs[0], t.inputs[0]); return t.outputs[0]
    a, b = foto(.31, (.1, .3, .2)), foto(.83, (.6, .1, .7)); mx = _no(nt, "ShaderNodeMix", data_type="RGBA", blend_type="OVERLAY"); mx.inputs[0].default_value = .55; L(a, mx.inputs[6]); L(b, mx.inputs[7])
    cz = _no(nt, "ShaderNodeHueSaturation"); cz.inputs["Saturation"].default_value = .55; cz.inputs["Value"].default_value = 1.; L(mx.outputs[2], cz.inputs["Color"])
    # contraste e manchas grandes
    n1 = _no(nt, "ShaderNodeTexNoise"); L(g.outputs["Position"], n1.inputs["Vector"]); n1.inputs["Scale"].default_value = .55; n1.inputs["Detail"].default_value = 5; r1 = _no(nt, "ShaderNodeMapRange"); L(n1.outputs[0], r1.inputs[0]); r1.inputs[1].default_value = .3; r1.inputs[2].default_value = .7; r1.inputs[3].default_value = .72; r1.inputs[4].default_value = 1.32
    pt = _no(nt, "ShaderNodeMapRange"); L(g.outputs["Pointiness"], pt.inputs[0]); pt.inputs[1].default_value = .42; pt.inputs[2].default_value = .57; pt.inputs[3].default_value = .30; pt.inputs[4].default_value = 1.55
    mu = _no(nt, "ShaderNodeMath", operation="MULTIPLY"); L(r1.outputs[0], mu.inputs[0]); L(pt.outputs[0], mu.inputs[1])
    vm = _no(nt, "ShaderNodeVectorMath", operation="MULTIPLY"); L(cz.outputs[0], vm.inputs[0]); vm.inputs[1].default_value = cor; vs = _no(nt, "ShaderNodeVectorMath", operation="SCALE"); L(vm.outputs[0], vs.inputs[0]); L(mu.outputs[0], vs.inputs["Scale"])
    # o que se deita em cima: musgo, neve, cinza ou terra
    sn = _no(nt, "ShaderNodeSeparateXYZ"); L(g.outputs["Normal"], sn.inputs[0]); n2 = _no(nt, "ShaderNodeTexNoise"); L(g.outputs["Position"], n2.inputs["Vector"]); n2.inputs["Scale"].default_value = 2.1; n2.inputs["Detail"].default_value = 8; n2.inputs["Roughness"].default_value = .7
    so = _no(nt, "ShaderNodeMath", operation="MULTIPLY_ADD"); L(n2.outputs[0], so.inputs[0]); so.inputs[1].default_value = .95; L(sn.outputs[2], so.inputs[2]); rr = _no(nt, "ShaderNodeMapRange"); L(so.outputs[0], rr.inputs[0]); rr.inputs[1].default_value = 1.62 - quanto * .55; rr.inputs[2].default_value = 1.78 - quanto * .55
    n3 = _no(nt, "ShaderNodeTexNoise"); L(g.outputs["Position"], n3.inputs["Vector"]); n3.inputs["Scale"].default_value = 11.; n3.inputs["Detail"].default_value = 4; r3 = _no(nt, "ShaderNodeMapRange"); L(n3.outputs[0], r3.inputs[0]); r3.inputs[1].default_value = .3; r3.inputs[2].default_value = .7; r3.inputs[3].default_value = .55 if bio != "neve" else .9; r3.inputs[4].default_value = 1.5 if bio != "neve" else 1.06
    va = _no(nt, "ShaderNodeVectorMath", operation="SCALE"); va.inputs[0].default_value = alto; L(r3.outputs[0], va.inputs["Scale"]); fim = _no(nt, "ShaderNodeMix", data_type="RGBA"); L(rr.outputs[0], fim.inputs[0]); L(vs.outputs[0], fim.inputs[6]); L(va.outputs[0], fim.inputs[7]); L(fim.outputs[2], p.inputs["Base Color"])
    n4 = _no(nt, "ShaderNodeTexNoise"); L(g.outputs["Position"], n4.inputs["Vector"]); n4.inputs["Scale"].default_value = 7.; n4.inputs["Detail"].default_value = 9; n4.inputs["Roughness"].default_value = .72; bw = _no(nt, "ShaderNodeRGBToBW"); L(b, bw.inputs[0]); s2 = _no(nt, "ShaderNodeMath", operation="MULTIPLY_ADD"); L(bw.outputs[0], s2.inputs[0]); s2.inputs[1].default_value = 1.3; L(n4.outputs[0], s2.inputs[2])
    bp = _no(nt, "ShaderNodeBump"); bp.inputs["Strength"].default_value = .8; bp.inputs["Distance"].default_value = .06; L(s2.outputs[0], bp.inputs["Height"]); L(bp.outputs[0], p.inputs["Normal"]); return mt


def _poligono(W, D, canto, n, rug, sd):
    """Contorno de retângulo com cantos arredondados, em metros, reentrante só para dentro."""
    P = []
    for i in range(n):
        a = i * math.tau / n; c, s = math.cos(a), math.sin(a); e = 2 / canto; x = math.copysign(abs(c) ** e, c); y = math.copysign(abs(s) ** e, s)
        k = 1 - rug * (.5 + .5 * noise.noise(V((c * 1.7, s * 1.7, sd)))) - rug * .5 * max(0, noise.noise(V((c * 5., s * 5., sd + 9)))); P.append((x * W / 2 * k, y * D / 2 * k))
    return np.array(P)


def penhasco(mt, cx, cy, W, D, H, sd, giro=0., canto=7., rug=.10, incl=.22, passo=.055, bico=.35, dentro=None):
    """Um bloco de rocha rachada: sobe quase reto, em camadas, e fecha em cima num topo quebrado. (cx, cy, W, D, H em metros)"""
    ns = max(48, int(2 * (W + D) / passo)); nl = max(14, int(H / passo)); nt_ = max(8, int(min(W, D) / 2 / passo * .8)); C = _poligono(W, D, canto, ns, rug, sd); cg, sg = math.cos(giro), math.sin(giro); C = np.stack([C[:, 0] * cg - C[:, 1] * sg, C[:, 0] * sg + C[:, 1] * cg], 1)
    # altura do alto em cada direção: quebrada em degraus, como laje rachada
    q = np.array([noise.cell(V((C[i, 0] * 1.1 + sd, C[i, 1] * 1.1, sd * .3))) * .5 + .5 * noise.noise(V((C[i, 0] * .9, C[i, 1] * .9, sd))) for i in range(ns)]); hb = H * (1 - bico * (.5 - .5 * q))
    vs = np.empty(((nl + nt_) * ns + 1, 3)); fun = []
    for l in range(nl):
        t = l / (nl - 1); k = 1 - incl * t ** 1.35; vs[l * ns:(l + 1) * ns] = np.stack([C[:, 0] * k, C[:, 1] * k, hb * t], 1)
    for l in range(nt_):
        t = (l + 1) / (nt_ + 1); k = (1 - incl) * (1 - t); mb = hb.mean() * (1 + .10 * bico); vs[(nl + l) * ns:(nl + l + 1) * ns] = np.stack([C[:, 0] * k, C[:, 1] * k, hb * (1 - t) ** .8 + mb * (1 - (1 - t) ** .8)], 1)
    vs[-1] = (0, 0, hb.mean() * (1 + .10 * bico))
    # estrago: rachaduras de Voronoi, camadas deitadas e grão; para dentro no pé (a base não passa do contorno)
    for i in range(len(vs)):
        x, y, z = vs[i]; p = V((x * .62 + sd * 3.1, y * .62, z * .50 + sd)); d, c1 = noise.voronoi(p, distance_metric="DISTANCE", exponent=2.5); fr = d[1] - d[0]; p2 = p * 2.6 + V((7, 3, 1)); d2, c2 = noise.voronoi(p2, distance_metric="DISTANCE", exponent=2.5); f2 = d2[1] - d2[0]; p3 = p * 6.5; d3, c3 = noise.voronoi(p3, distance_metric="DISTANCE", exponent=2.5)
        # cada célula é uma lasca com o seu próprio plano: dá as faces chapadas da pedra partida
        lado = (p - c1[0]).dot(noise.cell_vector(c1[0] * 7.3) * 2 - UM) * .50 + (p2 - c2[0]).dot(noise.cell_vector(c2[0] * 5.1) * 2 - UM) * .17 + (p3 - c3[0]).dot(noise.cell_vector(c3[0] * 3.7) * 2 - UM) * .055 - .17 * math.exp(-fr / .035) - .05 * math.exp(-f2 / .04) + noise.multi_fractal(p * 5., 1., 2., 3) * .010 - .05 * max(0, math.sin((z + noise.noise(p * .8) * .5) * 7.5)) ** 6
        r = math.hypot(x, y) or 1.; topo = i >= nl * ns; pe = min(1, z / .5); lado = min(lado, .01 + .05 * pe)
        if topo: vs[i, 2] = max(0, z + lado * 1.25 + noise.noise(p * 1.6) * .16)
        else: vs[i, 0] += x / r * lado; vs[i, 1] += y / r * lado; vs[i, 2] = z + (noise.noise(p * 2.) * .08 * pe if l else 0)
    vs[:, 0] += cx; vs[:, 1] += cy; F_ = []
    a = np.arange(ns); b = (a + 1) % ns
    for l in range(nl + nt_ - 1): F_.append(np.stack([l * ns + a, l * ns + b, (l + 1) * ns + b, (l + 1) * ns + a], 1))
    u = (nl + nt_ - 1) * ns; fim = np.full(ns, len(vs) - 1); F_.append(np.stack([u + a, u + b, fim, fim], 1)[:, :4]); F_ = np.concatenate(F_); tri = F_[-ns:, :3]; F_ = F_[:-ns]
    if dentro is not None: vs[:, 0] = np.clip(vs[:, 0], 0.02, dentro[0] - .02); vs[:, 1] = np.clip(vs[:, 1], .02, dentro[1] - .02)
    T4 = np.concatenate([F_[:, [0, 1, 2]], F_[:, [0, 2, 3]], tri]); return objeto("rocha", vs, T4, mt, liso=False), vs


def macico(n, k, bio):
    """Maciço de n x n tiles: a base enche o quadrado inteiro; em cima, vários blocos de alturas diferentes."""
    semente(n * 100 + k * 7 + 3); mt = mat_pedra(bio); W = m(n); alt = {1: (1.25, 1.75), 2: (2.0, 2.9), 3: (3.0, 4.3), 4: (4.2, 6.2)}[n]; H = R.uniform(*alt) if n > 1 else (1.3, 1.75, 1.5)[k % 3]; sd = n * 13.7 + k * 5.3; dn = (W, W)
    penhasco(mt, W / 2, W / 2, W * 1.0, W * 1.0, H * (.55 if n > 1 else .74), sd, 0, 9., .055, .07, bico=.6, dentro=dn); q = {1: 2, 2: 4, 3: 6, 4: 9}[n]
    for i in range(q):
        u = (i + .5) / q; a = i * 2.4 + sd; r = W * .27 * math.sqrt(u) if i else 0.; w, d = W * R.uniform(.42, .66), W * R.uniform(.42, .66)
        if n == 1: w, d = W * R.uniform(.55, .8), W * R.uniform(.5, .75); r = W * .1 * i
        h = H * (1. - .42 * u + R.uniform(-.08, .08)); penhasco(mt, W / 2 + math.cos(a) * r, W / 2 + math.sin(a) * r, w, d, h, sd + i * 3.7 + 1, R.uniform(0, 1.5), R.uniform(4, 7), .10, R.uniform(.10, .24), bico=.6, dentro=dn)
    pedrinhas(mt, W, W, n * 5, .10, .28, beira=True); return (n, n), H * 1.12, [(0, 0), (n, 0), (n, n), (0, n)]


def pedrinhas(mt, W, D, n, r0, r1, beira=False):
    for i in range(n):
        r = R.uniform(r0, r1); x, y = R.uniform(r, W - r), R.uniform(r, D - r)
        if beira: x, y = (x, D - r * R.uniform(.7, 1.6)) if R.random() < .5 else (W - r * R.uniform(.7, 1.6), y)
        seixo(mt, x, y, r, i * 1.9 + n)


def seixo(mt, x, y, r, sd, esc=(1, 1, .8), n=20, afunda=.25):
    vs = []; ns = n * 2
    for j in range(n + 1):
        b = (j / n - .5) * math.pi
        for i in range(ns):
            a = i * math.tau / ns; d = V((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))); dd, cc = noise.voronoi(d * 1.3 + V((sd, 0, 0)), distance_metric="DISTANCE", exponent=2.5); k = r * (.80 + .34 * noise.noise(d * 1.4 + V((0, sd, 0))) + .24 * min(.6, dd[1] - dd[0]) + .30 * (d * 1.3 + V((sd, 0, 0)) - cc[0]).dot(noise.cell_vector(cc[0] * 7.7) * 2 - UM) + .03 * noise.noise(d * 7. + V((0, 0, sd)))); vs.append((x + d.x * k * esc[0], y + d.y * k * esc[1], (d.z * k * esc[2]) + r * esc[2] * (.8 - afunda)))
    vs = np.array(vs); vs[:, 2] = np.maximum(vs[:, 2], -.02); a = np.arange(ns); b = (a + 1) % ns; F_ = np.concatenate([np.stack([j * ns + a, j * ns + b, (j + 1) * ns + b, (j + 1) * ns + a], 1) for j in range(n)]); objeto("seixo", vs, np.concatenate([F_[:, [0, 1, 2]], F_[:, [0, 2, 3]]]), mt, liso=False); return vs


def pedra(k, bio):
    """Pedra solta. k: 1 e 2 baixas, 3 e 4 grandes (viram o antigo pedregulho)."""
    semente(700 + k); mt = mat_pedra(bio); grande = k >= 3; r = {1: .62, 2: .50, 3: .95, 4: .85}[k]; L_ = r * 4; c = L_ / 2; V_ = []
    if grande:
        for i, (w, d, h) in enumerate([(1.5, 1.3, 1.9), (1.0, 1.1, 1.2), (.9, .7, .8)] if k == 3 else [(1.2, 1.5, 1.45), (1.2, .8, 1.0), (.6, .8, 1.7)]):
            a = i * 2.2 + k; q = .55 * (i > 0); V_.append(penhasco(mt, c + math.cos(a) * q, c + math.sin(a) * q, w, d, h, k * 9.1 + i * 2.3, R.uniform(0, 1.5), 3.6, .12, .34, .045, .5)[1])
    else:
        V_.append(seixo(mt, c, c, r, k * 4.4, (1.12, .92, .85), 60)); V_.append(seixo(mt, c + r * .85, c + r * .35, r * .5, k * 2.4 + 5, (1, 1, .8), 40))
    for i in range(5): a = R.uniform(0, 6.3); V_.append(seixo(mt, c + math.cos(a) * r * 1.05, c + math.sin(a) * r * 1.0, R.uniform(.07, .16), i * 3.3 + k))
    return (L_ * T, L_ * T), (2.4 if grande else 1.3), casco(V_, .35)


def casco(V_, z=.35, enc=.96):
    """Pegada: o contorno (convexo) de tudo o que encosta no chão, em tiles."""
    P = np.concatenate([v[(v[:, 2] < z) & (v[:, 2] > -.5)][:, :2] for v in V_]) * T; P = sorted(set(map(tuple, np.round(P, 3)))); cz = lambda o, a, b: (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    def meia(Q):
        h = []
        for p in Q:
            while len(h) > 1 and cz(h[-2], h[-1], p) <= 0: h.pop()
            h.append(p)
        return h[:-1]
    h = np.array(meia(P) + meia(P[::-1])); c = h.mean(0); h = c + (h - c) * enc
    while len(h) > 8:                                               # até 8 pontas: tira a que menos muda a área
        i = min(range(len(h)), key=lambda i: abs(cz(h[i - 1], h[i], h[(i + 1) % len(h)]))); h = np.delete(h, i, 0)
    return [tuple(p) for p in h]


# ------------------------------------------------------------------ foto e lista
class Vazia: lampadas = []


NOMES = {f"macico{n}{'abc'[k]}_{b}": (lambda n=n, k=k, b=b: macico(n, k, b)) for b in BIOMA for n, q in ((1, 3), (2, 3), (3, 2), (4, 2)) for k in range(q)}
NOMES |= {f"pedra{k}_{b}": (lambda k=k, b=b: pedra(k, b)) for b in BIOMA for k in (1, 2, 3, 4)}
from cenario_mato import NOMES as _mato; NOMES |= _mato
from cenario_ricos import NOMES as _ricos; NOMES |= _ricos

if __name__ == "__main__":
    import time; sai, quais = sys.argv[sys.argv.index("--") + 1:][:2]; os.makedirs(sai, exist_ok=True); lista = [n for n in NOMES if any(n == q or (q.endswith("*") and n.startswith(q[:-1])) for q in quais.split(","))]
    for nome in lista:
        if os.path.exists(f"{sai}/{nome}.json") and not os.environ.get("REFAZ"): continue
        t0 = time.time(); limpa(); (W, D), alto, peg, *larg = NOMES[nome](); res = 2. if max(W, D) < 2.5 else 1.5; mg = max(.3, (larg[0] - W / T / 2) if larg else .3)
        if os.environ.get("NUCLEOS"): bpy.context.scene.render.threads_mode = "FIXED"; bpy.context.scene.render.threads = int(os.environ["NUCLEOS"])
        a = tira_foto(Vazia, f"{sai}/{nome}.png", W, D, alto, res, amostras=int(os.environ.get("AMO", 48)), margem=(mg, mg, .3), sol=3.1 if not larg else 4.2, sombra=not larg and not nome.startswith(("pedra", "rocha"))); ax = a[0] + (W - D) / 2 * 64 * res; ay = a[1] + (W + D) / 2 * 32 * res
        json.dump({"ancora": [round(ax, 1), round(ay, 1)], "escala": round(1 / res, 4), "pegada": [[round(x - W / 2, 3), round(y - D / 2, 3)] for x, y in peg]}, open(f"{sai}/{nome}.json", "w")); print("PECA", nome, round(time.time() - t0, 1), "s", flush=True)
