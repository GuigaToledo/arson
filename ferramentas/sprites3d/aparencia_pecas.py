# Aparência dos personagens: fotografa cabelos, barbas, orelhas, presas e chifres na cabeça do corpo do jogo, em todas as poses
# e direções. Uma imagem por pose com uma célula por peça e direção; o corpo recorta o que fica atrás dele. Grava números, não
# cores: luz difusa, brilho e fração de luz fria (o jogo põe a cor do cabelo ou da pele) e a sombra que a peça faz na pele.
# uso: blender -b --factory-startup --python aparencia_pecas.py -- <pasta> <pecas|todas> <"idle=Idle_Loop:8,..."|tudo> [quadros]
#      ESC = resolução em relação ao corpo (1.5), AMO = amostras, NUCLEOS = fios do processador, PLACA=1 usa a placa de vídeo,
#      NUVEM = nuvem.blend (pose sentada). Continua de onde parou. Depois: python aparencia_folhas.py <pasta>
import bpy, sys, os, math, time
import numpy as np
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from mathutils import Matrix, Vector as V
A = sys.argv[sys.argv.index("--") + 1:]
OUT, QUAIS, SPEC = A[0], A[1], A[2]
SEM_SOMBRA = bool(os.environ.get("SEM_SOMBRA"))      # a sombra na pele sai do próprio desenho, no jogo: três vezes mais rápido
QUADROS = [int(x) for x in A[3].split(",")] if len(A) > 3 else None
ESC, AMO = float(os.environ.get("ESC", 1.5)), int(os.environ.get("AMO", 96))
TUDO = ("idle=Idle_Loop:8,walk=Walk_Loop:8,run=Jog_Fwd_Loop:8,cast=Spell_Simple_Shoot:6,damage=Hit_Chest:3,death=Death01:8,cast_walk=Walk_Loop+Spell_Simple_Shoot:8,"
        "cast_run=Jog_Fwd_Loop+Spell_Simple_Shoot:8,mine=Idle_Loop:8,sit=Idle_Loop:2,ride=Idle_Loop:2,craft=Idle_Loop:6,collect=Idle_Loop:6")
bpy.ops.wm.read_factory_settings(use_empty=True)
import rig, maos, roupas, cabelos as cb, rosto
R = rig.carregar()
arm, body = R.arm, R.body
sc = bpy.context.scene
os.makedirs(OUT, exist_ok=True)
FORMAS = {**cb.CABELOS, **cb.BARBAS, **rosto.PECAS}
QUAIS = list(FORMAS) if QUAIS == "todas" else QUAIS.split(",")

# ------------------------------------------------------------------ corpo em números, a cada pose
u = roupas.tecido("linho", (.085, .065, .045), 200.)
base = [roupas.casca(body, "camisa", {"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r"}, .45, .008, u, corta=lambda co: co.z > 1.56 or abs(co.x) > .42)]
CORPO = [o for o in bpy.data.objects if o.type == "MESH" and not o.hide_render and o not in base]


def pontos(objs):
    """vértices no mundo e triângulos, com a pose do momento"""
    dg = bpy.context.evaluated_depsgraph_get()
    vs, fs, n = [], [], 0
    for o in objs:
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        me.calc_loop_triangles()
        v = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", v)
        t = np.empty(len(me.loop_triangles) * 3, int)
        me.loop_triangles.foreach_get("vertices", t)
        m = np.array(ev.matrix_world)
        vs.append(v.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3])
        fs.append(t.reshape(-1, 3) + n)
        n += len(me.vertices)
        ev.to_mesh_clear()
    return np.concatenate(vs), np.concatenate(fs)


R.pivot.rotation_euler = (0, 0, 0)
arm.data.pose_position = "REST"
bpy.context.view_layer.update()
rv, rf = pontos([body])
CAB = cb.Pele(rv, rf[(rv[rf][:, :, 2].min(1) > 1.50)])
FOLGA = np.where(rv[:, 2] > 1.57, 0, .004 + .020 * np.clip((1.57 - rv[:, 2]) / .06, 0, 1))    # espaço da armadura do pescoço para baixo
CABM0 = np.array(arm.matrix_world @ arm.pose.bones["Head"].matrix)
arm.data.pose_position = "POSE"
bpy.context.view_layer.update()

