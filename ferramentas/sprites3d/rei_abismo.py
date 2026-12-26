# Rei do Abismo (Necromancer): demônio de armadura negra com coroa de chifres, asas e espada em brasa.
# uso: blender -b --factory-startup --python rei_abismo.py -- <saida> <pecas de rei_pecas.py> [--previa anim:quadro,...] [--dirs 0,2] [--anims idle,walk] [--px 100] [--tam 640]
# No máximo 2 processos ao mesmo tempo. Direções na ordem do jogo. Grava <anim>_<dir>_<quadro>.png e pontos_<anim>.json (base e ponta da espada, boca, peito; px a partir do pé).
# As ferramentas (materiais, tubos, simulação de pano) vêm de ceifador.py: mudou lá, confira aqui.
import bpy, bmesh, sys, os, math, random, json, time
import numpy as np
from mathutils import Matrix, Vector as V, Quaternion, noise
A = sys.argv[sys.argv.index("--") + 1:]; SAIDA = os.path.abspath(A[0]); PEC = A[1]
op = lambda n, p: A[A.index(n) + 1] if n in A else p
PREV = op("--previa", ""); DIRS = [int(x) for x in op("--dirs", "0,1,2,3,4,5,6,7").split(",")]; HD = float(os.environ.get("HD", "1")); PXM, TAM = float(op("--px", "100")) * HD, int(int(op("--tam", "640")) * HD); TAU = math.tau
os.makedirs(SAIDA, exist_ok=True); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; random.seed(7)
PIV = bpy.data.objects.new("pivo", None); sc.collection.objects.link(PIV)
_f = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ceifador.py"), encoding="utf-8").read()
corte = lambda a, b: exec(compile(_f[_f.index(a):_f.index(b)], "ceifador.py", "exec"), globals())
corte("# ------------------------------------------------------------ materiais", "# peito: origem a 1,42 m"); corte("class Pano:", "def anel(")

# ------------------------------------------------------------ materiais do rei
def m_corpo(nome="armadura"):
    """metal negro gasto nas quinas, friso de bronze velho, rosto de osso escuro e brasa nas fendas (atributos das peças)"""
    m, n, l, b = rede(nome); co = n.new("ShaderNodeTexCoord").outputs["Object"]; ge = n.new("ShaderNodeNewGeometry").outputs["Pointiness"]
    at = lambda k: (lambda a: (setattr(a, "attribute_name", k), a.outputs["Fac"])[1])(n.new("ShaderNodeAttribute"))
    def mist(f, a, c):
        x = n.new("ShaderNodeMix"); x.data_type = "RGBA"; e = [i for i in x.inputs if i.type == "RGBA"]; l.new(f, x.inputs[0])
        for i, k in zip(e, (a, c)):
            if hasattr(k, "links"): l.new(k, i)
            else: i.default_value = (*k, 1)
        return next(o for o in x.outputs if o.type == "RGBA")
    man = ruido(n, l, 9, 8, co, .5); fino = ruido(n, l, 42, 5, co); br, fr, ca = at("brasa"), at("friso"), at("carne")
    qu = rampa(n, l, conta(n, l, "ADD", ge, conta(n, l, "MULTIPLY", conta(n, l, "SUBTRACT", fino, .5), .05)), [(.505, (0, 0, 0)), (.545, (1, 1, 1))]); fu = rampa(n, l, ge, [(.40, (0, 0, 0)), (.485, (1, 1, 1))])
    me = rampa(n, l, man, [(.32, (.010, .008, .014)), (.52, (.030, .024, .038)), (.72, (.070, .052, .074))]); me = mist(qu, me, (.36, .32, .36)); bz = rampa(n, l, man, [(.34, (.10, .045, .020)), (.62, (.48, .29, .12))]); cr = rampa(n, l, man, [(.30, (.060, .014, .014)), (.50, (.25, .085, .060)), (.70, (.55, .36, .24))])
    c = mist(ca, mist(fr, me, bz), cr); c = mist(fu, (.004, .002, .004), c); l.new(c, b.inputs["Base Color"])
    l.new(conta(n, l, "MULTIPLY", conta(n, l, "SUBTRACT", 1., ca), .88), b.inputs["Metallic"]); l.new(conta(n, l, "ADD", conta(n, l, "MULTIPLY", man, .45), .16), b.inputs["Roughness"]); relevo(n, l, b, conta(n, l, "ADD", man, conta(n, l, "MULTIPLY", fino, .4)), .35, .006)
    l.new(rampa(n, l, br, [(.10, (0, 0, 0)), (.45, (.55, .010, .004)), (.80, (1., .10, .012)), (1., (1., .42, .08))]), b.inputs["Emission Color"]); l.new(conta(n, l, "MULTIPLY", br, 3.0), b.inputs["Emission Strength"]); return m
