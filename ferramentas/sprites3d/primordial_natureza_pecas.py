# Peças 3D das primordiais de Natureza. Uso:
#   blender -b --factory-startup --python primordial_natureza_pecas.py -- <saida> <planeta|pedras|coluna|arvore|garra|raizes> [px] [amostras] [quadro ou "a-b"]
# planeta: placas de crosta que se juntam em volta do núcleo, em metades a (atrás) e b (frente) · pedras: 8 rochas x 8 giros
# coluna: 4 tipos (inteira, quebrada, baixa, lança) x apagada, acesa e 6 quadros da quebra · arvore: 10 quadros crescendo
# garra: raízes que sobem e enlaçam um alvo, metades a e b · raizes: tira que corre no chão (+x é o rumo)
import os, sys
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(AQUI, "floresta_pecas.py"), encoding="utf-8").read().split('if QUAL == "raiz": raiz()')[0])
FAIXA = [int(x) for x in SO.split("-")] if SO else None; SO = ""
def vale(i): return not FAIXA or FAIXA[0] <= i <= FAIXA[-1]
def bsdf(m): return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
def acende(m, cor, forca, esc, estica=(1, 1, 1), larg=.06, dist=1.2):
    """veios finos de luz por cima de um material"""
    nt = m.node_tree; N = nt.nodes.new; L = nt.links.new; b = bsdf(m); tc = N("ShaderNodeTexCoord"); mp = N("ShaderNodeMapping"); mp.inputs["Scale"].default_value = estica; L(tc.outputs["Object"], mp.inputs[0])
    n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = esc; n.inputs["Detail"].default_value = 3.; n.inputs["Distortion"].default_value = dist; L(mp.outputs[0], n.inputs["Vector"])
    s = N("ShaderNodeMath"); s.operation = "SUBTRACT"; s.inputs[1].default_value = .5; L(n.outputs[0], s.inputs[0]); a = N("ShaderNodeMath"); a.operation = "ABSOLUTE"; L(s.outputs[0], a.inputs[0])
    r = N("ShaderNodeMapRange"); r.inputs["From Min"].default_value = larg; r.inputs["From Max"].default_value = 0.; r.inputs["To Max"].default_value = forca; L(a.outputs[0], r.inputs[0]); b.inputs["Emission Color"].default_value = (*cor, 1); L(r.outputs[0], b.inputs["Emission Strength"]); return r
def suave(m, v):      # rachaduras do material mais discretas
    for n in m.node_tree.nodes:
        if n.type == "MAP_RANGE" and abs(n.inputs["From Max"].default_value - .09) < .001: n.inputs["To Min"].default_value = v
def corta(bm0, sem_, i, viz=20):
    """célula de Voronoi i de um sólido; faces novas ficam com o material 1"""
    bm = bm0.copy(); c = sem_[i]
    for x in sorted(sem_, key=lambda x: (x - c).length)[1:viz]:
        r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(c + x) / 2, plane_no=(x - c), clear_outer=True); ar = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if ar:
            for nf in bmesh.ops.holes_fill(bm, edges=ar, sides=0)["faces"]: nf.material_index = 1; nf.smooth = False
        if not bm.verts: break
    if len(bm.verts) < 6: bm.free(); return None
    me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free(); ce = sum((x.co for x in me.vertices), Vector()) / len(me.vertices)
    for x in me.vertices: x.co -= ce
    return me, ce
def rocha(raio, sem, sub=5, forca=.16):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.)
    for v in bm.verts:
        d = v.co.normalized(); w = Vector((sem, sem * 2, 0)); c = noise.cell_vector(d * 2.2 + w); k = 1 + forca * noise.fractal(d * 1.8 + w, 1., 2., 5) + forca * .55 * (c.x - .5) + forca * .5 * abs(noise.noise(d * 5 + w)); v.co = d * raio * k
    return bm

