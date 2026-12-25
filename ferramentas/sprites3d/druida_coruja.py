# Coruja-das-neves gigante, a montaria do Druida (prim:coruja), na câmera 2:1 do jogo e no mesmo formato das folhas do dragão (necro_pecas2.py).
# Cada pena é uma malha: raque, duas barbas, curvatura e manchas próprias. A asa é desenhada aberta no plano e depois dobrada pelos ossos (ombro, punho e mão).
# uso: blender -b --factory-startup --python druida_coruja.py -- <pasta> <grupo>[,<grupo>] [quadros "dir:batida,..." ou tudo] [escala] [amostras]
#      depois: python druida_coruja.py <pasta> <pasta das folhas>
# grupos: coruja (inteira), corujaf (só o que passa na frente de quem monta), pena (penas soltas girando), icone (a cabeça)
# Para entre dois quadros quando existe o arquivo <pasta>/pare; ao chamar de novo continua do quadro que falta.
import sys, os, math
FOLHAS = {"coruja": (480, 400, 8, 8), "corujaf": (480, 400, 8, 8), "pena": (128, 128, 8, 4), "icone": (512, 512, 1, 1)}     # larg, alt, colunas, linhas
ENCOLHE = {"coruja": .7, "corujaf": .7}
NOME = {"coruja": "druida_coruja", "corujaf": "druida_corujaf", "pena": "druida_penas"}
try:
    import bpy
except ImportError:
    from PIL import Image
    for n, (w, a, c, l) in FOLHAS.items():
        if n not in NOME or not os.path.exists(os.path.join(sys.argv[1], "%s_00_00.png" % n)): continue
        k = ENCOLHE.get(n, 1); w2, a2 = round(w * k), round(a * k); s = Image.new("RGBA", (w2 * c, a2 * l)); falta = 0
        for i in range(l):
            for j in range(c):
                p = os.path.join(sys.argv[1], "%s_%02d_%02d.png" % (n, i, j))
                if os.path.exists(p): s.paste(Image.open(p).convert("RGBA").resize((w2, a2), Image.LANCZOS), (j * w2, i * a2))
                else: falta += 1
        s.save(os.path.join(sys.argv[2], NOME[n] + ".webp"), quality=90); print(NOME[n], s.size, "faltam %d" % falta if falta else "")
    ic = os.path.join(sys.argv[1], "icone_00_00.png")
    if os.path.exists(ic):                                        # ícone: a cabeça contra a lua, no escuro
        import numpy as np; from PIL import ImageFilter
        N = 512; rng = np.random.RandomState(9); y, x = np.mgrid[0:N, 0:N] / N * 2 - 1
        def ruido(e): return np.asarray(Image.fromarray((rng.rand(e, e) * 255).astype("u1")).resize((N, N), Image.BICUBIC)).astype(float) / 255
        nuvem = .5 * ruido(5) + .3 * ruido(11) + .2 * ruido(23); f = np.stack([c0 + c1 * nuvem for c0, c1 in ((.010, .055), (.016, .085), (.035, .150))], -1)
        dx, dy = x - .30, y + .28; d = np.hypot(dx, dy); r = .60; cra = .55 * ruido(9) + .30 * ruido(19) + .15 * ruido(41); lua = np.clip((r - d) / .012, 0, 1); vol = np.sqrt(np.clip(1 - (d / r) ** 2, 0, 1)); tom = (.28 + .50 * np.clip(.25 * vol - .55 * dx / r - .55 * dy / r + .45, 0, 1)) * (.55 + .75 * np.clip((cra - .32) * 2.4, 0, 1))
        halo = np.exp(-np.clip(d - r, 0, 9) * 3.6) * (1 - lua) * .30; f = f * (1 - lua[..., None]) + lua[..., None] * tom[..., None] * np.array((.80, .88, 1.0)) + halo[..., None] * np.array((.30, .42, .75)); f *= (1 - .75 * np.clip(np.hypot(x, y) - .72, 0, 1) / .5)[..., None]
        s = Image.fromarray((np.clip(f, 0, 1) * 255).astype("u1")).convert("RGBA"); c = Image.open(ic).convert("RGBA").resize((520, 520), Image.LANCZOS)
        som = Image.new("RGBA", s.size); som.paste((0, 0, 0, 200), (-20, 34), c.split()[3]); s.alpha_composite(som.filter(ImageFilter.GaussianBlur(16))); t = Image.new("RGBA", s.size); t.paste(c, (-34, 22)); s.alpha_composite(t)
        s.resize((192, 192), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.2, 60, 0)).convert("RGB").save(os.path.join(sys.argv[2], "druida_coruja_icone.webp"), quality=92); print("icone")
    sys.exit()
import numpy as np
from mathutils import Vector as V, noise
arg = sys.argv[sys.argv.index("--") + 1:]; SAIDA = os.path.abspath(arg[0]); GRUPOS = arg[1].split(",")
SO = None if len(arg) < 3 or arg[2] == "tudo" else [tuple(int(x) for x in q.split(":")) for q in arg[2].split(",")]
ESCALA = float(arg[3]) if len(arg) > 3 else 1.0; AMOSTRAS = int(arg[4]) if len(arg) > 4 else 64
os.makedirs(SAIDA, exist_ok=True)
bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(); sc = bpy.context.scene
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
RAD = math.radians

