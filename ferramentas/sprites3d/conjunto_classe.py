# Conjuntos por classe (godot/data/conjuntos_classe.json) vestidos no corpo do jogo. Posa o corpo uma vez por quadro e
# fotografa todas as peças nas 8 direções numa imagem só (cópias instanciadas, cada uma na sua célula de 256 px).
# uso: blender -b --factory-startup --python conjunto_classe.py -- <pasta> <classe> <n 0..20, ou "dez" para o nível 10> <teste|jogo|icones|retrato> [anim,anim]
#      BOLSA=<nível> fotografa só a bolsa de missão desse nível (conj_bolsas.py), com a armadura de <n> recortando; BOLSAS=20,40,... com o modo icones: folha de ícones.
#      NUVEM = nuvem.blend (de primordial_vento_pecas.py), para a pose sentada. Depois: python conjunto_folhas.py <pasta> <classe> <n>
import bpy, sys, os, math, json, time, random, glob
import numpy as np
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
A = sys.argv[sys.argv.index("--") + 1:]; DEZ = A[2] == "dez"; OUT, CLASSE, N, MODO = A[0], A[1], 0 if DEZ else int(A[2]), A[3]; SO = A[4].split(",") if len(A) > 4 else None
bpy.ops.wm.read_factory_settings(use_empty=True)
import rig, maos, roupas
from mathutils import Vector as V, Matrix
import conj_base as B
from conj_base import C, hx
AQUI = os.path.dirname(os.path.abspath(__file__)); sc = bpy.context.scene
spec = json.load(open(os.path.join(AQUI, "..", "..", "godot", "data", "conjuntos_classe.json"), encoding="utf8"))["conjuntos"][CLASSE]; spec = [c for c in spec if c["nivel"] == (10 if DEZ else N * 25 or 1)][0]
if os.environ.get("ARMADURA"): import armadura_classe; spec = {**spec, **armadura_classe.CORES[os.environ["ARMADURA"]]}
R = rig.carregar(); arm, body = R.arm, R.body
C.arm, C.body, C.n, C.t, C.enf = arm, body, N, N / 20, spec["enfeites"]; C.cor, C.det, C.luz = hx(spec["cor"], .045), hx(spec["detalhe"], .10), hx(spec["brilho"]); C.classe = CLASSE; C.icone = MODO == "icones"; C.nome = spec["nome"]; C.R = random.Random(N)
BOLSA = int(os.environ.get("BOLSA", 0)); BOLSAS = [int(x) for x in os.environ.get("BOLSAS", "").split(",") if x]
mod = __import__({"necromancer": "conj_necro", "arcanista": "conj_arcano", "druida": "conj_druida"}[CLASSE]); import conj_itens
B.C = C
if BOLSAS:                                                   # folha de ícones: cada bolsa com as cores do conjunto da faixa dela
    import conj_bolsas; todos = json.load(open(os.path.join(AQUI, "..", "..", "godot", "data", "conjuntos_classe.json"), encoding="utf8"))["conjuntos"][CLASSE]
    PECAS = {}
    for q in BOLSAS:
        e = [c for c in todos if c["nivel"] == (10 if q < 25 else q // 25 * 25)][0]; B._M.clear(); C.n = q // 25; C.t = q / 500; C.enf = e["enfeites"]; C.cor, C.det, C.luz = hx(e["cor"], .045), hx(e["detalhe"], .10), hx(e["brilho"]); C.nome = e["nome"]; C.lista = []
        t0 = time.time(); PECAS["mochila%d" % q] = conj_bolsas.mochila(q)[0]; print("BOLSA", CLASSE, q, conj_bolsas.modelo(q, CLASSE), sum(len(o.data.polygons) for o in PECAS["mochila%d" % q]), "%.1fs" % (time.time() - t0), flush=True)
if "BOLSAS_FX" in os.environ: import conj_bolsas; BOLSAS = [1]; PECAS = conj_bolsas.motivos()
if BOLSAS: ROUPA = {}
elif DEZ: import conj_dez; ROUPA = conj_dez.preparar(mod)
else: mod.materiais(); ROUPA = mod.PECAS
ESCUDO = CLASSE != "arcanista"                               # necromancer e druida levam escudo; o arcanista, livro
if not BOLSAS: PECAS = {}
t0 = time.time()
for nome, f in [] if BOLSAS else list(ROUPA.items()) + [("arma", conj_itens.arma), ("secundaria", conj_itens.secundaria)] if BOLSA else list(ROUPA.items()) + [("arma", conj_itens.arma), ("secundaria", conj_itens.secundaria), ("mochila", conj_itens.mochila)] + ([("anel", conj_itens.anel), ("amuleto", conj_itens.amuleto)] if MODO == "icones" else []):
    C.lista = []; f(); PECAS[nome] = C.lista
print("MODELADO %.1fs" % (time.time() - t0), {k: len(v) for k, v in PECAS.items()}, flush=True)
C.lista = []
VEST = list(mod.PECAS); PIVOS = []
if BOLSA: import conj_bolsas; C.t = BOLSA / 500; PECAS["mochila"], PIVOS = conj_bolsas.mochila(BOLSA)


def junta(objs):
    """uma malha só por peça (e outra para o que some sentado): centenas de objetos deixavam cada quadro lento"""
    arm.data.pose_position = "REST"; bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); grupos = {}
    for o in objs:
        nome = "p_saia" if o.name.startswith("p_saia") and "_friso" not in o.name else ("p_capa" if o.name.startswith("p_capa") and "_friso" not in o.name else ("p_solto" if o.name.startswith(("p_solto", "p_saia", "p_capa")) else "p_fixo"))
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); me.transform(o.evaluated_get(dg).matrix_world); q = bpy.data.objects.new(nome, me); sc.collection.objects.link(q)
        if o.parent_type == "BONE" and o.parent: q.vertex_groups.clear(); q.vertex_groups.new(name=o.parent_bone).add(range(len(me.vertices)), 1, "REPLACE")
        else:
            nm = [g.name for g in o.vertex_groups]
            if len(q.vertex_groups) != len(nm): q.vertex_groups.clear(); [q.vertex_groups.new(name=x) for x in nm]
        grupos.setdefault(nome if nome != "p_saia" else "p_saia%d" % len(grupos), []).append(q)
    for o in objs: bpy.data.objects.remove(o)
    out = []
    for l in grupos.values():
        if len(l) > 1:
            with bpy.context.temp_override(active_object=l[0], object=l[0], selected_objects=l, selected_editable_objects=l): bpy.ops.object.join()
        md = l[0].modifiers.new("arm", "ARMATURE"); md.object = arm; out.append(l[0])
    arm.data.pose_position = "POSE"; bpy.context.view_layer.update(); return out