def planeta():
    N = 64; sc = palco((0, 0, 0), 4.2, PX, PX, 30); R = random.Random(3)
    cro = material("crosta", ((.018, .013, .014), (.115, .082, .070), (.40, .30, .22)), 3.2, .028); mio = material("miolo", ((.02, .008, .03), (.07, .03, .10), (.20, .10, .26)), 6, .04); acende(mio, (.50, .10, 1.), 3.2, 1.9, larg=.030); acende(cro, (.55, .14, 1.), 2.2, .8, larg=.003)
    bm0 = rocha(1., 4., 6, .15); sem_ = []
    for i in range(44): z = 1 - 2 * (i + .5) / 44; a = i * 2.39996; r = math.sqrt(1 - z * z); sem_.append(Vector((r * math.cos(a), r * math.sin(a), z)) * R.uniform(.78, .98) + Vector([R.uniform(-.09, .09) for _ in range(3)]))
    P = []
    for i in range(44):
        r = corta(bm0, sem_, i)
        if not r: continue
        me, ce = r; me.materials.append(cro); me.materials.append(mio); o = bpy.data.objects.new("p", me); sc.collection.objects.link(o); o.rotation_mode = "QUATERNION"; P.append((o, ce, R.random(), Vector([R.uniform(-1, 1) for _ in range(3)]).normalized(), R.uniform(-1, 1)))
    print("placas", len(P)); P.sort(key=lambda p: p[2]); luz((1., .90, .80), 560, (-4, -3, 5), 2., (0, 0, 0)); luz((.60, .25, 1.), 230, (4, 2.5, 1), 2., (0, 0, 0)); luz((.4, .9, .7), 120, (2, -4, -2), 3, (0, 0, 0))
    for q in range(N):
        if not vale(q): continue
        t = q / (N - 1); giro = Quaternion(Vector((.22, .10, 1)).normalized(), t * 7.6); fr = []
        for i, (o, ce, h, ax, g) in enumerate(P):
            t0 = .66 * i / len(P); k = min(1., max(0., (t - t0) / .26)); e = k * k * (3 - 2 * k); d = ce.normalized(); ab = (1 - e) * 1.05 + .035 * (1 - sm_(.86, 1., t)); vol = Quaternion(Vector((.1, .05, 1)).normalized(), -(1 - e) * 2.6)
            pos = giro @ (vol @ (ce + d * ab)); o.location = pos; o.rotation_quaternion = giro @ vol @ Quaternion(ax, (1 - e) * 5. * (1 + g * .4)); s = min(1., k * 5.) * (.62 + .38 * e); o.scale = (s, s, s); fr.append((o, k > 0, pos.y > 0))
        for m in "ab":
            for o, v, tras in fr: o.hide_render = not v or tras != (m == "a")
            foto(sc, "planeta_%02d%s" % (q, m))
def sm_(a, b, x): t = min(1., max(0., (x - a) / (b - a))); return t * t * (3 - 2 * t)

