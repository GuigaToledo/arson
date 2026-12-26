# Montarias do nível 50 na câmera 2:1 do jogo: lhama (Arcanista), cavalo de ossos (Necromancer) e tigre dentes-de-sabre branco (Druida).
# O esqueleto de animação e o galope vêm dos bichos CC0 do Quaternius (Alpaca, Horse, Fox); corpo, pelo, ossos e arreios são feitos aqui.
# uso: blender -b --factory-startup --python montarias.py -- <pasta> <bicho> [quadros "dir:coluna,..." ou tudo] [escala] [amostras]
#      depois: python montarias.py <pasta> <pasta das folhas>
# linha = direção do jogo (E, SE, S, SW, W, NW, N, NE); coluna = parada, andar e galope (ver QUADROS).
# "<bicho>f" sai junto: só o que passa na frente de quem monta (cabeça e pescoço de frente, garupa de costas).
# Para entre dois quadros quando existe o arquivo <pasta>/pare; ao chamar de novo continua do quadro que falta.
import sys, os, math, random
QUADROS = {"lhama": [("Idle", 4), ("Walk", 8), ("Gallop", 8)], "cavalo": [("Idle", 4), ("Walk", 8), ("Gallop", 8)], "tigre": [("Idle", 4), ("Walk", 8), ("Gallop", 8), ("Attack", 6)]}
TAM = {"lhama": (264, 288), "cavalo": (320, 288), "tigre": (304, 232)}      # quadro no jogo
MIRA = {"lhama": 1.12, "cavalo": 1.05, "tigre": .72}                        # altura do meio do quadro (m)
PXM = 72.0                                                                  # pixels por metro no jogo
try:
    import bpy
except ImportError:
    from PIL import Image
    for n, (w, a) in TAM.items():
        cols = sum(x[1] for x in QUADROS[n])
        for suf in ("", "f"):
            if not os.path.exists(os.path.join(sys.argv[1], "%s_00_00.png" % n)) or (suf and n == "tigre"): continue
            todos = []; falta = 0
            for i in range(8):
                for j in range(cols):
                    p = os.path.join(sys.argv[1], "%s_%02d_%02d.png" % (n, i, j)); f = os.path.join(sys.argv[1], "%sf_%02d_%02d.png" % (n, i, j))
                    if not os.path.exists(p) or (suf and not os.path.exists(f)): falta += 1; continue
                    im = Image.open(p).convert("RGBA")
                    if suf: im.putalpha(Image.fromarray(__import__("numpy").minimum(__import__("numpy").asarray(im)[..., 3], __import__("numpy").asarray(Image.open(f).convert("RGBA").resize(im.size, Image.LANCZOS))[..., 3])))
                    todos.append(im)      # cada quadro inteiro na nitidez em que foi desenhado
            import json; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from encaixe import encaixa
            folha, r = encaixa(todos); folha.save(os.path.join(sys.argv[2], "montaria_%s%s.webp" % (n, suf)), quality=88, method=5); json.dump({"fator": round(todos[0].width / w, 4), "recortes": r}, open(os.path.join(sys.argv[2], "montaria_%s%s.json" % (n, suf)), "w"), separators=(",", ":")); print(n + suf, folha.size, "%.0f MB de video" % (folha.width * folha.height * 4e-6), "faltam %d" % falta if falta else "")
    sys.exit()
import numpy as np
from mathutils import Vector as V, Matrix, noise
from mathutils.bvhtree import BVHTree
AQUI = os.path.dirname(os.path.abspath(__file__)); arg = sys.argv[sys.argv.index("--") + 1:]
SAIDA = os.path.abspath(arg[0]); BICHO = arg[1]; SO = None if len(arg) < 3 or arg[2] == "tudo" else [tuple(int(x) for x in q.split(":")) for q in arg[2].split(",")]
ESCALA = float(arg[3]) if len(arg) > 3 else 1.5; AMOSTRAS = int(arg[4]) if len(arg) > 4 else 40; CRU = "cru" in arg
MODELOS = os.environ.get("MODELOS", "E:/Claude Jobs/modelos-cc0"); os.makedirs(SAIDA, exist_ok=True); sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(); sc = bpy.context.scene

# ------------------------------------------------------------ câmera, luz e render
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
W, H = TAM[BICHO]; EL = math.radians(30); cam.rotation_euler = (math.pi / 2 - EL, 0, 0); cam.location = (0, -8 * math.cos(EL), 8 * math.sin(EL) + MIRA[BICHO]); cam.data.ortho_scale = max(W, H) / PXM
def luz(en, cor, loc, tam=1.0, alvo=(0, 0, 1)):
    d = bpy.data.lights.new("l", "AREA"); d.energy = en; d.color = cor; d.size = tam; o = bpy.data.objects.new("l", d); sc.collection.objects.link(o); o.location = loc; o.rotation_euler = (V(alvo) - V(loc)).to_track_quat("-Z", "Y").to_euler(); return o
luz(430, (1, .95, .88), (-2.6, -3.4, 4.6), 1.4); luz(120, (.62, .74, 1), (3.4, -2.2, 2.2), 2.0); luz(330, (.66, .74, 1), (1.4, 3.6, 3.6), 1.4)
w = bpy.data.worlds.new("w"); sc.world = w
try: w.use_nodes = True
except Exception: pass
fundo = next(x for x in w.node_tree.nodes if x.type == "BACKGROUND"); fundo.inputs[0].default_value = (.34, .38, .46, 1); fundo.inputs[1].default_value = .55
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"
if not os.environ.get("NC"):      # placa de vídeo
    pf = bpy.context.preferences.addons["cycles"].preferences; pf.compute_device_type = "OPTIX"; pf.get_devices(); [setattr(d, "use", d.type == "OPTIX") for d in pf.devices]; sc.cycles.device = "GPU"
sc.cycles.use_denoising = True; sc.cycles.use_denoising = True; sc.render.film_transparent = True; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"; sc.render.resolution_x = round(W * ESCALA); sc.render.resolution_y = round(H * ESCALA); sc.render.resolution_percentage = 100; sc.cycles.max_bounces = 5; sc.render.threads_mode = "FIXED"; sc.render.threads = int(os.environ.get("FIOS", "6"))

# ------------------------------------------------------------ materiais
def saida(c): return next(o for o in c.outputs if o.type in ("RGBA", "VALUE"))
def principled(m): return next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
def mat(nome, cor, rug=.6, metal=0.0, brilho=None, forca=0.0, cor2=None, esc=9, relevo=.4, dist=.01, verniz=0.0, canto=.10, p0=.36, p1=.66, atrib=None, brilho_seda=0.0):
    m = bpy.data.materials.new(nome)
    try: m.use_nodes = True
    except Exception: pass
    t = m.node_tree; l = t.links; b = principled(m); b.inputs["Roughness"].default_value = rug; b.inputs["Metallic"].default_value = metal
    if "Coat Weight" in b.inputs: b.inputs["Coat Weight"].default_value = verniz
    if "Sheen Weight" in b.inputs: b.inputs["Sheen Weight"].default_value = brilho_seda
    if brilho: b.inputs["Emission Color"].default_value = (*brilho, 1); b.inputs["Emission Strength"].default_value = forca
    if atrib: a = t.nodes.new("ShaderNodeAttribute"); a.attribute_name = atrib; fonte = a.outputs["Color"]
    else:
        co = t.nodes.new("ShaderNodeTexCoord"); r = t.nodes.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = esc; r.inputs["Detail"].default_value = 7; l.new(co.outputs["Object"], r.inputs["Vector"])
        c = t.nodes.new("ShaderNodeValToRGB"); e = c.color_ramp.elements; e[0].position = p0; e[0].color = (*cor, 1); e[1].position = p1; e[1].color = (*(cor2 or cor), 1); l.new(r.outputs[0], c.inputs[0]); fonte = c.outputs[0]
        bp = t.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = relevo; bp.inputs["Distance"].default_value = dist; l.new(r.outputs[0], bp.inputs["Height"]); l.new(bp.outputs[0], b.inputs["Normal"])
    if canto:
        ao = t.nodes.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = canto; mx = t.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; en = [i for i in mx.inputs if i.type == "RGBA"]
        en[0].default_value = (cor[0] * .2, cor[1] * .18, cor[2] * .2, 1); l.new(ao.outputs["AO"], mx.inputs[0]); l.new(fonte, en[1]); fonte = next(o for o in mx.outputs if o.type == "RGBA")
    l.new(fonte, b.inputs["Base Color"]); return m
def pelo_mat(nome, rug=.42):
    m = bpy.data.materials.new(nome)
    try: m.use_nodes = True
    except Exception: pass
    t = m.node_tree; l = t.links; b = principled(m); a = t.nodes.new("ShaderNodeAttribute"); a.attribute_name = "cor"; l.new(a.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = rug + .2
    if "Specular IOR Level" in b.inputs: b.inputs["Specular IOR Level"].default_value = .25
    if "Sheen Weight" in b.inputs: b.inputs["Sheen Weight"].default_value = .25
    return m

# ------------------------------------------------------------ geometria
EIXO = bpy.data.objects.new("eixo", None); sc.collection.objects.link(EIXO); FEITOS = []
def malha(nome, vs, fs, m, liso=True, cores=None):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in vs], [], [tuple(int(i) for i in f) for f in fs]); me.materials.append(m); o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o); o.parent = EIXO; FEITOS.append(o)
    if liso: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if cores is not None: a = me.attributes.new("cor", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.c_[cores, np.ones(len(cores))].astype("f4").ravel())
    me.update(); return o
def limpa():
    for o in FEITOS:
        d = o.data; t = o.type; bpy.data.objects.remove(o)
        if t == "MESH": bpy.data.meshes.remove(d)
        elif t == "CURVES": bpy.data.hair_curves.remove(d)
    FEITOS.clear()
def tubo(pts, rs, m, S=10, rug=0.0, chato=1.0, vira=None):
    pts = [V(p) for p in pts]; n = len(pts); vs, fs = [], []; cima = V((0, 0, 1)); ant = None
    for i in range(n):
        t = (pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]); t = t.normalized() if t.length > 1e-7 else V((0, 1, 0))
        if ant is None: a = (V(vira) if vira else (V((1, 0, 0)) if abs(t.x) < .8 else V((0, 0, 1)))); ant = (a - t * a.dot(t)).normalized()
        ant = (ant - t * ant.dot(t)).normalized(); b = t.cross(ant); r = rs[i] if hasattr(rs, "__len__") else rs
        for k in range(S):
            a = 6.28319 * k / S; q = r * (1 + (rug * noise.noise(pts[i] * 14 + V((math.cos(a), math.sin(a), 0)) * 1.3) if rug else 0)); vs.append(pts[i] + ant * (math.cos(a) * q) + b * (math.sin(a) * q * chato))
    for i in range(n - 1):
        for k in range(S): fs.append((i * S + k, i * S + (k + 1) % S, (i + 1) * S + (k + 1) % S, (i + 1) * S + k))
    vs += [pts[0], pts[-1]]; a, b = len(vs) - 2, len(vs) - 1
    for k in range(S): fs += [(a, (k + 1) % S, k), (b, (n - 1) * S + k, (n - 1) * S + (k + 1) % S)]
    return malha("tubo", vs, fs, m)
