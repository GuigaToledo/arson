# Itens do jogo modelados em 3D por cima do corpo Quaternius (mesmo esqueleto das animações).
# Cada estilo (placeholder_style do .tres) vira uma ou mais peças que seguem os ossos.
# Usado para os ícones (icones.py) e para as camadas vestidas nos personagens (camadas.py).
import bpy
import bmesh, bmesh, math, re, os, glob
import roupas
from roupas import casca, saia, capa, dobras, tecido, metal, cristal
from roupas import _no_osso as _no_osso0
from roupas import couro as _couro0


def _no_osso(obj, arm, osso, pos=None):
    bpy.context.view_layer.update()
    _no_osso0(obj, arm, osso, pos)


def couro(name, cor):
    """Couro mais liso que o das roupas (nos itens pequenos o relevo grosso parecia pedra)."""
    m = _couro0(name, cor)
    for nd in m.node_tree.nodes:
        if nd.type == "BUMP":
            nd.inputs["Strength"].default_value = 0.12
        if nd.type == "TEX_NOISE":
            nd.inputs["Scale"].default_value = 110.0
    return m

ITENS = r"C:\Claude Jobs\arson\godot\data\items"


def lin(c):
    """Cor do Godot (sRGB) para a cor linear do Blender."""
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c[:3])


def ler_itens():
    """id -> {estilo, cor, acento, brilho, slot, nome} lido dos .tres."""
    out = {}
    for f in sorted(glob.glob(os.path.join(ITENS, "*.tres"))):
        t = open(f, encoding="utf-8").read()

        def cor(campo, padrao):
            m = re.search(campo + r" = Color\(([^)]*)\)", t)
            return tuple(float(x) for x in m.group(1).split(",")) if m else padrao
        idm = re.search(r'id = &"([^"]+)"', t)
        st = re.search(r'placeholder_style = &"([^"]+)"', t)
        if not idm or not st:
            continue
        gl = re.search(r"glow = ([0-9.]+)", t)
        sl = re.search(r"slot = (\d+)", t)
        nm = re.search(r'display_name = "([^"]*)"', t)
        out[idm.group(1)] = dict(estilo=st.group(1), cor=cor("placeholder_color", (0.3, 0.3, 0.3, 1)),
            acento=cor("placeholder_accent", (1, 0.5, 0.1, 1)), brilho=float(gl.group(1)) if gl else 0.0,
            slot=int(sl.group(1)) if sl else 1, nome=nm.group(1) if nm else idm.group(1))
    return out


DEDOS = {f"{d}_{i:02d}_{s}" for d in ["index", "middle", "ring", "pinky", "thumb"] for i in (1, 2, 3) for s in "lr"}


def _osso_pos(arm, osso, cauda=False):
    b = arm.data.bones[osso]
    return arm.matrix_world @ (b.tail_local if cauda else b.head_local)


def _malha(nome, bm, mat):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    return o


