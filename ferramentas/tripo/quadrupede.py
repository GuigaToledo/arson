# Esqueleto e animações próprias para bichos de quatro patas (lobos, felinos, ursos, ratos, dragões).
# As juntas vêm da vista de lado: [distância do focinho à cauda 0..1, altura 0..1]; a largura sai da própria malha.
# "asa" (dragões) usa três pontos por asa em frações da caixa do modelo: [lado 0..1 a partir do meio, frente, altura].
import bpy, math, json
import numpy as np
from mathutils import Matrix, Vector

TAU = math.tau
FR = Vector((0, -1, 0))
PATAS = ("FE", "FD", "TE", "TD")   # frente/trás, esquerda/direita


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def montar(meshes, J):
    """cria os ossos nas juntas marcadas e prende a malha neles; devolve o esqueleto"""
    sc = bpy.context.scene
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    corpo = meshes[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    co = np.empty(len(corpo.data.vertices) * 3)
    corpo.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    lo, hi = co.min(0), co.max(0)
    T = hi - lo
    mx = float(J.get("meio", 0.5)) * T[0] + lo[0]

    def yz(p):
        return lo[1] + p[0] * T[1], lo[2] + p[1] * T[2]

    def centro(p):
        y, z = yz(p)
        return Vector((mx, y, z))

    def lado(p, s, x=None):
        y, z = yz(p)
        if x is None:
            q = co[(np.abs(co[:, 1] - y) < 0.05 * T[1]) & (np.abs(co[:, 2] - z) < 0.05 * T[2]) & ((co[:, 0] - mx) * s > 0.0)]
            x = float((q[:, 0].min() + q[:, 0].max()) / 2) if len(q) > 5 else mx + s * T[0] * 0.25
        return Vector((x, y, z))
    P, pai = {}, {}

    def osso(n, a, b, p):
        P[n], pai[n] = (a, b), p
    c = [centro(p) for p in J["coluna"]]          # bacia, meio, peito, base do pescoço, cabeça, focinho
    raiz = Vector((mx, (c[0].y + c[2].y) / 2, (c[0].z + c[2].z) / 2))
    osso("Hip", raiz, raiz + Vector((0, 0, 0.08)), None)
    osso("Bacia", c[0], c[1], "Hip")
    osso("Lombo", c[1], c[2], "Bacia")
    osso("Peito", c[2], c[3], "Lombo")
    ant = "Peito"
    pesc = c[3:-1]                                # um ou mais ossos de pescoço
    for i in range(len(pesc) - 1):
        osso("Pescoco%d" % (i + 1), pesc[i], pesc[i + 1], ant)
        ant = "Pescoco%d" % (i + 1)
    osso("Cabeca", c[-2], c[-1], ant)
    if J.get("queixo"):
        a, b = [centro(p) for p in J["queixo"]]
        osso("Queixo", a, b, "Cabeca")
    ca = [Vector((mx + (p[2] * T[0] if len(p) > 2 else 0), *yz(p))) for p in J.get("cauda", [])]
    ant = "Bacia"
    for i in range(len(ca) - 1):
        osso("Cauda%d" % (i + 1), ca[i], ca[i + 1], ant)
        ant = "Cauda%d" % (i + 1)
    for pt in PATAS:
        s = 1 if pt[1] == "E" else -1
        q = J.get(pt) or J["frente" if pt[0] == "F" else "tras"]
        pe = [lado(p, s) for p in q[1:]]
        cima = lado(q[0], s, mx + (pe[0].x - mx) * 0.85)
        js = [cima] + pe
        for i in range(3):
            osso(pt + str(i + 1), js[i], js[i + 1], ("Peito" if pt[0] == "F" else "Bacia") if i == 0 else pt + str(i))
    if J.get("asa"):
        for s, n in ((1, "E"), (-1, "D")):
            pts = J.get("asa" + n) or J["asa"]
            a = [Vector((mx + s * p[0] * (hi[0] - mx if s > 0 else mx - lo[0]), *yz(p[1:]))) for p in pts]
            for i in range(len(a) - 1):
                osso("Asa%s%d" % (n, i + 1), a[i], a[i + 1], "Peito" if i == 0 else "Asa%s%d" % (n, i))
    ad = bpy.data.armatures.new("ossos")
    arm = bpy.data.objects.new("ossos", ad)
    sc.collection.objects.link(arm)
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (a, b) in P.items():
        e = ad.edit_bones.new(n)
        e.head, e.tail = a, b
        if pai[n]:
            e.parent = ad.edit_bones[pai[n]]
    bpy.ops.object.mode_set(mode="OBJECT")
    ad.bones["Hip"].use_deform = False
    # peso calculado numa cópia simples e fechada, depois passado para a malha boa
    px = corpo.copy()
    px.data = corpo.data.copy()
    sc.collection.objects.link(px)
    bpy.ops.object.select_all(action="DESELECT")
    px.select_set(True)
    bpy.context.view_layer.objects.active = px
    px.data.remesh_voxel_size = float(max(T)) * J.get("grao", 0.009)
    bpy.ops.object.voxel_remesh()
    bpy.ops.object.select_all(action="DESELECT")
    px.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    sem = sum(1 for v in px.data.vertices if sum(g.weight for g in v.groups) < 0.01)
    print("PROXY vertices", len(px.data.vertices), "sem peso", sem, flush=True)
    corpo.vertex_groups.clear()
    for g in px.vertex_groups:
        corpo.vertex_groups.new(name=g.name)
    m = corpo.modifiers.new("peso", "DATA_TRANSFER")
    m.object = px
    m.use_vert_data = True
    m.data_types_verts = {"VGROUP_WEIGHTS"}
    m.vert_mapping = "POLYINTERP_NEAREST"
    m.layers_vgroup_select_src = "ALL"
    m.layers_vgroup_select_dst = "NAME"
    bpy.ops.object.select_all(action="DESELECT")
    corpo.select_set(True)
    bpy.context.view_layer.objects.active = corpo
    bpy.ops.object.modifier_apply(modifier=m.name)
    sem = [v.index for v in corpo.data.vertices if sum(g.weight for g in v.groups) < 0.01]
    if sem:
        corpo.vertex_groups.get("Lombo").add(sem, 1.0, "REPLACE")
    print("CORPO sem peso", len(sem), "de", len(corpo.data.vertices), flush=True)
    bpy.data.objects.remove(px)
    corpo.parent = arm
    a = corpo.modifiers.new("ossos", "ARMATURE")
    a.object = arm
    return arm


class Corpo:
    """poses calculadas aqui mesmo (sem depender do Blender a cada giro) e aplicadas de uma vez"""
    def __init__(self, arm, norm, posto, meshes, medir, spec):
        self.arm, self.norm, self.posto, self.meshes, self.medir = arm, norm, posto.copy(), meshes, medir
        self.J = spec["bicho"]
        self.F, self.L = Vector((0, -1, 0)), Vector((1, 0, 0))
        bs = arm.data.bones
        self.ordem = []
        fila = [b for b in bs if b.parent is None]
        while fila:
            b = fila.pop(0)
            self.ordem.append(b.name)
            fila += list(b.children)
        self.pai = {b.name: b.parent.name if b.parent else None for b in bs}
        self.R0 = {b.name: b.matrix_local.copy() for b in bs}
        self.T0 = {b.name: b.tail_local.copy() for b in bs}
        self.filhos = {n: [m for m in self.ordem if self._desce(m, n)] for n in self.ordem}
        self.h = self.R0["FE1"].translation.z - self.T0["FE3"].z      # comprimento da pata
        self.fundo = medir(meshes)[:, 2].min()
        self.caudas = [n for n in self.ordem if n.startswith("Cauda")]
        self.pescocos = [n for n in self.ordem if n.startswith("Pescoco")]
        self.passada = spec.get("passada", 0.30)

    def _desce(self, m, n):
        while m:
            if m == n:
                return True
            m = self.pai[m]
        return False

    def cab(self, n):
        return self.M[n].translation

    def ponta(self, n):
        return self.M[n] @ (self.R0[n].inverted() @ self.T0[n])

    def girar(self, n, eixo, ang, junta=None):
        j = (junta or self.cab(n)).copy()
        X = Matrix.Translation(j) @ Matrix.Rotation(ang, 4, eixo) @ Matrix.Translation(-j)
        for m in self.filhos[n]:
            self.M[m] = X @ self.M[m]

    def mover(self, n, v):
        X = Matrix.Translation(v)
        for m in self.filhos[n]:
            self.M[m] = X @ self.M[m]

    def apontar(self, n, alvo):
        d, a = self.ponta(n) - self.cab(n), alvo - self.cab(n)
        eixo, ang = d.rotation_difference(a).to_axis_angle()
        if abs(ang) > 1e-5:
            self.girar(n, eixo, ang)

    def pata(self, pt, alvo, dobra):
        """leva a ponta da pata até o alvo; "dobra" inclina o último osso (graus, + leva o pé para trás)"""
        seg = self.T0[pt + "3"] - self.R0[pt + "3"].translation
        seg = Matrix.Rotation(math.radians(dobra), 3, "X") @ seg
        torn = alvo - seg
        a, j0 = self.cab(pt + "1"), self.cab(pt + "2")
        l1 = (self.T0[pt + "1"] - self.R0[pt + "1"].translation).length
        l2 = (self.T0[pt + "2"] - self.R0[pt + "2"].translation).length
        d = torn - a
        D = max(abs(l1 - l2) * 1.02 + 1e-4, min((l1 + l2) * 0.995, d.length))
        u = d.normalized()
        # o joelho/cotovelo continua dobrando para o lado do descanso
        r1, r2, r3 = self.R0[pt + "1"].translation, self.R0[pt + "2"].translation, self.R0[pt + "3"].translation
        ur = (r3 - r1).normalized()
        lado = (r2 - r1) - ur * (r2 - r1).dot(ur)
        if lado.length < 0.01 * l1:
            lado = Vector((0, 1 if pt[0] == "F" else -1, 0))
        lado = ur.rotation_difference(u) @ lado
        lado = (lado - u * lado.dot(u)).normalized()
        x = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
        y = math.sqrt(max(0.0, l1 * l1 - x * x))
        self.apontar(pt + "1", a + u * x + lado * y)
        self.apontar(pt + "2", a + u * D)
        self.apontar(pt + "3", self.cab(pt + "3") + seg)

    def base(self):
        p = dict(frente=0.0, sobe=0.0, empina=0.0, curva=0.0, pescoco=0.0, cabeca=0.0, olha=0.0, queixo=0.0, cauda=0.0, rabo=0.0,
                 fase=0.0, rola=0.0, tomba=0.0, asa=0.0, asa2=0.0, recolhe=0.0, solto=0.0)
        for pt in PATAS:
            p[pt] = (0.0, 0.0, 0.0, 0.0)      # frente, cima, para fora (em alturas de pata), dobra do pé
        return p

    def aplicar(self, p):
        h = self.h
        self.M = {n: m.copy() for n, m in self.R0.items()}
        g = math.radians
        self.mover("Bacia", FR * (p["frente"] * h) + Vector((0, 0, p["sobe"] * h)))
        # empina: + levanta a frente (gira em volta da bacia); curva: + arqueia as costas para cima
        self.girar("Bacia", Vector((1, 0, 0)), g(-p["empina"]))
        self.girar("Bacia", Vector((1, 0, 0)), g(-p["curva"] * 0.5))
        self.girar("Lombo", Vector((1, 0, 0)), g(p["curva"] * 0.6))
        self.girar("Peito", Vector((1, 0, 0)), g(p["curva"] * 0.4))
        k = max(1, len(self.pescocos))
        for n in self.pescocos:
            self.girar(n, Vector((1, 0, 0)), g(-p["pescoco"] / k))
            self.girar(n, Vector((0, 0, 1)), g(p["olha"] * 0.6 / k))
        self.girar("Cabeca", Vector((1, 0, 0)), g(-p["cabeca"]))
        self.girar("Cabeca", Vector((0, 0, 1)), g(p["olha"] * 0.4))
        if "Queixo" in self.M:
            self.girar("Queixo", Vector((1, 0, 0)), g(p["queixo"]))
        for i, n in enumerate(self.caudas):
            self.girar(n, Vector((0, 0, 1)), g(p["rabo"] * math.sin(p["fase"] - i * 0.7) * (0.6 + 0.25 * i)))
            self.girar(n, Vector((1, 0, 0)), g(p["cauda"] / len(self.caudas)))
        for s, n in ((1, "E"), (-1, "D")):
            if "Asa%s1" % n in self.M:
                self.girar("Asa%s1" % n, Vector((0, 0, 1)), g(s * p["recolhe"]))
                self.girar("Asa%s1" % n, Vector((0, 1, 0)), g(-s * p["asa"]))
                self.girar("Asa%s2" % n, Vector((0, 1, 0)), g(-s * p["asa2"]))
        for pt in PATAS:
            f, c, o, dob = p[pt]
            s = 1 if pt[1] == "E" else -1
            alvo = self.T0[pt + "3"].copy()
            if p["solto"]:
                b = "Peito" if pt[0] == "F" else "Bacia"
                alvo = alvo.lerp(self.M[b] @ self.R0[b].inverted() @ alvo, p["solto"])
            self.pata(pt, alvo + Vector((s * o * h, -f * h, c * h)), dob)
        if p["rola"]:
            self.girar("Bacia", Vector((0, 1, 0)), g(p["rola"]), self.R0["Hip"].translation)
        for n in self.ordem:
            pai = self.pai[n]
            ref = self.M[pai] @ self.R0[pai].inverted() @ self.R0[n] if pai else self.R0[n]
            self.arm.pose.bones[n].matrix_basis = ref.inverted() @ self.M[n]
        self.norm.location = self.posto
        bpy.context.view_layer.update()
        if p["rola"] or p["tomba"]:
            self.norm.location.z = self.posto.z + self.fundo - self.medir(self.meshes)[:, 2].min()
            bpy.context.view_layer.update()

    def mistura(self, chaves, u):
        b = self.base()
        ch = [(t, dict(b, **m)) for t, m in chaves]
        i = 0
        while i < len(ch) - 2 and u > ch[i + 1][0]:
            i += 1
        (t0, a), (t1, c) = ch[i], ch[i + 1]
        k = suave((u - t0) / max(1e-6, t1 - t0))
        return {n: tuple(m + (q - m) * k for m, q in zip(x, c[n])) if isinstance(x, tuple) else x + (c[n] - x) * k for n, x in a.items()}

    def quadro(self, anim, u):
        self.aplicar(getattr(self, "a_" + anim)(u))

    def a_idle(self, u):
        s = math.sin(u * TAU)
        return dict(self.base(), sobe=0.012 * s, pescoco=2.5 * s, cabeca=-1.5 * s, rabo=6.0, fase=u * TAU, asa=3 * s)

    def a_walk(self, u):
        p = self.base()
        A = self.passada
        for pt, f0 in (("TE", 0.0), ("FE", 0.25), ("TD", 0.5), ("FD", 0.75)):
            f = (u + f0) % 1.0
            if f < 0.62:                       # pé no chão, indo para trás
                p[pt] = (A * (1 - 2 * f / 0.62), 0.0, 0.0, 26 * max(0.0, f / 0.62 - 0.7) / 0.3)
            else:                              # pé no ar, voltando para a frente
                k = (f - 0.62) / 0.38
                p[pt] = (A * (2 * suave(k) - 1), 0.24 * math.sin(k * math.pi), 0.0, 26 * (1 - k) + 42 * math.sin(k * math.pi))
        p.update(sobe=-0.03 + 0.018 * math.cos(u * 2 * TAU), empina=1.5 * math.sin(u * 2 * TAU), pescoco=3 * math.sin(u * 2 * TAU + 1),
                 cabeca=-2 * math.sin(u * 2 * TAU + 1), rabo=9.0, fase=u * TAU, asa=6 * math.sin(u * TAU))
        return p

    def a_punch(self, u):
        """bote com mordida"""
        arma = dict(frente=-0.16, sobe=-0.16, empina=-6, pescoco=-14, cabeca=8, cauda=-10, asa=22, asa2=10)
        bote = dict(frente=0.42, sobe=0.04, empina=13, curva=-8, pescoco=4, cabeca=10, queixo=30, cauda=14, asa=-12,
                    FE=(0.62, 0.20, 0.03, 30), FD=(0.50, 0.32, 0.03, 40), TE=(0.0, 0.0, 0, 18), TD=(0.0, 0.0, 0, 18))
        morde = dict(bote, frente=0.46, sobe=-0.06, empina=2, pescoco=-12, cabeca=-14, queixo=0, FE=(0.62, 0.0, 0.03, 0), FD=(0.54, 0.0, 0.03, 0))
        return self.mistura([(0.0, {}), (0.26, arma), (0.52, bote), (0.72, morde), (1.0, {})], u)

    def a_kick(self, u):
        """patada: ergue a frente e desce a pata"""
        ergue = dict(frente=-0.10, empina=20, pescoco=4, cabeca=-12, queixo=22, olha=-8, FD=(0.42, 0.95, 0.12, 20), FE=(0.10, 0.30, 0.0, 46), cauda=8, asa=18)
        bate = dict(frente=0.20, sobe=-0.08, empina=-3, pescoco=-8, cabeca=4, queixo=14, olha=10, FD=(0.78, 0.06, -0.12, 0), FE=(0.10, 0.0, 0.03, 0))
        return self.mistura([(0.0, {}), (0.38, ergue), (0.62, bate), (0.78, bate), (1.0, {})], u)

    def a_cast(self, u):
        """uivo / rugido"""
        junta = dict(sobe=-0.08, empina=-5, pescoco=-18, cabeca=-6, asa=-10)
        solta = dict(sobe=0.0, empina=5, pescoco=30, cabeca=26, queixo=28, cauda=16, asa=34, asa2=12, FE=(0.10, 0, 0.05, 0), FD=(0.10, 0, 0.05, 0))
        return self.mistura([(0.0, {}), (0.3, junta), (0.6, solta), (0.84, solta), (1.0, {})], u)

    def a_damage(self, u):
        dor = dict(frente=-0.16, sobe=-0.10, empina=5, curva=10, pescoco=12, cabeca=-20, olha=22, queixo=16, cauda=-22, FE=(-0.05, 0.12, 0.05, 20), asa=16)
        return self.mistura([(-0.6, {}), (0.2, dor), (1.4, {})], u)

    def a_death(self, u):
        if self.J.get("asa"):      # alados desabam de barriga, com o pescoço no chão e as asas arriadas
            ergue = dict(sobe=0.02, empina=9, pescoco=26, cabeca=18, asa=26, asa2=10, cauda=14, FD=(0.12, 0.25, 0.08, 20))
            cede = dict(sobe=-0.36, empina=-8, pescoco=-10, cabeca=0, asa=6, asa2=-8, tomba=1.0, FE=(0.20, 0, 0.22, 0), FD=(0.12, 0, 0.22, 0), TE=(0, 0, 0.16, 0), TD=(0, 0, 0.16, 0))
            chao = dict(sobe=-0.60, empina=-3, pescoco=self.J.get("pescoco_morto", -74), cabeca=24, rola=9.0, asa=-26, asa2=-26, cauda=-6, tomba=1.0,
                        FE=(0.42, 0.04, 0.42, 0), FD=(0.26, 0.04, 0.46, 0), TE=(0.10, 0.03, 0.40, 0), TD=(-0.10, 0.03, 0.40, 10))
            return self.mistura([(0.0, {}), (0.28, ergue), (0.62, cede), (1.0, chao)], u)
        verga = dict(sobe=-0.28, empina=-9, pescoco=-22, cabeca=-10, cauda=-20, FE=(0.12, 0, 0.08, 0), FD=(0.05, 0, 0.08, 0))
        cai = dict(sobe=-0.30, pescoco=-14, cabeca=-6, rola=48.0, queixo=10, FE=(0.12, -0.10, 0.0, 10), FD=(0.02, -0.05, 0, 10), asa=-20)
        fim = dict(sobe=0.0, pescoco=-10, cabeca=4, rola=88.0, queixo=16, cauda=-8, asa=-34,
                   FE=(0.30, 0.06, -0.10, 24), FD=(0.12, 0.12, 0.05, 40), TE=(-0.22, 0.05, -0.08, 14), TD=(-0.05, 0.12, 0.05, 26))
        return self.mistura([(0.0, {}), (0.35, verga), (0.68, cai), (1.0, fim)], u)

    # ------------------------------------------------ só dos alados
    def a_fly(self, u):
        """voo: bate as asas inteiras, patas recolhidas, pescoço e cauda esticados"""
        b = math.sin(u * TAU)
        dob = math.sin(u * TAU - 0.9)
        return dict(self.base(), solto=1.0, sobe=-0.05 * math.cos(u * TAU), empina=-4, pescoco=-26, cabeca=20, queixo=-4, cauda=-16, rabo=5.0, fase=u * TAU,
                    asa=2 + 34 * b, asa2=-2 + 24 * dob, FE=(-0.34, 0.34, 0.0, 74), FD=(-0.30, 0.32, 0.0, 74), TE=(-0.52, 0.26, 0.0, 66), TD=(-0.48, 0.24, 0.0, 66))

    def a_dive(self, u):
        """rasante: asas para trás, corpo inclinado, garras da frente abertas"""
        b = math.sin(u * TAU)
        return dict(self.base(), solto=1.0, empina=-12, pescoco=-22, cabeca=26, queixo=10, cauda=-10, rabo=4.0, fase=u * TAU, asa=10 + 5 * b, asa2=6 + 5 * b, recolhe=22,
                    FE=(0.30, 0.26, 0.10, 6), FD=(0.24, 0.24, 0.10, 6), TE=(-0.52, 0.24, 0.0, 60), TD=(-0.48, 0.22, 0.0, 60))

    def _deitado(self):
        return dict(sobe=-0.60, empina=-2, pescoco=self.J.get("pescoco_morto", -74) * 0.85, cabeca=26, olha=46.0, tomba=1.0, asa=-24, asa2=-34, recolhe=44, cauda=-6,
                    FE=(0.34, 0.03, 0.10, 0), FD=(0.26, 0.03, 0.10, 0), TE=(0.20, 0.03, 0.24, 0), TD=(0.14, 0.03, 0.24, 0))

    def a_sleep(self, u):
        d = dict(self.base(), **self._deitado())
        s_ = math.sin(u * TAU)
        d.update(sobe=d["sobe"] + 0.018 * s_, pescoco=d["pescoco"] + 1.5 * s_, asa=d["asa"] + 2 * s_, rabo=3.0, fase=u * TAU)
        return d

    def a_wake(self, u):
        d = self._deitado()
        ergue = dict(sobe=-0.22, empina=3, pescoco=-6, cabeca=6, olha=12, asa=12, recolhe=8, tomba=0.5, FE=(0.12, 0, 0.05, 0), FD=(0.08, 0, 0.05, 0))
        ruge = dict(sobe=0.0, empina=6, pescoco=28, cabeca=24, queixo=26, asa=36, asa2=12, cauda=14)
        return self.mistura([(0.0, d), (0.38, ergue), (0.72, ruge), (1.0, {})], u)