def pedras():
    sc = palco((0, 0, 0), 2.7, PX, PX, 30); a = material("a", ((.030, .022, .020), (.16, .115, .088), (.44, .34, .25)), 2.6, .022); b = material("b", ((.022, .030, .018), (.085, .115, .050), (.22, .28, .12)), 4, .02); raiz_ = material("r", ((.03, .016, .008), (.14, .075, .035), (.34, .21, .11)), 8, .03, (1, 1, .4))
    luz((1, .93, .85), 230, (-3, -2.4, 4), 1.4, (0, 0, 0)); luz((.62, .30, 1.), 130, (3, 1.8, .6), 1.6, (0, 0, 0))
    for p in range(8):
        R = random.Random(p); bm = rocha(1., p * 3.7 + 1, 5, .42); es = Vector((R.uniform(.75, 1.05), R.uniform(.62, .95), R.uniform(.42, .85) if p % 2 else R.uniform(.75, 1.)))
        for v in bm.verts:
            for _ in range(1): v.co = Vector((v.co.x * es.x, v.co.y * es.y, v.co.z * es.z))
        for _ in range(7):
            n = Vector([R.uniform(-1, 1) for _ in range(3)]).normalized(); d = R.uniform(.52, .80)
            for v in bm.verts:
                k = v.co.dot(n) - d * es.length / 1.6
                if k > 0: v.co -= n * k * .93
        me = bpy.data.meshes.new("p"); bm.normal_update()
        for f in bm.faces: f.material_index = 1 if p in (1, 4, 6) and f.normal.z > .55 else 0; f.smooth = True
        bm.to_mesh(me); bm.free(); me.materials.append(a); me.materials.append(b); o = bpy.data.objects.new("p", me); sc.collection.objects.link(o); os_ = [o]
        if p in (1, 4, 6):
            v, f = [], []
            for q in range(9):
                an = TAU * q / 9; pt, rs = [], []; d = Vector((math.cos(an) * .5, math.sin(an) * .5, -.25)); c = Vector((math.cos(an) * .42, math.sin(an) * .38, -.35 * es.z))
                for i in range(12): pt.append(c.copy()); rs.append(.055 * (1 - i / 12) + .006); d += Vector((noise.noise(Vector((i * .5, q, 1))), noise.noise(Vector((i * .5, q, 5))), -.16)) * .5; c = c + d.normalized() * .068
                tubo(v, f, pt, rs, 7)
            os_.append(objeto("r", v, f, [raiz_]))
        ax = Vector([R.uniform(-1, 1) for _ in range(3)]).normalized()
        for q in range(8):
            for x in os_: x.rotation_mode = "QUATERNION"; x.rotation_quaternion = Quaternion(ax, TAU * q / 8)
            if vale(p): foto(sc, "pedra_%02d" % (p * 8 + q))
        for x in os_: bpy.data.objects.remove(x)

