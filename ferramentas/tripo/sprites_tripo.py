# Modelos do Tripo com esqueleto -> folhas de sprites do jogo (8 direções, mesma câmera isométrica).
# As animações vêm de um modelo "doador" (anim_a.glb, anim_b.glb) e servem para todos os outros,
# porque o esqueleto do Tripo tem os mesmos ossos.
# uso: blender -b --factory-startup --python sprites_tripo.py -- <modelos> <config.json> <saida> <temp> [nomes] [--previa]
import bpy, sys, os, math, json, time
import numpy as np
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
PREVIA = "--previa" in args
args = [a for a in args if a != "--previa"]
MODELOS, CONFIG, DESTINO, TEMP = [os.path.abspath(a) for a in args[:4]]
SO = args[4].split(",") if len(args) > 4 else None
CFG = json.load(open(CONFIG, encoding="utf-8"))

DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
PXM = CFG.get("px_por_metro", 98.0)
LACO = ("idle", "walk")


def importar(arq):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=arq)
    return [o for o in bpy.data.objects if o not in antes]


def pontos(meshes):
    dg = bpy.context.evaluated_depsgraph_get()
    out = []
    for o in meshes:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        co = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        M = np.array(e.matrix_world)
        out.append(co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3])
        e.to_mesh_clear()
    return np.concatenate(out)


def brilho(meshes, forca):
    """partes vivas e saturadas da textura emitem luz (lava, raios, gelo, olhos)"""
    feitos = set()
    for o in meshes:
        for s in o.material_slots:
            m = s.material
            if m is None or m.name in feitos:
                continue
            feitos.add(m.name)
            nt = m.node_tree
            b = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if b is None or not b.inputs["Base Color"].is_linked:
                continue
            cor = b.inputs["Base Color"].links[0].from_socket
            hsv = nt.nodes.new("ShaderNodeSeparateColor")
            hsv.mode = "HSV"
            nt.links.new(cor, hsv.inputs[0])
            mul = nt.nodes.new("ShaderNodeMath")
            mul.operation = "MULTIPLY"
            nt.links.new(hsv.outputs[1], mul.inputs[0])
            nt.links.new(hsv.outputs[2], mul.inputs[1])
            r = nt.nodes.new("ShaderNodeMapRange")
            r.inputs["From Min"].default_value = 0.32
            r.inputs["From Max"].default_value = 0.75
            r.inputs["To Max"].default_value = forca
            nt.links.new(mul.outputs[0], r.inputs["Value"])
            for l in list(b.inputs["Emission Strength"].links):
                nt.links.remove(l)
            nt.links.new(r.outputs["Result"], b.inputs["Emission Strength"])
            nt.links.new(cor, b.inputs["Emission Color"])


def montar_cena(S):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for tipo in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = tipo
        except TypeError:
            continue
        prefs.get_devices()
        for dv in prefs.devices:
            dv.use = dv.type != "CPU"
        sc.cycles.device = "GPU"
        break
    sc.cycles.samples = 32
    sc.cycles.use_denoising = True
    try:
        sc.cycles.denoiser = "OPTIX"
    except TypeError:
        pass
    sc.render.use_persistent_data = True
    sc.render.film_transparent = True
    sc.render.resolution_x = S
    sc.render.resolution_y = S
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    vt = [i.identifier for i in bpy.types.ColorManagedViewSettings.bl_rna.properties["view_transform"].enum_items]
    try:
        sc.view_settings.view_transform = "Filmic" if "Filmic" in vt else "AgX"
    except TypeError:
        sc.view_settings.view_transform = "AgX"
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = S / PXM
    cam = bpy.data.objects.new("cam", cd)
    sc.collection.objects.link(cam)
    el = math.radians(30)
    D = 16.0
    cam.location = (0, -D * math.cos(el), D * math.sin(el) + 1.25)
    cam.rotation_euler = (math.radians(90) - el, 0, 0)
    sc.camera = cam

    def lamp(name, energy, color, rot, size):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(size)
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(lo)
    lamp("principal", 3.4, (1.0, 0.86, 0.68), (50, 0, -55), 6)
    lamp("contraluz", 4.2, (0.55, 0.65, 1.0), (60, 0, 150), 4)
    lamp("preench", 0.55, (0.75, 0.68, 0.62), (70, 0, 40), 30)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.35, 0.36, 0.4, 1)
    bg.inputs[1].default_value = 0.4
    sc.world = world
    sc.view_settings.exposure = -0.15
    return cam


