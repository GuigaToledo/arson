# Pose sentada de pernas cruzadas sobre a nuvem da magia Voar, para o corpo e cada camada de equipamento
# (usado por camadas.py na animação "sit"). O ponto (0, 0, 0) é o centro da nuvem; ela é recorte: some o que
# ficar dentro dela. Dois quadros por direção: 0 = a direção do jogo, 1 = meio caminho até a próxima.
# A nuvem vem de primordial_vento_pecas.py (nuvem.blend); o caminho vai na variável de ambiente NUVEM.
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import maos

V = Vector
TAU = 2 * math.pi
ALTO = 0.43      # altura do assento acima do centro da nuvem
DESCE = 0.25     # o desenho desce isto na tela (metros) para o cajado das costas caber no quadro
DESCE_M = 0.13   # o mesmo na pose de montar: os pés ficam mais baixos


def chao(di):
    """ângulo no piso da direção di do jogo (0..15: pares = direções do jogo, ímpares = meio caminho)"""
    def oito(d):
        a = d * math.pi / 4
        return math.atan2(-math.sin(a) * 2, math.cos(a))
    a = oito(di // 2)
    if di % 2 == 0:
        return a
    b = oito((di // 2 + 1) % 8)
    return a + (((b - a) + math.pi) % TAU - math.pi) / 2


def _bvh(objs):
    dg = bpy.context.evaluated_depsgraph_get()
    vs, fs = [], []
    for o in objs:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        b = len(vs)
        vs += [e.matrix_world @ v.co for v in me.vertices]
        fs += [[b + i for i in p.vertices] for p in me.polygons]
        e.to_mesh_clear()
    return BVHTree.FromPolygons(vs, fs)


def lombo():
    """Recorte de quem monta: o corpo do bicho e um pano em pé no meio dele, que esconde a perna do outro lado."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=14, radius=1.0, matrix=Matrix.Translation((-.10, 0, ALTO - .235)) @ Matrix.Diagonal((.80, .215, .235, 1)))
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((0, 0, ALTO - .85)) @ Matrix.Diagonal((1.7, .05, 1.25, 1)))
    me = bpy.data.meshes.new("lombo"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("lombo", me); bpy.context.scene.collection.objects.link(o); o.is_holdout = True
    return o


class Sentado:
    montado = False      # True = pose de montar ("ride"): uma perna de cada lado do bicho e as mãos na rédea

    def __init__(self, R, MAOS, pecas, estilo):
        self.R, self.M, self.arm, self.estilo = R, MAOS, R.arm, estilo
        with bpy.data.libraries.load(os.environ["NUVEM"]) as (de, para):
            para.objects = ["nuvem"]
        self.nuvem = para.objects[0]
        bpy.context.scene.collection.objects.link(self.nuvem)
        self.nuvem.is_holdout = True
        self.pano = None
        self.cam_y = None
        # saias viram um pano pousado sobre as pernas: (raio para os lados, para a frente e para trás, só a frente)
        self.saias = [o for o in pecas if o.type == "MESH" and (o.name.endswith("_saia") or o.name.startswith("barra"))]
        self.forma = {"robe": (.60, .30, .13, False), "kilt": (.47, .27, .08, False), "wolfskirt": (.47, .27, .08, False), "apron": (.27, .27, .10, True)}.get(estilo)
        self.mat = next((o.data.materials[0] for o in self.saias if o.name.endswith("_saia")), None)
        self.barra = next((o.data.materials[0] for o in self.saias if o.name.startswith("barra")), None)
        self.capa = [o for o in pecas if o.type == "MESH" and o.name.endswith("_capa") and estilo in ("cape", "wolfcape")]

    def comecar(self):
        for o in self.saias + self.capa:
            o.hide_render = True
        sc = bpy.context.scene
        self.cam_y = sc.camera.data.shift_y
        sc.camera.data.shift_y += (DESCE_M if self.montado else DESCE) / sc.camera.data.ortho_scale

    def acabar(self):
        if self.pano:
            bpy.data.objects.remove(self.pano)
            self.pano = None
        for o in self.saias + self.capa:
            o.hide_render = False
        self.nuvem.hide_render = True
        bpy.context.scene.camera.data.shift_y = self.cam_y

    def aplicar(self, di, q):
        t = chao(di * 2 + q)
        Q = self.pose(t)
        self.nuvem.rotation_euler = (0, 0, t)
        bpy.context.view_layer.update()
        if self.pano:
            bpy.data.objects.remove(self.pano)
            self.pano = None
        if self.forma and self.mat:
            self.pano = self.colo(Q)
        elif self.capa:
            self.pano = self.manto(Q)

    def pose(self, t):
        R, arm, M = self.R, self.arm, self.M
        R.pivot.rotation_euler = (0, 0, t + math.pi / 2)
        R.animacao("Idle_Loop")
        R.quadro(1)
        Q = Matrix.Rotation(R.pivot.rotation_euler.z, 3, "Z")
        b, pb, at, base = arm.data.bones, arm.pose.bones, bpy.context.view_layer.update, maos._base
        rest = {x.name: x.matrix_local.copy() for x in b}
        mt = self.montado

        def por(n, cabeca, rot):
            pb[n].matrix = Matrix.Translation(cabeca) @ (rot @ rest[n].to_3x3()).to_4x4()
            at()
        por("pelvis", Q @ V((0, .06, ALTO + .115)), Q @ Matrix.Rotation(math.radians(8), 3, "X"))
        for n, g in (("spine_01", -4), ("spine_02", -6), ("spine_03", -2)):      # o tronco é igual nas duas poses: capacete, cabelo e mochila servem nas duas
            por(n, pb[n].head.copy(), Q @ Matrix.Rotation(math.radians(g), 3, "X"))
        joelho = {}
        for s, x in (("l", 1), ("r", -1)):
            co, ca, pe = "thigh_" + s, "calf_" + s, "foot_" + s
            H = pb[co].head.copy()
            L1 = (b[ca].head_local - b[co].head_local).length
            L2 = (b[pe].head_local - b[ca].head_local).length
            k = H + (Q @ (V((x * .50, -.72, -.42)) if mt else V((x * .80, -.60, -.08 + .02 * x))).normalized()) * L1
            alvo = k + Q @ V((-x * .02, .17, -1.0)) if mt else Q @ V((-x * .10, -.36 - .06 * (x < 0), ALTO + .06 + .05 * (x < 0)))
            d = (alvo - k).normalized()
            frente = V((0, -1, 0))
            por(co, H, base(k - H, Q @ V((0, 0, 1))) @ base(b[ca].head_local - b[co].head_local, frente).inverted())
            por(ca, k, base(d, Q @ (V((x * .15, -1, 0)) if mt else V((x * .3, -.6, .5)))) @ base(b[pe].head_local - b[ca].head_local, frente).inverted())
            por(pe, k + d * L2, base(Q @ (V((x * .22, -1, -.02)) if mt else V((-x * .85, -.10, -.35))), Q @ (V((0, 0, 1)) if mt else V((0, -.8, .4)))) @ base(V((0, -1, -.2)), V((0, 0, 1))).inverted())
            joelho[s] = k
        for s, x in (("l", 1), ("r", -1)):          # mãos pousadas nos joelhos
            O = pb["upperarm_" + s].head
            m = Q @ V((x * .075, -.36 - .02 * x, ALTO + .36)) if mt else joelho[s] + Q @ V((-x * .07, .10, .13))      # montado: as duas na rédea
            M.braco(s, Q, Q.inverted() @ (m - O), V((x * .9, .35, -.5)), V((x * .35, -.85, -.40)), V((0, -.35, -1)))
            if s == "l" and M.com_escudo:
                M.dedos(s, (68, 82, 60), (18, 34, 34))
            else:
                M.dedos(s, (24, 30, 20), (6, 14, 14))
        por("neck_01", pb["neck_01"].head.copy(), Q @ Matrix.Rotation(math.radians(-7), 3, "X"))
        o3 = arm.data.bones["spine_03"]
        costas = arm.matrix_world @ pb["spine_03"].matrix @ o3.matrix_local.inverted() @ arm.matrix_world.inverted()
        if M.haste:                                  # atravessado nas costas
            comp = maos.HASTES[M.estilo][0]
            c = costas @ V((0, .235, 1.18))
            d = (costas.to_3x3() @ V((.62, .10, .80))).normalized()
            M.haste.matrix_world = Matrix.Translation(c - d * (.05 if comp > 1.2 else .12)) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        if M.livro:                                  # flutua sobre o joelho esquerdo
            M.livro.matrix_world = Matrix.Translation(Q @ V((.34, -.46, ALTO + .42))) @ (Q @ Matrix.Rotation(math.radians(-68), 3, "X")).to_4x4()
        if M.escudo:
            la, W = pb["lowerarm_l"].head, pb["hand_l"].head
            br = (W - la).normalized()
            fora = Q @ V((1.0, -.20, .25))
            n = (fora - br * fora.dot(br)).normalized()
            cima = (V((0, 0, 1)) - n * n.z).normalized()
            M.escudo.matrix_world = Matrix.Translation(la.lerp(W, .70) + n * .078) @ Matrix((cima, n.cross(cima), n)).transposed().to_4x4()
        at()
        return Q

    def _malha(self, nome, vs, fs, mats, idx=None):
        me = bpy.data.meshes.new(nome)
        me.from_pydata(vs, [], fs)
        me.polygons.foreach_set("use_smooth", [True] * len(fs))
        for m in mats:
            me.materials.append(m)
        if idx:
            me.polygons.foreach_set("material_index", idx)
        o = bpy.data.objects.new(nome, me)
        bpy.context.scene.collection.objects.link(o)
        s = o.modifiers.new("e", "SOLIDIFY")
        s.thickness = .016
        return o

    def colo(self, Q):
        """pano caído sobre as pernas cruzadas: superfície por cima delas, alisada, com pregas"""
        RX, RY, RF, so_frente = self.forma
        if self.montado: RX, RF = RX * .80, RF * .70
        bv = _bvh([self.R.body, self.nuvem])
        NR, NA = 26, 96
        z, xy = np.zeros((NR, NA)), np.zeros((NR, NA, 2))
        piso = ALTO - (.30 if self.montado else -.015)      # montado, o pano cai dos dois lados do bicho
        for i in range(NR):
            for j in range(NA):
                a, r = TAU * j / NA, (i / (NR - 1)) ** .85
                f = max(0., -math.sin(a))
                x, y = RX * r * math.cos(a), .02 + (RY + RF * f) * r * math.sin(a) - .12 * f * r
                xy[i, j] = x, y
                p = Q @ V((x, y, 0))
                h = bv.ray_cast(V((p.x, p.y, ALTO + (.20 if self.montado else .26))), V((0, 0, -1)))[0]
                z[i, j] = max(piso, h.z) if h else piso
        z0 = z.copy()
        for _ in range(9):
            z[1:-1] = np.maximum(z0[1:-1] * .985, (z[:-2] + z[2:] + np.roll(z, 1, 1)[1:-1] + np.roll(z, -1, 1)[1:-1]) / 4)
            z[0] = z[1].mean()
        vs = []
        for i in range(NR):
            for j in range(NA):
                r, a = i / (NR - 1), TAU * j / NA
                pr = .012 * math.sin(a * 13 + 2.2 * math.sin(a * 3)) * r + .008 * math.sin(a * 29) * r * r
                vs.append(tuple(Q @ V((xy[i, j, 0] * (1 + pr), xy[i, j, 1] * (1 + pr), z[i, j] + .060 + pr - .05 * max(0, r - .85) / .15))))
        fs, idx = [], []
        for i in range(NR - 1):
            for j in range(NA):
                if so_frente and math.sin(TAU * (j + .5) / NA) > -.12:
                    continue
                fs.append((i * NA + j, i * NA + (j + 1) % NA, (i + 1) * NA + (j + 1) % NA, (i + 1) * NA + j))
                idx.append(1 if self.barra and i >= NR - 3 else 0)
        return self._malha("colo", vs, fs, [self.mat] + ([self.barra] if self.barra else []), idx)

    def manto(self, Q):
        """capa: desce das costas e se espalha atrás dele, pousada na nuvem"""
        arm = self.arm
        o3 = arm.data.bones["spine_03"]
        costas = arm.matrix_world @ arm.pose.bones["spine_03"].matrix @ o3.matrix_local.inverted() @ arm.matrix_world.inverted()
        bv = _bvh([self.nuvem])
        topo = Q.inverted() @ (costas @ V((0, .13, 1.50)))
        NU, NV = 28, 34
        vs = []
        for i in range(NV + 1):
            t = i / NV
            for j in range(NU + 1):
                u = j / NU - .5
                w = .46 * (.80 + .85 * t)
                desce = min(1., t / .62)
                solta = max(0., (t - .55) / .45)
                x = u * w
                y = topo.y + .035 + .10 * desce ** 1.5 + .30 * solta + .05 * math.cos(u * math.pi) * t - .10 * (abs(u) * 2) ** 2 * (1 - t * .5)
                zz = topo.z + (ALTO + .06 - topo.z) * (1 - (1 - desce) ** 1.15)
                pr = .016 * math.sin(u * 26 + 1.5 * math.sin(t * 4)) * t
                p = Q @ V((x * (1 + pr), y + pr, 0))
                h = bv.ray_cast(V((p.x, p.y, 3.)), V((0, 0, -1)))[0]
                zz = max(zz - .10 * solta, (h.z if h else -9) + .022) if t > .3 else zz
                vs.append((p.x, p.y, zz + pr * .5))
        n = NU + 1
        fs = [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(NV) for j in range(NU)]
        return self._malha("manto", vs, fs, [self.capa[0].data.materials[0]])
