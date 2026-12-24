# Oficina dos conjuntos por classe: materiais, formas e enfeites que as peças usam. Tudo é modelado na pose em T do
# corpo do jogo (frente = -Y, esquerda = +X, cima = +Z, metros) e preso aos ossos dele. Usado por conjunto_classe.py.
import sys, bpy, bmesh, math, random, os
import numpy as np
from mathutils import Vector as V, Matrix, noise
TAU = 2 * math.pi
AQUI = os.path.dirname(os.path.abspath(__file__))


class Ctx:
    """o conjunto que está sendo feito: arm, body, cores e enfeites da lista"""
    arm = body = None
    lista = []          # objetos da peça atual
    R = random.Random(1)


C = Ctx()
tem = lambda *e: any(x in C.enf for x in e)
rad = math.radians


def hx(h, minimo=0.0):
    """cor #rrggbb em luz linear; minimo clareia as quase pretas para não virarem um buraco no jogo"""
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    c = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]
    m = max(c)
    if m < minimo:
        c = [x + (minimo - m) * (.7 + .3 * (x / m if m > 0 else 1)) for x in c]
    return tuple(c)


def mis(a, b, k):
    return tuple(x + (y - x) * k for x, y in zip(a, b))


def vezes(c, k):
    return tuple(min(1.0, x * k) for x in c)


# ------------------------------------------------------------------ materiais
_M = {}


def mat(nome, cor, cor2=None, esc=9., rug=.5, met=0., rel=.5, dist=.01, quina=.5, emi=None, forca=0., p0=.38, p1=.64, estica=None, verniz=0., pelo=0., trans=0.):
    """duas cores misturadas por ruído, relevo, sujeira nos cantos e quina gasta"""
    if nome in _M:
        return _M[nome]
    m = bpy.data.materials.new(nome); m.use_nodes = True; _M[nome] = m
    t = m.node_tree; N = t.nodes; L = t.links; p = next(x for x in N if x.type == "BSDF_PRINCIPLED")
    cor2 = cor2 or vezes(cor, .35)
    tc = N.new("ShaderNodeTexCoord"); mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = estica or (1, 1, 1); L.new(tc.outputs["Object"], mp.inputs[0])
    r = N.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = esc; r.inputs["Detail"].default_value = 7; L.new(mp.outputs[0], r.inputs["Vector"])
    c = N.new("ShaderNodeValToRGB"); e = c.color_ramp.elements; e[0].position = p0; e[0].color = (*cor2, 1); e[1].position = p1; e[1].color = (*cor, 1); L.new(r.outputs[0], c.inputs[0])
    ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .06; ao.samples = 4
    ra = N.new("ShaderNodeMapRange"); ra.inputs[1].default_value = .25; ra.inputs[2].default_value = .85; L.new(ao.outputs["AO"], ra.inputs[0])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.inputs[6].default_value = (*vezes(cor2, .3), 1); L.new(ra.outputs[0], mx.inputs[0]); L.new(c.outputs[0], mx.inputs[7]); fim = mx.outputs[2]
    if quina:
        g = N.new("ShaderNodeNewGeometry"); mr = N.new("ShaderNodeMapRange"); mr.inputs[1].default_value = .51; mr.inputs[2].default_value = .60; mr.inputs[4].default_value = quina; L.new(g.outputs["Pointiness"], mr.inputs[0])
        m2 = N.new("ShaderNodeMix"); m2.data_type = "RGBA"; m2.inputs[7].default_value = (*[min(1, x * 1.9 + .10) for x in cor], 1); L.new(mr.outputs[0], m2.inputs[0]); L.new(fim, m2.inputs[6]); fim = m2.outputs[2]
    L.new(fim, p.inputs["Base Color"]); p.inputs["Roughness"].default_value = rug; p.inputs["Metallic"].default_value = met
    p.inputs["Coat Weight"].default_value = verniz; p.inputs["Sheen Weight"].default_value = pelo; p.inputs["Transmission Weight"].default_value = trans
    if emi:
        p.inputs["Emission Color"].default_value = (*emi, 1); p.inputs["Emission Strength"].default_value = forca
    b = N.new("ShaderNodeBump"); b.inputs["Strength"].default_value = rel; b.inputs["Distance"].default_value = dist; L.new(r.outputs[0], b.inputs["Height"]); L.new(b.outputs[0], p.inputs["Normal"])
    return m


def ferro(nome, cor, sujo=None, rug=.36, esc=13.):
    return mat(nome, vezes(cor, 1.5), sujo or vezes(cor, .45), esc, rug, .82, .55, .008, .75)


def pano(nome, cor, cor2=None, esc=7., estica=(3.2, 3.2, .5)):
    return mat(nome, cor, cor2 or vezes(cor, .45), esc, .9, 0, .5, .012, .22, estica=estica, pelo=.35, p0=.30, p1=.70)


def couro(nome, cor, cor2=None, esc=22., verniz=.12):
    return mat(nome, vezes(cor, 1.25), cor2 or vezes(cor, .40), esc, .52, 0, .7, .006, .5, verniz=verniz)


def osso(nome="osso", cor=(.62, .50, .34), cor2=(.16, .09, .05)):
    return mat(nome, cor, cor2, 11, .5, 0, .8, .010, .5)


