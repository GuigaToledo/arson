# Armadura do Guardião (Escudo Primordial, Natureza): tartaruga ancestral vestida no corpo do jogo. Casco de
# placas nas costas, peitoral, elmo com bico e faixa, bandagens, cinto e joelheiras. Uso:
#   blender -b --factory-startup --python armadura_tartaruga.py -- <saida> <retrato|gente|veste|quebra|veste8 (quadros = direção)|jogo> [px] [amostras] [quadros "0,3"]
import bpy, bmesh, sys, os, math, random
import numpy as np
from mathutils import Vector, Matrix, noise
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.append(AQUI)
ARG = sys.argv[sys.argv.index("--") + 1:]; SAIDA, QUAL = ARG[0], ARG[1]
PX = int(ARG[2]) if len(ARG) > 2 else 384
AM = int(ARG[3]) if len(ARG) > 3 else 24
SO = [int(x) for x in ARG[4].split(",")] if len(ARG) > 4 and ARG[4] else None
random.seed(11); TAU = 2 * math.pi; V = Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
import rig, roupas, maos
R = rig.carregar(); arm, body = R.arm, R.body; sc = bpy.context.scene; bpy.context.view_layer.update()
VS = [v.co.copy() for v in body.data.vertices]
KD = KDTree(len(VS)); [KD.insert(c, i) for i, c in enumerate(VS)]; KD.balance()
BVH = BVHTree.FromPolygons(VS, [list(p.vertices) for p in body.data.polygons]); GR = [g.name for g in body.vertex_groups]
def sm(a, b, x): t = min(1., max(0., (x - a) / (b - a))); return t * t * (3 - 2 * t)
def osso(n, f=0.): b = arm.data.bones[n]; return arm.matrix_world @ b.head_local.lerp(b.tail_local, f)
def ru(*a): return noise.noise(V(a))

