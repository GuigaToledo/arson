"""O morto-vivo do jogador: um esqueleto inteiro preso aos ossos do boneco (rig.py), para sair nas mesmas poses do corpo.
uso: ESQUELETO=1 blender -b --python camadas.py -- <pasta> base "<spec>" ; depois python esqueleto_folhas.py <pasta>
Tudo é montado na pose de descanso (braços abertos, frente = -Y, esquerda = +X) e cada osso segue a sua junta."""
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector as V, noise
AQUI = os.path.dirname(os.path.abspath(__file__)); TAU = math.tau


def _material():
    m = bpy.data.materials.new("osso"); m.use_nodes = True; nt = m.node_tree; n, l = nt.nodes, nt.links
    b = next(x for x in n if x.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = .55
    at = n.new("ShaderNodeAttribute"); at.attribute_name = "repouso"      # a textura não escorre quando a junta dobra
    def ru(esc, det):
        r = n.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = esc; r.inputs["Detail"].default_value = det; l.new(at.outputs["Vector"], r.inputs["Vector"]); return r.outputs[0]
    s = n.new("ShaderNodeMath"); s.operation = "MULTIPLY_ADD"; s.inputs[1].default_value = .55; l.new(ru(26, 7), s.inputs[0])
    k = n.new("ShaderNodeMath"); k.operation = "MULTIPLY"; k.inputs[1].default_value = .45; l.new(ru(6, 4), k.inputs[0]); l.new(k.outputs[0], s.inputs[2])
    c = n.new("ShaderNodeValToRGB"); e = c.color_ramp.elements
    e[0].position, e[0].color = .34, (.13, .075, .04, 1); e[1].position, e[1].color = .60, (.80, .71, .53, 1); e.new(.45).color = (.50, .39, .25, 1); l.new(s.outputs[0], c.inputs[0])
    ao = n.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .045
    p = n.new("ShaderNodeMath"); p.operation = "POWER"; p.inputs[1].default_value = 1.6; l.new(ao.outputs["AO"], p.inputs[0])
    mx = n.new("ShaderNodeMix"); mx.data_type = "RGBA"; en = [i for i in mx.inputs if i.type == "RGBA"]; en[0].default_value = (.022, .012, .010, 1)
    l.new(p.outputs[0], mx.inputs[0]); l.new(c.outputs[0], en[1]); l.new(next(o for o in mx.outputs if o.type == "RGBA"), b.inputs["Base Color"])
    bu = n.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = .45; bu.inputs["Distance"].default_value = .004; l.new(s.outputs[0], bu.inputs["Height"]); l.new(bu.outputs[0], b.inputs["Normal"])
    return m


class Monte:
    """formas soltas de um grupo; no fim viram uma pele só (remesh), como osso crescido"""
    def __init__(s): s.v, s.f = [], []
    def junta(s, vs, fs): k = len(s.v); s.v += [tuple(x) for x in vs]; s.f += [tuple(i + k for i in f) for f in fs]
    def tubo(s, pts, raios, seg=10, rug=.12, chato=1., eixo=None):
        pts = [V(p) for p in pts]; vs, fs = [], []; n = len(pts); lado = V(eixo) if eixo else None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
            if lado is None: lado = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0)))
            lado = (lado - d * lado.dot(d)).normalized(); c = d.cross(lado); r = raios[i] if hasattr(raios, "__len__") else raios
            for j in range(seg):
                a = TAU * j / seg; e = 1 + rug * noise.noise(p * 40 + V((math.cos(a), math.sin(a), 0))); vs.append(p + (lado * math.cos(a) + c * math.sin(a) * chato) * r * e)
        for i in range(n - 1):
            for j in range(seg): fs.append((i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j))
        s.junta(vs, fs + [tuple(range(seg))[::-1], tuple((n - 1) * seg + j for j in range(seg))])
    def bola(s, c, r):
        r = (r,) * 3 if not hasattr(r, "__len__") else r; bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1)
        s.junta([(c[0] + x.co.x * r[0], c[1] + x.co.y * r[1], c[2] + x.co.z * r[2]) for x in bm.verts], [[x.index for x in f.verts] for f in bm.faces]); bm.free()
    def osso(s, a, b, r, cab=1.35, arco=(0, 0, 0)):
        """osso comprido: fino no meio, com cabeça nas duas pontas"""
        a, b, o = V(a), V(b), V(arco); c = (b - a).length; ps, rs = [], []
        for i in range(21):
            t = i / 20; y = c * t; w = min(r * 1.5, c * .22); ps.append(a.lerp(b, t) + o * math.sin(math.pi * t))
            rs.append(r * (.78 + (cab - .78) * max(math.exp(-(y / w) ** 2), math.exp(-((c - y) / w) ** 2))))
        s.tubo(ps, rs); s.bola(a, r * cab); s.bola(b, r * cab)