# ------------------------------------------------------------------ cena
sc.render.engine = "CYCLES"
c = sc.cycles
c.samples, c.use_denoising, c.max_bounces, c.diffuse_bounces, c.use_adaptive_sampling = AMO, False, 3, 2, False
c.device = "CPU"
sc.render.threads_mode, sc.render.threads = "FIXED", int(os.environ.get("NUCLEOS", 16))
if os.environ.get("PLACA"):
    pr = bpy.context.preferences.addons["cycles"].preferences
    pr.compute_device_type = "OPTIX"
    pr.get_devices()
    for d in pr.devices:
        d.use = d.type == "OPTIX"
    c.device = "GPU"
sc.render.film_transparent = True
sc.view_settings.view_transform = "Standard"
QUENTE, FRIA = np.array([1, .86, .68]), np.array([.55, .65, 1.])
SOIS = []
for energia, cor, giro, tam in ((4.5, tuple(QUENTE), (50, 0, -55), 6), (3.0, tuple(FRIA), (60, 0, 150), 4), (.6, (.7, .6, .55), (70, 0, 40), 30)):
    ld = bpy.data.lights.new("sol", "SUN")
    ld.energy, ld.color, ld.angle = energia, cor, math.radians(tam)
    o = bpy.data.objects.new("sol", ld)
    o.rotation_euler = [math.radians(a) for a in giro]
    sc.collection.objects.link(o)
    SOIS.append(np.array(o.rotation_euler.to_matrix() @ V((0, 0, 1))))
w = bpy.data.worlds.new("w")
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[1].default_value = .15
sc.world = w
cd = bpy.data.cameras.new("cam")
cd.type, cd.clip_end = "ORTHO", 4000
cam = bpy.data.objects.new("cam", cd)
sc.collection.objects.link(cam)
sc.camera = cam
for o in CORPO + base:
    o.hide_render = True
el = math.radians(30)
PX = 256 / 2.6 * ESC
DIR, ACIMA, FUNDO = np.array([1., 0, 0]), np.array([0, math.sin(el), math.cos(el)]), np.array([0, math.cos(el), -math.sin(el)])
GIROS = [math.atan2(-math.sin(i * math.pi / 4) * 2, math.cos(i * math.pi / 4)) + math.pi / 2 for i in range(8)]


def material(nome, tipo):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    if tipo == "corte":
        nt.links.new(nt.nodes.new("ShaderNodeHoldout").outputs[0], out.inputs[0])
        return m
    dif = nt.nodes.new("ShaderNodeBsdfDiffuse")
    dif.inputs[0].default_value = (.8, .8, .8, 1)
    if tipo == "branco":
        nt.links.new(dif.outputs[0], out.inputs[0])
        return m
    tom = nt.nodes.new("ShaderNodeAttribute")
    tom.attribute_name = "tom"
    luz = nt.nodes.new("ShaderNodeAttribute")
    luz.attribute_name = "luz"
    def vezes(fac, k):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = "MULTIPLY"
        n.inputs[1].default_value = k
        nt.links.new(fac, n.inputs[0])
        r = nt.nodes.new("ShaderNodeCombineColor")
        for i in range(3):
            nt.links.new(n.outputs[0], r.inputs[i])
        return r.outputs[0]
    nt.links.new(vezes(tom.outputs["Fac"], .8), dif.inputs[0])
    if tipo == "fio":
        g = nt.nodes.new("ShaderNodeBsdfHair")
        g.component = "Reflection"
        g.inputs["RoughnessU"].default_value, g.inputs["RoughnessV"].default_value = .22, .45
        g.inputs["Offset"].default_value = math.radians(5)
        k = .26
    else:
        g = nt.nodes.new("ShaderNodeBsdfAnisotropic") if hasattr(bpy.types, "ShaderNodeBsdfAnisotropic") else nt.nodes.new("ShaderNodeBsdfGlossy")
        g.inputs["Roughness"].default_value = .42
        k = .10
    nt.links.new(vezes(luz.outputs["Fac"], k), g.inputs[0])
    s = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(dif.outputs[0], s.inputs[0])
    nt.links.new(g.outputs[0], s.inputs[1])
    nt.links.new(s.outputs[0], out.inputs[0])
    return m


