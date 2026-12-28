# Variações de um modelo com esqueleto, aplicadas antes de renderizar (sprites_tripo.py):
#   "matiz": [de, ate, nova, k_sat, k_val]  troca a cor das partes cujo matiz está entre "de" e "ate"
#   "tinta": [r, g, b]                      multiplica a textura (pelagens e peles diferentes)
#   "magro": 0.7                            afina tronco, braços e pernas em volta dos ossos
#   "cabeca": "gigante" | "goblin"          só no ciclope: tira o chifre, dois olhos no lugar de um
#   "arma": "lanca" | "cajado"              na mão direita
#   "coroa": true
import bpy, bmesh, math, copy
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
    cor_iris, luz_iris = {"goblin": ("#ffb000", 1.6), "demonio": ("#ffd000", 7.0), "zumbi": ("#e8e4c8", 0.5)}.get(tipo, ("#2a1a0c", 0.0))
    iris = material("iris", cor_iris, 0.25, luz_iris)
    escuro = material("sobrancelha", spec.get("cabelo", "#2c1c10"), 0.8)
    novos = []
    y = plano - 0.003
    g = {"goblin": 1.0, "demonio": 1.1, "zumbi": 1.15}.get(tipo, 1.22)  # olhos maiores no gigante, para se ver de longe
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
    elif tipo in ("demonio", "zumbi"):
        dente = material("dente", "#d8cc9c" if tipo == "demonio" else "#9a8a54", 0.4)
        boca = material("boca", "#1a0302", 0.8)
        novos.append(esfera((OLHO.x, plano + 0.004, 0.912), 0.016, boca, (1.35, 0.45, 0.6 if tipo == "demonio" else 0.95)))
        for k in range(-2, 3):  # presas no demônio, dentes quebrados no zumbi
            x = OLHO.x + k * 0.008
            alto = 0.016 if tipo == "demonio" and abs(k) == 2 else 0.007
            novos.append(cone((x, plano - 0.004, 0.904), (x, plano - 0.008, 0.904 + alto), 0.0033, dente, 0.0004, 6))
            if tipo == "zumbi" and k % 2 == 0:
                novos.append(cone((x + 0.003, plano - 0.004, 0.921), (x + 0.003, plano - 0.007, 0.914), 0.003, dente, 0.001, 5))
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


def coroa(arm, centro=None):
    ouro = material("ouro", "#e0a820", 0.3, 0.15, 0.9)
    c = Vector((CRANIO.x, CRANIO.y, 1.022)) if centro is None else centro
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


def arma(arm, tipo, alt, F):
    """lança ou cajado em pé na mão direita; chamar com o modelo já na pose parada"""
    bpy.context.view_layer.update()
    mao = arm.matrix_world @ arm.pose.bones["R_Hand"].head
    ponta_mao = arm.matrix_world @ arm.pose.bones["R_Hand"].tail
    m = mao.lerp(ponta_mao, 0.6)
    u = alt / 1.8  # "alt" = altura do modelo nas unidades dele
    madeira = material("madeira", "#4a2e18", 0.8)
    base = m - F * (0.02 * u) + Vector((0, 0, -0.62 * u))
    topo = m + F * (0.10 * u) + Vector((0, 0, 0.88 * u))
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
            novos.append(esfera(cranio + F * (0.075 * u) + F.cross(Vector((0, 0, 1))) * (s * 0.032 * u), 0.022 * u, brasa))
            novos.append(cone(cranio + Vector((s * 0.06 * u, 0, 0.04 * u)), cranio + Vector((s * 0.17 * u, 0, 0.17 * u)), 0.028 * u, osso, 0.002 * u))
            novos.append(cone(topo - d * 0.06 * u, topo + Vector((s * 0.09 * u, 0, -0.26 * u)), 0.016 * u, material("pena", "#8a1810", 0.9), 0.001 * u, 5))
    prender(novos, arm, "R_Hand")
    return novos


