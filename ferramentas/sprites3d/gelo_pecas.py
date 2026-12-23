# Peças 3D das misturas de Água (Água + Gelo): tromba congelada em pleno giro e pedra de granizo, lança e touceira de cristais. Uso:
#   blender -b --factory-startup --python gelo_pecas.py -- <pasta_de_saida> [tromba|granizo|lanca|cristais] [px] [amostras]
# Saída: <nome>_cor.png (fundo transparente) e <nome>_agua.png (máscara: sulcos onde a água ainda corre)
import bpy, bmesh, math, sys, random
from mathutils import Vector, Matrix, noise

ARG = sys.argv[sys.argv.index("--") + 1:]
SAIDA = ARG[0]
QUAL = ARG[1] if len(ARG) > 1 else ""
PX = int(ARG[2]) if len(ARG) > 2 else 0
AMOSTRAS = int(ARG[3]) if len(ARG) > 3 else 64
random.seed(11)
TAU = 2 * math.pi

def liso(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

def fbm(p, oit=4):
    v, a = 0.0, 0.5
    for _ in range(oit):
        v += a * noise.noise(p); p = p * 2.03; a *= 0.52
    return v

class Malha:
    """verts, faces e, por vértice, 'fundo' (0 crista clara .. 1 sulco azul) e 'agua' (veio aceso)"""
    def __init__(s): s.v, s.f, s.fundo, s.agua, s.chapado = [], [], [], [], []
    def põe(s, p, fundo=0.3, agua=0.0):
        s.v.append(tuple(p)); s.fundo.append(fundo); s.agua.append(agua); return len(s.v) - 1
    def face(s, ids, chapado=False): s.f.append(tuple(ids)); s.chapado.append(chapado)

H = 2.05
def perfil(s):
    pe = 0.92 * (1 - s) ** 3.2                 # saia larga no chão
    boca = 0.52 * liso(0.45, 1.0, s) ** 1.35     # funil abrindo no alto
    return 0.30 + pe + boca

def giro(s): return TAU * (0.42 * s + 0.22 * s * s)

def corpo(m):
    NA, NH, NC = 460, 300, 46
    base = len(m.v)
    for j in range(NH + NC + 1):
        for i in range(NA):
            th = TAU * i / NA
            dentro = j > NH
            if not dentro:
                s = j / NH; r = perfil(s); z = H * s
            else:                                # parede de dentro da boca
                k = (j - NH) / NC; s = 1 - 0.30 * k
                r = perfil(1.0) * (1 - 0.86 * k ** 0.8); z = H - 0.55 * k
            d = Vector((math.cos(th), math.sin(th), 0))
            p = d * r + Vector((0, 0, z))
            f = th - giro(s) + fbm(p * 0.9) * 0.9
            # cordas de água torcidas: cristas afiadas e sulcos fundos
            c1 = 1 - abs(math.sin(f * 3.0)); c2 = 1 - abs(math.sin(f * 7.0 + 1.3 + fbm(p * 2.0) * 2.0))
            c3 = 1 - abs(math.sin(f * 17.0 + fbm(p * 3.0) * 3.0))
            alt = 0.62 * c1 ** 1.3 + 0.27 * c2 ** 1.3 + 0.11 * c3
            esc = 0.30 + 0.30 * liso(0.45, 0.0, s) + 0.14 * liso(0.6, 1.0, s)
            dr = (alt - 0.36) * esc + fbm(p * 5.0) * 0.05
            borda = 0.0
            if s > 0.8:                          # boca rasgada, seguindo as cordas
                borda = liso(0.8, 1.0, s) * ((c1 ** 1.4) * 0.30 + noise.noise(Vector((math.cos(th) * 3, math.sin(th) * 3, 2))) * 0.14)
            if dentro:
                dr *= 0.8 * (1 - (j - NH) / NC)
                borda *= 1 - liso(0.0, 0.55, (j - NH) / NC)
            q = d * max(0.03, r + dr) + Vector((0, 0, z + borda + c1 ** 3 * 0.06 * (0 if dentro else 1) * liso(0, 0.1, s)))
            if j == 0: q.z = -0.03
            sulco = liso(0.62, 0.10, alt)
            veio = liso(0.30, 0.05, c1 + 0.15 * c2) * liso(0.02, 0.12, s) if not dentro else liso(0.15, 0.6, (j - NH) / NC)
            m.põe(q, max(sulco, 0.75 * veio), veio)
    for j in range(NH + NC):
        for i in range(NA):
            a = base + j * NA + i; b = base + j * NA + (i + 1) % NA
            m.face((a, b, b + NA, a + NA))
    m.face([base + (NH + NC) * NA + i for i in range(NA)])

def lingua(m, p0, v0, comp, larg, queda, giro_, sem):
    """respingo congelado no ar: fita grossa que sai na tangente, afina e curva para baixo"""
    N, K = 30, 14; base = len(m.v)
    p, v = Vector(p0), Vector(v0).normalized(); passo = comp / N; pontos = []
    for i in range(N + 1):
        t = i / N
        w = larg * (0.55 + 0.75 * math.sin(math.pi * min(1, t * 1.25 + 0.12)) ** 0.8) * (1 - t) ** 0.75 + 0.0015
        lado = v.cross(Vector((0, 0, 1))); lado = lado.normalized() if lado.length > 1e-3 else Vector((1, 0, 0))
        lado = Matrix.Rotation(giro_ * t, 3, v) @ lado; norm = lado.cross(v).normalized()
        for k in range(K):
            a = TAU * k / K; onda = 1 + 0.30 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, t * 6 + sem)))
            q = p + lado * math.cos(a) * w * onda + norm * math.sin(a) * w * 0.26 * onda
            m.põe(q, 0.80 * (1 - t) ** 1.2 + 0.20 * (math.sin(a) < 0))
        pontos.append(p.copy())
        ang = Vector((0, 0, 1)).cross(v) * giro_ * 0.02
        v = (v + Vector((0, 0, -queda * passo * (0.4 + 1.8 * t))) + ang).normalized(); p = p + v * passo
    for i in range(N):
        for k in range(K):
            a = base + i * K + k; b = base + i * K + (k + 1) % K
            m.face((a, b, b + K, a + K))
    m.face([base + N * K + k for k in range(K)])
    return pontos