MAT = {k: material(k, k) for k in ("corte", "branco", "fio", "liso")}

# passes separados em arquivos (difuso, brilho, transparência)
vl = sc.view_layers[0]
for p in ("diffuse_direct", "diffuse_indirect", "diffuse_color", "glossy_direct", "glossy_indirect", "glossy_color"):
    setattr(vl, "use_pass_" + p, True)
nt = bpy.data.node_groups.new("comp", "CompositorNodeTree")
sc.compositing_node_group = nt
rl = nt.nodes.new("CompositorNodeRLayers")
nt.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
nt.links.new(rl.outputs["Image"], nt.nodes.new("NodeGroupOutput").inputs["Image"])
fo = nt.nodes.new("CompositorNodeOutputFile")
fo.format.media_type = "IMAGE"
fo.format.file_format, fo.format.color_mode, fo.format.color_depth, fo.format.exr_codec = "OPEN_EXR", "RGBA", "16", "ZIP"
PASSES = {"img": "Image", "dd": "Diffuse Direct", "di": "Diffuse Indirect", "dc": "Diffuse Color", "gd": "Glossy Direct", "gi": "Glossy Indirect", "gc": "Glossy Color"}
for i, (k, v) in enumerate(PASSES.items()):
    fo.file_output_items.new("RGBA", k)
    nt.links.new(rl.outputs[v], fo.inputs[i])


def malha(nome, v, f, mat, tom=None, luz=None):
    me = bpy.data.meshes.new(nome)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.astype(np.float32).ravel())
    me.loops.add(len(f) * 3)
    me.loops.foreach_set("vertex_index", f.astype(np.int32).ravel())
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.arange(0, len(f) * 3, 3, dtype=np.int32))
    me.update(calc_edges=True)
    me.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
    for nm, a in (("tom", tom), ("luz", luz)):
        if a is not None:
            me.attributes.new(nm, "FLOAT", "POINT").data.foreach_set("value", a.astype(np.float32))
    me.materials.append(mat)
    return me


def fios(nome, blocos):
    cu = bpy.data.hair_curves.new(nome)
    cu.add_curves([b["P"].shape[1] for b in blocos for _ in range(len(b["P"]))])
    cu.attributes["position"].data.foreach_set("vector", np.concatenate([b["P"].reshape(-1, 3) for b in blocos]).astype(np.float32).ravel())
    for nm, k in (("radius", "raio"), ("tom", "tom"), ("luz", "luz")):
        a = cu.attributes.get(nm) or cu.attributes.new(nm, "FLOAT", "POINT")
        a.data.foreach_set("value", np.concatenate([b[k].ravel() for b in blocos]).astype(np.float32))
    cu.materials.append(MAT["fio"])
    return cu


# ------------------------------------------------------------------ poses, iguais às de camadas.py
M = maos.Maos(R, [], "base", False)
CIMA = [b.name for b in arm.data.bones if b.name == "spine_01" or "spine_01" in [p.name for p in b.parent_recursive]]
VENTO = {"walk": .10, "run": .34, "cast_walk": .10, "cast_run": .34, "damage": .12}


def posa(jogo, nome, k, nq):
    if "+" in nome:
        p1, p2 = nome.split("+")
        f2 = R.animacao(p2)
        R.quadro(1 + round(k * (f2 - 1) / max(1, nq - 1)))
        cima = {b: arm.pose.bones[b].matrix_basis.copy() for b in CIMA}
        f1 = R.animacao(p1)
        R.quadro(1 + round(k * (f1 - 1) / max(1, nq)))
        for b, m in cima.items():
            arm.pose.bones[b].matrix_basis = m
        bpy.context.view_layer.update()
    else:
        f = R.animacao(nome)
        R.quadro(1 + round(k * (f - 1) / max(1, (nq if jogo in ("idle", "walk", "run", "craft", "collect") else nq - 1))))
    M.aplicar(jogo, k, nq)


