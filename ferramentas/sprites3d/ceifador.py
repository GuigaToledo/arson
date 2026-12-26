# Ceifador (Necromancer): esqueleto encapuzado que flutua, manto rasgado simulado, foice e lanterna de almas.
# uso: blender -b --factory-startup --python ceifador.py -- <saida> <caveira.npz> [--previa anim:quadro,anim:quadro] [--dirs 0,2] [--anims idle,walk]
# No máximo 2 processos ao mesmo tempo: com 4 a placa de vídeo falhou (OPTIX_ERROR_CUDA_ERROR).
# Direções na ordem do jogo (E SE S SW W NW N NE). Grava <anim>_<dir>_<quadro>.png e pontos.json (lanterna e lâmina, em px a partir do pé).
import bpy, bmesh, sys, os, math, random, json, time
import numpy as np
from mathutils import Matrix, Vector as V, Quaternion, noise
A = sys.argv[sys.argv.index("--") + 1:]; SAIDA = os.path.abspath(A[0]); CAV = np.load(A[1])
op = lambda n, p: A[A.index(n) + 1] if n in A else p
PREV = op("--previa", ""); DIRS = [int(x) for x in op("--dirs", "0,1,2,3,4,5,6,7").split(",")]
HD = float(os.environ.get("HD", "1")); PXM, TAM = 126.0 * HD, int(640 * HD); TAU = math.tau
os.makedirs(SAIDA, exist_ok=True); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; random.seed(7)
PIV = bpy.data.objects.new("pivo", None); sc.collection.objects.link(PIV)

# ------------------------------------------------------------ materiais
def rede(nome):
    m = bpy.data.materials.new(nome); m.use_nodes = True; t = m.node_tree; return m, t.nodes, t.links, next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED")
def ruido(n, l, esc, det, vet=None, dist=0.):
    r = n.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = esc; r.inputs["Detail"].default_value = det; r.inputs["Distortion"].default_value = dist
    if vet: l.new(vet, r.inputs["Vector"])
    return r.outputs[0]
def rampa(n, l, ent, cs):
    c = n.new("ShaderNodeValToRGB"); e = c.color_ramp.elements; e[0].position, e[0].color = cs[0][0], (*cs[0][1], 1); e[1].position, e[1].color = cs[-1][0], (*cs[-1][1], 1)
    for p, k in cs[1:-1]: e.new(p).color = (*k, 1)
    l.new(ent, c.inputs[0]); return c.outputs[0]
def conta(n, l, o, a, b):
    m = n.new("ShaderNodeMath"); m.operation = o
    for i, x in enumerate((a, b)):
        if hasattr(x, "links"): l.new(x, m.inputs[i])
        else: m.inputs[i].default_value = x
    return m.outputs[0]
def relevo(n, l, b, h, f, d):
    p = n.new("ShaderNodeBump"); p.inputs["Strength"].default_value = f; p.inputs["Distance"].default_value = d; l.new(h, p.inputs["Height"]); l.new(p.outputs[0], b.inputs["Normal"])
def m_osso():
    m, n, l, b = rede("osso"); co = n.new("ShaderNodeTexCoord").outputs["Object"]; b.inputs["Roughness"].default_value = .5
    x = conta(n, l, "MULTIPLY", conta(n, l, "ADD", ruido(n, l, 30, 7, co), ruido(n, l, 7, 4, co)), .5)
    cor = rampa(n, l, x, [(.36, (.10, .055, .03)), (.46, (.42, .31, .18)), (.60, (.78, .67, .47))])
    ao = n.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .05; mx = n.new("ShaderNodeMix"); mx.data_type = "RGBA"; e = [i for i in mx.inputs if i.type == "RGBA"]; e[0].default_value = (.02, .01, .02, 1)
    l.new(conta(n, l, "POWER", ao.outputs["AO"], 1.5), mx.inputs[0]); l.new(cor, e[1]); l.new(next(o for o in mx.outputs if o.type == "RGBA"), b.inputs["Base Color"]); relevo(n, l, b, x, .5, .005); return m