def coluna():
    LARG = 1.7; H = PX * 8 // 5; RZ = 1.6; sc = palco((0, 0, LARG * RZ * (.5 - .15) / math.cos(math.radians(30))), LARG, PX, H, 30)
    pe = material("pedra", ((.075, .070, .058), (.29, .27, .22), (.62, .58, .47)), 12, .022, (1, 1, .6)); suave(pe, .78); mu = material("musgo", ((.02, .04, .012), (.075, .14, .035), (.20, .30, .08)), 14, .03); mi = material("miolo", ((.09, .085, .07), (.30, .28, .23), (.55, .52, .44)), 8, .03); ru_ = material("runa", None, 0, 0, brilho=((.20, 1., .52), 0.)); suave(mu, .7); suave(mi, .8); ou = material("ouro", ((.12, .06, .012), (.45, .27, .07), (.85, .62, .24)), 9, .01, rug=.35); suave(ou, 1.)
    ch = objeto("chao", [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)], [(0, 1, 2, 3)], [pe]); ch.is_holdout = True
    luz((1, .94, .82), 300, (-3.4, -2.6, 4.4), 1.3, (0, 0, .9)); luz((.35, 1, .62), 170, (3.2, 1.8, 1.6), 1.6, (0, 0, .8)); luz((.7, .8, 1), 60, (1, -4, 1), 2, (0, 0, .6))
    for tp in range(4):
        if not vale(tp): continue
        R = random.Random(20 + tp); alt = (1.86, 1.52, 1.16, 1.95)[tp]; NA = 120; v, f, mi_ = [], [], []
        def perfil(z):       # raio e quanto é quadrado (plinto e ábaco)
            if tp == 3: k = z / alt; return (.25 * (1 - k) ** .72 + .015 if k > .16 else .30 - .25 * k), .55
            if z < .12: return .335, 1.
            if z < .17: return .335 - .05 * (z - .12) / .05, 1. - (z - .12) / .05
            if z < .25: return .275 - .04 * ((z - .21) / .04) ** 2, 0.
            if tp == 0 and z > alt - .11: return .33, 1.
            if tp == 0 and z > alt - .33: k = (z - alt + .33) / .22; return .195 + .115 * k ** 2.2, 0.
            return .222 - .030 * (z - .25) / 1.5, 0.
        NZ = 170; topo = lambda a: alt if tp in (0, 3) else alt - .30 * (.5 + .5 * math.sin(a + tp * 2)) - .12 * abs(noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, tp)))) - .06 * noise.cell(Vector((a * 2.4, tp, 0)))
        for j in range(NZ):
            for i in range(NA):
                a = TAU * i / NA; z = min(-.12 + (alt + .12) * j / (NZ - 1), topo(a)); r, qd = perfil(z); c, s_ = math.cos(a), math.sin(a); q = 1 / max(abs(c), abs(s_)) * .92
                if tp == 3: q = 1 / max(abs(math.cos(a - .4)), abs(math.cos(a - .4 - 1.047)), abs(math.cos(a - .4 + 1.047)))
                r *= 1 + (min(q, 1.24) - 1) * qd
                if tp != 3 and .27 < z < (alt - .34 if tp == 0 else 9): r *= 1 - .085 * (.5 + .5 * math.cos(a * 14)) ** 2.5
                if tp == 0 and alt - .33 < z < alt - .11: r *= 1 + .10 * max(0, math.sin(a * 8)) * math.sin((z - alt + .33) / .22 * math.pi)
                for za in ((.30, alt * .52, alt - .36) if tp == 0 else (.30, alt * .45) if tp != 3 else ()): r *= 1 + .07 * math.exp(-((z - za) / .018) ** 2)
                lasca = noise.fractal(Vector((c * 2.2, s_ * 2.2, z * 2.6 + tp * 9)), 1., 2., 4); r *= 1 + .035 * lasca - .10 * max(0, noise.noise(Vector((c * 3, s_ * 3, z * 4 + tp * 5))) - .38); v.append((r * c, r * s_, z))
        for j in range(NZ - 1):
            for i in range(NA): f.append((j * NA + i, j * NA + (i + 1) % NA, (j + 1) * NA + (i + 1) % NA, (j + 1) * NA + i))
        f.append(tuple((NZ - 1) * NA + i for i in range(NA)))
        for q in f: p = [Vector(v[k]) for k in q[:4]]; n = (p[1] - p[0]).cross(p[2] - p[0]); n = n.normalized() if n.length > 0 else Vector((0, 0, 1)); c = p[0]; mi_.append(1 if noise.noise(c * 4.2 + Vector((tp, 0, 0))) + n.z * .55 + .45 * max(0, .35 - c.z) > .42 else 0)
        if tp == 3:
            v, f, mi_ = [], [], []
            for q in range(9):
                an = 0. if q == 0 else TAU * q / 8 + R.uniform(-.2, .2); L = 1.92 if q == 0 else R.uniform(.45, 1.15); ab = .0 if q == 0 else R.uniform(.22, .55); r0 = .185 if q == 0 else R.uniform(.075, .125); d = Vector((math.cos(an) * ab, math.sin(an) * ab, 1)).normalized(); ux = d.orthogonal().normalized(); uy = d.cross(ux); lad = 6; b0 = len(v); base = Vector((math.cos(an), math.sin(an), 0)) * (.0 if q == 0 else .14); rl = [R.uniform(.72, 1.2) for _ in range(lad)]; NV = 13
                for j in range(NV):
                    k = j / (NV - 1); rr = r0 * ((1.05 - .30 * k) if k < .70 else .84 * (1 - k) / .30 + .004); ce = base + d * (L * k - .08) + ux * .03 * math.sin(k * 5 + q)
                    for i in range(lad): a = TAU * i / lad + .35 * k + q; v.append(ce + (ux * math.cos(a) + uy * math.sin(a)) * rr * rl[i] * (1 + .16 * noise.noise(Vector((i * 2.1, k * 9, q)))) + d * (.06 * rl[i] * (k < .9)))
                for j in range(NV - 1):
                    for i in range(lad): f.append((b0 + j * lad + i, b0 + j * lad + (i + 1) % lad, b0 + (j + 1) * lad + (i + 1) % lad, b0 + (j + 1) * lad + i)); mi_.append(1 if j < 3 and R.random() < .45 else 0)
                f.append(tuple(b0 + (NV - 1) * lad + i for i in range(lad))); mi_.append(0)
        co = objeto("coluna", v, f, [pe, mu], mi_, tp != 3)
        # runas entalhadas em espiral: traços curtos colados na pedra
        vr, fr = [], []; BV = None
        from mathutils.bvhtree import BVHTree
        BV = BVHTree.FromPolygons([Vector(x) for x in v], f)
        def risco(a0, z0, a1, z1, la=.0085):
            pt = []
            for k in range(7):
                a = a0 + (a1 - a0) * k / 6; z = z0 + (z1 - z0) * k / 6; d = Vector((math.cos(a), math.sin(a), 0)); h = BV.ray_cast(d * 1. + Vector((0, 0, z)), -d)
                if h[0] is None: return
                pt.append(h[0] + d * .003)
            tubo(vr, fr, pt, [la] * 7, 5)
        for k in range(26 if tp != 3 else 9):
            a = -TAU * k / 9.5 - 1.2; z = .36 + (alt * (.60 if tp != 3 else .5)) * k / 26. * (1 if tp != 3 else 2.); s = .045
            if z > alt - (.42 if tp == 0 else .55): break
            g = R.sample([(-1, -1, -1, 1), (1, -1, 1, 1), (-1, 1, 1, 1), (-1, 0, 1, 0), (0, -1, 0, 1), (-1, -1, 1, 0), (-1, 1, 1, -1), (0, 1, 1, 0)], 3)
            for x0, y0, x1, y1 in g: risco(a + x0 * s / .22 * .8, z + y0 * s, a + x1 * s / .22 * .8, z + y1 * s)
        for za in ((.285, alt * .52 + .05) if tp == 0 else (.285,) if tp != 3 else (alt * .16,)):
            for k in range(24): risco(TAU * k / 24, za, TAU * (k + .8) / 24, za, .006)
        if tp == 0:
            for k in range(16): a = TAU * k / 16; risco(a, alt - .085, a + TAU / 32, alt - .030, .007); risco(a + TAU / 32, alt - .030, a + TAU / 16, alt - .085, .007)
        vo_, fo_ = [], []
        if tp != 3:
            for za in (.225,) + ((alt - .345,) if tp == 0 else ()):
                pt = []
                for k in range(49): d = Vector((math.cos(TAU * k / 48), math.sin(TAU * k / 48), 0)); h = BV.ray_cast(d + Vector((0, 0, za)), -d); pt.append((h[0] if h[0] else d * .25) + d * .004)
                tubo(vo_, fo_, pt, [.020] * 49, 8)
        ob = [co] + ([objeto("aros", vo_, fo_, [ou])] if fo_ else []) + ([objeto("runas", vr, fr, [ru_])] if fr else [])
        vf, ff = [], []      # hera que sobe
        if tp != 3:
            pt, rs = [], []
            for k in range(60):
                a = 4.2 + k * .11 + tp; z = .0 + alt * .62 * k / 60; d = Vector((math.cos(a), math.sin(a), 0)); h = BV.ray_cast(d + Vector((0, 0, max(z, .01))), -d)
                if h[0] is None: continue
                pt.append(h[0] + d * .012); rs.append(.014 * (1 - k / 66))
                if k % 2: e = (d + Vector((R.uniform(-.7, .7), R.uniform(-.7, .7), R.uniform(-.3, .6)))).normalized(); l = e.orthogonal().normalized(); L = R.uniform(.035, .065); b = len(vf); p = pt[-1]; vf += [p, p + e * L * .5 + l * L * .45, p + e * L, p + e * L * .5 - l * L * .45]; ff.append((b, b + 1, b + 2, b + 3))
            vt, ft = [], []; tubo(vt, ft, pt, rs, 6); ob += [objeto("hera", vt, ft, [mu]), objeto("folhas", vf, ff, [mu], None, False)]
        bsdf(ru_).inputs["Emission Strength"].default_value = .0; bsdf(ru_).inputs["Base Color"].default_value = (.02, .05, .03, 1); foto(sc, "coluna_%d0" % tp); bsdf(ru_).inputs["Emission Strength"].default_value = 5.; foto(sc, "coluna_%d1" % tp)
        bm0 = bmesh.new(); bm0.from_mesh(co.data); vs = [x.co.copy() for x in bm0.verts if x.co.z > .02]; sem_ = []
        while len(sem_) < 46:
            c = R.choice(vs); c = Vector((c.x * R.uniform(.2, .9), c.y * R.uniform(.2, .9), c.z))
            if all((c - x).length > .12 for x in sem_) or R.random() < .01: sem_.append(c)
        P = []
        for i in range(len(sem_)):
            r = corta(bm0, sem_, i, 18)
            if not r: continue
            me, ce = r; me.materials.clear(); me.materials.append(pe); me.materials.append(mi); o = bpy.data.objects.new("k", me); sc.collection.objects.link(o); o.rotation_mode = "QUATERNION"; h = Vector((ce.x, ce.y, 0)); h = h.normalized() if h.length > .02 else Vector((1, 0, 0)); P.append((o, ce, h * R.uniform(.25, .95) + Vector((R.uniform(-.2, .2), R.uniform(-.2, .2), R.uniform(.0, 1.1))), Vector([R.uniform(-1, 1) for _ in range(3)]).normalized(), R.uniform(2, 7)))
        for x in ob: x.hide_render = True
        for i, t in enumerate((.05, .16, .30, .46, .66, 1.)):
            for o, ce, ve, ax, w in P:
                ch_ = .06; z = ce.z + ve.z * t - 4.9 * t * t; tq = t
                if z < ch_: tq = min(t, (ve.z + math.sqrt(max(0, ve.z ** 2 + 19.6 * max(0, ce.z - ch_)))) / 9.8); tq += (t - tq) * .2; z = min(ch_, ce.z)
                o.location = (ce.x + ve.x * tq, ce.y + ve.y * tq, z); o.rotation_quaternion = Quaternion(ax, w * tq)
            foto(sc, "coluna_%d%d" % (tp, i + 2))
        for x in ob + [p[0] for p in P]: bpy.data.objects.remove(x)