def linha(a, b, n, arco=(0, 0, 0)): a, b, c = V(a), V(b), V(arco); return [a.lerp(b, i / (n - 1)) + c * math.sin(math.pi * i / (n - 1)) for i in range(n)]
def ponta(a, b, r, m, arco=(0, 0, 0), n=9, rug=.06, chato=.8): return tubo(linha(a, b, n, arco), [r * (1 - i / (n - 1)) ** .75 + .0008 for i in range(n)], m, 10, rug, chato)
_esf = None
def bola(c, r, m, rug=.1, esc=(1, 1, 1), eixo=None):
    """esfera amassada; eixo = matriz 3x3 que orienta o achatado"""
    global _esf
    if _esf is None:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1); o = bpy.context.object; _esf = ([v.co.copy() for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons]); bpy.data.objects.remove(o)
    c = V(c); vs = []
    for d in _esf[0]: k = r * (1 + rug * noise.noise(d * 2.4 + c * 9)); p = V((d.x * k * esc[0], d.y * k * esc[1], d.z * k * esc[2])); vs.append(c + (eixo @ p if eixo else p))
    return malha("bola", vs, _esf[1], m)
def curva(pts, n):
    p = [V(x) for x in pts]; p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]; out = []; m = len(p) - 3
    for i in range(n): q = i / (n - 1) * m; k = min(m - 1, int(q)); t = q - k; a, b, c, d = p[k:k + 4]; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out
def grade(F, nu, nv, m, fura=None, cor=None):
    vs = [F(i / (nu - 1), j / (nv - 1)) for i in range(nu) for j in range(nv)]
    fs = [(i * nv + j, i * nv + j + 1, (i + 1) * nv + j + 1, (i + 1) * nv + j) for i in range(nu - 1) for j in range(nv - 1) if fura is None or not fura(i / (nu - 1), j / (nv - 1))]
    return malha("grade", vs, fs, m, cores=None if cor is None else np.array([cor(i / (nu - 1), j / (nv - 1)) for i in range(nu) for j in range(nv)]))
def osso(a, b, r, m, n=12, gordo=.70): return tubo(linha(a, b, n), [r * (.55 + gordo * abs(i / (n - 1) * 2 - 1) ** 3) for i in range(n)], m, 10, .18)

# ------------------------------------------------------------ o bicho animado
ARQ = {"lhama": ("Alpaca_444228bb.glb", .46), "cavalo": ("Horse_d37dbc87.glb", .485), "tigre": ("Fox_e18e86df.glb", .56)}
bpy.ops.import_scene.gltf(filepath=os.path.join(MODELOS, ARQ[BICHO][0])); K = ARQ[BICHO][1]
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE"); corpo = next(o for o in bpy.data.objects if o.type == "MESH" and o.parent == arm)
for o in list(bpy.data.objects):
    if o.type == "MESH" and o != corpo and o.name.startswith("Ico"): bpy.data.objects.remove(o)
N = Matrix.Scale(K, 4) @ Matrix.Rotation(math.pi, 4, "Z"); Ni = N.inverted(); REST = {b.name: b.matrix_local.copy() for b in arm.data.bones}
JUNTA = {b.name: N @ (arm.matrix_world @ b.head_local) for b in arm.data.bones}
import bmesh
bm = bmesh.new(); bm.from_mesh(corpo.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(corpo.data); bm.free()
corpo.hide_render = True; corpo.data.polygons.foreach_set("use_smooth", [True] * len(corpo.data.polygons))
if hasattr(corpo.data, "normals_split_custom_set"): 
    try: corpo.data.normals_split_custom_set([(0, 0, 0)] * len(corpo.data.loops))
    except Exception: pass
sub = corpo.modifiers.new("s", "SUBSURF"); sub.levels = sub.render_levels = 1
def acao(nome):
    a = bpy.data.actions.get(nome) or bpy.data.actions["AnimalArmature|" + nome]; arm.animation_data_create(); arm.animation_data.action = a
    try:
        if a.slots and arm.animation_data.action_slot is None: arm.animation_data.action_slot = a.slots[0]
    except AttributeError: pass
    return a.frame_range
POSE = {}
def pose(col):
    """põe o esqueleto no quadro desta coluna; col < 0 = repouso"""
    if col < 0: arm.data.pose_position = "REST"; bpy.context.view_layer.update(); f = 0; nome = "Rest"
    else:
        arm.data.pose_position = "POSE"; i = col
        for nome, n in QUADROS[BICHO]:
            if i < n: break
            i -= n
        a, b = acao(nome); q = a + (b - a) * i / n; sc.frame_set(int(q), subframe=q - int(q)); f = i / n; bpy.context.view_layer.update()
    mw = arm.matrix_world
    for b in arm.pose.bones: POSE[b.name] = N @ (mw @ (b.matrix @ REST[b.name].inverted()) @ mw.inverted()) @ Ni
    return nome, f
def X(b, p): return POSE[b] @ V(p)
def malha_agora():
    dg = bpy.context.evaluated_depsgraph_get(); ev = corpo.evaluated_get(dg); me = ev.to_mesh(); n = len(me.vertices); co = np.empty(n * 3, "f4"); me.vertices.foreach_get("co", co); m = np.array(N @ ev.matrix_world); co = co.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]
    me.calc_loop_triangles(); t = np.empty(len(me.loop_triangles) * 3, "i4"); me.loop_triangles.foreach_get("vertices", t); mi = np.empty(len(me.loop_triangles), "i4"); me.loop_triangles.foreach_get("material_index", mi); ev.to_mesh_clear(); return co.astype("f8"), t.reshape(-1, 3), mi
def quadro_tri(co, t):
    """origem, tangente, bitangente e normal de cada triângulo"""
    a, b, c = co[t[:, 0]], co[t[:, 1]], co[t[:, 2]]; e = b - a; n = np.cross(e, c - a); e /= np.linalg.norm(e, axis=1)[:, None] + 1e-12; n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12; return a, e, np.cross(n, e), n
pose(-1); C0, T0, M0 = malha_agora(); MATS = [m.name.split(".")[0] for m in corpo.data.materials]
print("CAIXA", C0.min(0).round(2), C0.max(0).round(2), MATS)
BVH0 = BVHTree.FromPolygons([tuple(p) for p in C0], [tuple(int(i) for i in t) for t in T0])
GRUPO = {g.index: g.name for g in corpo.vertex_groups}; NOMES = [b.name for b in arm.data.bones]; IDX = {n: i for i, n in enumerate(NOMES)}
_V = np.array([tuple(N @ (corpo.matrix_world @ v.co)) for v in corpo.data.vertices]); _P = np.zeros((len(_V), len(NOMES)))
for i, v in enumerate(corpo.data.vertices):
    for g in v.groups:
        if GRUPO[g.group] in IDX: _P[i, IDX[GRUPO[g.group]]] = g.weight
_P /= _P.sum(1)[:, None] + 1e-9
from mathutils import kdtree
_KD = kdtree.KDTree(len(_V)); [_KD.insert(V(p), i) for i, p in enumerate(_V)]; _KD.balance()
def pesos(pts, k=8):
    out = np.zeros((len(pts), len(NOMES)))
    for i, p in enumerate(pts):
        for _, j, d in _KD.find_n(V(p), k): out[i] += _P[j] / (d + .02)
    return out / (out.sum(1)[:, None] + 1e-9)
def move(pts, P):
    """leva pontos do repouso para a pose de agora, com a mistura de ossos P (ou o nome de um osso só)"""
    pts = np.asarray(pts, "f8"); h = np.c_[pts, np.ones(len(pts))]
    if isinstance(P, str): return h @ np.array(POSE[P]).T[:, :3]
    M = np.array([np.array(POSE[n]) for n in NOMES]); return np.einsum("ij,jkl,il->ik", P, M, h)[:, :3]
FIXOS = []
def fixa(osso=None, k=8):
    """tudo o que foi feito desde a última chamada passa a acompanhar o bicho: um osso só (rígido) ou a mistura da pele"""
    for o in FEITOS:
        co = np.empty(len(o.data.vertices) * 3, "f4"); o.data.vertices.foreach_get("co", co); co = co.reshape(-1, 3).astype("f8"); FIXOS.append((o, co, osso or pesos(co, k)))
    FEITOS.clear()
def anda_fixos():
    for o, co, P in FIXOS: o.data.vertices.foreach_set("co", move(co, P).astype("f4").ravel()); o.data.update()
class Preso:
    """pontos presos à pele: acompanham o triângulo mais próximo"""
    def __init__(s, pts):
        pts = np.asarray([tuple(p) for p in pts], "f8"); s.t = np.array([BVH0.find_nearest(V(p))[2] for p in pts]); a, e, b, n = quadro_tri(C0, T0[s.t]); d = pts - a; s.l = np.stack([(d * e).sum(1), (d * b).sum(1), (d * n).sum(1)], 1)
    def agora(s, co): a, e, b, n = quadro_tri(co, T0[s.t]); return a + e * s.l[:, :1] + b * s.l[:, 1:2] + n * s.l[:, 2:]