if MODO != "icones":
    for k in VEST + ([] if BOLSA else ["mochila"]): PECAS[k] = junta(PECAS[k]) if PECAS[k] else []
if os.environ.get("ARMADURA"):                              # armadura mágica da classe (game/papeis.gd): a forma do conjunto, toda em magma ou em osso
    import armadura_classe; armadura_classe.vestir(os.environ["ARMADURA"], [o for k in VEST for o in PECAS[k]]); [setattr(o, "hide_render", True) for o in PECAS["mochila"]]; PECAS["mochila"] = []


# ------------------------------------------------------------------ cena
sc.render.engine = "CYCLES"; sc.cycles.samples = 14 if MODO in ("teste", "jogo") else 64; sc.cycles.use_denoising = True; sc.cycles.denoiser = "OPTIX" if MODO != "icones" else "OPENIMAGEDENOISE"; sc.cycles.max_bounces = 4; sc.cycles.transparent_max_bounces = 12
pr = bpy.context.preferences.addons["cycles"].preferences
for tipo in ("OPTIX", "CUDA"):
    try: pr.compute_device_type = tipo; break
    except TypeError: pass
pr.get_devices()
if "AMO" in os.environ: sc.cycles.samples = int(os.environ["AMO"])
if "LIMPA" in os.environ: sc.cycles.use_denoising = os.environ["LIMPA"] != "0"; sc.cycles.denoiser = "OPTIX" if os.environ["LIMPA"] == "2" else "OPENIMAGEDENOISE"; sc.cycles.denoising_use_gpu = True
for d in pr.devices: d.use = d.type == pr.compute_device_type
sc.cycles.device = "GPU"; sc.render.use_persistent_data = True; sc.render.film_transparent = True; sc.render.threads_mode = "FIXED"; sc.render.threads = 16
if os.environ.get("NUCLEOS"):      # desenha no processador e na memória comum, para trabalhar junto com a placa de vídeo
    sc.cycles.device = "CPU"; sc.cycles.denoiser = "OPENIMAGEDENOISE"; sc.cycles.denoising_use_gpu = False; sc.render.threads = int(os.environ["NUCLEOS"])
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.render.image_settings.compression = 1; sc.view_settings.view_transform = "Filmic"; sc.view_settings.look = "None"
def sol(energia, cor, giro, tam):
    ld = bpy.data.lights.new("sol", "SUN"); ld.energy = energia; ld.color = cor; ld.angle = math.radians(tam); o = bpy.data.objects.new("sol", ld); o.rotation_euler = [math.radians(a) for a in giro]; sc.collection.objects.link(o); return o