SENT = {}
def senta(di, k, jogo="sit"):
    """a pose sentada depende da direção: devolve o giro já aplicado no corpo"""
    import sentado
    if jogo not in SENT:
        SENT[jogo] = sentado.Sentado(R, M, [], "base")
        if jogo == "ride": SENT[jogo].montado = True; SENT[jogo].nuvem = sentado.lombo()
        for o in bpy.data.objects:
            if o.type == "MESH":
                o.hide_render = True
    SENT[jogo].aplicar(di, k)


def projeta(p, giro):
    """pontos do personagem -> pixels a partir do pé (x para a direita, y para baixo) depois do giro da direção"""
    x = p[..., 0] * math.cos(giro) - p[..., 1] * math.sin(giro)
    y = p[..., 0] * math.sin(giro) + p[..., 1] * math.cos(giro)
    return np.stack([x * PX, -(y * math.sin(el) + p[..., 2] * math.cos(el)) * PX], -1)


def foto(arq, vistas):
    """vistas: lista de (direção, giro, desce, {peça: {folha: (dado, pontos)}}, corpo_v, corpo_f)"""
    lixo, cel = [], []
    mf = 5 * ESC
    for d, giro, desce, pecas, bv, bf in vistas:
        proj = projeta(bv, giro)
        fmin, fmax = proj[bf].min(1), proj[bf].max(1)
        def corta(j):
            i = (fmax[:, 0] > j[0]) & (fmin[:, 0] < j[2]) & (fmax[:, 1] > j[1]) & (fmin[:, 1] < j[3])
            return bf[i]
        for nome, folhas in pecas.items():
            js = []
            for folha, (dado, pts) in folhas.items():
                q = projeta(pts, giro)
                js.append([math.floor(q[:, 0].min() - 3), math.floor(q[:, 1].min() - 3), math.ceil(q[:, 0].max() + 4), math.ceil(q[:, 1].max() + 4)])
            tj = [min(x[0] for x in js) - mf, min(x[1] for x in js) - mf, max(x[2] for x in js) + mf, max(x[3] for x in js) + mf]
            tj = [int(x) for x in tj]
            for i, folha in enumerate(folhas):
                cel.append((nome, folha, d, giro, js[i], corta(js[i]), "corte", folhas))
            if not SEM_SOMBRA:
                cel.append((nome, "sombra", d, giro, tj, corta(tj), "branco", folhas))
                cel.append((nome, "nu", d, giro, tj, corta(tj), "branco", {}))
        for i in range(len(cel)):                  # espaço de cada célula: a janela e o corpo que passa dela
            if len(cel[i]) == 8:
                nome, folha, d0, g, j, f, tipo, fs = cel[i]
                e = list(j)
                if len(f):
                    q = proj[f.ravel()]
                    e = [min(j[0], math.floor(q[:, 0].min()) - 2), min(j[1], math.floor(q[:, 1].min()) - 2), max(j[2], math.ceil(q[:, 0].max()) + 2), max(j[3], math.ceil(q[:, 1].max()) + 2)]
                cel[i] = (nome, folha, d0, g, j, f, tipo, fs, e, bv)
    larg = 2048 if ESC < 3 else 3200
    x = y = h = 0
    pos = {}
    for i in sorted(range(len(cel)), key=lambda i: -(cel[i][8][3] - cel[i][8][1])):
        e = cel[i][8]
        a, b = e[2] - e[0], e[3] - e[1]
        if x + a > larg:
            x, y, h = 0, y + h, 0
        pos[i] = (x - e[0], y - e[1])
        x, h = x + a, max(h, b)
    alt = max(64, y + h)
    sc.render.resolution_x, sc.render.resolution_y = larg, alt
    cd.ortho_scale = max(larg, alt) / PX
    # profundidade: a menor em que nenhuma célula faz sombra na outra
    usados = []
    for i, ce in enumerate(cel):
        e = ce[8]
        cx, cy = (pos[i][0] + (e[0] + e[2]) / 2) / PX, -(pos[i][1] + (e[1] + e[3]) / 2) / PX
        rr = math.hypot(e[2] - e[0], e[3] - e[1]) / PX / 2 + .45
        p0 = DIR * cx + ACIMA * cy
        z = 0
        while True:
            p = p0 + FUNDO * z
            ruim = False
            if usados:
                U = np.array([a for a, _ in usados]) - p
                rs = np.array([b for _, b in usados]) + rr
                for s in SOIS:
                    if (np.linalg.norm(U - np.outer(U @ s, s), axis=1) < rs).any():
                        ruim = True
                        break
            if not ruim:
                break
            z += 1.
        usados.append((p, rr))
        prof = z
        o_pe = DIR * ((pos[i][0] - larg / 2) / PX) + ACIMA * ((alt / 2 - pos[i][1]) / PX) + FUNDO * prof
        cel[i] = ce + (o_pe,)
    cam.location = -FUNDO * 30
    cam.rotation_euler = (math.pi / 2 - el, 0, 0)
    dados = {}
    for nome, folha, d, giro, j, f, tipo, fs, e, bv, o_pe in cel:
        def poe(da, visivel=True):
            o = bpy.data.objects.new("c", da)
            o.rotation_euler, o.location = (0, 0, giro), o_pe
            o.visible_camera = visivel
            sc.collection.objects.link(o)
            lixo.append(o)
        if len(f):
            us, inv = np.unique(f, return_inverse=True)
            me = malha("corpo", bv[us], inv.reshape(-1, 3), MAT[tipo])
            dados[me.name] = me
            poe(me)
        for fo_, (da, pts) in fs.items():
            poe(da, fo_ == folha)
    fo.directory, fo.file_name = OUT, "_p_"
    bpy.ops.render.render()
    P = {}
    for k in PASSES:
        cand = [q for q in os.listdir(OUT) if q.startswith("_p_") and q.endswith(".exr") and q[3:].split(".")[0].rstrip("0123456789_") == k]
        im = bpy.data.images.load(os.path.join(OUT, cand[0]))
        im.colorspace_settings.name = "Non-Color"
        a = np.empty(larg * alt * 4, np.float32)
        im.pixels.foreach_get(a)
        P[k] = a.reshape(alt, larg, 4)[::-1]
        bpy.data.images.remove(im)
        os.remove(os.path.join(OUT, cand[0]))
    al = np.clip(P["img"][..., 3], 0, 1)
    D = ((P["dd"] + P["di"]) * P["dc"])[..., :3]
    B = ((P["gd"] + P["gi"]) * P["gc"])[..., :3]
    MM = np.linalg.pinv(np.stack([QUENTE, FRIA], 1))
    def parte(c):
        ab = np.clip(c @ MM.T, 0, None)
        return ab[..., 0], ab[..., 1]
    dq, df = parte(D)
    bq, bfr = parte(B)
    um = np.maximum(al, 1e-3)
    dif, bri = (dq + df) / um, (bq + bfr) / um
    fria = (df + bfr) / np.maximum(dq + df + bq + bfr, 1e-5)
    lum = D.sum(-1)
    sai = {}
    por = {(ce[0], ce[1], ce[2]): i for i, ce in enumerate(cel)}
    for (nome, folha, d), i in por.items():
        X, Y = pos[i]
        j = cel[i][4]
        s = np.s_[Y + j[1]:Y + j[3], X + j[0]:X + j[2]]
        if folha == "nu":
            continue
        if folha == "sombra":
            X2, Y2 = pos[por[(nome, "nu", d)]]
            s2 = np.s_[Y2 + j[1]:Y2 + j[3], X2 + j[0]:X2 + j[2]]
            nu = lum[s2]
            img = np.clip(1 - lum[s] / np.maximum(nu, .02), 0, 1) * np.clip(al[s2], 0, 1)
            img = (img * 255).astype(np.uint8)
        else:
            img = np.stack([np.sqrt(np.clip(dif[s] / 2, 0, 1)), np.sqrt(np.clip(bri[s] / 3, 0, 1)), fria[s], al[s]], -1)
            img[..., :3] *= (al[s] > .004)[..., None]
            img = (img * 255 + .5).astype(np.uint8)
        dz = int(round(vistas[0][2] * PX))            # sentado, o desenho desce na tela
        sai["%s|%s|%d" % (nome, folha, d)] = img
        sai["@%s|%s|%d" % (nome, folha, d)] = np.array([j[0], j[1] + dz])
    np.savez_compressed(arq + ".tmp.npz", **sai)
    os.replace(arq + ".tmp.npz", arq + ".npz")
    for o in lixo:
        bpy.data.objects.remove(o)
    for me in dados.values():
        bpy.data.meshes.remove(me)
    return larg, alt, len(cel)