def pingente(m, p, comp, r, sem):
    N, K = 14, 9; base = len(m.v)
    for i in range(N + 1):
        t = i / N; rr = r * (1 - t) ** 1.15 * (1 + 0.28 * math.sin(t * 17 + sem)) + 0.001
        for k in range(K):
            a = TAU * k / K
            m.põe(Vector(p) + Vector((math.cos(a) * rr + 0.02 * t * math.sin(sem), math.sin(a) * rr, 0.02 - comp * t)), 0.25 + 0.3 * (1 - t))
    for i in range(N):
        for k in range(K):
            a = base + i * K + k; b = base + i * K + (k + 1) % K
            m.face((a, a + K, b + K, b))

def cristal(m, p, eixo, comp, r, sem):
    """prisma de seis lados com ponta torta"""
    e = Vector(eixo).normalized(); u = e.orthogonal().normalized(); u = Matrix.Rotation(sem, 3, e) @ u; w = e.cross(u)
    rnd = random.Random(int(sem * 1000)); raios = [r * rnd.uniform(0.72, 1.2) for _ in range(6)]
    aneis = []
    for t, k in ((-0.12, 0.85), (0.0, 0.9), (0.45, 1.05), (0.0, 0.0)):
        if k == 0: break
        aneis.append([m.põe(Vector(p) + e * comp * t + (u * math.cos(TAU * i / 6) + w * math.sin(TAU * i / 6)) * raios[i] * k, 0.7 - 0.5 * liso(-0.1, 0.5, t)) for i in range(6)])
    aneis.append([m.põe(Vector(p) + e * comp * rnd.uniform(0.62, 0.8) + (u * math.cos(TAU * i / 6) + w * math.sin(TAU * i / 6)) * raios[i], 0.12) for i in range(6)])
    topo = m.põe(Vector(p) + e * comp + u * r * rnd.uniform(-0.4, 0.4), 0.0)
    for a, b in zip(aneis, aneis[1:]):
        for i in range(6): m.face((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]), True)
    for i in range(6): m.face((aneis[-1][i], aneis[-1][(i + 1) % 6], topo), True)