class Pelo:
    """fios plantados na pele. densidade, comprimento, cor e penteado são funções da posição em repouso (arrays)"""
    def __init__(s, quantos, dens, comp, cor, pente, raio, m, semente=1, cachos=0.0, mecha=0.0, cai=0.0, tris=None):
        R = np.random.RandomState(semente); a, b, c = C0[T0[:, 0]], C0[T0[:, 1]], C0[T0[:, 2]]; ar = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2; meio = (a + b + c) / 3
        p = ar * np.clip(dens(meio, np.array(MATS)[M0]), 0, None); s.t = R.choice(len(T0), quantos, p=p / p.sum()); u, v = R.rand(quantos), R.rand(quantos); f = u + v > 1; u[f], v[f] = 1 - u[f], 1 - v[f]; s.u, s.v = u, v
        s.p0 = (a[s.t] * (1 - u - v)[:, None] + b[s.t] * u[:, None] + c[s.t] * v[:, None]); _, e, bt, n = quadro_tri(C0, T0[s.t]); s.n0 = n; s.comp = comp(s.p0) * (.75 + .5 * R.rand(quantos)); s.cor = np.clip(cor(s.p0, R), 0, 1); d = pente(s.p0, n); d = d / (np.linalg.norm(d, axis=1)[:, None] + 1e-9)
        s.d = np.stack([(d * e).sum(1), (d * bt).sum(1), (d * n).sum(1)], 1); s.r = raio; s.m = m; s.cachos = cachos; s.mecha = mecha; s.cai = cai; s.R = R.rand(quantos, 3); s.n = quantos
        if mecha:                                                  # cada fio segue o vizinho mais próximo de um conjunto de guias
            g = R.choice(quantos, max(8, quantos // 28), replace=False); from mathutils import kdtree; kd = kdtree.KDTree(len(g)); [kd.insert(V(s.p0[i]), k) for k, i in enumerate(g)]; kd.balance(); s.g = g[np.array([kd.find(V(x))[1] for x in s.p0])]
    def desenha(s, co, vento=(0, 0, 0), pts=5):
        a, e, b, n = quadro_tri(co, T0[s.t]); ta, tb, tc = (co[T0[s.t][:, i]] for i in range(3)); p = ta * (1 - s.u - s.v)[:, None] + tb * s.u[:, None] + tc * s.v[:, None]; d = e * s.d[:, :1] + b * s.d[:, 1:2] + n * s.d[:, 2:]; L = s.comp[:, None]; q = np.empty((s.n, pts, 3))
        for i in range(pts):
            k = i / (pts - 1); x = p + d * L * k + np.array([0, 0, -1]) * L * s.cai * k ** 2 + np.array(vento) * L * k ** 1.5
            if s.cachos: f = s.R[:, :1] * 6.28 + k * 7; x = x + (e * np.cos(f) + b * np.sin(f)) * L * s.cachos * k
            q[:, i] = x
        if s.mecha:
            for i in range(1, pts): k = i / (pts - 1); q[:, i] += (q[s.g, i] - q[:, i]) * s.mecha * k ** 1.3
        fios(q, s.r * (.7 + .6 * s.R[:, 1]), s.cor, s.m)
def fios(q, r, cor, m):
    """q: (n, pontos, 3); r: raio na raiz; cor: (n, 3)"""
    n, pts = q.shape[:2]; h = bpy.data.hair_curves.new("fios"); h.add_curves([pts] * n); h.materials.append(m); h.attributes["position"].data.foreach_set("vector", q.astype("f4").ravel())
    rr = h.attributes.get("radius") or h.attributes.new("radius", "FLOAT", "POINT"); k = np.linspace(1, .18, pts); rr.data.foreach_set("value", (np.asarray(r)[:, None] * k[None]).astype("f4").ravel()); c = h.attributes.new("cor", "FLOAT_COLOR", "CURVE"); c.data.foreach_set("color", np.c_[cor, np.ones(n)].astype("f4").ravel())
    o = bpy.data.objects.new("fios", h); sc.collection.objects.link(o); o.parent = EIXO; FEITOS.append(o); return o
def ruido3(p, esc, sem=0): return np.array([noise.noise(V(x) * esc + V((sem, sem * 2.3, -sem))) for x in p])
#BICHOS#
def topo(y, x=0.0):
    r = BVH0.ray_cast(V((x, y, 3)), V((0, 0, -1))); return r[0].z if r[0] else 0
def flanco(y, z):
    r = BVH0.ray_cast(V((2, y, z)), V((-1, 0, 0))); return r[0].x if r[0] else 0.0
def barriga(y):
    r = BVH0.ray_cast(V((0, y, -.5)), V((0, 0, 1))); return r[0].z if r[0] else 0
J = JUNTA
if BICHO == "cavalo":
    SELA = (.02, topo(.02) + .10, .26)
    OSSO = mat("osso", (.085, .050, .034), .55, cor2=(.52, .42, .29), esc=9, relevo=.8, dist=.010, canto=.07); OSSO_ESC = mat("osso_esc", (.030, .018, .016), .5, cor2=(.20, .13, .09), esc=8, relevo=.9, canto=.06)
    FERRO = mat("ferro", (.018, .015, .020), .38, .9, cor2=(.13, .11, .12), esc=14, relevo=.7, dist=.006); COURO = mat("couro", (.012, .005, .010), .45, cor2=(.075, .020, .032), esc=9, relevo=.8, verniz=.2)
    PANO = mat("pano", (.010, .006, .014), .85, cor2=(.050, .020, .060), esc=6, relevo=.5); FORRO = mat("forro", (.10, .002, .006), .7, cor2=(.26, .008, .016), esc=6, relevo=.4); CARNE = mat("carne", (.05, .002, .004), .3, cor2=(.30, .022, .022), esc=10, relevo=.8, verniz=.7)
    TREVA = mat("treva", (.003, .001, .004), 1, canto=0); ALMA = mat("alma", (.06, .01, .12), .5, brilho=(.34, .06, .85), forca=1.6, canto=0); CRINA = pelo_mat("crina", .3); PRATA = mat("prata", (.16, .15, .17), .3, 1.0, cor2=(.40, .38, .40), esc=20, relevo=.3)
    R = random.Random(5)
    # espinha: cada vértebra com o corpo, a espinha de cima e as asas dos lados
    esp = [V((0, y, topo(y) - .085)) for y in np.linspace(-.78, .52, 24)]
    pesc = curva([tuple(esp[-1]), tuple(J["Neck1"] + V((0, .06, .03))), tuple(J["Neck2"] + V((0, .05, .03))), tuple(J["Neck3"] + V((0, .02, .02))), tuple(J["Head"] + V((0, -.03, .05)))], 12)[1:]
    for i, p in enumerate(esp):
        h = .10 + .075 * math.exp(-((p.y - .42) / .16) ** 2) + .03 * math.exp(-((p.y + .60) / .16) ** 2); bola(p, .046, OSSO, .35, (.95, .72, .9)); 
        if not -.24 < p.y < .22: ponta(p, p + V((0, -.045, h)), .024, OSSO, n=7, chato=.45)
        [ponta(p, p + V((s * .085, -.01, .010)), .018, OSSO, n=6, chato=.5) for s in (-1, 1)]
    for i, p in enumerate(pesc):
        d = (pesc[min(10, i + 1)] - pesc[max(0, i - 1)]).normalized(); n_ = V((0, -d.z, d.y)); k = 1 - .025 * i; bola(p, .060 * k, OSSO, .4, (.85, 1.05, .8)); ponta(p - d * .02, p + n_ * .085 * k - d * .05, .026 * k, OSSO, n=7, chato=.5); ponta(p, p - n_ * .080 * k - d * .03, .024 * k, OSSO, n=6); [ponta(p, p + V((s * .085 * k, 0, 0)) - d * .05 - n_ * .02, .026 * k, OSSO, n=7, chato=.5) for s in (-1, 1)]
    # costelas: do espinhaço até o esterno, seguindo a barriga do cavalo
    for i in range(13):
        y = -.34 + .066 * i; zt = topo(y) - .09; zb = barriga(y) + .035; g = max(.10, flanco(y, (zt + zb) / 2) - .02) * (.86 + .14 * math.sin(math.pi * i / 12)); fim = 1 if i > 4 else .70 + .06 * i
        for s in (-1, 1):
            pts = [V((s * g * math.sin(math.pi * .94 * u) ** .72, y - .085 * math.sin(math.pi * u * .9) - .03 * u, zt + (zb - zt) * (1 - math.cos(math.pi * .94 * u)) / 2)) for u in np.linspace(.03, fim, 20)]
            if i in (3, 9) and s > 0: pts = pts[:13]                # quebradas
            tubo(pts, [.0215 * (1 - .40 * j / len(pts)) for j in range(len(pts))], OSSO, 8, .16, .62)
    tubo(curva([(0, -.06, barriga(-.06) + .03), (0, .18, barriga(.18) + .02), (0, .42, barriga(.42) + .05), (0, .60, barriga(.55) + .16)], 14), [.030 + .008 * (j % 3 == 0) for j in range(14)], OSSO, 9, .3, .7)
    # o que sobrou lá dentro: tiras de carne e o brilho das almas
    for i in range(16):
        y = R.uniform(-.34, .44); s = R.choice((-1, 1)); a = V((s * R.uniform(.02, .10), y, topo(y) - .10)); g = flanco(y, 1.1) * R.uniform(.55, .9); pts = linha(a, (s * g, y - .08, R.uniform(.88, 1.10)), 9, (s * .05, 0, 0)); tubo(pts, [.020 * (1 - j / 9) + .003 for j in range(9)], CARNE, 7, .5, .5)
    bola((0, .34, 1.12), .095, CARNE, .6, (.8, 1.1, 1.1)); [bola((R.uniform(-.05, .05), y, 1.13 + R.uniform(-.05, .05)), .050, ALMA, .8, (.8, 1.5, .8)) for y in (-.22, -.02, .16)]
    fixa()
    # bacia e escápulas
    for s in (-1, 1):
        n_ = "L" if s < 0 else "R"; q = J["BackLeg." + n_]; tubo(curva([(s * .05, -.52, topo(-.52) - .06), (s * .15, -.50, 1.42), (q.x * .92, q.y, q.z - .02), (s * .10, -.86, 1.34)], 14), [.050, .058, .060, .052, .046, .046, .052, .060, .064, .058, .048, .042, .044, .040], OSSO, 10, .35, .5); fixa("Back")
        q = J["FrontUpperLeg." + n_]; esc = [(s * .085, .34, topo(.36) - .05), (s * .15, .44, 1.32), (q.x * .92, q.y + .02, q.z - .02)]; grade(lambda u, v, e=esc, s=s: curva(e, 9)[min(8, int(u * 8))] + V((s * .012 * math.cos(math.pi * (v - .5)), (v - .5) * (.20 - .15 * u), (v - .5) * .05)), 9, 9, OSSO); tubo(curva(esc, 12), .017, OSSO, 8, .2); fixa("FrontShoulder." + n_)
    # patas: dois ossos longos, canela dupla, boleto e casco de ferro
    for s in (-1, 1):
        n_ = "L" if s < 0 else "R"; m_ = "FrontUpperLeg." + n_; j_ = "FrontLowerLeg." + n_; p_ = "FF." + n_
        a, b, c, d = J[m_], J[j_], J["IKFrontLeg." + n_] + V((0, .03, 0)), J[p_]; cot = a.lerp(b, .42) + V((0, -.055, 0)); osso(a, cot, .052, OSSO); osso(cot, b, .043, OSSO); ponta(cot, cot + V((0, -.085, .06)), .030, OSSO, n=7); bola(a, .062, OSSO, .4); fixa(m_)
        bola(b, .046, OSSO, .4, (1, 1, .9)); osso(b, c, .034, OSSO); tubo(linha(b + V((s * .018, -.03, -.02)), c + V((s * .010, -.022, .03)), 9), .010, OSSO, 7, .2); fixa(j_)
        bola(c, .038, OSSO, .4); osso(c, d + V((0, .02, .03)), .032, OSSO, 8); f = V((d.x, d.y + .045, 0)); grade(lambda u, v, f=f: f + V((math.cos(6.28319 * v) * (.066 - .024 * u), math.sin(6.28319 * v) * (.078 - .026 * u) - .035 * u, .10 * u)), 6, 20, FERRO); grade(lambda u, v, f=f: f + V((math.cos(6.28319 * v) * .042 * (1 - u), math.sin(6.28319 * v) * .052 * (1 - u) - .035, .10)), 3, 20, FERRO); [ponta(f + V((math.cos(t) * .050, math.sin(t) * .06 - .02, .075)), f + V((math.cos(t) * .098, math.sin(t) * .10 - .03, .125)), .013, FERRO, n=6) for t in (.3, 1.57, 2.84, 4.0, 5.4)]; fixa(p_)
        m_ = "BackUpperLeg." + n_; j_ = "BackLowerLeg." + n_; p_ = "FFB." + n_; q = J["BackLeg." + n_]; b, c, d, e = J[m_], J[j_], J["IKBackLeg." + n_] + V((0, .02, 0)), J[p_]
        osso(q, b, .060, OSSO); bola(q, .070, OSSO, .4); ponta(q, q + V((0, -.06, .09)), .036, OSSO, n=6); tubo(linha(q + V((0, .03, -.05)), b + V((0, .06, .05)), 9, (s * .02, .03, 0)), [.030 * (1 - j / 10) + .006 for j in range(9)], CARNE, 8, .5); fixa("BackLeg." + n_)
        bola(b, .055, OSSO, .4, (1, 1.2, 1)); osso(b, c, .042, OSSO); tubo(linha(b + V((s * .03, -.03, -.03)), c + V((s * .015, .02, .06)), 9), .011, OSSO, 7, .2); fixa(m_)
        bola(c, .044, OSSO, .4); ponta(c, c + V((0, -.085, .055)), .032, OSSO, n=7); osso(c, d, .036, OSSO); tubo(linha(c + V((s * .018, -.025, -.03)), d + V((s * .01, -.022, .03)), 9), .010, OSSO, 7, .2); fixa(j_)
        bola(d, .038, OSSO, .4); osso(d, e + V((0, .02, .03)), .032, OSSO, 8); f = V((e.x, e.y + .045, 0)); grade(lambda u, v, f=f: f + V((math.cos(6.28319 * v) * (.064 - .024 * u), math.sin(6.28319 * v) * (.076 - .026 * u) - .035 * u, .10 * u)), 6, 20, FERRO); grade(lambda u, v, f=f: f + V((math.cos(6.28319 * v) * .040 * (1 - u), math.sin(6.28319 * v) * .050 * (1 - u) - .035, .10)), 3, 20, FERRO); [ponta(f + V((math.cos(t) * .050, math.sin(t) * .06 - .02, .075)), f + V((math.cos(t) * .098, math.sin(t) * .10 - .03, .125)), .013, FERRO, n=6) for t in (.3, 1.57, 2.84, 4.0, 5.4)]; fixa(p_)
    # crânio: testa larga, órbita funda, focinho comprido com a abertura do nariz, dentes à mostra
    nuca = J["Head"] + V((0, -.035, .075)); bico = V((0, 1.655, 1.725)); ex = (bico - nuca); comp = ex.length; ex.normalize(); cima = V((0, -ex.z, ex.y))
    if cima.z < 0: cima = -cima
    def cr(x, u, z): return nuca + V((x, 0, 0)) + ex * (u * comp) + cima * z
    larg = lambda u: float(np.interp(u, (0, .08, .20, .32, .45, .62, .78, .90, 1), (.030, .074, .088, .096, .068, .050, .040, .044, .020))); alt = lambda u: float(np.interp(u, (0, .08, .20, .32, .45, .62, .78, .90, 1), (.030, .066, .080, .084, .076, .062, .042, .030, .014))); bai = lambda u: float(np.interp(u, (0, .10, .30, .50, .70, .90, 1), (.020, .040, .034, .040, .040, .030, .012)))
    def cranio(u, v):
        a = 6.28319 * v; c, s_ = math.cos(a), math.sin(a); x = math.copysign(abs(c) ** .85, c) * larg(u); z = s_ * (alt(u) if s_ > 0 else bai(u)); orb = math.exp(-((u - .30) / .075) ** 2 - ((z - .030) / .032) ** 2) * (abs(c) > .35); nar = math.exp(-((u - .86) / .085) ** 2 - ((abs(x) - .012) / .020) ** 2) * (s_ > 0); fossa = math.exp(-((u - .13) / .055) ** 2 - ((z - .03) / .03) ** 2)
        x -= math.copysign(1, x) * (.052 * orb + .022 * fossa); z -= .030 * nar; q = cr(x, u, z); return q + V((0, 0, .004 * noise.noise(q * 26)))
    grade(cranio, 46, 48, OSSO)
    for s in (-1, 1):
        bola(cr(s * .040, .30, .030), .030, TREVA, .05, (.6, 1.15, .95)); tubo([cr(s * (larg(.30) * .93), .30 + .078 * math.cos(t) / 1, .030 + .040 * math.sin(t)) for t in np.linspace(0, 6.28, 18)], .0085, OSSO, 6, .2); tubo(curva([cr(s * .070, .10, .000), cr(s * .096, .22, -.006), cr(s * .090, .36, .000), cr(s * .055, .52, .006)], 14), [.014 - .0004 * j for j in range(14)], OSSO, 7, .15, .6); bola(cr(s * .016, .875, .024), .017, TREVA, .05, (.7, 1.9, .8))
        for i in range(9): t = .46 + .30 * i / 8; ponta(cr(s * larg(t) * .74, t, -bai(t) * .7), cr(s * larg(t) * .74, t + .004, -bai(t) - .026), .0125, OSSO, n=5, chato=.8)
        for i in range(3): ponta(cr(s * (.007 + .011 * i), .965 - .022 * i, -.010), cr(s * (.008 + .012 * i), .995 - .022 * i, -.046), .0095, OSSO, n=5)
    # mandíbula: ramo largo atrás e a barra comprida até os incisivos, um pouco aberta
    for s in (-1, 1):
        grade(lambda u, v, s=s: cr(s * (.076 - .012 * u), .10 + .20 * v + .05 * u, -.010 - .145 * u * (1 - .35 * v)), 10, 10, OSSO); tubo(curva([cr(s * .072, .13, -.13), cr(s * .064, .34, -.128), cr(s * .044, .60, -.098), cr(s * .024, .90, -.082)], 16), [.026 - .0009 * j for j in range(16)], OSSO, 9, .18, .7)
        for i in range(7): t = .46 + .26 * i / 6; ponta(cr(s * larg(t) * .70, t, -.104 + .02 * (t - .4)), cr(s * larg(t) * .70, t, -.066 + .01 * (t - .4)), .011, OSSO, n=5)
        for i in range(3): ponta(cr(s * (.006 + .010 * i), .90 - .018 * i, -.080), cr(s * (.007 + .012 * i), .94 - .018 * i, -.050), .009, OSSO, n=5)
        ponta(cr(s * .045, .04, .050), cr(s * .105, -.24, .200), .026, OSSO_ESC, (s * .055, -.02, .035), 13, .12, .85)      # chifres para trás
    # testeira de ferro com espigão, freio e correntes
    grade(lambda u, v: cr((v - .5) * 2 * larg(.08 + .60 * u) * (.80 - .32 * u), .08 + .60 * u, alt(.08 + .60 * u) * (1.0 - .42 * abs(v - .5) ** 1.6 * 2) + .012), 16, 13, FERRO); ponta(cr(0, .22, .085), cr(0, .34, .215), .022, FERRO, n=8); [ponta(cr(0, t, alt(t) + .008), cr(0, t + .05, alt(t) + .055), .012, FERRO, n=6) for t in (.40, .52)]; [bola(cr(x * larg(t) * .62, t, alt(t) * .72 + .014), .009, PRATA, 0) for t in (.14, .30, .46, .60) for x in (-1, 1)]
    for t, k in ((.56, 1.0), (.10, 1.05)): tubo([cr(math.cos(a) * (larg(t) + .012) * k, t, math.sin(a) * (alt(t) + .012 if math.sin(a) > 0 else (.125 if t < .3 else .108))) for a in np.linspace(0, 6.28319, 30)], .010, COURO, 7, 0, .6)
    [tubo([cr(s * (larg(t) + .010), t, -.012 + .03 * (t - .1)) for t in np.linspace(.10, .56, 12)], .009, COURO, 7, 0, .6) for s in (-1, 1)]; [tubo([cr(s * .060, .56, -.045) + V((0, .024 * math.cos(a), .024 * math.sin(a))) for a in np.linspace(0, 6.28319, 16)], .006, PRATA, 6) for s in (-1, 1)]
    fixa("Head")
    # sela, peitoral e o caparazão rasgado
    ys = .02; zt = topo(ys)
    def lombo(y, a, folga):                                         # a: ângulo a partir do espinhaço; volta na altura do corpo
        r = BVH0.ray_cast(V((0, y, 1.18)) + V((math.sin(a), 0, math.cos(a))) * 1.2, V((-math.sin(a), 0, -math.cos(a)))); q = r[0] or V((0, y, 1.2)); return q + V((math.sin(a), 0, math.cos(a))) * folga
    def sela_(u, v):
        y = ys - .235 + .47 * u; a = (v - .5) * 2 * 1.02; borda = .055 * sm(.72, 1, u) + .085 * sm(.25, 0, u); return lombo(y, a, .050 + borda * math.cos(a * 1.3) ** 2 * (abs(a) < 1.2) + .016 * math.cos((v - .5) * 9) * (1 - abs(2 * u - 1)))
    grade(sela_, 24, 30, COURO); [tubo([sela_(u, v) for v in np.linspace(0, 1, 30)], .015, PRATA, 7) for u in (0, 1)]; [tubo([sela_(u, v) for u in np.linspace(0, 1, 20)], .012, FERRO, 7) for v in (0, 1)]
    bola(sela_(1, .5) + V((0, .02, .055)), .048, OSSO, .15, (.85, .95, 1.1)); [bola(sela_(1, .5) + V((s * .020, .055, .060)), .013, TREVA, 0) for s in (-1, 1)]; [ponta(sela_(1, .5) + V((s * .03, .02, .085)), sela_(1, .5) + V((s * .085, .0, .165)), .015, OSSO_ESC, (s * .02, 0, 0)) for s in (-1, 1)]; [ponta(sela_(0, .5 + k * .16), sela_(0, .5 + k * .19) + V((k * .03, -.05, .115 - .02 * abs(k))), .021, OSSO_ESC, (0, -.02, 0)) for k in (-2, -1, 0, 1, 2)]
    for s in (-1, 1):
        q = lombo(.05, s * 1.10, .06); tubo(linha(q, (q.x + s * .035, .07, .90), 8), .011, COURO, 6, 0, .5); tubo([V((q.x + s * .035 + .05 * math.cos(a), .07, .83 + .068 * math.sin(a))) for a in np.linspace(-.25, math.pi + .25, 16)] , .011, FERRO, 7)
    tubo([lombo(.10, a, .018) for a in np.linspace(1.0, 2 * math.pi - 1.0, 34)], .017, COURO, 7, 0, .5)
    for z, r in ((1.30, .017), (1.13, .015)): tubo([V((flanco(.62 - .30 * abs(t) ** 1.7, z - .02 * abs(t)) * t * 1.0 + .02 * t, .74 - .42 * abs(t) ** 2.2 - .05 * (z < 1.2), z + .05 * abs(t))) for t in np.linspace(-1, 1, 30)], r, COURO, 7, 0, .5)
    [ponta(V((x, .735 - .30 * abs(x), 1.22)), V((x * 1.25, .86 - .30 * abs(x), 1.20)), .020, FERRO, n=7) for x in (-.16, -.08, 0, .08, .16)]; bola((0, .745, 1.215), .045, OSSO, .1, (.9, .7, 1.1)); [bola((s * .017, .780, 1.225), .011, TREVA, 0) for s in (-1, 1)]
    fixa(None, 14)
    # caparazão: pano preto com forro de sangue, comprido na garupa, a barra em farrapos
    NU, NV = 46, 60
    def barra(v): return .46 + .13 * noise.noise(V((v * 9, 3, 1))) + .20 * max(0, noise.noise(V((v * 24, 7, 1)))) + .10 * noise.noise(V((v * 60, 2, 5)))
    CAP = np.array([[tuple((lambda y, a, cai: lombo(y, a, .030) if cai <= 0 else lombo(y, math.copysign(1.35, a), .034) + V((math.copysign(.05, a) * cai, 0, -cai)))(-.80 + .62 * i / (NU - 1), (j / (NV - 1) * 2 - 1) * 1.35 if abs(j / (NV - 1) * 2 - 1) <= 1 else 0, 0)) for j in range(NV)] for i in range(NU)])
    SAIA = 14
    def capara(nome, f):
        ond = {"Idle": .25, "Walk": .6, "Gallop": 1.3}[nome]; fa = f * 6.28319; base = move(CAP.reshape(-1, 3), CAPP).reshape(NU, NV, 3)
        grade(lambda u, v: V(base[round(u * (NU - 1)), round(v * (NV - 1))]), NU, NV, PANO)
        for lado, col in ((-1, 0), (1, NV - 1)):
            def saia(u, v, lado=lado, col=col):
                p = V(base[round(v * (NU - 1)), col]); L = barra(v + (lado > 0) * 3) * (1.0 - .25 * v); k = u * L; o_ = math.sin(v * 17 + fa + lado) * .5 + math.sin(v * 9 - 2 * fa) * .5; return p + V((lado * (.055 * u ** .7 + .030 * o_ * u * (.5 + ond)), -.16 * ond * u ** 1.4 * (.5 + .5 * u) - .02 * u, -k * (1 - .10 * ond * u)))
            fu = lambda u, v, lado=lado: u > .55 and noise.noise(V((v * 26 + lado * 5, u * 5, 2))) > .34
            grade(saia, SAIA, NU, PANO, fu); grade(lambda u, v, s_=saia, lado=lado: s_(u, v) - V((lado * .012, 0, 0)), SAIA, NU, FORRO, fu)
            tubo([saia(.10, v) + V((lado * .008, 0, 0)) for v in np.linspace(0, 1, 40)], .009, PRATA, 6)
        def tras(u, v): j = round(v * (NV - 1)); p = V(base[0, j]); L = barra(v + 7) * 1.05; o_ = math.sin(v * 15 + fa); return p + V(((v - .5) * .10 * u, -.07 * u - .22 * ond * u ** 1.3 + .03 * o_ * u, -L * u * (1 - .28 * min(1, ond) * u)))
        ft = lambda u, v: u > .5 and noise.noise(V((v * 30, u * 5, 9))) > .32
        grade(tras, SAIA, NV, PANO, ft); grade(lambda u, v: tras(u, v) + V((0, .012, 0)), SAIA, NV, FORRO, ft)
    CAPP = pesos(CAP.reshape(-1, 3), 14)
    # crina e rabo: fumaça negra em fios, a ponta roxa
    CR = np.array([tuple(p) for p in curva([tuple(esp[-2] + V((0, 0, .10)))] + [tuple(p + V((0, -(pesc[min(10, i + 1)] - pesc[max(0, i - 1)]).normalized().z, (pesc[min(10, i + 1)] - pesc[max(0, i - 1)]).normalized().y)) * .07) for i, p in enumerate(pesc)] + [tuple(cr(0, .10, .085))], 60)]); CRP = pesos(CR, 6)
    def capim(raiz, dire, comp, n, esp_, fa, sem, larg_, ond, raio=.0042, pts=9):
        RR = np.random.RandomState(sem); i = RR.randint(0, len(raiz), n); p = raiz[i] + RR.normal(0, 1, (n, 3)) * larg_; d = dire[i] + RR.normal(0, esp_, (n, 3)); L = comp * (.55 + .6 * RR.rand(n)); m_ = (i // 5) * 1.7 + 6.28 * RR.rand(n) * .12; q = np.empty((n, pts, 3))
        for k in range(pts): t = k / (pts - 1); q[:, k] = p + d * (L * t)[:, None] + np.c_[np.sin(m_ + t * 5 - fa) * .10, np.cos(m_ * 1.3 + t * 4 - fa) * .05, np.sin(m_ * .7 + t * 6 - fa) * .07 - .18 * t * (1 - ond)] * (L * t * 1.5)[:, None]
        c = np.where(RR.rand(n)[:, None] < .16, np.array([[.16, .03, .34]]), np.array([[.012, .006, .018]])); fios(q, raio * (.6 + .8 * RR.rand(n)), c, CRINA)
    def monta(nome, f):
        ond = {"Idle": .15, "Walk": .4, "Gallop": 1.0}[nome]; fa = f * 6.28319; capara(nome, f); r = move(CR, CRP); t = np.gradient(r, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; n_ = np.c_[np.zeros(60), -t[:, 2], t[:, 1]]
        lado = np.where(np.arange(60) % 2 == 0, 1, -1)[:, None] * np.array([[.45, 0, 0]]); capim(r, n_ * .55 + lado * (1 - .6 * ond) + np.array([[0, -.55 - .6 * ond, .10 + .15 * ond]]), .34, 3400, .13, fa, 3, .010, ond)
        rb = move(np.array([tuple(esp[0] + V((0, -.05, 0)))] * 6), "Tail1"); ra = np.array([tuple(X(n, J[n])) for n in ("Tail1", "Tail2", "Tail3", "Tail4", "Tail5", "Tail6", "Tail7")]); osr = curva([tuple(p) for p in ra[:5]], 12); [bola(p, .030 - .0016 * i, OSSO, .4) for i, p in enumerate(osr)]
        cr_ = np.array([tuple(p) for p in curva([tuple(p) for p in ra], 40)]); tt = np.gradient(cr_, axis=0); tt /= np.linalg.norm(tt, axis=1)[:, None]; capim(cr_[4:30], tt[4:30] * 1.0 + np.array([[0, -.12, -.10]]), .52, 3000, .16, fa, 7, .012, ond, .0045)
elif BICHO == "lhama":
    SELA = (.02, topo(.02) + .16, .24)
    LA = pelo_mat("la", .5); PELE = mat("pele", (.34, .27, .20), .8, cor2=(.52, .43, .33), esc=8, canto=.08); FOC = mat("foc", (.05, .032, .028), .45, cor2=(.12, .075, .06), esc=14, relevo=.3); CASCO = mat("casco", (.035, .026, .022), .5, cor2=(.09, .07, .06), esc=12)
    OLHO = mat("olho", (.010, .005, .004), .05, verniz=1.0, canto=0); OURO = mat("ouro", (.42, .22, .04), .28, 1.0, cor2=(.85, .55, .16), esc=18, relevo=.35); COURO = mat("couro", (.10, .035, .014), .5, cor2=(.24, .095, .038), esc=9, relevo=.6, verniz=.2)
    MANTA = mat("manta", (1, 1, 1), .9, atrib="cor", canto=.06, brilho_seda=.4); GEMA = [mat("rubi", (.55, .010, .010), .1, verniz=1.0, brilho=(1, .10, .03), forca=.5, canto=0), mat("safira", (.02, .06, .50), .1, verniz=1.0, brilho=(.1, .3, 1), forca=.5, canto=0)]; FIOLA = pelo_mat("fiola", .6)
    AZUL, VERM, LARAN, CREME, VIOL = (.018, .035, .16), (.42, .016, .014), (.72, .20, .018), (.74, .62, .42), (.13, .020, .20)
    # corpo por baixo da lã
    CARA0 = J["Head"]; fx = lambda p: (p[:, 1] - CARA0.y)
    for s in (-1, 1):
        o_ = BVH0.ray_cast(V((s * .6, CARA0.y + .115, CARA0.z + .115)), V((-s, 0, 0)))[0] or V((s * .08, CARA0.y + .115, CARA0.z + .115)); bola(o_ - V((s * .012, 0, 0)), .034, OLHO, 0, (.8, 1.1, 1)); [ponta(o_ + V((s * .004, .004 + .010 * k, .024 - .003 * k * k * .5)), o_ + V((s * .040, .010 + .022 * k, .040 - .004 * k * k)), .0035, OLHO, n=5) for k in (-1, 0, 1, 2)]
        bola((s * .018, C0[:, 1].max() - .012, float(C0[C0[:, 1].argmax(), 2]) + .012), .010, OLHO, 0, (.7, 1, .7))
    # cabeçada: tiras de couro com moedas e a pedra na testa
    def volta(y0, z0, incl, folga, n=30):
        out = []
        for a in np.linspace(0, 6.28319, n):
            d = V((math.sin(a), math.cos(a) * math.sin(incl), math.cos(a) * math.cos(incl))); r = BVH0.ray_cast(V((0, y0, z0)) + d * .6, -d); out.append((r[0] or V((0, y0, z0)) + d * .06) + d * folga)
        return out
    tubo(volta(CARA0.y + .175, CARA0.z + .065, 0, .010), .010, COURO, 7, 0, .6); tubo(volta(CARA0.y + .045, CARA0.z + .115, -.45, .012), .011, COURO, 7, 0, .6)
    t_ = BVH0.ray_cast(V((0, CARA0.y + .10, 4)), V((0, 0, -1)))[0]; bola(t_ + V((0, .012, .010)), .022, GEMA[0], 0, (1, .8, .8)); tubo([t_ + V((.026 * math.cos(a), .012 + .020 * math.sin(a), .010)) for a in np.linspace(0, 6.28319, 18)], .006, OURO, 6)
    fixa("Head")
    # colar de sinos e franjas no alto do pescoço e outro no peito
    nk = [J["Neck1"], J["Neck2"], J["Neck3"]] if "Neck3" in J else [J["Neck1"], J["Neck2"], J["Head"]]; eixo_ = (nk[2] - nk[0]).normalized()
    def colar(t, folga, n=34):
        c_ = nk[0].lerp(nk[2], t); u_ = V((1, 0, 0)); v_ = eixo_.cross(u_).normalized(); out = []
        for a in np.linspace(0, 6.28319, n): d = u_ * math.sin(a) + v_ * math.cos(a); r = BVH0.ray_cast(c_ + d * .7, -d); out.append((r[0] or c_ + d * .12) + d * folga)
        return out, c_
    for t, cor_, g_ in ((.16, VERM, .032), (.80, AZUL, .022)):
        aro, c_ = colar(t, .058); tubo(aro, g_, COURO, 8, 0, .55); [bola(p + (p - c_).normalized() * .020, .016 if i % 4 else .026, OURO if i % 4 else GEMA[(i // 4) % 2], 0) for i, p in enumerate(aro[:-1]) if i % 2 == 0]
        for i, p in enumerate(aro[:-1]):
            d = (p - c_).normalized()
            if t < .5 and d.y > -.2: tubo([p + d * .02, p + d * .032 + V((0, 0, -.05)), p + d * .030 + V((0, 0, -.085))], [.004, .014, .020], OURO, 8)
    fixa(None, 12)
    # manta tecida com losangos, sobre o lombo, e a sela baixa por cima
    def lombo(y, a, folga):
        d = V((math.sin(a), 0, math.cos(a))); r = BVH0.ray_cast(V((0, y, topo(y) - .30)) + d * 1.2, -d); return (r[0] or V((0, y, 1.1))) + d * folga
    YA, YB, AM = -.50, .36, 1.42
    def manta(u, v): a = (v - .5) * 2 * AM; y = YA + (YB - YA) * u; return lombo(y, a, .070)
    def desenho(u, v):
        x = abs(v - .5) * 2; b = min(u, 1 - u)
        if b < .045 or x > .955: return LARAN
        if b < .085 or x > .915: return AZUL
        if b < .11 or x > .89: return CREME
        k = x * 5.2; f_ = k - math.floor(k); los = abs(((u * 6) % 1) - .5) + abs(f_ - .5)
        if int(k) % 2 == 0: return VERM if los > .56 else (CREME if los > .44 else (AZUL if los > .20 else LARAN))
        return VIOL if los > .50 else (LARAN if los > .40 else (AZUL if los > .16 else CREME))
    MU, MV = 90, 170; grade(manta, MU, MV, MANTA, cor=desenho); grade(lambda u, v: manta(u, v) - V((0, 0, .008)), 20, 40, COURO)
    [tubo([manta(u, v) for v in np.linspace(0, 1, 50)], .012, OURO, 6) for u in (0, 1)]; [tubo([manta(u, v) for u in np.linspace(0, 1, 40)], .011, OURO, 6) for v in (0, 1)]
    def sela_(u, v):
        y = -.215 + .44 * u; a = (v - .5) * 2 * .82; borda = .060 * float(sm(.70, 1, u)) + .085 * float(sm(.28, 0, u)); return lombo(y, a, .100 + borda * math.cos(a * 1.4) ** 2 + .014 * math.cos((v - .5) * 9) * (1 - abs(2 * u - 1)))
    grade(sela_, 24, 30, COURO); [tubo([sela_(u, v) for v in np.linspace(0, 1, 30)], .015, OURO, 7) for u in (0, 1)]; [tubo([sela_(u, v) for u in np.linspace(0, 1, 20)], .011, OURO, 7) for v in (0, 1)]; bola(sela_(1, .5) + V((0, .01, .045)), .036, GEMA[1], 0, (1, 1, 1.15)); tubo([sela_(1, .5) + V((.034 * math.cos(a), .01 + .034 * math.sin(a), .020)) for a in np.linspace(0, 6.28319, 18)], .009, OURO, 6)
    for s in (-1, 1):                                              # estribos, alforje e um pergaminho enrolado
        q = lombo(.06, s * 1.0, .10); tubo(linha(q, (q.x + s * .03, .08, .80), 8), .010, COURO, 6, 0, .5); tubo([V((q.x + s * .03 + .045 * math.cos(a), .08, .74 + .060 * math.sin(a))) for a in np.linspace(-.25, math.pi + .25, 16)], .010, OURO, 7)
        q = lombo(-.36, s * 1.05, .115); grade(lambda u, v, q=q, s=s: q + V((s * (.050 * math.cos((v - .5) * 3.0) - .02) * math.sin(math.pi * min(1, .08 + u * .94)) ** .4, (v - .5) * .20, -.02 - .20 * u)), 14, 16, COURO); grade(lambda u, v, q=q, s=s: q + V((s * (.060 * math.cos((v - .5) * 3.0) - .016), (v - .5) * .205, .005 - .10 * u - .035 * math.cos((v - .5) * 3.1) * u)), 10, 16, COURO); bola(q + V((s * .048, 0, -.12)), .014, OURO, 0)
        rol = q + V((s * .02, 0, .045)); tubo(linha(rol + V((0, -.13, 0)), rol + V((0, .13, 0)), 9), .032, mat("perg", (.55, .42, .24), .8, cor2=(.78, .64, .42), esc=16), 12, .04); [tubo([rol + V((.034 * math.cos(a), y_, .034 * math.sin(a))) for a in np.linspace(0, 6.28319, 16)], .006, COURO, 6) for y_ in (-.07, .07)]
    fixa(None, 16)
    # franja da manta em fios e borlas
    FR = np.array([tuple(manta(u, v)) for v in (0, 1) for u in np.linspace(0, 1, 70)] + [tuple(manta(u, v)) for u in (0, 1) for v in np.linspace(.0, 1, 90)]); FRP = pesos(FR, 14)
    def franja(nome, f):
        RR = np.random.RandomState(2); b = move(FR, FRP); i = np.repeat(np.arange(len(FR)), 14); n = len(i); p = b[i] + RR.normal(0, .005, (n, 3)); L = .10 * (.8 + .4 * RR.rand(n)); ond = {"Idle": .1, "Walk": .3, "Gallop": .8}[nome]; q = np.empty((n, 5, 3)); lado = np.sign(p[:, :1])
        for k in range(5): t = k / 4; q[:, k] = p + np.c_[lado[:, 0] * .014 * t + .010 * np.sin(f * 6.28 + i * .7) * t, -ond * .06 * t ** 1.5 + .008 * np.sin(i * 1.3 + f * 6.28) * t, -t * np.ones(n)] * np.c_[np.ones(n), np.ones(n), L]
        g = (i // 5) % 4; cor_ = np.array([VERM, LARAN, CREME, AZUL])[g]; fios(q, np.full(n, .0035), cor_, FIOLA)
    # lã: comprida no corpo e no pescoço, curta na cara e nas canelas; creme com manchas de canela
    def zona(p): cara = sm(CARA0.y + .02, CARA0.y + .10, p[:, 1]) * sm(CARA0.z - .16, CARA0.z - .09, p[:, 2]); pata = 1 - sm(.42, .72, p[:, 2]); orelha = sm(CARA0.z + .20, CARA0.z + .25, p[:, 2]); return cara, pata, orelha
    def dens(m_, nomes): c, t, o = zona(m_); ok = ~np.isin(nomes, ("Hooves", "Eyes_Black", "Eyes_White")); return ok * (1 + 1.0 * c + .3 * t)
    def comp(p):
        c, t, o = zona(p); L = .115 + .030 * ruido3(p, 5)
        for tc, lg in ((.16, .055), (.80, .040)): q_ = nk[0].lerp(nk[2], tc); L = L * (1 - .80 * np.exp(-(((p - np.array(q_)) @ np.array(eixo_) - .012) / lg) ** 2) * (p[:, 1] > .16))
        peito = sm(.45, .75, p[:, 1]) * (1 - c); topete = np.exp(-((p[:, 1] - CARA0.y - .035) / .05) ** 2) * sm(CARA0.z + .13, CARA0.z + .19, p[:, 2]) * (np.abs(p[:, 0]) < .055); L = L + .045 * peito; L = L * (1 - .84 * np.maximum(c, o)) * (1 - .80 * t); saia = np.exp(-((p[:, 2] - .74) / .10) ** 2); return np.maximum(.012, L + .035 * saia * (1 - c) + .15 * topete)
    def cor(p, R):
        c, t, o = zona(p); m_ = sm(-.02, .20, ruido3(p, 2.6, 3) + .25 * np.exp(-((p[:, 1] + .55) / .35) ** 2)); base = np.array([.70, .60, .46]); can = np.array([.36, .175, .075]); esc_ = np.array([.13, .070, .040]); q = base * (1 - m_[:, None]) + can * m_[:, None]; foc = sm(CARA0.y + .13, CARA0.y + .20, p[:, 1]) * c; k = np.maximum(np.maximum(foc, .85 * o), .75 * (1 - sm(.10, .34, p[:, 2])))[:, None]; q = q * (1 - k) + esc_ * k; return q * (.80 + .38 * R.rand(len(p)))[:, None]
    def pente(p, n): c, t, o = zona(p); b = np.zeros_like(p); b[:, 2] = -.85; b[:, 1] = -.45; topete = np.exp(-((p[:, 1] - CARA0.y - .035) / .05) ** 2) * sm(CARA0.z + .13, CARA0.z + .19, p[:, 2]); b += np.c_[np.zeros(len(p)), 1.1 * topete, 1.4 * topete]; return n * (.85 - .35 * c)[:, None] + b * (.60 + .5 * t)[:, None]
    LA1 = Pelo(52000, dens, comp, cor, pente, .0030, LA, 1, cachos=.16, mecha=.62, cai=.22); LA2 = Pelo(16000, dens, lambda p: comp(p) * .55, lambda p, R: cor(p, R) * .72, pente, .0036, LA, 4, cachos=.10, mecha=.2, cai=.15)
    def monta(nome, f):
        co, t, _ = malha_agora(); mi = np.array(MATS)[M0]
        for grupo, m_ in ((("Hooves",), CASCO), (("Eyes_Black", "Eyes_White"), OLHO)): k = np.isin(mi, grupo); k.any() and malha("parte", co, t[k], m_)
        k = ~np.isin(mi, ("Hooves", "Eyes_Black", "Eyes_White")); malha("pele", co, t[k], PELE); v = {"Idle": (0, 0, 0), "Walk": (0, -.10, .0), "Gallop": (0, -.32, .05 * math.sin(f * 6.28))}[nome]; LA1.desenha(co, v, 6); LA2.desenha(co, v, 4); franja(nome, f)
elif BICHO == "tigre":
    # corpo próprio, modelado por volumes que se fundem (músculos, crânio, patas) em cima do esqueleto da raposa
    SELA = (0, 0, 0); R3 = np.array; PASSO = .0165; G0 = R3((-.42, -1.80, -.03)); NG = R3((52, 198, 92)); gx, gy, gz = (G0[i] + PASSO * np.arange(NG[i]) for i in range(3)); GP = np.stack(np.meshgrid(gx, gy, gz, indexing="ij"), -1).astype("f4")
    CAMPO = np.full(tuple(NG), 9., "f4"); BOCA = np.full(tuple(NG), 9., "f4")
    def funde(A, d, k): h = np.clip(.5 + .5 * (A - d) / k, 0, 1); return A * (1 - h) + d * h - k * h * (1 - h)
    def ovo(c, r, k=.05, gira=0.0, onde=0):
        global CAMPO, BOCA
        q = GP - R3(c, "f4"); r = R3(r, "f4")
        if gira: co_, se_ = math.cos(gira), math.sin(gira); q = np.stack([q[..., 0], q[..., 1] * co_ + q[..., 2] * se_, q[..., 2] * co_ - q[..., 1] * se_], -1)
        l0 = np.linalg.norm(q / r, axis=-1); l1 = np.linalg.norm(q / (r * r), axis=-1) + 1e-6; d = l0 * (l0 - 1) / l1
        if onde: BOCA = funde(BOCA, d, k)
        else: CAMPO = funde(CAMPO, d, k)
    def tora(a, b, ra, rb, k=.05, onde=0):
        global CAMPO, BOCA
        a, b = R3(a, "f4"), R3(b, "f4"); e = b - a; t = np.clip(((GP - a) @ e) / (e @ e), 0, 1); d = np.linalg.norm(GP - a - t[..., None] * e, axis=-1) - (ra + (rb - ra) * t)
        if onde: BOCA = funde(BOCA, d, k)
        else: CAMPO = funde(CAMPO, d, k)
    ovo((0, .44, .86), (.265, .36, .33), .06); ovo((0, .10, .87), (.255, .44, .285), .08); ovo((0, -.18, .89), (.225, .36, .245), .08); ovo((0, -.42, .93), (.225, .28, .25), .10); ovo((0, .46, 1.15), (.15, .24, .13), .10); ovo((0, .66, .92), (.18, .16, .22), .08)
    tora((0, .55, 1.0), (0, 1.02, 1.16), .245, .180, .09)
    for s in (-1, 1):
        ovo((s * .185, .50, .90), (.125, .20, .30), .05, -.15); ovo((s * .17, -.38, .88), (.130, .23, .27), .07, .2)
        tora((s * .175, .52, .84), (s * .185, .49, .60), .160, .128); tora((s * .185, .49, .60), (s * .185, .575, .17), .126, .092, .05); ovo((s * .185, .625, .080), (.108, .135, .082), .045)
        tora((s * .175, -.36, .90), (s * .19, -.27, .68), .185, .145); tora((s * .19, -.27, .70), (s * .19, -.64, .46), .142, .088, .07); tora((s * .19, -.655, .47), (s * .19, -.565, .14), .086, .076, .05); ovo((s * .19, -.50, .072), (.100, .135, .072), .045)
        for y0 in (.70, -.425): [ovo((s * .187 + dx, y0 + dy, .050), (.034, .056, .048), .012) for dx, dy in ((-.070, .008), (-.024, .034), (.024, .034), (.070, .008))]
        ovo((s * .080, 1.150, 1.155), (.092, .125, .105), .05); ovo((s * .050, 1.375, 1.138), (.060, .062, .056), .022); ovo((s * .066, 1.235, 1.300), (.050, .060, .034), .030); ovo((s * .118, 1.065, 1.350), (.058, .030, .056), .022)
    ovo((0, 1.13, 1.235), (.150, .180, .140), .05); ovo((0, 1.305, 1.165), (.096, .115, .078), .04); tora((0, 1.19, 1.300), (0, 1.405, 1.205), .050, .034, .035)
    tora((0, 1.13, 1.085), (0, 1.36, 1.052), .072, .036, .03, 1); ovo((0, 1.375, 1.056), (.040, .040, .028), .02, 0, 1)
    CAUDA = [(0, -.56, 1.08)] + [tuple(J["Tail%d" % i]) for i in range(3, 9)]; [tora(CAUDA[i], CAUDA[i + 1], .078 - .004 * i, .074 - .004 * i, .04) for i in range(6)]
    def casca(F):
        """superfície do campo F = 0 (surface nets): um vértice por cubo atravessado, uma face por aresta atravessada"""
        d = F < 0; cub = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]; n = tuple(x - 1 for x in F.shape); viz = [F[i:i + n[0], j:j + n[1], k:k + n[2]] for i, j, k in cub]; som = np.zeros((*n, 3), "f4"); q = np.zeros(n, "f4")
        for a in range(8):
            for b in range(a + 1, 8):
                if sum(abs(x - y) for x, y in zip(cub[a], cub[b])) != 1: continue
                A, B = viz[a], viz[b]; m = (A < 0) != (B < 0); t = np.where(m, A / np.where(m, A - B, 1), 0); som += np.where(m[..., None], R3(cub[a], "f4") + t[..., None] * (R3(cub[b], "f4") - R3(cub[a], "f4")), 0); q += m
        ha = q > 0; idx = np.full(n, -1); idx[ha] = np.arange(ha.sum()); v = G0 + PASSO * (np.argwhere(ha) + som[ha] / q[ha][:, None]); fs = []
        for e in range(3):
            u, w_ = [(1, 2), (2, 0), (0, 1)][e]; s0 = [slice(1, -1)] * 3; s0[e] = slice(0, -1); s1 = [slice(1, -1)] * 3; s1[e] = slice(1, None); A, B = d[tuple(s0)], d[tuple(s1)]
            for troca, m in ((False, A & ~B), (True, ~A & B)):
                p = np.argwhere(m) + R3([0 if i == e else 1 for i in range(3)]); eu, ew = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[w_]; c4 = [idx[tuple((p - x).T)] for x in (eu + ew, ew, 0 * eu, eu)]; f = np.stack(c4 if not troca else c4[::-1], 1); fs.append(f)
        f = np.concatenate(fs); return v, np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])
    va, ta = casca(CAMPO); vb, tb = casca(BOCA); PCA = pesos(va, 10)
    CH = np.zeros((len(vb), len(NOMES))); CH[:, IDX["Head"]] = 1; cab = sm(1.00, 1.12, va[:, 1])[:, None]; HD = np.zeros((1, len(NOMES))); HD[0, IDX["Head"]] = 1; PCA = PCA * (1 - cab) + HD * cab; PC = np.r_[PCA, CH]; C0 = np.r_[va, vb]; T0 = np.r_[ta, tb + len(va)]; NA = len(va)
    def cai(p):                                                    # a cauda desce da garupa e sobe na ponta
        t = np.clip((-p[:, 1] - .62) / 1.05, 0, 1); q = p.copy(); q[:, 2] -= .62 * np.sin(np.clip(t * 1.35, 0, 1) * math.pi / 2) ** 1.2 - .40 * np.clip(t - .62, 0, 1) ** 1.4 * 2; q[:, 1] += .16 * t; return q
    SEM_CAIR = C0.copy(); C0 = cai(C0); MATS = ["corpo"]; M0 = np.zeros(len(T0), "i4"); BVH0 = BVHTree.FromPolygons([tuple(p) for p in C0], [tuple(int(i) for i in t) for t in T0]); ABRE = 0.0
    NUCA, MAIOR = R3((0, 1.02, 1.13)), .27
    def cresce(p): p = np.asarray(p, "f8"); return NUCA + (p - NUCA) * (1 + MAIOR * sm(.96, 1.12, p[:, 1]))[:, None]
    def volta_(p):
        q = p.copy()
        for _ in range(12): q = NUCA + (p - NUCA) / (1 + MAIOR * sm(.96, 1.12, q[:, 1]))[:, None]
        return q
    def abre_boca(p, ang):                                         # gira a mandíbula na dobradiça
        q = p - DOBRA; c_, s_ = math.cos(ang), math.sin(ang); return np.c_[q[:, 0], q[:, 1] * c_ + q[:, 2] * s_, q[:, 2] * c_ - q[:, 1] * s_] + DOBRA
    def malha_agora(): p = C0.copy(); p[NA:] = abre_boca(p[NA:], ABRE); return move(p, PC), T0, M0
    # olhos, focinho, presas, bigodes, garras
    OLHO = mat("olho", (.05, .20, .36), .04, verniz=1.0, cor2=(.16, .42, .60), esc=60, canto=0); PUP = mat("pup", (.004, .004, .006), .05, verniz=1.0, canto=0); NARIZ = mat("nariz", (.20, .075, .070), .38, cor2=(.34, .14, .13), esc=30, verniz=.3); ESC = mat("esc", (.020, .012, .014), .5, canto=0); MARF = mat("marf", (.52, .43, .29), .3, cor2=(.86, .79, .64), esc=7, relevo=.25, verniz=.5, canto=.03); GENG = mat("geng", (.22, .045, .045), .35, cor2=(.38, .10, .09), esc=20, verniz=.4); GARRA = mat("garra", (.05, .04, .038), .3, cor2=(.20, .16, .13), esc=20, verniz=.5); BIG = mat("big", (.8, .8, .82), .4, canto=0)
    for s in (-1, 1):
        o_ = BVH0.ray_cast(V((s * .083, 1.60, 1.262)), V((0, -1, 0)))[0] or V((s * .083, 1.27, 1.262)); bola(o_ - V((0, .012, 0)), .029, OLHO, 0, (1.05, .9, .85)); bola(o_ + V((s * .002, .0095, 0)), .011, PUP, 0, (.75, .5, 1.25)); tubo([o_ + V((.030 * math.cos(a) * 1.05, .006 - .010 * abs(math.cos(a)), .022 * math.sin(a))) for a in np.linspace(0, 6.28319, 18)], .0065, ESC, 6)
        tubo(curva([(s * .044, 1.385, 1.125), (s * .050, 1.400, 1.03), (s * .049, 1.375, .92), (s * .046, 1.325, .835)], 16), [.0235 * (1 - i / 15) ** .62 + .001 for i in range(16)], MARF, 12, .04, 1.25); bola((s * .044, 1.383, 1.112), .028, GENG, .05)
        [tubo(curva([(s * .070, 1.40 - .02 * k, 1.140 + .012 * (k % 3)), (s * (.17 + .02 * k), 1.42 - .03 * k, 1.150 + .018 * (k % 3 - 1)), (s * (.25 + .012 * k), 1.36 - .05 * k, 1.115 + .045 * (k % 3 - 1))], 9), [.0024 * (1 - i / 9) + .0006 for i in range(9)], BIG, 5) for k in range(6)]
    bola((0, 1.437, 1.185), .030, NARIZ, .05, (1.15, .55, .75)); [bola((s * .015, 1.449, 1.180), .008, ESC, 0) for s in (-1, 1)]; tubo([(0, 1.442, 1.165), (0, 1.437, 1.125)], .004, ESC, 5); bola((0, 1.30, 1.100), .066, ESC, 0, (.95, 1.5, .34)); [ponta((s * x, 1.418, 1.112), (s * x, 1.418, 1.085), .007, MARF) for s in (-1, 1) for x in (.008, .023)]
    fixa("Head")
    bola((0, 1.30, 1.082), .045, GENG, .05, (.8, 1.7, .35)); [ponta((s * .030, 1.375, 1.070), (s * .032, 1.385, 1.125), .011, MARF) for s in (-1, 1)]; MAND = [(o, np.array([tuple(v.co) for v in o.data.vertices])) for o in FEITOS]; FEITOS.clear()
    for y0, oss in ((.70, "FF"), (-.425, "FFB")):
        for s in (-1, 1): [ponta((s * .187 + dx, y0 + dy + .046, .055), (s * .187 + dx, y0 + dy + .094, .012), .015, GARRA, (0, .006, .012)) for dx, dy in ((-.070, .008), (-.024, .034), (.024, .034), (.070, .008))]
    fixa(None, 6)
    # colar do Druida: raiz trançada, folhas e uma pedra verde
    DOBRA = cresce(R3([(0, 1.14, 1.10)]))[0]; FIXOS[:] = [(o, cresce(c_) if P_ is not None and isinstance(P_, str) and P_ == "Head" else c_, P_) for o, c_, P_ in FIXOS]; MAND = [(o, cresce(c_)) for o, c_ in MAND]
    RAIZ = mat("raiz", (.045, .022, .010), .8, cor2=(.16, .085, .035), esc=16, relevo=.8); FOLHA = mat("folha", (.020, .075, .012), .5, cor2=(.10, .24, .035), esc=12, canto=.03); PEDRA = mat("pedra", (.01, .30, .10), .08, verniz=1.0, brilho=(.15, 1, .35), forca=.35, canto=0)
    n0, n1 = V((0, .60, 1.02)), V((0, 1.0, 1.165)); ex = (n1 - n0).normalized(); cc = n0.lerp(n1, .42); u_, v_ = V((1, 0, 0)), ex.cross(V((1, 0, 0))).normalized()
    def aro(a, folga): d = u_ * math.sin(a) + v_ * math.cos(a); r = BVH0.ray_cast(cc + d * .6, -d); return (r[0] or cc + d * .2) + d * folga, d
    for f0 in (0, 2.09, 4.19): tubo([aro(a, .068 + .016 * math.cos(9 * a + f0))[0] + ex * (.020 * math.sin(9 * a + f0)) for a in np.linspace(0, 6.28319, 90)], .015, RAIZ, 7, .3)
    baixo = max(np.linspace(0, 6.283, 60), key=lambda a: -aro(a, .06)[0].z); pb, db = aro(baixo, .095); bola(pb, .042, PEDRA, .03, (.8, .8, 1.25)); [tubo(curva([pb + V((.05 * math.cos(a), .012, .062 * math.sin(a))) for a in np.linspace(b_, b_ + 2.4, 5)], 12), [.010 * math.sin(math.pi * (.12 + .8 * i / 11)) for i in range(12)], RAIZ, 6, .3) for b_ in (0, 2.1, 4.2)]
    RF = random.Random(5)
    for i in range(26):
        a = baixo + (i + .5) / 26 * 6.283; p, d = aro(a, .080); t_ = (ex.cross(d) * RF.uniform(-.7, .7) + ex * RF.choice((-1, 1)) * .8 + d * .35).normalized(); q_ = t_.cross(d).normalized(); L = RF.uniform(.060, .095)
        grade(lambda u, v, p=p, t_=t_, q_=q_, d=d, L=L: p + t_ * (u * L) + q_ * ((v - .5) * L * .62 * math.sin(math.pi * u ** .8)) + d * (.018 * math.sin(3 * u) - .02 * abs(v - .5)), 8, 5, FOLHA)
    fixa(None, 12)
    C0 = cresce(C0); BVH0 = BVHTree.FromPolygons([tuple(p) for p in C0], [tuple(int(i) for i in t) for t in T0])
    # pelo branco com listras: em pé no corpo, anéis nas pernas e na cauda, riscos na testa e nas bochechas
    def partes(p): p = volta_(p); cara = sm(1.12, 1.24, p[:, 1]); cabeca = sm(1.0, 1.10, p[:, 1]); perna = (1 - sm(.55, .76, p[:, 2])) * (p[:, 1] > -.80); cauda = 1 - sm(-.80, -.70, p[:, 1]); return cara, cabeca, perna, cauda
    ANTES = kdtree.KDTree(len(C0)); [ANTES.insert(V(p), i) for i, p in enumerate(C0)]; ANTES.balance()
    def listra(p):
        cara, cabeca, perna, cauda = partes(p); y0 = SEM_CAIR[[ANTES.find(V(q))[1] for q in p]][:, 1]; p = volta_(p); r1, r2 = ruido3(p, 2.4, 1), ruido3(p, 6.5, 4); x = np.abs(p[:, 0])
        corpo_ = np.sin(6.283 * (p[:, 1] * 6.0 + .75 * r1 + .22 * r2 + .5 * np.abs(p[:, 2] - .95))) - .30 - .75 * (1 - sm(.62, .84, p[:, 2])) - .55 * r2; pern = np.sin(6.283 * (p[:, 2] * 7.8 + .5 * r1 + .7 * p[:, 1])) - .46 - .4 * r2 - 1.4 * (1 - sm(.12, .24, p[:, 2])); caud = np.sin(6.283 * (y0 * 6.0 + .15 * r1)) - .10 + 2.5 * (1 - sm(-1.60, -1.54, y0))
        testa = np.sin(6.283 * (p[:, 1] * 13.0 + x * 7.5 + .25 * r2)) - .30 - 3 * sm(1.27, 1.30, p[:, 1]) - 2 * (x < .012); boch = np.sin(6.283 * (np.hypot(p[:, 1] - 1.36, p[:, 2] - 1.19) * 12.5 + .3 * r2)) - .34 - 3 * sm(1.29, 1.33, p[:, 1]); cab_ = np.where(p[:, 2] > 1.27, testa, boch)
        v = corpo_ * (1 - perna) + pern * perna; v = v * (1 - cauda) + caud * cauda; v = v * (1 - cabeca) + cab_ * cabeca; orelha = (p[:, 2] > 1.345) * (np.abs(p[:, 0]) > .06) * (p[:, 1] < 1.075); return np.maximum(sm(-.06, .14, v), np.maximum(orelha * 1.0, np.max([1 - sm(.030, .044, np.linalg.norm((p - np.array((s * .083, 1.285, 1.262))) * np.array((1, 1, 1.25)), axis=1)) for s in (-1, 1)], 0)))
    def tinta(p):
        cara, cabeca, perna, cauda = partes(p); s_ = listra(p)[:, None]; p = volta_(p); alto = (sm(.70, 1.10, p[:, 2]) * (1 - .6 * cabeca))[:, None]; b_ = (np.array([.64, .625, .60]) * (1 - alto) + np.array([.50, .51, .55]) * alto) * (1 + .16 * ruido3(p, 9))[:, None]; foc = (sm(1.37, 1.41, p[:, 1]) * (p[:, 2] < 1.17))[:, None]; b_ = b_ * (1 - .1 * foc); return b_ * (1 - s_) + np.array([.030, .027, .034]) * s_
    def comp(p): cara, cabeca, perna, cauda = partes(p); p = volta_(p); juba = np.exp(-((p[:, 1] - 1.0) / .13) ** 2) * (np.abs(p[:, 0]) > .06) + .7 * np.exp(-((p[:, 1] - .82) / .16) ** 2); L = .052 + .085 * np.clip(juba, 0, 1) + .038 * (1 - sm(.66, .84, p[:, 2])) * (1 - perna); L = L * (1 - .55 * perna) * (1 - .74 * cara) + .012 * cauda; orelha = p[:, 2] > 1.335; return np.where(orelha, .014, np.maximum(.008, L * (1 - .6 * (p[:, 2] < .10)))) * (.9 + .4 * ruido3(p, 8))
    def pente(p, n): cara, cabeca, perna, cauda = partes(p); p = volta_(p); b = np.zeros_like(p); b[:, 1] = -1.0; b[:, 2] = -.35 - .9 * perna - .3 * cabeca * (np.abs(p[:, 0]) > .08); b[:, 0] = np.sign(p[:, 0]) * .45 * cabeca; return n * (.52 + .15 * cabeca)[:, None] + b
    def dens(m_, nomes): cara, cabeca, perna, cauda = partes(m_); m_ = volta_(m_); boca = (m_[:, 1] > 1.40) * (np.abs(m_[:, 2] - 1.185) < .03) * (np.abs(m_[:, 0]) < .035); olho = np.min([np.linalg.norm(m_ - np.array((s * .083, 1.285, 1.262)), axis=1) for s in (-1, 1)], 0) < .030; return (1 + 1.6 * cabeca + 1.2 * cara) * (1 - boca) * (1 - olho)
    PL = pelo_mat("pl", .45); PELE = mat("pele", (1, 1, 1), .8, atrib="cor", canto=.05); TINTA = tinta(C0) * .82
    P1 = Pelo(95000, dens, comp, lambda p, R: tinta(p) * (.84 + .26 * R.rand(len(p)))[:, None], pente, .0027, PL, 1, mecha=.45, cai=.10)
    def monta(nome, f):
        global ABRE
        ABRE = {"Idle": .05, "Walk": .07, "Gallop": .14}.get(nome, .10 + .62 * max(0, math.sin(math.pi * min(1, f * 1.25)))); co, t, _ = malha_agora(); malha("pele", co, t, PELE, cores=TINTA)
        for o, c_ in MAND: o.data.vertices.foreach_set("co", move(abre_boca(c_, ABRE), "Head").astype("f4").ravel()); o.data.update()
        P1.desenha(co, (0, -.22, .03 * math.sin(f * 6.28)) if nome == "Gallop" else (0, 0, 0), 5)
elif CRU: pass
# ------------------------------------------------------------ render
BRANCO = bpy.data.materials.new("branco")
def tira(l, c, frente):
    nome = os.path.join(SAIDA, "%s%s_%02d_%02d.png" % (BICHO, "f" if frente else "", l, c))
    if os.path.exists(nome): return
    sc.render.filepath = nome
    if frente:                                                     # só a silhueta do que está antes do plano de quem monta
        v = V((0, math.cos(EL), -math.sin(EL))); cam.data.clip_end = (V((0, SELA[0] * math.sin(math.radians(l * 45)) * -1, SELA[1])) - cam.location).dot(v) - SELA[2]; sc.cycles.samples = 12; sc.view_layers[0].material_override = BRANCO; sc.cycles.use_denoising = False
    else: cam.data.clip_end = 100; sc.cycles.samples = AMOSTRAS; sc.view_layers[0].material_override = None; sc.cycles.use_denoising = True
    bpy.ops.render.render(write_still=True)
total = sum(x[1] for x in QUADROS[BICHO])
if "sela" in arg:                                                  # só mede: quanto a sela anda para a frente e para cima em cada coluna (px do jogo) e onde ela cai no quadro
    import json; P0 = np.array([(0, SELA[0], topo(SELA[0]))]); PS = pesos(P0, 40); out = []
    for c in range(total): pose(c); q = move(P0, PS)[0] - P0[0]; out.append([round(float(q[1]) * PXM, 1), round(float(q[2]) * PXM * math.cos(EL), 1)])
    print("SELA", BICHO, json.dumps({"x": W / 2, "y": round(H / 2 - (P0[0][2] - MIRA[BICHO]) * PXM * math.cos(EL) + SELA[0] * 0, 1), "chao": round(H / 2 + MIRA[BICHO] * PXM * math.cos(EL), 1), "anda": out})); sys.exit()
for c in range(total):
    dirs = [d for d in range(8) if (SO is None or (d, c) in SO) and not (os.path.exists(os.path.join(SAIDA, "%s_%02d_%02d.png" % (BICHO, d, c))) and (BICHO == "tigre" or os.path.exists(os.path.join(SAIDA, "%sf_%02d_%02d.png" % (BICHO, d, c)))))]
    if not dirs: continue
    nome, f = pose(c); limpa(); anda_fixos(); monta(nome, f)
    for d in dirs:
        if os.path.exists(os.path.join(SAIDA, "pare")): sys.exit()
        EIXO.rotation_euler = (0, 0, math.radians(-d * 45 - 90)); bpy.context.view_layer.update(); tira(d, c, False)
        if BICHO != "tigre": tira(d, c, True)
    print("coluna", c, flush=True)