# ------------------------------------------------------------ materiais
def mat(nome, tons, esc=9., bump=.012, rug=.6, celula=0., brilho=None, verniz=0., estica=(1, 1, 1)):
    """tons: escuro, meio, claro. Lê da malha 'suco' (fresta escura), 'tom' (muda de placa para placa) e 'luz' (jade aceso)"""
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree; N = nt.nodes.new; L = nt.links.new
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = rug; b.inputs["Coat Weight"].default_value = verniz
    def mt(op, *a):
        n = N("ShaderNodeMath"); n.operation = op
        for i, x in enumerate(a):
            if hasattr(x, "links"): L(x, n.inputs[i])
            else: n.inputs[i].default_value = x
        return n.outputs[0]
    def at(k): n = N("ShaderNodeAttribute"); n.attribute_name = k; return n.outputs["Fac"]
    tc = N("ShaderNodeTexCoord"); mp = N("ShaderNodeMapping"); mp.inputs["Scale"].default_value = estica; L(tc.outputs["Object"], mp.inputs[0])
    nz = N("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = esc; nz.inputs["Detail"].default_value = 9.; nz.inputs["Roughness"].default_value = .62; L(mp.outputs[0], nz.inputs["Vector"])
    fac = mt("ADD", nz.outputs[0], at("tom")); rel = mt("MULTIPLY", nz.outputs[0], .6)
    if celula:
        vo = N("ShaderNodeTexVoronoi"); vo.feature = "DISTANCE_TO_EDGE"; vo.inputs["Scale"].default_value = celula; L(mp.outputs[0], vo.inputs["Vector"])
        mr = N("ShaderNodeMapRange"); mr.inputs["From Max"].default_value = .16; L(vo.outputs[0], mr.inputs[0]); fac = mt("ADD", fac, mt("MULTIPLY", mt("SUBTRACT", mr.outputs[0], .8), .15)); rel = mt("ADD", rel, mt("MULTIPLY", mr.outputs[0], 1.2))
    rp = N("ShaderNodeValToRGB"); e = rp.color_ramp.elements; e[0].position = .30; e[0].color = (*tons[0], 1); e[1].position = .76; e[1].color = (*tons[2], 1); x = e.new(.52); x.color = (*tons[1], 1); L(fac, rp.inputs[0])
    sk = N("ShaderNodeVectorMath"); sk.operation = "SCALE"; L(rp.outputs[0], sk.inputs[0]); L(mt("SUBTRACT", 1., mt("MULTIPLY", at("suco"), .86)), sk.inputs["Scale"]); L(sk.outputs[0], b.inputs["Base Color"])
    bp = N("ShaderNodeBump"); bp.inputs["Strength"].default_value = .85; bp.inputs["Distance"].default_value = bump; L(rel, bp.inputs["Height"]); L(bp.outputs[0], b.inputs["Normal"])
    b.inputs["Emission Color"].default_value = (*(brilho or (.12, 1., .50)), 1); L(mt("MULTIPLY", at("luz"), 3.2), b.inputs["Emission Strength"]); return m
M_PELE = mat("pele", ((.012, .040, .010), (.055, .155, .030), (.20, .33, .075)), 6., .006, .55, 88., verniz=.12)
M_CASCO = mat("casco", ((.050, .022, .008), (.21, .105, .036), (.50, .31, .125)), 13., .014, .42, 0., verniz=.35, estica=(1, 1, 1))
M_PEITO = mat("peito", ((.13, .072, .026), (.40, .26, .115), (.70, .53, .29)), 11., .012, .50, 0., verniz=.2)
M_COURO = mat("couro", ((.018, .009, .005), (.085, .040, .018), (.21, .115, .055)), 16., .006, .55)
M_FAIXA = mat("faixa", ((.10, .075, .050), (.29, .23, .16), (.52, .44, .32)), 26., .006, .9, 0., estica=(1, 1, 3))
M_PANO = mat("pano", ((.003, .060, .050), (.010, .23, .165), (.09, .52, .36)), 14., .005, .8, 0., estica=(1, 1, 2.5))
M_OURO = mat("ouro", ((.16, .075, .015), (.56, .34, .085), (.95, .72, .28)), 12., .004, .30); next(n for n in M_OURO.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Metallic"].default_value = .75
M_BICO = mat("bico", ((.10, .095, .025), (.30, .29, .085), (.54, .50, .20)), 9., .008, .45)
def acesa(cor, f): m = bpy.data.materials.new("l"); m.use_nodes = True; b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (0, 0, 0, 1); b.inputs["Emission Color"].default_value = (*cor, 1); b.inputs["Emission Strength"].default_value = f; return m
M_JADE = acesa((.16, 1., .55), 7.); M_PRETO = acesa((0, 0, 0), 0.)

# ------------------------------------------------------------ malhas
PECAS = []
TRONCO = {"pelvis", "spine_01", "spine_02", "spine_03"}
def pesos(o, so=None, dentro=None):
    gs = {}
    for v in o.data.vertices:
        if so: ps = [(so, 1.)]
        else:
            ps = {}
            for _, i, d in KD.find_n(v.co, 6):
                for g in body.data.vertices[i].groups:
                    if not dentro or GR[g.group] in dentro: ps[GR[g.group]] = ps.get(GR[g.group], 0) + g.weight / (d + .01)
            t = sum(ps.values()) or 1.; ps = [(k, w / t) for k, w in ps.items() if w / t > .02] or [("spine_03", 1.)]
        for k, w in ps:
            if k not in gs: gs[k] = o.vertex_groups.new(name=k)
            gs[k].add([v.index], w, "REPLACE")
    o.modifiers.new("arm", "ARMATURE").object = arm
def objeto(nome, v, f, mats, idx=None, atr={}, so=None, dentro=None, fid=None, sub=0):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(p) for p in v], [], f); me.update(); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    for k in ("suco", "tom", "luz"): me.attributes.new(k, "FLOAT", "POINT").data.foreach_set("value", np.asarray(atr.get(k, np.zeros(len(v))), dtype=np.float32))
    for m in mats: me.materials.append(m)
    if idx is not None: me.polygons.foreach_set("material_index", idx)
    if fid is not None: me.attributes.new("caco", "INT", "FACE").data.foreach_set("value", fid)
    o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o); pesos(o, so, dentro)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); PECAS.append(o); return o
def grade(nu, nv, volta=False):
    return [(j * nu + i, j * nu + (i + 1) % nu, (j + 1) * nu + (i + 1) % nu, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu if volta else nu - 1)]

# ---- pele: corpo encorpado de escamas
MUSC = []
for s, l in ((1, "l"), (-1, "r")):
    MUSC += [(osso("upperarm_" + l, .10) + V((0, 0, .02)), .085, .036), (osso("upperarm_" + l, .55) + V((0, -.02, 0)), .070, .026), (osso("upperarm_" + l, .6) + V((0, .05, 0)), .06, .016), (osso("lowerarm_" + l, .28), .075, .026),
             (osso("thigh_" + l, .35) + V((.03 * s, -.06, 0)), .13, .030), (osso("thigh_" + l, .3) + V((.02 * s, .08, 0)), .11, .018), (osso("calf_" + l, .28) + V((.01 * s, .05, 0)), .085, .030), (V((.10 * s, .07, 1.50)), .07, .030), (osso("hand_" + l, .5), .06, .008)]