def m_asa():
    """couro de asa: veias, luz atravessando em vermelho, barra rasgada (v=1) e furos"""
    m, n, l, b = rede("asa"); uv = n.new("ShaderNodeTexCoord").outputs["UV"]; s = n.new("ShaderNodeSeparateXYZ"); l.new(uv, s.inputs[0]); U, W = s.outputs[0], s.outputs[1]; man = ruido(n, l, 6, 7, uv, 1.2)
    vo = n.new("ShaderNodeTexVoronoi"); vo.feature = "DISTANCE_TO_EDGE"; vo.inputs["Scale"].default_value = 5.5; l.new(uv, vo.inputs["Vector"]); ve = rampa(n, l, vo.outputs["Distance"], [(.0, (1, 1, 1)), (.07, (0, 0, 0))])
    x = conta(n, l, "ADD", conta(n, l, "MULTIPLY", man, .8), conta(n, l, "MULTIPLY", W, .28)); l.new(rampa(n, l, x, [(.28, (.006, .002, .006)), (.55, (.045, .004, .008)), (.80, (.150, .010, .008)), (.98, (.42, .050, .012))]), b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .55
    relevo(n, l, b, conta(n, l, "ADD", man, conta(n, l, "MULTIPLY", ve, .5)), .6, .012); l.new(rampa(n, l, x, [(.4, (.10, .004, .004)), (.9, (.55, .05, .02))]), b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .05
    c = n.new("ShaderNodeCombineXYZ"); l.new(U, c.inputs[0]); r = ruido(n, l, 16, 3, c.outputs[0]); fim = conta(n, l, "GREATER_THAN", conta(n, l, "SUBTRACT", 1.02, conta(n, l, "MULTIPLY", conta(n, l, "MAXIMUM", conta(n, l, "SUBTRACT", r, .42), 0.), 1.6)), W)
    fr = conta(n, l, "LESS_THAN", ruido(n, l, 4.5, 2, uv), conta(n, l, "SUBTRACT", .84, conta(n, l, "MULTIPLY", W, .17))); l.new(conta(n, l, "MULTIPLY", fim, fr), b.inputs["Alpha"]); return m
def m_lamina():
    m, n, l, b = rede("lamina"); co = n.new("ShaderNodeTexCoord").outputs["Object"]; at = n.new("ShaderNodeAttribute"); at.attribute_name = "brasa"; q = at.outputs["Fac"]; no = ruido(n, l, 11, 6, co, 1.5); man = ruido(n, l, 20, 5, co)
    l.new(rampa(n, l, man, [(.35, (.018, .012, .016)), (.68, (.12, .085, .09))]), b.inputs["Base Color"]); b.inputs["Metallic"].default_value = .9; b.inputs["Roughness"].default_value = .34; relevo(n, l, b, man, .5, .006)
    f = conta(n, l, "MULTIPLY", q, conta(n, l, "ADD", .45, conta(n, l, "MULTIPLY", no, 1.1))); l.new(rampa(n, l, f, [(.12, (0, 0, 0)), (.38, (.60, .012, .003)), (.68, (1., .13, .012)), (.98, (1., .62, .20))]), b.inputs["Emission Color"]); l.new(conta(n, l, "MULTIPLY", f, 3.2), b.inputs["Emission Strength"]); return m
CORPO = m_corpo(); ASA = m_asa(); LAM = m_lamina(); CHIFRE = m_liso("chifre", (.012, .007, .010), (.21, .135, .105), 0, .38, 16, 1.0); PELE = m_liso("pele", (.012, .004, .007), (.085, .018, .020), 0, .45, 12, .9)
TRAPO = m_pano("trapo", (.012, .001, .003), (.120, .006, .010), .50, 9, 2.); COURO = m_liso("couro", (.015, .009, .010), (.09, .05, .045), 0, .65, 30, .8)

def esculpida(nome):
    q = np.load(os.path.join(PEC, nome + ".npz")); me = bpy.data.meshes.new(nome); f = q["f"]; me.vertices.add(len(q["v"])); me.vertices.foreach_set("co", q["v"].reshape(-1)); me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.reshape(-1)); me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, f.size, 3)); me.update(calc_edges=True)
    for a in ("brasa", "friso", "carne"): me.attributes.new(a, "FLOAT", "POINT").data.foreach_set("value", q[a])
    me.polygons.foreach_set("use_smooth", [True] * len(f)); me.materials.append(CORPO); o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o); o.parent = PIV
    m = o.modifiers.new("l", "SMOOTH"); m.factor = .5; m.iterations = 2; return o
def curva3(ps, n):
    fora = []
    for i in range(n):
        q = [V(p) for p in ps]; t = i / (n - 1)
        while len(q) > 1: q = [a.lerp(b, t) for a, b in zip(q, q[1:])]
        fora.append(q[0])
    return fora
def chifre(ps, r, n=54, aneis=17, esp=1.):
    return tubo(curva3(ps, n), [r * (1 - (i / (n - 1)) ** 1.35) * (1 + .11 * esp * abs(math.sin(math.pi * aneis * (i / (n - 1)) ** .8)) * (1 - i / n)) + .0015 for i in range(n)], CHIFRE, 16, .10)
cb = [esculpida("cabeca")]
for s in (-1, 1):
    cb.append(chifre([(s * .085, .0, .115), (s * .30, .03, .13), (s * .46, .06, .32), (s * .33, -.02, .60), (s * .20, -.10, .66)], .060)); cb.append(chifre([(s * .095, .045, .06), (s * .22, .10, .04), (s * .29, .06, -.06), (s * .235, -.06, -.13)], .036, 36, 11))