SOIS = [sol(4.5, (1, .86, .68), (50, 0, -55), 6), sol(3.0, (.55, .65, 1), (60, 0, 150), 4), sol(.6, (.7, .6, .55), (70, 0, 40), 30)]
w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[1].default_value = .15; sc.world = w
cd = bpy.data.cameras.new("cam"); cd.type = "ORTHO"; cam = bpy.data.objects.new("cam", cd); sc.collection.objects.link(cam); sc.camera = cam; cd.clip_end = 9000

# roupa de baixo, como no corpo do jogo
u1 = roupas.tecido("linho", (.085, .065, .045), 200.); u2 = roupas.tecido("linho2", (.05, .04, .032), 200.)
base = [roupas.casca(body, "camisa", {"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r"}, .45, .008, u1, corta=lambda co: co.z > 1.56 or abs(co.x) > .42),
        roupas.casca(body, "calcao", {"pelvis", "thigh_l", "thigh_r"}, .45, .008, u2, corta=lambda co: co.z < .62 or co.z > 1.08)]
corpo = [o for o in bpy.data.objects if o.type == "MESH" and not o.hide_render and o not in sum(PECAS.values(), []) and o.name != "Icosphere"]


if MODO == "icones":
    import conj_icones
    if BOLSAS: conj_icones.ORDEM = list(PECAS)
    conj_icones.fazer(OUT, PECAS, CLASSE, N, spec, sc, cam, SOIS, SO); print("PRONTO"); sys.exit()

def rec():
    m = bpy.data.materials.new("recorte"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); o = nt.nodes.new("ShaderNodeOutputMaterial"); h = nt.nodes.new("ShaderNodeHoldout"); nt.links.new(h.outputs[0], o.inputs[0]); return m
REC = rec()
def copia(o, m=None, fino=0):
    q = o.copy(); q.data = o.data.copy(); q.data.materials.clear(); q.data.materials.append(m); q.data.polygons.foreach_set("material_index", [0] * len(q.data.polygons))
    if fino: md = q.modifiers.new("fino", "DISPLACE"); md.strength = -fino; md.mid_level = 0      # o corpo não fura mais o pano
    return q
def colecao(nome, objs):
    c = bpy.data.collections.new(nome); sc.collection.children.link(c)
    for o in objs:
        if o.name not in c.objects: c.objects.link(o)
    return c
COL = {k: colecao(k, v) for k, v in PECAS.items()}
COL["recorte"] = colecao("recorte", [copia(o, REC, .012) for o in corpo]); COL["recorte_v"] = colecao("recorte_v", [copia(o, REC) for k in VEST if k != "capa" for o in PECAS[k]]); COL["recorte_c"] = colecao("recorte_c", [copia(o, REC) for o in PECAS["capa"]]); COL["corpo"] = colecao("corpo", corpo)
nuvem = None
if os.environ.get("NUVEM") and MODO == "jogo" and (not SO or "sit" in SO or "ride" in SO):
    with bpy.data.libraries.load(os.environ["NUVEM"]) as (de, para): para.objects = ["nuvem"]
    nuvem = para.objects[0]; nuvem.data.materials.clear(); nuvem.data.materials.append(REC); nuvem.rotation_euler = (0, 0, -math.pi / 2)
COL["nuvem"] = colecao("nuvem", [nuvem] if nuvem else [])

# ------------------------------------------------------------------ mãos: cajado, livro e escudo na pose
M = maos.Maos(R, [o for o in PECAS["arma"] + PECAS["secundaria"] if o.name.endswith(("_haste", "_livro"))], "staff", False)
maos.HASTES["staff"] = conj_itens.HASTE.get("v", (1.75, 1.02, 1.12))
if ESCUDO:
    M.escudo = conj_itens.HASTE["escudo"]; M.com_escudo = True; R.animacao("Idle_Loop"); R.quadro(1); M.aplicar("idle", 0, 8); M.rel["escudo"] = M._osso("lowerarm_l").inverted() @ M.escudo.matrix_world.copy()