def bojo(co): return sum(a * math.exp(-((co - c).length / r) ** 2) for c, r, a in MUSC)
o = roupas.casca(body, "pele", set(GR), .3, .012, M_PELE, alarga=bojo, corta=lambda c: c.z > 1.645 and abs(c.x) < .16)
for k in ("suco", "tom", "luz"): o.data.attributes.new(k, "FLOAT", "POINT")
PECAS.append(o)

# ---- elmo: cabeça de tartaruga, bico, testa pesada, faixa e olhos de jade
def cabeca():
    nu, nv = 128, 90; C = V((0, .004, 1.712)); v, su, to, reg = [], [], [], []
    g = lambda a, b, x: math.exp(-((x - a) / b) ** 2)
    for j in range(nv):
        el = -math.pi / 2 + math.pi * j / (nv - 1)
        for i in range(nu):
            az = TAU * i / nu; z_ = az if az < math.pi else az - TAU      # 0 = frente
            fr = max(0., math.cos(z_)); d = V((math.sin(z_) * math.cos(el), -math.cos(z_) * math.cos(el), math.sin(el)))
            r = V((d.x * .112, d.y * .128, d.z * (.128 if el > 0 else .112)))
            focinho = g(0, .78, z_) * g(-.30, .42, el); r += V((0, -1, -.10)) * .068 * focinho                      # bico
            r += V((0, -1, -.35)) * .016 * g(0, .22, z_) * g(-.16, .14, el)                                       # ponta que desce
            r += d * .016 * g(.62, .30, abs(z_)) * g(.36, .13, el)                                                 # testa pesada
            r -= d * .017 * g(.44, .20, abs(z_)) * g(.14, .10, el)                                                 # olhos fundos
            r += d * .015 * g(1.15, .4, abs(z_)) * g(-.45, .3, el)                                                 # bochecha
            boca = g(-.47 + .16 * min(1., abs(z_) / 1.1) ** 2, .035, el) * sm(1.35, 1.05, abs(z_)); r -= d * .013 * boca
            r -= d * .006 * g(.13, .035, abs(z_)) * g(-.10, .04, el)                                               # narinas
            el0 = .17 + .05 * math.cos(z_); fx = sm(.185, .165, abs(el - el0)); r += d * .0065 * fx; tira = fx * (1. - .0)
            v.append(C + r * 1.10); su.append(max(boca, .75 * g(.13, .035, abs(z_)) * g(-.10, .04, el), .5 * g(.185, .025, abs(el - el0)))); to.append(.05 * ru(d.x * 5, d.y * 5, d.z * 5) + (.02 * math.sin(el * 60.) * fx)); reg.append(2 if fx > .5 else 1 if focinho > .52 else 0)
    f = grade(nu, nv, True); idx = [max(set(reg[k] for k in q), key=[reg[k] for k in q].count) for q in f]
    objeto("elmo", v, f, [M_PELE, M_BICO, M_PANO], idx, dict(suco=su, tom=to), so="Head")
    for s in (-1, 1):                 # olhos
        vv = []; c = C + V((.054 * s, -.1335, .020))
        for j in range(9):
            for i in range(14): a = TAU * i / 14; b = -math.pi / 2 + math.pi * j / 8; q = V((math.cos(a) * math.cos(b) * .027, math.sin(b) * .012, math.sin(a) * math.cos(b) * .0125)); q.z += q.x * s * .42 ; vv.append(c + V((q.x, q.y + q.x * s * .75, q.z)))
        objeto("olho", vv, grade(14, 9, True), [M_JADE], so="Head")
    # nó e pontas da faixa
    for q, (la, comp, cai) in enumerate(((-.030, .50, .50), (.034, .40, .90))):
        vv, to = [], []; n = 26
        for i in range(n):
            k = i / (n - 1); w = .021 + .017 * math.sin(math.pi * min(1., k * 1.25)) - .012 * k; c = V((la + .045 * math.sin(k * 5. + q) * k + la * k * 1.6, .140 + comp * .72 * k ** .85, 1.735 - cai * comp * k ** 1.5 + .022 * math.sin(k * 8 + q * 2)))
            tor = .5 * math.sin(k * 4.5 + q); 
            for e in (-1, -.35, .35, 1): vv.append(c + V((e * w * math.sin(tor) * .8 + .004 * math.sin(e * 5 + k * 9), 0, e * w * math.cos(tor)))); to.append(.10 * math.sin(e * 4 + k * 3))
        ob = objeto("ponta%d" % q, vv, grade(4, n), [M_PANO], None, dict(tom=to), so="Head"); ob.modifiers.new("s", "SOLIDIFY").thickness = .005
    vv = []
    for j in range(9):
        for i in range(14): a = TAU * i / 14; b = -math.pi / 2 + math.pi * j / 8; vv.append(V((.028 * math.cos(a) * math.cos(b), .146 + .018 * math.sin(b), 1.738 + .024 * math.sin(a) * math.cos(b))) )
    objeto("no", vv, grade(14, 9, True), [M_PANO], so="Head")