# ------------------------------------------------------------ câmera, luz e render
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
def mira(z, esc, el=30): el = RAD(el); cam.rotation_euler = (math.pi / 2 - el, 0, 0); cam.location = (0, -8 * math.cos(el), 8 * math.sin(el) + z); cam.data.ortho_scale = esc
def luz(en, cor, loc, tam=1.0, alvo=(0, 0, 1)):
    d = bpy.data.lights.new("l", "AREA"); d.energy = en; d.color = cor; d.size = tam; q = bpy.data.objects.new("l", d); sc.collection.objects.link(q); q.location = loc
    q.rotation_euler = (V(alvo) - V(loc)).to_track_quat("-Z", "Y").to_euler(); return q
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; bg = next(x for x in w.node_tree.nodes if x.type == "BACKGROUND"); bg.inputs[0].default_value = (.09, .11, .19, 1); bg.inputs[1].default_value = .8
sc.render.engine = "CYCLES"; sc.cycles.samples = AMOSTRAS; sc.cycles.use_denoising = True; sc.render.film_transparent = True; sc.view_settings.view_transform = "Standard"
sc.render.threads_mode = "FIXED"; sc.render.threads = max(2, os.cpu_count() // 4); sc.render.use_persistent_data = False
placa = "processador"
pr = bpy.context.preferences.addons["cycles"].preferences
for tipo in ("OPTIX", "CUDA"):
    try:
        pr.compute_device_type = tipo; pr.get_devices()
        for d in pr.devices: d.use = d.type == tipo
        if any(d.use for d in pr.devices): sc.cycles.device = "GPU"; placa = tipo; break
    except Exception: pass
print("PLACA", placa, flush=True)
def foto(n, l, c):
    if SO is not None and n in ("coruja", "corujaf") and (l, c) not in SO: return
    arq = os.path.join(SAIDA, "%s_%02d_%02d.png" % (n, l, c))
    if os.path.exists(arq): return
    if os.path.exists(os.path.join(SAIDA, "pare")): print("PAROU a pedido", flush=True); sys.stdout.flush(); os._exit(0)
    sc.render.resolution_x, sc.render.resolution_y = (round(x * ESCALA) for x in FOLHAS[n][:2]); tmp = arq[:-4] + "_t.png"; sc.render.filepath = tmp
    bpy.ops.render.render(write_still=True); os.replace(tmp, arq)

# ------------------------------------------------------------ materiais
def mat(nome, cor, rug, spec=.5, verniz=0.0, atributo=False, luzpassa=0.0, relevo=None, cor2=None, esc=12, ao=.05, escuro=.25):
    m = bpy.data.materials.new(nome); m.use_nodes = True; t = m.node_tree; l = t.links; b = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = rug; b.inputs["Specular IOR Level"].default_value = spec; b.inputs["Coat Weight"].default_value = verniz; b.inputs["Coat Roughness"].default_value = .06
    if atributo: fonte = t.nodes.new("ShaderNodeVertexColor"); fonte.layer_name = "cor"; fonte = fonte.outputs[0]
    else: fonte = t.nodes.new("ShaderNodeRGB"); fonte.outputs[0].default_value = (*cor, 1); fonte = fonte.outputs[0]
    if relevo or cor2:
        co = t.nodes.new("ShaderNodeTexCoord"); r = t.nodes.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = esc; r.inputs["Detail"].default_value = 7; l.new(co.outputs["Object"], r.inputs["Vector"])
        if cor2:
            c = t.nodes.new("ShaderNodeValToRGB"); c.color_ramp.elements[0].position = .36; c.color_ramp.elements[0].color = (*cor, 1); c.color_ramp.elements[1].position = .64; c.color_ramp.elements[1].color = (*cor2, 1); l.new(r.outputs[0], c.inputs[0]); fonte = c.outputs[0]
        bp = t.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = .8; bp.inputs["Distance"].default_value = relevo or .01; l.new(r.outputs[0], bp.inputs["Height"]); l.new(bp.outputs[0], b.inputs["Normal"])
    if ao:                                                        # sombra funda entre as penas: é o que dá volume ao branco
        a = t.nodes.new("ShaderNodeAmbientOcclusion"); a.inputs["Distance"].default_value = ao; a.samples = 8; mx = t.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1
        en = [i for i in mx.inputs if i.type == "RGBA"]; rp = t.nodes.new("ShaderNodeValToRGB"); rp.color_ramp.elements[0].position = .15; rp.color_ramp.elements[0].color = (escuro * .80, escuro * .92, escuro * 1.25, 1); rp.color_ramp.elements[1].position = .85; rp.color_ramp.elements[1].color = (1, 1, 1, 1)
        l.new(a.outputs["AO"], rp.inputs[0]); l.new(fonte, en[0]); l.new(rp.outputs[0], en[1]); fonte = next(o for o in mx.outputs if o.type == "RGBA")
    l.new(fonte, b.inputs["Base Color"])
    if luzpassa:
        tr = t.nodes.new("ShaderNodeBsdfTranslucent"); l.new(fonte, tr.inputs[0]); mi = t.nodes.new("ShaderNodeMixShader"); mi.inputs[0].default_value = luzpassa; out = next(x for x in t.nodes if x.type == "OUTPUT_MATERIAL")
        l.new(b.outputs[0], mi.inputs[1]); l.new(tr.outputs[0], mi.inputs[2]); l.new(mi.outputs[0], out.inputs[0])
    return m
PENA = mat("pena", (1, 1, 1), .72, spec=.25, atributo=True, luzpassa=.16)
FOLHA = mat("folha", (1, 1, 1), .5, spec=.4, atributo=True, luzpassa=.2)
MIOLO = mat("miolo", (.42, .44, .50), .9, spec=.1)
BICO = mat("bico", (.012, .011, .013), .28, spec=.7, verniz=.4, ao=0)
GARRA = mat("garra", (.010, .009, .011), .25, spec=.7, verniz=.5, ao=0)
PALPEBRA = mat("palpebra", (.018, .014, .012), .5, ao=0)
COURO = mat("couro", (.018, .010, .006), .46, spec=.5, verniz=.15, relevo=.012, cor2=(.105, .055, .028), esc=9, ao=.08)
RAIZ = mat("raiz", (.045, .026, .013), .72, relevo=.012, cor2=(.20, .125, .065), esc=16, ao=.06)
FERRO = mat("ferro", (.05, .045, .035), .4, relevo=.006, cor2=(.20, .16, .09), esc=14, ao=.05)
def olho_mat():
    """íris dourada com fibras, pupila grande e borda escura; o eixo do olhar é o +Z do objeto"""
    m = bpy.data.materials.new("olho"); m.use_nodes = True; t = m.node_tree; l = t.links; b = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = .22; b.inputs["Coat Weight"].default_value = 1.0; b.inputs["Coat Roughness"].default_value = .03
    co = t.nodes.new("ShaderNodeTexCoord"); s = t.nodes.new("ShaderNodeSeparateXYZ"); l.new(co.outputs["Object"], s.inputs[0])
    mt = lambda op, a, b_=None: (lambda n: ([l.new(a, n.inputs[0]) if not isinstance(a, float) else setattr(n.inputs[0], "default_value", a), None if b_ is None else (l.new(b_, n.inputs[1]) if not isinstance(b_, float) else setattr(n.inputs[1], "default_value", b_))], n.outputs[0])[1])((lambda n: (setattr(n, "operation", op), n)[1])(t.nodes.new("ShaderNodeMath")))
    raio = mt("SQRT", mt("ADD", mt("MULTIPLY", s.outputs[0], s.outputs[0]), mt("MULTIPLY", s.outputs[1], s.outputs[1])))
    fib = t.nodes.new("ShaderNodeTexNoise"); fib.inputs["Scale"].default_value = 5; an = t.nodes.new("ShaderNodeCombineXYZ"); l.new(mt("MULTIPLY", mt("ARCTAN2", s.outputs[1], s.outputs[0]), 3.0), an.inputs[0]); l.new(raio, an.inputs[1]); l.new(an.outputs[0], fib.inputs["Vector"])
    c = t.nodes.new("ShaderNodeValToRGB"); e = c.color_ramp.elements; e[0].position = 0; e[0].color = (.002, .002, .002, 1); e[1].position = 1; e[1].color = (.01, .006, .003, 1)
    for p, k in ((.40, (.002, .002, .002)), (.45, (.55, .20, .015)), (.60, (.95, .52, .04)), (.78, (.80, .36, .02)), (.88, (.10, .035, .005))): q = e.new(p); q.color = (*k, 1)
    l.new(mt("ADD", raio, mt("MULTIPLY", mt("SUBTRACT", fib.outputs[0], .5), .10)), c.inputs[0]); l.new(c.outputs[0], b.inputs["Base Color"]); l.new(c.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .22; return m
OLHO = olho_mat()

# ------------------------------------------------------------ malhas
def vazio(nome, pai=None, loc=(0, 0, 0)): o = bpy.data.objects.new(nome, None); sc.collection.objects.link(o); o.parent = pai; o.location = loc; return o
def malha(nome, v, f, m, pai=None, cor=None):
    v = np.asarray(v, "f4"); f = np.asarray(f, "i4"); me = bpy.data.meshes.new(nome); me.vertices.add(len(v)); me.vertices.foreach_set("co", v.ravel()); k = f.shape[1]
    me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.ravel()); me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(len(f), dtype="i4") * k)
    if cor is not None: at = me.color_attributes.new("cor", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", np.c_[np.asarray(cor, "f4"), np.ones(len(v), "f4")].ravel())
    me.update(calc_edges=True); me.validate(); me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool)); me.materials.append(m); o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o); o.parent = pai; return o