def m_pano(nome, escuro, claro, rasgo, franja, sem):
    """pano velho: trama, manchas, barra gasta e rasgada (a rasgadura é recorte no material: v=1 é a barra)"""
    m, n, l, b = rede(nome); uv = n.new("ShaderNodeTexCoord").outputs["UV"]; s = n.new("ShaderNodeSeparateXYZ"); l.new(uv, s.inputs[0]); U, W = s.outputs[0], s.outputs[1]
    def linha(esc, sx):
        c = n.new("ShaderNodeCombineXYZ"); l.new(U, c.inputs[0]); c.inputs[1].default_value = sx + sem; return ruido(n, l, esc, 2, c.outputs[0])
    man = ruido(n, l, 9, 6, uv, .4); fio = ruido(n, l, 60, 3, uv)
    y = conta(n, l, "ADD", conta(n, l, "MULTIPLY", man, .75), conta(n, l, "MULTIPLY", W, .28))
    l.new(rampa(n, l, y, [(.30, escuro), (.80, claro)]), b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .82
    if "Sheen Weight" in b.inputs: b.inputs["Sheen Weight"].default_value = .18; b.inputs["Sheen Roughness"].default_value = .4; b.inputs["Sheen Tint"].default_value = (.55, .45, .9, 1)
    relevo(n, l, b, conta(n, l, "ADD", conta(n, l, "MULTIPLY", man, 1.2), conta(n, l, "MULTIPLY", fio, .5)), .55, .012)
    lim = conta(n, l, "ADD", conta(n, l, "MULTIPLY", conta(n, l, "SUBTRACT", linha(franja, 1.), .40), rasgo * 2.6), conta(n, l, "MULTIPLY", conta(n, l, "SUBTRACT", linha(franja * 4.2, 5.), .42), rasgo * 1.2))
    fim = conta(n, l, "GREATER_THAN", conta(n, l, "SUBTRACT", 1.0 - rasgo * .10, conta(n, l, "MAXIMUM", lim, 0.)), W)
    fu = n.new("ShaderNodeMapping"); fu.inputs["Scale"].default_value = (2.2, 1., 1.); fu.inputs["Location"].default_value = (sem, 0, 0); l.new(uv, fu.inputs[0]); bu = ruido(n, l, 7, 3, fu.outputs[0])
    furo = conta(n, l, "LESS_THAN", bu, conta(n, l, "SUBTRACT", .86, conta(n, l, "MULTIPLY", W, .22)))
    l.new(conta(n, l, "MULTIPLY", fim, furo), b.inputs["Alpha"]); return m
def m_liso(nome, c1, c2, metal, rug, esc=14, rel=.5):
    m, n, l, b = rede(nome); co = n.new("ShaderNodeTexCoord").outputs["Object"]; x = ruido(n, l, esc, 7, co, .3); l.new(rampa(n, l, x, [(.35, c1), (.66, c2)]), b.inputs["Base Color"])
    b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rug; relevo(n, l, b, x, rel, .006); return m
def m_luz(nome, cor, f):
    m, n, l, b = rede(nome); b.inputs["Base Color"].default_value = (0, 0, 0, 1); b.inputs["Emission Color"].default_value = (*cor, 1); b.inputs["Emission Strength"].default_value = f; return m
OSSO = m_osso(); FERRO = m_liso("ferro", (.018, .016, .022), (.13, .115, .15), .85, .42, 16); ACO = m_liso("aco", (.10, .10, .125), (.44, .44, .52), .95, .30, 9, .25); FIO = m_liso("fio", (.62, .62, .72), (.95, .95, 1.), .9, .16, 8, .1)
PAU = m_liso("pau", (.018, .011, .012), (.13, .080, .062), 0, .6, 24, 1.); CORDA = m_liso("corda", (.05, .035, .03), (.24, .17, .12), 0, .8, 40, 1.); VIDRO = m_luz("vidro", (.20, .04, .62), .16); RUNA = m_luz("runa", (.48, .12, 1.), 2.4); BREU = m_luz("breu", (.004, .002, .008), 1.)
MANTO = m_pano("manto", (.006, .004, .011), (.058, .040, .084), .42, 12, 0.); FORRO = m_pano("forro", (.004, .003, .008), (.034, .021, .052), .34, 15, 3.); GOLA = m_pano("gola", (.008, .005, .014), (.078, .056, .108), .46, 14, 7.); CAPUZ = m_pano("capuz", (.008, .005, .014), (.078, .056, .108), .0, 9, 13.)

# ------------------------------------------------------------ peças rígidas
def malha(nome, vs, fs, mat, liso=True, pai=PIV):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in vs], [], fs); me.materials.append(mat); me.polygons.foreach_set("use_smooth", [liso] * len(me.polygons)); o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o); o.parent = pai; return o
def tubo(pts, raios, mat, seg=12, rug=0., fecha=False):
    """tubo ao longo de pontos, com raio por ponto"""
    pts = [V(p) for p in pts]; vs, fs = [], []; n = len(pts); ref = V((0, 0, 1)); lado = None
    for i, p in enumerate(pts):
        d = (pts[(i + 1) % n if fecha else min(i + 1, n - 1)] - pts[i - 1 if fecha else max(i - 1, 0)]).normalized()
        if lado is None: lado = d.cross(ref if abs(d.z) < .9 else V((1, 0, 0))).normalized()
        lado = (lado - d * lado.dot(d)).normalized(); c = d.cross(lado); r = raios[i] if hasattr(raios, "__len__") else raios
        for j in range(seg):
            a = TAU * j / seg; e = 1 + rug * noise.noise(p * 38 + V((math.cos(a), math.sin(a), 0)) * 1.4); vs.append(p + (lado * math.cos(a) + c * math.sin(a)) * r * e)
    for i in range(n if fecha else n - 1):
        for j in range(seg): fs.append((i * seg + j, i * seg + (j + 1) % seg, (i + 1) % n * seg + (j + 1) % seg, (i + 1) % n * seg + j))
    if not fecha: fs += [tuple(range(seg))[::-1], tuple((n - 1) * seg + j for j in range(seg))]
    return malha("tubo", vs, fs, mat)
def osso(a, b, r, cab=1., mat=OSSO):
    a, b = V(a), V(b); c = (b - a).length; ps, rs = [], []
    for i in range(23):
        y = c * i / 22; w = r * 1.1; ps.append(a.lerp(b, i / 22)); rs.append(r * (.64 + .42 * cab * (math.exp(-((y - r * .8) / w) ** 2) + math.exp(-((c - y - r * .8) / w) ** 2))) * math.sqrt(min(1, y / r + .10) * min(1, (c - y) / r + .10)))
    return tubo(ps, rs, mat, 12, .22)
def grupo(nome, objs):
    g = bpy.data.objects.new(nome, None); sc.collection.objects.link(g); g.parent = PIV
    for o in objs: o.parent = g
    return g
def bola(c, r, mat):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=1); me = bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free(); me.materials.append(mat); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); o = bpy.data.objects.new("b", me); sc.collection.objects.link(o); o.location = c; o.scale = r if hasattr(r, "__len__") else (r,) * 3; return o

# peito: origem a 1,42 m; +X é a esquerda dele, -Y a frente
pt = []
for i in range(8):                                                      # costelas
    z = .165 - i * .040; w = (.085, .112, .130, .140, .145, .142, .132, .112)[i]; pf = (.075, .092, .104, .110, .110, .104, .092, .060)[i]; fim = (1.42, 1.42, 1.40, 1.38, 1.32, 1.22, 1.08, .86)[i] * math.pi / 1.5
    for s in (-1, 1):
        ps = [];
        for k in range(17):
            a = fim * k / 16; ps.append((s * w * math.sin(a), .035 + pf * math.cos(a) * .95 - .02, z - .055 * (k / 16) ** 1.3 + .012 * math.sin(a)))
        pt.append(tubo(ps, [.0115 - .003 * abs(k / 16 - .4) for k in range(17)], OSSO, 9, .2))
