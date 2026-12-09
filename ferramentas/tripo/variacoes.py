# Variações de um modelo com esqueleto, aplicadas antes de renderizar (sprites_tripo.py):
#   "matiz": [de, ate, nova, k_sat, k_val]  troca a cor das partes cujo matiz está entre "de" e "ate"
#   "tinta": [r, g, b]                      multiplica a textura (pelagens e peles diferentes)
#   "magro": 0.7                            afina tronco, braços e pernas em volta dos ossos
#   "cabeca": "gigante" | "goblin"          só no ciclope: tira o chifre, dois olhos no lugar de um
#   "arma": "lanca" | "cajado"              na mão direita
#   "coroa": true
import bpy, bmesh, math
from mathutils import Matrix, Vector


def lin(h):
    v = [int(h[i:i + 2], 16) / 255.0 for i in (1, 3, 5)]
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in v] + [1.0]


def material(nome, cor, rug=0.6, brilho=0.0, metal=0.0):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = lin(cor)
    b.inputs["Roughness"].default_value = rug
    b.inputs["Metallic"].default_value = metal
    if brilho:
        b.inputs["Emission Color"].default_value = lin(cor)
        b.inputs["Emission Strength"].default_value = brilho
    return m


def recolorir(meshes, matiz=None, tinta=None):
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
            saida = b.inputs["Base Color"].links[0].from_socket

            def conta(op, x, y):
                n = nt.nodes.new("ShaderNodeMath")
                n.operation = op
                for i, v in enumerate((x, y)):
                    if isinstance(v, (int, float)):
                        n.inputs[i].default_value = v
                    else:
                        nt.links.new(v, n.inputs[i])
                return n.outputs[0]

            def mistura(modo, fator, a_, b_):
                n = nt.nodes.new("ShaderNodeMix")
                n.data_type = "RGBA"
                n.blend_type = modo
                if isinstance(fator, (int, float)):
                    n.inputs[0].default_value = fator
                else:
                    nt.links.new(fator, n.inputs[0])
                nt.links.new(a_, n.inputs[6])
                if isinstance(b_, (list, tuple)):
                    n.inputs[7].default_value = tuple(b_)
                else:
                    nt.links.new(b_, n.inputs[7])
                return n.outputs[2]

            if matiz:
                de, ate, nova, ks, kv = matiz
                sep = nt.nodes.new("ShaderNodeSeparateColor")
                sep.mode = "HSV"
                nt.links.new(saida, sep.inputs[0])
                dentro = conta("MULTIPLY", conta("GREATER_THAN", sep.outputs[0], de), conta("LESS_THAN", sep.outputs[0], ate))
                dentro = conta("MULTIPLY", dentro, conta("GREATER_THAN", sep.outputs[1], 0.12))
                comb = nt.nodes.new("ShaderNodeCombineColor")
                comb.mode = "HSV"
                comb.inputs[0].default_value = nova
                nt.links.new(conta("MULTIPLY", sep.outputs[1], ks), comb.inputs[1])
                nt.links.new(conta("MULTIPLY", sep.outputs[2], kv), comb.inputs[2])
                saida = mistura("MIX", dentro, saida, comb.outputs[0])
            if tinta:
                saida = mistura("MULTIPLY", 1.0, saida, list(tinta) + [1.0])
            nt.links.new(saida, b.inputs["Base Color"])


def _perto(p, a, b):
    d = b - a
    t = max(0.0, min(1.0, (p - a).dot(d) / max(1e-9, d.length_squared)))
    return a + d * t


def emagrecer(arm, meshes, k):
    ossos = {b.name: (arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local) for b in arm.data.bones}

    def fator(n):
        if n in ("Head", "NeckTwist02"):
            return 1.0
        if n.endswith("Hand") or n.endswith("Foot") or n.endswith("ToeBase"):
            return 1.0 - (1.0 - k) * 0.35
        if "arm" in n or "Thigh" in n or "Calf" in n:
            return k
        return 1.0 - (1.0 - k) * 0.75  # tronco

    for o in meshes:
        nomes = [g.name for g in o.vertex_groups]
        M, Mi = o.matrix_world.copy(), o.matrix_world.inverted()
        for v in o.data.vertices:
            p = M @ v.co
            soma, alvo = 0.0, Vector((0, 0, 0))
            for g in v.groups:
                n = nomes[g.group]
                if n in ossos and g.weight > 0.001:
                    q = _perto(p, *ossos[n])
                    alvo += (q + (p - q) * fator(n)) * g.weight
                    soma += g.weight
            if soma > 0:
                v.co = Mi @ (alvo / soma)


