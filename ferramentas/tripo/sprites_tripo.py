# Modelos do Tripo com esqueleto -> folhas de sprites do jogo (8 direções, mesma câmera isométrica).
# As animações são próprias (animacoes.py) e servem para todos, porque o esqueleto é o mesmo.
# uso: blender -b --factory-startup --python sprites_tripo.py -- <modelos> <config.json> <saida> <temp> [nomes] [--previa]
import bpy, sys, os, math, json, time
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import animacoes
import variacoes
import numpy as np
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
OLHOS = "--olhos" in args   # só calcula onde ficam os olhos em cada quadro (olhos.json), sem desenhar
PREVIA = "--previa" in args
args = [a for a in args if a not in ("--previa", "--olhos")]
MODELOS, CONFIG, DESTINO, TEMP = [os.path.abspath(a) for a in args[:4]]
SO = args[4].split(",") if len(args) > 4 else None
CFG = json.load(open(CONFIG, encoding="utf-8"))

DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
ALTA = float(os.environ.get("ALTA", 1))      # ALTA=148: pontos por metro do corpo do jogador (tudo no mesmo padrão)
FATOR = ALTA / CFG.get("px_por_metro", 98.0) if ALTA > 1 else 1.0
PXM = CFG.get("px_por_metro", 98.0) * FATOR
LACO = ("idle", "walk", "fly", "dive", "sleep")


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