def tromba():
    m = Malha(); corpo(m)
    # respingos congelados na saia, na cintura e na boca, todos soltos no sentido do giro
    for n, z0, r0, comp, larg, sobe, queda in ((26, 0.10, 1.10, (0.45, 1.0), (0.045, 0.095), (0.9, 1.9), 1.7),
                                              (13, 0.62, 0.52, (0.35, 0.70), (0.03, 0.06), (0.8, 1.6), 1.9),
                                              (24, 1.92, 0.84, (0.40, 0.95), (0.04, 0.085), (0.5, 1.5), 1.8)):
        for i in range(n):
            th = TAU * (i + random.uniform(-0.3, 0.3)) / n
            d = Vector((math.cos(th), math.sin(th), 0)); tan = Vector((-d.y, d.x, 0))
            z = z0 + random.uniform(-0.05, 0.12)
            v = tan * random.uniform(0.6, 1.0) + d * random.uniform(0.55, 0.95) + Vector((0, 0, random.uniform(*sobe)))
            pts = lingua(m, d * r0 * random.uniform(0.86, 1.0) + Vector((0, 0, z)), v, random.uniform(*comp), random.uniform(*larg), queda, random.uniform(0.5, 1.8), i * 3.1 + z0)
            if z0 > 0.5:
                for q in pts[6:17:4]:
                    if random.random() < 0.6: pingente(m, q, random.uniform(0.10, 0.34), random.uniform(0.018, 0.034), random.uniform(0, 9))
    # cristais brotando em volta do pé
    for i in range(54):
        th = random.uniform(0, TAU); r = random.uniform(1.05, 1.42); perto = 1 - (r - 1.05) / 0.45
        d = Vector((math.cos(th), math.sin(th), 0))
        cristal(m, d * r, d * random.uniform(0.25, 0.9) + Vector((random.uniform(-0.2, 0.2), random.uniform(-0.2, 0.2), 1)),
                random.uniform(0.20, 0.42) + 0.55 * perto * random.random(), random.uniform(0.035, 0.07) + 0.035 * perto, random.uniform(0, 9))
    return m

def granizo():
    """bloco de gelo lascado: esfera cortada por planos, com cristais cravados"""
    m = Malha(); rnd = random.Random(5)
    planos = []
    while len(planos) < 20:
        n = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized()
        if all(n.dot(o[0]) < 0.86 for o in planos): planos.append((n, rnd.uniform(0.52, 0.95)))
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=6, radius=1.0)
    for v in bm.verts:
        d = v.co.normalized(); hs = sorted(h / max(d.dot(n), 1e-3) if d.dot(n) > 0.05 else 9 for n, h in planos)
        r = min(hs[0], 1.15) + fbm(d * 5) * 0.035; quina = liso(0.07, 0.0, hs[1] - hs[0])
        racha = liso(0.035, 0.0, abs(fbm(d * 2.3 + Vector((4, 0, 0)))))
        m.põe(Vector((d.x * r * 0.85, d.y * r * 0.85, d.z * r * 1.18)), 0.55 + 0.25 * noise.noise(d * 2) - 0.6 * quina, 0.8 * racha * (1 - quina))
    for f in bm.faces: m.face([v.index for v in f.verts])
    bm.free()
    for i in range(9):
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1.6))).normalized()
        cristal(m, d * 0.2, d, rnd.uniform(0.75, 1.15), rnd.uniform(0.22, 0.34), rnd.uniform(0, 9))
    return m

def lanca():
    """lança deitada no eixo X (bico à direita): fuso de seis quinas torcido, farpas e cauda estilhaçada"""
    m = Malha(); NA, NH = 240, 260; X0, X1 = -1.25, 1.65; base = len(m.v)
    for j in range(NH + 1):
        u = j / NH; x = X0 + (X1 - X0) * u
        raio = 0.27 * liso(-0.15, 0.42, u) * (1 - liso(0.42, 1.0, u) * 0.55) * (1 - max(0, (u - 0.42) / 0.58) ** 2.2) + 0.004
        for i in range(NA):
            th = TAU * i / NA; f = (th + u * 3.4) % (TAU / 6) - TAU / 12
            quina = abs(f) / (TAU / 12)
            r = raio * (0.84 / math.cos(f) + 0.10 * quina ** 5) * (1 + 0.22 * fbm(Vector((x * 2.2, math.cos(th) * 1.3, math.sin(th) * 1.3))))
            sul = liso(0.16, 0.0, abs(f) / (TAU / 12)) * liso(0.05, 0.2, u) * liso(0.9, 0.7, u)
            r *= 1 - 0.16 * sul
            m.põe((x, math.cos(th) * r, math.sin(th) * r), 0.60 - 0.55 * quina ** 3 - 0.25 * liso(0.6, 1, u) + 0.3 * sul, sul)
    for j in range(NH):
        for i in range(NA):
            a = base + j * NA + i; b = base + j * NA + (i + 1) % NA; m.face((a, b, b + NA, a + NA))
    rnd = random.Random(3)
    for x, n, comp, r, abre in ((0.42, 5, 0.52, 0.062, 0.50), (-0.12, 6, 0.70, 0.080, 0.55), (-0.70, 7, 0.78, 0.075, 0.42), (-1.0, 6, 0.55, 0.05, 0.75)):
        for i in range(n):          # farpas viradas para trás
            th = TAU * (i + rnd.uniform(-0.2, 0.2)) / n + x * 2; d = Vector((0, math.cos(th), math.sin(th)))
            cristal(m, Vector((x + rnd.uniform(-0.08, 0.08), 0, 0)) + d * 0.10, Vector((-1, 0, 0)) + d * abre * rnd.uniform(0.7, 1.3), comp * rnd.uniform(0.75, 1.15), r * rnd.uniform(0.8, 1.2), rnd.uniform(0, 9))
    return m