def _tubo(nome, pontos, mat):
    """Galho curvo afinando: pontos = [((x, y, z), raio), ...]."""
    cu = bpy.data.curves.new(nome, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = 1.0
    cu.bevel_resolution = 3
    cu.use_fill_caps = True
    sp = cu.splines.new("POLY")
    sp.points.add(len(pontos) - 1)
    for p, (co, r) in zip(sp.points, pontos):
        p.co = (co[0], co[1], co[2], 1.0)
        p.radius = r
    tmp = bpy.data.objects.new(nome + "_c", cu)
    bpy.context.scene.collection.objects.link(tmp)
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(tmp)
    me.materials.clear()
    me.materials.append(mat)
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    for f in me.polygons:
        f.use_smooth = True
    return o


def _torno(nome, perfil, mat, seg=32):
    """Sólido de revolução em volta de Z: perfil = [(raio, z), ...]."""
    bm = bmesh.new()
    rings = []
    for r, z in perfil:
        rings.append([bm.verts.new((math.cos(2 * math.pi * j / seg) * r, math.sin(2 * math.pi * j / seg) * r, z)) for j in range(seg)])
    for i in range(len(rings) - 1):
        for j in range(seg):
            bm.faces.new((rings[i][j], rings[i][(j + 1) % seg], rings[i + 1][(j + 1) % seg], rings[i + 1][j]))
    return _malha(nome, bm, mat)


def _cubo(nome, tam, pos, mat, bevel=0.006):
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    o = bpy.context.active_object
    o.name = nome
    o.scale = tam
    o.location = pos
    o.data.materials.append(mat)
    if bevel:
        b = o.modifiers.new("bev", "BEVEL")
        b.width = bevel
        b.segments = 2
    return o


def _esfera(nome, r, pos, mat, esc=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=r)
    o = bpy.context.active_object
    o.name = nome
    o.location = pos
    o.scale = esc
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def _toro(nome, R, r, pos, mat, esc=(1, 1, 1), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=36, minor_segments=10)
    o = bpy.context.active_object
    o.name = nome
    o.location = pos
    o.scale = esc
    o.rotation_euler = rot
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def _segue_mao(obj, arm, mao, offset):
    """Objeto em pé acompanhando a posição da mão (cajados, varinhas)."""
    cl = obj.constraints.new("COPY_LOCATION")
    cl.target = arm
    cl.subtarget = mao
    cl.use_offset = True
    obj.location = offset


def _grosso(o, esp=0.008):
    s = o.modifiers.new("esp", "SOLIDIFY")
    s.thickness = esp
    s.offset = 1.0
    return o


def _espeto(nome, pos, rot, alt, raio, mat, arm, osso, seg=8):
    """Espeto de ferro (cone) preso a um osso: pos/rot no mundo da pose de descanso."""
    e = _torno(nome, [(raio, 0.0), (raio * 0.7, alt * 0.45), (raio * 0.3, alt * 0.85), (0.0015, alt)], mat, seg)
    e.location = pos
    e.rotation_euler = rot
    bpy.context.view_layer.update()
    _no_osso(e, arm, osso, e.location)
    return e


def construir(arm, body, item_id, it):
    """Peças 3D de um item. Devolve a lista de objetos (sem o corpo)."""
    e = it["estilo"]
    c = lin(it["cor"])
    a = lin(it["acento"])
    tag = item_id
    m_pano = tecido("pano_" + tag, c)
    m_couro = couro("couro_" + tag, c)
    m_metal = metal("metal_" + tag, tuple(min(1.0, x * 1.6 + 0.05) for x in c))
    m_ouro = metal("ouro_" + tag, a)
    m_gema = cristal("gema_" + tag, a)
    if it["brilho"] <= 0.0:
        bs = m_gema.node_tree.nodes["Principled BSDF"]
        bs.inputs["Emission Strength"].default_value = 0.6
    pecas = []
    cabeca = {"Head", "neck_01"}
    if e == "hood":
        def corta_rosto(co):
            return co.y < -0.02 and 1.6 < co.z < 1.76 and abs(co.x) < 0.075
        def ponta(co):
            return 0.03 + 0.05 * max(0.0, co.y) * 8.0 * max(0.0, co.z - 1.66) * 6.0
        o = _grosso(casca(body, tag + "_capuz", cabeca, 0.5, 0.045, m_pano, alarga=ponta, corta=corta_rosto))
        dobras(o, 0.008)
        pecas.append(o)
        # gola do capuz caindo sobre os ombros
        g = _grosso(casca(body, tag + "_gola", {"neck_01", "spine_03", "clavicle_l", "clavicle_r"}, 0.3, 0.035, m_pano,
            corta=lambda co: co.z < 1.36 or co.z > 1.6 or abs(co.x) > 0.24))
        dobras(g, 0.01)
        pecas.append(g)
    elif e in ("helm",):
        # elmo de guerra sombrio: cúpula ALTA e pontuda (facetada, nada redonda), máscara de cavaleiro
        # na frente (placa reta com fendas dos olhos e do respiro), bochechas anguladas, queixo em bico,
        # coroa de espetos compridos e dois cornos longos
        hz = _osso_pos(arm, "Head").z
        m_escuro = metal("escuro_" + tag, (0.012, 0.012, 0.016))

        def prende(o):
            bpy.context.view_layer.update()
            _no_osso(o, arm, "Head", o.location)
            pecas.append(o)
            return o
        # cúpula: poucas faces (facetada) e muito comprida, termina em ponta
        perfil = [(0.112, hz - 0.095), (0.12, hz - 0.03), (0.118, hz + 0.06), (0.108, hz + 0.14), (0.085, hz + 0.23),
                  (0.058, hz + 0.34), (0.03, hz + 0.46), (0.0015, hz + 0.62)]
        cup = _torno(tag + "_cupula", perfil, m_metal, 10)
        cup.location.y = 0.012
        cup.scale = (1.0, 1.12, 1.0)
        for p_ in cup.data.polygons:
            p_.use_smooth = False
        prende(cup)
        # nervura central da cúpula (crista afiada)
        crista = _cubo(tag + "_crista", (0.012, 0.2, 0.012), (0, 0.045, hz + 0.3), m_ouro, 0.002)
        crista.rotation_euler = (math.radians(-38), 0, 0)
        prende(crista)
        # máscara: placa reta na frente
        placa = _cubo(tag + "_mascara", (0.15, 0.028, 0.21), (0, -0.124, hz + 0.01), m_metal, 0.004)
        placa.rotation_euler = (math.radians(-6), 0, 0)
        prende(placa)
        # nariz/testa em bico (cunha apontando para a frente)
        bico = _torno(tag + "_bico", [(0.03, 0.0), (0.02, 0.07), (0.0015, 0.16)], m_metal, 4)
        bico.rotation_euler = (math.radians(98), 0, 0)
        bico.location = (0, -0.115, hz + 0.075)
        for p_ in bico.data.polygons:
            p_.use_smooth = False
        prende(bico)
        # fendas dos olhos (inclinadas, brilhando) e do respiro
        for sx in (-1, 1):
            ol = _cubo(tag + "_olho%d" % sx, (0.052, 0.012, 0.013), (sx * 0.042, -0.141, hz + 0.047), m_gema, 0.002)
            ol.rotation_euler = (0, math.radians(sx * -16), 0)
            prende(ol)
        for k in range(4):
            r_ = _cubo(tag + "_respiro%d" % k, (0.012, 0.01, 0.045), (-0.03 + 0.02 * k, -0.141, hz - 0.045), m_escuro, 0.001)
            prende(r_)
        # bochechas anguladas e queixo em bico
        for sx in (-1, 1):
            bo = _cubo(tag + "_bochecha%d" % sx, (0.03, 0.1, 0.17), (sx * 0.108, -0.04, hz + 0.0), m_metal, 0.004)
            bo.rotation_euler = (0, 0, math.radians(sx * 14))
            prende(bo)
        queixo = _torno(tag + "_queixo", [(0.04, 0.0), (0.026, 0.05), (0.0015, 0.1)], m_metal, 5)
        queixo.rotation_euler = (math.radians(122), 0, 0)
        queixo.location = (0, -0.13, hz - 0.085)
        for p_ in queixo.data.polygons:
            p_.use_smooth = False
        prende(queixo)
        # coroa de espetos compridos em volta da base da cúpula (os de trás mais altos)
        n = 9
        for k in range(n):
            a_ = math.radians(-160 + 320.0 * k / (n - 1))   # 0 = frente
            alt = 0.17 + 0.16 * (abs(a_) / math.radians(160)) ** 1.4 + (0.05 if k % 2 == 0 else 0.0)
            ex = math.sin(a_) * 0.112
            ey = -math.cos(a_) * 0.112 + 0.012
            esp = _torno(tag + "_espeto%d" % k, [(0.022, 0.0), (0.014, alt * 0.4), (0.006, alt * 0.8), (0.0015, alt)], m_metal, 6)
            esp.location = (ex, ey, hz + 0.1)
            esp.rotation_euler = (math.radians(18) * math.cos(a_) * -1, math.radians(18) * math.sin(a_), 0)
            for p_ in esp.data.polygons:
                p_.use_smooth = False
            prende(esp)
        # dois cornos longos e finos, para cima e para fora
        for sx in (-1, 1):
            corno = _torno(tag + "_corno%d" % sx, [(0.026, 0.0), (0.02, 0.14), (0.012, 0.3), (0.005, 0.42), (0.0015, 0.5)], m_metal, 6)
            corno.location = (sx * 0.08, 0.02, hz + 0.12)
            corno.rotation_euler = (math.radians(-6), math.radians(sx * 26), 0)
            for p_ in corno.data.polygons:
                p_.use_smooth = False
            prende(corno)
    elif e in ("wizardhat",):
        topo = _osso_pos(arm, "Head").z + 0.13
        perfil = [(0.0, topo - 0.02), (0.24, topo - 0.03), (0.25, topo - 0.015), (0.11, topo - 0.005),
                  (0.1, topo + 0.06), (0.075, topo + 0.16), (0.045, topo + 0.27), (0.015, topo + 0.36), (0.001, topo + 0.4)]
        o = _torno(tag + "_chapeu", perfil, m_pano)
        o.location.y = 0.02
        # ponta caída para trás
        for v in o.data.vertices:
            k = max(0.0, v.co.z - (topo + 0.12)) / 0.28
            v.co.y += 0.12 * k * k
        pecas.append(o)
        f = _torno(tag + "_faixa", [(0.104, topo - 0.004), (0.1, topo + 0.035)], m_ouro)
        f.location.y = 0.02
        pecas.append(f)
        for p in (o, f):
            bpy.context.view_layer.update()
            _no_osso(p, arm, "Head", p.location)
    elif e == "circlet":
        hz = _osso_pos(arm, "Head").z + 0.085
        o = _toro(tag + "_diadema", 0.098, 0.009, (0, 0.012, hz), m_ouro, esc=(1, 1.12, 1))
        g = _esfera(tag + "_gema", 0.018, (0, -0.1, hz + 0.01), m_gema, (1, 0.6, 1.3))
        for p in (o, g):
            bpy.context.view_layer.update()
            _no_osso(p, arm, "Head", p.location)
            pecas.append(p)
    elif e == "turban":
        # turbante indiano: só o alto da cabeça (acima das sobrancelhas), com faixas cruzadas,
        # copa arredondada, broche e pena na frente; o rosto fica todo à mostra
        z0 = _osso_pos(arm, "Head").z + 0.145
        partes = [_esfera(tag + "_copa", 0.108, (0, 0.016, z0 + 0.022), m_pano, (1.02, 1.14, 0.78))]
        # (raio, grossura, altura, inclinação para o lado, inclinação para trás)
        for k, (r, g_, dz, lado, tras) in enumerate([(0.100, 0.021, 0.002, 0.0, -0.10), (0.099, 0.019, 0.024, 0.30, 0.0),
                (0.099, 0.019, 0.024, -0.30, 0.0), (0.084, 0.018, 0.055, 0.16, 0.12), (0.080, 0.017, 0.060, -0.18, 0.08),
                (0.052, 0.016, 0.088, 0.0, 0.18)]):
            partes.append(_toro(tag + "_faixa%d" % k, r, g_, (0, 0.016, z0 + dz), m_pano, esc=(1.03, 1.14, 1), rot=(tras, lado, 0)))
        partes.append(_toro(tag + "_friso", 0.103, 0.006, (0, 0.016, z0 - 0.013), m_ouro, esc=(1.04, 1.15, 1), rot=(-0.10, 0, 0)))
        partes.append(_esfera(tag + "_gema", 0.021, (0, -0.128, z0 + 0.03), m_gema, (1, 0.6, 1.25)))
        partes.append(_esfera(tag + "_pena", 0.02, (0, -0.108, z0 + 0.095), m_ouro, (0.7, 0.45, 2.4)))
        for o in partes:
            bpy.context.view_layer.update()
            _no_osso(o, arm, "Head", o.location)
            pecas.append(o)
    elif e in ("robe",):
        o = _grosso(casca(body, tag + "_tunica", {"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r",
            "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "neck_01"}, 0.4, 0.02, m_pano,
            alarga=lambda co: 0.035 * max(0.0, min(1.0, (abs(co.x) - 0.45) / 0.2)),
            corta=lambda co: co.z > 1.58 or abs(co.x) > 0.68))
        dobras(o, 0.014)
        s = saia(arm, tag + "_saia", m_pano)
        dobras(s, 0.014)
        pecas += [o, s, roupas.faixa_barra(arm, m_ouro), roupas.cinto(arm, m_couro if sum(c) > 0.3 else couro("cinto_" + tag, (0.08, 0.05, 0.03)), m_ouro)]
    elif e == "apron":
        # avental: peitilho estreito, pano da frente até o joelho e cordão na cintura
        pecas.append(_grosso(casca(body, tag + "_peitilho", {"pelvis", "spine_01", "spine_02", "spine_03"}, 0.45, 0.028, m_pano,
            corta=lambda co: co.z > 1.34 or co.z < 0.98 or abs(co.x) > 0.13 or co.y > -0.02), 0.008))
        s = saia(arm, tag + "_saia", m_pano, z_top=1.03, z_bot=0.55, r_top=(0.2, 0.16), r_bot=(0.27, 0.22), aneis=6)
        bm = bmesh.new()
        bm.from_mesh(s.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y > -0.04], context="VERTS")  # só a frente
        bm.to_mesh(s.data)
        bm.free()
        dobras(s, 0.008)
        pecas += [s, roupas.cinto(arm, m_pano, m_pano)]
    elif e == "vest":
        frente = False
        o = _grosso(casca(body, tag + "_colete", {"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"}, 0.45, 0.024,
            m_pano if frente else m_couro, corta=lambda co: co.z > 1.52 or abs(co.x) > 0.24 or co.z < 0.9 or (frente and co.y > 0.0)), 0.01)
        pecas.append(o)
        if not frente:
            for k in range(4):
                b = _esfera(tag + "_botao%d" % k, 0.009, (0, -0.135, 1.42 - k * 0.1), m_ouro)
                bpy.context.view_layer.update()
                _no_osso(b, arm, "spine_02", b.location)
                pecas.append(b)
    elif e in ("cape", "wolfcape"):
        o = capa(arm, tag + "_capa", m_pano)
        dobras(o, 0.014)
        pecas.append(o)
        fe = _esfera(tag + "_fecho", 0.022, (0, -0.12, 1.47), m_ouro, (1, 0.5, 1))
        bpy.context.view_layer.update()
        _no_osso(fe, arm, "spine_03", fe.location)
        pecas.append(fe)
        if e == "wolfcape":
            m_pelo = tecido("pelo_" + tag, tuple(x * 0.7 for x in c), 60.0)
            g = _toro(tag + "_gola", 0.15, 0.05, (0, 0.03, 1.5), m_pelo, esc=(1.05, 0.85, 0.7))
            bpy.context.view_layer.update()
            _no_osso(g, arm, "spine_03", g.location)
            dobras(g, 0.03, 0.03)
            pecas.append(g)
    elif e == "pauldron":
        for lado in "lr":
            pecas.append(roupas.ombreira(arm, lado, m_metal))
            sx = 1 if lado == "l" else -1
            for k, (dx, dy, alt) in enumerate(((0.0, 0.0, 0.15), (0.07, 0.05, 0.11), (-0.06, 0.06, 0.1))):
                pecas.append(_espeto(tag + "_pico_%s%d" % (lado, k), (sx * (0.24 + dx), 0.05 + dy, 1.56), (math.radians(-6 * k), sx * math.radians(18 + 8 * k), 0), alt, 0.024, m_metal, arm, "upperarm_" + lado))
            r = _toro(tag + "_borda_" + lado, 0.085, 0.01, (sx * 0.25, 0.05, 1.49), m_ouro, esc=(1, 1.1, 1), rot=(0, sx * math.radians(-25), 0))
            bpy.context.view_layer.update()
            _no_osso(r, arm, "upperarm_" + lado, r.location)
            pecas.append(r)
    elif e == "plate":
        # peitoral de guerra sombrio: placas de ferro, gorjal com espetos e cinto com ponta
        pecas.append(_grosso(casca(body, tag + "_peitoral", {"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"}, 0.45, 0.03, m_metal,
            corta=lambda co: co.z > 1.56 or abs(co.x) > 0.27 or co.z < 0.92), 0.012))
        gorj = _toro(tag + "_gorjal", 0.105, 0.02, (0, -0.005, 1.56), m_ouro, esc=(1, 1.05, 1))
        bpy.context.view_layer.update()
        _no_osso(gorj, arm, "spine_03", gorj.location)
        pecas.append(gorj)
        for sx in (-1, 1):
            pecas.append(_espeto(tag + "_pico_p%d" % sx, (sx * 0.1, -0.12, 1.42), (math.radians(-80), 0, sx * math.radians(-12)), 0.12, 0.022, m_metal, arm, "spine_03"))
            pecas.append(_espeto(tag + "_pico_g%d" % sx, (sx * 0.085, -0.02, 1.57), (math.radians(-10), sx * math.radians(25), 0), 0.12, 0.018, m_metal, arm, "spine_03"))
        pecas.append(_espeto(tag + "_pico_c", (0, -0.14, 1.0), (math.radians(-90), 0, 0), 0.11, 0.025, m_metal, arm, "pelvis"))
    elif e == "greaves":
        pecas.append(_grosso(casca(body, tag + "_grevas", {"thigh_l", "thigh_r", "calf_l", "calf_r", "pelvis"}, 0.5, 0.026, m_metal,
            corta=lambda co: co.z > 1.05), 0.012))
        for lado, x in (("l", 1), ("r", -1)):
            jo = _osso_pos(arm, "calf_" + lado)
            pecas.append(_espeto(tag + "_joelho_" + lado, (jo.x, jo.y - 0.1, jo.z), (math.radians(-90), 0, 0), 0.13, 0.03, m_metal, arm, "calf_" + lado))
    elif e == "gauntlets":
        pecas.append(_grosso(casca(body, tag + "_manoplas", {"hand_l", "hand_r"} | DEDOS, 0.3, 0.014, m_metal), 0.008))
        for lado in "lr":
            pu = _osso_pos(arm, "lowerarm_" + lado)
            sx = 1 if lado == "l" else -1
            pecas.append(_grosso(casca(body, tag + "_braco_" + lado, {"lowerarm_" + lado}, 0.3, 0.03, m_metal), 0.012))
            for k in range(2):
                pecas.append(_espeto(tag + "_pua_%s%d" % (lado, k), (pu.x + sx * (0.06 + 0.07 * k), pu.y + 0.04, pu.z + 0.05), (0, sx * math.radians(-80), 0), 0.1, 0.017, m_metal, arm, "lowerarm_" + lado, 6))
    elif e == "sabatons":
        pecas.append(_grosso(casca(body, tag + "_botas", {"foot_l", "foot_r", "ball_l", "ball_r", "calf_l", "calf_r"}, 0.4, 0.03, m_metal,
            corta=lambda co: co.z > 0.45), 0.012))
        for lado in "lr":
            pe = _osso_pos(arm, "ball_" + lado)
            pecas.append(_espeto(tag + "_ponta_" + lado, (pe.x, pe.y - 0.06, pe.z + 0.02), (math.radians(-90), 0, 0), 0.11, 0.03, m_metal, arm, "foot_" + lado))
    elif e == "gloves":
        pecas.append(_grosso(casca(body, tag + "_luvas", {"hand_l", "hand_r"} | DEDOS, 0.3, 0.006, m_couro), 0.004))
        pecas.append(_grosso(casca(body, tag + "_punho", {"lowerarm_l", "lowerarm_r", "hand_l", "hand_r"}, 0.3, 0.02, m_couro,
            corta=lambda co: abs(co.x) < 0.62 or abs(co.x) > 0.72), 0.006))
    elif e == "pants":
        pecas.append(_grosso(casca(body, tag + "_calca", {"thigh_l", "thigh_r", "calf_l", "calf_r", "pelvis"}, 0.5, 0.014, m_pano,
            corta=lambda co: co.z > 1.05), 0.006))
    elif e in ("kilt", "wolfskirt"):
        s = saia(arm, tag + "_saia", m_pano, z_top=1.02, z_bot=0.55, r_bot=(0.3, 0.24), aneis=6)
        dobras(s, 0.012)
        pecas += [s, roupas.cinto(arm, m_couro if e == "kilt" else couro("cinto_" + tag, (0.06, 0.03, 0.02)), m_ouro)]
    elif e in ("boots", "sandals"):
        alto = 0.42 if e == "boots" else 0.1
        pecas.append(_grosso(casca(body, tag + "_botas", {"foot_l", "foot_r", "ball_l", "ball_r", "calf_l", "calf_r"}, 0.4, 0.02 if e == "boots" else 0.01, m_couro,
            corta=lambda co: co.z > alto), 0.006))
        if e == "boots":
            for lado, x in (("l", 0.1), ("r", -0.1)):
                f = _toro(tag + "_dobra_" + lado, 0.065, 0.014, (x, 0.02, alto - 0.02), m_couro, esc=(1, 1.1, 1))
                bpy.context.view_layer.update()
                _no_osso(f, arm, "calf_" + lado, f.location)
                pecas.append(f)
    elif e in ("staff", "rod", "wand"):
        m_mad = couro("madeira_" + tag, c)
        comp = {"staff": 1.75, "rod": 0.95, "wand": 0.42}[e]
        raio = {"staff": 0.022, "rod": 0.018, "wand": 0.011}[e]
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=raio, depth=comp)
        s = bpy.context.active_object
        s.name = tag + "_haste"
        s.data.materials.append(m_mad)
        top = comp * 0.5
        gr = {"staff": 0.075, "rod": 0.055, "wand": 0.022}[e]
        alt = top + gr * (1.45 if e == "staff" else 0.9)
        g = _esfera(tag + "_cristal", gr, (0, 0, alt), m_gema, (1, 1, 1.15) if e != "wand" else (0.8, 0.8, 1.5))
        g.parent = s
        if e == "staff":
            # garras curvas abraçando o orbe, como uma coroa de galhos
            for k, (an, alto) in enumerate([(0.0, 1.0), (math.pi, 1.0), (math.pi * 0.5, 0.7), (math.pi * 1.5, 0.7)]):
                cx, cy = math.cos(an), math.sin(an)
                pts = [(0.012, -0.03, 0.026), (0.095, 0.045, 0.023), (0.132, 0.13, 0.019), (0.112, 0.215 * alto, 0.014), (0.05, 0.285 * alto, 0.003)]
                gg = _tubo(tag + "_garra%d" % k, [((cx * r, cy * r, top + z), esp) for r, z, esp in pts], m_ouro if k > 1 else m_mad)
                gg.parent = s
                pecas.append(gg)
                esp = _tubo(tag + "_espinho%d" % k, [((cx * 0.118, cy * 0.118, top + 0.12), 0.011), ((cx * 0.185, cy * 0.185, top + 0.17 * alto), 0.001)], m_mad)
                esp.parent = s
                pecas.append(esp)
        elif e == "rod":
            for k in range(3):
                bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.008, depth=gr * 2.6)
                gg = bpy.context.active_object
                an = k * 2 * math.pi / 3
                gg.location = (math.cos(an) * gr * 0.85, math.sin(an) * gr * 0.85, top + gr * 0.6)
                gg.rotation_euler = (math.sin(an) * 0.5, -math.cos(an) * 0.5, 0)
                gg.data.materials.append(m_ouro)
                gg.parent = s
                pecas.append(gg)
        an2 = _torno(tag + "_anel", [(raio * 1.5, top - 0.03), (raio * 1.6, top), (raio * 1.2, top + 0.02)], m_ouro, 16)
        an2.parent = s
        pecas += [s, g, an2]
        if it["brilho"] > 0:
            luz = bpy.data.lights.new("luz_" + tag, "POINT")
            luz.energy = 6.0 * it["brilho"]
            luz.color = a
            lo = bpy.data.objects.new("luz_" + tag, luz)
            bpy.context.scene.collection.objects.link(lo)
            lo.parent = s
            lo.location = (0, 0, top + gr)
            pecas.append(lo)
        # na mão direita: o cajado fica em pé com a mão um pouco abaixo do meio
        _segue_mao(s, arm, "hand_r", {"staff": (0, -0.03, -0.22), "rod": (0, -0.03, 0.18), "wand": (0, -0.04, 0.1)}[e])
    elif e == "martelo":
        # martelo de ferreiro: cabo de madeira e cabeça de ferro (golpe como o da picareta)
        comp = 0.82
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.03, depth=comp)
        s = bpy.context.active_object
        s.name = tag + "_haste"
        s.data.materials.append(couro("madeira_" + tag, c))
        top = comp * 0.5 - 0.05
        cab = _cubo(tag + "_cabeca", (0.1, 0.34, 0.12), (0, 0.03, top), m_ouro, 0.012)
        cab.parent = s
        face = _cubo(tag + "_face", (0.115, 0.07, 0.135), (0, 0.2, top), m_ouro, 0.01)
        face.parent = s
        pecas += [s, cab, face]
        _segue_mao(s, arm, "hand_r", (0, -0.03, 0.0))
    elif e in ("enxada", "serrote", "tesoura", "pilao", "pena", "raspador", "lancadeira", "foice", "vara"):
        # ferramentas dos ofícios. Local: cabo em Z (ponta para cima), fio em +Y. "_esq" é a peça na mão esquerda.
        comp = {"enxada": 0.98, "serrote": 0.62, "tesoura": 0.44, "pilao": 0.36, "pena": 0.40, "raspador": 0.40, "lancadeira": 0.34, "foice": 0.52, "vara": 1.60}[e]
        mad = couro("madeira_" + tag, (0.36, 0.20, 0.10))
        top = comp * 0.5

        def chapa(nome, perfil, esp, mat):
            bm = bmesh.new()
            fa = [[bm.verts.new((x, y, z)) for y, z in perfil] for x in (-esp, esp)]
            bm.faces.new(fa[0])
            bm.faces.new(list(reversed(fa[1])))
            for i in range(len(perfil)):
                j = (i + 1) % len(perfil)
                bm.faces.new((fa[0][i], fa[1][i], fa[1][j], fa[0][j]))
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            o = _malha(nome, bm, mat)
            for p in o.data.polygons:
                p.use_smooth = False
            return o

        def cabo(r, a, b, mat=None):
            o = _torno(tag + "_haste", [(0.001, a), (r * 1.15, a + 0.004), (r, a + 0.03), (r * 0.9, (a + b) / 2), (r, b - 0.02), (0.001, b)], mat or mad, 14)
            return o

        def bloco(nome, tam, pos, mat, bevel):
            """cubo com o tamanho já na malha (maos.py troca a matriz inteira do objeto)"""
            o = _cubo(nome, (1, 1, 1), (0, 0, 0), mat, bevel)
            for v in o.data.vertices:
                v.co = [v.co[i] * tam[i] + pos[i] for i in range(3)]
            return o
        esq = None
        if e == "enxada":
            s = cabo(0.026, -top, top)
            f = [chapa(tag + "_lamina", [(0.02, top - 0.10), (0.02, top - 0.03), (0.17, top - 0.07), (0.30, top - 0.17), (0.29, top - 0.185), (0.16, top - 0.10)], 0.085, m_ouro),
                 _torno(tag + "_olho", [(0.036, top - 0.10), (0.044, top - 0.06), (0.036, top - 0.02)], m_ouro, 12)]
        elif e == "serrote":
            s = bloco(tag + "_haste", (0.034, 0.13, 0.12), (0, 0, -top + 0.05), mad, 0.012)
            dentes = []
            for i in range(17):
                z = -top + 0.12 + i * 0.03
                dentes += [(-0.075 + 0.035 * i / 16.0, z), (-0.095 + 0.035 * i / 16.0, z + 0.015)]
            f = [chapa(tag + "_lamina", dentes + [(0.0, top), (0.06, -top + 0.10)], 0.006, m_ouro)]
            esq = bloco(tag + "_esq", (0.46, 0.13, 0.05), (0, 0, 0), mad, 0.006)
        elif e == "tesoura":
            s = _torno(tag + "_haste", [(0.001, -0.02), (0.022, -0.015), (0.022, 0.015), (0.001, 0.02)], m_ouro, 12)
            f = []
            for sx in (-1, 1):
                l = chapa(tag + "_lam%d" % sx, [(-0.004, -0.03), (0.030, 0.0), (0.020, top * 0.6), (0.0, top), (-0.012, top * 0.5)], 0.007, m_ouro)
                l.rotation_euler = (sx * 0.16, 0, 0)
                a_ = _toro(tag + "_aro%d" % sx, 0.045, 0.013, (0, sx * 0.055, -top + 0.055), mad, (1, 1, 1.25), (0, 1.5708, 0))
                h = _tubo(tag + "_haste%d" % sx, [((0, 0, 0), 0.013), ((0, sx * 0.045, -top * 0.55), 0.011)], m_ouro)
                f += [l, a_, h]
            esq = bloco(tag + "_esq", (0.40, 0.22, 0.035), (0, 0, 0), couro("pano_" + tag, (0.62, 0.55, 0.50)), 0.012)
        elif e == "pilao":
            s = _torno(tag + "_haste", [(0.001, -top), (0.020, -top + 0.01), (0.018, 0.0), (0.028, top - 0.08), (0.042, top - 0.03), (0.030, top), (0.001, top + 0.005)], mad, 16)
            f = []
            esq = _torno(tag + "_esq", [(0.001, -0.04), (0.075, -0.04), (0.085, -0.02), (0.125, 0.05), (0.135, 0.10), (0.118, 0.105), (0.10, 0.05), (0.03, 0.01), (0.001, 0.005)], couro("pedra_" + tag, (0.40, 0.38, 0.36)), 24)
        elif e == "pena":
            s = _tubo(tag + "_haste", [((0, 0.05, -top), 0.004), ((0, 0.02, -0.05), 0.006), ((0, 0, top - 0.05), 0.007), ((0, 0, top), 0.001)], couro("tinta_" + tag, (0.25, 0.2, 0.16)))
            f = [chapa(tag + "_pena", [(0.004, 0.06), (0.055, -0.02), (0.085, -0.12), (0.07, -top + 0.02), (0.05, -top), (-0.005, -0.13), (-0.02, -0.03)], 0.004, couro("pluma_" + tag, (0.86, 0.84, 0.80)))]
            esq = bloco(tag + "_esq", (0.30, 0.24, 0.022), (0, 0, 0), couro("papel_" + tag, (0.80, 0.70, 0.48)), 0.006)
        elif e == "raspador":
            s = cabo(0.024, -top, -0.03)
            f = [chapa(tag + "_lamina", [(-0.015, -0.05), (0.03, -0.05), (0.10, 0.05), (0.10, 0.15), (0.03, top), (-0.02, top - 0.04), (0.02, 0.08)], 0.007, m_ouro)]
            esq = bloco(tag + "_esq", (0.42, 0.26, 0.03), (0, 0, 0), couro("couro_" + tag, (0.42, 0.24, 0.13)), 0.012)
        elif e == "lancadeira":
            s = _torno(tag + "_haste", [(0.001, -top), (0.020, -top + 0.06), (0.036, 0.0), (0.020, top - 0.06), (0.001, top)], mad, 14)
            f = [_torno(tag + "_fio", [(0.026, -0.08), (0.044, -0.05), (0.047, 0.0), (0.044, 0.05), (0.026, 0.08)], couro("seda_" + tag, (0.86, 0.86, 0.90)), 14)]
            esq = bloco(tag + "_esq", (0.38, 0.20, 0.03), (0, 0, 0), couro("seda2_" + tag, (0.80, 0.80, 0.86)), 0.01)
        elif e == "vara":  # vara de pesca: bambu que afina, nós, punho de couro e molinete
            s = _tubo(tag + "_haste", [((0, 0, -top), 0.026), ((0, 0, -top * 0.4), 0.022), ((0, 0.02, top * 0.3), 0.015), ((0, -0.02, top * 0.75), 0.010), ((0, -0.10, top), 0.005)], couro("bambu_" + tag, (0.55, 0.38, 0.14)))
            f = [_torno(tag + "_no%d" % i, [(0.020 - i * 0.003, z - 0.012), (0.028 - i * 0.003, z), (0.020 - i * 0.003, z + 0.012)], mad, 10) for i, z in enumerate((-top * 0.45, -top * 0.1, top * 0.2))]
            f.append(_torno(tag + "_punho", [(0.028, -top + 0.01), (0.036, -top + 0.04), (0.034, -top + 0.34), (0.026, -top + 0.37)], couro("punho_" + tag, (0.28, 0.10, 0.05)), 12))
            carretel = _torno(tag + "_molinete", [(0.001, -0.035), (0.062, -0.033), (0.062, -0.022), (0.034, -0.018), (0.034, 0.018), (0.062, 0.022), (0.062, 0.033), (0.001, 0.035)], m_ouro, 16)
            carretel.rotation_euler = (0, 1.5708, 0)
            carretel.location = (0, 0.075, -top + 0.46)
            f.append(carretel)
        else:  # foice de mão: lâmina em meia-lua
            s = cabo(0.024, -top, -0.05)
            fora, dentro = [], []
            for i in range(15):
                a_ = -1.45 + 2.75 * i / 14.0
                g = 0.050 * math.sin(math.pi * min(1.0, 0.12 + i / 14.0 * 0.88)) ** 0.8
                fora.append((0.19 + 0.205 * math.sin(a_), 0.16 - 0.205 * math.cos(a_)))
                dentro.append((0.19 + (0.205 - g) * math.sin(a_), 0.16 - (0.205 - g) * math.cos(a_)))
            f = [chapa(tag + "_lamina", fora + dentro[::-1], 0.008, m_ouro), _torno(tag + "_olho", [(0.026, -0.08), (0.034, -0.05), (0.018, -0.02)], m_ouro, 12)]
        for o in f:
            o.parent = s
        pecas += [s] + f
        if esq is not None:
            pecas.append(esq)
        _segue_mao(s, arm, "hand_r", (0, -0.03, 0.0))
    elif e in ("picareta", "machado"):
        # ferramenta de coleta: cabo de madeira (cor do item) e cabeça de ferro (cor de destaque).
        # Local: cabo em Z; o fio/ponta de ataque fica em +Y
        comp = 0.82
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.028, depth=comp)
        s = bpy.context.active_object
        s.name = tag + "_haste"
        s.data.materials.append(couro("madeira_" + tag, c))
        top = comp * 0.5 - 0.05
        if e == "picareta":
            for lado, nome in ((1.0, "frente"), (-1.0, "tras")):
                g = _tubo(tag + "_ponta_" + nome, [((0, 0.0, top + 0.03), 0.045), ((0, lado * 0.13, top + 0.02), 0.034),
                          ((0, lado * 0.25, top - 0.03), 0.02), ((0, lado * 0.33, top - 0.11), 0.003)], m_ouro)
                g.parent = s
                pecas.append(g)
        else:
            perfil = [(0.0, 0.06), (0.14, 0.09), (0.23, 0.14), (0.27, 0.01), (0.24, -0.15), (0.12, -0.08), (0.0, -0.07)]
            bm = bmesh.new()
            faces = []
            for x in (-0.022, 0.022):
                faces.append([bm.verts.new((x * (1.0 - y / 0.30), y, top + z)) for y, z in perfil])
            bm.faces.new(faces[0])
            bm.faces.new(list(reversed(faces[1])))
            for i in range(len(perfil)):
                j = (i + 1) % len(perfil)
                bm.faces.new((faces[0][i], faces[1][i], faces[1][j], faces[0][j]))
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            lam = _malha(tag + "_lamina", bm, m_ouro)
            for p in lam.data.polygons:
                p.use_smooth = False
            lam.parent = s
            nuca = _cubo(tag + "_nuca", (0.06, 0.09, 0.11), (0, -0.06, top), m_ouro)
            nuca.parent = s
            pecas += [lam, nuca]
        olho = _torno(tag + "_olho", [(0.04, top - 0.05), (0.046, top), (0.04, top + 0.06)], m_ouro, 12)
        olho.parent = s
        pecas += [s, olho]
        _segue_mao(s, arm, "hand_r", (0, -0.03, 0.0))
    elif e == "book":
        # grimório ABERTO em V: lombada embaixo ao longo da frente, capas subindo para os lados,
        # folhas soltas e um selo brilhando. Tudo preso a um vazio; maos.py o põe sobre a palma.
        m_pap = couro("papel_" + tag, (0.72, 0.66, 0.52))
        raiz = bpy.data.objects.new(tag + "_livro", None)
        bpy.context.scene.collection.objects.link(raiz)
        raiz.location = (0.4, -0.34, 1.3)
        lv = []
        ab = math.radians(27)
        for k, sx in enumerate((-1, 1)):
            gira = (0, -sx * ab, 0)

            def no_lado(x, y, z):
                return (sx * (x * math.cos(ab)) - sx * z * math.sin(ab), y, x * math.sin(ab) + z * math.cos(ab))
            cp = _cubo(tag + "_capa%d" % k, (0.215, 0.31, 0.022), no_lado(0.108, 0, 0), m_couro, 0.004)
            fl = _cubo(tag + "_folhas%d" % k, (0.19, 0.28, 0.034), no_lado(0.1, 0, 0.027), m_pap, 0.006)
            cp.rotation_euler = fl.rotation_euler = gira
            lv += [cp, fl]
            for j, y in enumerate((-0.148, 0.148)):
                q = _cubo(tag + "_canto%d%d" % (k, j), (0.045, 0.028, 0.034), no_lado(0.198, y, 0), m_ouro, 0.003)
                q.rotation_euler = gira
                lv.append(q)
            borda = _cubo(tag + "_filete%d" % k, (0.012, 0.31, 0.03), no_lado(0.215, 0, 0), m_ouro, 0.002)
            borda.rotation_euler = gira
            selo = _toro(tag + "_selo%d" % k, 0.048, 0.007, no_lado(0.11, 0, -0.016), m_gema, rot=gira)
            runa = _toro(tag + "_runa%d" % k, 0.04, 0.005, no_lado(0.1, 0.0, 0.047), m_gema, rot=gira)
            folha = _cubo(tag + "_solta%d" % k, (0.13, 0.24, 0.004), (sx * 0.045, 0, 0.115), m_pap, 0.001)
            folha.rotation_euler = (0, -sx * math.radians(64), 0)
            lv += [borda, selo, runa, folha]
        lomb = _cubo(tag + "_lombada", (0.04, 0.32, 0.045), (0, 0, -0.004), m_ouro, 0.006)
        nucleo = _esfera(tag + "_nucleo", 0.026, (0, 0, 0.2), m_gema)
        lv += [lomb, nucleo]
        for k, (x, y, z) in enumerate([(-0.1, -0.06, 0.2), (0.08, 0.08, 0.23), (0.02, -0.11, 0.27), (-0.05, 0.1, 0.29)]):
            q = _cubo(tag + "_glifo%d" % k, (0.022, 0.008, 0.03), (x, y, z), m_gema, 0.001)
            lv.append(q)
        for p in lv:
            p.parent = raiz
            pecas.append(p)
        pecas.append(raiz)
    elif e == "mimic":
        # escudo mímico preso ao antebraço esquerdo: na pose de descanso (braço em T) fica por cima do
        # antebraço, deitado; com o braço caído, fica em pé do lado de fora, segurado pela mão
        hp = _osso_pos(arm, "hand_l")
        la = _osso_pos(arm, "lowerarm_l")
        cx = (hp.x + la.x) * 0.5 + 0.02
        cz = (hp.z + la.z) * 0.5 + 0.075
        corpo = _cubo(tag + "_escudo", (0.45, 0.37, 0.05), (cx, hp.y, cz), m_couro, 0.02)
        borda = _cubo(tag + "_borda", (0.47, 0.39, 0.035), (cx, hp.y, cz - 0.004), m_ouro, 0.01)
        boca = _cubo(tag + "_boca", (0.26, 0.035, 0.02), (cx - 0.03, hp.y, cz + 0.03), couro("boca_" + tag, (0.05, 0.01, 0.01)), 0.004)
        dentes = [_cubo(tag + "_dente%d" % k, (0.018, 0.016, 0.02), (cx - 0.14 + k * 0.04, hp.y + 0.02 * (1 if k % 2 else -1), cz + 0.042), m_ouro, 0.002) for k in range(7)]
        olhos = [_esfera(tag + "_olho%d" % k, 0.022, (cx + 0.1, hp.y + sy * 0.07, cz + 0.035), m_gema, (1, 1, 0.5)) for k, sy in enumerate((-1, 1))]
        for p in [corpo, borda, boca] + dentes + olhos:
            bpy.context.view_layer.update()
            _no_osso(p, arm, "lowerarm_l", p.location)
            pecas.append(p)
    elif e == "amulet":
        n = _osso_pos(arm, "neck_01")
        pend = _toro(tag + "_aro", 0.026, 0.006, (0, n.y - 0.135, n.z - 0.16), m_ouro, rot=(math.radians(80), 0, 0))
        gema = _esfera(tag + "_gema", 0.022, (0, n.y - 0.137, n.z - 0.16), m_gema, (1, 0.6, 1))
        cords = []
        for k, sx in enumerate((-1, 1)):
            a0 = (sx * 0.07, n.y + 0.01, n.z - 0.02)
            a1 = (sx * 0.012, n.y - 0.13, n.z - 0.135)
            mid = tuple((x + y) * 0.5 for x, y in zip(a0, a1))
            dv = [y - x for x, y in zip(a0, a1)]
            ln = math.sqrt(sum(x * x for x in dv))
            bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.003, depth=ln, location=mid)
            cy = bpy.context.active_object
            cy.name = tag + "_corrente%d" % k
            cy.rotation_mode = "QUATERNION"
            from mathutils import Vector as _V
            cy.rotation_quaternion = _V(dv).to_track_quat("Z", "Y")
            cy.data.materials.append(m_ouro)
            cords.append(cy)
        for p in cords + [pend, gema]:
            bpy.context.view_layer.update()
            _no_osso(p, arm, "spine_03", p.location)
            pecas.append(p)
    elif e == "ring":
        dp = _osso_pos(arm, "ring_01_r")
        r = _toro(tag + "_anel", 0.011, 0.0028, dp, m_ouro, rot=(math.radians(75), 0, math.radians(20)))
        g = _esfera(tag + "_gema", 0.0055, (dp.x, dp.y, dp.z + 0.0135), m_gema)
        for p in (r, g):
            bpy.context.view_layer.update()
            _no_osso(p, arm, "ring_01_r", p.location)
            pecas.append(p)
    return pecas