co_ = np.empty(len(cb[0].data.vertices) * 3, "f4"); cb[0].data.vertices.foreach_get("co", co_); co_ = co_.reshape(-1, 3); pz_ = np.clip((-.088 - co_[:, 2]) / .022, 0, 1) * np.clip((.045 - co_[:, 1]) / .05, 0, 1); an_ = -.52 * pz_; dy, dz = co_[:, 1] - .015, co_[:, 2] + .045      # queixo que abre
cb[0].shape_key_add(name="b"); BOCA = cb[0].shape_key_add(name="boca"); ab_ = co_.copy(); ab_[:, 1] = .015 + dy * np.cos(an_) + dz * np.sin(an_); ab_[:, 2] = -.045 - dy * np.sin(an_) * -1 * -1 + dz * np.cos(an_); BOCA.data.foreach_set("co", ab_.reshape(-1))
CABECA = grupo("cabeca", cb); PEITO = grupo("peito", [esculpida("peito")]); VENTRE = grupo("ventre", [esculpida("ventre")])
OMBRO, BRACO, ANTE, MAO, COXA, CANELA, PE, ESCAR = {}, {}, {}, {}, {}, {}, {}, {}
for s in (-1, 1):
    for d, n in ((OMBRO, "ombro"), (BRACO, "braco"), (ANTE, "ante"), (COXA, "coxa"), (CANELA, "canela"), (PE, "pe"), (ESCAR, "escarcela")): d[s] = grupo(n, [esculpida(n)])
    MAO[s] = grupo("mao", [esculpida("mao_e" if s > 0 else "mao_d")])
ESP = {1: Matrix.Diagonal((1, 1, 1, 1)), -1: Matrix.Diagonal((-1, 1, 1, 1))}

# espada: origem na mão, lâmina em +Z, largura em X
def espada():
    os_ = []; N, M = 150, 14; vs, fs, br = [], [], []; Z0, C = .20, 1.62
    def larg(t):
        w = .098 * (1 - .22 * t) * (1 + .10 * math.sin(t * 9)); w *= min(1, (1 - t) / .16) ** .8; return w + .001
    for i in range(N + 1):
        t = i / N; z = Z0 + C * t; w = larg(t)
        for s in (1, -1):
            for j in range(-M, M + 1):
                u = j / M; dente = .020 * max(0, math.sin(t * 46 + (1.7 if u < 0 else 0))) ** 3 * (.08 < t < .84); e = .0165 * (1 - .5 * t); g = e * (.45 if abs(u) < .16 else 1. if abs(u) < .62 else (1 - (abs(u) - .62) / .38)) + .0004
                vs.append((u * (w + dente * (abs(u) > .8)), s * g, z)); ra = noise.noise(V((u * 2.4, t * 11, 4))); cor = max(0, 1 - abs(u) / .20) * (t < .93); lin = max(0, 1 - abs(ra) / .07) * (1 - abs(u) * .5) * (.12 < t); bor = max(0, (abs(u) - .80) / .20) * .55; br.append(min(1, max(cor, lin * .85, bor)))
    L = 2 * M + 1; T = 2 * L
    for i in range(N):
        for s in (0, 1):
            for j in range(L - 1): a = i * T + s * L + j; f = (a, a + 1, a + 1 + T, a + T); fs.append(f if s else f[::-1])
    o = malha("lamina", vs, fs, LAM); o.data.attributes.new("brasa", "FLOAT", "POINT").data.foreach_set("value", br); os_.append(o)
    os_.append(tubo([(0, 0, -.30 + .05 * i) for i in range(11)], [.021 + .003 * (i % 2) for i in range(11)], COURO, 12, .2))
    for i in range(12): z = -.24 + i * .034; os_.append(tubo([(.025 * math.cos(a), .025 * math.sin(a), z + .010 * math.sin(a)) for a in (TAU * k / 14 for k in range(14))], .0062, CORDA, 6, .2, True))
    for s in (-1, 1):
        os_.append(chifre([(s * .02, 0, .165), (s * .16, 0, .14), (s * .27, 0, .17), (s * .29, 0, .33)], .040, 34, 8)); os_.append(chifre([(s * .03, 0, .19), (s * .12, 0, .21), (s * .13, 0, .34)], .026, 20, 5)); os_.append(chifre([(0, 0, -.30), (s * .05, 0, -.33), (s * .06, 0, -.40)], .018, 16, 3))
    os_ += [bola((0, 0, .165), (.052, .040, .046), FERRO), bola((0, 0, -.31), (.034, .034, .038), FERRO)] + [bola((0, y, .165), (.022, .012, .026), m_luz("gema", (1., .08, .01), 3.)) for y in (-.036, .036)]
    return grupo("espada", os_), [V((0, 0, Z0 + C * .97)), V((0, 0, Z0 + .05))]
ESPADA, LAMINA = espada()

# ------------------------------------------------------------ poses (s=+1 esquerda, mão aberta; s=-1 direita, espada)
UM, AN, CX, CN = .41, .385, .565, .52; QZ = 1.235
def eixo(u, b):
    """giro da espada: u = rumo da ponta, b = para onde olha um dos gumes"""
    z = V(u).normalized(); x = V(b); x = (x - z * x.dot(z)).normalized(); return Matrix((x, z.cross(x), z)).transposed().to_quaternion()