FIXO = {}
def pecas_da_pose(jogo, k, nq, giro_corpo=0.):
    """peças vestidas no corpo da pose, com o corpo em números (sem o giro da direção)"""
    bv, bf = pontos(CORPO + base)
    pv, pf = pontos([body])
    if giro_corpo:
        c_, s_ = math.cos(-giro_corpo), math.sin(-giro_corpo)
        r = np.array([[c_, -s_, 0], [s_, c_, 0], [0, 0, 1]])
        bv, pv = bv @ r.T, pv @ r.T
    else:
        r = np.eye(3)
    H = np.array(arm.matrix_world @ arm.pose.bones["Head"].matrix) @ np.linalg.inv(CABM0)
    H[:3] = r @ H[:3]
    pele = cb.Pele(pv, pf, FOLGA)
    fase = 6.283 * k / nq
    v = VENTO.get(jogo, 0)
    mov = (.05 * math.sin(fase) * (1 + 3 * v), v * (1 + .25 * math.cos(2 * fase)), .06 * v * math.sin(2 * fase)) if jogo not in ("death", "damage") else (0, v, 0)
    out = {}
    for q in QUAIS:
        r_ = FORMAS[q](CAB, pele, H, mov)
        fs = {}
        for folha, blocos in r_.items():
            if folha == "malha":
                vv, ff, tom, luz = blocos
                fs["topo"] = (malha(q, vv, ff, MAT["liso"], tom, luz), vv)
            elif blocos:
                fs[folha] = (fios(q, blocos), np.concatenate([b["P"].reshape(-1, 3) for b in blocos]))
        out[q] = fs
    return out, bv, bf