def cristais():
    """touceira de cristais que brota do chão"""
    m = Malha(); rnd = random.Random(21)
    for i in range(34):
        k = i / 33; th = i * 2.399; r = 0.10 + 0.72 * k ** 0.8; d = Vector((math.cos(th), math.sin(th), 0))
        cristal(m, d * r * 0.8, d * (0.12 + 0.75 * k) * rnd.uniform(0.7, 1.3) + Vector((0, 0, 1)), (1.75 * (1 - k) ** 1.2 + 0.32) * rnd.uniform(0.7, 1.1), (0.17 * (1 - k) + 0.075) * rnd.uniform(0.8, 1.2), rnd.uniform(0, 9))
    return m

def liga(nt, a, b): nt.links.new(a, b)

def material_gelo():
    mt = bpy.data.materials.new("gelo"); mt.use_nodes = True
    nt = mt.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); N = nt.nodes.new
    geo = N("ShaderNodeNewGeometry"); at = N("ShaderNodeAttribute"); at.attribute_name = "fundo"
    nz = N("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 4.0; nz.inputs["Detail"].default_value = 7.0
    liga(nt, geo.outputs["Position"], nz.inputs["Vector"])
    som = N("ShaderNodeMath"); som.operation = "MULTIPLY_ADD"; som.inputs[1].default_value = 0.55; liga(nt, nz.outputs["Fac"], som.inputs[0])
    sub = N("ShaderNodeMath"); sub.operation = "SUBTRACT"; liga(nt, at.outputs["Fac"], sub.inputs[0]); sub.inputs[1].default_value = 0.275
    liga(nt, sub.outputs[0], som.inputs[2])
    rp = N("ShaderNodeValToRGB"); el = rp.color_ramp.elements
    el[0].position = 0.02; el[0].color = (0.62, 0.88, 1.0, 1); el[1].position = 0.95; el[1].color = (0.004, 0.035, 0.20, 1)
    x = el.new(0.24); x.color = (0.10, 0.44, 0.80, 1); x = el.new(0.52); x.color = (0.012, 0.12, 0.42, 1)
    liga(nt, som.outputs[0], rp.inputs["Fac"])
    # neve assentada no que olha para cima
    sep = N("ShaderNodeSeparateXYZ"); liga(nt, geo.outputs["Normal"], sep.inputs[0])
    nv = N("ShaderNodeMath"); nv.operation = "MULTIPLY_ADD"; nv.inputs[1].default_value = 0.7; liga(nt, nz.outputs["Fac"], nv.inputs[0]); liga(nt, sep.outputs["Z"], nv.inputs[2])
    rn = N("ShaderNodeValToRGB"); rn.color_ramp.elements[0].position = 0.98; rn.color_ramp.elements[1].position = 1.0
    esc = N("ShaderNodeMath"); esc.operation = "DIVIDE"; esc.inputs[1].default_value = 1.18; liga(nt, nv.outputs[0], esc.inputs[0]); liga(nt, esc.outputs[0], rn.inputs["Fac"])
    rn.color_ramp.elements[0].position = 0.93
    mx = N("ShaderNodeMix"); mx.data_type = "RGBA"; ent = [i for i in mx.inputs if i.type == "RGBA"]
    fac = next(i for i in mx.inputs if i.type == "VALUE")
    liga(nt, rn.outputs["Color"], fac); liga(nt, rp.outputs["Color"], ent[0]); ent[1].default_value = (0.90, 0.97, 1.0, 1)
    liga(nt, next(o for o in mx.outputs if o.type == "RGBA"), b.inputs["Base Color"])
    ru = N("ShaderNodeMath"); ru.operation = "MULTIPLY_ADD"; ru.inputs[1].default_value = 0.5; ru.inputs[2].default_value = 0.12
    liga(nt, rn.outputs["Color"], ru.inputs[0]); liga(nt, ru.outputs[0], b.inputs["Roughness"])
    b.inputs["IOR"].default_value = 1.45
    b.inputs["Transmission Weight"].default_value = 0.28
    b.inputs["Subsurface Weight"].default_value = 0.15; b.inputs["Subsurface Radius"].default_value = (0.05, 0.16, 0.30); b.inputs["Subsurface Scale"].default_value = 0.5
    b.inputs["Coat Weight"].default_value = 0.6; b.inputs["Coat Roughness"].default_value = 0.05
    bp = N("ShaderNodeBump"); bp.inputs["Strength"].default_value = 0.30; bp.inputs["Distance"].default_value = 0.05
    n2 = N("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 13.0; n2.inputs["Detail"].default_value = 5.0
    liga(nt, geo.outputs["Position"], n2.inputs["Vector"]); liga(nt, n2.outputs["Fac"], bp.inputs["Height"]); liga(nt, bp.outputs["Normal"], b.inputs["Normal"])
    return mt

def material_mascara():
    mt = bpy.data.materials.new("mascara"); mt.use_nodes = True; nt = mt.node_tree; nt.nodes.clear()
    at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "agua"
    em = nt.nodes.new("ShaderNodeEmission"); out = nt.nodes.new("ShaderNodeOutputMaterial")
    liga(nt, at.outputs["Fac"], em.inputs["Color"]); liga(nt, em.outputs[0], out.inputs["Surface"])
    return mt

def luz(tipo, cor, forca, onde, tam=1.0, alvo=(0, 0, 1)):
    l = bpy.data.lights.new("l", tipo); l.energy = forca; l.color = cor
    if tipo == "AREA": l.size = tam
    elif tipo == "SUN": l.angle = tam
    else: l.shadow_soft_size = tam
    o = bpy.data.objects.new("l", l); bpy.context.scene.collection.objects.link(o); o.location = onde
    o.rotation_euler = (Vector(onde) - Vector(alvo)).to_track_quat("Z", "Y").to_euler()

def placa(sc):
    pr = bpy.context.preferences.addons["cycles"].preferences
    for tipo in ("OPTIX", "CUDA"):
        try:
            pr.compute_device_type = tipo; pr.get_devices()
            usa = [d for d in pr.devices if d.type == tipo]
            if usa:
                for d in pr.devices: d.use = d.type == tipo
                sc.cycles.device = "GPU"; print("GPU", tipo); return
        except Exception as e: print("sem", tipo, e)

def render(nome, m, centro, largura, px):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    me = bpy.data.meshes.new(nome); me.from_pydata(m.v, [], m.f); me.update()
    for campo, dados in (("fundo", m.fundo), ("agua", m.agua)):
        me.attributes.new(campo, "FLOAT", "POINT").data.foreach_set("value", dados)
    me.polygons.foreach_set("use_smooth", [not c for c in m.chapado])
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    sc = bpy.context.scene; sc.collection.objects.link(bpy.data.objects.new(nome, me))
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = largura
    co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    el = math.radians(30); dire = Vector((0, -math.cos(el), math.sin(el)))
    co.location = Vector(centro) + dire * 10; co.rotation_euler = dire.to_track_quat("Z", "Y").to_euler()
    sc.render.resolution_x = sc.render.resolution_y = px; sc.render.film_transparent = True
    sc.render.engine = "CYCLES"; sc.cycles.samples = AMOSTRAS; sc.cycles.use_denoising = True; placa(sc)
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.05, 0.16, 0.36, 1); bg.inputs["Strength"].default_value = 0.55
    z = centro[2]
    luz("AREA", (0.88, 0.96, 1.0), 400, (-3.8, -1.6, z + 3.4), 1.0, centro)      # chave fria, no alto à esquerda
    luz("AREA", (0.25, 0.65, 1.0), 460, (3.6, 1.8, z + 1.4), 1.0, centro)         # contraluz azul
    luz("AREA", (0.45, 0.35, 1.0), 90, (2.5, -3.5, z - 0.3), 1.5, centro)         # sombra puxando para o violeta
    me.materials.append(material_gelo())
    sc.render.filepath = SAIDA + "/" + nome + "_cor.png"; bpy.ops.render.render(write_still=True)
    me.materials.clear(); me.materials.append(material_mascara()); sc.cycles.samples = 16; sc.cycles.use_denoising = False
    sc.render.filepath = SAIDA + "/" + nome + "_agua.png"; bpy.ops.render.render(write_still=True)

if QUAL in ("", "tromba"): render("tromba", tromba(), (0, 0, 0.95), 4.0, PX or 1024)
if QUAL in ("", "granizo"): render("granizo", granizo(), (0, 0, 0), 3.2, PX or 256)
if QUAL in ("", "lanca"): render("lanca", lanca(), (0.1, 0, 0), 3.4, PX or 512)
if QUAL in ("", "cristais"): render("cristais", cristais(), (0, 0, 0.75), 2.9, PX or 512)