def viva(cor, k=1.7):
    """cor mais saturada: a foto lava as luzes fortes (laranja virava salmão)"""
    m = max(cor) or 1; return tuple(m * (x / m) ** k for x in cor)


def sangue():
    """no Necromancer o vermelho é de sangue; no Arcanista é de fogo"""
    return "necromancer" in sys.argv


def rubro(cor):
    """vermelho puro: forte demais a foto o lava para rosa, então ele brilha menos e puxa para o sangue"""
    return cor[0] > .6 and max(cor[1], cor[2]) < .10


def luz(nome, cor, forca=2.6):
    """parte que brilha: a cor do conjunto, mais clara no miolo"""
    if nome in _M:
        return _M[nome]
    m = bpy.data.materials.new(nome); m.use_nodes = True; _M[nome] = m; N = m.node_tree.nodes; L = m.node_tree.links
    p = next(x for x in N if x.type == "BSDF_PRINCIPLED"); p.inputs["Base Color"].default_value = (*vezes(cor, .5), 1); p.inputs["Roughness"].default_value = .4
    lw = N.new("ShaderNodeLayerWeight"); lw.inputs[0].default_value = .35; mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    v = viva(cor); mx.inputs[6].default_value = (*[min(1, x * .85 + y * .15 + .05) for x, y in zip(v, cor)], 1); mx.inputs[7].default_value = (*v, 1); forca *= .72
    if rubro(cor): S_ = sangue(); mx.inputs[6].default_value = (.62, .006, .006, 1) if S_ else (1, .07, .02, 1); mx.inputs[7].default_value = (.40, .001, .003, 1) if S_ else (.62, .004, .006, 1); forca = min(forca, .75 if S_ else 1.0)
    L.new(lw.outputs["Facing"], mx.inputs[0]); L.new(mx.outputs[2], p.inputs["Emission Color"])
    p.inputs["Emission Strength"].default_value = forca
    return m


def gema(nome, cor, forca=1.3):
    m = mat(nome, cor, vezes(cor, .35), 5, .08, 0, .1, .004, .6, emi=cor, forca=forca, verniz=1.)
    return m


def chama_mat(nome, cor):
    """fogo: transparente nas bordas, quase branco no miolo"""
    if nome in _M:
        return _M[nome]
    m = bpy.data.materials.new(nome); m.use_nodes = True; _M[nome] = m; N = m.node_tree.nodes; L = m.node_tree.links; out = next(x for x in N if x.type == "OUTPUT_MATERIAL")
    lw = N.new("ShaderNodeLayerWeight"); lw.inputs[0].default_value = .5; r = N.new("ShaderNodeValToRGB"); e = r.color_ramp.elements
    e[0].position = .05; v = viva(cor, 1.5); q = v[0] > .6 and v[2] < .35 and v[1] > .02; e[0].color = (1, .62, .12, 1) if q else (*[min(1, x * .85 + .16) for x in cor], 1); e[1].position = .55; e[1].color = (*vezes(viva(cor, 2.0), .85), 1); L.new(lw.outputs["Facing"], r.inputs[0])
    fo = 1.45
    if rubro(cor): S_ = sangue(); e[0].color = (.85, .025, .008, 1) if S_ else (1, .16, .03, 1); e[1].color = (.34, .0, .003, 1) if S_ else (.5, .003, .006, 1); fo = .95 if S_ else 1.0
    em = N.new("ShaderNodeEmission"); em.inputs[1].default_value = fo; L.new(r.outputs[0], em.inputs[0]); tr = N.new("ShaderNodeBsdfTransparent"); mx = N.new("ShaderNodeMixShader")
    a = N.new("ShaderNodeMapRange"); a.inputs[1].default_value = .35; a.inputs[2].default_value = .98; L.new(lw.outputs["Facing"], a.inputs[0]); L.new(a.outputs[0], mx.inputs[0]); L.new(em.outputs[0], mx.inputs[1]); L.new(tr.outputs[0], mx.inputs[2]); L.new(mx.outputs[0], out.inputs[0])
    return m


def pano_ceu(nome, cor, brilho, galaxia=False):
    """tecido com o céu dentro: pontos de estrela e, no alto nível, nuvens de galáxia"""
    if nome in _M:
        return _M[nome]
    m = pano(nome, cor); N = m.node_tree.nodes; L = m.node_tree.links; p = next(x for x in N if x.type == "BSDF_PRINCIPLED"); tc = next(x for x in N if x.type == "TEX_COORD")
    v = N.new("ShaderNodeTexVoronoi"); v.inputs["Scale"].default_value = 17; L.new(tc.outputs["Object"], v.inputs["Vector"])
    e = N.new("ShaderNodeMapRange"); e.inputs[1].default_value = .20; e.inputs[2].default_value = .08; L.new(v.outputs["Distance"], e.inputs[0]); alvo = e.outputs[0]
    cor_e = N.new("ShaderNodeMix"); cor_e.data_type = "RGBA"; cor_e.inputs[6].default_value = (*brilho, 1); cor_e.inputs[7].default_value = (1, 1, 1, 1); L.new(e.outputs[0], cor_e.inputs[0])
    if galaxia:
        n = N.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 3.2; n.inputs["Detail"].default_value = 6; n.inputs["Distortion"].default_value = 2.2; L.new(tc.outputs["Object"], n.inputs["Vector"])
        r = N.new("ShaderNodeMapRange"); r.inputs[1].default_value = .50; r.inputs[2].default_value = .78; r.inputs[4].default_value = .55; L.new(n.outputs[0], r.inputs[0])
        s = N.new("ShaderNodeMath"); s.operation = "ADD"; L.new(alvo, s.inputs[0]); L.new(r.outputs[0], s.inputs[1]); alvo = s.outputs[0]
    f = N.new("ShaderNodeMath"); f.operation = "MULTIPLY"; f.inputs[1].default_value = 1.7; L.new(alvo, f.inputs[0]); L.new(f.outputs[0], p.inputs["Emission Strength"]); L.new(cor_e.outputs[2], p.inputs["Emission Color"])
    return m


