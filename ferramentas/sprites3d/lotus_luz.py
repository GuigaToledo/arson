# Lótus de luz (magia Retorno da Luz): pétalas pintadas em 3D, curvas, abrindo e fechando em botão
# em volta do mago. Mesma câmera do jogo, quadro de 384 px (pé em 192, 312.5). Sai em duas camadas:
# "tras" (atrás do personagem) e "frente" (na frente dele), 24 quadros de aberta (00) a fechada (23).
# uso: blender -b --factory-startup --python lotus_luz.py -- <pasta_das_petalas> <pasta_saida>
import bpy, sys, os, math

args = sys.argv[sys.argv.index("--") + 1:]
PET, OUT = args[0], args[1]
SIZE, NQ = 384, 24
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def material(i):
    m = bpy.data.materials.new("petala%d" % i)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    tx = n.new("ShaderNodeTexImage"); tx.image = bpy.data.images.load(os.path.join(PET, "petala%d.png" % i)); tx.extension = "CLIP"
    em = n.new("ShaderNodeEmission")
    tr = n.new("ShaderNodeBsdfTransparent")
    mix = n.new("ShaderNodeMixShader")
    out = n.new("ShaderNodeOutputMaterial")
    a = n.new("ShaderNodeMath"); a.operation = "MULTIPLY"; a.inputs[1].default_value = 0.93
    l.new(tx.outputs["Color"], em.inputs["Color"])
    l.new(tx.outputs["Alpha"], a.inputs[0]); l.new(a.outputs[0], mix.inputs[0])
    l.new(tr.outputs[0], mix.inputs[1]); l.new(em.outputs[0], mix.inputs[2])
    l.new(mix.outputs[0], out.inputs["Surface"])
    return m


mats = [material(i) for i in range(3)]
NU, NV = 12, 24
# anéis: (quantas, desenho, raio da base, comprimento, largura, giro, curvatura extra)
ANEIS = [(8, 0, 0.56, 2.25, 0.95, 0.0, 0.0), (8, 1, 0.50, 2.1, 0.74, 22.5, 4.0), (6, 2, 0.42, 1.55, 0.5, 8.0, -8.0)]


def petala(anel, k, fecha):
    n, mi, r0, comp, larg, giro, extra = ANEIS[anel]
    az = math.radians(giro + 360.0 * k / n)
    f = fecha * fecha * (3 - 2 * fecha)
    # inclinação em relação à vertical: + abre para fora, - curva para dentro
    base = (71 - anel * 9) * (1 - f) + (30 + extra) * f
    ponta = (60 - anel * 12) * (1 - f) + (-56 + extra) * f
    esc = 0.62 + 0.38 * f
    L, Wd = comp * esc, larg * (0.75 + 0.25 * f)
    r, z, verts, uvs = r0, 0.03 + anel * 0.012, [], []
    for j in range(NV + 1):
        v = j / NV
        if j:
            th = math.radians(base + (ponta - base) * (v - 0.5 / NV))
            r += math.sin(th) * L / NV
            z += math.cos(th) * L / NV
        for i in range(NU + 1):
            u = i / NU * 2 - 1
            lado = u * Wd / 2
            concha = (u * u) * Wd * 0.20 * math.sin(math.pi * min(1.0, v * 0.9 + 0.05))
            rr = r - concha
            verts.append((math.cos(az) * rr - math.sin(az) * lado, math.sin(az) * rr + math.cos(az) * lado, z))
            uvs.append((i / NU, v))
    faces = [(j * (NU + 1) + i, j * (NU + 1) + i + 1, (j + 1) * (NU + 1) + i + 1, (j + 1) * (NU + 1) + i)
             for j in range(NV) for i in range(NU)]
    me = bpy.data.meshes.new("p")
    me.from_pydata(verts, [], faces)
    camada = me.uv_layers.new()
    for poly in me.polygons:
        for li in poly.loop_indices:
            camada.data[li].uv = uvs[me.loops[li].vertex_index]
    me.materials.append(mats[mi])
    o = bpy.data.objects.new("p", me)
    sc.collection.objects.link(o)
    return o, math.sin(az)          # y < 0 = base do lado da câmera


sc.render.engine = "CYCLES"
sc.cycles.samples = 24
sc.cycles.use_denoising = False
sc.cycles.transparent_max_bounces = 48
try:
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for dv in prefs.devices:
        dv.use = dv.type == "OPTIX"
    sc.cycles.device = "GPU"
except Exception as ex:
    print("SEM GPU", ex)
sc.render.film_transparent = True
sc.render.resolution_x = sc.render.resolution_y = SIZE
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"
cd = bpy.data.cameras.new("cam")
cd.type = "ORTHO"
cd.ortho_scale = 2.6 * SIZE / 256
cd.shift_y = 0.125
cam = bpy.data.objects.new("cam", cd)
sc.collection.objects.link(cam)
el = math.radians(30)
cam.location = (0, -10 * math.cos(el), 10 * math.sin(el) + 0.85)
cam.rotation_euler = (math.radians(90) - el, 0, 0)
sc.camera = cam
os.makedirs(OUT, exist_ok=True)

for q in range(NQ):
    todas = [petala(a, k, q / (NQ - 1)) for a in range(3) for k in range(ANEIS[a][0])]
    for camada in ("tras", "frente"):
        for o, y in todas:
            o.hide_render = (y < -0.05) != (camada == "frente")
        sc.render.filepath = os.path.join(OUT, "%s_%02d.png" % (camada, q))
        bpy.ops.render.render(write_still=True)
    for o, _ in todas:
        bpy.data.meshes.remove(o.data)
print("PRONTO LOTUS")
