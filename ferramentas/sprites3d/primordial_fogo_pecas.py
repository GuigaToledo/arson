# Peças 3D das primordiais de Fogo: pálpebras do Olho da Ruína, Relógio Derretido (mostrador, engrenagens,
# ponteiros) e o espírito ancestral de fogo. Uso:
#   blender -b --factory-startup --python primordial_fogo_pecas.py -- <saida> <olho|relogio|rodas|espirito> [px] [amostras] [so_quadro]
# espirito: mapas, não cor (R = relevo, G = contorno, B = olhos e metal); a cor de fogo vem do shader.
import os, sys, math, random
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.append(AQUI)
exec(open(os.path.join(AQUI, "floresta_pecas.py"), encoding="utf-8").read().split("# ------------------------------------------------------------------ raiz-broca")[0])
R_ = random.Random(5)

def rocha(nome, tons, brasa, esc=3.0, forca=6.0, rug=.6, metal=0.):
    """rocha/metal queimado com fendas de lava (brasa = largura da fenda; 0 = sem)"""
    mt = material(nome, tons, esc, .05, rug=rug); nt = mt.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Metallic"].default_value = metal
    if brasa > 0:
        tc = nt.nodes.new("ShaderNodeTexCoord"); n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = esc * .9
        nt.links.new(tc.outputs["Object"], n.inputs["Vector"])
        mx = nt.nodes.new("ShaderNodeVectorMath"); mx.operation = "MULTIPLY_ADD"; mx.inputs[1].default_value = (.35, .35, .35)
        nt.links.new(n.outputs[1], mx.inputs[0]); nt.links.new(tc.outputs["Object"], mx.inputs[2])
        vo = nt.nodes.new("ShaderNodeTexVoronoi"); vo.feature = "DISTANCE_TO_EDGE"; vo.inputs["Scale"].default_value = esc * .75
        nt.links.new(mx.outputs[0], vo.inputs["Vector"])
        rp = nt.nodes.new("ShaderNodeValToRGB"); e = rp.color_ramp.elements
        e[0].position = 0; e[0].color = (1, .55, .10, 1); e[1].position = brasa; e[1].color = (0, 0, 0, 1); x = e.new(brasa * .45); x.color = (.9, .12, .01, 1)
        nt.links.new(vo.outputs["Distance"], rp.inputs[0]); nt.links.new(rp.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = forca
    return mt

# ------------------------------------------------------------------ pálpebras de rocha em escamas
def escama(v, f, idx, c, d, comp, larg, alt, tom, lado=Vector((0, 1, 0))):
    """lasca pontuda com quilha: c = base, d = rumo (plano XZ), sobe em direção à câmera (-Y)"""
    n = Vector((0, -1, 0)); d = (d + n * .38).normalized(); s = d.cross(n).normalized(); n = s.cross(d).normalized()
    if n.y > 0: n = -n
    b = len(v); perfil = ((-.30, .55, .2), (0, .95, .75), (.35, 1., 1.), (.68, .62, .75), (1.0, .03, .12))
    for t, w, h in perfil:
        j = larg * w * R_.uniform(.88, 1.12)
        v.extend([c + d * comp * t - s * j, c + d * comp * t - s * j * .45 + n * alt * h * .7, c + d * comp * t + n * alt * h * 1.15 + s * larg * .06,
                  c + d * comp * t + s * j * .5 + n * alt * h * .6, c + d * comp * t + s * j, c + d * comp * t - n * alt * .5])
    for i in range(4):
        for k in range(6):
            a, q = b + i * 6 + k, b + i * 6 + (k + 1) % 6; f.append((a, q, q + 6, a + 6)); idx.append(tom)

def olho():
    for q, o in enumerate((0., .12, .26, .42, .58, .74, .88, 1.)):
        if SO and "%02d" % q != SO: continue
        global R_; R_ = random.Random(5)
        sc = palco((0, 0, .06), 3.7, PX, PX * 2 // 3, 0)
        m = [rocha("a", ((.006, .004, .005), (.030, .020, .022), (.13, .085, .075)), .020, 2.3, 4.), rocha("b", ((.012, .006, .007), (.055, .030, .028), (.22, .13, .10)), 0),
             rocha("c", ((.03, .012, .008), (.14, .06, .035), (.40, .22, .13)), 0)]
        v, f, ix = [], [], []; ve, fe = [], []
        for sg in (1, -1):
            larg = 1.18; W = lambda u: max(0., 1 - abs(u) ** 2.1)
            borda = lambda u: Vector((u * larg, 0, sg * ((.50 if sg > 0 else .40) * o * W(u) ** .75 + .012) + .10 * u * abs(u)))
            fora = lambda u: Vector((u * larg * 1.05, .22, sg * ((.80 if sg > 0 else .62) * W(u * .97) ** .62 + .03) + .10 * u * abs(u)))
            N = 25; F = 7
            for r in range(F, -1, -1):          # de fora para dentro: a fileira de dentro fica por cima
                for i in range(N):
                    u = -1 + 2 * (i + (.5 if r % 2 else 0) + R_.uniform(-.2, .2)) / (N - 1)
                    if abs(u) > 1.0: continue
                    t = r / F; a, b = borda(u), fora(u); p = a.lerp(b, t) + Vector((0, -.34 * math.sin(math.pi * min(1, .25 + t * .7)) * (.45 + .55 * W(u)), 0))
                    rumo = Vector((u * 1.15, 0, sg * (.75 + .25 * W(u)))) .normalized()
                    vao = (b - a).length / F; tam = (.15 + .10 * W(u) + .05 * t) * R_.uniform(.8, 1.25)
                    escama(v, f, ix, p, rumo, tam * (1.25 if r == F else 1.), .068 * R_.uniform(.85, 1.25), .035 + .02 * t, 0 if R_.random() < .55 else 1)
            pts = [borda(-1 + 2 * i / 60) + Vector((0, -.16 * W(-1 + 2 * i / 60) - .10, 0)) for i in range(61)]     # beira grossa
            b0 = len(f); tubo(v, f, pts, [.022 + .030 * W(-1 + 2 * i / 60) ** .5 for i in range(61)], 10, .5, sg * 3.); ix += [2] * (len(f) - b0)
            for i in range(15):                    # cílios de chifre, varridos para fora
                u = -.93 + 1.86 * i / 14; c = borda(u) + Vector((0, -.16 * W(u) - .13, .02 * sg)); L = (.20 + .16 * W(u)) * R_.uniform(.8, 1.2) * (1. if sg > 0 else .72)
                d = Vector((u * 1.1, -.35, sg * .9)).normalized(); cv = Vector((u * .8, .25, sg * -.1)); pp = [c + d * L * s / 8 + cv * L * .35 * (s / 8) ** 2 for s in range(9)]
                b0 = len(f); tubo(v, f, pp, [.030 * (1 - s / 8) ** .75 + .001 for s in range(9)], 7); ix += [2] * (len(f) - b0)
        for sx in (-1, 1):                          # cantos: garras compridas
            for k in range(5):
                a = (-.5 + k * .25) * 1.5; c = Vector((sx * 1.08, -.05, .10 * sx)); L = (.42, .30, .52, .30, .38)[k]
                d = Vector((sx * math.cos(a), -.1, math.sin(a) + .10 * sx)); pp = [c + d * L * s / 10 + Vector((0, 0, (.10 if sx > 0 else -.10) * (s / 10) ** 2)) for s in range(11)]
                b0 = len(f); tubo(v, f, pp, [.052 * (1 - s / 10) ** .7 + .001 for s in range(11)], 8, .4, k); ix += [2] * (len(f) - b0)
        objeto("palp", v, f, m, ix, False)
        luz((1, .82, .70), 90, (-2.2, -3.2, 3), 1.6, (0, 0, 0)); luz((1, .30, .06), 60, (1.8, 1.4, 1.8), 1., (0, 0, 0)); luz((1, .25, .04), 45, (0, 1.2, -1.8), 1.4, (0, 0, 0))
        if o > .05: luz((1, .42, .08), 42 * o, (0, -.75, 0), .5, (0, 0, 0)); luz((1, .35, .05), 60 * o, (0, .5, 0), .7, (0, -1, 0))
        foto(sc, "olho_%02d" % q)

# ------------------------------------------------------------------ relógio
def anel_mesh(v, f, r0, r1, z0, z1, n=360, onda=None, chanfro=.02):
    b = len(v); per = ((r0, z0), (r0, z1 - chanfro), (r0 + chanfro, z1), (r1 - chanfro, z1), (r1, z1 - chanfro), (r1, z0))
    for i in range(n):
        a = TAU * i / n; k = onda(a) if onda else 0
        for j, (r, z) in enumerate(per):
            rr = r + (k if j >= 3 else 0); zz = z - (min(z, k * .9) if j == 4 else min(z * .5, k * .35) if j == 3 else 0); v.append(Vector((rr * math.cos(a), rr * math.sin(a), max(zz, 0.004 if j not in (0, 5) else 0))))
    for i in range(n):
        for j in range(6):
            q = (j + 1) % 6; k = (i + 1) % n; f.append((b + i * 6 + j, b + i * 6 + q, b + k * 6 + q, b + k * 6 + j))

def metais():
    return (rocha("bronze", ((.035, .012, .006), (.20, .085, .030), (.62, .33, .12)), 0, 2.2, rug=.36, metal=.85),
            rocha("ferro", ((.006, .005, .006), (.035, .024, .022), (.16, .095, .065)), .028, 2.0, 5., rug=.5, metal=.6),
            material("aceso", None, 1, 0, brilho=((1, .30, .035), 1.6)))

def letra(txt, fonte, tam, alt, mt):
    c = bpy.data.curves.new("t", "FONT"); c.body = txt; c.font = fonte; c.size = tam; c.extrude = alt; c.align_x = "CENTER"; c.align_y = "CENTER"
    c.materials.append(mt); o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); return o

def relogio():
    """mostrador inteiro já na câmera isométrica; o miolo é vazado (lava e engrenagens vêm no shader)"""
    sc = palco((0, 0, 0), 2.9, PX, PX * 5 // 8, 30); br, fe, ac = metais()
    pingos = [(R_.uniform(0, TAU), R_.uniform(.05, .20), R_.uniform(.03, .09)) for _ in range(26)]
    onda = lambda a: sum(h * math.exp(-(((a - c + math.pi) % TAU - math.pi) / w) ** 2) for c, h, w in pingos)
    v, f = [], []; anel_mesh(v, f, .98, 1.14, 0, .10, 720, onda, .03); anel_mesh(v, f, .60, .655, 0, .10, 360, None, .015); objeto("aro", v, f, [br])
    v, f = [], []; anel_mesh(v, f, .65, .985, 0, .055, 360, None, .01); objeto("face", v, f, [fe], liso=False)
    v, f = [], []
    for i in range(60):       # minutos
        a = TAU * i / 60; g = i % 5 == 0; c = Vector((math.cos(a), math.sin(a), 0)); s = Vector((-c.y, c.x, 0)); w = .013 if g else .006; b = len(v)
        for z in (.05, .072):
            for r, q in ((.925 if not g else .90, -1), (.965, -1), (.965, 1), (.925 if not g else .90, 1)): v.append(c * r + s * w * q + Vector((0, 0, z)))
        f += [(b + 4, b + 5, b + 6, b + 7)] + [(b + j, b + (j + 1) % 4, b + 4 + (j + 1) % 4, b + 4 + j) for j in range(4)]
    objeto("min", v, f, [ac], liso=False)
    fo = bpy.data.fonts.load("C:/Windows/Fonts/timesbd.ttf")
    for i, t in enumerate(("XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI")):
        a = math.pi / 2 - TAU * i / 12; o = letra(t, fo, .27, .010, ac); o.location = (.775 * math.cos(a), .775 * math.sin(a), .065); o.rotation_euler = (0, 0, a - math.pi / 2)
    v, f = [], []             # ornamento: volutas e garras segurando o aro
    for i in range(12):
        a = TAU * (i + .5) / 12
        for sg in (-1, 1):
            pp = [];
            for k in range(26):
                s = k / 25; an = a + sg * (.015 + .115 * math.sin(s * 3.0)); r = 1.02 + .13 * s - .06 * s * s + .015 * math.sin(s * 9); pp.append(Vector((r * math.cos(an), r * math.sin(an), .105 + .02 * math.sin(s * math.pi))))
            tubo(v, f, pp, [.017 * (1 - .65 * k / 25) for k in range(26)], 8)
        pp = [Vector(((1.02 + .30 * s) * math.cos(a), (1.02 + .30 * s) * math.sin(a), .12 + .13 * math.sin(s * 2.6) - .12 * s * s)) for s in [k / 12 for k in range(13)]]
        tubo(v, f, pp, [.040 * (1 - k / 12) ** .7 + .002 for k in range(13)], 9)
    objeto("orn", v, f, [br])
    luz((1, .80, .60), 60, (-3, 2, 4), 1.6, (0, 0, 0)); luz((1, .34, .06), 35, (0, 0, .9), .9, (0, 0, 0)); luz((1, .3, .05), 40, (3, 2, 1), 2, (0, 0, 0))
    foto(sc, "relogio_00")

def engrenagem(n, r, raios, mats, grossa=.12):
    br, fe, ac = mats; v, f = [], []; NA = n * 8; per = []
    for i in range(NA):
        k = (i % 8) / 8; d = 1. if .20 < k < .55 else 0. if k > .72 or k < .05 else .75; per.append(r * (1 + .115 * (d - .5)))
    b = 0
    for z in (0, grossa):
        for i in range(NA): a = TAU * i / NA; v.append(Vector((per[i] * math.cos(a), per[i] * math.sin(a), z)))
        for i in range(NA): a = TAU * i / NA; v.append(Vector((r * .74 * math.cos(a), r * .74 * math.sin(a), z)))
    for i in range(NA):
        k = (i + 1) % NA; f += [(i, k, 2 * NA + k, 2 * NA + i), (NA + k, NA + i, 3 * NA + i, 3 * NA + k), (2 * NA + i, 2 * NA + k, 3 * NA + k, 3 * NA + i)]
    objeto("d", v, f, [br], liso=False)
    v, f = [], []; anel_mesh(v, f, r * .76, r * .80, 0, grossa + .025, 200, None, .008); anel_mesh(v, f, r * .10, r * .24, 0, grossa + .05, 120, None, .02); objeto("e", v, f, [fe])
    v, f = [], []
    for i in range(raios):
        a = TAU * i / raios
        for sg in (-1, 1):
            pp = [Vector(((r * (.18 + .60 * s)) * math.cos(a + sg * .34 * math.sin(s * math.pi)), (r * (.18 + .60 * s)) * math.sin(a + sg * .34 * math.sin(s * math.pi)), grossa * .6)) for s in [k / 16 for k in range(17)]]
            tubo(v, f, pp, [r * .042] * 17, 8)
        c = Vector((r * .87 * math.cos(a), r * .87 * math.sin(a), grossa)); tubo(v, f, [c, c + Vector((0, 0, .03))], [r * .035, r * .025], 10)
    objeto("r", v, f, [br])
    v, f = [], []; anel_mesh(v, f, r * .80, r * .815, 0, grossa + .012, 200, None, .004); objeto("g", v, f, [ac])

def rodas():
    """vistas de cima (o shader deita, gira e empilha): 0-2 engrenagens, 3 ponteiro grande, 4 pequeno"""
    for q, (n, raios) in enumerate(((24, 6), (16, 5), (11, 4))):
        sc = palco((0, 0, 0), 2.2, PX, PX, 90); engrenagem(n, 1., raios, metais()); luz((1, .85, .7), 45, (-.8, .8, 4), 3, (0, 0, 0)); luz((1, .4, .1), 18, (0, 0, 1.2), .4, (0, 0, 0)); foto(sc, "rodas_%02d" % q)
    for q, (L, w) in enumerate(((1.0, .085), (.72, .115))):
        sc = palco((0, 0, 0), 2.2, PX, PX, 90); br, fe, ac = metais(); v, f = [], []; g = []
        for sg in (-1, 1):         # lâmina vazada, ponta de lança e arabesco
            pp = [Vector((sg * w * math.sin(s * math.pi) ** .8 * (1 - .3 * s), -.10 + (L * .72) * s, .05)) for s in [k / 30 for k in range(31)]]; tubo(v, f, pp, [.024 - .008 * k / 30 for k in range(31)], 9)
            pp = [Vector((sg * (.13 * math.sin(s * 2.4) + .02), L * .66 + .15 * s - .09 * math.sin(s * 3.6), .05)) for s in [k / 24 for k in range(25)]]; tubo(v, f, pp, [.022 * (1 - .6 * k / 24) for k in range(25)], 9)
        tubo(v, f, [Vector((0, L * .60 + (L * .42) * s, .05)) for s in [k / 14 for k in range(15)]], [.055 * math.sin(math.pi * min(1, .12 + s * .88)) ** .8 * (1 - .4 * s) + .003 for s in [k / 14 for k in range(15)]], 10)
        tubo(v, f, [Vector((0, -.34 + .30 * k / 8, .05)) for k in range(9)], [.02 + .035 * math.sin(math.pi * k / 8) for k in range(9)], 10)
        anel_mesh(v, f, .045, .115, 0, .10, 100, None, .02); objeto("p", v, f, [br])
        v, f = [], []; tubo(v, f, [Vector((0, -.05 + L * .62 * k / 10, .045)) for k in range(11)], [.012] * 11, 8); objeto("fio", v, f, [ac])
        luz((1, .85, .7), 45, (-.8, .8, 4), 3, (0, 0, 0)); foto(sc, "rodas_%02d" % (3 + q))

# ------------------------------------------------------------------ espírito ancestral
def espirito():
    sc = palco((0, 0, 0), 1, PX, PX, 0)
    import rig
    R = rig.carregar(); arm, body = R.arm, R.body; bpy.context.view_layer.update()
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o is not body: o.hide_render = True
    A = arm.matrix_world; B = {b.name: (A @ b.head_local, A @ b.tail_local) for b in arm.data.bones}
    nomes = {g.index: g.name for g in body.vertex_groups}; mw = body.matrix_world; mi = mw.inverted()
    gros = {"upperarm": 1.3, "lowerarm": 1.75, "hand": 1.45, "clavicle": 1.35, "spine_03": 1.28, "spine_02": 1.12, "spine_01": .98, "neck_01": 1.7, "Head": .98, "thumb": 1.35, "index": 1.35, "middle": 1.35, "ring": 1.35, "pinky": 1.35}
    novo = []
    for vt in body.data.vertices:
        p = mw @ vt.co; s = Vector((0, 0, 0)); t = 0
        for g in vt.groups:
            nm = nomes[g.group]; k = next((x for c, x in gros.items() if nm.startswith(c)), 1.); a, b = B.get(nm, (p, p)); ab = b - a
            c = a + ab * (max(0, min(1, (p - a).dot(ab) / ab.length_squared)) if ab.length_squared > 1e-9 else 0); s += (c + (p - c) * k) * g.weight; t += g.weight
        novo.append(mi @ (s / t) if t else vt.co.copy())
    for vt, c in zip(body.data.vertices, novo): vt.co = c
    if body.data.shape_keys: body.shape_key_clear()
    alt = max((mw @ c).z for c in novo); print("altura", alt, "cabeca", B["Head"], "ombro", B["upperarm_l"], "mao", B["hand_l"])

    def mapa(nome, azul, normal=None):
        mt = bpy.data.materials.new(nome); mt.use_nodes = True; nt = mt.node_tree; nt.nodes.clear(); N = nt.nodes.new
        ge = N("ShaderNodeNewGeometry"); nor = ge.outputs["Normal"]
        if normal:
            im = N("ShaderNodeTexImage"); im.image = bpy.data.images.load(normal); im.image.colorspace_settings.name = "Non-Color"; nm = N("ShaderNodeNormalMap"); nm.inputs[0].default_value = 1.6
            nt.links.new(im.outputs[0], nm.inputs["Color"]); nor = nm.outputs[0]
        d = N("ShaderNodeVectorMath"); d.operation = "DOT_PRODUCT"; d.inputs[1].default_value = Vector((-.55, -.45, .75)).normalized(); nt.links.new(nor, d.inputs[0])
        mr = N("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = -.35; nt.links.new(d.outputs["Value"], mr.inputs[0])
        ao = N("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .12; nt.links.new(nor, ao.inputs["Normal"])
        mu = N("ShaderNodeMath"); mu.operation = "MULTIPLY"; nt.links.new(mr.outputs[0], mu.inputs[0]); nt.links.new(ao.outputs["AO"], mu.inputs[1])
        lw = N("ShaderNodeLayerWeight"); lw.inputs[0].default_value = .42; nt.links.new(nor, lw.inputs["Normal"])
        cc = N("ShaderNodeCombineColor"); nt.links.new(mu.outputs[0], cc.inputs[0]); nt.links.new(lw.outputs["Facing"], cc.inputs[1]); cc.inputs[2].default_value = azul
        em = N("ShaderNodeEmission"); nt.links.new(cc.outputs[0], em.inputs[0]); ou = N("ShaderNodeOutputMaterial"); nt.links.new(em.outputs[0], ou.inputs[0]); return mt
    pele = mapa("pele", 0., os.path.join(rig.Q, "male_n.jpg")); metal = mapa("metal", .45); pelo = mapa("pelo", .2); aceso = mapa("olhos", 1.)
    for i in range(len(body.data.materials)): body.data.materials[i] = pele
    bm = bmesh.new(); bm.from_mesh(body.data); bmesh.ops.delete(bm, geom=[x for x in bm.verts if (mw @ x.co).z < .86 and abs((mw @ x.co).x) < .32], context="VERTS"); bm.to_mesh(body.data); bm.free()

    def prende(nome, v, f, mt, osso, liso=True):
        o = objeto(nome, v, f, [mt], liso=liso); g = o.vertex_groups.new(name=osso); g.add(range(len(v)), 1., "REPLACE"); m = o.modifiers.new("a", "ARMATURE"); m.object = arm; return o
    H = B["Head"][0]; topo = Vector((0, H.y, alt)); cz = (H.z + alt) / 2 + .02; frente = min((mw @ c).y for c in novo if (mw @ c).z > H.z + .05); cen = Vector((0, (frente + H.y) / 2 + .02, cz))
    raio = (alt - H.z) * .5
    v, f = [], []                                   # chifres de carneiro
    for sg in (-1, 1):
        pp, rr = [], []
        for k in range(49):
            s = k / 48; a = 1.9 - s * 5.4; r = .19 * (1 - .52 * s); pp.append(cen + Vector((sg * (raio * .62 + .10 + .20 * s), .06 - r * math.cos(a) * .95 - .02, .07 + r * math.sin(a) * 1.05 - .10 * s))); rr.append((.066 * (1 - s) ** .62 + .004) * (1 + .10 * math.sin(s * 95)))
        tubo(v, f, pp, rr, 14, .12, sg)
    prende("chifre", v, f, metal, "Head")
    v, f = [], []                                   # elmo-máscara: testa, crista e bochechas
    tubo(v, f, [cen + Vector((x * raio * .95, -raio * .98 * math.sqrt(max(0, 1 - x * x * .8)), raio * (.28 + .22 * abs(x)))) for x in [-1 + k / 12 for k in range(25)]], [.026] * 25, 10)
    tubo(v, f, [cen + Vector((0, -raio * 1.05 * math.cos(a), raio * 1.08 * math.sin(a))) for a in [-.05 + k * .11 for k in range(26)]], [.016 + .020 * math.sin(math.pi * k / 25) for k in range(26)], 9)
    for sg in (-1, 1): tubo(v, f, [cen + Vector((sg * raio * (.90 - .35 * s), -raio * (.35 + .55 * s), raio * (.25 - .85 * s))) for s in [k / 10 for k in range(11)]], [.030 - .012 * k / 10 for k in range(11)], 9)
    prende("elmo", v, f, metal, "Head")
    v, f = [], []                                   # barba e juba em mechas
    for i in range(34):
        x = R_.uniform(-1, 1); L = (.40 - .16 * abs(x)) * R_.uniform(.7, 1.15); o0 = cen + Vector((x * raio * .72, -raio * (.92 - .5 * x * x), -raio * (.48 - .30 * abs(x)))); w = R_.uniform(0, TAU)
        tubo(v, f, [o0 + Vector((x * .07 * s + .022 * math.sin(s * 7 + w) * s, -.10 * math.sin(s * 2.6) + .04 * s, -L * s)) for s in [k / 14 for k in range(15)]], [.024 * (1 - s) ** .7 * (1 + .4 * math.sin(s * 3)) + .002 for s in [k / 14 for k in range(15)]], 7)
    prende("barba", v, f, pelo, "Head")
    v, f = [], []
    for i in range(46):
        a = R_.uniform(-1.25, 1.25); e = R_.uniform(.1, 1.3); d0 = Vector((math.sin(a) * math.cos(e * .8), math.cos(a) * math.cos(e * .8), math.sin(e))); o0 = cen + d0 * raio * .92; L = R_.uniform(.28, .52); w = R_.uniform(0, TAU)
        tubo(v, f, [o0 + d0 * .16 * math.sin(s * 2.2) + Vector((d0.x * .10 * s + .03 * math.sin(s * 6 + w) * s, .16 * s, .10 * s - L * .75 * s * s)) for s in [k / 14 for k in range(15)]], [.026 * (1 - s) ** .7 + .002 for s in [k / 14 for k in range(15)]], 7)
    prende("juba", v, f, pelo, "Head")
    v, f = [], []                                   # olhos em fenda
    for sg in (-1, 1): tubo(v, f, [cen + Vector((sg * raio * (.16 + .50 * s), -raio * (1.12 - .22 * s), raio * (.02 + .17 * s))) for s in [k / 8 for k in range(9)]], [.006 + .017 * math.sin(math.pi * k / 8) for k in range(9)], 8)
    prende("olhos", v, f, aceso, "Head")
    for l, sg in (("l", 1 if B["upperarm_l"][0].x > 0 else -1), ("r", 1 if B["upperarm_r"][0].x > 0 else -1)):
        a, b = B["upperarm_" + l]; ax = (B["lowerarm_" + l][0] - a).normalized(); v, f = [], []     # ombreiras em três lâminas com pontas
        up = Vector((0, 0, 1)); up = (up - ax * up.dot(ax)).normalized(); fr = ax.cross(up)
        for q in range(3):
            c = a + ax * (-.04 + .085 * q) + up * .015; r = .205 - .022 * q; b0 = len(v); nu, nv = 24, 8
            for i in range(nu + 1):
                t = -1.75 + 3.5 * i / nu
                for j in range(nv + 1):
                    s = j / nv; rr = r * (1 + .16 * s * s) ; v.append(c + ax * (.13 * s - .03) + (up * math.cos(t) + fr * math.sin(t)) * rr * math.sin(.75 + .82 * s))
            for i in range(nu):
                for j in range(nv): k = b0 + i * (nv + 1) + j; f.append((k, k + 1, k + nv + 2, k + nv + 1))
            tubo(v, f, [c + ax * .10 + (up * math.cos(t) + fr * math.sin(t)) * r * 1.16 for t in [-1.75 + 3.5 * k / 24 for k in range(25)]], [.012] * 25, 8)
        for t, L in ((-.75, .15), (0, .24), (.75, .15)):
            e = up * math.cos(t) + fr * math.sin(t); c = a + e * .16; tubo(v, f, [c + e * L * s - ax * .10 * s * s for s in [k / 8 for k in range(9)]], [.036 * (1 - s) ** .75 + .002 for s in [k / 8 for k in range(9)]], 9)
        prende("ombro" + l, v, f, metal, "upperarm_" + l)
        a, b = B["lowerarm_" + l][0], B["hand_" + l][0]; ax = (b - a).normalized(); L = (b - a).length; v, f = [], []   # braçadeira
        for s, r in ((.42, .088), (.55, .084), (.68, .079), (.82, .074), (.93, .072)):
            ref = ax.cross(Vector((0, 1, .2))).normalized(); r2 = ax.cross(ref); tubo(v, f, [a + ax * L * s + (ref * math.cos(t) + r2 * math.sin(t)) * r for t in [TAU * k / 28 for k in range(29)]], [.019] * 29, 8)
        prende("bra" + l, v, f, metal, "lowerarm_" + l)
    # câmera isométrica virada para SE (o corpo olha para -Y)
    sc.view_settings.view_transform = "Raw"; cam = sc.camera; cam.data.ortho_scale = 1.62; e = math.radians(11)
    def virar(graus):
        an = math.radians(graus); alvo = Vector((math.cos(an), math.sin(an), 0)) * (-.12 * math.sin(an)) + Vector((0, 0, 1.42))
        d = Vector((math.sin(an) * math.cos(e), -math.cos(an) * math.cos(e), math.sin(e))); cam.location = alvo + d * 12; cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    seq = []
    fim = R.animacao("Idle_Loop"); seq += [("Idle_Loop", 1 + (fim - 1) * i / 6) for i in range(6)]
    fim = R.animacao("Punch_Cross"); seq += [("Punch_Cross", 1 + (fim - 1) * i / 6) for i in range(7)]
    # ESP_DIRS="S,E" escolhe direções (S SE E NE N; as do lado oeste são espelhadas no jogo); sem ela, só SE (prévia)
    graus = {"S": 0, "SE": -45, "E": -90, "NE": -135, "N": 180}
    for nome in os.environ.get("ESP_DIRS", "SE").split(","):
        virar(graus[nome])
        for i, (an_, q) in enumerate(seq):
            if SO and "%02d" % i != SO: continue
            R.animacao(an_); R.quadro(int(round(q))); foto(sc, ("espirito_%02d" if "ESP_DIRS" not in os.environ else "esp_" + nome + "_%02d") % i)

{"olho": olho, "relogio": relogio, "rodas": rodas, "espirito": espirito}[QUAL]()