def em_chamas(meshes):
    """troca a pele do modelo por fogo vivo (luz própria, bordas rasgadas); devolve o ajuste que
    faz as chamas se moverem a cada quadro"""
    m = bpy.data.materials.new("fogo")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()

    def no(tipo, **entradas):
        n = nt.nodes.new(tipo)
        for k, v in entradas.items():
            n.inputs[k.replace("_", " ")].default_value = v
        return n
    pos = no("ShaderNodeNewGeometry")
    mapa = no("ShaderNodeMapping")
    mapa.inputs["Scale"].default_value = (5.5, 5.5, 2.6)  # línguas de fogo compridas na vertical
    nt.links.new(pos.outputs["Position"], mapa.inputs["Vector"])
    ruido = no("ShaderNodeTexNoise", Scale=1.0, Detail=5.0, Distortion=0.9)
    nt.links.new(mapa.outputs["Vector"], ruido.inputs["Vector"])
    rampa = nt.nodes.new("ShaderNodeValToRGB")
    cr = rampa.color_ramp
    cr.elements[0].position, cr.elements[0].color = 0.36, (0.16, 0.006, 0.0, 1)
    cr.elements[1].position, cr.elements[1].color = 0.74, (1.0, 0.82, 0.2, 1)
    for p, c in ((0.47, (0.6, 0.035, 0.0, 1)), (0.57, (1.0, 0.22, 0.0, 1))):
        cr.elements.new(p).color = c
    # miolo claro e contorno escuro dão volume (braços, pernas e cabeça continuam legíveis)
    volume = no("ShaderNodeLayerWeight", Blend=0.5)
    forma = no("ShaderNodeMath")
    forma.operation = "MULTIPLY_ADD"
    nt.links.new(volume.outputs["Facing"], forma.inputs[0])
    forma.inputs[1].default_value = -0.3
    forma.inputs[2].default_value = 0.13
    tom = no("ShaderNodeMath")
    tom.operation = "ADD"
    nt.links.new(ruido.outputs["Fac"], tom.inputs[0])
    nt.links.new(forma.outputs[0], tom.inputs[1])
    nt.links.new(tom.outputs[0], rampa.inputs["Fac"])
    luz = no("ShaderNodeEmission", Strength=1.0)
    nt.links.new(rampa.outputs["Color"], luz.inputs["Color"])
    # bordas: onde a superfície foge do olhar, o fogo se rasga em transparência
    borda = no("ShaderNodeLayerWeight", Blend=0.35)
    soma = no("ShaderNodeMath")
    soma.operation = "SUBTRACT"
    nt.links.new(borda.outputs["Facing"], soma.inputs[0])
    nt.links.new(ruido.outputs["Fac"], soma.inputs[1])
    corte = no("ShaderNodeMapRange")
    corte.inputs["From Min"].default_value = 0.25
    corte.inputs["From Max"].default_value = 0.55
    nt.links.new(soma.outputs[0], corte.inputs["Value"])
    vazio = no("ShaderNodeBsdfTransparent")
    mix = no("ShaderNodeMixShader")
    nt.links.new(corte.outputs["Result"], mix.inputs[0])
    nt.links.new(luz.outputs[0], mix.inputs[1])
    nt.links.new(vazio.outputs[0], mix.inputs[2])
    saida = no("ShaderNodeOutputMaterial")
    nt.links.new(mix.outputs[0], saida.inputs["Surface"])
    # a malha ondula, como labaredas
    tex = bpy.data.textures.new("ondas", "CLOUDS")
    tex.noise_scale = 0.09
    vazio_obj = bpy.data.objects.new("ondas_pos", None)
    bpy.context.scene.collection.objects.link(vazio_obj)
    for o in meshes:
        o.data.materials.clear()
        o.data.materials.append(m)
        d = o.modifiers.new("labaredas", "DISPLACE")
        d.texture = tex
        d.mid_level = 0.42
        d.strength = 0.035 / max(1e-3, o.matrix_world.to_scale().x)
        d.texture_coords = "OBJECT"
        d.texture_coords_object = vazio_obj
        # pontas que sobem
        d2 = o.modifiers.new("pontas", "DISPLACE")
        d2.texture = tex
        d2.direction = "Z"
        d2.space = "GLOBAL"
        d2.mid_level = 0.6
        d2.strength = 0.15
        d2.texture_coords = "OBJECT"
        d2.texture_coords_object = vazio_obj

    def mover(u):
        a = u * 2 * math.pi
        mapa.inputs["Location"].default_value = (0.35 * math.cos(a), 0.35 * math.sin(a), -1.1 * u)
        vazio_obj.location = (0.03 * math.cos(a), 0.03 * math.sin(a), 0.09 * u)
    mover(0.0)
    return mover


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
    if os.environ.get("NUCLEOS"):      # só o processador, para não disputar a placa de vídeo com o jogo aberto
        sc.cycles.device = "CPU"
        sc.cycles.denoiser = "OPENIMAGEDENOISE"
        sc.cycles.samples = 20
        sc.render.threads_mode = "FIXED"
        sc.render.threads = int(os.environ["NUCLEOS"])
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
    if CFG.get("foto"):      # luz de estúdio neutra e cor sem filtro de cinema: a pintura chega ao jogo como está no desenho
        sc.view_settings.view_transform = "Standard"
        sc.view_settings.exposure = 0
        sc.cycles.use_denoising = False      # o filtro de ruído apagava veias, pelos e costuras; com luz simples, mais amostras bastam
        sc.cycles.samples = 64
        sc.render.filter_size = 1.0
        luz = {"principal": (1.15, (1, .97, .93), (48, 0, -40)), "contraluz": (.8, (.92, .95, 1), (62, 0, 150)), "preench": (.2, (1, .98, .96), (65, 0, 40))}
        for nm, (en, co, ro) in luz.items():
            lo = sc.objects[nm]
            lo.data.energy, lo.data.color, lo.rotation_euler = en, co, [math.radians(v) for v in ro]
        for m in bpy.data.materials:      # metade da cor vem direto da pintura, que já tem a luz do desenho
            b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
            if b and b.inputs["Base Color"].is_linked:
                m.node_tree.links.new(b.inputs["Base Color"].links[0].from_socket, b.inputs["Emission Color"])
                b.inputs["Emission Strength"].default_value = 0.52
        bg.inputs[0].default_value = (1, 1, 1, 1)
        bg.inputs[1].default_value = 0.3
    return cam