def fazer(nome, spec):
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    # animações do doador (importa, guarda as ações e apaga os objetos)
    acoes = {}
    for arq in CFG["doadores"]:
        objs = importar(os.path.join(MODELOS, arq))
        for o in objs:
            bpy.data.objects.remove(o)
    for a in bpy.data.actions:
        a.use_fake_user = True
        acoes[a.name.split(".")[0]] = a
    objs = importar(os.path.join(MODELOS, spec["modelo"]))
    for o in list(objs):
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            objs.remove(o)
            bpy.data.objects.remove(o)
    arm = next(o for o in objs if o.type == "ARMATURE")
    meshes = [o for o in objs if o.type == "MESH"]
    ossos = {b.name for b in arm.pose.bones}
    if "Hip" not in ossos:
        raise RuntimeError("esqueleto diferente: %s" % sorted(ossos)[:8])
    ad = arm.animation_data or arm.animation_data_create()
    base = {}
    ad.action = None
    for pb in arm.pose.bones:
        base[pb.name] = Matrix()
        pb.matrix_basis = Matrix()

    def pose(acao, f):
        ad.action = None
        for pb in arm.pose.bones:
            pb.matrix_basis = base[pb.name]
        ad.action = acoes[acao]
        if hasattr(ad, "action_slot") and len(acoes[acao].slots):
            ad.action_slot = acoes[acao].slots[0]
        sc.frame_set(int(f) + 3)  # sair e voltar força a animação a ser recalculada
        sc.frame_set(int(f), subframe=f - int(f))
        bpy.context.view_layer.update()

    if spec.get("brilho"):
        brilho(meshes, float(spec["brilho"]))
    anims = spec.get("anims") or CFG["anims"]
    pose(anims["idle"][0], anims["idle"][1])
    p = pontos(meshes)
    lo, hi = p.min(0), p.max(0)
    k = spec.get("alt", 1.9) / (hi[2] - lo[2])
    piv = bpy.data.objects.new("pivo", None)
    norm = bpy.data.objects.new("norm", None)
    for e in (piv, norm):
        sc.collection.objects.link(e)
    norm.parent = piv
    for o in list(sc.objects):
        if o.parent is None and o not in (piv, norm) and o.type not in ("CAMERA", "LIGHT"):
            o.parent = norm
    norm.scale = (k, k, k)

    def quadril():
        return arm.matrix_world @ arm.pose.bones["Hip"].head

    bpy.context.view_layer.update()
    q0 = quadril().copy()
    chao = lo[2] * k
    norm.location = (-q0.x * 1.0, -q0.y * 1.0, -chao + spec.get("voa", 0.0))
    bpy.context.view_layer.update()
    # corrige a escala já aplicada ao quadril
    bpy.context.view_layer.update()
    h = quadril()
    norm.location.x -= h.x
    norm.location.y -= h.y
    bpy.context.view_layer.update()
    posto = norm.location.copy()

    def quadro(anim, kk, n):
        acao, ini, fim = anims[anim]
        u = kk / n if anim in LACO else kk / max(1, n - 1)
        piv.rotation_euler = (0, 0, 0)
        norm.location = posto
        bpy.context.view_layer.update()
        pose(acao, ini + (fim - ini) * u)
        # sem andar para fora do lugar (o jogo é quem move)
        h = quadril()
        norm.location.x = posto.x - h.x
        norm.location.y = posto.y - h.y
        bpy.context.view_layer.update()

    S = int(spec.get("quadro", 448))
    cam = montar_cena(S)
    from bpy_extras.object_utils import world_to_camera_view
    bpy.context.view_layer.update()
    pe = world_to_camera_view(sc, cam, Vector((0, 0, 0)))
    pe = [round(pe.x * S, 1), round((1 - pe.y) * S, 1)]
    tmp = os.path.join(TEMP, nome)
    os.makedirs(tmp, exist_ok=True)
    quantos = {"idle": 1, "punch": 1} if PREVIA else CFG["quadros"]
    dirs = ["SE", "SW"] if PREVIA else DIRS
    arqs = {}
    for anim, n in quantos.items():
        for kk in range(n):
            quadro(anim, kk if not PREVIA else (0 if anim == "idle" else 3), n if not PREVIA else 8)
            for d in dirs:
                a = DIRS.index(d) * math.pi / 4.0
                gx, gy = math.cos(a), math.sin(a) * 2.0
                piv.rotation_euler = (0, 0, math.atan2(-gy, gx) + math.pi / 2.0 + math.radians(spec.get("gira", CFG.get("gira", 0))))
                arq = os.path.join(tmp, "%s_%s_%02d.png" % (anim, d, kk))
                sc.render.filepath = arq
                bpy.ops.render.render(write_still=True)
                arqs[(anim, d, kk)] = arq
    if PREVIA:
        print("PREVIA", nome, flush=True)
        return
    dst = os.path.join(DESTINO, spec.get("pasta", nome))
    os.makedirs(dst, exist_ok=True)
    escala = round(0.47 * (256 / 2.6) / PXM, 3)
    saida = {"tamanho": S, "pe_quadro": pe, "anims": {}, "escala": escala, "sombra": spec.get("sombra", [22, 9])}
    for anim, n in quantos.items():
        fr = {}
        x0, y0, x1, y1 = S, S, 0, 0
        for d in DIRS:
            for kk in range(n):
                im = bpy.data.images.load(arqs[(anim, d, kk)])
                px = np.empty(S * S * 4, dtype=np.float32)
                im.pixels.foreach_get(px)
                px = px.reshape(S, S, 4)[::-1]
                bpy.data.images.remove(im)
                fr[(d, kk)] = px
                ys, xs = np.nonzero(px[:, :, 3] > 0.03)
                if len(xs):
                    x0, x1 = min(x0, xs.min()), max(x1, xs.max())
                    y0, y1 = min(y0, ys.min()), max(y1, ys.max())
                    if xs.min() == 0 or ys.min() == 0 or xs.max() == S - 1 or ys.max() == S - 1:
                        print("CORTADO", nome, anim, d, kk, flush=True)
        x0, y0 = max(0, x0 - 2), max(0, y0 - 2)
        x1, y1 = min(S - 1, x1 + 2), min(S - 1, y1 + 2)
        fw, fh = int(x1 - x0 + 1), int(y1 - y0 + 1)
        atlas = np.zeros((fh * 8, fw * n, 4), dtype=np.float32)
        for di, d in enumerate(DIRS):
            for kk in range(n):
                atlas[di * fh:(di + 1) * fh, kk * fw:(kk + 1) * fw] = fr[(d, kk)][y0:y1 + 1, x0:x1 + 1]
        h_, w_ = atlas.shape[:2]
        im = bpy.data.images.new(anim, w_, h_, alpha=True)
        im.pixels.foreach_set(atlas[::-1].ravel())
        im.file_format = "WEBP"
        im.save(filepath=os.path.join(dst, anim + ".webp"), quality=88)
        bpy.data.images.remove(im)
        saida["anims"][anim] = {"n": n, "quadro": [fw, fh], "pe": [round(pe[0] - int(x0), 1), round(pe[1] - int(y0), 1)]}
    json.dump(saida, open(os.path.join(dst, "sprites.json"), "w"))
    print("FEITO", nome, "%.0fs" % (time.time() - t0), flush=True)


falhas = []
for nome, spec in CFG["modelos"].items():
    if SO and nome not in SO:
        continue
    try:
        fazer(nome, spec)
    except Exception as e:
        import traceback
        traceback.print_exc()
        falhas.append(nome)
        print("FALHA", nome, e, flush=True)
print("FIM falhas:", falhas, flush=True)