cabeca()

# ---- superfícies do peitoral e do casco
LARG = [(.90, .060), (.95, .105), (1.03, .140), (1.12, .153), (1.24, .168), (1.36, .196), (1.44, .186), (1.485, .135)]
def interp(t, x):
    for (a, p), (b, q) in zip(t, t[1:]):
        if x <= b: k = max(0., (x - a) / (b - a)); return p + (q - p) * k
    return t[-1][1]
FUND = [(.90, -.118), (1.0, -.128), (1.1, -.137), (1.2, -.142), (1.32, -.160), (1.42, -.146), (1.485, -.098)]
def frente(x, z): u = min(1., abs(x) / interp(LARG, z)); return .045 + (interp(FUND, z) - .045) * (1 - u ** 2.6) ** .5
CC, CX, CZ = V((0, .078, 1.225)), .272, .385
def cupula(nx, nz): r = min(1., math.hypot(nx, nz)); return CC.y + .185 * (1 - r ** 2.3) ** .62
def peitoral():
    nu, nv = 97, 150; v, su, to, lu, ids = [], [], [], [], []
    zs = [.90, .985, 1.075, 1.165, 1.262, 1.487]; tons = [random.uniform(-.07, .07) for _ in range(20)]
    for j in range(nv):
        z = .90 + .587 * j / (nv - 1)
        for i in range(nu):
            u = -1 + 2 * i / (nu - 1); x = u * interp(LARG, z); zz = z + .016 * ru(x * 9, z * 9, 2) + .030 * u * u * (1 if z > 1.2 else .4); xx = x + .008 * ru(x * 9, z * 9, 8)
            lin = max(0, min(4, sum(zz > q for q in zs[1:-1]))); d = min([abs(zz - q) for q in zs[1:-1]] + [abs(xx) * 1.05, interp(LARG, z) * (1 - abs(u)) + .004])
            al = sm(0, .030, d) ** .7; an = .0035 * math.sin(d * 210.) * sm(.012, .03, d) * sm(.09, .05, d); pec = .020 * math.exp(-(((abs(x) - .085) / .075) ** 2 + ((z - 1.365) / .085) ** 2))
            y = frente(x, z) - .017 * al - an - pec; v.append(V((x, y, z))); su.append(sm(.011, .001, d)); to.append(tons[lin * 2 + (u > 0)] + .05 * ru(x * 20, z * 20, 5)); lu.append(0.); ids.append(lin * 2 + (u > 0))
    f = grade(nu, nv); o = objeto("peitoral", v, f, [M_PEITO], None, dict(suco=su, tom=to, luz=lu), dentro=TRONCO, fid=[ids[q[0]] for q in f]); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .022