def arma_modelo(arm, caminho, alt, F, tam=0.72, pega=0.3, cima=0.3, fora=0.45, espada=False, giro=0.0):
    """Arma feita no gerador 3D (.glb com textura) presa na mão direita. Acha sozinha o cabo (eixo
    comprido), a ponta da lâmina (lado mais largo) e o fio (vai para a frente).
    tam: comprimento em relação à altura do corpo; pega: onde a mão segura (0 = pé do cabo);
    cima e fora: inclinação para cima e para o lado, com a frente valendo 1.
    giro: graus em volta do cabo (cajado com cara: 180 vira a cara para a frente). Chamar com o modelo na pose parada."""
    import numpy as np
    antes = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=caminho)
    novos = [o for o in bpy.context.scene.objects if o not in antes]
    malhas = [o for o in novos if o.type == "MESH"]
    bpy.context.view_layer.update()
    for o in malhas:
        M = o.matrix_world.copy()
        o.parent = None
        o.data.transform(M)
        o.matrix_world = Matrix.Identity(4)
    for o in novos:
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    v = np.array([tuple(q.co) for o in malhas for q in o.data.vertices])
    c = (v.min(0) + v.max(0)) / 2
    _, _, e = np.linalg.svd((v - v.mean(0))[:: max(1, len(v) // 20000)], full_matrices=False)
    t = (v - c) @ e[0]
    m = (v - c) @ e[1]
    a, b = t.min(), t.max()
    q = (b - a) * 0.3
    # na espada o lado largo é o da guarda, então a conta é ao contrário
    if (np.ptp(m[t < a + q]) > np.ptp(m[t > b - q])) != espada:
        e[0] = -e[0]
        t = -t
        a, b = -b, -a
    # o eixo vem só do cabo (a lâmina pesa para um lado e entorta a conta); o fio é o lado que mais se afasta dele
    P = v - c
    cabo = P[(t < a + (b - a) * 0.6)]
    _, _, ec = np.linalg.svd((cabo - cabo.mean(0))[:: max(1, len(cabo) // 20000)], full_matrices=False)
    e[0] = ec[0] if ec[0] @ e[0] > 0 else -ec[0]
    topo = P[t > a + (b - a) * 0.6] - cabo.mean(0)
    topo = topo - np.outer(topo @ e[0], e[0])
    e[1] = topo[np.argmax(np.linalg.norm(topo, axis=1))]
    e[1] = e[1] / np.linalg.norm(e[1])
    e[2] = np.cross(e[0], e[1])
    t, m = P @ e[0], P @ e[1]
    a, b = t.min(), t.max()
    q = (b - a) * 0.3
    eixo = np.median(m[t < a + q])
    if m.max() - eixo < eixo - m.min():
        e[1] = -e[1]
        m, eixo = -m, -eixo
    n = np.cross(e[0], e[1])
    d = (F + Vector((0, 0, cima)) + F.cross(Vector((0, 0, 1))) * fora).normalized()
    baixo = Vector((0, 0, -1))
    fio = (baixo - d * baixo.dot(d)).normalized()
    # a mão segura o cabo, não o centro da arma
    pe = c + e[0] * (a + (b - a) * pega) + e[1] * eixo + n * np.median(((v - c) @ n)[t < a + q])
    k = alt * tam / (b - a)
    g = np.radians(giro)
    e1, n1 = e[1] * np.cos(g) + n * np.sin(g), n * np.cos(g) - e[1] * np.sin(g)
    De = Matrix((Vector(e[0]), Vector(e1), Vector(n1)))
    Para = Matrix((d, fio, d.cross(fio))).transposed()
    mao = arm.matrix_world @ arm.pose.bones["R_Hand"].head
    mao = mao.lerp(arm.matrix_world @ arm.pose.bones["R_Hand"].tail, 0.6)
    X = Matrix.Translation(mao) @ (Para @ De).to_4x4() @ Matrix.Scale(k, 4) @ Matrix.Translation(-Vector(pe))
    for o in malhas:
        o.data.transform(X)
        o.data.update()
    prender(malhas, arm, "R_Hand")
    return malhas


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


# ================================================================ mortos-vivos, demônios e magos
# Estas peças valem para qualquer modelo com este esqueleto: a frente e os lados saem dos ossos.

class Ref:
    def __init__(self, arm, meshes):
        self.arm = arm
        bpy.context.view_layer.update()
        zs = [(o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices]
        self.chao, self.H = min(zs), max(zs) - min(zs)
        F = self.p("L_ToeBase") - self.p("L_Foot") + self.p("R_ToeBase") - self.p("R_Foot")
        F.z = 0
        self.F = F.normalized()
        L = self.p("L_Thigh") - self.p("R_Thigh")
        L -= self.F * L.dot(self.F)
        L.z = 0
        self.L = L.normalized()
        self.Z = Vector((0, 0, 1))

    def p(self, osso):
        return self.arm.matrix_world @ self.arm.data.bones[osso].head_local

    def v(self, base, frente=0.0, lado=0.0, cima=0.0):
        """ponto a partir de "base", em frações da altura do modelo"""
        return base + (self.F * frente + self.L * lado + self.Z * cima) * self.H


def _ruidoso(nome, clara, escura, escala=28.0, rug=0.75):
    """material de duas cores manchadas (osso sujo, couro, ferro enferrujado)"""
    m = material(nome, clara, rug)
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    rd = nt.nodes.new("ShaderNodeTexNoise")
    rd.inputs["Scale"].default_value = escala
    rd.inputs["Detail"].default_value = 6.0
    nt.links.new(tc.outputs["Object"], rd.inputs["Vector"])
    rp = nt.nodes.new("ShaderNodeValToRGB")
    e = rp.color_ramp.elements
    e[0].position, e[0].color = 0.40, lin(escura)
    e[1].position, e[1].color = 0.64, lin(clara)
    nt.links.new(rd.outputs["Fac"], rp.inputs["Fac"])
    nt.links.new(rp.outputs["Color"], b.inputs["Base Color"])
    return m


def _caveira(r, osso_mat, brilho_olhos):
    """crânio com órbitas, nariz, mandíbula e dentes; devolve as peças (no osso Head)"""
    r = copy.copy(r)
    r.H *= 1.18  # um pouco maior que o real, para a caveira se ler de longe
    H = r.H
    c = r.v(r.p("Head"), 0.012, 0, 0.052)
    escuro = material("buraco", "#080503", 0.9)
    olho = material("olho_morto", brilho_olhos, 0.4, 6.0)
    dente = material("dente_cav", "#d8cca4", 0.45)
    pecas = []

    def elipse(centro, raios, mat):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
        o = _objeto("caveira", bm, mat)
        M = Matrix((r.L * raios[0], r.F * raios[1], r.Z * raios[2])).transposed()
        o.matrix_world = Matrix.Translation(centro) @ M.to_4x4()
        pecas.append(o)
        return o
    elipse(r.v(c, -0.004, 0, 0.012), (0.047 * H, 0.056 * H, 0.050 * H), osso_mat)
    elipse(r.v(c, 0.026, 0, -0.018), (0.033 * H, 0.030 * H, 0.026 * H), osso_mat)   # maxilar
    elipse(r.v(c, 0.020, 0, -0.050), (0.028 * H, 0.030 * H, 0.011 * H), osso_mat)   # queixo
    for s in (-1, 1):
        elipse(r.v(c, 0.044, s * 0.019, 0.004), (0.0135 * H, 0.010 * H, 0.013 * H), escuro)
        elipse(r.v(c, 0.052, s * 0.019, 0.003), (0.0055 * H, 0.004 * H, 0.0055 * H), olho)
        elipse(r.v(c, 0.006, s * 0.034, -0.030), (0.007 * H, 0.020 * H, 0.020 * H), osso_mat)  # ramo da mandíbula
    elipse(r.v(c, 0.052, 0, -0.016), (0.006 * H, 0.005 * H, 0.009 * H), escuro)
    elipse(r.v(c, 0.046, 0, -0.037), (0.022 * H, 0.008 * H, 0.006 * H), escuro)     # boca aberta
    for k in range(-3, 4):
        for z in (-0.031, -0.043):
            pecas.append(cone(r.v(c, 0.052 - abs(k) * 0.003, k * 0.0058, z + (0.003 if z > -0.04 else -0.003)),
                              r.v(c, 0.052 - abs(k) * 0.003, k * 0.0058, z - (0.004 if z > -0.04 else -0.004)), 0.0026 * H, dente, 0.0012 * H, 5))
    return pecas, c


def esqueleto(arm, meshes, spec):
    """Troca o corpo por uma ossada: crânio, coluna, costelas, bacia e ossos dos braços e pernas,
    cada peça presa ao seu osso. Devolve a nova lista de malhas."""
    r = Ref(arm, meshes)
    H = r.H
    osso = _ruidoso("osso", spec.get("osso", "#ded2ae"), "#8a7050", 34.0)
    partes = []  # (objeto, nome do osso que o carrega)

    def junta(centro, raio, onde, mat=osso, achata=(1, 1, 1)):
        partes.append((esfera(centro, raio * H, mat, achata), onde))

    def longo(a, b, raio, onde, ponta=1.7):
        a, b = Vector(a), Vector(b)
        partes.append((cone(a, b, raio * H, osso, raio * H * 0.85, 8), onde))
        junta(a, raio * ponta, onde)
        junta(b, raio * ponta * 0.9, onde)

    for s, lado in (("L_", 1), ("R_", -1)):
        om, cot, mao = r.p(s + "Upperarm"), r.p(s + "Forearm"), r.p(s + "Hand")
        longo(om, cot, 0.012, s + "Upperarm")
        fora = r.L * (lado * 0.008 * H)
        longo(cot + fora, mao + fora, 0.0068, s + "Forearm")
        longo(cot - fora, mao - fora, 0.0062, s + "Forearm")
        d = (mao - cot).normalized()
        atravessado = d.cross(r.F).normalized()
        junta(mao + d * 0.012 * H, 0.012, s + "Hand")
        for k in range(4):
            ini = mao + d * 0.018 * H + atravessado * ((k - 1.5) * 0.008 * H)
            meio = ini + d * 0.030 * H
            longo(ini, meio, 0.0033, s + "Hand", 1.4)
            longo(meio, meio + (d * 0.022 + r.F * 0.008) * H, 0.0028, s + "Hand", 1.3)
        longo(r.p("NeckTwist01"), om, 0.0062, s + "Clavicle")  # clavícula
        junta(r.v(om, -0.025, -lado * 0.030, -0.030), 0.034, "Spine02", achata=(1, 0.35, 1.15))  # escápula
        qua, joe, pe, bico = r.p(s + "Thigh"), r.p(s + "Calf"), r.p(s + "Foot"), r.p(s + "ToeBase")
        longo(qua, joe, 0.0165, s + "Thigh", 1.65)
        junta(r.v(joe, 0.016), 0.014, s + "Calf")  # rótula
        longo(joe, pe, 0.011, s + "Calf", 1.7)
        longo(joe - fora * 1.4, pe - fora * 1.4, 0.0052, s + "Calf")
        junta(pe, 0.017, s + "Foot", achata=(1, 1, 0.8))
        for k in range(4):
            longo(pe, r.v(bico, 0.030 - abs(k - 1) * 0.006, (k - 1.5) * 0.013, -0.006), 0.0048, s + "Foot", 1.3)
        # bacia: duas asas de osso
        asa = r.v(r.p("Pelvis"), -0.006, lado * 0.046, 0.004)
        o = esfera(asa, 0.040 * H, osso, (1.0, 0.5, 1.05))
        partes.append((o, "Pelvis"))
        longo(asa, r.v(r.p("Pelvis"), 0.026, 0, -0.045), 0.0085, "Pelvis")
        longo(asa, qua, 0.0095, "Pelvis")
    base, peito = r.p("Pelvis"), r.p("NeckTwist01")
    alturas = [("Pelvis", base.z), ("Waist", r.p("Waist").z), ("Spine01", r.p("Spine01").z), ("Spine02", r.p("Spine02").z), ("NeckTwist01", peito.z)]

    def dono(z):
        return [n for n, a in alturas if a <= z + 1e-4][-1] if z >= alturas[0][1] else "Pelvis"
    topo = r.v(r.p("Head"), -0.012, 0, 0.012)
    for i in range(20):  # vértebras
        t = i / 19.0
        q = r.v(base.lerp(topo, t), -0.018 * math.sin(t * math.pi))
        junta(q, 0.0125 - 0.004 * t, dono(q.z), achata=(1.2, 1.2, 0.75))
        if i % 2 == 0:
            partes.append((cone(q, r.v(q, -0.022, 0, -0.006), 0.005 * H, osso, 0.001 * H, 6), dono(q.z)))
    zbaixo = r.p("Spine01").z - 0.015 * H
    zalto = peito.z - 0.018 * H
    larg_max = (r.p("L_Upperarm") - r.p("R_Upperarm")).length / H * 0.40
    frente_peito = []
    for i in range(7):  # costelas
        t = i / 6.0
        z = zbaixo + (zalto - zbaixo) * t
        meio = base.lerp(topo, (z - base.z) / max(1e-6, topo.z - base.z))
        larg = larg_max * (0.80 + 0.35 * math.sin(math.pi * (0.25 + 0.65 * t)))
        fundo = 0.062 * (0.8 + 0.3 * math.sin(math.pi * t))
        for lado in (-1, 1):
            pts = []
            fim = 1.0 if i > 1 else 0.72  # as de baixo não chegam ao esterno
            for k in range(8):
                a = math.pi * fim * k / 7.0
                pts.append(r.v(Vector((meio.x, meio.y, z)), -0.018 + (1.0 - math.cos(a)) * 0.5 * fundo * 1.25, lado * (math.sin(a) * larg + (0.006 if k else 0.0)), -0.030 * math.sin(a * 0.5)))
            for a_, b_ in zip(pts, pts[1:]):
                partes.append((cone(a_, b_, 0.0058 * H, osso, 0.0052 * H, 6), dono(z)))
            if i > 1:
                frente_peito.append(pts[-1])
    if frente_peito:
        alto = max(frente_peito, key=lambda q: q.z)
        baixo = min(frente_peito, key=lambda q: q.z)
        longo(r.v(alto, 0.004, -(alto - r.p("Spine02")).dot(r.L) / H), r.v(baixo, 0.004, -(baixo - r.p("Spine02")).dot(r.L) / H), 0.009, "Spine02")
    pecas, _c = _caveira(r, osso, spec.get("olhos", "#ff4a10"))
    partes += [(o, "Head") for o in pecas]
    # junta tudo numa malha só, com um grupo por osso
    por_osso = {}
    for o, onde in partes:
        bpy.context.view_layer.update()
        me = o.data
        me.transform(o.matrix_world)
        o.matrix_world = Matrix()
        o.vertex_groups.new(name=onde).add(list(range(len(me.vertices))), 1.0, "REPLACE")
        por_osso.setdefault(onde, []).append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o, _ in partes:
        o.select_set(True)
    ossada = partes[0][0]
    bpy.context.view_layer.objects.active = ossada
    bpy.ops.object.join()
    for o in meshes:
        bpy.data.objects.remove(o)
    ossada.parent = arm
    ossada.matrix_parent_inverse = arm.matrix_world.inverted()
    md = ossada.modifiers.new("osso", "ARMATURE")
    md.object = arm
    bpy.context.view_layer.update()
    return [ossada]


def _sem_cabeca(r, meshes):
    corte = r.p("Head").z - 0.004 * r.H
    for o in meshes:
        nomes = {g.index: g.name for g in o.vertex_groups}
        bm = bmesh.new()
        bm.from_mesh(o.data)
        dl = bm.verts.layers.deform.active
        M = o.matrix_world
        fora = [v for v in bm.verts if (M @ v.co).z > corte and dl is not None and
                sum(w for g, w in v[dl].items() if nomes.get(g) in ("Head", "NeckTwist02")) > 0.4]
        bmesh.ops.delete(bm, geom=fora, context="VERTS")
        bm.to_mesh(o.data)
        bm.free()


def caveira_no_corpo(arm, meshes, spec):
    """tira a cabeça do modelo e põe um crânio no lugar (lich)"""
    r = Ref(arm, meshes)
    _sem_cabeca(r, meshes)
    osso = _ruidoso("osso", spec.get("osso", "#b8ac88"), "#4a3a28", 34.0)
    pecas, c = _caveira(r, osso, spec.get("olhos", "#50ff60"))
    pecas.append(cone(r.p("NeckTwist01"), r.v(c, -0.01, 0, -0.03), 0.016 * r.H, osso, 0.014 * r.H))
    prender(pecas, arm, "Head")


def olhos_brilhantes(arm, meshes, cor):
    """dois pontos de luz dentro do capuz"""
    r = Ref(arm, meshes)
    c = r.v(r.p("Head"), 0.062, 0, 0.045)
    m = material("olho_luz", cor, 0.4, 7.0)
    prender([esfera(r.v(c, 0, s * 0.017), 0.0075 * r.H, m) for s in (-1, 1)], arm, "Head")


def chifres(arm, meshes, cor="#2a1c12", tamanho=1.0, galhada=False):
    r = Ref(arm, meshes)
    m = _ruidoso("chifre", cor, "#0c0806", 60.0, 0.5)
    c = r.v(r.p("Head"), 0.0, 0, 0.085)
    pecas = []
    t = tamanho
    for s in (-1, 1):
        if galhada:
            a = r.v(c, 0, s * 0.032, 0)
            b = r.v(c, -0.02, s * 0.085 * t, 0.07 * t)
            d = r.v(c, -0.01, s * 0.10 * t, 0.17 * t)
            pecas += [cone(a, b, 0.012 * r.H, m, 0.008 * r.H), cone(b, d, 0.008 * r.H, m, 0.001 * r.H),
                      cone(b, r.v(c, 0.04, s * 0.14 * t, 0.10 * t), 0.006 * r.H, m, 0.001 * r.H),
                      cone(a.lerp(b, 0.5), r.v(c, 0.045, s * 0.04, 0.09 * t), 0.006 * r.H, m, 0.001 * r.H)]
        else:
            pts = [r.v(c, 0.01, s * 0.035, -0.012), r.v(c, 0.0, s * 0.078 * t, 0.012 * t), r.v(c, 0.012, s * 0.105 * t, 0.062 * t),
                   r.v(c, 0.05 * t, s * 0.092 * t, 0.108 * t)]
            raios = [0.021, 0.016, 0.010, 0.001]
            for i in range(3):
                pecas.append(cone(pts[i], pts[i + 1], raios[i] * r.H, m, raios[i + 1] * r.H))
                pecas.append(esfera(pts[i], raios[i] * r.H, m))
    prender(pecas, arm, "Head")


def asas(arm, meshes, couro="#4a0c08"):
    """asas de morcego abertas nas costas: braço, quatro dedos e a membrana entre eles"""
    r = Ref(arm, meshes)
    pele = _ruidoso("membrana", couro, "#140302", 14.0, 0.6)
    ossos = _ruidoso("osso_asa", "#2c0a06", "#0a0201", 30.0, 0.5)
    base = r.v(r.p("Spine02"), -0.085, 0, 0.01)
    pecas = []
    for s in (-1, 1):
        raiz = r.v(base, 0, s * 0.045, 0)
        cot = r.v(base, -0.09, s * 0.22, 0.19)
        pulso = r.v(base, -0.07, s * 0.36, 0.27)
        pontas = [r.v(base, -0.08, s * 0.60, 0.20), r.v(base, -0.13, s * 0.52, -0.03), r.v(base, -0.13, s * 0.35, -0.17), r.v(base, -0.07, s * 0.14, -0.20)]
        pecas.append(cone(raiz, cot, 0.020 * r.H, ossos, 0.014 * r.H))
        pecas.append(cone(cot, pulso, 0.014 * r.H, ossos, 0.010 * r.H))
        pecas.append(cone(pulso, r.v(pulso, 0.01, s * 0.01, 0.07), 0.008 * r.H, ossos, 0.001 * r.H))
        for p in pontas:
            pecas.append(cone(pulso, p, 0.0085 * r.H, ossos, 0.001 * r.H, 6))
        bm = bmesh.new()
        contorno = [pontas[0], pontas[1], pontas[2], pontas[3], r.v(raiz, -0.01, 0, -0.13)]
        anterior = None
        borda = [pulso]
        for a_, b_ in zip(contorno, contorno[1:]):
            meio = a_.lerp(b_, 0.5).lerp(pulso, 0.22)  # a membrana cava entre os dedos
            borda += [a_, a_.lerp(meio, 0.55), meio, meio.lerp(b_, 0.45)]
        borda += [contorno[-1], raiz, cot]
        vs = [bm.verts.new(p) for p in borda]
        centro = bm.verts.new(cot.lerp(pulso, 0.5).lerp(contorno[2], 0.35))
        for a_, b_ in zip(vs, vs[1:] + vs[:1]):
            bm.faces.new((centro, a_, b_))
        pecas.append(_objeto("membrana", bm, pele))
    prender(pecas, arm, "Spine02")


def sangue(meshes, forca=1.0):
    """manchas escuras de sangue e feridas por cima da textura"""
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
            tc = nt.nodes.new("ShaderNodeTexCoord")
            for escala, de, ate, cor in ((7.0, 0.585, 0.615, "#3c0502"), (17.0, 0.62, 0.65, "#6a0a04")):
                rd = nt.nodes.new("ShaderNodeTexNoise")
                rd.inputs["Scale"].default_value = escala
                rd.inputs["Detail"].default_value = 7.0
                rd.inputs["Roughness"].default_value = 0.65
                nt.links.new(tc.outputs["Object"], rd.inputs["Vector"])
                faixa = nt.nodes.new("ShaderNodeMapRange")
                faixa.inputs["From Min"].default_value = de
                faixa.inputs["From Max"].default_value = ate
                faixa.inputs["To Max"].default_value = forca
                nt.links.new(rd.outputs["Fac"], faixa.inputs["Value"])
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                nt.links.new(faixa.outputs["Result"], mix.inputs[0])
                nt.links.new(saida, mix.inputs[6])
                mix.inputs[7].default_value = tuple(lin(cor))
                saida = mix.outputs[2]
            nt.links.new(saida, b.inputs["Base Color"])


def espectro(meshes, cor="#7fc8ff"):
    """corpo translúcido, com luz própria mais forte nas bordas"""
    feitos = set()
    for o in meshes:
        for s in o.material_slots:
            m = s.material
            if m is None or m.name in feitos:
                continue
            feitos.add(m.name)
            nt = m.node_tree
            b = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if b is None:
                continue
            borda = nt.nodes.new("ShaderNodeLayerWeight")
            borda.inputs["Blend"].default_value = 0.35
            for nome, de, ate in (("Alpha", 0.42, 0.95), ("Emission Strength", 0.35, 2.2)):
                mr = nt.nodes.new("ShaderNodeMapRange")
                mr.inputs["To Min"].default_value = de
                mr.inputs["To Max"].default_value = ate
                nt.links.new(borda.outputs["Facing"], mr.inputs["Value"])
                for l in list(b.inputs[nome].links):
                    nt.links.remove(l)
                nt.links.new(mr.outputs["Result"], b.inputs[nome])
            for l in list(b.inputs["Emission Color"].links):
                nt.links.remove(l)
            b.inputs["Emission Color"].default_value = lin(cor)


def equipar(arm, tipo, alt, F):
    """espada, arco ou escudo nas mãos; chamar com o modelo já na pose parada"""
    bpy.context.view_layer.update()

    def mao(s):
        return (arm.matrix_world @ arm.pose.bones[s + "Hand"].head).lerp(arm.matrix_world @ arm.pose.bones[s + "Hand"].tail, 0.7)
    u = alt / 1.8
    Z = Vector((0, 0, 1))
    ferrugem = _ruidoso("ferro_velho", "#8c8880", "#4a2410", 9.0, 0.45)
    couro = material("couro_arma", "#2c1a0c", 0.8)
    if tipo == "machado":
        m = mao("R_")
        d = (Z * 0.9 + F * 0.25).normalized()
        madeira = material("cabo_machado", "#3c2210", 0.8)
        base, topo = m - d * 0.55 * u, m + d * 0.72 * u
        lado = d.cross(F).normalized()
        frente = lado.cross(d).normalized()
        pecas = [cone(base, topo, 0.030 * u, madeira, 0.027 * u),
                 cone(topo - d * 0.02 * u, topo + d * 0.16 * u, 0.034 * u, ferrugem, 0.002 * u, 6)]
        for s in (-1, 1):  # duas lâminas em meia-lua
            bm = bmesh.new()
            pts = [topo - d * 0.06 * u + frente * (s * 0.02 * u), topo + d * 0.05 * u + frente * (s * 0.02 * u),
                   topo + d * 0.20 * u + frente * (s * 0.24 * u), topo + d * 0.07 * u + frente * (s * 0.31 * u),
                   topo - d * 0.09 * u + frente * (s * 0.30 * u), topo - d * 0.22 * u + frente * (s * 0.21 * u)]
            for desvio in (lado * (0.012 * u), lado * (-0.012 * u)):
                bm.faces.new([bm.verts.new(p + desvio) for p in pts])
            o = _objeto("lamina", bm, ferrugem)
            pecas.append(o)
        prender(pecas, arm, "R_Hand")
        return
    if tipo == "adaga":
        m = mao("R_")
        d = (F * 0.8 - Z * 0.6).normalized()
        guarda = m + d * 0.06 * u
        lado = d.cross(Z).normalized()
        prender([cone(m - d * 0.08 * u, guarda, 0.018 * u, couro, 0.016 * u),
                 cone(guarda - lado * 0.06 * u, guarda + lado * 0.06 * u, 0.014 * u, ferrugem, 0.014 * u, 6),
                 cone(guarda, guarda + d * 0.30 * u, 0.030 * u, ferrugem, 0.001 * u, 4)], arm, "R_Hand")
        return
    if tipo == "espada":
        m = mao("R_")
        d = (F * 0.55 - Z * 0.84).normalized()
        guarda = m + d * 0.07 * u
        lado = d.cross(Z).normalized()
        pecas = [cone(m - d * 0.10 * u, guarda, 0.020 * u, couro, 0.018 * u),
                 cone(guarda - lado * 0.10 * u, guarda + lado * 0.10 * u, 0.018 * u, ferrugem, 0.018 * u, 6),
                 cone(guarda, guarda + d * 0.62 * u, 0.038 * u, ferrugem, 0.026 * u, 4),
                 cone(guarda + d * 0.62 * u, guarda + d * 0.74 * u, 0.026 * u, ferrugem, 0.001 * u, 4)]
        prender(pecas, arm, "R_Hand")
    elif tipo == "arco":
        m = mao("L_")
        madeira = material("arco", "#4c2c14", 0.7)
        pts = []
        for i in range(11):
            t = i / 10.0 * 2.0 - 1.0
            pts.append(m + Z * (t * 0.62 * u) + F * ((1.0 - t * t) * 0.20 * u - 0.05 * u))
        pecas = [cone(a, b, 0.019 * u, madeira, 0.017 * u, 7) for a, b in zip(pts, pts[1:])]
        pecas.append(cone(pts[0], pts[-1], 0.004 * u, material("corda_arco", "#d8d0b0", 0.6), 0.004 * u, 5))
        prender(pecas, arm, "L_Hand")
    elif tipo == "escudo":
        m = (arm.matrix_world @ arm.pose.bones["L_Forearm"].head).lerp(mao("L_"), 0.75)
        lado = F.cross(Z).normalized()
        esq = arm.matrix_world @ arm.pose.bones["L_Thigh"].head - arm.matrix_world @ arm.pose.bones["R_Thigh"].head
        if lado.dot(esq) < 0:
            lado = -lado
        c = m + lado * 0.06 * u + F * 0.05 * u
        n = (F * 0.75 + lado * 0.65).normalized()
        madeira = _ruidoso("escudo_madeira", "#6a4a2a", "#241206", 6.0, 0.8)
        pecas = [cone(c - n * 0.016 * u, c + n * 0.016 * u, 0.30 * u, madeira, 0.30 * u, 18),
                 cone(c - n * 0.022 * u, c + n * 0.008 * u, 0.325 * u, ferrugem, 0.325 * u, 18),
                 esfera(c + n * 0.035 * u, 0.075 * u, ferrugem)]
        prender(pecas, arm, "L_Forearm")


def _elipse(r, centro, raios, mat):
    """elipsoide alinhado ao personagem: raios (lado, frente, cima) em frações da altura"""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    o = _objeto("elipse", bm, mat)
    M = Matrix((r.L * (raios[0] * r.H), r.F * (raios[1] * r.H), r.Z * (raios[2] * r.H))).transposed()
    o.matrix_world = Matrix.Translation(centro) @ M.to_4x4()
    return o


def touro(arm, meshes, spec):
    """troca a cabeça por uma de touro: focinho, narinas, argola, olhos em brasa, orelhas e chifres"""
    r = Ref(arm, meshes)
    _sem_cabeca(r, meshes)
    H = r.H
    pelo = _ruidoso("pelo", spec.get("pelo", "#4a2c1a"), "#170c06", 55.0, 0.85)
    focinho = _ruidoso("focinho", "#6a4a3c", "#2c1c16", 40.0, 0.55)
    chifre = _ruidoso("chifre_touro", "#d8c8a0", "#5a4024", 40.0, 0.4)
    escuro = material("narina", "#080302", 0.9)
    olho = material("olho_touro", "#ff3008", 0.4, 7.0)
    ouro = material("argola", "#d8a828", 0.3, 0.1, 0.9)
    c = r.v(r.p("Head"), 0.025, 0, 0.040)
    pecas = [cone(r.v(r.p("NeckTwist01"), -0.01, 0, -0.01), c, 0.075 * H, pelo, 0.052 * H, 14),
             _elipse(r, c, (0.066, 0.070, 0.066), pelo),
             _elipse(r, r.v(c, 0.062, 0, -0.026), (0.040, 0.056, 0.036), pelo),
             _elipse(r, r.v(c, 0.105, 0, -0.036), (0.038, 0.028, 0.029), focinho),
             _elipse(r, r.v(c, 0.040, 0, 0.026), (0.060, 0.030, 0.018), pelo)]  # testa pesada
    for s in (-1, 1):
        pecas.append(_elipse(r, r.v(c, 0.129, s * 0.016, -0.032), (0.0085, 0.006, 0.0085), escuro))
        pecas.append(_elipse(r, r.v(c, 0.062, s * 0.036, 0.010), (0.0095, 0.008, 0.0075), olho))
        pecas.append(cone(r.v(c, -0.012, s * 0.058, 0.008), r.v(c, -0.022, s * 0.120, -0.004), 0.021 * H, pelo, 0.002 * H, 8))
        pts = [r.v(c, 0.002, s * 0.046, 0.046), r.v(c, 0.000, s * 0.125, 0.062), r.v(c, 0.030, s * 0.168, 0.108), r.v(c, 0.095, s * 0.150, 0.160)]
        raios = [0.024, 0.018, 0.011, 0.001]
        for i in range(3):
            pecas.append(cone(pts[i], pts[i + 1], raios[i] * H, chifre, raios[i + 1] * H, 10))
            pecas.append(esfera(pts[i], raios[i] * H, chifre))
    anel = []
    for k in range(13):
        a = math.pi * (0.0 + 1.0 * k / 12.0)
        anel.append(r.v(c, 0.132, math.cos(a) * 0.020, -0.050 - math.sin(a) * 0.026))
    pecas += [cone(a, b, 0.0045 * H, ouro, 0.0045 * H, 6) for a, b in zip(anel, anel[1:])]
    for k in range(7):  # juba no alto e na nuca
        x = (k - 3) * 0.013
        pecas.append(cone(r.v(c, -0.015, x, 0.048), r.v(c, -0.055, x * 1.5, 0.070 - abs(k - 3) * 0.008), 0.019 * H, pelo, 0.001 * H, 7))
    prender(pecas, arm, "Head")


def bandana(arm, meshes, cor, mascara=False):
    """pano amarrado na cabeça, com as pontas soltas; "mascara" cobre também nariz e boca"""
    r = Ref(arm, meshes)
    H = r.H
    pano = _ruidoso("pano", cor, "#0c0604", 45.0, 0.9)
    c = r.v(r.p("Head"), 0.004, 0, 0.086)
    pecas = [_elipse(r, c, (0.062, 0.068, 0.034), pano), esfera(r.v(c, -0.066, 0.0, -0.014), 0.016 * H, pano)]
    for s in (-1, 1):
        pecas.append(cone(r.v(c, -0.068, s * 0.006, -0.016), r.v(c, -0.095, s * 0.030, -0.085), 0.013 * H, pano, 0.002 * H, 6))
    if mascara:
        pecas.append(_elipse(r, r.v(r.p("Head"), 0.040, 0, 0.018), (0.046, 0.034, 0.028), pano))
    prender(pecas, arm, "Head")


def chapeu_de_capitao(arm, meshes, cor="#14101a"):
    """tricórnio com debrum dourado e uma pena vermelha"""
    r = Ref(arm, meshes)
    H = r.H
    feltro = _ruidoso("feltro", cor, "#050408", 30.0, 0.8)
    ouro = material("debrum", "#c89830", 0.35, 0.0, 0.9)
    pena = material("pena_chapeu", "#a01410", 0.9)
    c = r.v(r.p("Head"), 0.006, 0, 0.100)
    cantos = [r.v(c, 0.125, 0, 0.0), r.v(c, -0.065, 0.112, 0.022), r.v(c, -0.065, -0.112, 0.022)]
    pecas = []
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in cantos]
    meio = bm.verts.new(r.v(c, 0, 0, -0.004))
    for a, b in zip(vs, vs[1:] + vs[:1]):
        bm.faces.new((a, b, meio))
    pecas.append(_objeto("aba", bm, feltro))
    for a, b in zip(cantos, cantos[1:] + cantos[:1]):
        mid = r.v(a.lerp(b, 0.5), 0, 0, 0.026)
        bm = bmesh.new()
        bm.faces.new([bm.verts.new(p) for p in (a, mid, b, a.lerp(b, 0.5).lerp(c, 0.45))])
        pecas.append(_objeto("virada", bm, feltro))
        pecas += [cone(a, mid, 0.006 * H, ouro, 0.006 * H, 6), cone(mid, b, 0.006 * H, ouro, 0.006 * H, 6)]
    pecas.append(_elipse(r, r.v(c, -0.006, 0, 0.022), (0.056, 0.062, 0.045), feltro))
    ant = r.v(c, 0.0, 0.058, 0.030)
    for k, p in enumerate((r.v(c, -0.045, 0.085, 0.082), r.v(c, -0.100, 0.082, 0.100), r.v(c, -0.150, 0.065, 0.080))):
        pecas.append(cone(ant, p, (0.016 - k * 0.004) * H, pena, (0.014 - k * 0.005) * H, 7))
        ant = p
    prender(pecas, arm, "Head")