def solta(p):
    for fs in p.values():
        for da, _ in fs.values():
            (bpy.data.meshes if isinstance(da, bpy.types.Mesh) else bpy.data.hair_curves).remove(da)


for item in (TUDO if SPEC == "tudo" else SPEC).split(","):
    jogo, resto = item.split("=")
    nome, nq = resto.split(":")
    nq = int(nq)
    for k in range(nq) if QUADROS is None else [q for q in QUADROS if q < nq]:
        arq = os.path.join(OUT, "%s_%02d" % (jogo, k))
        if os.path.exists(arq + ".npz"):
            continue
        t0 = time.time()
        soltar = []
        if jogo in ("sit", "ride"):
            vistas = []
            for d in range(8):
                senta(d, k, jogo)
                g = R.pivot.rotation_euler.z
                p, bv, bf = pecas_da_pose(jogo, k, nq, g)
                soltar.append(p)
                vistas.append((d, g, .13 if jogo == "ride" else .25, p, bv, bf))
        else:
            R.pivot.rotation_euler = (0, 0, 0)
            posa(jogo, nome, k, nq)
            p, bv, bf = pecas_da_pose(jogo, k, nq)
            soltar.append(p)
            vistas = [(d, GIROS[d], 0, p, bv, bf) for d in range(8)]
        t1 = time.time()
        r = foto(arq, vistas)
        for p in soltar:
            solta(p)
        print("FEITO %s_%02d modelo %.1fs foto %.1fs %s" % (jogo, k, t1 - t0, time.time() - t1, r), flush=True)
print("PRONTO")