def casco():
    sem = [(0, -.70), (0, -.34), (0, .03), (0, .40), (0, .74)] + [(s * x, z) for s in (-1, 1) for x, z in ((.44, -.60), (.60, -.20), (.60, .20), (.44, .58))]
    nr, na = 84, 176; v, su, to, lu, ids = [], [], [], [], []; tons = [random.uniform(-.08, .08) for _ in range(60)]; AM_ = 24
    for j in range(nr):
        r = 1.0 * j / (nr - 1) if j < nr - 6 else 1.0
        for i in range(na):
            a = TAU * i / na; nx, nz = r * math.sin(a), r * math.cos(a); wx, wz = nx + .035 * ru(nx * 3, nz * 3, 1), nz + .035 * ru(nx * 3, nz * 3, 7)
            ds = sorted((math.hypot(wx - p, (wz - q) * 1.05), k) for k, (p, q) in enumerate(sem)); borda = r - .855 + .012 * ru(nx * 4, nz * 4, 3); dv = (ds[1][0] - ds[0][0]) * .5
            if borda < 0: d = min(dv, -borda); k = ds[0][1]
            else: h = (a / TAU * AM_) % 1.; d = min(borda, min(h, 1 - h) * TAU / AM_ * r, .2); k = 13 + int(a / TAU * AM_)
            al = sm(0, .085, d) ** .65; an = .0042 * math.sin(d * 88.) * sm(.05, .11, d); alt = .023 * al + an if borda < 0 else .017 * al + .012 * sm(0, .1, borda)
            esp = max(0, j - (nr - 6)) / 5.; y = cupula(nx, nz) + alt * (1 - r ** 8 * .3); fora = 1 + .075 * sm(.84, 1., r); larg = 1 - .10 * nz * (1 if nz > 0 else .2)
            p = V((CX * nx * fora * larg * (1 - .16 * esp), y - .040 * esp - (.0 if borda < 0 else .015 * sm(0, .12, borda)), CC.z + CZ * nz * fora * (1 - .16 * esp))); v.append(p)
            su.append(sm(.020, .002, d) if j < nr - 6 else .3); to.append(tons[k] + .06 * ru(nx * 11, nz * 11, 4) + .05 * al - .05 + (.04 * math.sin(d * 88.) if borda < 0 else 0)); lu.append(.55 * sm(.012, .002, dv) * sm(0., -.05, borda)); ids.append(k)
    f = grade(na, nr, True); objeto("casco", v, f, [M_CASCO], None, dict(suco=su, tom=to, luz=lu), so="spine_03", fid=[ids[q[0]] for q in f])
peitoral(); casco()

# ---- tiras de couro: por cima do peito e do casco
def tira(nome, pts, larg, fn, mt, so=None, esp=.010, borda=True):
    """pts: (x, z) no plano; fn dá o y"""
    n = 60; v, su, to = [], [], []; P = [V((p[0], 0, p[1])) for p in pts]
    for i in range(n):
        k = i / (n - 1) * (len(P) - 1); q = min(len(P) - 2, int(k)); c = P[q].lerp(P[q + 1], k - q); t = (P[q + 1] - P[q]).normalized(); s = V((-t.z, 0, t.x))
        for e in (-1, -.8, -.3, .3, .8, 1): p = c + s * e * larg; v.append(V((p.x, fn(p.x, p.z), p.z))); su.append(.55 if abs(e) == .8 else 0.); to.append(.06 * ru(k * 7, e, 1))
    o = objeto(nome, v, grade(6, n), [mt], None, dict(suco=su, tom=to), so=so, dentro=None if so else TRONCO); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = esp; m.offset = 0; return o
FR = lambda x, z: frente(max(-interp(LARG, z) * .97, min(interp(LARG, z) * .97, x)), z) - .030 - .012 * math.exp(-((abs(x) - .085) / .075) ** 2 - ((z - 1.365) / .085) ** 2)
CO = lambda x, z: cupula(x / CX, (z - CC.z) / CZ) + .036
tira("tira_f", [(.165, 1.462), (.02, 1.24), (-.140, 1.02)], .021, FR, M_COURO); tira("tira_c", [(-.245, 1.39), (0, 1.232), (.235, 1.05)], .023, CO, M_COURO, so="spine_03"); tira("tira_c2", [(.250, 1.34), (0, 1.232), (-.22, 1.01)], .020, CO, M_COURO, so="spine_03")

def calota(nome, c, n, cima, rx, ry, h, mt, so, lados=6, luz=0.):
    """placa de casco pequena, com escudo central e gomos em volta"""
    n = n.normalized(); ux = cima.cross(n).normalized(); uy = n.cross(ux); nr, na = 26, 60; v, su, to, lu = [], [], [], []; tn = [random.uniform(-.07, .07) for _ in range(lados + 1)]
    for j in range(nr):
        r = j / (nr - 1)
        for i in range(na):
            a = TAU * i / na; g = (a / TAU * lados) % 1.; b = r - .46; d = min(abs(b), min(g, 1 - g) * TAU / lados * r if b > 0 else 9); al = sm(0, .14, d)
            alt = h * (1 - r ** 2.2) ** .7 + .012 * al - .012 * (r > .99); v.append(c + ux * math.sin(a) * rx * r + uy * math.cos(a) * ry * r + n * alt); su.append(sm(.045, .0, d)); lu.append(luz * sm(.03, 0, abs(b))); to.append(tn[0 if b < 0 else 1 + int(a / TAU * lados)] + .04 * al)
    o = objeto(nome, v, grade(na, nr, True), [mt], None, dict(suco=su, tom=to, luz=lu), so=so); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .016; return o