CIMA = [b.name for b in arm.data.bones if b.name == "spine_01" or "spine_01" in [p.name for p in b.parent_recursive]]
R.pivot.rotation_euler = (0, 0, 0)

# ------------------------------------------------------------------ células: cada cópia recortada justa e todas arrumadas numa imagem só
HD = 2 if os.environ.get("HD") else 1; PX = 256 * HD / 2.6;      # HD=1: só parado, no dobro do tamanho, para os menus
el = math.radians(30); DIREITA = V((1, 0, 0)); ACIMA = V((0, math.sin(el), math.cos(el))); FUNDO = V((0, math.cos(el), -math.sin(el)))
ANG = [math.atan2(-math.sin(i * math.pi / 4) * 2, math.cos(i * math.pi / 4)) + math.pi / 2 for i in range(8)]
LINHAS = {"todas": VEST + ["completo", "arma", "secundaria", "mochila"], "outra": ["maos"]}
if BOLSA: LINHAS = {"todas": ["mochila"]}
if os.environ.get("ARMADURA"): LINHAS = {"todas": ["completo"]}
LARG = 3072 * HD; BASE = V((400, 0, 0)); GR = []
for l in LINHAS["todas"]:
    for d in range(8):
        for c in (["corpo"] + VEST if l == "completo" else ["recorte", l] + (["recorte_v"] if l in ("arma", "secundaria", "mochila") else []) + (["recorte_c"] if l in ("arma", "secundaria") else [])) + ["nuvem"]:
            e = bpy.data.objects.new("i_%s_%s_%d" % (l, c, d), None); e.instance_type = "COLLECTION"; e.instance_collection = COL[c]; sc.collection.objects.link(e); GR.append((e, l, c, d, len(GR)))


def caixas(ls, giros, desce):
    """retângulo em pixels, a partir do pé, de cada peça em cada direção"""
    dg = bpy.context.evaluated_depsgraph_get(); P = {}; out = {}
    for c in {x for l in ls for x in (VEST + ["corpo"] if l == "completo" else [l])}:
        q = []
        for o in COL[c].objects:
            if o.type == "MESH" and not o.hide_render: ev = o.evaluated_get(dg); q += [tuple(ev.matrix_world @ V(k)) for k in ev.bound_box]
        P[c] = np.array(q) if q else np.zeros((0, 3))
    for l in ls:
        pts = np.concatenate([P[c] for c in VEST + ["corpo"]]) if l == "completo" else P[l]
        if len(pts) == 0: continue
        for d in range(8):
            g = giros[d]; x = pts[:, 0] * math.cos(g) - pts[:, 1] * math.sin(g); y = pts[:, 0] * math.sin(g) + pts[:, 1] * math.cos(g); v = -(y * math.sin(el) + pts[:, 2] * math.cos(el)) + desce
            x0, x1, y0, y1 = [int(math.floor(k)) for k in (x.min() * PX - 3, x.max() * PX + 4, v.min() * PX - 3, v.max() * PX + 4)]; out[(l, d)] = [x0, y0, x1, y1] if l == "nuvem" else [max(-190 * HD, x0), max(-262 * HD, y0), min(190 * HD, x1), min(118 * HD, y1)]
    return out


def arruma(cx, corpo_, vest_, nuvem_=None):
    """lugar de cada peça na folha; a célula reserva também o espaço do recorte (corpo e armadura), que apagaria as vizinhas"""
    x = y = h = 0; pos = {}; U = {}
    for (l, d), a in cx.items(): b = (vest_ if l in ("arma", "secundaria", "mochila", "completo") else corpo_)[d]; U[(l, d)] = [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]
    for (l, d), a in U.items() if nuvem_ else (): b = nuvem_[d]; U[(l, d)] = [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]      # a nuvem também recorta: sem o lugar dela, apagava a cabeça do desenho vizinho
    for k in sorted(U, key=lambda k: -(U[k][3] - U[k][1])):
        a = U[k]; w, al = a[2] - a[0], a[3] - a[1]
        if x + w > LARG: x, y, h = 0, y + h, 0
        pos[k] = (x + cx[k][0] - a[0], y + cx[k][1] - a[1]); x += w; h = max(h, al)
    return pos, y + h