# ------------------------------------------------------------------ malhas
def novo(me, nome="p"):
    o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); C.lista.append(o)
    return o


def malha(vs, fs, m, liso=True, osso=None, esp=0., bev=0., nome="p"):
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in vs], [], fs); me.materials.append(m)
    me.polygons.foreach_set("use_smooth", [liso] * len(me.polygons)); o = novo(me, nome)
    if esp:
        s = o.modifiers.new("esp", "SOLIDIFY"); s.thickness = esp; s.offset = 0
    if bev:
        b = o.modifiers.new("bev", "BEVEL"); b.width = bev; b.segments = 2; b.limit_method = "ANGLE"
    return prende(o, osso)


def prende(o, osso):
    """preso ao osso sem sair do lugar em que foi modelado (pose em T)"""
    if osso:
        b = C.arm.data.bones[osso]; o.parent = C.arm; o.parent_type = "BONE"; o.parent_bone = osso
        o.matrix_parent_inverse = (C.arm.matrix_world @ b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted()
    return o


def pesa(o, pesos):
    """malha mole: pesos(co) -> {osso: peso}"""
    for v in o.data.vertices:
        for g, w in pesos(v.co).items():
            if w > 0:
                (o.vertex_groups.get(g) or o.vertex_groups.new(name=g)).add([v.index], w, "REPLACE")
    if not o.name.startswith(("p_saia", "p_capa")): o.name = "p_solto"          # some junto com o pano na pose sentada
    md = o.modifiers.new("arm", "ARMATURE"); md.object = C.arm
    while o.modifiers[0].name != "arm":
        with bpy.context.temp_override(object=o):
            bpy.ops.object.modifier_move_up(modifier="arm")
    return o


def casca(grupos, off, m, planos=(), mn=.3, forma=None, esp=.008, osso=None, alisa=0, corta=None):
    """pele do corpo empurrada para fora, cortada por planos [(ponto, lado que sai)]: acompanha qualquer pose"""
    body = C.body; me = body.data.copy(); bm = bmesh.new(); bm.from_mesh(me); dl = bm.verts.layers.deform.active; nomes = {g.index: g.name for g in body.vertex_groups}
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if sum(w for i, w in v[dl].items() if nomes[i] in grupos) < mn or (corta and corta(v.co))], context="VERTS")
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0008)
    for co, no in planos:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no, clear_outer=True)
    for _ in range(alisa):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * (off + (forma(v.co) if forma else 0))
    bm.to_mesh(me); bm.free(); me.materials.clear(); me.materials.append(m); me.polygons.foreach_set("material_index", [0] * len(me.polygons)); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    o = novo(me, "casca")
    for g in body.vertex_groups:
        o.vertex_groups.new(name=g.name)
    if osso:
        o.vertex_groups.clear(); prende(o, osso)
    else:
        md = o.modifiers.new("arm", "ARMATURE"); md.object = C.arm
    if esp:
        s = o.modifiers.new("esp", "SOLIDIFY"); s.thickness = esp; s.offset = 1
    return o


def grade(F, nu, nv, m, osso=None, esp=.012, fura=None, fecha=False, borda=None, rb=.006, nome="placa"):
    """placa curva a partir de F(u, v) de 0 a 1; borda = material do friso em volta"""
    vs = [V(F(i / nu, j / nv)) for i in range(nu + 1) for j in range(nv + 1)]; q = nv + 1
    fs = [(i * q + j, i * q + j + 1, (i + 1) * q + j + 1, (i + 1) * q + j) for i in range(nu) for j in range(nv) if fura is None or not fura((i + .5) / nu, (j + .5) / nv)]
    o = malha(vs, fs, m, osso=osso, esp=esp, nome=nome)
    if borda:
        lados = [[F(i / nu, 0) for i in range(nu + 1)], [F(i / nu, 1) for i in range(nu + 1)]] + ([] if fecha else [[F(0, j / nv) for j in range(nv + 1)], [F(1, j / nv) for j in range(nv + 1)]])
        for l in lados:
            tubo(l, rb, borda, osso)
    return o