def faixas(nome, os_, f0, f1, voltas, mt, larg=.017, folga=.012, incl=.35, extra=0.):
    """bandagem: voltas inclinadas em torno do osso, coladas na pele"""
    a, b = osso(os_, 0), osso(os_, 1); ex = (b - a).normalized(); ux = ex.orthogonal().normalized(); uy = ex.cross(ux); v, f, to, su = [], [], [], []; n = 44
    for q in range(voltas):
        fk = f0 + (f1 - f0) * (q + .5) / voltas; inc = incl * (1 if q % 2 else -1) * random.uniform(.5, 1.); fa = random.uniform(0, TAU); t0 = random.uniform(-.09, .09); base = len(v); fo = folga + (q % 3) * .003
        for i in range(n):
            t = TAU * i / n; d = ux * math.cos(t) + uy * math.sin(t); c = a.lerp(b, fk) + ex * inc * .05 * math.sin(t + fa); hit = BVH.ray_cast(c + d * (.098 if "calf" in os_ or "thigh" in os_ else .30), -d); r = (hit[0] - c).length if hit[0] else .06
            r = min(r, .13) + bojo(c + d * r) + .012 + fo + extra
            for e, al in ((-1, -.006), (-.6, .0035), (.0, .006), (.6, .0035), (1, -.006)): v.append(c + d * (r + al + .002 * ru(t * 3, q, e)) + ex * e * larg); to.append(t0 + .03 * e); su.append(.65 if abs(e) == 1 else 0.)
        for i in range(n):
            for e in range(4): f.append((base + i * 5 + e, base + i * 5 + e + 1, base + ((i + 1) % n) * 5 + e + 1, base + ((i + 1) % n) * 5 + e))
    return objeto(nome, v, f, [mt], None, dict(tom=to, suco=su), so=os_)
for s, l in ((1, "l"), (-1, "r")):
    faixas("antebraco" + l, "lowerarm_" + l, .42, 1.02, 7, M_FAIXA); faixas("punho" + l, "lowerarm_" + l, .88, 1.0, 1, M_PANO, .013, .024); faixas("biceps" + l, "upperarm_" + l, .70, .88, 2, M_PANO, .014, .010, .2)
    faixas("canela" + l, "calf_" + l, .52, .97, 8, M_FAIXA); faixas("sobjoelho" + l, "thigh_" + l, .76, .87, 2, M_COURO, .016, .010, .2); faixas("torn" + l, "calf_" + l, .62, .70, 1, M_PANO, .014, .024)
    calota("ombro" + l, osso("upperarm_" + l, .12) + V((.012 * s, 0, .098)), V((.42 * s, -.12, 1)), V((0, -1, 0)), .098, .108, .052, M_CASCO, "upperarm_" + l, 7, .8)
    calota("joelho" + l, osso("calf_" + l, .02) + V((0, -.088, .0)), V((.10 * s, -1, .05)), V((0, 0, 1)), .066, .080, .036, M_CASCO, "calf_" + l, 6, .5)
    calota("cotovelo" + l, osso("lowerarm_" + l, .16) + V((0, .062, .012)), V((0, 1, .30)), V((s, 0, 0)), .055, .080, .030, M_CASCO, "lowerarm_" + l, 6)
    calota("coxa" + l, osso("thigh_" + l, .16) + V((.108 * s, .0, 0)), V((1 * s, -.25, .15)), V((0, 0, 1)), .080, .112, .034, M_CASCO, "thigh_" + l, 6)

# ---- cinto, fivela e panos
def anel(nome, z, rx, ry, larg, mt, cy=.012):
    v, su, to = [], [], []; n = 72
    for i in range(n):
        a = TAU * i / n
        for e, al in ((-1, 0), (-.82, .008), (.82, .008), (1, 0)): v.append(V((math.sin(a) * (rx + al), cy - math.cos(a) * (ry + al), z + e * larg + .010 * math.cos(a) * -1))); su.append(.5 if abs(e) == .82 else 0.); to.append(.05 * ru(a * 3, e, z))
    f = [(i * 4 + e, i * 4 + e + 1, ((i + 1) % n) * 4 + e + 1, ((i + 1) % n) * 4 + e) for i in range(n) for e in range(3)]; o = objeto(nome, v, f, [mt], None, dict(suco=su, tom=to), so="pelvis"); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .010