def fazer(nome, spec):
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    objs = importar(os.path.join(MODELOS, spec["modelo"]))
    for o in list(objs):
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            objs.remove(o)
            bpy.data.objects.remove(o)
    meshes = [o for o in objs if o.type == "MESH"]
    if spec.get("bicho"):      # quatro patas: o esqueleto é feito aqui, nas juntas marcadas
        import quadrupede
        arm = quadrupede.montar(meshes, spec["bicho"])
        meshes = [o for o in arm.children if o.type == "MESH"]
    else:
        arm = next(o for o in objs if o.type == "ARMATURE")
    ossos = {b.name for b in arm.pose.bones}
    if "Hip" not in ossos:
        raise RuntimeError("esqueleto diferente: %s" % sorted(ossos)[:8])
    bpy.context.view_layer.update()

    olhos = []
    if OLHOS:
        r_ = variacoes.Ref(arm, meshes)
        of, ol, oz = spec.get("olho_pos", [0.062, 0.017, 0.045])
        cabeca = (arm.matrix_world @ arm.pose.bones["Head"].matrix).inverted()
        olhos = [cabeca @ r_.v(r_.p("Head"), of, s_ * ol, oz) for s_ in (-1, 1)] + [cabeca @ r_.v(r_.p("Head"), of + 1.0, 0, oz)]
    if spec.get("magro"):
        variacoes.emagrecer(arm, meshes, float(spec["magro"]))
    if spec.get("matiz") or spec.get("tinta"):
        variacoes.recolorir(meshes, spec.get("matiz"), spec.get("tinta"))
    if spec.get("ossos"):
        meshes = variacoes.esqueleto(arm, meshes, spec)
    if spec.get("cabeca"):
        variacoes.cabeca_do_ciclope(arm, meshes[0], spec["cabeca"], spec)
    if spec.get("sangue"):
        variacoes.sangue(meshes, float(spec["sangue"]))
    if spec.get("caveira"):
        variacoes.caveira_no_corpo(arm, meshes, spec)
    if spec.get("touro"):
        variacoes.touro(arm, meshes, spec)
    if spec.get("bandana"):
        variacoes.bandana(arm, meshes, spec["bandana"], spec.get("mascara", False))
    if spec.get("chapeu"):
        variacoes.chapeu_de_capitao(arm, meshes, spec["chapeu"])
    if spec.get("olhos_luz"):
        variacoes.olhos_brilhantes(arm, meshes, spec["olhos_luz"])
    if spec.get("chifres"):
        variacoes.chifres(arm, meshes, spec.get("cor_chifre", "#2a1c12"), float(spec["chifres"]))
    if spec.get("galhada"):
        variacoes.chifres(arm, meshes, "#5a3c20", float(spec["galhada"]), True)
    if spec.get("asas"):
        variacoes.asas(arm, meshes, spec["asas"])
    if spec.get("coroa"):
        if spec.get("caveira") or spec.get("ossos"):
            r_ = variacoes.Ref(arm, meshes)
            variacoes.coroa(arm, r_.v(r_.p("Head"), 0.01, 0, 0.108))
        else:
            variacoes.coroa(arm)
    if spec.get("espectro"):
        variacoes.espectro(meshes, spec["espectro"])

    if spec.get("brilho"):
        brilho(meshes, float(spec["brilho"]))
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
    dirs_previa = spec.get("previa_dirs", ["S", "E"])

    corpo = (quadrupede if spec.get("bicho") else animacoes).Corpo(arm, norm, posto, meshes, pontos, spec)
    if spec.get("arma"):
        corpo.quadro("idle", 0.0)
        bpy.context.view_layer.update()
        a_ = pontos(meshes)
        variacoes.arma(arm, spec["arma"], float(a_[:, 2].max() - a_[:, 2].min()), corpo.F)
    if spec.get("arma_modelo"):
        corpo.quadro("idle", 0.0)
        bpy.context.view_layer.update()
        a_ = pontos(meshes)
        am = dict(spec["arma_modelo"])
        variacoes.arma_modelo(arm, os.path.join(MODELOS, am.pop("modelo")), float(a_[:, 2].max() - a_[:, 2].min()), corpo.F, **am)
    if spec.get("equipa"):
        corpo.quadro("idle", 0.0)
        bpy.context.view_layer.update()
        a_ = pontos(meshes)
        for peca in spec["equipa"]:
            variacoes.equipar(arm, peca, float(a_[:, 2].max() - a_[:, 2].min()), corpo.F)
    chamas = em_chamas(meshes) if spec.get("fogo") else None
    espada = None
    if spec.get("espada"):
        corpo.quadro("idle", 0.0)
        espada = variacoes.espada_do_guarda(arm, corpo.F, corpo.L)

    def quadro(anim, kk, n):
        u = kk / n if anim in LACO else kk / max(1, n - 1)
        piv.rotation_euler = (0, 0, 0)
        bpy.context.view_layer.update()
        corpo.quadro(spec.get("anim_de", {}).get(anim, anim), u)
        if espada:
            guardada, _bainha, na_mao = espada
            sacada = anim == "punch" and u > 0.1  # o primeiro quadro é a mão indo ao cabo
            for o in guardada:
                o.hide_render = sacada
            for o in na_mao:
                o.hide_render = not sacada
        if chamas:
            chamas(u)
        # sem andar para fora do lugar (o jogo é quem move)
        base_x, base_y = norm.location.x, norm.location.y
        if anim != "death":
            h = quadril()
            norm.location.x = base_x - h.x
            norm.location.y = base_y - h.y
        bpy.context.view_layer.update()

    S = int(spec.get("quadro", 448) * FATOR) // 4 * 4
    CFG["foto"] = CFG.get("foto") or spec.get("foto")
    cam = montar_cena(S)
    if spec.get("fogo"):
        sc.view_settings.view_transform = "Standard"  # cores do fogo sem desbotar
        sc.view_settings.exposure = 0.0
    from bpy_extras.object_utils import world_to_camera_view
    bpy.context.view_layer.update()
    pe = world_to_camera_view(sc, cam, Vector((0, 0, 0)))
    pe = [round(pe.x * S, 1), round((1 - pe.y) * S, 1)]
    if OLHOS:
        fora = {}
        for anim, n in (spec.get("quadros") or CFG["quadros"]).items():
            fora[anim] = [[None] * n for _ in DIRS]
            for kk in range(n):
                quadro(anim, kk, n)
                for di in range(8):
                    a = di * math.pi / 4.0
                    piv.rotation_euler = (0, 0, math.atan2(-math.sin(a) * 2.0, math.cos(a)) + math.pi / 2.0 + math.radians(spec.get("gira", CFG.get("gira", 0))))
                    bpy.context.view_layer.update()
                    H = arm.matrix_world @ arm.pose.bones["Head"].matrix
                    ps = [H @ o for o in olhos]
                    frente = (ps[2] - (ps[0] + ps[1]) / 2).normalized().dot((cam.matrix_world.to_3x3() @ Vector((0, 0, 1))).normalized())
                    v_ = [world_to_camera_view(sc, cam, p_) for p_ in ps[:2]]
                    # x, y a partir do pé, em pixels da folha, e quanto o rosto olha para a câmera
                    fora[anim][di][kk] = [round(c_, 1) for w_ in v_ for c_ in (w_.x * S - pe[0], (1 - w_.y) * S - pe[1])] + [round(frente, 2)]
        dst = os.path.join(DESTINO, spec.get("pasta", nome))
        os.makedirs(dst, exist_ok=True)
        json.dump(fora, open(os.path.join(dst, "olhos.json"), "w"), separators=(",", ":"))
        print("FEITO", nome, "olhos %.0fs" % (time.time() - t0), flush=True)
        return
    tmp = os.path.join(TEMP, nome)
    os.makedirs(tmp, exist_ok=True)
    quantos = spec.get("quadros") or CFG["quadros"]
    if os.environ.get("SO_ANIM"):
        quantos = {k_: v_ for k_, v_ in quantos.items() if k_ in os.environ["SO_ANIM"].split(",")}
    if PREVIA:
        quantos = {a: 1 for a in quantos}
    dirs = dirs_previa if PREVIA else DIRS
    arqs = {}
    for anim, n in quantos.items():
        for kk in range(n):
            quadro(anim, kk if not PREVIA else int(os.environ["QUAL"]) if os.environ.get("QUAL") else {"idle": 0, "walk": 2, "punch": 4, "kick": 4, "cast": 3, "damage": 0, "death": 4}.get(anim, 2), n if not PREVIA else CFG["quadros"].get(anim, 8))
            for d in dirs:
                a = DIRS.index(d) * math.pi / 4.0
                gx, gy = math.cos(a), math.sin(a) * 2.0
                piv.rotation_euler = (0, 0, math.atan2(-gy, gx) + math.pi / 2.0 + math.radians(spec.get("gira", CFG.get("gira", 0))))
                arq = os.path.join(tmp, "%s_%s_%02d.png" % (anim, d, kk))
                sc.render.filepath = arq
                if os.path.exists(arq) and os.path.getmtime(arq) > float(os.environ.get("RETOMA_DE", "inf")):
                    arqs[(anim, d, kk)] = arq      # pausado no meio: aproveita os quadros que já saíram
                    continue
                _t0 = time.time()
                bpy.ops.render.render(write_still=True)
                if os.path.exists("D:/CLAUDE CODE/ia3d/leve"):
                    time.sleep(min(3.0, (time.time() - _t0) * (100.0 / float(open("D:/CLAUDE CODE/ia3d/leve").read().strip() or 50) - 1.0)))      # modo leve: a placa descansa entre os quadros
                arqs[(anim, d, kk)] = arq
    if PREVIA:
        print("PREVIA", nome, flush=True)
        return
    dst = os.path.join(DESTINO, spec.get("pasta", nome))
    os.makedirs(dst, exist_ok=True)
    escala = round(0.47 * (256 / 2.6) / PXM, 3)
    saida = {"tamanho": S, "pe_quadro": pe, "anims": {}, "escala": escala, "sombra": spec.get("sombra", [22, 9]), **({"claro": spec["claro"]} if "claro" in spec else {})}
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
        im.save(filepath=os.path.join(dst, anim + ".webp"), quality=int(spec.get("qualidade", 88)))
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