def arvore_vida():
    A = Arvore(0); LARG = 3.0; H = PX * 6 // 5; R = random.Random(9); novas = []
    for p, d, tam, t0, giro in A.folhas:       # copa cheia: cada folha vira um tufo
        for _ in range(15): e = Vector([R.uniform(-1, 1) for _ in range(3)]).normalized(); novas.append((p + Vector((e.x, e.y, e.z * .7)) * R.uniform(.03, .24), (d + e).normalized() if (d + e).length > .1 else e, tam * R.uniform(1.0, 1.75), min(.99, t0 + R.uniform(0, .06)), R.uniform(0, TAU)))
    ce = sum((Vector(f[0]) for f in A.folhas), Vector()) / len(A.folhas); ce = Vector((ce.x * .4, ce.y * .4, ce.z)); novas = novas[::2]
    BOLHAS = [(ce + Vector((0, 0, .46)), .50)] + [(ce + Vector((math.cos(TAU * i / 6 + .3) * .66, math.sin(TAU * i / 6 + .3) * .60, .02 + .16 * (i % 2))), .40 + .05 * (i % 3)) for i in range(6)]
    for c, r in BOLHAS:         # copa em tufos redondos, folha virada para fora
        for _ in range(620): e = Vector([R.gauss(0, 1) for _ in range(3)]).normalized(); q = c + Vector((e.x, e.y, e.z * .78)) * r * R.uniform(.80, 1.04); novas.append((q, (e + Vector([R.uniform(-.6, .6) for _ in range(3)])).normalized(), R.uniform(.055, .095), min(.985, .66 + .30 * (q - ce).length / 1.1 + R.uniform(0, .05)), R.uniform(0, TAU)))
    def cor_folha(p):
        c, r = min(BOLHAS, key=lambda b: (p - b[0]).length / b[1]); d = (p - c) / r; x = d.z * .8 - d.x * .35 - d.y * .15 + .55 * noise.noise(p * 5.); return 0 if x < .12 else 1 if x < .92 else 2
    A.folhas = novas; print("folhas", len(novas)); sc = palco((0, 0, LARG * 1.2 * (.5 - .15) / math.cos(math.radians(30))), LARG, PX, H, 30)
    pau = material("pau", ((.030, .016, .010), (.17, .098, .050), (.50, .34, .19)), 8, .035, (1, 1, .35)); acende(pau, (.30, 1., .22), 2.4, 3.0, (1, 1, .22), .009, .7)
    fo = [material("f%d" % i, c, 5, .002, rug=.45) for i, c in enumerate((((.01, .11, .04), (.03, .32, .11), (.14, .62, .22)), ((.04, .20, .03), (.13, .46, .08), (.36, .74, .20)), ((.16, .34, .05), (.46, .72, .16), (.90, .95, .45))))]
    for m, k in zip(fo, (.05, .09, .22)): b = bsdf(m); b.inputs["Emission Color"].default_value = ((.10, .9, .35, 1), (.55, 1., .25, 1), (1., .92, .45, 1))[fo.index(m)]; b.inputs["Emission Strength"].default_value = k
    ch = objeto("chao", [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)], [(0, 1, 2, 3)], [pau]); ch.is_holdout = True
    luz((1, .96, .82), 420, (-3.4, -2.4, 5.2), 1.4, (0, 0, 1.2)); luz((.35, 1, .55), 260, (3.4, 2.0, 1.8), 1.6, (0, 0, 1.)); luz((.75, .85, 1), 70, (1, -4, 1), 2, (0, 0, .6)); luz((.7, 1., .45), 40, (.3, -.6, .9), .6, (0, 0, 1.9))
    for i in range(10):
        if not vale(i): continue
        v, f, vf, ff = A.malha((i + 1) / 10); r = [objeto("t", v, f, [pau])] if f else []
        if ff: r.append(objeto("f", vf, ff, fo, [cor_folha(Vector(vf[q[0]])) for q in ff], False))
        foto(sc, "arvore_%02d" % i)
        for o in r: bpy.data.objects.remove(o)