def criar(arm, body):
    mat = _material(); G = {}
    g = lambda n: G.setdefault(n, Monte())
    # coluna: lombar mais grossa e curva para a frente, torácica com espinhos compridos, cervical fina
    n = 28
    for i in range(n):
        t = i / (n - 1); z = 1.035 + .640 * t; y = .062 + .040 * math.sin(math.pi * min(1, max(0, (t - .18) / .62))) - .020 * math.sin(math.pi * min(1, t / .35)) - .030 * max(0, t - .78) / .22
        k = 1.18 - .34 * t; o = g("pelvis" if z < 1.06 else "spine_01" if z < 1.178 else "spine_02" if z < 1.30 else "spine_03" if z < 1.505 else "neck_01" if z < 1.60 else "Head")
        o.bola((0, y, z), (.024 * k, .020 * k, .0098)); o.bola((0, y, z), (.018 * k, .016 * k, .014))
        o.tubo([(0, y + .015, z), (0, y + .034, z - .006), (0, y + .034 + .020 * k, z - (.022 if .25 < t < .8 else .008))], [.0075, .0065, .0055], 7)
        for s in (-1, 1): o.tubo([(0, y + .012, z), (s * .036 * k, y + .022, z + .002)], [.0075, .0052], 7)
    # costelas: saem da coluna, dão a volta e descem até o esterno; as duas últimas ficam soltas
    c = g("spine_03")
    for i in range(11):
        z = 1.478 - i * .0265; w = (.066, .098, .119, .132, .140, .145, .147, .146, .141, .128, .108)[i]; fr = (.070, .088, .099, .105, .108, .108, .106, .100, .090, .070, .050)[i]
        fim = (2.86, 2.92, 2.94, 2.94, 2.92, 2.86, 2.74, 2.58, 2.38, 1.95, 1.55)[i]; cai = (.022, .034, .045, .056, .067, .078, .086, .092, .092, .070, .050)[i]
        for s in (-1, 1):
            ps, rs = [], []
            for q in range(26):
                u = q / 25; a = .16 + (fim - .16) * u; y = .012 + (.098 if a < math.pi / 2 else fr) * math.cos(a); ps.append((s * w * math.sin(a) ** .9, y, z - cai * u ** 1.25 + .010 * math.sin(math.pi * u)))
                rs.append(.0090 - .0022 * abs(u - .45))
            c.tubo(ps, rs, 8, .15, 1.0)
            if 0 < i < 9:                                        # cartilagem que sobe até o esterno
                e = ps[-1]; zf = max(1.285, z - cai + (.008 if i < 5 else .030 + .012 * (i - 5))); c.tubo([e, (s * .024, -.094 - .006 * min(i, 4) / 4, (e[2] + zf) / 2 + .004), (s * .009, -.098, zf)], [.0072, .0066, .0070], 8)
    c.tubo([(0, -.082, 1.470), (0, -.090, 1.448), (0, -.097, 1.415), (0, -.101, 1.36), (0, -.101, 1.31), (0, -.095, 1.272), (0, -.090, 1.250)], [.019, .021, .013, .0155, .0165, .010, .004], 10, .12, .45, (1, 0, 0))
    # bacia: as asas são leques de fios da crista até a junta da perna
    p = g("pelvis")
    for i, (y, z, k) in enumerate(((.104, 1.036, 1.25), (.112, 1.012, 1.1), (.116, .988, .9), (.112, .964, .7), (.102, .945, .45))): p.bola((0, y, z), (.036 * k, .015, .017)); p.bola((0, y + .012, z), (.010 * k, .010, .012))
    for s in (-1, 1):
        cr = [V((s * x, y, z)) for x, y, z in ((.036, .108, 1.030), (.062, .098, 1.066), (.094, .070, 1.088), (.122, .034, 1.088), (.138, -.006, 1.070), (.136, -.040, 1.038), (.126, -.046, 1.012))]
        cur = [cr[min(5, int(x))].lerp(cr[min(5, int(x)) + 1], x - min(5, int(x))) for x in (6 * q / 26 for q in range(27))]; ac = V((s * .108, .030, .962))
        p.tubo(cur, [.0095 + .003 * math.sin(q * .5) for q in range(27)], 9)
        for q in cur: m = q.lerp(ac, .5) + V((-s * .014, .006, -.004)); p.tubo([q, q.lerp(ac, .25) + V((-s * .009, .003, 0)), m, ac], [.0062, .0052, .0068, .015], 7, .1)
        p.bola(ac, (.024, .026, .027)); pu = V((s * .014, -.050, .925))
        p.tubo([ac, V((s * .070, -.022, .958)), pu], [.016, .0105, .0135], 9); p.tubo([ac, V((s * .086, .050, .910)), V((s * .072, .044, .872))], [.017, .0135, .0155], 9)
        p.tubo([V((s * .072, .044, .872)), V((s * .044, .000, .884)), pu], [.0135, .0085, .0125], 9)
        # ombro
        L = "_l" if s > 0 else "_r"; o = g("clavicle" + L)
        o.tubo([(s * .020, -.084, 1.474), (s * .070, -.086, 1.484), (s * .125, -.052, 1.497), (s * .170, -.004, 1.505), (s * .205, .030, 1.498)], [.0125, .0092, .0085, .0095, .0125], 9)
        A, B, C = V((s * .062, .122, 1.462)), V((s * .186, .072, 1.478)), V((s * .088, .128, 1.318))      # escápula: chapa de três pontas com a espinha em cima
        for q in range(15): u = q / 14; o.tubo([A.lerp(C, u), A.lerp(C, u).lerp(B.lerp(C, u), .5) + V((0, .010, 0)), B.lerp(C, u)], [.0062, .0042, .0068], 7, .1)
        o.tubo([A + V((0, .010, -.018)), V((s * .125, .124, 1.482)), V((s * .178, .098, 1.504)), V((s * .216, .058, 1.507))], [.0062, .0085, .0092, .0118], 8); o.bola((s * .190, .066, 1.458), (.013, .017, .021))
        # braço
        o = g("upperarm" + L); o.osso((s * .222, .066, 1.456), (s * .455, .073, 1.456), .0178, 1.28); o.bola((s * .214, .065, 1.462), (.024, .025, .026)); o.bola((s * .235, .046, 1.462), .014)
        o.bola((s * .456, .050, 1.456), (.015, .014, .014)); o.bola((s * .456, .096, 1.456), (.015, .014, .014))
        o = g("lowerarm" + L); o.osso((s * .478, .056, 1.458), (s * .692, .046, 1.455), .0122, 1.40, (0, -.003, .002)); o.osso((s * .462, .086, 1.450), (s * .692, .084, 1.456), .0115, 1.30, (0, .002, -.002)); o.bola((s * .458, .082, 1.440), (.017, .014, .014))
        # mão: carpo, metacarpos e falanges, cada um na sua junta
        o = g("hand" + L)
        for i in range(8): o.bola((s * (.716 + .019 * (i // 4)), .038 + .0175 * (i % 4), 1.454 + .003 * (i % 2)), (.0115, .0105, .0105))
        o.tubo([(s * .722, .040, 1.452), (s * .733, .031, 1.441), (s * .741, .024, 1.430)], [.0100, .0095, .0090], 8)      # base do polegar
        for d, (x0, y0, ju) in {"index": (.750, .038, .824), "middle": (.752, .054, .822), "ring": (.750, .072, .816), "pinky": (.746, .090, .805)}.items():
            b = [arm.data.bones["%s_0%d%s" % (d, i, L)] for i in (1, 2, 3)]; M = arm.matrix_world; ps = [M @ x.head_local for x in b] + [M @ b[2].tail_local]
            o.osso((s * x0, y0, 1.455), ps[0] - V((s * .005, 0, 0)), .0068, 1.35, (0, 0, .004))
            for i in range(3): e = (ps[i + 1] - ps[i]).normalized() * .003; g("%s_0%d%s" % (d, i + 1, L)).osso(ps[i] + e, ps[i + 1] - e, (.0066, .0060, .0054)[i] * (.9 if d == "pinky" else 1), 1.35)
        b = [arm.data.bones["thumb_0%d%s" % (i, L)] for i in (1, 2, 3)]; M = arm.matrix_world; ps = [M @ x.head_local for x in b] + [M @ b[2].tail_local]
        for i in range(3): e = (ps[i + 1] - ps[i]).normalized() * .002; g("thumb_0%d%s" % (i + 1, L)).osso(ps[i] + e, ps[i + 1] - e, (.0078, .0070, .0062)[i], 1.35)
        # perna
        o = g("thigh" + L); o.bola((s * .104, .034, .964), .0245); o.tubo([(s * .104, .034, .964), (s * .128, .036, .952), (s * .146, .038, .930)], [.0145, .0140, .0185], 9); o.bola((s * .152, .042, .944), (.015, .019, .021))
        o.tubo([(s * .146, .038, .935), (s * .142, .030, .86), (s * .132, .024, .74), (s * .120, .028, .62), (s * .114, .034, .565)], [.0225, .0190, .0180, .0192, .0235], 11)
        for t in (-1, 1): o.bola((s * .114 + t * .021, .038, .553), (.0185, .027, .022))
        o = g("calf" + L); o.bola((s * .114, .036, .522), (.040, .029, .0135)); o.tubo([(s * .112, .034, .522), (s * .110, .030, .47), (s * .108, .044, .33), (s * .108, .068, .19), (s * .110, .084, .088)], [.0295, .0205, .0165, .0150, .0205], 11, .12)
        o.osso((s * .146, .058, .502), (s * .136, .094, .074), .0090, 1.45); o.bola((s * .094, .084, .082), (.010, .014, .017)); o.bola((s * .114, -.006, .546), (.0185, .0105, .0205))
        # pé
        o = g("foot" + L); o.bola((s * .112, .082, .064), (.024, .027, .022)); o.bola((s * .114, .112, .030), (.019, .034, .024))
        for x, y, z in ((.098, .036, .050), (.118, .038, .046), (.136, .048, .036), (.092, .012, .042), (.107, .010, .045), (.121, .013, .042)): o.bola((s * x, y, z), (.0135, .017, .0125))
        for i in range(5):
            x0, x1 = (.090, .102, .113, .125, .138)[i], (.080, .098, .114, .129, .144)[i]; y1 = (-.058, -.064, -.062, -.054, -.044)[i]; r = (.0098, .0072, .0070, .0068, .0070)[i]
            o.osso((s * x0, .000 + .006 * i, .038 - .003 * i), (s * x1, y1, .014), r, 1.35, (0, 0, .006)); fi = y1 - (.050, .052, .047, .042, .036)[i]; h = g("ball" + L)
            h.osso((s * x1, y1 - .010, .013), (s * (x1 + .001), (y1 + fi) / 2 - .004, .014), r * .86, 1.35); h.osso((s * (x1 + .001), (y1 + fi) / 2 - .012, .013), (s * (x1 + .001), fi, .009), r * .78, 1.3)
    # caveira: a mesma do Ceifador, no tamanho da cabeça do corpo
    d = np.load(os.path.join(AQUI, "conj_caveira.npz")); v = np.array(d["v"], float); lo, hi = v.min(0), v.max(0); k = .236 / (hi[2] - lo[2])
    cb = np.array([body.matrix_world @ x.co for x in body.data.vertices]); cb = cb[cb[:, 2] > 1.66]; rosto = cb[:, 1].min()
    v = (v - [(lo[0] + hi[0]) / 2, lo[1], hi[2]]) * k + [0, rosto + .006, cb[:, 2].max() - .008]; caveira = (v, [tuple(int(i) for i in f if i >= 0) for f in d["f"].tolist()])
    print("CAVEIRA", (hi - lo) * k, len(v))

    todos = []
    for nome, m in list(G.items()) + [("Head", None)]:      # Head: a última vértebra e a caveira
        me = bpy.data.meshes.new("osso_" + nome); vs, fs = (m.v, m.f) if m else caveira; me.from_pydata(vs if m else vs.tolist(), [], fs); o = bpy.data.objects.new("osso_" + nome, me); bpy.context.scene.collection.objects.link(o)
        if m:
            r = o.modifiers.new("r", "REMESH"); r.mode = "VOXEL"; r.voxel_size = .0021 if min(max(abs(a[i] - b[i]) for a in vs[:1] for b in vs) for i in (0, 1, 2)) < .06 else .0030; sm = o.modifiers.new("s", "SMOOTH"); sm.factor = .5; sm.iterations = 2
            bpy.context.view_layer.update(); nova = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = nova; me = nova
        me.materials.clear(); me.materials.append(mat); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); at = me.attributes.new("repouso", "FLOAT_VECTOR", "POINT"); at.data.foreach_set("vector", co); co = co.reshape(-1, 3)
        if nome == "spine_03":                                   # a parte de baixo das costelas acompanha um pouco a cintura
            a, b = o.vertex_groups.new(name="spine_03"), o.vertex_groups.new(name="spine_02")
            for i, z in enumerate(co[:, 2]): w = float(np.clip((z - 1.17) / .14, .35, 1)); a.add([i], w, "ADD"); b.add([i], 1 - w, "ADD")
        else: o.vertex_groups.new(name=nome).add(list(range(len(co))), 1., "ADD")
        ma = o.modifiers.new("a", "ARMATURE"); ma.object = arm; todos.append(o)
    print("ESQUELETO", len(todos), sum(len(o.data.vertices) for o in todos)); return todos


def dedos_no_lugar(arm):
    """na queda os dedos da animação saem do lugar (a pele do corpo esticava): a primeira junta volta para a mão"""
    for b in arm.pose.bones:
        if b.name[:4] in ("inde", "midd", "ring", "pink", "thum"): b.location = (0, 0, 0)
    bpy.context.view_layer.update()