def tubo(pts, r, m, osso=None, S=8, rug=0., chato=1., esc=9.):
    """galho, chifre, cano: r = número ou lista de raios"""
    P = [V(p) for p in pts]; n = len(P); rs = list(r) if hasattr(r, "__len__") else [r] * n; vs = []; fs = []; T0 = (P[1] - P[0]).normalized(); a = T0.orthogonal().normalized()
    for i in range(n):
        T = (P[min(n - 1, i + 1)] - P[max(0, i - 1)]); T = T.normalized() if T.length > 1e-9 else T0; a = (a - T * a.dot(T)); a = a.normalized() if a.length > 1e-6 else T.orthogonal().normalized(); b = T.cross(a)
        for j in range(S):
            g = TAU * j / S; d = a * math.cos(g) + b * math.sin(g) * chato; k = 1 + (rug * noise.noise(P[i] * esc + d * 1.7) * 2 if rug else 0); vs.append(P[i] + d * max(.0004, rs[i]) * k)
    fs = [(i * S + j, i * S + (j + 1) % S, (i + 1) * S + (j + 1) % S, (i + 1) * S + j) for i in range(n - 1) for j in range(S)] + [tuple(range(S - 1, -1, -1)), tuple((n - 1) * S + j for j in range(S))]
    return malha(vs, fs, m, osso=osso, nome="tubo")


def bez(P, n=16):
    P = [V(p) for p in P]; out = []
    for i in range(n):
        t = i / (n - 1); Q = P
        while len(Q) > 1:
            Q = [a.lerp(b, t) for a, b in zip(Q, Q[1:])]
        out.append(Q[0])
    return out


def ponta(a, b, r, m, osso=None, arco=(0, 0, 0), n=9, S=8, rug=.06, pot=.8):
    """espinho, garra ou chifre de a até b"""
    a, b, c = V(a), V(b), V(arco); return tubo([a.lerp(b, i / (n - 1)) + c * math.sin(math.pi * i / (n - 1)) for i in range(n)], [r * (1 - i / (n - 1)) ** pot + .0008 for i in range(n)], m, osso, S, rug)


def chifre(base, dirs, r, m, osso, aneis=True, n=22):
    """chifre curvo com anéis de crescimento: dirs = pontos de controle a partir da base"""
    P = bez([base] + [V(base) + V(d) for d in dirs], n); return tubo(P, [r * (1 - i / (n - 1)) ** .7 * (1 + (.10 * math.sin(i * 2.1) if aneis else 0)) + .001 for i in range(n)], m, osso, 10, .08)


def bola(p, r, m, osso=None, esc=(1, 1, 1), rug=0., giro=(0, 0, 0), seg=18):
    G = Matrix.Rotation(giro[2], 3, "Z") @ Matrix.Rotation(giro[1], 3, "Y") @ Matrix.Rotation(giro[0], 3, "X"); vs = []; an = seg * 2 // 3; p = V(p)
    for i in range(an + 1):
        for j in range(seg):
            f, a = math.pi * i / an, TAU * j / seg; d = V((math.sin(f) * math.cos(a), math.sin(f) * math.sin(a), math.cos(f))); k = r * (1 + (rug * noise.noise(d * 2.3 + p * 9) * 2 if rug else 0)); vs.append(p + G @ V((d.x * esc[0], d.y * esc[1], d.z * esc[2])) * k)
    return malha(vs, [(i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j) for i in range(an) for j in range(seg)], m, osso=osso, nome="bola")


def torno(perfil, m, osso=None, c=(0, 0, 0), esc=(1, 1), seg=26, giro=None, esp=0., liso=True, onda=None):
    """sólido de revolução em Z: perfil [(raio, z)]; onda(a, i) multiplica o raio"""
    c = V(c); G = giro or Matrix.Identity(3); vs = []
    for i, (r, z) in enumerate(perfil):
        for j in range(seg):
            a = TAU * j / seg; k = onda(a, i) if onda else 1; vs.append(c + G @ V((math.cos(a) * r * esc[0] * k, math.sin(a) * r * esc[1] * k, z)))
    return malha(vs, [(i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j) for i in range(len(perfil) - 1) for j in range(seg)], m, liso, osso, esp, nome="torno")


def chapa(pts, esp, m, M=None, osso=None, bev=.004, fio=None):
    """lâmina recortada: contorno 2D [(x, z)] com espessura em Y; M põe no lugar. fio = quanto o contorno afina (0..1)"""
    M = M or Matrix.Identity(4); n = len(pts); cx = sum(p[0] for p in pts) / n; cz = sum(p[1] for p in pts) / n
    if fio is None:
        vs = [M @ V((x, s * esp / 2, z)) for s in (-1, 1) for x, z in pts]; fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
        return malha(vs, fs, m, False, osso, bev=bev, nome="chapa")
    # com fio: miolo grosso e beirada fina
    mi = [(x + (cx - x) * fio, z + (cz - z) * fio) for x, z in pts]
    vs = [M @ V((x, 0, z)) for x, z in pts] + [M @ V((x, s * esp / 2, z)) for s in (-1, 1) for x, z in mi]
    fs = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [((i + 1) % n, i, 2 * n + i, 2 * n + (i + 1) % n) for i in range(n)] + [tuple(n + i for i in range(n)), tuple(2 * n + i for i in range(n - 1, -1, -1))]
    return malha(vs, fs, m, False, osso, nome="lamina")