def _objeto(nome, bm, mat):
    me = bpy.data.meshes.new(nome)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def cone(base, ponta, r1, mat, r2=None, seg=10):
    base, ponta = Vector(base), Vector(ponta)
    d = ponta - base
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r1 * 0.08 if r2 is None else r2, depth=d.length)
    o = _objeto("cone", bm, mat)
    o.matrix_world = Matrix.Translation(base + d / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def esfera(c, r, mat, achata=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r)
    o = _objeto("esfera", bm, mat)
    o.matrix_world = Matrix.Translation(Vector(c)) @ Matrix.Diagonal(Vector(achata)).to_4x4()
    return o


def prender(objs, arm, osso):
    for o in objs:
        bpy.context.view_layer.update()
        M = o.matrix_world.copy()
        o.parent = arm
        o.parent_type = "BONE"
        o.parent_bone = osso
        bpy.context.view_layer.update()
        o.matrix_world = M


# medidas do rosto do ciclope_rig.glb (altura do modelo = 1,064)
OLHO = Vector((-0.004, 0.0, 0.950))
CRANIO, RAIOS = Vector((-0.004, -0.012, 0.967)), Vector((0.052, 0.064, 0.061))


def cabeca_do_ciclope(arm, corpo, tipo, spec):
    """chifre achatado no crânio, olho único coberto de pele e dois olhos pequenos"""
    pele = material("pele_rosto", spec.get("pele", "#8d6446"), 0.65)
    corpo.data.materials.append(pele)
    idx = len(corpo.data.materials) - 1
    M, Mi = corpo.matrix_world.copy(), corpo.matrix_world.inverted()
    frente = 0.0
    for v in corpo.data.vertices:
        p = M @ v.co
        if p.x < -0.046 and p.z > 0.953:  # chifre
            q = p - CRANIO
            n = math.sqrt(sum((q[i] / RAIOS[i]) ** 2 for i in range(3)))
            if n > 0.96:
                v.co = Mi @ (CRANIO + q * (0.96 / n))
        if math.hypot(p.x - OLHO.x, p.z - OLHO.z) < 0.012:
            frente = min(frente, p.y)
    plano = frente + 0.016
    no_olho = set()
    for v in corpo.data.vertices:
        p = M @ v.co
        d = math.hypot(p.x - OLHO.x, (p.z - OLHO.z) * 1.15)
        if d < 0.036 and p.y < -0.04:
            no_olho.add(v.index)
            if p.y < plano:
                p.y = plano + (p.y - plano) * 0.12
                v.co = Mi @ p
    for f in corpo.data.polygons:
        if all(i in no_olho for i in f.vertices):
            f.material_index = idx
    branco = material("branco", "#d8d0b8", 0.3)
    iris = material("iris", "#ffb000" if tipo == "goblin" else "#2a1a0c", 0.25, 1.6 if tipo == "goblin" else 0.0)
    escuro = material("sobrancelha", spec.get("cabelo", "#2c1c10"), 0.8)
    novos = []
    y = plano - 0.003
    g = 1.0 if tipo == "goblin" else 1.22  # olhos maiores no gigante, para se ver de longe
    for s in (-1, 1):
        x = OLHO.x + s * 0.019
        novos.append(esfera((x, y, 0.953), 0.0095 * g, branco, (1.15, 0.6, 0.75)))
        novos.append(esfera((x - s * 0.002, y - 0.0058 * g, 0.953), 0.0048 * g, iris, (1, 0.5, 1)))
        # sobrancelha caída para o meio: cara de bravo
        novos.append(cone((x - s * 0.013, y - 0.007, 0.961), (x + s * 0.015, y - 0.002, 0.971), 0.0055, escuro, 0.003))
    if tipo == "goblin":
        orelha = material("orelha", spec.get("pele", "#5c7a2c"), 0.65)
        dentro = material("orelha_dentro", "#6e4a34", 0.7)
        for s in (-1, 1):
            base = (CRANIO.x + s * 0.048, 0.0, 0.964)
            ponta = (CRANIO.x + s * 0.150, 0.028, 1.012)
            novos.append(cone(base, ponta, 0.021, orelha, 0.001, 8))
            novos.append(cone((base[0] + s * 0.008, -0.008, 0.965), (ponta[0] - s * 0.03, 0.012, 0.998), 0.009, dentro, 0.001, 6))
        novos.append(cone((OLHO.x, y + 0.004, 0.945), (OLHO.x, y - 0.040, 0.922), 0.011, orelha, 0.002, 8))
        for s in (-1, 1):  # presinhas tortas
            novos.append(cone((OLHO.x + s * 0.014, y + 0.002, 0.907), (OLHO.x + s * 0.019, y - 0.004, 0.924), 0.0035, material("dente", "#d8cc9c", 0.4), 0.0005, 6))
    else:
        cabelo = material("cabelo", spec.get("cabelo", "#2c1c10"), 0.9)
        # nariz humano
        nariz = material("nariz", spec.get("pele", "#8d6446"), 0.65)
        novos.append(cone((OLHO.x, y + 0.002, 0.956), (OLHO.x, y - 0.014, 0.932), 0.006, nariz, 0.008))
        # cabelo: calota no alto e atrás, mechas na nuca
        novos.append(esfera((CRANIO.x, -0.006, 0.998), 0.058, cabelo, (1.1, 1.12, 0.84)))
        novos.append(esfera((CRANIO.x, 0.024, 0.958), 0.052, cabelo, (1.12, 0.82, 1.05)))
        for k in range(9):
            a = math.pi * (0.08 + 0.105 * k)
            x, yy = CRANIO.x + math.cos(a) * 0.055, 0.008 + math.sin(a) * 0.05
            novos.append(cone((x, yy, 0.975), (x * 1.15, yy + 0.016, 0.905 - 0.008 * (k % 3)), 0.016, cabelo, 0.003, 7))
        # barba cheia
        novos.append(esfera((OLHO.x, plano + 0.012, 0.896), 0.031, cabelo, (1.25, 0.75, 0.85)))
        for k in range(7):
            x = OLHO.x + (k - 3) * 0.011
            novos.append(cone((x, plano + 0.008, 0.900), (x * 1.2, plano - 0.004, 0.852 + 0.006 * abs(k - 3)), 0.011, cabelo, 0.001, 6))
        novos.append(cone((OLHO.x - 0.026, plano - 0.002, 0.913), (OLHO.x + 0.026, plano - 0.002, 0.913), 0.0045, cabelo, 0.0045))
    prender(novos, arm, "Head")
    return novos


def coroa(arm):
    ouro = material("ouro", "#e0a820", 0.3, 0.15, 0.9)
    c = Vector((CRANIO.x, CRANIO.y, 1.022))
    novos = []
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=18, radius1=0.043, radius2=0.048, depth=0.024)
    aro = _objeto("aro", bm, ouro)
    aro.location = c
    novos.append(aro)
    for i in range(6):
        a = i / 6 * 2 * math.pi
        x, y = c.x + math.cos(a) * 0.046, c.y + math.sin(a) * 0.046
        novos.append(cone((x, y, c.z + 0.008), (x, y, c.z + 0.045), 0.011, ouro, 0.001, 6))
    novos.append(esfera((c.x, c.y - 0.048, c.z), 0.008, material("rubi", "#d01020", 0.2, 1.0)))
    prender(novos, arm, "Head")
    return novos