def garra():
    LARG = 1.9; H = PX; sc = palco((0, 0, LARG * (.5 - .22) / math.cos(math.radians(30))), LARG, PX, H, 30); pau = material("pau", ((.022, .012, .008), (.13, .072, .036), (.42, .27, .15)), 9, .03, (1, 1, .5)); acende(pau, (.30, 1., .22), 2.6, 3.4, (1, 1, .4), .009); fo = material("f", ((.02, .14, .05), (.06, .36, .12), (.28, .72, .26)), 6, .002)
    ch = objeto("chao", [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)], [(0, 1, 2, 3)], [pau]); ch.is_holdout = True; luz((1, .95, .84), 190, (-2.6, -2., 3.6), 1.2, (0, 0, .5)); luz((.35, 1, .55), 120, (2.6, 1.6, 1.4), 1.2, (0, 0, .5)); R = random.Random(8); G = []
    for q in range(9):
        a0 = TAU * q / 9 + R.uniform(-.2, .2); s = 1 if q % 3 else -1; alt = R.uniform(.55, 1.18); vo = R.uniform(2.6, 5.2); r0 = R.uniform(.055, .085); pts, rs = [], []; n = 80; sx = R.uniform(0, 30)
        for i in range(n):
            k = i / (n - 1); a = a0 + s * vo * max(0., k - .16) ** 1.05; ra = .66 - .34 * sm_(0, .30, k) + .035 * noise.noise(Vector((k * 6, sx, 0))); z = -.06 + .20 * math.sin(min(1., k / .2) * math.pi) * (1 - k) + alt * max(0., (k - .14) / .86) ** 1.15 + .03 * noise.noise(Vector((k * 7, sx, 5))); pts.append(Vector((math.cos(a) * ra, math.sin(a) * ra, z))); rs.append(r0 * (1 - k) ** .75 + .006)
        G.append((pts, rs, q * .035)); 
    for q in range(8):
        if not vale(q): continue
        t = (q + 1) / 8 * 1.32; va, fa, vb, fb, vf, ff = [], [], [], [], [], []
        for pts, rs, at in G:
            k = min(1., max(0., t - at)); m = int(k * len(pts))
            if m < 3: continue
            pp = pts[:m]; rr = [r * min(1., (m - i) / 16) ** .6 for i, r in enumerate(rs[:m])]; i = 0
            while i < m - 1:             # trechos de trás e da frente em malhas separadas
                tr = pp[i].y > 0; j = i + 1
                while j < m - 1 and (pp[j].y > 0) == tr: j += 1
                (tubo(va, fa, pp[i:j + 1], rr[i:j + 1], 9, .5, 3.) if tr else tubo(vb, fb, pp[i:j + 1], rr[i:j + 1], 9, .5, 3.)); i = j
            for i in range(14, m - 4, 7):
                d = Vector((pp[i].x, pp[i].y, 0)).normalized(); l = (pp[i + 1] - pp[i]).normalized(); L = .075 * min(1., (m - i) / 14); p = pp[i] + d * rr[i] * .8; b = len(vb if pp[i].y <= 0 else va)
                if pp[i].y <= 0: e = (d + l * .6 + Vector((0, 0, .4))).normalized(); b = len(vf); vf += [p, p + e * L * .5 + l.cross(d) * L * .4, p + e * L * 1.2, p + e * L * .5 - l.cross(d) * L * .4]; ff.append((b, b + 1, b + 2, b + 3))
        oa = objeto("a", va, fa, [pau]) if fa else None; ob = [objeto("b", vb, fb, [pau])] if fb else []; ob += [objeto("f", vf, ff, [fo], None, False)] if ff else []
        for m in "ab":
            if oa: oa.hide_render = m == "b"
            for o in ob: o.hide_render = m == "a"
            foto(sc, "garra_%02d%s" % (q, m))
        for o in ob + ([oa] if oa else []): bpy.data.objects.remove(o)