anel("cinto", .985, .190, .168, .026, M_COURO); anel("cinto2", .938, .200, .165, .015, M_FAIXA)
calota("fivela", V((0, -.178, .972)), V((0, -1, .05)), V((0, 0, 1)), .050, .050, .018, M_OURO, "pelvis", 8, 1.6)
def pano(nome, x0, z0, comp, larg, y0, mt, fase, so="pelvis", lado=0.):
    v, su, to = [], [], []; n = 34; m_ = 9
    for i in range(n):
        k = i / (n - 1); w = larg * (.62 + .45 * k ** .7) * (1 - .25 * sm(.88, 1., k))
        for e in range(m_): u = -1 + 2 * e / (m_ - 1); dz = .035 * abs(ru(u * 4, fase, 2)) * sm(.8, 1, k); do = .016 * math.sin(u * 5 + fase + k * 2) * (.3 + k); v.append(V((x0 + u * w + .02 * math.sin(k * 4 + fase) * k + lado * k, y0 - .030 * math.sin(k * 2.6) + do, z0 - comp * k + dz))); to.append(.16 * math.cos(u * 5 + fase + k * 2) - .04); su.append(.7 * (abs(u) > .9) + .5 * (.90 < k < .93))
    o = objeto(nome, v, grade(m_, n), [mt], None, dict(suco=su, tom=to), so=so); o.modifiers.new("s", "SOLIDIFY").thickness = .006
pano("pano1", -.014, .965, .40, .062, -.172, M_PANO, .4); pano("pano2", .032, .960, .28, .042, -.186, M_FAIXA, 2.1, lado=.03); pano("pano3", 0., .95, .30, .085, .185, M_PANO, 3.)
body.hide_render = True
for o in bpy.data.objects:
    if o.type == "MESH" and o not in PECAS: o.hide_render = True

# ------------------------------------------------------------ câmera e luz do jogo
fonte = open(os.path.join(AQUI, "primordial_vento_mago.py"), encoding="utf-8").read(); a = fonte.index("sc.render.engine = "); b = fonte.index("# junta", a) if "# junta" in fonte[a:] else fonte.index("LINHAS = ", a)
MAOS = maos.Maos(R, [], "base", False)
exec(fonte[a:b])
tom(True)
def quadro(jogo, d, k=0, n=8): gira(oito(d)); pose(jogo, k, n); bpy.context.view_layer.update()
if QUAL == "retrato":
    PX = PX or 700; sc.render.film_transparent = True
    for i, d in enumerate(SO or (2, 1, 0, 6, 5)): camera(*((.62, 1., (.5, 2.72)) if len(ARG) > 5 else (2.15, 1.05, (.5, .90)))); quadro("idle", d); foto("ret_%d" % d)

if QUAL == "jogo":            # todas as animações do jogo (SPEC no ambiente escolhe quais), mesma câmera e luz das outras roupas
    for o in list(sc.objects):
        if o.type in ("LIGHT", "CAMERA"): bpy.data.objects.remove(o)
    from mathutils import Vector
    OUT = SAIDA; os.environ["ANIMS"] = "1"; os.makedirs(OUT, exist_ok=True); R.pivot.location = (0, 0, 0); sc.view_settings.exposure = .30
    fonte = open(os.path.join(AQUI, "armadura_ia.py"), encoding="utf-8").read(); exec(fonte[fonte.index("\n# ------------------------------------------------------------ cena e prévia"):])