def arma(arm, tipo, alt):
    """lança ou cajado em pé na mão direita; chamar com o modelo já na pose parada"""
    bpy.context.view_layer.update()
    mao = arm.matrix_world @ arm.pose.bones["R_Hand"].head
    ponta_mao = arm.matrix_world @ arm.pose.bones["R_Hand"].tail
    m = mao.lerp(ponta_mao, 0.6)
    u = alt / 1.8  # "alt" = altura do modelo nas unidades dele
    madeira = material("madeira", "#4a2e18", 0.8)
    base = m + Vector((0, 0.02 * u, -0.62 * u))
    topo = m + Vector((0, -0.10 * u, 0.88 * u))
    novos = [cone(base, topo, 0.024 * u, madeira, 0.020 * u)]
    d = (topo - base).normalized()
    if tipo == "lanca":
        ferro = material("ferro", "#8a8a90", 0.35, 0.0, 0.9)
        novos.append(cone(topo, topo + d * 0.26 * u, 0.055 * u, ferro, 0.002 * u, 4))
        novos.append(cone(topo - d * 0.05 * u, topo + d * 0.02 * u, 0.038 * u, material("couro", "#5a2418", 0.8), 0.034 * u))
    else:
        osso = material("osso", "#d8ceb0", 0.6)
        brasa = material("brasa", "#7cff40", 0.4, 5.0)
        cranio = topo + d * 0.07 * u
        novos.append(esfera(cranio, 0.085 * u, osso, (0.95, 0.95, 1.05)))
        for s in (-1, 1):
            novos.append(esfera(cranio + Vector((s * 0.032 * u, -0.075 * u, 0.008 * u)), 0.022 * u, brasa))
            novos.append(cone(cranio + Vector((s * 0.06 * u, 0, 0.04 * u)), cranio + Vector((s * 0.17 * u, 0, 0.17 * u)), 0.028 * u, osso, 0.002 * u))
            novos.append(cone(topo - d * 0.06 * u, topo + Vector((s * 0.09 * u, 0, -0.26 * u)), 0.016 * u, material("pena", "#8a1810", 0.9), 0.001 * u, 5))
    prender(novos, arm, "R_Hand")
    return novos