def some(o):
    for x in list(o.children): some(x)
    d = o.data; bpy.data.objects.remove(o, do_unlink=True)
    if d is not None and d.users == 0: bpy.data.meshes.remove(d)
def curva(pts, n):
    p = [np.array(x, float) for x in pts]; p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]; out = []; m = len(p) - 3
    for i in range(n):
        q = i / (n - 1) * m; k = min(m - 1, int(q)); t = q - k; a, b, c, d = p[k:k + 4]; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)
def tubo(pts, raios, m, pai, S=14, rug=.0, chato=1.0, cima=(0, 0, 1)):
    pts = np.asarray(pts, float); n = len(pts); d = np.gradient(pts, axis=0); d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9; u = np.cross(d, np.array(cima, float)); r = np.linalg.norm(u, axis=1); u[r < .05] = np.cross(d[r < .05], (1, 0, 0)); u /= np.linalg.norm(u, axis=1)[:, None]; w_ = np.cross(u, d)
    a = np.arange(S) * 2 * math.pi / S; q = u[:, None] * np.cos(a)[None, :, None] + w_[:, None] * np.sin(a)[None, :, None] * chato; R_ = np.asarray(raios, float)[:, None, None]
    if rug: R_ = R_ * (1 + rug * np.array([[noise.noise(V(pts[i] * 15 + q[i, j] * 1.7)) for j in range(S)] for i in range(n)])[..., None])
    v = (pts[:, None] + q * R_).reshape(-1, 3); v = np.r_[v, pts[:1], pts[-1:]]; f = [(i * S + j, i * S + (j + 1) % S, (i + 1) * S + (j + 1) % S, (i + 1) * S + j) for i in range(n - 1) for j in range(S)]
    f += [(n * S, (j + 1) % S, j, j) for j in range(0)]; return malha("tubo", v[:-2], f, m, pai)
def garra(b, d, cai, comp, r, m, pai, n=16):
    """bico e garra: cone que se curva para baixo"""
    t = np.linspace(0, 1, n)[:, None]; b, d, cai = (np.array(x, float) for x in (b, d, cai)); return tubo(b + d * comp * t * (1 - .25 * t * t) + cai * comp * t ** 2.2, r * (1 - t[:, 0]) ** .72 + .0008, m, pai, S=14)

class Penas:
    """junta milhares de penas numa malha só. Cada pena: base, direção, normal, comprimento, largura."""
    def __init__(s): s.v = []; s.f = []; s.c = []; s.n = 0
    def poe(s, B, D, N, L, W, nu=8, nv=5, cai=0.0, vinco=.25, dedo=0.0, fora=.5, manchas=None, claro=(.86, .85, .835), base=(.50, .53, .61), rng=None, mapa=None, tilt=0.0, raque=.0, ponta=6.0, varia=.12, desgaste=.05):
        B = np.asarray(B, float); n = len(B); un = lambda x: np.broadcast_to(np.asarray(x, float), (n, 3)); esc = lambda x: np.broadcast_to(np.asarray(x, float), (n,)); rng = rng or np.random.RandomState(1)
        D = un(D); D = D / np.linalg.norm(D, axis=1)[:, None]; N = un(N); N = N - D * (N * D).sum(1)[:, None]; N = N / (np.linalg.norm(N, axis=1)[:, None] + 1e-9); U = np.cross(D, N)
        L, W, cai, dedo, fora = map(esc, (L, W, cai, dedo, fora)); t = (1 - (1 - np.linspace(0, 1, nu)) ** 1.5)[None, :, None]; c = np.linspace(-1, 1, nv)[None, None, :]; g = lambda x: x[:, None, None]
        larg = np.minimum(1, .28 + t * 3.0) * np.sqrt(np.clip(1 - t ** ponta, 0, 1)); larg = np.maximum(larg, .02)
        lado = np.where(c < 0, 2 * g(fora), 2 * (1 - g(fora)))                                                                  # a barba de fora é mais estreita
        entalhe = 1 - g(dedo) * np.where(c < 0, .60 * sm(.36, .52, t), .52 * sm(.44, .66, t))                                      # pontas abertas como dedos
        roi = 1 + desgaste * np.sin(t * 34 + g(rng.rand(n) * 6.28) + c * 2) * np.abs(c)
        x = c * lado * larg * entalhe * roi * g(W) * .5; along = g(L) * (t - .13 * np.abs(c) ** 1.6 * t * g(W) / g(L) * .6)
        alt = -g(cai) * g(L) * t ** 2 - vinco * g(W) * .5 * (c ** 2) * larg + raque * np.exp(-(c / .16) ** 2) * (1 - t) - g(np.full(n, tilt)) * c
        P = g(B[:, 0])[..., None] * 0 + B[:, None, None, :] + D[:, None, None] * along[..., None] + U[:, None, None] * x[..., None] + N[:, None, None] * alt[..., None]
        if mapa is not None: P = mapa(P.reshape(-1, 3)).reshape(P.shape)
        tom = g(1 - varia * rng.rand(n)); m = sm(.0, .55, t) * np.ones_like(c); cor = (np.array(base) * (1 - m[..., None]) + np.array(claro) * m[..., None]) * tom[..., None]
        cor = cor * (1 - .10 * np.abs(c)[..., None] ** 3) * (1 - (.30 if raque else 0) * np.exp(-(c / .12) ** 2)[..., None])
        if manchas is not None: k = np.clip(manchas(t, c, n, rng), 0, 1)[..., None]; cor = cor * (1 - k) + np.array((.085, .080, .088)) * k
        i = np.arange(nu - 1)[:, None] * nv + np.arange(nv - 1)[None]; q = np.stack([i, i + 1, i + nv + 1, i + nv], -1).reshape(-1, 4); s.f.append((q[None] + (np.arange(n) * nu * nv)[:, None, None]).reshape(-1, 4) + s.n)
        s.v.append(P.reshape(-1, 3)); s.c.append(np.broadcast_to(cor, (n, nu, nv, 3)).reshape(-1, 3)); s.n += n * nu * nv
    def vira(s, pai, m=None): return malha("penas", np.concatenate(s.v), np.concatenate(s.f), m or PENA, pai, np.concatenate(s.c))

def barras(lugares, forca, larg=.050, prob=1.0):
    """faixas cinza atravessadas, partidas na raque, diferentes em cada pena"""
    def F(t, c, n, rng):
        k = 0; f = (forca * (.55 + .45 * rng.rand(n)) * (rng.rand(n) < prob))[:, None, None]
        for p in lugares:
            d = (p + .030 * (rng.rand(n) - .5))[:, None, None]; k = k + np.exp(-((t - d - .035 * np.abs(c)) / larg) ** 4) * sm(.06, .30, np.abs(c)) * (1 - .35 * np.abs(c) ** 4)
        return k * f
    return F
