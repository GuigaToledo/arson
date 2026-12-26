"""Portal fino de ferro escuro e ouro (assets/objetos/portal_*.png), 4 px de desenho por px do jogo.
uso: blender -b --factory-startup --python portal3d.py -- <pasta> [amostras]
Saem: portal_arco (a moldura), portal_runas (só o que acende, em branco) e portal_piso (o degrau de pedra). Unidade: 1 = 10 px do jogo."""
import bpy, math, os, random, sys
from mathutils import Vector
OUT, AMO = sys.argv[sys.argv.index("--") + 1], int((sys.argv + ["64"])[sys.argv.index("--") + 2])
os.makedirs(OUT, exist_ok=True)
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
W, H = 2.75, 9.6 / math.cos(math.radians(30))      # meia largura e altura do vão


def mat(nome, cor, metal, rug, em=0., relevo=0., escala=8.):
    m = bpy.data.materials.new(nome); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*cor, 1); b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rug
    if em:
        b.inputs["Emission Color"].default_value = (1, 1, 1, 1); b.inputs["Emission Strength"].default_value = em
    if relevo:
        co = nt.nodes.new("ShaderNodeTexCoord"); no = nt.nodes.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = escala; no.inputs["Detail"].default_value = 8
        bu = nt.nodes.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = relevo; bu.inputs["Distance"].default_value = .1
        nt.links.new(co.outputs["Object"], no.inputs["Vector"]); nt.links.new(no.outputs[0], bu.inputs["Height"]); nt.links.new(bu.outputs[0], b.inputs["Normal"])
        ra = nt.nodes.new("ShaderNodeValToRGB"); ra.color_ramp.elements[0].position = .35; ra.color_ramp.elements[1].position = .7
        ra.color_ramp.elements[0].color = (*[c * .45 for c in cor], 1); ra.color_ramp.elements[1].color = (*[min(1, c * 1.5) for c in cor], 1)
        nt.links.new(no.outputs[0], ra.inputs[0]); nt.links.new(ra.outputs[0], b.inputs["Base Color"])
    return m


FERRO = mat("ferro", (.055, .05, .065), .92, .36, 0, .35, 3.)
OURO = mat("ouro", (.62, .40, .15), 1., .28, 0, .12, 6.)
PEDRA = mat("pedra", (.17, .16, .18), 0., .85, 0, .9, 2.2)
LUZ = mat("luz", (1, 1, 1), 0, .4, 3.)


def tubo(pts, raios, m, res=10):
    c = bpy.data.curves.new("t", "CURVE"); c.dimensions = "3D"; c.bevel_depth = 1; c.bevel_resolution = 5; c.resolution_u = 2; c.use_fill_caps = True
    s = c.splines.new("POLY"); s.points.add(len(pts) - 1)
    for p, q, r in zip(s.points, pts, raios):
        p.co = (*q, 1); p.radius = r
    o = bpy.data.objects.new("t", c); c.materials.append(m); sc.collection.objects.link(o); s.use_smooth = True
    return o


def borda(t, lado, fora=0.):
    """ponto da moldura: 0 = chão, 1 = onde os dois lados se cruzam; depois disso, a ponta se abre em chifre"""
    if t <= 1:
        k = math.sin(math.pi * min(1, max(0, .06 + t * .94))) ** .72
        x, z = W * k, H * t
    else:
        u = (t - 1) / .16
        x, z = -(1.15 * math.sin(u * 1.9)), H + 1.55 * u - .25 * u * u
    return Vector((lado * (x + fora * (1 if t <= 1 else -1)), 0, z + (fora * .25 if t > .5 else 0)))


def direcao(t, lado):
    return (borda(t + .004, lado) - borda(t - .004, lado)).normalized()


for lado in (-1, 1):
    n = 160
    ts = [-.0 + 1.16 * i / (n - 1) for i in range(n)]
    esp = lambda t: .30 * (1 - .35 * max(0, t)) if t < 1 else .20 * max(.06, 1 - (t - 1) / .16) ** .8
    frente = lambda t: Vector((0, -.16 * lado * math.sin(math.pi * min(1, max(0, (t - .86) / .14))) if t > .86 else 0, 0))
    tubo([borda(t, lado) + frente(t) for t in ts], [esp(t) for t in ts], FERRO)
    # cordão de ouro enrolado
    pts, rs = [], []
    for i in range(900):
        t = .03 + 1.0 * i / 899
        d = direcao(t, lado); y = Vector((0, 1, 0)); x = d.cross(y)
        a = t * 2 * math.pi * 13
        pts.append(borda(t, lado) + frente(t) + (x * math.cos(a) + y * math.sin(a)) * (esp(t) + .035)); rs.append(.075 * (1 - .4 * t))
    tubo(pts, rs, OURO)
    # filete aceso por dentro
    ft = [.02 + .97 * i / 119 for i in range(120)]
    tubo([borda(t, lado, -.40 * (1 - .3 * t)) + Vector((0, -.05, 0)) for t in ft], [.055] * 120, LUZ)
    # folhas de ferro que sobem por fora, cada vez menores
    for j, t0 in enumerate((.10, .25, .41, .57, .73)):
        tam = 1.15 * (1 - .11 * j)
        d = direcao(t0, lado); base = borda(t0, lado)
        fora = Vector((lado, 0, 0)); fora = (fora - d * fora.dot(d)).normalized()
        if fora.x * lado < 0: fora = -fora
        for fl, (abre, m, k) in enumerate(((.95, FERRO, 1.), (.55, OURO, .55))):
            q, r = [], []
            for i in range(24):
                u = i / 23
                q.append(base + d * (tam * k * 1.35 * u) + fora * (.22 + tam * k * abre * math.sin(u * 2.2) * .62) + Vector((0, -.12 * fl, 0)))
                r.append(.13 * k * (math.sin(math.pi * min(1, u * .85 + .15)) ** .7) + .008)
            tubo(q, r, m)
    # garra que prende a moldura no chão
    for a, comp in ((-.9, 1.5), (.0, 1.25), (.9, 1.5)):
        p0 = borda(.03, lado)
        q = [p0 + Vector((lado * comp * u * math.cos(a), comp * u * math.sin(a), .55 * (1 - u) ** 1.4 + .28 * math.sin(math.pi * u) - .30 * u)) for u in [i / 15 for i in range(16)]]
        tubo(q, [.20 * (1 - .8 * i / 15) for i in range(16)], FERRO)