def caixa(p, t, m, osso=None, bev=.006, giro=None):
    G = giro or Matrix.Identity(3); p = V(p); vs = [p + G @ V((x * t[0] / 2, y * t[1] / 2, z * t[2] / 2)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    return malha(vs, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, False, osso, bev=bev, nome="caixa")


def olhar(d, cima=(0, 0, 1)):
    """rotação que leva -Y para a direção d (caveiras, olhos e selos olham para -Y)"""
    y = -V(d).normalized(); x = y.cross(V(cima)); x = x.normalized() if x.length > 1e-4 else V((1, 0, 0)); return Matrix((x, y, x.cross(y))).transposed()


# ------------------------------------------------------------------ enfeites
_cav = {}


def caveira(p, k, m, osso=None, d=(0, -1, 0), cima=(0, 0, 1), det=1400, queixo=True):
    """caveira esculpida (a do Ceifador), k = 1 tem ~20 cm"""
    if det not in _cav:
        z = np.load(os.path.join(AQUI, "conj_caveira.npz")); me = bpy.data.meshes.new("cv"); me.from_pydata(z["v"].tolist(), [], z["f"].tolist()); o = bpy.data.objects.new("cv", me); bpy.context.scene.collection.objects.link(o)
        dm = o.modifiers.new("d", "DECIMATE"); dm.ratio = min(1, det / len(me.polygons)); bpy.context.view_layer.update(); ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); q = ev.to_mesh()
        _cav[det] = ([v.co.copy() for v in q.vertices], [tuple(f.vertices) for f in q.polygons]); ev.to_mesh_clear(); bpy.data.objects.remove(o)
    vs, fs = _cav[det]; G = olhar(d, cima); p = V(p)
    o = malha([p + G @ (v * k) for v in vs], fs, m, osso=osso, nome="caveira")
    # fundo dos olhos e do nariz: escuro de verdade
    for x, z, r in ((-.032, .0, .017), (.032, .0, .017), (0, -.034, .010)):
        bola(p + G @ (V((x, -.062, z)) * k), r * k, preto(), osso, (1, .5, 1), seg=8)
    return o


def preto():
    return mat("preto", (.004, .003, .005), (.002, .002, .003), 5, .9, 0, 0, .01, 0)


def corrente(pts, m, osso=None, elo=.030, r=.0055):
    """corrente de elos ao longo dos pontos"""
    P = [V(p) for p in pts]; comp = [0]
    for a, b in zip(P, P[1:]):
        comp.append(comp[-1] + (b - a).length)
    n = max(2, int(comp[-1] / (elo * .72)))
    def em(s):
        for i in range(len(P) - 1):
            if s <= comp[i + 1] or i == len(P) - 2:
                return P[i].lerp(P[i + 1], (s - comp[i]) / max(1e-6, comp[i + 1] - comp[i]))
    for k in range(n):
        a, b = em(comp[-1] * k / n), em(comp[-1] * (k + 1) / n); t = (b - a).normalized(); u = t.orthogonal().normalized(); u = u if k % 2 else t.cross(u); c = (a + b) / 2
        tubo([c + t * math.cos(TAU * i / 10) * elo * .60 + u * math.sin(TAU * i / 10) * elo * .33 for i in range(11)], r, m, osso, 5)


def cristal(p, h, r, m, osso=None, d=(0, 0, 1), S=6, giro=0.):
    z = V(d).normalized(); x = z.orthogonal().normalized(); y = z.cross(x); p = V(p); vs = []
    for t, k in ((0, .7), (.14, 1), (.66, .86)):
        vs += [p + z * h * t + (x * math.cos(TAU * j / S + giro) + y * math.sin(TAU * j / S + giro)) * r * k * (1 + .14 * math.sin(j * 5 + h * 90)) for j in range(S)]
    vs.append(p + z * h + x * r * .12); fs = [tuple(range(S - 1, -1, -1))] + [(i * S + j, i * S + (j + 1) % S, (i + 1) * S + (j + 1) % S, (i + 1) * S + j) for i in range(2) for j in range(S)] + [(2 * S + j, 2 * S + (j + 1) % S, 3 * S) for j in range(S)]
    return malha(vs, fs, m, False, osso, nome="cristal")


def chama(p, h, r, m, osso=None, d=(0, 0, 1), sem=0, n=5):
    """fogo: línguas finas e torcidas de alturas diferentes saindo do mesmo ponto"""
    R = random.Random(sem * 7 + 3); z = V(d).normalized(); x = z.orthogonal().normalized(); y = z.cross(x); p = V(p); n = n + 2
    for k in range(n):
        a = TAU * k / n + R.random(); q = p + (x * math.cos(a) + y * math.sin(a)) * r * .75 * (k > 0); al = h * (1.15 if k == 0 else .38 + .62 * R.random()); f = R.random() * 6; N = 16; g = r * (.60 if k == 0 else .30 + .22 * R.random()); w = .10 + .08 * R.random()
        P = [q + z * al * (i / (N - 1)) + (x * math.sin(i * .55 + f) + y * math.cos(i * .47 + f)) * al * w * (i / (N - 1)) ** 1.2 for i in range(N)]
        tubo(P, [g * (min(1, .45 + i * .22) * (1 - (i / (N - 1)) ** 1.5) ** .9) * (1 + .22 * math.sin(i * 1.3 + f)) + .0006 for i in range(N)], m, osso, 8)


def olho(p, r, osso=None, d=(0, -1, 0), iris=None, palp=None):
    """olho vivo com pálpebra de carne e fenda"""
    G = olhar(d); p = V(p); d = V(d).normalized(); bola(p, r, mat("esclera", (.55, .42, .30), (.35, .05, .03), 30, .2, 0, .2, .003, 0, verniz=1), osso, seg=14); bola(p + d * r * .45, r * .66, iris or luz("iris", C.luz, 1.6), osso, seg=12)
    malha([p + d * r * 1.13 + G @ V((x * r, 0, z * r)) for x, z in ((0, .52), (.13, 0), (0, -.52), (-.13, 0))], [(0, 1, 2, 3)], preto(), osso=osso, esp=.002)
    if palp:
        for s in (-1, 1):
            tubo([p + G @ V((math.cos(a) * r * 1.25, -r * .55 * abs(math.sin(a)) - r * .25, s * abs(math.sin(a)) * r * .72)) for a in np.linspace(0, math.pi, 9)], [r * .10 + r * .28 * math.sin(math.pi * i / 8) for i in range(9)], palp, osso, 7, .12)


def dentes(P, dirs, tam, m, osso=None, r=.22):
    """fileira de dentes nos pontos P apontando para dirs"""
    for i, (p, d) in enumerate(zip(P, dirs)):
        t = tam * (.75 + .5 * ((i * 37) % 10) / 10); ponta(p, V(p) + V(d) * t, tam * r, m, osso, n=5, S=6)


def runa(p, t, m, osso=None, d=(0, -1, 0), sem=0, r=None, cima=(0, 0, 1)):
    """letra arcana de traços, virada para d"""
    R = random.Random(sem * 13 + 5); G = olhar(d, cima); p = V(p); r = r or t * .085; pt = lambda x, z: p + G @ V((x * t, 0, z * t)); tubo([pt(0, -.5), pt(0, .5)], r, m, osso, 5)
    for k in range(3):
        z = R.choice((-.4, -.15, .1, .35, .5)); s = R.choice((-1, 1)); q = R.choice((.30, .42)); tubo([pt(0, z), pt(s * q, z + R.choice((-.28, .0, .28)))] + ([pt(s * q, z - .35)] if R.random() < .4 else []), r, m, osso, 5)


def folha(p, d, tam, m, osso=None, cima=(0, 0, 1), larg=.42, curva=.25):
    """folha com nervura dobrada, na direção d"""
    d = V(d).normalized(); x = d.cross(V(cima)); x = x.normalized() if x.length > 1e-3 else V((1, 0, 0)); z = x.cross(d); p = V(p); vs = []; N = 6
    for i in range(N + 1):
        t = i / N; w = math.sin(math.pi * min(1, t * .92 + .06)) ** .8 * larg * tam * .5; c = p + d * tam * t - z * curva * tam * t * t; vs += [c - x * w + z * w * .35, c, c + x * w + z * w * .35]
    fs = [f for i in range(N) for f in ((i * 3, i * 3 + 1, i * 3 + 4, i * 3 + 3), (i * 3 + 1, i * 3 + 2, i * 3 + 5, i * 3 + 4))]
    return malha(vs, fs, m, osso=osso, esp=.003, nome="folha")


def pena(p, d, tam, m, osso=None, cima=(0, 0, 1), larg=.20, raque=None):
    """pena de asa: ponta chanfrada, barbas com falhas e raque"""
    d = V(d).normalized(); x = d.cross(V(cima)); x = x.normalized() if x.length > 1e-3 else V((1, 0, 0)); z = x.cross(d); p = V(p); vs = []; N = 12; R = random.Random(int(abs(p.x * 999 + p.z * 777 + d.x * 55)))
    for i in range(N + 1):
        t = i / N; w = larg * tam * .5 * min(1, (t * 5 + .12)) * (1 - max(0, t - .72) / .28 * .92); c = p + d * tam * t - z * .10 * tam * t * t; f = 1 - (.35 if R.random() < .18 and .2 < t < .95 else 0); vs += [c - x * w * .75 - d * w * .5, c + z * .004, c + x * w * f - d * w * .5]
    fs = [f for i in range(N) for f in ((i * 3, i * 3 + 1, i * 3 + 4, i * 3 + 3), (i * 3 + 1, i * 3 + 2, i * 3 + 5, i * 3 + 4))]
    malha(vs, fs, m, osso=osso, esp=.0025, nome="pena"); tubo([p + d * tam * i / 6 - z * .10 * tam * (i / 6) ** 2 + z * .004 for i in range(7)], [.0045 * tam / .25 * (1 - i / 7) + .0008 for i in range(7)], raque or osso_claro(), osso, 5)


def osso_claro():
    return osso()


def flor(p, d, r, m, miolo, osso=None, n=6, sem=0):
    d = V(d).normalized(); x = d.orthogonal().normalized(); y = d.cross(x)
    for c, (k, inc) in enumerate(((1, .35), (.68, .8))):
        for i in range(n):
            a = TAU * (i + c * .5) / n + sem; e = x * math.cos(a) + y * math.sin(a); folha(V(p) + e * r * .08, e + d * inc, r * k, m, osso, d, .75, .25)
    bola(V(p) + d * r * .16, r * .20, miolo, osso, rug=.2, seg=10)


def cogumelo(p, d, h, m, osso=None):
    d = V(d).normalized(); G = olhar(d.orthogonal(), d); tubo([V(p), V(p) + d * h * .7], [h * .16, h * .12], osso_claro(), osso, 7); torno([(h * .05, .62 * h), (h * .46, .60 * h), (h * .48, .70 * h), (h * .32, .92 * h), (.001, h)], m, osso, p, giro=G, seg=12)


def tufo(p, d, tam, m, osso=None, n=9, abre=.5, sem=0, r=.10):
    """mecha de pelo: fios grossos afinando"""
    R = random.Random(sem * 31 + 7); d = V(d).normalized(); x = d.orthogonal().normalized(); y = d.cross(x)
    for _ in range(n):
        a = R.random() * TAU; q = R.random(); e = (d + (x * math.cos(a) + y * math.sin(a)) * abre * q).normalized(); t = tam * (.65 + .5 * R.random()); s = V(p) + (x * math.cos(a) + y * math.sin(a)) * tam * .22 * q; ponta(s, s + e * t, tam * r, m, osso, V((0, 0, -tam * .10)), 5, 5, 0)


def tentaculo(p, d, tam, r, m, osso=None, sem=0, ventosa=None):
    R = random.Random(sem * 17 + 1); d = V(d).normalized(); x = d.orthogonal().normalized(); y = d.cross(x); f = R.random() * 6; N = 20
    P = [V(p) + d * tam * i / (N - 1) + (x * math.sin(i * .42 + f) + y * math.cos(i * .36 + f)) * tam * .20 * (i / (N - 1)) for i in range(N)]
    P = [q - (P[0] - V(p)) for q in P]; tubo(P, [r * (1 - i / (N - 1)) ** .8 + .001 for i in range(N)], m, osso, 9, .10)
    if ventosa:
        for i in range(2, 15, 2):
            bola(P[i] + y * r * (1 - i / N) * .8, r * .32 * (1 - i / N), ventosa, osso, seg=6)


def rebites(P, r, m, osso=None):
    for p in P:
        bola(p, r, m, osso, seg=8)


# ------------------------------------------------------------------ medidas do corpo
TOR = [(.84, .185, -.080, .125), (.90, .185, -.085, .130), (.96, .180, -.095, .148), (1.02, .164, -.098, .147), (1.08, .158, -.108, .124), (1.14, .152, -.107, .105), (1.20, .150, -.111, .112),
       (1.26, .164, -.120, .135), (1.32, .186, -.126, .156), (1.38, .196, -.122, .163), (1.44, .192, -.100, .162), (1.50, .160, -.062, .152), (1.56, .112, -.070, .125), (1.60, .070, -.066, .098)]
CAB = [(1.52, .070, -.060, .110), (1.58, .068, -.075, .095), (1.62, .074, -.100, .094), (1.68, .090, -.114, .104), (1.74, .092, -.112, .108), (1.80, .072, -.072, .082), (1.83, .030, -.030, .035)]


def _em(T, z):
    z = max(T[0][0], min(T[-1][0], z))
    for a, b in zip(T, T[1:]):
        if z <= b[0]:
            k = (z - a[0]) / (b[0] - a[0]); k = k * k * (3 - 2 * k); return [a[i] + (b[i] - a[i]) * k for i in range(1, 4)]


def volta(T, a, z, off, e=.88):
    """ponto em volta do tronco ou da cabeça: ângulo a (−90° = frente, 0 = esquerda), folga off"""
    rx, yf, yb = _em(T, z); yc = .02; c, s = math.cos(a), math.sin(a); ry = yc - yf if s < 0 else yb - yc
    return V((math.copysign(abs(c) ** e, c) * (rx + off), yc + math.copysign(abs(s) ** e, s) * (ry + off), z))


tronco = lambda a, z, off, e=.86: volta(TOR, a, z, off, e)
cabeca = lambda a, z, off, e=.95: volta(CAB, a, z, off, e)


def anel(T, z0, z1, off0, off1, m, osso, a0=-math.pi, a1=math.pi, nu=36, nv=4, esp=.012, borda=None, rb=.006, forma=None, fura=None):
    """faixa em volta do tronco/cabeça entre as alturas z0 e z1, com folga indo de off0 a off1"""
    def F(u, v):
        a = a0 + (a1 - a0) * u; z = z0 + (z1 - z0) * v; p = volta(T, a, z, off0 + (off1 - off0) * v, .88); return p + (V(forma(a, v)) if forma else V((0, 0, 0)))
    return grade(F, nu, nv, m, osso, esp, fura, abs(a1 - a0) > 6.2, borda, rb)


def membro(a, b, r0, r1, m, osso, n=5, seg=22, ang=(0, TAU), esp=.010, borda=None, forma=None, rb=.005, ref=(0, 0, 1), achata=1.):
    """cano em volta de um braço ou perna, de a até b; forma(t, g) soma ao raio; ang limita a volta (0 = lado de ref)"""
    a, b = V(a), V(b); t = (b - a).normalized(); x = V(ref) - t * t.dot(V(ref)); x.normalize(); y = t.cross(x)
    def F(u, v):
        g = ang[0] + (ang[1] - ang[0]) * u; r = r0 + (r1 - r0) * v + (forma(v, g) if forma else 0); return a.lerp(b, v) + (x * math.cos(g) + y * math.sin(g) * achata) * r
    return grade(F, seg, n, m, osso, esp, None, ang[1] - ang[0] > 6.2, borda, rb)


def rasgo(x, sem, forca):
    """barra desfiada: quanto sobe neste ponto (0 a 1)"""
    a = noise.noise(V((x * 9, sem * 3.1, 0))) * .5 + .5; b = noise.noise(V((x * 27, sem * 5.3, 2))) * .5 + .5; return forca * (.65 * max(0, a - .35) * 1.6 + .35 * b * b)


def manto(m, larg=.46, z0=1.50, z1=.20, ras=.12, dob=.02, sem=0, barra=None, folga=.055, abre=.75, furos=0., colar=True, pontas=0, bainha=None):
    """capa presa aos ombros, solta nas costas: passa por fora da armadura e tem barra desfiada ou em pontas"""
    NX, NY = 34, 40
    def F(u, v):
        x = u - .5; w = larg * (.60 + abre * v); rz = rasgo(u, sem, ras) if ras else 0
        if pontas:
            rz += .16 * abs(math.sin(u * math.pi * pontas)) ** .7 * (1 if ras else .8)
        z = z0 + (z1 - z0) * v * (1 - rz * v); yb = _em(TOR, max(.9, min(1.50, z)))[2]; base = max(yb, .15) + folga
        y = base + .10 * v ** 1.5 + dob * math.sin(u * math.pi * 7 + .6 * math.sin(v * 3)) * (.25 + v) - .10 * (abs(x) * 2) ** 2.2 * (1 - .6 * v) - (.05 * (1 - v) ** 6); return V((x * w, y, z))
    fu = (lambda u, v: v > .45 and noise.noise(V((u * 8, v * 9, sem * 2.7))) > 1 - furos) if furos else None
    o = grade(F, NX, NY, m, None, .008, fu, nome="p_capa")
    def pesos(co):
        t = (z0 - co.z) / (z0 - z1); p = {"spine_03": max(0, 1 - t * 2.4), "spine_01": max(0, 1 - abs(t - .4) * 2.5), "pelvis": max(0, min(1, (t - .35) * 2)) * .7}; p["thigh_l" if co.x > 0 else "thigh_r"] = max(0, t - .6) * .55; return p
    pesa(o, pesos)
    if barra:                                       # friso acompanhando a barra e os lados
        for l in ([F(i / 60, 1) for i in range(61)], [F(0, i / 40) for i in range(41)], [F(1, i / 40) for i in range(41)]):
            pesa(tubo([p + V((0, .004, 0)) for p in l], bainha or .009, barra), pesos).name = "p_capa_friso"
    o["F"] = 1
    return F, pesos


def saiote(m, z0=1.03, z1=.40, r0=(.185, .150), r1=(.30, .25), ras=0., sem=0, a0=0., a1=TAU, dob=.05, nd=9, barra=None, NU=60, NV=16, pontas=0, rb=.008, nome="p_saia", yc=.025, segue=.42):
    """saia, túnica longa ou tabardo (a0, a1 em volta: −90° = frente): abre e fecha com o passo"""
    cheio = a1 - a0 > 6.2
    def F(u, v):
        a = a0 + (a1 - a0) * u; rz = (rasgo(u, sem, ras) if ras else 0) + (pontas and .18 * abs(math.sin(u * math.pi * pontas)) ** .8); z = z0 + (z1 - z0) * v * (1 - rz * v)
        k = 1 + dob * math.sin(a * nd + sem) * v; return V((math.cos(a) * (r0[0] + (r1[0] - r0[0]) * v) * k, yc + math.sin(a) * (r0[1] + (r1[1] - r0[1]) * v) * k, z))
    o = grade(F, NU, NV, m, None, .009, None, cheio, nome=nome)
    def pesos(co):
        t = (1.02 - co.z) / .86; l = max(-1, min(1, co.x / .12)); pe = max(0, min(segue, t * segue * 1.67)); cx = pe * (1 - max(0, t - .5)); ca = pe * max(0, t - .5)
        return {"pelvis": 1 - pe, "thigh_l": cx * (.5 + .5 * l), "thigh_r": cx * (.5 - .5 * l), "calf_l" if l > 0 else "calf_r": ca * (.5 + .5 * abs(l))}
    pesa(o, pesos)
    if barra:
        for l in [[F(i / 72, 1) for i in range(73)]] + ([] if cheio else [[F(0, i / 16) for i in range(17)], [F(1, i / 16) for i in range(17)]]):
            pesa(tubo(l, rb, barra), pesos).name = nome + "_friso"
    return F, pesos