def pinta(prob, forca=.75, onde=.80, larg=.10):
    """uma mancha em meia-lua perto da ponta, só em algumas penas"""
    def F(t, c, n, rng):
        p = prob if np.isscalar(prob) else np.asarray(prob); return np.exp(-((t - onde + .10 * np.abs(c)) / larg) ** 4) * (1 - .55 * np.abs(c) ** 3) * (forca * (.6 + .4 * rng.rand(n)) * (rng.rand(n) < p))[:, None, None]
    return F

# ------------------------------------------------------------ o corpo
EIXO = [(-.86, 1.01, .075), (-.70, 1.00, .15), (-.48, .965, .245), (-.22, .915, .335), (.05, .870, .405), (.30, .870, .435), (.50, .915, .425), (.68, .97, .385), (.82, 1.02, .30), (.915, 1.05, .175), (.95, 1.06, .03)]      # y, altura do centro, raio
_y, _z, _r = (np.array(x) for x in zip(*EIXO))
def corpo(y): return np.interp(y, _y, _z), np.interp(y, _y, _r)
for _ in range(2):                                                # suaviza o perfil
    _yy = np.linspace(_y[0], _y[-1], 90); a, b = corpo(_yy); k = np.ones(7) / 7; _z = np.convolve(np.pad(a, 3, "edge"), k, "valid"); _r = np.convolve(np.pad(b, 3, "edge"), k, "valid"); _y = _yy
_r = np.where(_y > .46, np.minimum(_r, .438 * np.sqrt(np.clip(1 - ((_y - .46) / (_y[-1] - .46)) ** 2, 0, 1))), _r)      # o peito fecha redondo na frente
CAB = np.array((0, .775, 1.30)); FACE = RAD(12)                    # a cabeça olha para a frente e um pouco para cima
ZSELA = 1.285

def cabeca(pai, dz=0.0, fina=1):
    """cabeça com disco facial em coração, olhos dourados, sobrancelha pesada e bico curvo"""
    e = vazio("cabeca", pai, tuple(CAB + (0, 0, dz))); rng = np.random.RandomState(12); P = Penas(); rx, ry, rz = .350, .340, .335
    F = np.array((0, math.cos(FACE), math.sin(FACE))); H = np.array((1., 0, 0)); C = np.cross(H, F)                             # frente, lado e cima do rosto
    def borda(fi): return RAD(54) * (1 - .30 * np.exp(-(((fi - math.pi / 2 + math.pi) % (2 * math.pi) - math.pi) / .34) ** 2) + .02 * np.cos(2 * fi) - .10 * np.exp(-(((fi + math.pi / 2 + math.pi) % (2 * math.pi) - math.pi) / .5) ** 2))
    def ponto(a, fi, fundo=True):
        """ponto da cabeça: a = ângulo a partir do centro do rosto, fi = volta"""
        d = F * np.cos(a)[..., None] + (H * np.cos(fi)[..., None] + C * np.sin(fi)[..., None]) * np.sin(a)[..., None]; r = 1 / np.sqrt((d[..., 0] / rx) ** 2 + (d[..., 1] / ry) ** 2 + (d[..., 2] / rz) ** 2)
        if fundo: q = np.clip(a / borda(fi), 0, 1.2); r = r * (1 - .13 * (1 - sm(.55, 1.0, q)) + .018 * np.exp(-((q - 1.0) / .12) ** 2))   # o disco é fundo e a gola salta
        return d * r[..., None], d
    # miolo
    na, nf = 40, 64; A, Fi = np.meshgrid(np.linspace(.001, math.pi - .001, na), np.arange(nf) * 2 * math.pi / nf, indexing="ij"); v, _ = ponto(A, Fi); i = np.arange(na - 1)[:, None] * nf + np.arange(nf)[None]; j = np.arange(na - 1)[:, None] * nf + (np.arange(nf)[None] + 1) % nf
    malha("miolo", v.reshape(-1, 3) * .965, np.stack([i, j, j + nf, i + nf], -1).reshape(-1, 4), MIOLO, e)
    # penas da cabeça: nascem na gola e correm para a nuca
    n = 1700; k = np.arange(n) + .5; a = np.clip(np.arccos(1 - 2 * k / n) + .07 * (rng.rand(n) - .5), .01, 3.13); fi = (k * 2.399963 + .10 * (rng.rand(n) - .5)) % (2 * math.pi) - math.pi; ok = a > borda(fi) * 1.03; a, fi = a[ok], fi[ok]; b, d = ponto(a, fi); b2, _ = ponto(a + .05, fi); T = b2 - b; T[:, 2] -= .006 * sm(1.6, 2.6, a)
    N = d.copy(); topo = sm(.2, .9, d[:, 2]) * sm(.6, -.3, d[:, 1]); P.poe(b * .985, T / np.linalg.norm(T, axis=1)[:, None] + N * (.06 + .10 * rng.rand(len(a)))[:, None], N, .085 + .03 * rng.rand(len(a)) + .075 * sm(1.0, 2.2, a), .052 + .028 * sm(1.0, 2.2, a), nu=7, nv=5, rng=rng, manchas=pinta(.10 + .42 * topo, .62, .74, .13), cai=.05)
    # gola do disco: duas carreiras curtas, a de fora com a ponta escura
    for q, (kk, comp, cor, m_) in enumerate(((1.02, .070, (.80, .79, .78), pinta(.9, .62, .74, .22)), (.955, .058, (.72, .71, .70), pinta(.8, .7, .80, .18)))):
        n = 120; fi = np.arange(n) * 2 * math.pi / n + q * .026; a = borda(fi) * kk; b, d = ponto(a, fi); b2, _ = ponto(a + .06, fi); T = b2 - b; T /= np.linalg.norm(T, axis=1)[:, None]; P.poe(b + d * .004, T * .97 + d * .16, d - T * .15, comp * (.85 + .3 * rng.rand(n)), .036, nu=8, nv=5, rng=rng, claro=cor, manchas=m_, varia=.18)
    for q in range(5):                                              # queixo farto: tapa a fresta entre o disco e o peito
        n = 34; fi = -math.pi / 2 + np.linspace(-1.35, 1.35, n) * (.62 + .095 * q) + .04 * (rng.rand(n) - .5); a = borda(fi) * (.60 + .105 * q); b, d = ponto(a, fi); b2, _ = ponto(a + .06, fi); T = b2 - b; T /= np.linalg.norm(T, axis=1)[:, None]; P.poe(b + d * (.012 - .002 * q), T + d * (.34 - .06 * q) + np.c_[rng.rand(n) - .5, np.zeros((n, 2))] * .25, d, .100 + .03 * rng.rand(n), .040, nu=8, nv=5, rng=rng, cai=.10, varia=.16, manchas=pinta(.35, .5, .8, .12))
    # disco: raios finos em volta de cada olho
    OLHOS = []
    for s_ in (-1, 1):
        ao, fo = RAD(27.5), RAD(12) if s_ > 0 else math.pi - RAD(12); po, do = ponto(np.array([ao]), np.array([fo])); po, do = po[0], do[0]; OLHOS.append((po, do, s_)); lado = np.cross((0, 0, 1), do); lado /= np.linalg.norm(lado); alto = np.cross(do, lado)
        for anel, (r0, comp, q) in enumerate(((.072, .062, 46), (.098, .066, 60), (.128, .066, 72), (.158, .060, 84), (.188, .050, 96))):
            g_ = np.arange(q) * 2 * math.pi / q + anel * .05; d2 = lado * np.cos(g_)[:, None] + alto * np.sin(g_)[:, None]; b = po + d2 * (r0 + .022 * (rng.rand(q) - .5))[:, None]; dd = b / np.linalg.norm(b, axis=1)[:, None]; aa = np.arccos(np.clip(dd @ F, -1, 1)); ff = np.arctan2(dd @ C, dd @ H); dentro = (aa < borda(ff) * .97) & (dd[:, 0] * s_ > -.03); b, _ = ponto(aa, ff); b2p = b + d2 * .02; d3 = b2p / np.linalg.norm(b2p, axis=1)[:, None]; a3 = np.arccos(np.clip(d3 @ F, -1, 1)); f3 = np.arctan2(d3 @ C, d3 @ H); b3, _ = ponto(a3, f3); T = b3 - b; T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
            if dentro.sum(): P.poe((b + dd * .004)[dentro], (T + dd * .16)[dentro], dd[dentro], comp, .019, nu=6, nv=3, rng=rng, claro=(.80, .78, .76), base=(.44, .42, .43) if anel == 0 else (.50, .49, .51), varia=.22)
    # olhos
    for po, do, s_ in OLHOS:
        olhar = do * .72 + F * .55 + np.array((0, 0, .06)); olhar /= np.linalg.norm(olhar); R = .073; oc = po * .955 - do * .006
        bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=1); o = bpy.context.object; o.data.materials.append(OLHO); [setattr(p, "use_smooth", True) for p in o.data.polygons]; o.parent = e; o.scale = (R,) * 3; o.location = oc; o.rotation_mode = "QUATERNION"; o.rotation_quaternion = V(olhar).to_track_quat("Z", "Y")
        lado = np.cross((0, 0, 1), olhar); lado /= np.linalg.norm(lado); alto = np.cross(olhar, lado)
        g_ = np.linspace(0, 2 * math.pi, 40); anel = oc + olhar * R * .36 + (lado * np.cos(g_)[:, None] + alto * np.sin(g_)[:, None]) * R * .95; tubo(anel, np.full(40, .0085), PALPEBRA, e, S=8)
        fora_ = lado * np.sign(lado[0]) * s_                                                                                      # para o lado de fora do rosto
        # sobrancelha: penas brancas pesadas, baixas perto do bico
        for q, (sobe, comp) in enumerate(((.62, .070), (.80, .080), (1.0, .080))):
            u = np.linspace(-1.05, 1.15, 17)[:, None]; b = oc + olhar * R * (.86 - .25 * u ** 2 - .22 * q) + fora_ * R * 1.12 * u + alto * R * (sobe + .16 * u - .16 * u ** 2); P.poe(b, fora_ * (.55 + .5 * u) + alto * (.42 + .22 * u) + olhar * .22, olhar + alto * .8, comp, .030, nu=7, nv=3, rng=rng, claro=(.84, .83, .82), base=(.62, .62, .66), varia=.10)
    # bico, com cerdas brancas por cima
    pb, db = ponto(np.array([RAD(12)]), np.array([-math.pi / 2])); pb, db = pb[0], db[0]; baixo = -C
    garra(pb - db * .012, db * .72 + baixo * .52, baixo * .80 - db * .30, .185, .050, BICO, e); garra(pb + baixo * .028 - db * .012, db * .50 + baixo * .8, baixo * .3, .080, .030, BICO, e)
    for s_ in (-1, 1):
        u = np.linspace(0, 1, 26)[:, None]; b = pb + C * (.030 + .115 * u) + H * s_ * (.010 + .012 * u) + db * (.010 - .012 * u); P.poe(b, H * s_ * (.60 + .2 * u) - C * (.85 - .9 * u) + db * .42, db, .075, .015, nu=6, nv=3, rng=rng, claro=(.84, .83, .82), base=(.66, .66, .68), varia=.12)
        u = np.linspace(0, 1, 16)[:, None]; b = pb - C * (.00 + .085 * u) + H * s_ * (.034 + .010 * u); P.poe(b, H * s_ * .75 - C * .75 + db * .30, db, .070, .015, nu=6, nv=3, rng=rng, claro=(.80, .79, .78), base=(.55, .55, .58), varia=.12)
    P.vira(e); return e