# pedra no cruzamento, segura por três garras
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=.52, location=(0, -.30, H - .30)); g = bpy.context.object
g.scale = (.72, .6, 1.25); g.data.materials.append(LUZ)
for a in (-2.2, -.9, .9, 2.2):
    tubo([Vector((math.sin(a) * .56 * math.cos(u), -.36 - .34 * math.sin(u * 1.2), H - .30 + math.cos(a) * .82 * math.cos(u * .8))) for u in [i / 9 * 1.3 for i in range(10)]], [.085 * (1 - .06 * i) for i in range(10)], OURO)
moldura = [o for o in sc.objects]

# degrau de pedra: duas lajes ovais gastas, com as juntas marcadas
piso = []
for r, z, alt in ((4.35, -.58, .40), (3.6, -.24, .33)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=r, depth=alt, location=(0, 0, z)); o = bpy.context.object
    o.scale.y = .62
    for v in o.data.vertices:
        a = math.atan2(v.co.y, v.co.x); f = 1 + .018 * math.sin(a * 5 + r) + .012 * math.sin(a * 11 + 2 * r); v.co.x *= f; v.co.y *= f
    b = o.modifiers.new("b", "BEVEL"); b.width = .09; b.segments = 3; o.data.materials.append(PEDRA); piso.append(o)
for a0 in range(12):                                          # juntas das pedras do degrau
    a = a0 / 12 * 2 * math.pi + .13
    piso.append(tubo([Vector((math.cos(a) * k, math.sin(a) * k * .62, -.075)) for k in (2.6, 3.52)], [.028, .028], FERRO))
piso.append(tubo([Vector((math.cos(a) * 2.6, math.sin(a) * 2.6 * .62, -.085)) for a in [i / 120 * 2 * math.pi for i in range(121)]], [.035] * 121, FERRO))

# câmera do jogo (2 por 1), luz quente de cima à esquerda e fria por trás
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = "ORTHO"; LARG, ALT, PE = 128, 152, 30         # px do jogo; os pés ficam PE px acima da base
cam.data.ortho_scale = ALT / 10
el = math.radians(30); alvo = Vector((0, 0, 0)); cima = Vector((0, math.sin(el), math.cos(el))); olha = Vector((0, -math.cos(el), math.sin(el)))
cam.location = alvo + olha * 60 + cima * ((ALT / 2 - PE) / 10); cam.rotation_euler = (math.radians(60), 0, 0)
sc.render.resolution_x, sc.render.resolution_y = LARG * 4, ALT * 4
for rot, f, c in (((45, 0, -38), 3.6, (1, .90, .76)), ((62, 0, 150), 2.6, (.55, .66, 1.)), ((20, 0, 40), .8, (.8, .85, 1))):
    l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy = f; l.data.color = c; l.data.angle = .12; l.rotation_euler = [math.radians(v) for v in rot]; sc.collection.objects.link(l)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.32, .34, .42, 1); bg.inputs[1].default_value = .55
sc.render.engine = "CYCLES"; sc.cycles.samples = AMO; sc.cycles.use_denoising = False; sc.render.film_transparent = True
sc.render.threads_mode = "FIXED"; sc.render.threads = 4; sc.view_settings.view_transform = "Standard"
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"


def foto(nome, mostra):
    for o in sc.objects:
        if o.type in ("MESH", "CURVE"):
            o.hide_render = o not in mostra
    sc.render.filepath = os.path.join(OUT, nome + ".png"); bpy.ops.render.render(write_still=True); print("FEITO", nome, flush=True)


foto("portal_arco", [o for o in moldura if o.data.materials[0] != LUZ])
foto("portal_piso", piso)
for o in moldura:                                             # o que acende, recortado pelo que está na frente
    if o.data.materials[0] != LUZ:
        o.is_holdout = True
foto("portal_runas", moldura)