BASE = dict(inc=6., tor=0., rol=0., z=-.03, y=0., cab=6., vir=0., boca=0., D=V((-.60, -.22, 1.16)), F=eixo((-.62, -.66, -.26), (.8, -.7, 0)), E=V((.60, -.20, 1.14)), G=V((-.15, -.75, -.65)), pe=V((-.24, -.08, 0)), pd=V((.24, .08, 0)), le=0., ld=0., ab=.55, bt=0.)
BASE["pe"], BASE["pd"] = V((.25, -.12, 0)), V((-.25, .10, 0))
def P(**k): return dict(BASE, **k)
CH = {
 "golpe": [(0, P()), (.14, P(tor=-22, inc=2, z=-.06, D=V((-.62, .10, 1.62)), F=eixo((-.75, .35, .55), (.3, -.9, .3)), ab=.75)), (.34, P(tor=-48, inc=-4, vir=30, z=-.02, D=V((-.55, .32, 1.92)), F=eixo((-.55, .75, .42), (-.6, -.7, .3)), E=V((.45, -.50, 1.35)), ab=1., bt=.5)),
           (.47, P(tor=-6, inc=16, z=-.12, y=-.10, D=V((-.42, -.62, 1.50)), F=eixo((-.72, -.68, .06), (.68, -.72, .0)), E=V((.66, -.05, 1.24)), pe=V((.27, -.34, 0)), ab=.8, bt=-.5)), (.58, P(tor=36, inc=22, z=-.17, y=-.16, vir=-14, D=V((.16, -.72, 1.26)), F=eixo((.72, -.68, -.12), (.68, .72, .0)), E=V((.70, .20, 1.24)), pe=V((.27, -.38, 0)), ab=.6, bt=-.6)),
           (.72, P(tor=54, inc=18, z=-.14, y=-.14, vir=-24, D=V((.34, -.52, 1.14)), F=eixo((.97, .10, -.16), (-.1, .97, .0)), E=V((.66, .28, 1.22)), pe=V((.27, -.36, 0)), ab=.6, bt=-.2)), (1, P())],
 "ruge": [(0, P()), (.24, P(inc=26, cab=24, z=-.16, D=V((-.62, -.24, 1.02)), E=V((.50, -.42, .98)), ab=.15, bt=-.6, F=eixo((-.55, -.70, -.40), (0, -.4, 1)))), (.44, P(inc=-10, cab=-24, boca=1, z=.0, D=V((-.86, .02, 1.42)), F=eixo((-.86, -.12, .62), (.55, -.45, .75)), E=V((.80, -.14, 1.78)), G=V((.30, -.60, .90)), ab=1.12, bt=.5)),
          (.84, P(inc=-12, cab=-27, boca=1, z=.01, D=V((-.88, .02, 1.44)), F=eixo((-.86, -.12, .62), (.55, -.45, .75)), E=V((.82, -.14, 1.84)), G=V((.30, -.60, .90)), ab=1.18, bt=.35)), (1, P())],
 "conjura": [(0, P()), (.22, P(tor=26, inc=2, cab=2, z=-.07, D=V((-.68, .06, 1.20)), E=V((.52, .02, 1.34)), G=V((.0, -.4, .9)), pe=V((.27, -.20, 0)), ab=.35, bt=-.4)), (.42, P(tor=-12, inc=2, vir=6, cab=-2, z=-.10, y=-.05, D=V((-.80, .16, 1.24)), F=eixo((-.86, -.10, -.42), (.3, -.9, 0)), E=V((.66, -.62, 2.16)), G=V((.1, -.5, .9)), pe=V((.27, -.34, 0)), ab=1.0, bt=.45)),
            (.80, P(tor=-10, inc=-2, vir=5, cab=-7, z=-.09, y=-.05, boca=.45, D=V((-.80, .18, 1.26)), F=eixo((-.86, -.10, -.42), (.3, -.9, 0)), E=V((.68, -.52, 2.30)), G=V((.1, -.4, .9)), pe=V((.27, -.34, 0)), ab=1.10, bt=.25)), (1, P())],
 "crava": [(0, P()), (.30, P(inc=-8, cab=-8, z=.0, D=V((-.24, -.42, 2.34)), F=eixo((.05, -.12, -1), (.85, -.5, 0)), E=V((.16, -.46, 2.20)), ab=1.15, bt=.7)), (.44, P(inc=20, cab=8, z=-.20, y=-.04, boca=.7, D=V((-.20, -.62, 1.96)), F=eixo((.04, -.05, -1), (.85, -.5, 0)), E=V((.20, -.58, 1.84)), pe=V((.30, -.22, 0)), pd=V((-.30, .20, 0)), ab=.5, bt=-.6)),
           (.82, P(inc=17, cab=0, z=-.18, y=-.04, boca=.9, D=V((-.20, -.62, 1.94)), F=eixo((.04, -.05, -1), (.85, -.5, 0)), E=V((.20, -.58, 1.82)), pe=V((.30, -.22, 0)), pd=V((-.30, .20, 0)), ab=.95, bt=.2)), (1, P())],
 "surge": [(0, P(inc=44, cab=34, z=-.50, y=.0, D=V((-.52, -.46, 1.36)), F=eixo((-.52, -.60, -.56), (.8, -.7, 0)), E=V((.40, -.60, .34)), pe=V((.26, -.34, 0)), pd=V((-.26, .30, 0)), ld=38, ab=.0, bt=-.5)), (.30, P(inc=42, cab=30, z=-.48, D=V((-.52, -.46, 1.38)), F=eixo((-.52, -.60, -.56), (.8, -.7, 0)), E=V((.40, -.60, .36)), pe=V((.26, -.34, 0)), pd=V((-.26, .30, 0)), ld=36, ab=.03, bt=-.5)),
           (.66, P(inc=10, cab=2, z=-.06, D=V((-.66, -.22, 1.30)), F=eixo((-.70, -.60, -.05), (.7, -.8, 0)), E=V((.66, -.20, 1.20)), pd=V((-.25, .14, 0)), ab=1.05, bt=.7)), (1, P())]}