pt.append(tubo([(0, -.082, .135), (0, -.090, .09), (0, -.098, .03), (0, -.100, -.03), (0, -.094, -.065)], [.014, .020, .017, .018, .007], OSSO, 12, .2))
for i in range(15): z = .29 - i * .040; pt += [bola((0, .070 + .012 * math.sin(i * .5), z), (.024, .022, .0165), OSSO), osso((0, .082, z), (0, .122, z - .014), .008)]
for s in (-1, 1): pt += [osso((s * .018, -.078, .150), (s * .195, -.010, .175), .015), bola((s * .205, .0, .150), .027, OSSO)]
PEITO = grupo("peito", pt)
# cabeça: caveira e capuz
cv = malha("caveira", CAV["v"], [tuple(f) for f in CAV["f"].tolist()], OSSO); cv.scale = (1.06,) * 3
def capuz():
    """aba em volta do rosto (s=0) até a ponta caída atrás (s=1); a = volta do rosto, 0 no alto"""
    NA, NS = 72, 44; vs, fs = [], []
    for i in range(NS):
        s = i / (NS - 1)
        for j in range(NA):
            mx = math.radians(150 + 32 * min(1, max(0, s - .18) * 3)); a = (j / (NA - 1) * 2 - 1) * mx; q = 1 - s; ab = abs(a) / mx
            larg = (.132 + .030 * math.sin(min(s * 2.4, 1.57)) ) * math.sqrt(max(0, 1 - max(0, s - .38) ** 2 / .40)) ; alto = .165 * math.sqrt(max(0, 1 - max(0, s - .45) ** 2 / .36)); baixo = .235 + .05 * min(1, s * 3); larg = max(larg, .118 * min(1, max(0, -math.cos(a)) * 1.6)) if s < .97 else larg
            x = larg * math.sin(a) * (1 + .10 * ab); z = .035 + (alto * math.cos(a) if math.cos(a) > 0 else baixo * math.cos(a))
            y = -.150 + .030 * ab ** 2 - .030 * (1 - ab) ** 2 * q + s * (.325 - .09 * max(0, -math.cos(a)))
            z += .050 * math.exp(-(s * 5) ** 2) * (1 - ab) ** 2 - .10 * s ** 3 * (1 - ab)                    # bico na testa, ponta mole atrás
            if s > .70: e = math.sqrt(max(0, 1 - ((s - .70) / .30) ** 2)); x *= e; z = -.045 + (z + .045) * e
            p = V((x, y, z)); d = V((math.sin(a), .3 * s, math.cos(a)))
            f = .012 * math.sin(a * 5 + s * 5) * s + .010 * math.sin(a * 11 - s * 9 + 1) * s + .020 * noise.noise(V((x * 9, y * 7, z * 9))) + .011 * noise.noise(V((x * 24, y * 14, z * 24)))
            vs.append(p + d * f)
    for i in range(NS - 1):
        for j in range(NA - 1): fs.append((i * NA + j, i * NA + j + 1, (i + 1) * NA + j + 1, (i + 1) * NA + j))
    o = malha("capuz", vs, fs, CAPUZ); uv = o.data.uv_layers.new(name="UV")
    for lp in o.data.loops: k = lp.vertex_index; uv.data[lp.index].uv = (k % NA / NA * 1.4, k // NA / NS * .5)
    m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .013; m.offset = 1; m = o.modifiers.new("b", "SUBSURF"); m.levels = m.render_levels = 1; return o
fundo = bola((0, .055, -.01), (.112, .090, .150), BREU)                # escuridão atrás da caveira
CABECA = grupo("cabeca", [cv, capuz(), fundo])

# foice: origem na mão, +Z para a lâmina, a lâmina sai para +X e a ponta desce
def foice():
    os_ = []; ps, rs = [], []
    for i in range(70):
        z = -1.02 + 2.12 * i / 69; ps.append((.030 * math.sin(z * 2.6 + .4) + .008 * math.sin(z * 11), .012 * math.sin(z * 7), z)); rs.append(.0245 + .005 * noise.noise(V((0, 0, z * 9))) + .010 * math.exp(-((z + 1.0) / .05) ** 2) + .006 * math.exp(-((z - 1.02) / .10) ** 2))
    os_.append(tubo(ps, rs, PAU, 14, .30))
    for z0, n, r in ((-.09, 9, .0285), (.86, 6, .031), (-.98, 4, .031)):   # couro e corda no punho e no engaste
        for i in range(n): z = z0 + i * .021; os_.append(tubo([(.030 * math.sin(z * 2.6 + .4) + r * math.cos(a), r * math.sin(a), z + .006 * math.sin(a)) for a in (TAU * k / 16 for k in range(16))], .0088, CORDA, 7, .3, True))
    B = V((.025, 0, 1.04)); N, M = 72, 12; vs, fs = [], []                  # lâmina: costas em arco e fio por baixo
    def ce(t): return V((-.085 + 1.10 * math.sin(t * 1.62) , 0, .115 * math.sin(t * 3.0) * (1 - t * .2) - .50 * t ** 2.3))
    borda = []
    for i in range(N + 1):
        t = i / N; c = ce(t); d = (ce(min(1, t + .01)) - ce(max(0, t - .01))).normalized(); q = V((d.z, 0, -d.x)); larg = .165 * (1 - t) ** .62 * (.80 + .20 * math.sin(min(1, t * 5) * 1.57)) + .001
        dente = .010 * max(0, noise.noise(V((t * 16, 3, 0)))) + (.018 if .16 < t < .19 else 0)
        for lado in (1, -1):
            for j in range(M + 1):
                w = j / M; g = (.0125 * (1 - t) ** .5 + .0016) * (min(1, w * 9) if w < .11 else 1 - .30 * (w > .22) if w < .62 else .70 * (1 - (w - .62) / .38)) + .0003
                p = B + c + q * (w * (larg - dente * (w > .8))); vs.append(p + V((0, lado * g, 0)))
        borda.append(B + c + q * larg)
    L = M + 1; T = 2 * L; mats = []
    for i in range(N):
        for s in (0, 1):
            for j in range(M):
                a, b = i * T + s * L + j, i * T + s * L + j + 1; f = (a, b, b + T, a + T); fs.append(f if s else f[::-1]); mats.append(1 if j >= 8 else 0)
        fs += [(i * T, (i + 1) * T, (i + 1) * T + L, i * T + L), (i * T + M, i * T + L + M, (i + 1) * T + L + M, (i + 1) * T + M)]; mats += [0, 1]
    o = malha("lamina", vs, fs, ACO); o.data.materials.append(FIO); o.data.polygons.foreach_set("material_index", mats); os_.append(o)
    for lado in (1, -1):                                                     # veio de alma rachando a lâmina
        def vp(t, w): c = ce(t); d = (ce(t + .01) - ce(t - .01)).normalized(); la = .165 * (1 - t) ** .62; return B + c + V((d.z, 0, -d.x)) * la * w + V((0, lado * .0118 * (1 - t) ** .5, 0))
        os_.append(tubo([vp(t, .34 + .10 * noise.noise(V((t * 21, 1, 0)))) for t in (.06 + .74 * k / 60 for k in range(61))], [.0044 * math.sin(math.pi * k / 60) ** .5 + .0004 for k in range(61)], RUNA, 6))
        for t0, dt, w1 in ((.14, .05, .60), (.24, -.04, .10), (.33, .05, .62), (.45, .05, .08), (.55, .04, .58)): os_.append(tubo([vp(t0 + dt * k / 8, .34 + (w1 - .34) * k / 8 + .05 * noise.noise(V((k * .9, t0 * 50, 0)))) for k in range(9)], [.0030 * (1 - k / 8) + .0003 for k in range(9)], RUNA, 6))
    for i in range(5):                                                       # garras de osso que prendem a lâmina
        z = .90 + i * .052; s = 1 if i % 2 else -1; os_.append(tubo([(-.045, s * .010, z - .02), (-.040, s * .036, z + .01), (.010, s * .040, z + .035), (.060, s * .026, z + .055), (.095, s * .012, z + .045)], [.010, .013, .012, .009, .002], OSSO, 9, .25))
    os_ += [tubo([(-.02, 0, 1.06), (-.05, 0, 1.13), (-.10, 0, 1.17), (-.17, 0, 1.16)], [.026, .024, .016, .002], OSSO, 10, .25), tubo([(.0, 0, -1.0), (.004, 0, -1.08), (.0, 0, -1.16)], [.020, .013, .001], FERRO, 10, .1)]
    return grupo("foice", os_), [(B + ce(.98)) * 1.14, (B + ce(.12)) * 1.14]
FOICE, LAMINA = foice()

# lanterna: origem no gancho (corrente em cima), corpo pendurado para -Z; centro da chama em (0,0,-.33)
def lanterna():
    os_ = []; r, z1, z0 = .072, -.215, -.425
    for i in range(6): z = -.012 - i * .027; e = i % 2; os_.append(tubo([((.0125 * math.cos(a)) * (1 - e), .0125 * math.cos(a) * e, z + .0195 * math.sin(a)) for a in (TAU * k / 14 for k in range(14))], .0040, FERRO, 7, 0, True))
    os_.append(tubo([(0, 0, -.165), (0, 0, -.180), (0, 0, -.200), (0, 0, -.214), (0, 0, -.224)], [.006, .020, .058, .094, .098], FERRO, 6)); os_.append(tubo([(0, 0, -.224), (0, 0, -.236)], [.098, .080], FERRO, 6))
    os_.append(tubo([(0, 0, z0 + .012), (0, 0, z0), (0, 0, z0 - .016), (0, 0, z0 - .040), (0, 0, z0 - .075)], [.076, .092, .086, .034, .002], FERRO, 6))
    for i in range(6):
        a = TAU * i / 6; c, s = math.cos(a), math.sin(a); os_.append(tubo([(c * .078, s * .078, z1 - .015), (c * .088, s * .088, -.32), (c * .078, s * .078, z0 + .005)], [.0075, .0062, .0075], FERRO, 8, .1))
        os_.append(tubo([(c * .094, s * .094, -.224), (c * .118, s * .118, -.222), (c * .128, s * .128, -.198)], [.010, .007, .001], FERRO, 7))
    os_.append(tubo([(.084 * math.cos(a), .084 * math.sin(a), -.32) for a in (TAU * k / 24 for k in range(24))], .0045, FERRO, 7, 0, True))
    v = tubo([(0, 0, z1 - .012), (0, 0, -.32), (0, 0, z0 + .012)], [.062, .070, .062], VIDRO, 12); os_.append(v)
    ld = bpy.data.lights.new("chama", "POINT"); ld.energy = 5.0; ld.color = (.50, .18, 1.); ld.shadow_soft_size = .07; lo = bpy.data.objects.new("chama", ld); sc.collection.objects.link(lo); lo.location = (0, 0, -.32); os_.append(lo); v.visible_shadow = False; return grupo("lanterna", os_)
LANT = lanterna()

# mão fechada: eixo do que ela segura = Z, braço chega por +Y
def mao(s):
    o = [];
    for k in range(4):
        z = (.036 - k * .024); c = 1 - .10 * abs(k - 1.2); P = [(s * .012, .088, z * .55), (s * .040, .026, z), (s * .034, -.026 * c, z - .002), (-s * .008, -.041 * c, z - .003), (-s * .036, -.016, z - .002)]
        for a, b, r in zip(P, P[1:], (.0105, .0105, .0095, .0082)): o.append(osso(a, b, r, 1.05))
    P = [(-s * .008, .080, .010), (-s * .030, .040, .030), (-s * .034, .002, .042), (-s * .010, -.030, .048)]
    for a, b, r in zip(P, P[1:], (.0115, .0105, .009)): o.append(osso(a, b, r, 1.05))
    for i in range(6): o.append(bola((s * (.012 - .012 * (i % 3)), .094 + .016 * (i // 3), .014 - .014 * (i % 3) + .006), .012, OSSO))
    return grupo("mao", o)
MAO = {1: mao(1), -1: mao(-1)}; UMERO, ANTE = .315, .300
BR = {s: [grupo("umero", [osso((0, 0, 0), (0, 0, UMERO), .021)]), grupo("ante", [osso((.011, 0, 0), (.007, 0, ANTE - .02), .0145), osso((-.012, .002, .01), (-.007, 0, ANTE - .02), .0125)])] for s in (-1, 1)}

# ------------------------------------------------------------ poses (s=+1 esquerda, lanterna; s=-1 direita, foice)
def eixo(u, b):
    """giro da foice: u = cabo rumo à lâmina, b = para onde a lâmina aponta"""
    z = V(u).normalized(); x = V(b); x = (x - z * x.dot(z)).normalized(); return Matrix((x, z.cross(x), z)).transposed().to_quaternion()
BASE = dict(inc=5., tor=0., rol=0., z=0., y=0., cab=4., vir=0., D=V((-.43, -.20, 1.20)), F=eixo((-.30, .02, 1), (1, -.35, 0)), E=V((.40, -.36, 1.20)))
def P(**k): return dict(BASE, **k)
ANDA = P(inc=17., cab=-9., D=V((-.44, -.24, 1.16)), F=eixo((-.34, .16, 1), (1, -.30, 0)), E=V((.36, -.47, 1.20)))
CH = {
 "ceifa": [(0, P()), (.10, P(tor=-14, D=V((-.50, .02, 1.30)), F=eixo((-.62, .10, .8), (.6, -.8, 0)))), (.32, P(inc=-4, tor=-46, z=.05, cab=0, vir=30, D=V((-.50, .20, 1.36)), F=eixo((-.86, .50, .22), (-.50, -.86, 0)), E=V((.36, -.30, 1.28)))),
           (.47, P(inc=17, tor=-4, y=-.10, z=-.03, D=V((-.28, -.52, 1.16)), F=eixo((-.42, -.90, -.13), (.90, -.42, .0)), E=V((.52, .02, 1.22)))), (.58, P(inc=20, tor=38, y=-.14, z=-.04, D=V((.12, -.52, 1.12)), F=eixo((.66, -.75, -.10), (.75, .66, .0)), E=V((.52, .24, 1.26)))),
           (.70, P(inc=14, tor=52, y=-.10, z=-.02, vir=-20, D=V((.22, -.42, 1.16)), F=eixo((.98, -.05, .06), (.05, .98, .1)), E=V((.44, .30, 1.26)))), (1, P())],
 "solta": [(0, P()), (.30, P(inc=9, cab=16, E=V((.30, -.34, 1.02)))), (.52, P(inc=-9, cab=-16, z=.10, tor=-8, D=V((-.50, -.10, 1.24)), F=eixo((-.42, .05, 1), (1, -.35, 0)), E=V((.50, -.30, 2.02)))), (.86, P(inc=-10, cab=-18, z=.12, tor=-8, D=V((-.50, -.10, 1.25)), F=eixo((-.42, .05, 1), (1, -.35, 0)), E=V((.50, -.30, 2.05)))), (1, P(inc=-10, cab=-18, z=.12, tor=-8, D=V((-.50, -.10, 1.25)), F=eixo((-.42, .05, 1), (1, -.35, 0)), E=V((.50, -.30, 2.05))))]}
ANIM = {"idle": (8, 1.6, True, 0.0), "walk": (8, .9, True, 4.6), "ceifa": (10, 1.05, False, .6), "solta": (8, 1.15, False, .3)}      # quadros, duração, laço, vento de frente
def mist(a, b, k):
    r = {}
    for n in a: r[n] = a[n].slerp(b[n], k) if n == "F" else a[n] + (b[n] - a[n]) * k
    return r
def pose(an, t):
    n, T, laco, _ = ANIM[an]; w = TAU * t / T
    if laco:
        p = dict(BASE if an == "idle" else ANDA); f = 1. if an == "idle" else .7
        p["z"] = p["z"] + .035 * f * math.sin(w); p["inc"] += 1.4 * f * math.sin(w + 1); p["rol"] += (1.2 if an == "idle" else 2.6) * math.sin(w); p["cab"] += 2. * math.sin(w + 2); p["E"] = p["E"] + V((.012 * math.sin(w), 0, .016 * math.sin(w - .6))); p["D"] = p["D"] + V((0, 0, .014 * math.sin(w - .4))); return p
    u = max(0, min(1, t / T)); c = CH[an]; i = 0
    while i < len(c) - 2 and u > c[i + 1][0]: i += 1
    k = (u - c[i][0]) / (c[i + 1][0] - c[i][0]); return mist(c[i][1], c[i + 1][1], k * k * (3 - 2 * k))
def corpo(p):
    """matrizes de tudo para uma pose"""
    M = {}; R = math.radians; TR = Matrix.Translation((0, p["y"], .92 + p["z"]))
    q = TR @ Matrix.Rotation(R(p["tor"]) * .45, 4, "Z") @ Matrix.Rotation(R(p["inc"]) * .5, 4, "X") @ Matrix.Rotation(R(p["rol"]), 4, "Y"); M["quadril"] = q
    pe = q @ Matrix.Translation((0, 0, .50)) @ Matrix.Rotation(R(p["tor"]) * .55, 4, "Z") @ Matrix.Rotation(R(p["inc"]) * .5, 4, "X"); M["peito"] = pe
    M["cabeca"] = pe @ Matrix.Translation((0, -.035, .395)) @ Matrix.Rotation(R(p["vir"]), 4, "Z") @ Matrix.Rotation(R(p["cab"] + 6), 4, "X") @ Matrix.Diagonal((1.12, 1.12, 1.12, 1))
    for s, al in ((1, "E"), (-1, "D")):
        o = pe @ V((s * .205, 0, .150)); h = V(p[al]) + V((0, 0, p["z"])); d = h - o; mx = UMERO + ANTE + .05
        if d.length > mx: d *= mx / d.length; h = o + d
        dm = min(d.length, UMERO + ANTE - .004); dn = d.normalized(); a = (UMERO ** 2 - ANTE ** 2 + dm ** 2) / (2 * dm); hh = math.sqrt(max(0, UMERO ** 2 - a * a)); f = V((s * .75, .55, -.75)); f = (f - dn * f.dot(dn)).normalized(); c = o + dn * a + f * hh
        pu = c + (h - c).normalized() * ANTE; M[s] = (o, c, pu, h)
        def liga(a, b):
            z = (b - a).normalized(); x = z.cross(V((0, 1, .01))).normalized(); return Matrix.Translation(a) @ Matrix((x, z.cross(x), z)).transposed().to_4x4()
        M[("u", s)] = liga(o, c); M[("a", s)] = liga(c, pu)
        g = p["F"].to_matrix() @ V((0, 0, 1)) if s < 0 else V((-.25, -.95, .1)).normalized(); y = pu - h; y = (y - g * y.dot(g)); y = (y if y.length > 1e-4 else V((0, 1, 0))).normalized(); M[("m", s)] = Matrix.Translation(h) @ Matrix((y.cross(g), y, g)).transposed().to_4x4()
    M["foice"] = Matrix.Translation(M[-1][3]) @ p["F"].to_matrix().to_4x4() @ Matrix.Diagonal((1.14, 1.14, 1.14, 1)); return M

# ------------------------------------------------------------ pano
class Pano:
    def __init__(s, nome, mat, ang, linhas, ponto, preso, quadro, fecha, folga, rep):
        """ponto(a, v) = posição de repouso no quadro; preso = linhas fixas; folga = sobra de pano na horizontal, por v"""
        s.nome, s.fecha, s.quadro, s.preso = nome, fecha, quadro, preso; s.nu, s.nv = len(ang), linhas; s.R = np.array([[ponto(a, j / (linhas - 1)) for a in ang] for j in range(linhas)], dtype=float); vv = np.linspace(0, 1, linhas)[:, None]
        R = s.R; f = 1 + folga * vv ** .8; s.lu = np.linalg.norm(np.roll(R, -1, 1) - R, axis=2) * f; s.lv = np.linalg.norm(R[1:] - R[:-1], axis=2); s.w = np.ones((linhas, s.nu)); s.w[preso] = 0; s.P = None
        vs = R.reshape(-1, 3); nu = s.nu; fs = [(j * nu + i, j * nu + (i + 1) % nu, (j + 1) * nu + (i + 1) % nu, (j + 1) * nu + i) for j in range(linhas - 1) for i in range(nu if fecha else nu - 1)]
        s.o = malha(nome, vs, fs, mat); uv = s.o.data.uv_layers.new(name="UV")
        for pl in s.o.data.polygons:
            js = [(k // nu, k % nu) for k in pl.vertices]; vira = fecha and any(i == 0 for _, i in js) and any(i == nu - 1 for _, i in js)
            for lp, (j, i) in zip(pl.loop_indices, js): uv.data[lp].uv = (((i + nu if vira and i == 0 else i) / nu) * rep, j / (linhas - 1))
        m = s.o.modifiers.new("b", "SUBSURF"); m.levels = m.render_levels = 1; m = s.o.modifiers.new("s", "SOLIDIFY"); m.thickness = .006
    def alvo(s, M): m = np.array(s.quadro(M)); return s.R[s.preso] @ m[:3, :3].T + m[:3, 3]
    def inicia(s, M): m = np.array(s.quadro(M)); s.P = s.R @ m[:3, :3].T + m[:3, 3]; s.A = s.P.copy()
    def liga(s, a, b, wa, wb, l, k=1.):
        d = b - a; n = np.linalg.norm(d, axis=-1) + 1e-9; q = (k * (n - l) / n / np.maximum(wa + wb, 1e-9))[..., None] * d; return a + q * wa[..., None], b - q * wb[..., None]
    def passo(s, M, forca, cols, it=10):
        s.P, s.A = s.P + (s.P - s.A) * .970 + forca * s.w[..., None], s.P; P, w, nu = s.P, s.w, s.nu; P[s.preso] = s.alvo(M)
        for r in range(it):
            for z in (0, 1): P[z:-1:2], P[z + 1::2] = s.liga(P[z:-1:2], P[z + 1::2], w[z:-1:2], w[z + 1::2], s.lv[z::2])
            for z in (0, 1):
                i = np.arange(z, nu if s.fecha else nu - 1, 2); j = (i + 1) % nu; a, b = s.liga(P[:, i], P[:, j], w[:, i], w[:, j], s.lu[:, i]); P[:, i] = a; P[:, j] = b
            if r % 3 == 0:                                                 # dureza: segundo vizinho não dobra demais
                for z in range(4):
                    i = np.arange(z, nu - 2, 4); j = i + 2; d = P[:, j] - P[:, i]; n = np.linalg.norm(d, axis=-1); l = (s.lu[:, i] + s.lu[:, i + 1]) * .62; m = n < l; a, b = s.liga(P[:, i], P[:, j], w[:, i], w[:, j], l, .5); P[:, i] = np.where(m[..., None], a, P[:, i]); P[:, j] = np.where(m[..., None], b, P[:, j])
            if r % 3 == 2 or r == it - 1:
                for a, b, r1, r2 in cols:
                    d = b - a; t = np.clip((P - a) @ d / (d @ d + 1e-9), 0, 1)[..., None]; c = P - a - t * d; n = np.linalg.norm(c, axis=-1, keepdims=True) + 1e-9; rr = r1 + (r2 - r1) * t; P += np.where((n < rr) & (w[..., None] > 0), c / n * (rr - n), 0)
                P[..., 2] = np.maximum(P[..., 2], .025)
            P[s.preso] = s.alvo(M)
rad = lambda a, b, n, f=False: [math.radians(a + (b - a) * i / (n if f else n - 1)) for i in range(n)]   # 0 = costas, volta para a esquerda dele
def anel(z0, comp, r0, r1, y0=0., cz=0.):
    def f(a, v): rx = r0[0] + (r1[0] - r0[0]) * v; ry = r0[1] + (r1[1] - r0[1]) * v; return (rx * math.sin(a), y0 + ry * math.cos(a), z0 - comp * v + cz * math.cos(a) * 0)
    return f
def cinto(a, v):                                                          # veste de baixo: peito, cintura presa por corda, saia
    k = [(0, .172, .118, .0), (.17, .118, .088, -.24), (1, .50, .46, -1.36)]; i = 0 if v < k[1][0] else 1; t = (v - k[i][0]) / (k[i + 1][0] - k[i][0]); m = [x + (y - x) * t for x, y in zip(k[i][1:], k[i + 1][1:])]; return (m[0] * math.sin(a), .012 + m[1] * math.cos(a), m[2])
CAPA = Pano("capa", MANTO, rad(-118, 118, 104), 54, anel(.190, 1.58, (.236, .155), (.72, .80), .012), [0], lambda M: M["peito"], False, .55, 2.3)
VESTE = Pano("veste", FORRO, rad(0, 360, 88, True), 46, cinto, [0, 7, 8], lambda M: M["peito"], True, .45, 2.0)
OMBRO = Pano("gola", GOLA, rad(-158, 158, 104), 20, anel(.300, .43, (.128, .125), (.400, .330), .012), [0], lambda M: M["peito"], False, .22, 2.4)
PANOS = [CAPA, VESTE, OMBRO]
cor_ = [tubo([(.124 * math.sin(a), .012 + .094 * math.cos(a), -.245 + .006 * math.sin(a * 3) + dz) for a in (TAU * k / 40 for k in range(40))], .0125, CORDA, 8, .3, True) for dz in (0, .021)] + [tubo([(.03, -.088, -.25), (.05, -.12, -.33), (.045, -.125, -.45), (.06, -.13, -.56)], [.010, .009, .009, .013], CORDA, 8, .3), tubo([(.02, -.088, -.25), (.0, -.12, -.35), (.012, -.13, -.50)], [.010, .009, .013], CORDA, 8, .3)]
CINTO = grupo("cinto", cor_)

def colisores(M):
    n = lambda v: np.array(v); p, q = M["peito"], M["quadril"]; B = lambda x: n(p @ V(x)); tr = [(B((0, .01, .12)), B((0, .012, -.05)), .118, .112), (B((0, .01, -.05)), B((0, .012, -.24)), .112, .080), (B((-.175, .0, .145)), B((.175, .0, .145)), .062, .062), (B((0, .012, -.24)), n(q @ V((0, .02, -.62))), .085, .19)]
    br = {s: [(n(M[s][0]), n(M[s][1]), .036, .032), (n(M[s][1]), n(M[s][2]), .032, .030), (n(M[s][2]), n(M[s][3]), .032, .045)] for s in (-1, 1)}; gr = {s: [(a, b, .085, .085) for a, b, _, _ in br[s]] for s in (-1, 1)}
    return tr, br, gr
def simular(an):
    n, T, laco, vento = ANIM[an]; H = 1 / 70; volta = 2 if an == "idle" else 4; ini = -T * volta if laco else -1.4; t = ini; M = corpo(pose(an, 0 if not laco else t)); t0 = time.time()
    for p in PANOS: p.inicia(M)
    pd = V(M[1][3]) + V((0, 0, -.33)); pa = pd.copy(); fora = []; quando = [T * i / n for i in range(n)] if laco else [T * i / (n - 1) for i in range(n)]
    while len(fora) < n:
        M = corpo(pose(an, t)); tr, br, gr = colisores(M); w = TAU * t / T if laco else TAU * t / 1.4
        entra = min(1, (t - ini) / .8)
        for p in PANOS:
            X = p.P; v = np.linspace(0, 1, p.nv)[:, None]; f = np.zeros_like(X); f[..., 2] = -7.0
            c = np.array(M["quadril"].translation); dx, dy = X[..., 0] - c[0], X[..., 1] - c[1]; e = np.hypot(dx, dy) + .05; ab = 3.3 * v ** 1.5 * (p is CAPA or p is VESTE); f[..., 0] += dx / e * ab; f[..., 1] += dy / e * ab      # o vulto enche o manto por dentro
            r = np.sin(w + X[..., 2] * 5.2 + X[..., 0] * 4.) + .6 * np.sin(2 * w + X[..., 2] * 9. - X[..., 0] * 7. + 1.)
            f[..., 1] += (vento * 1.5 + 1.1 * r) * v * entra; f[..., 0] += .9 * v * np.sin(w + 2 + X[..., 2] * 4.) * entra; f[..., 2] += (2.2 + .35 * vento + .8 * np.sin(w + X[..., 0] * 8.)) * v ** 2 * entra      # a barra flutua um pouco
            f *= H * H
            p.passo(M, f, tr + gr[1] + gr[-1] if p is not VESTE else tr, 12 if p is CAPA else 10)
        g = V(M[1][3]) + V((0, 0, -.02)); nv = pd + (pd - pa) * .975 + V((0, -vento * -.10, -9.8)) * H * H; d = (nv - g); pa = pd; pd = g + d.normalized() * .42
        if t >= quando[len(fora)] - H / 2:
            fora.append(dict(M=M, panos=[p.P.copy() for p in PANOS], lg=g, lp=pd.copy()))
        t += H
    print("PANO", an, "%.0fs" % (time.time() - t0), flush=True); return fora

def mostra(q):
    M = q["M"]; PEITO.matrix_local = M["peito"]; CINTO.matrix_local = M["peito"]; CABECA.matrix_local = M["cabeca"]; FOICE.matrix_local = M["foice"]
    for s in (-1, 1): BR[s][0].matrix_local = M[("u", s)]; BR[s][1].matrix_local = M[("a", s)]; MAO[s].matrix_local = M[("m", s)]
    z = (q["lg"] - q["lp"]).normalized(); x = V((1, .3, 0)); x = (x - z * x.dot(z)).normalized(); q["L"] = Matrix.Translation(q["lg"]) @ Matrix((x, z.cross(x), z)).transposed().to_4x4() @ Matrix.Diagonal((1.28, 1.28, 1.28, 1)); LANT.matrix_local = q["L"]
    for p, X in zip(PANOS, q["panos"]): p.o.data.vertices.foreach_set("co", X.reshape(-1).astype("f4")); p.o.data.update()

# ------------------------------------------------------------ câmera e luz dos monstros do jogo
sc.render.engine = "CYCLES"; sc.cycles.samples = 40; sc.cycles.use_denoising = True; sc.cycles.transparent_max_bounces = 16; sc.cycles.max_bounces = 5; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = TAM; sc.render.use_persistent_data = True
pr = bpy.context.preferences.addons["cycles"].preferences
for tp in ("OPTIX", "CUDA"):
    try: pr.compute_device_type = tp
    except TypeError: continue
    pr.get_devices()
    for d in pr.devices: d.use = d.type == tp
    sc.cycles.device = "GPU"; break
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
vt = [i.identifier for i in bpy.types.ColorManagedViewSettings.bl_rna.properties["view_transform"].enum_items]; sc.view_settings.view_transform = "Filmic" if "Filmic" in vt else "AgX"; sc.view_settings.exposure = .10
cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.ortho_scale = TAM / PXM; cam = bpy.data.objects.new("c", cd); sc.collection.objects.link(cam); sc.camera = cam; el = math.radians(30); cam.location = (0, -16 * math.cos(el), 16 * math.sin(el) + 1.30); cam.rotation_euler = (math.radians(60), 0, 0)
def lamp(en, cor, rot, tam):
    l = bpy.data.lights.new("l", "SUN"); l.energy = en; l.color = cor; l.angle = math.radians(tam); o = bpy.data.objects.new("l", l); o.rotation_euler = [math.radians(a) for a in rot]; sc.collection.objects.link(o)
lamp(4.4, (1., .88, .74), (50, 0, -55), 6); lamp(6.5, (.55, .48, 1.), (60, 0, 150), 4); lamp(1.1, (.72, .66, .80), (70, 0, 40), 30)
w = bpy.data.worlds.new("w"); w.use_nodes = True; bg = next(x for x in w.node_tree.nodes if x.type == "BACKGROUND"); bg.inputs[0].default_value = (.36, .33, .46, 1); bg.inputs[1].default_value = .5; sc.world = w
def tela(p):
    p = PIV.matrix_world @ V(p) - V(cam.location); R = cam.rotation_euler.to_matrix().transposed(); q = R @ p; o = R @ (V((0, 0, 0)) - V(cam.location)); return [round((q.x - o.x) * PXM, 1), round((o.y - q.y) * PXM, 1)]

ped = {}
for x in PREV.split(",") if PREV else []: a, k = x.split(":"); ped.setdefault(a, []).append(int(k))
quais = list(ped) if ped else op("--anims", ",".join(ANIM)).split(","); PT = {}
for an in quais:
    qs = simular(an); PT[an] = [[None] * len(qs) for _ in range(8)]
    for k, q in enumerate(qs):
        if ped and k not in ped[an]: continue
        mostra(q)
        for d in DIRS:
            a = d * math.pi / 4; PIV.rotation_euler = (0, 0, math.atan2(-math.sin(a) * 2, math.cos(a)) + math.pi / 2); bpy.context.view_layer.update()
            PT[an][d][k] = tela(q["L"] @ V((0, 0, -.32))) + tela(q["M"]["foice"] @ LAMINA[0]) + tela(q["M"]["foice"] @ LAMINA[1]) + [round((PIV.matrix_world @ (q["L"] @ V((0, 0, -.32)))).y, 2)]
            sc.render.filepath = os.path.join(SAIDA, "%s_%d_%02d.png" % (an, d, k))
            if not os.path.exists(sc.render.filepath): bpy.ops.render.render(write_still=True)          # retoma de onde parou
    json.dump(PT[an], open(os.path.join(SAIDA, "pontos_%s.json" % an), "w"))
o = tela((0, 0, 0)); from bpy_extras.object_utils import world_to_camera_view as wc; p = wc(sc, cam, V((0, 0, 0))); print("PE", round(p.x * TAM, 1), round((1 - p.y) * TAM, 1), "FEITO", flush=True)