LINHAS = [("idle", None), ("run", 1), ("run", 5), ("cast", 7), ("cast", 0)]
def cacos(so_duras):
    """congela a pose e solta cada placa em um objeto próprio: [(objeto, centro, nome)]"""
    dg = bpy.context.evaluated_depsgraph_get(); r = []
    for o in list(PECAS):
        mole = o.name.split(".")[0] in ("pele",) ; me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); me.transform(o.evaluated_get(dg).matrix_world); o.hide_render = True
        if so_duras and not any(o.name.startswith(k) for k in ("casco", "peitoral", "ombro", "joelho", "cotovelo", "coxa", "fivela")): continue
        partes = [me]
        if "caco" in me.attributes:
            ids = np.zeros(len(me.polygons), dtype=np.int32); me.attributes["caco"].data.foreach_get("value", ids); partes = []
            for k in np.unique(ids):
                m2 = me.copy(); bm = bmesh.new(); bm.from_mesh(m2); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[f for f, i in zip(bm.faces, ids) if i != k], context="FACES"); bm.to_mesh(m2); bm.free(); partes.append(m2)
        for m2 in partes:
            c = np.zeros(len(m2.vertices) * 3); m2.vertices.foreach_get("co", c); ce = V(c.reshape(-1, 3).mean(0)); m2.transform(Matrix.Translation(-ce)); ob = bpy.data.objects.new("k", m2); sc.collection.objects.link(ob); ob.location = ce; ob.rotation_mode = "AXIS_ANGLE"; r.append((ob, ce, o.name))
    return r
if QUAL == "gente":
    camera(3., 1., (.5, .90))
    for li, (jogo, dd) in enumerate(LINHAS):
        if SO and li not in SO: continue
        for q in range(8):
            if jogo == "cast" and q > 5: continue
            quadro(jogo, q if dd is None else dd, 0 if dd is None else q, 6 if jogo == "cast" else 8); foto("tarta_%02d" % (li * 8 + q))
if QUAL in ("veste", "quebra", "veste8"):
    N = 14 if QUAL == "veste8" else 28; DV = SO[0] if QUAL == "veste8" else 1; camera(3.4, 1., (.5, .76)); quadro("idle", DV); rng = random.Random(4); P = cacos(QUAL == "quebra")
    D = [(rng.random(), V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized(), rng.uniform(0, 1)) for _ in P]
    for q in range(N):
        if SO and QUAL != "veste8" and q not in SO: continue
        t = q / (N - 1)
        for (ob, ce, nome), (h, eixo, g) in zip(P, D):
            if QUAL != "quebra":      # do chão para cima: cada placa sobe em espiral e encaixa
                if nome == "pele":
                    me = ob.data
                    if "corte" not in ob: ob["corte"] = 1; md = ob.modifiers.new("c", "BOOLEAN"); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=6.); cm = bpy.data.meshes.new("cubo"); bm.to_mesh(cm); bm.free(); cb = bpy.data.objects.new("cubo", cm); sc.collection.objects.link(cb); cb.hide_render = True; md.object = cb; md.operation = "DIFFERENCE"; md.solver = "FLOAT" if "FLOAT" in [i.identifier for i in md.bl_rna.properties["solver"].enum_items] else "FAST"; CUBO = cb
                    CUBO.location = (0, 0, 3 + -.02 + 2.0 * min(1., t / .72)); continue
                t0 = .02 + .56 * max(0., ce.z / 1.85) + .10 * h; k = min(1., max(0., (t - t0) / .27)); e = 1 - (1 - k) ** 3; a = (1 - e) * (2.2 + g); r = V((ce.x, ce.y, 0)); lado = (r.normalized() if r.length > .03 else V((0, -1, 0)))
                fora = Matrix.Rotation(a, 3, "Z") @ (r + lado * .85 * (1 - e)); ob.location = V((fora.x, fora.y, ce.z * e + (1 - e) * (.10 + .5 * math.sin(math.pi * k)))); ob.rotation_axis_angle = ((1 - e) * 5. * (.5 + g), *eixo); s_ = .55 + .45 * e; ob.scale = (s_,) * 3; ob.hide_render = k <= 0.
            else:
                tt = t * .95; r = V((ce.x, ce.y, 0)); r = r.normalized() if r.length > .03 else V((0, 1, 0)); vel = r * (1.0 + .9 * g) + V((eixo.x * .5, eixo.y * .5, 1.0 + 1.9 * h)); z = ce.z + vel.z * tt - 5. * tt * tt; tq = tt
                if z < .05: tq = min(tt, (vel.z + math.sqrt(vel.z ** 2 + 20 * (ce.z - .05))) / 10.); tq += (tt - tq) * .25; z = .05
                ob.location = V((ce.x + vel.x * tq, ce.y + vel.y * tq, z)); ob.rotation_axis_angle = (tq * (4 + 7 * g), *eixo); ob.scale = (1.06,) * 3
        foto("veste8_%d%02d" % (DV, q) if QUAL == "veste8" else "%s_%02d" % (QUAL, q))