def tronco(pai, abre):
    rng = np.random.RandomState(5); P = Penas(); ys = _y; z, r = corpo(ys); tubo(np.c_[ys * 0, ys - .045 * sm(.4, .9, ys), z], np.maximum(r * .955 - .02 * sm(.4, .7, ys), .001), MIOLO, pai, S=40)
    # penas do corpo, da cauda para o pescoço, cada carreira cobrindo a de trás
    fino = np.linspace(-.80, .945, 400); arco = np.r_[0, np.cumsum(np.hypot(np.diff(fino), np.diff(corpo(fino)[1])))]
    for i, y in enumerate(np.interp(np.linspace(0, arco[-1], 48), arco, fino)):
        pa = .05 * (1 - .88 * sm(.70, .93, y)); z, r = corpo(y); z2, r2 = corpo(y - pa); n = max(8, int(2 * math.pi * r / .050)); a = (np.arange(n) + .5 * (i % 2) + .3 * rng.rand(n)) * 2 * math.pi / n; d = np.c_[np.cos(a), a * 0, np.sin(a)]; b = np.c_[a * 0, np.full(n, y), np.full(n, z)] + d * r; b2 = np.c_[a * 0, np.full(n, y - pa), np.full(n, z2)] + d * r2; T = b2 - b; T /= np.linalg.norm(T, axis=1)[:, None]; inc = np.array((0, (r - r2) / pa * -1, 0)); N = d + inc; N /= np.linalg.norm(N, axis=1)[:, None]
        costas = sm(-.1, .6, d[:, 2]); P.poe(b, T + N * (.10 + .05 * rng.rand(n) + .10 * sm(.45, .7, y))[:, None] + np.c_[rng.rand(n) - .5, np.zeros((n, 2))] * .22, N, .150 + .045 * (1 - costas) + .02 * rng.rand(n) + .05 * sm(.4, .7, y), .092, nu=9, nv=5, rng=rng, cai=.06, vinco=.35, manchas=pinta(.08 + .30 * costas, .60, .78, .10), varia=.14)
    # penugem farta do peito e da barriga
    n = 420; y = -.45 + 1.0 * rng.rand(n); a = -math.pi / 2 + 1.25 * (rng.rand(n) * 2 - 1); z, r = corpo(y); d = np.c_[np.cos(a), a * 0, np.sin(a)]; P.poe(np.c_[a * 0, y, z] + d * r[:, None], np.c_[.35 * (rng.rand(n) - .5), np.full(n, -1.), np.full(n, -.10)] + d * .25, d, .19, .075, nu=9, nv=5, rng=rng, cai=-.10, vinco=.5, varia=.16)
    # cauda: doze penas em leque, abrindo na descida da asa
    n = 12; k = np.linspace(-1, 1, n); g_ = k * (RAD(17) + RAD(24) * abre); b = np.c_[.10 * k, np.full(n, -.72) + .03 * np.abs(k), 1.035 - .035 * np.abs(k) ** 2 - .004 * np.abs(k) * 6]
    P.poe(b, np.c_[np.sin(g_), -np.cos(g_), -.13 - .05 * np.abs(k)], np.c_[k * .25, k * 0, k * 0 + 1], .80 - .06 * np.abs(k), .165, nu=30, nv=9, rng=rng, cai=-.05, vinco=.10, raque=.007, fora=.5 - .14 * -k, manchas=barras((.46, .66, .85), .62), tilt=.004, varia=.08, ponta=14)
    for (cy, comp, q, h) in ((-.66, .36, 13, .030), (-.56, .30, 13, .050)):                                                      # coberteiras da cauda
        k = np.linspace(-1, 1, q); g_ = k * (RAD(16) + RAD(16) * abre); P.poe(np.c_[.13 * k, np.full(q, cy), 1.045 + h - .06 * k * k], np.c_[np.sin(g_), -np.cos(g_), -.16 - .02 * np.abs(k)], np.c_[k * .4, k * 0, k * 0 + 1], comp, .105, nu=12, nv=7, rng=rng, manchas=pinta(.4, .55, .80, .09), raque=.004)
    # escapulares: cobrem o encaixe da asa
    for s_ in (-1, 1):
        for fila in range(5):
            q = 10; u = np.linspace(0, 1, q) + .06 * (rng.rand(q) - .5); b = np.c_[s_ * (.19 + .055 * fila + .02 * u), .38 - .46 * u, 1.19 - .030 * fila - .02 * u + .012 * (3 - fila)]; P.poe(b, np.c_[s_ * (.30 + .10 * fila - .1 * u), -1 + 0 * u, -.05 - .06 * u], np.c_[s_ * (.25 + .12 * fila) + 0 * u, 0 * u, 1 + 0 * u], .27 + .055 * fila + .06 * rng.rand(q), .110, nu=12, nv=7, rng=rng, manchas=pinta(.45, .6, .78, .09), raque=.004, vinco=.3)
    # patas emplumadas, recolhidas para trás, com garras negras
    for s_ in (-1, 1):
        c = curva([(s_ * .17, .02, .60), (s_ * .185, -.14, .50), (s_ * .18, -.32, .455), (s_ * .18, -.42, .42)], 16); tubo(c, np.linspace(.115, .050, 16), MIOLO, pai)
        for i in range(0, 16): q = 14; a = np.arange(q) * 2 * math.pi / q + i * .2; r = .115 - .065 * i / 15; T = c[min(15, i + 1)] - c[max(0, i - 1)]; T /= np.linalg.norm(T); d = np.c_[np.cos(a), np.sin(a) * -T[2] * 0, np.sin(a)]; P.poe(c[i] + d * r * .95, T + d * .22, d, .105, .052, nu=7, nv=5, rng=rng, vinco=.4, varia=.15)
        for dx, dy, cy in ((-.050, -.115, 1), (0, -.135, 1), (.050, -.115, 1), (.02, .055, -.6)):
            p0 = c[-1]; p1 = p0 + (dx, dy * .62, -.050); p2 = p0 + (dx * 1.5, dy, -.095); D = curva([p0, p1, p2], 8); tubo(D, np.linspace(.036, .022, 8), MIOLO, pai, S=10)
            for i in range(0, 8, 2): q = 7; a = np.arange(q) * 2 * math.pi / q; d = np.c_[np.cos(a), a * 0, np.sin(a)]; T = (D[-1] - D[0]) / np.linalg.norm(D[-1] - D[0]); P.poe(D[i] + d * .026, T + d * .3, d, .050, .030, nu=5, nv=3, rng=rng)
            garra(D[-1], (D[-1] - D[-3]) / np.linalg.norm(D[-1] - D[-3]) + np.array((0, 0, -.1)), (0, .25 * cy, -.75), .115, .019, GARRA, pai)
    P.vira(pai)