ANIM = {"idle": (8, 1.8, True, .4), "walk": (8, .96, True, 2.6), "golpe": (10, 1.05, False, .5), "ruge": (9, 1.7, False, .4), "surge": (8, 1.5, False, .3), "conjura": (9, 1.8, False, .4), "crava": (10, 1.9, False, .4)}
def mist(a, b, k): return {n: a[n].slerp(b[n], k) if n == "F" else a[n] + (b[n] - a[n]) * k for n in a}
def pose(an, t):
    n, T, laco, _ = ANIM[an]; w = TAU * t / T
    if an == "idle": p = P(); p["z"] += .012 * math.sin(w); p["inc"] += 1.6 * math.sin(w); p["cab"] -= 1.5 * math.sin(w - .5); p["bt"] = .16 * math.sin(w - .4); p["ab"] += .05 * math.sin(w); p["E"] = p["E"] + V((.014, 0, .02)) * math.sin(w - .3); p["D"] = p["D"] + V((-.012, 0, .02)) * math.sin(w - .3); return p
    if an == "walk":
        p = P(inc=13., cab=-3.); p["z"] = -.055 + .028 * math.cos(2 * w); p["tor"] = 9 * math.sin(w); p["rol"] = 2.4 * math.cos(w); p["vir"] = -6 * math.sin(w); p["bt"] = .18 * math.sin(2 * w); p["ab"] = .42
        for k, l, s, f in (("pe", "le", 1, 0.), ("pd", "ld", -1, math.pi)):
            u = ((w + f) / TAU) % 1; q = -.34 + .68 * (u / .58) if u < .58 else .34 - .68 * (lambda x: x * x * (3 - 2 * x))((u - .58) / .42); so = 0 if u < .58 else math.sin(math.pi * (u - .58) / .42)
            p[k] = V((s * .19, q, .15 * so)); p[l] = 0 if u < .42 else 26 * math.sin(math.pi * min(1, (u - .42) / .40)) if u < .82 else -12 * math.sin(math.pi * (u - .82) / .18)
        g = math.sin(w); p["E"] = V((.56, -.16 + .26 * g, 1.16 + .03 * abs(g))); p["D"] = V((-.60, -.20 - .14 * g, 1.17)); return p
    u = max(0, min(1, t / T)); c = CH[an]; i = 0
    while i < len(c) - 2 and u > c[i + 1][0]: i += 1
    k = (u - c[i][0]) / (c[i + 1][0] - c[i][0]); return mist(c[i][1], c[i + 1][1], k * k * (3 - 2 * k))
def base(z, y):
    z = z.normalized(); y = (y - z * y.dot(z)).normalized(); return Matrix((y.cross(z), y, z)).transposed().to_4x4()
def dois(o, h, a, b, dica):
    """dobra de dois ossos: devolve junta e ponta"""
    d = h - o; mx = a + b - .004
    if d.length > mx: d *= mx / d.length; h = o + d
    dm = d.length; dn = d.normalized(); x = (a * a - b * b + dm * dm) / (2 * dm); f = V(dica); f = (f - dn * f.dot(dn)).normalized(); return o + dn * x + f * math.sqrt(max(0, a * a - x * x)), h