def raizes():
    sc = palco((3.45, 0, 0), 7.4, PX, PX // 4, 62); pau = material("pau", ((.022, .012, .008), (.13, .072, .036), (.42, .27, .15)), 6, .04, (.4, 1.4, 1.4)); acende(pau, (.30, 1., .22), 2.6, 2.4, (.3, 1.2, 1.2), .009); luz((1, .94, .82), 700, (0, 4, 5.5), 2.5, (3.5, 0, 0)); luz((.4, 1, .5), 200, (6, -5, 1), 2.5, (3.5, 0, 0)); v, f = [], []; R = random.Random(2)
    def corre(x, y, d, comp, r, niv):
        pts, rs = [], []; n = max(8, int(comp / .06)); o = R.uniform(0, 60)
        for i in range(n):
            k = i / (n - 1); pts.append(Vector((x, y, r * .3 + .05 * math.sin(k * 18 + o) * r * 5))); rs.append(r * (1 - k) ** (.55 if niv else .35) * (1 + .3 * noise.noise(Vector((k * comp * 3, o, 2)))) + .006); w = noise.noise(Vector((x * 1.7, o, 0))); d_ = d + w * 1.1 - y * 1.1 * (niv == 0); x += math.cos(d_) * comp / n; y += math.sin(d_) * comp / n
            if niv < 2 and i > 3 and R.random() < (.10 if niv == 0 else .12): corre(x, y, d + R.choice((-1, 1)) * R.uniform(.35, .8), comp * R.uniform(.12, .26), rs[-1] * .62, niv + 1)
        tubo(v, f, pts, rs, 10, .5, o)
    for q in range(5): corre(0, (q - 2) * .075, (q - 2) * .02, R.uniform(5.2, 7.), R.uniform(.075, .11), 0)
    objeto("r", v, f, [pau]); foto(sc, "raizes_00")
dict(planeta=planeta, pedras=pedras, coluna=coluna, arvore=arvore_vida, garra=garra, raizes=raizes)[QUAL]()