def asa(s_, fa, pai):
    """asa desenhada aberta no plano (x para fora, y para a frente) e dobrada pelos ossos. fa: 0 = em cima, pi = embaixo"""
    sobe = max(0.0, -math.sin(fa)); desce = max(0.0, math.sin(fa)); dobra = sobe ** 1.2; a1 = .10 + .36 * math.cos(fa); a2 = -.02 + .52 * math.cos(fa - .80); fim = .30 * math.sin(fa) - .10
    X = np.linspace(-.3, 2.6, 300); ang = a1 + (a2 - a1) * sm(.42, 1.02, X) + fim * np.clip(X - .95, 0, 1.4); ang = np.where(X < .06, ang * sm(-.3, .06, X), ang); dx = X[1] - X[0]; C = np.cumsum(np.cos(ang)) * dx; Z = np.cumsum(np.sin(ang)) * dx; C -= np.interp(0, X, C); Z -= np.interp(0, X, Z); tor = .20 * math.sin(fa) + .05
    def mapa(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]; g = np.interp(x, X, ang); z = z - tor * y * sm(.1, 1.2, x); return np.c_[s_ * (.235 + np.interp(x, X, C) - np.sin(g) * z), .20 + y, 1.09 + np.interp(x, X, Z) + np.cos(g) * z]
    rng = np.random.RandomState(31); P = Penas(); OM = np.array((0, .06)); CO = np.array((.36 - .05 * dobra, -.05 - .05 * dobra)); PU = np.array((.80 - .16 * dobra, .15 + .03 * dobra)); gm = RAD(100 - 44 * dobra); MA = PU + .34 * np.array((math.sin(gm), -math.cos(gm)))
    def braco(u):
        """u de 0 (ombro) a 1 (punho) a 2 (ponta da mão)"""
        u = np.asarray(u, float); c = curva([(*OM, 0), (*CO, 0), (*PU, 0), (*MA, 0)], 61)[:, :2]; q = np.clip(np.where(u < 1, u * 40, 40 + (u - 1) * 20), 0, 60); return np.c_[np.interp(q, np.arange(61), c[:, 0]), np.interp(q, np.arange(61), c[:, 1])]
    esp = lambda u: .068 * (1 - .62 * np.asarray(u) / 2)          # grossura do braço
    def rem(u, dy, h): b = braco(u); return np.c_[b[:, 0], b[:, 1] + dy, np.full(len(b), h)]
    ind = lambda g_: np.c_[np.sin(g_), -np.cos(g_), 0 * g_]
    u = np.linspace(0, 2, 40); b = braco(u); tubo(mapa(np.c_[b, b[:, 0] * 0]), esp(u) * .9, MIOLO, pai, S=12, chato=.75)
    flex = -(.10 * math.sin(fa) + .05); fz = dict(rng=rng, mapa=mapa)
    # rêmiges primárias: dez, as de fora com a ponta em dedo
    n = 10; k = np.linspace(0, 1, n); g_ = RAD(27) + RAD(60) * k ** .92 + (RAD(4) + RAD(-40) * k - RAD(12)) * dobra * 1.0; comp = np.interp(k, [0, .35, .62, .82, 1], [.76, .92, 1.00, .95, .76]); b = rem(1.02 + .96 * k, -.02, -.010); b[:, 2] += .0035 * np.arange(n)
    P.poe(b, ind(g_), (0, 0, 1), comp, .185 - .022 * k, nu=44, nv=11, cai=flex * (.6 + .7 * k), vinco=.10, dedo=sm(.28, .62, k), fora=.36, raque=.010, manchas=barras((.40, .55, .70, .85), .68, .036), tilt=-.007, varia=.07, ponta=8, **fz)
    # secundárias e terciárias
    n = 15; k = np.linspace(0, 1, n); g_ = RAD(25) * (1 - k) ** 1.1 - RAD(9) * k ** 2 + RAD(-14) * dobra * (1 - k); comp = .74 - .05 * k + .02 * np.sin(k * 9); b = rem(1.0 - .96 * k, -.02, -.012); b[:, 2] -= .0030 * np.arange(n) - .02 * k
    P.poe(b, ind(g_), (0, 0, 1), comp, .175, nu=30, nv=9, cai=.04 + flex * .3, vinco=.12, fora=.40, raque=.009, manchas=barras((.52, .70, .88), .58, .045), tilt=-.008, varia=.08, ponta=14, **fz)
    # coberteiras de cima: grandes, médias e cinco carreiras miúdas que sobem até a borda da asa
    n = 11; k = np.linspace(0, 1, n); g_ = RAD(26) + RAD(60) * k + (RAD(-8) - RAD(38) * k) * dobra; P.poe(rem(1.0 + .92 * k, .0, .020), ind(g_), (0, 0, 1), .43 - .10 * k, .125, nu=16, nv=7, cai=.05, raque=.006, manchas=pinta(.6, .6, .84, .07), tilt=-.006, **fz)
    n = 17; k = np.linspace(0, 1, n); g_ = RAD(24) * (1 - k) - RAD(8) * k; P.poe(rem(1.0 - .98 * k, .0, .024), ind(g_), (0, 0, 1), .39 - .05 * k + .03 * rng.rand(n), .125, nu=16, nv=7, cai=.05, raque=.006, manchas=pinta(.65, .6, .84, .07), tilt=-.006, **fz)
    for fila, (dy, h, comp, larg, q, pr_) in enumerate(((-.005, .046, .27, .100, 26, .5), (.012, .060, .20, .082, 32, .45), (.028, .066, .165, .070, 36, .35), (.044, .064, .14, .062, 38, .25), (.060, .052, .12, .055, 40, .12), (.072, .030, .10, .050, 40, .05))):
        k = (np.arange(q) + .5 * (fila % 2) + .35 * (rng.rand(q) - .5)) / q; u = np.clip(1.92 * k, 0, 2); g_ = RAD(6) + RAD(66) * sm(.85, 1.9, u) - RAD(26) * dobra * sm(.9, 1.6, u) + RAD(14) * (rng.rand(q) - .5); P.poe(rem(u, dy, h) * (1, 1, 1) * np.c_[np.ones(q), np.ones(q), 1 - .45 * u / 2], ind(g_) + np.c_[0 * u, 0 * u, np.full(q, .02)], (0, 0, 1), comp * (1 - .25 * u / 2), larg, nu=11, nv=5, cai=.16, vinco=.32, manchas=pinta(pr_, .58, .80, .09), varia=.15, **fz)
    q = 44; u = np.linspace(0, 1.95, q); P.poe(rem(u, .072, .004), np.c_[.35 + 0 * u, -.9 + 0 * u, .35 + 0 * u], (0, .55, 1), .10, .052, nu=8, nv=5, cai=.35, vinco=.4, **fz); P.poe(rem(u, .066, -.018), np.c_[.35 + 0 * u, -.9 + 0 * u, -.35 + 0 * u], (0, .55, -1), .10, .052, nu=8, nv=5, cai=.35, vinco=.4, **fz)
    # álula: as três peninhas do polegar
    k = np.linspace(0, 1, 3); P.poe(rem(1.04 + .05 * k, .055, .050), ind(RAD(62) + RAD(14) * k - RAD(36) * dobra), (0, 0, 1), .26 - .04 * k, .062, nu=14, nv=5, raque=.004, manchas=pinta(.8, .6, .8, .08), **fz)
    # forro de baixo: branco e liso
    for (dy, h, comp, larg, q) in ((-.01, -.036, .40, .13, 24), (.012, -.050, .27, .10, 30), (.035, -.056, .18, .078, 34), (.056, -.042, .13, .060, 38)):
        k = np.arange(q) / q; u = 1.95 * k; g_ = RAD(4) + RAD(72) * sm(.85, 1.95, u) - RAD(30) * dobra * sm(.9, 1.6, u); P.poe(rem(u, dy, h) * np.c_[np.ones(q), np.ones(q), 1 - .4 * u / 2], ind(g_), (0, 0, -1), comp * (1 - .2 * u / 2), larg, nu=10, nv=5, cai=.05, vinco=.3, claro=(.74, .74, .76), **fz)
    P.vira(pai)