R = math.radians; ESC_C = 1.20
def corpo(p):
    M = {}; q = Matrix.Translation((0, p["y"], QZ + p["z"])) @ Matrix.Rotation(R(p["tor"]) * .35, 4, "Z") @ Matrix.Rotation(R(p["inc"]) * .35, 4, "X") @ Matrix.Rotation(R(p["rol"]), 4, "Y"); M["quadril"] = q
    ve = q @ Matrix.Translation((0, 0, .10)) @ Matrix.Rotation(R(p["tor"]) * .15, 4, "Z") @ Matrix.Rotation(R(p["inc"]) * .20, 4, "X"); M["ventre"] = ve
    pe = ve @ Matrix.Translation((0, 0, .34)) @ Matrix.Rotation(R(p["tor"]) * .50, 4, "Z") @ Matrix.Rotation(R(p["inc"]) * .45, 4, "X"); M["peito"] = pe
    M["cabeca"] = pe @ Matrix.Translation((0, -.055, .465)) @ Matrix.Rotation(R(p["vir"]), 4, "Z") @ Matrix.Rotation(R(p["cab"]), 4, "X") @ Matrix.Diagonal((ESC_C,) * 3 + (1,))
    for s, al in ((1, "E"), (-1, "D")):
        o = pe @ V((s * .355, .015, .215)); h = V(p[al]) + V((0, p["y"], p["z"])); c, h = dois(o, h, UM, AN + .075, (s * .55, .75, -.45)); d2 = (h - c).normalized(); pu = c + d2 * AN; M[s] = (o, c, pu, h)
        tras = lambda z: (-z.cross(V((s, 0, .001))) * s) if False else V((s * .35, 1., .15))
        M[("b", s)] = Matrix.Translation(o) @ base(c - o, tras(0)) @ ESP[s]; M[("a", s)] = Matrix.Translation(c) @ base(h - c, tras(0)) @ ESP[s]
        fora = pe.to_3x3() @ V((s, 0, 0)); br = (c - o).normalized(); up = pe.to_3x3() @ V((0, 0, 1)); el = max(0, br.dot(fora) - .15); xo = (fora + up * el * .55).normalized(); zo = (up - xo * up.dot(xo)).normalized(); M[("o", s)] = Matrix.Translation(o + up * .030 + fora * .015) @ Matrix((xo, zo.cross(xo), zo)).transposed().to_4x4() if s > 0 else Matrix.Translation(o + up * .030 + fora * .015) @ Matrix((-xo, zo.cross(-xo), zo)).transposed().to_4x4() @ ESP[-1]
        if s < 0: g = p["F"].to_matrix() @ V((0, 0, 1)); y = pu - h; y = y - g * y.dot(g); y = (y if y.length > .02 else V((0, 1, 0))).normalized(); M[("m", s)] = Matrix.Translation(h) @ Matrix((y.cross(g), y, g)).transposed().to_4x4() @ Matrix.Diagonal((-1.12, 1.12, 1.12, 1))
        else: y = (pu - h).normalized(); g = V(p["G"]); y = (y - g.normalized() * .35).normalized(); z = V((0, 0, 1)) if abs(y.z) < .8 else V((0, -1, 0)); z = (z - y * z.dot(y)).normalized(); M[("m", s)] = Matrix.Translation(h) @ Matrix((y.cross(z), y, z)).transposed().to_4x4() @ Matrix.Diagonal((1.12, 1.12, 1.12, 1))
    for s, k, l in ((1, "pe", "le"), (-1, "pd", "ld")):
        o = q @ V((s * .155, .0, -.03)); f = V(p[k]); lv = R(p[l]); tz = f + V((0, 0, .125)) + V((0, 0, .20 * math.sin(max(0, lv)))) + V((0, -.10 * (1 - math.cos(lv)), 0)); j, h = dois(o, tz, CX, CN, (s * .28, -1., .15)); M[("cx", s)] = Matrix.Translation(o) @ base(o - j, V((0, 1, .1))) @ ESP[s]; M[("cn", s)] = Matrix.Translation(j) @ base(j - h, V((0, 1, .1))) @ ESP[s]
        M[("pe", s)] = Matrix.Translation(h) @ Matrix.Rotation(R(14 * s), 4, "Z") @ Matrix.Rotation(lv, 4, "X") @ Matrix.Translation((0, 0, -.025)) @ ESP[s]; M[("j", s)] = (o, j, h)
        co = (j - o).normalized(); M[("e", s)] = q @ Matrix.Translation((s * .225, -.02, -.015)) @ Matrix.Rotation(R(74) * s, 4, "Z") @ Matrix.Rotation(R(-13) - max(0, -co.y) * .35, 4, "X") @ Matrix.Translation((0, -.05, 0)) @ ESP[s]
    M["espada"] = Matrix.Translation(M[-1][3]) @ p["F"].to_matrix().to_4x4() @ Matrix.Diagonal((1.12, 1.12, 1.12, 1)); return M