TODAS = [("idle", "Idle_Loop", 8), ("walk", "Walk_Loop", 8), ("run", "Jog_Fwd_Loop", 8), ("cast", "Spell_Simple_Shoot", 6), ("damage", "Hit_Chest", 3), ("death", "Death01", 8), ("cast_walk", "Walk_Loop+Spell_Simple_Shoot", 8),
         ("cast_run", "Jog_Fwd_Loop+Spell_Simple_Shoot", 8), ("mine", "Idle_Loop", 8), ("sit", "Idle_Loop", 2), ("ride", "Idle_Loop", 2), ("craft", "Idle_Loop", 6), ("collect", "Idle_Loop", 6)]
if MODO == "teste": TODAS = [(a, b, n) for a, b, n in TODAS if a in (SO or ["idle"])]
elif HD > 1: TODAS = TODAS[:1]
elif SO: TODAS = [x for x in TODAS if x[0] in SO]
SEM_MAO = ("mine", "craft", "collect")
os.makedirs(OUT, exist_ok=True); json.dump({"linhas": LINHAS, "anims": {a: n for a, b, n in TODAS}, "escudo": ESCUDO}, open(os.path.join(OUT, "meta.json"), "w"))


def posa(jogo, nome, k, nq):
    if "+" in nome:
        p1, p2 = nome.split("+"); f2 = R.animacao(p2); R.quadro(1 + round(k * (f2 - 1) / max(1, nq - 1))); cima = {b: arm.pose.bones[b].matrix_basis.copy() for b in CIMA}; f1 = R.animacao(p1); R.quadro(1 + round(k * (f1 - 1) / max(1, nq)))
        for b, m in cima.items(): arm.pose.bones[b].matrix_basis = m
        bpy.context.view_layer.update()
    else:
        f = R.animacao(nome); R.quadro(1 + round(k * (f - 1) / max(1, (nq if jogo in ("idle", "walk", "run", "craft", "collect") else nq - 1))))
    M.aplicar(jogo, k, nq)
    for i, (e, p) in enumerate(PIVOS):                        # o que está pendurado balança com o passo
        a = {"idle": 3, "walk": 12, "run": 22, "cast_walk": 12, "cast_run": 22, "death": 0}.get(jogo, 7); f = 2 * math.pi * k / nq + i * .9; e.rotation_euler = (math.radians(a) * math.sin(f), math.radians(a) * .7 * math.sin(f + 1.1), 0)


SENTADAS = ("sit", "ride")                                   # pernas cruzadas na nuvem; montado, uma perna de cada lado do bicho
def troca_assento(jogo):
    global nuvem, DESCE
    import sentado
    if jogo == "ride" and nuvem.name != "lombo":
        COL["nuvem"].objects.unlink(nuvem); nuvem = sentado.lombo(); nuvem.data.materials.append(REC); nuvem.is_holdout = False; nuvem.rotation_euler = (0, 0, -math.pi / 2)
        for c in list(nuvem.users_collection): c.objects.unlink(nuvem)
        COL["nuvem"].objects.link(nuvem)
    DESCE = sentado.DESCE_M if jogo == "ride" else sentado.DESCE; SENT.clear()


SENT = []
def senta(jogo):
    """saias e capa viram pano pousado sobre as pernas"""
    import sentado; s0 = sentado.Sentado.__new__(sentado.Sentado); s0.montado = jogo == "ride"; s0.R, s0.M, s0.arm, s0.estilo, s0.nuvem, s0.pano = R, M, arm, "staff", nuvem, None; s0.forma = s0.mat = None; Q = s0.pose(-math.pi / 2); nuvem.rotation_euler = (0, 0, -math.pi / 2); bpy.context.view_layer.update()
    for pc in VEST:
        soltos = [o for o in PECAS[pc] if o.name.startswith("p_solto")]; saias = [o for o in PECAS[pc] if o.name.startswith("p_saia")]; capas = [o for o in PECAS[pc] if o.name.startswith("p_capa")]
        if not saias and not capas: continue
        s = sentado.Sentado.__new__(sentado.Sentado); s.__dict__.update(s0.__dict__); s.barra = None
        if saias: g = CLASSE == "arcanista"; s.forma = (.60, .30, .13, False) if g else (.40, .27, .06, False); s.mat = saias[0].data.materials[0]; s.barra = getattr(C, "fio", None); s.saias = saias; p = s.colo(Q)
        else: s.capa = capas; s.saias = []; p = s.manto(Q)
        for o in saias + capas + soltos: o.hide_render = True
        for c in list(p.users_collection): c.objects.unlink(p)
        COL[pc].objects.link(p); SENT.append((pc, p, saias + capas + soltos))