def sela(pai):
    """couro escuro, borda de raízes trançadas, musgo e folhas; cilha com fivela em volta do peito"""
    rng = np.random.RandomState(8); A = lambda u: -.27 + .54 * u                      # u: de trás para a frente; v: de um lado ao outro
    def S(u, v, h=0.0):
        y = A(u); z, r = corpo(y); g_ = (v - .5) * 2 * (1.02 - .30 * (2 * u - 1) ** 2); r = r + .050 + h + .095 * np.abs(2 * u - 1) ** 3.0 * np.exp(-(g_ / .55) ** 2); return np.stack([np.sin(g_) * r, y + 0 * g_, z + np.cos(g_) * r * .96], -1)
    nu, nv = 26, 40; U_, W_ = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing="ij"); i = np.arange(nu - 1)[:, None] * nv + np.arange(nv - 1)[None]; f = np.stack([i, i + 1, i + nv + 1, i + nv], -1).reshape(-1, 4)
    alm = .020 * np.abs(np.sin(W_ * math.pi * 5)) ** .5 * sm(0, .12, U_) * sm(1, .88, U_)                                        # gomos costurados
    malha("couro", S(U_, W_, alm).reshape(-1, 3), f, COURO, pai); malha("couro2", S(U_, W_, -.03).reshape(-1, 3), f, COURO, pai)
    def tranca(c, r, m=RAIZ, voltas=7.0):                                              # três raízes trançadas ao longo da curva
        n = len(c); d = np.gradient(c, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; meio = c.mean(0) - (0, 0, .5); N = c - meio; N -= d * (N * d).sum(1)[:, None]; N /= np.linalg.norm(N, axis=1)[:, None]; L_ = np.cross(d, N); t = np.linspace(0, 1, n)
        for k in range(3): g_ = t * voltas * 2 * math.pi + k * 2.0944; tubo(c + L_ * (np.sin(g_) * r * 1.15)[:, None] + N * (np.sin(2 * g_) * r * .55)[:, None], r * (.72 + .12 * np.sin(t * 40 + k)), m, pai, S=9, rug=.25)
    q = np.linspace(0, 1, 90); f1 = lambda u: S(np.full(90, u), q, .022); tranca(f1(.98), .019, voltas=9); tranca(f1(.02), .019, voltas=9)
    for v_ in (.0, 1.0): tranca(S(np.linspace(.02, .98, 60), np.full(60, v_), .012), .015, voltas=5)
    for y0, r0 in ((.17, .026), (-.16, .022)):                                                                                    # cilhas
        g_ = np.linspace(0, 2 * math.pi, 90); z, r = corpo(y0); c = np.c_[np.sin(g_) * (r + .040), np.full(90, y0), z + np.cos(g_) * (r + .040) * .97]; tubo(c, np.full(90, r0), COURO, pai, S=10, chato=.45, rug=.1, cima=(0, 1, 0))
    for s_ in (-1, 1):                                                                                                            # raízes soltas que descem da sela
        for k in range(3): y0 = -.20 + .19 * k + .03 * rng.rand(); z, r = corpo(y0); a = 1.0; c = curva([S((y0 + .27) / .54, .5 + s_ * .49, .02), np.array((s_ * (r + .05) * math.sin(1.32), y0 + .03 * (rng.rand() - .5), z + (r + .05) * math.cos(1.32))), np.array((s_ * (r + .055) * math.sin(1.62), y0 + .07 * (rng.rand() - .5), z + (r + .05) * math.cos(1.62)))], 18); tubo(c, np.linspace(.014, .003, 18), RAIZ, pai, S=8, rug=.3)
    # musgo e folhas
    M = Penas(); n = 5200; bordas = rng.rand(n); u = np.where(bordas < .5, np.where(rng.rand(n) < .5, .03, .97) + .05 * (rng.rand(n) - .5), rng.rand(n)); v_ = np.where(bordas < .5, rng.rand(n), np.where(rng.rand(n) < .5, .02, .98) + .06 * (rng.rand(n) - .5)); falha = np.array([noise.noise(V((a * 5, b * 6, 3))) for a, b in zip(u, v_)]) > -.05; u, v_ = u[falha], v_[falha]; b = S(np.clip(u, 0, 1), np.clip(v_, 0, 1), .018); d = rng.rand(len(b), 3) - .5; d[:, 2] += .55
    M.poe(b, d, rng.rand(len(b), 3) - .5, .034, .012, nu=4, nv=3, rng=rng, claro=(.115, .165, .035), base=(.020, .035, .010), varia=.45)
    n = 34; bordas = rng.rand(n); u = np.where(bordas < .6, np.where(rng.rand(n) < .5, .0, 1.0), rng.rand(n)); v_ = np.where(bordas < .6, .04 + .92 * rng.rand(n), np.where(rng.rand(n) < .5, 0.0, 1.0)); b = S(u, v_, .030); N = b - np.array((0, 0, .87)) * (1, 0, 1) - np.c_[0 * u, b[:, 1], 0 * u]; N /= np.linalg.norm(N, axis=1)[:, None]; d = np.c_[(v_ - .5) * 1.2 + .5 * (rng.rand(n) - .5), (u - .5) * 1.7 + .6 * (rng.rand(n) - .5), -.45 + .5 * rng.rand(n)]
    M.poe(b, d + N * .35, N, .075 + .035 * rng.rand(n), .046, nu=9, nv=5, rng=rng, cai=.22, vinco=-.35, ponta=2.2, claro=(.085, .125, .034), base=(.030, .050, .014), varia=.45, raque=.003); M.vira(pai, FOLHA)

# ------------------------------------------------------------ grupos
def luzes():
    luz(205, (1, .945, .85), (-2.6, -2.6, 4.2), .9); luz(105, (.55, .68, 1), (2.6, 2.6, 2.9), 1.4); luz(16, (.70, .78, 1), (2.2, -3.0, .4), 2.0)
if "coruja" in GRUPOS or "corujaf" in GRUPOS:
    luzes(); mira(1.02, 4.70)
    for q in range(8):
        if SO is not None and not any(c == q for _, c in SO): continue
        if all(os.path.exists(os.path.join(SAIDA, "%s_%02d_%02d.png" % (g, d, q))) for g in GRUPOS if g[:3] == "cor" for d in range(8)): continue
        fa = 2 * math.pi * q / 8; e = vazio("eixo"); tronco(e, .5 + .5 * math.sin(fa - .4)); cabeca(e, .014 * math.cos(fa - .5)); sela(e); [asa(s_, fa, e) for s_ in (-1, 1)]
        for d in range(8):
            e.rotation_euler = (0, 0, RAD(-d * 45 - 90))
            if "coruja" in GRUPOS: cam.data.clip_end = 100; foto("coruja", d, q)
            if "corujaf" in GRUPOS: cam.data.clip_end = 8 - .34; foto("corujaf", d, q)                                            # a câmera só vê o que está antes de quem monta
        some(e); print("batida", q, flush=True)
cam.data.clip_end = 100
if "pena" in GRUPOS:                                              # linha = tipo de pena, coluna = giro no ar
    luz(26, (1, .95, .88), (-1.2, -2.0, 2.6), .8, (0, 0, 0)); luz(22, (.55, .68, 1), (1.4, 1.6, 1.4), .8, (0, 0, 0)); mira(0, 1.10)
    for l, (comp, larg, nu, m, cai, dedo) in enumerate(((1.0, .19, 60, barras((.42, .60, .78), .75, .05), -.14, .45), (.90, .20, 60, barras((.55, .75), .6, .05), .22, 0), (.78, .19, 60, pinta(1, .7, .82, .08), .34, 0), (.62, .20, 50, None, .50, 0))):
        for c in range(8):
            e = vazio("eixo"); P = Penas(); P.poe([(0, -comp / 2, 0)], (0, 1, 0), (0, 0, 1), comp, larg, nu=nu, nv=11, cai=cai, vinco=.22, dedo=dedo, fora=.40, raque=.014, manchas=m, rng=np.random.RandomState(l + 2), desgaste=.012, claro=(.86, .855, .85), ponta=7); q = 40; u = np.linspace(0, .22, q); P.poe(np.c_[0 * u, -comp / 2 + comp * u, 0 * u], np.c_[np.where(np.arange(q) % 2, 1, -1) + 0 * u, .55 + 0 * u, .5 * np.sin(np.arange(q) * 2.4)], (0, 0, 1), larg * (.34 + 1.1 * u), .016, nu=8, nv=3, cai=-.3, rng=np.random.RandomState(4)); P.vira(e)
            tubo([(0, -comp / 2 - .10 + .11 * i / 5, -.004) for i in range(6)], np.linspace(.004, .010, 6), MIOLO, e, S=8); e.rotation_mode = "ZYX"; e.rotation_euler = (RAD(28 * math.sin(c * .785)), RAD(c * 45 + 18), RAD(-32 + 14 * math.cos(c * .785))); foto("pena", l, c); some(e)
if "icone" in GRUPOS:                                             # a cabeça de três quartos, com luar por trás
    luz(20, (1, .93, .82), (-1.6, -2.2, 2.9), .6, (0, 0, 1.2)); luz(60, (.45, .62, 1), (1.5, 1.6, 2.3), .7, (0, 0, 1.2)); mira(1.29, .90, 10); e = vazio("eixo"); tronco(e, .3); cabeca(e); e.rotation_euler = (0, 0, RAD(180 + 24)); e.location = (-.315, .708, 0); foto("icone", 0, 0)
print("FEITO", flush=True)