# ------------------------------------------------------------ asas: osso do braço, punho e quatro dedos; couro entre eles
SOLTOS = []
def asas(M, ab, bt):
    """ab 0 = recolhida atrás, 1 = aberta; bt = batida (+ sobe)"""
    for o in SOLTOS: bpy.data.objects.remove(o, do_unlink=True)
    SOLTOS.clear(); pe = M["peito"]; mi = lambda a, b: a + (b - a) * ab
    def ang(az, el): return V((math.cos(el) * math.cos(az), math.cos(el) * math.sin(az), math.sin(el)))      # az 0 = para fora, 90 = para trás
    for s in (-1, 1):
        w = lambda p: pe @ V((s * p.x, p.y, p.z)); r = V((.135, .185, .215)); b = bt * .32
        cot = r + ang(R(mi(74, 34)), R(mi(50, 40)) + b * .8) * .52; pun = cot + ang(R(mi(62, 14)), R(mi(66, 48)) + b) * .64
        DD = [(mi(66, 2), mi(-46, 26), 1.18, .16), (mi(74, 6), mi(-62, -8), 1.34, .20), (mi(80, 14), mi(-74, -36), 1.26, .20), (mi(84, 30), mi(-82, -62), 1.10, .16)]; ded = []
        for az, el_, c, cu in DD:
            d = ang(R(az), R(el_) + b * 1.2); pf = pun + d * c; mei = (pun + pf) / 2 + V((.10, .05, cu)) * (.5 + .5 * ab); ded.append([(1 - t) ** 2 * pun + 2 * t * (1 - t) * mei + t * t * pf for t in (k / 24 for k in range(25))])
        cor_ = [(1 - t) * r + t * V((.10, .16, -.30)) + V((0, .05 * math.sin(math.pi * t), 0)) for t in (k / 24 for k in range(25))]      # onde o couro prende no corpo
        o_ = [tubo([w(x) for x in curva3([r, (r + cot) / 2 + V((0, .02, .05)), cot], 14)], [.060 - .016 * math.sin(math.pi * k / 13) for k in range(14)], PELE, 14, .3), tubo([w(x) for x in curva3([cot, (cot + pun) / 2 + V((.02, 0, .04)), pun], 14)], [.050 - .014 * math.sin(math.pi * k / 13) for k in range(14)], PELE, 14, .3), bola((0, 0, 0), (.060, .060, .060), PELE), bola((0, 0, 0), (.052, .052, .052), PELE)]
        o_[2].location = w(cot); o_[3].location = w(pun); o_[2].parent = o_[3].parent = PIV; o_.append(tubo([w(x) for x in curva3([pun, pun + V((.02, -.05, .14)), pun + V((.10, -.10, .22))], 14)], [.036 * (1 - k / 13) + .001 for k in range(14)], CHIFRE, 12, .1)); o_.append(tubo([w(x) for x in curva3([cot, cot + V((-.02, .05, .10)), cot + V((-.02, .02, .19))], 12)], [.032 * (1 - k / 11) + .001 for k in range(12)], CHIFRE, 12, .1))
        for d in ded: o_.append(tubo([w(x) for x in d] + [w(d[-1] + (d[-1] - d[-2]) * 1.6)], [.024 * (1 - .62 * k / 24) + .006 * math.exp(-((k - 11) / 1.6) ** 2) for k in range(25)] + [.001], PELE, 10, .2))
        def folha(a, c, rai, su, rec):
            N, K = 24, 16; vs, fs, uv = [], [], []
            for j in range(K + 1):
                v = j / K; re = 1 - rec * math.sin(math.pi * v) ** .8
                for i in range(N + 1):
                    u = i / N * re; x = u * 24; k = min(23, int(x)); e = x - k; pa = a[k].lerp(a[k + 1], e); pc = c[k].lerp(c[k + 1], e); q = pa.lerp(pc, v); q = q + V((0, .13, -.02)) * math.sin(math.pi * v) * u * su + V((0, .010 * math.sin(v * 19 + u * 6), 0)) * u; vs.append(w(q)); uv.append(((v + rai) * .55, i / N))
            for j in range(K):
                for i in range(N): f = (j * (N + 1) + i, j * (N + 1) + i + 1, (j + 1) * (N + 1) + i + 1, (j + 1) * (N + 1) + i); fs.append(f)
            o = malha("couro", vs, fs, ASA); y = o.data.uv_layers.new(name="UV")
            for lp in o.data.loops: y.data[lp.index].uv = uv[lp.vertex_index]
            m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .006; return o
        for i in range(3): o_.append(folha(ded[i], ded[i + 1], i + (4 if s < 0 else 0), 1., .26))
        # o último pano vai do dedo de baixo ao corpo, por dentro do braço da asa
        bra = [r.lerp(cot, t * 2) if t < .5 else cot.lerp(pun, t * 2 - 1) for t in (k / 24 for k in range(25))]; vs = []; N, K = 24, 18; uv = []; fs = []
        for i in range(N + 1):
            alto = bra[i]; t = i / N; bai = cor_[24].lerp(ded[3][24], t) + V((0, .03, .30)) * math.sin(math.pi * t) * (.4 + .6 * ab)
            for j in range(K + 1): v = j / K; vs.append(w(alto.lerp(bai, v) + V((0, .12, 0)) * math.sin(math.pi * v) * math.sin(math.pi * t))); uv.append((t * .9 + 3 + (4 if s < 0 else 0), v))
        for i in range(N):
            for j in range(K): fs.append((i * (K + 1) + j, i * (K + 1) + j + 1, (i + 1) * (K + 1) + j + 1, (i + 1) * (K + 1) + j))
        o = malha("couro", vs, fs, ASA); y = o.data.uv_layers.new(name="UV")
        for lp in o.data.loops: y.data[lp.index].uv = uv[lp.vertex_index]
        m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .006; o_.append(o); SOLTOS.extend(o_)

# ------------------------------------------------------------ panos da cintura
def saia(y0, larg, comp, s):
    def f(a, v): x = a * larg * (1 + .35 * v); return (x, y0 * (1 - .25 * (a * 1.0) ** 2) + s * .05 * v, -.10 - comp * v)
    return f