DESCE = .25
def foto(g, jogo, k):
    ls = [l for l in LINHAS[g] if not (jogo in SEM_MAO and l in ("arma", "secundaria"))]; arq = os.path.join(OUT, "%s_%s_%02d" % (g, jogo, k))
    if os.path.exists(arq + ".json") and MODO == "jogo": return
    if os.environ.get("PAUSA") and any(time.time() - os.path.getmtime(f) < 180 for f in glob.glob(os.environ["PAUSA"] + "*")): print("PAUSA: o jogo abriu, solto a placa de vídeo", flush=True); sys.exit()
    if jogo in SENTADAS: import sentado; giros = [sentado.chao(d * 2 + k) + math.pi / 2 for d in range(8)]
    else: giros = ANG
    cx = caixas(ls + ["completo", "corpo"] + (["nuvem"] if jogo in SENTADAS else []), giros, DESCE if jogo in SENTADAS else 0); nu_ = {d: cx.pop(("nuvem", d)) for d in range(8)} if jogo in SENTADAS else None; co_ = {d: cx.pop(("corpo", d)) for d in range(8)}; ve_ = {d: cx[("completo", d)] if "completo" in ls else cx.pop(("completo", d)) for d in range(8)}; pos, alt = arruma(cx, co_, ve_, nu_)
    for c in ("recorte_v", "recorte_c"):                      # sentado, a saia e a capa em pé não recortam nada
        for o in COL[c].objects: o.hide_render = jogo in SENTADAS and o.name.startswith(("p_saia", "p_capa", "p_solto"))
    alt = max(64, (alt + 63) // 64 * 64); sc.render.resolution_x = LARG; sc.render.resolution_y = alt; cd.ortho_scale = max(LARG, alt) / PX
    cam.location = BASE - FUNDO * 60; cam.rotation_euler = (math.pi / 2 - el, 0, 0)
    for e, l, c, d, i in GR:
        e.hide_render = (l, d) not in pos or (c == "nuvem" and jogo not in SENTADAS)
        if e.hide_render: continue
        X, Y = pos[(l, d)]; b = cx[(l, d)]; e.rotation_euler = (0, 0, giros[d]); e.location = BASE + DIREITA * ((X - b[0] - LARG / 2) / PX) + ACIMA * ((alt / 2 - (Y - b[1])) / PX - (DESCE if jogo in SENTADAS else 0)) + FUNDO * (45 * (LINHAS["todas"].index(l) * 8 + d))
    sc.render.filepath = arq + ".png"; bpy.ops.render.render(write_still=True); json.dump([[l, d, *pos[(l, d)], *cx[(l, d)]] for l, d in cx], open(arq + ".json", "w"))


for jogo, nome, nq in TODAS:
    t0 = time.time()
    if jogo in SENTADAS and nuvem is None: continue
    if jogo in SENTADAS: troca_assento(jogo)
    for k in range(nq):
        if MODO == "teste" and "INTEIRA" not in os.environ and k not in {"walk": (2,), "run": (2, 6), "cast": (2,), "death": (7,), "idle": (0,)}.get(jogo, (1,)): continue
        for g in (tuple(LINHAS) if MODO == "jogo" else ("todas",)):
            M.com_escudo = ESCUDO if g == "todas" else not ESCUDO
            if jogo in SENTADAS:
                if not SENT: senta(jogo)
                else: import sentado; s0 = sentado.Sentado.__new__(sentado.Sentado); s0.montado = jogo == "ride"; s0.R, s0.M, s0.arm, s0.estilo, s0.nuvem = R, M, arm, "staff", nuvem; s0.pose(-math.pi / 2)
                R.pivot.rotation_euler = (0, 0, 0)
            else: posa(jogo, nome, k, nq)
            bpy.context.view_layer.update(); foto(g, jogo, k)
    if jogo in SENTADAS:
        for pc, p, velhos in SENT:
            bpy.data.objects.remove(p)
            for o in velhos: o.hide_render = False
    print("FEITO", jogo, "%.1fs" % (time.time() - t0), flush=True)
print("PRONTO", CLASSE, N)