def espada_do_guarda(arm, F, L):
    """Espada de tamanho normal presa ao esqueleto: bainha no quadril esquerdo e uma cópia sacada
    na mão direita. Devolve (cabo na bainha, bainha, espada na mão); sprites_tripo.py mostra uma
    ou outra a cada quadro. Chamar com o modelo na pose parada."""
    bpy.context.view_layer.update()
    aco = material("aco", "#b8bcc6", 0.3, 0.0, 0.9)
    couro = material("couro_bainha", "#2a180c", 0.8)
    punho = material("punho", "#4a2a14", 0.8)
    ouro = material("latao", "#c89830", 0.35, 0.0, 0.9)
    baixo = Vector((0, 0, -1))

    def cabo(boca, d, lado):
        """empunhadura, guarda e pomo saindo de "boca" no sentido contrário à lâmina"""
        return [cone(boca, boca - d * 0.16, 0.019, punho, 0.017),
                cone(boca - lado * 0.085, boca + lado * 0.085, 0.016, ouro, 0.016, 6),
                esfera(boca - d * 0.175, 0.026, ouro)]

    quadril = arm.matrix_world @ arm.pose.bones["Hip"].head
    boca = quadril + L * 0.215 + F * 0.07 + Vector((0, 0, 0.03))
    d = (baixo * 0.9 - F * 0.42 + L * 0.06).normalized()
    bainha = [cone(boca, boca + d * 0.70, 0.033, couro, 0.022, 8),
              cone(boca + d * 0.68, boca + d * 0.74, 0.025, ouro, 0.006, 8),
              cone(boca + d * 0.02, boca + d * 0.08, 0.040, ouro, 0.038, 8)]
    guardada = cabo(boca, d, F)
    prender(bainha + guardada, arm, "Pelvis")

    mao = (arm.matrix_world @ arm.pose.bones["R_Hand"].head).lerp(arm.matrix_world @ arm.pose.bones["R_Hand"].tail, 0.7)
    d = (baixo * 0.9 + F * 0.45).normalized()
    lado = d.cross(L).normalized()
    punho_em = mao + d * 0.08
    lamina = cone(punho_em, punho_em + d * 0.66, 0.034, aco, 0.026, 4)
    ponta = cone(punho_em + d * 0.66, punho_em + d * 0.76, 0.026, aco, 0.001, 4)
    na_mao = [lamina, ponta] + cabo(punho_em, d, lado)
    prender(na_mao, arm, "R_Hand")
    return guardada, bainha, na_mao