FRENTE = Pano("frente", TRAPO, [-1 + 2 * i / 27 for i in range(28)], 40, saia(-.215, .120, .82, -1), [0], lambda M: M["ventre"], False, .30, 1.)
ATRAS = Pano("atras", TRAPO, [-1 + 2 * i / 43 for i in range(44)], 46, saia(.200, .215, 1.00, 1), [0], lambda M: M["ventre"], False, .50, 1.7); PANOS = [FRENTE, ATRAS]
def colisores(M):
    n = lambda v: np.array(v); q = M["ventre"]; r = [(n(q @ V((-.10, 0, -.10))), n(q @ V((.10, 0, -.10))), .19, .19)]
    for s in (-1, 1): o, j, h = M[("j", s)]; r += [(n(o), n(j), .165, .125), (n(j), n(h), .125, .095)]
    return r
def simular(an):
    n, T, laco, vento = ANIM[an]; H = 1 / 70; ini = -T * 3 if laco else -1.4; t = ini; pz = pose(an, 0 if not laco else t); M = corpo(pz); fora = []; quando = [T * i / n for i in range(n)] if laco else [T * i / (n - 1) for i in range(n)]
    for p in PANOS: p.inicia(M)
    while len(fora) < n:
        pz = pose(an, max(0, t) if not laco else t); M = corpo(pz); cols = colisores(M); w = TAU * t / T if laco else TAU * t / 1.4
        for p in PANOS:
            X = p.P; v = np.linspace(0, 1, p.nv)[:, None]; f = np.zeros_like(X); f[..., 2] = -9.; f[..., 1] = (vento * 1.3 + 1.0 * np.sin(w + X[..., 2] * 5 + X[..., 0] * 5)) * v; f[..., 0] = .6 * v * np.sin(w + 2 + X[..., 2] * 4.); p.passo(M, f * H * H, cols, 10)
        if t >= quando[len(fora)] - H / 2: fora.append(dict(M=M, p=pz, panos=[p.P.copy() for p in PANOS]))
        t += H
    return fora
def mostra(q):
    M = q["M"]
    for o, k in ((PEITO, "peito"), (VENTRE, "ventre"), (CABECA, "cabeca"), (ESPADA, "espada")): o.matrix_local = M[k]
    for s in (-1, 1):
        for d, k in ((OMBRO, "o"), (BRACO, "b"), (ANTE, "a"), (MAO, "m"), (COXA, "cx"), (CANELA, "cn"), (PE, "pe"), (ESCAR, "e")): d[s].matrix_local = M[(k, s)]
    BOCA.value = q["p"]["boca"]; asas(M, q["p"]["ab"], q["p"]["bt"])
    for p, X in zip(PANOS, q["panos"]): p.o.data.vertices.foreach_set("co", X.reshape(-1).astype("f4")); p.o.data.update()

corte("# ------------------------------------------------------------ câmera e luz", "ped = {}")
for o in [o for o in sc.objects if o.type == "LIGHT" and o.data.type == "SUN"]: bpy.data.objects.remove(o, do_unlink=True)
lamp(5.2, (1., .86, .74), (50, 0, -55), 6); lamp(6.0, (1., .30, .20), (62, 0, 150), 4); lamp(2.2, (.55, .45, 1.), (66, 0, -150), 6); lamp(1.4, (.75, .66, .80), (70, 0, 40), 30); bg.inputs[1].default_value = .6; sc.view_settings.exposure = .22
for x in ("High Contrast", "Filmic - High Contrast", "AgX - High Contrast", "Medium High Contrast"):
    try: sc.view_settings.look = x; break
    except TypeError: pass
cam.location = (0, -16 * math.cos(el), 16 * math.sin(el) + 1.45)
ped = {}
for x in PREV.split(",") if PREV else []: a, k = x.split(":"); ped.setdefault(a, []).append(int(k))
quais = list(ped) if ped else op("--anims", ",".join(ANIM)).split(","); PT = {}
for an in quais:
    qs = simular(an); PT[an] = [[None] * len(qs) for _ in range(8)]
    for k, q in enumerate(qs):
        if ped and k not in ped[an]: continue
        feito = lambda d: os.path.join(SAIDA, "%s_%d_%02d.png" % (an, d, k)); falta = any(not os.path.exists(feito(d)) for d in DIRS)
        if falta: mostra(q)
        for d in DIRS:
            a = d * math.pi / 4; PIV.rotation_euler = (0, 0, math.atan2(-math.sin(a) * 2, math.cos(a)) + math.pi / 2); bpy.context.view_layer.update(); M = q["M"]
            PT[an][d][k] = tela(M["espada"] @ LAMINA[0]) + tela(M["espada"] @ LAMINA[1]) + tela(M["cabeca"] @ V((0, -.12, -.09))) + tela(M["peito"] @ V((0, -.23, .085))) + [round((PIV.matrix_world @ (M["espada"] @ LAMINA[0])).y, 2)] + tela(M[("m", 1)] @ V((0, -.08, 0)))
            sc.render.filepath = feito(d)
            if not os.path.exists(sc.render.filepath): bpy.ops.render.render(write_still=True)          # retoma de onde parou
    if not ped: json.dump(PT[an], open(os.path.join(SAIDA, "pontos_%s.json" % an), "w"))
from bpy_extras.object_utils import world_to_camera_view as wc; p = wc(sc, cam, V((0, 0, 0))); print("PE", round(p.x * TAM, 1), round((1 - p.y) * TAM, 1), "FEITO", flush=True)
