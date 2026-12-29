# Animações próprias para os esqueletos humanoides do Tripo, montadas a partir da pose de descanso
# por DIREÇÃO de cada membro (para onde aponta braço, antebraço, coxa e canela). Assim os joelhos
# sempre dobram para o lado certo e os braços ficam junto do corpo, qualquer que seja o modelo.
# As animações "doadoras" do serviço cruzavam as pernas e abriam os braços nestes esqueletos.
import bpy, math
from mathutils import Matrix, Vector
import golpes

CIMA = Vector((0, 0, 1))
BAIXO = Vector((0, 0, -1))


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


CAJADO = ((0.18, -1.0, 0.42), (0.95, -0.12, 0.25))  # braço e antebraço direitos de quem leva o cajado em pé


class Corpo:
    def __init__(self, arm, norm, posto, meshes, medir, spec):
        self.arm, self.norm, self.posto, self.meshes, self.medir = arm, norm, posto.copy(), meshes, medir
        self.abre = spec.get("abre", 0.2)      # quanto os braços ficam afastados do corpo
        self.passo = spec.get("passo", 20)     # abertura da caminhada, em graus
        self.sentado = spec.get("sentado", False)
        self.cajado = spec.get("cajado", False)  # leva o cajado em pé na mão direita
        self.ergue = spec.get("ergue_cabeca", 0.0)  # graus: cabeça erguida em todas as poses (a câmera vê de cima)
        self.cajado_abre = spec.get("cajado_abre", 0.0)
        self.descanso()
        self.F = self.p("L_ToeBase") - self.p("L_Foot") + self.p("R_ToeBase") - self.p("R_Foot")
        self.F.z = 0
        self.F.normalize()
        self.L = self.p("L_Thigh") - self.p("R_Thigh")   # para a esquerda do personagem
        self.L -= self.F * self.L.dot(self.F)
        self.L.z = 0
        self.L.normalize()
        self.eixo = BAIXO.cross(self.F).normalized()     # girar + leva "para baixo" até "para a frente"
        self.torce = 1.0 if (Matrix.Rotation(0.1, 3, "Z") @ -self.L).dot(self.F) > 0 else -1.0
        self.pes = {s: (arm.matrix_world @ arm.pose.bones[s + "Foot"].matrix).to_quaternion() for s in ("L_", "R_")}
        self.chao = min(self.p("L_Foot").z, self.p("R_Foot").z)
        self.fundo = medir(meshes)[:, 2].min()

    # ---------------------------------------------------------------- ferramentas
    def p(self, osso):
        return self.arm.matrix_world @ self.arm.pose.bones[osso].head

    def descanso(self):
        if self.arm.animation_data:
            self.arm.animation_data.action = None
        for pb in self.arm.pose.bones:
            pb.matrix_basis = Matrix()
        self.norm.location = self.posto
        bpy.context.view_layer.update()

    def girar(self, osso, eixo, ang):
        """gira um osso em volta da própria junta, num eixo do mundo"""
        pb = self.arm.pose.bones[osso]
        M = self.arm.matrix_world
        junta = M @ pb.head
        R = Matrix.Translation(junta) @ Matrix.Rotation(ang, 4, eixo) @ Matrix.Translation(-junta)
        pb.matrix = M.inverted() @ R @ M @ pb.matrix
        bpy.context.view_layer.update()

    def apontar(self, osso, ponta, alvo):
        d = (self.p(ponta) - self.p(osso)).normalized()
        eixo, ang = d.rotation_difference(alvo.normalized()).to_axis_angle()
        if abs(ang) > 1e-4:
            self.girar(osso, eixo, ang)

    def v(self, frente=0.0, cima=0.0, fora=0.0, lado="L_"):
        """direção no referencial do personagem; "fora" é para longe do corpo, do lado do membro"""
        s = 1.0 if lado == "L_" else -1.0
        return self.F * frente + CIMA * cima + self.L * (s * fora)

    # ---------------------------------------------------------------- poses
    def base(self):
        """em pé (ou sentado): valores (frente, cima, fora) de cada membro"""
        a = self.abre
        braco = (0.02, -1.0, a)
        ante = (1.0, -0.35, 0.05) if self.sentado else (0.22, -1.0, a * 0.35)
        coxa = (0.05, -1.0, 0.09)
        canela = (-0.04, -1.0, 0.03)
        pose = {"inclina": 0.0, "torce": 0.0, "cabeca": 0.0, "tombo": 0.0, "giro": 0.0, "altura": 0.0, "rola": 0.0}
        for s in ("L_", "R_"):
            pose[s + "braco"], pose[s + "ante"] = braco, ante
            pose[s + "coxa"], pose[s + "canela"] = coxa, canela
        if self.cajado:
            k = self.cajado_abre  # braço mais aberto: o cajado não tampa o rosto
            (b, d) = CAJADO; pose["R_braco"], pose["R_ante"] = (b[0], b[1], b[2] + 0.3 * k), (d[0], d[1], d[2] + 0.55 * k)
        return pose

    def aplicar(self, pose):
        self.descanso()
        # tronco primeiro; os membros são apontados depois, no mundo
        self.girar("Waist", CIMA, math.radians(pose["torce"]) * self.torce * 0.5)
        self.girar("Spine01", CIMA, math.radians(pose["torce"]) * self.torce * 0.5)
        self.girar("Spine01", self.eixo, math.radians(-pose["inclina"]))
        self.girar("Head", self.eixo, math.radians(self.ergue - pose["cabeca"]))
        for s in ("L_", "R_"):
            if not self.sentado:
                self.apontar(s + "Thigh", s + "Calf", self.v(*pose[s + "coxa"], lado=s))
                self.apontar(s + "Calf", s + "Foot", self.v(*pose[s + "canela"], lado=s))
                # o pé continua virado como no descanso (plano no chão)
                pb = self.arm.pose.bones[s + "Foot"]
                atual = (self.arm.matrix_world @ pb.matrix).to_quaternion()
                eixo, ang = (self.pes[s] @ atual.inverted()).to_axis_angle()
                if abs(ang) > 1e-4:
                    self.girar(s + "Foot", eixo, ang * (1.0 - min(1.0, max(0.0, pose[s + "coxa"][1] + 0.9))))
                w = min(1.0, max(0.0, pose[s + "coxa"][1] + 0.9) / 0.78)
                if w > 0.0:
                    # perna erguida (chute): o pé não dobra contra a canela; aponta para a frente, com os dedos à vista
                    c = (self.p(s + "Foot") - self.p(s + "Calf")).normalized()
                    d = (self.p(s + "ToeBase") - self.p(s + "Foot")).normalized()
                    sobra = d.angle(c) - math.radians(100.0 - 55.0 * w)
                    if sobra > 0.0:
                        self.girar(s + "Foot", d.cross(c).normalized(), sobra)
            self.apontar(s + "Upperarm", s + "Forearm", self.v(*pose[s + "braco"], lado=s))
            self.apontar(s + "Forearm", s + "Hand", self.v(*pose[s + "ante"], lado=s))
        if self.sentado:
            for s in ("L_", "R_"):
                self.girar(s + "Thigh", self.eixo, math.radians(80))
                self.girar(s + "Calf", self.eixo, math.radians(-76))
        # golpes marciais: corpo inteiro tombando para o lado e girando em volta do quadril
        if pose.get("rola"):
            self.girar("Hip", self.F, math.radians(pose["rola"]) * -self.torce)
        if pose.get("giro"):
            self.girar("Hip", CIMA, math.radians(pose["giro"]) * self.torce)
        if pose["tombo"]:
            self.girar("Root", self.eixo, math.radians(-pose["tombo"]))
            baixo = self.medir(self.meshes)[:, 2].min()
            self.norm.location.z = self.posto.z + (self.fundo - baixo)
        else:
            # o pé que está embaixo continua encostado no chão
            self.norm.location.z = self.posto.z + self.chao - min(self.p("L_Foot").z, self.p("R_Foot").z)
            if pose.get("altura") or pose.get("rola") or pose.get("giro"):
                # nada abaixo do chão (mãos e joelhos também contam nos golpes baixos)
                bpy.context.view_layer.update()
                fundo = self.medir(self.meshes)[:, 2].min()
                if fundo < self.fundo - 0.02:
                    self.norm.location.z += self.fundo - 0.02 - fundo
            self.norm.location.z += pose.get("altura", 0.0)
        bpy.context.view_layer.update()

    def mistura(self, chaves, u):
        """interpola entre poses-chave [(momento, mudanças sobre a base), ...]"""
        base = self.base()
        chaves = [(t, dict(base, **m)) for t, m in chaves]
        i = 0
        while i < len(chaves) - 2 and u > chaves[i + 1][0]:
            i += 1
        (t0, a), (t1, b) = chaves[i], chaves[i + 1]
        k = suave((u - t0) / max(1e-6, t1 - t0))
        r = {}
        for nome, x in a.items():
            y = b[nome]
            r[nome] = tuple(m + (n - m) * k for m, n in zip(x, y)) if isinstance(x, tuple) else x + (y - x) * k
        return r

    def guarda_alta(self):
        g = {}
        for s in ("L_", "R_"):
            g[s + "braco"] = (0.45, -0.75, 0.3)
            g[s + "ante"] = (0.75, 0.75, -0.08)
        return g

    # ---------------------------------------------------------------- animações
    def quadro(self, anim, u):
        if anim in golpes.QUADROS:
            self.aplicar(self.mistura(golpes.poses(self, anim), u))
        else:
            getattr(self, "a_" + anim)(u)

    def a_idle(self, u):
        ar = math.sin(u * 2 * math.pi)
        pose = self.base()
        for s in ("L_", "R_"):
            f, c, o = pose[s + "braco"]
            pose[s + "braco"] = (f, c, o + 0.02 * ar)
        pose["inclina"] = 1.4 * ar
        pose["cabeca"] = -1.0 * ar
        self.aplicar(pose)

    def a_walk(self, u):
        A = math.radians(self.passo)
        pose = self.base()
        for s, fase in (("L_", 0.0), ("R_", math.pi)):
            f = u * 2 * math.pi + fase
            coxa = A * math.sin(f)
            joelho = 1.6 * A * max(0.0, math.cos(f)) ** 2 + 0.08 * A
            pose[s + "coxa"] = (math.sin(coxa), -math.cos(coxa), 0.07)
            canela = coxa - joelho  # o joelho só dobra levando o pé para trás
            pose[s + "canela"] = (math.sin(canela), -math.cos(canela), 0.02)
            b = -0.8 * coxa
            pose[s + "braco"] = (math.sin(b), -math.cos(b), self.abre)
            a = b + math.radians(14) + 0.25 * max(0.0, b)
            pose[s + "ante"] = (math.sin(a), -math.cos(a), self.abre * 0.35)
        pose["torce"] = 6.0 * math.sin(u * 2 * math.pi)
        pose["inclina"] = 4.0
        if self.cajado:
            k_ = 0.10 * math.sin(u * 2 * math.pi)
            pose["R_braco"], pose["R_ante"] = (CAJADO[0][0] + k_, CAJADO[0][1], CAJADO[0][2] + 0.3 * self.cajado_abre), (CAJADO[1][0], CAJADO[1][1], CAJADO[1][2] + 0.55 * self.cajado_abre)
        self.aplicar(pose)

    def a_punch(self, u):
        g = self.guarda_alta()
        arma = dict(g, R_braco=(-0.55, -0.7, 0.35), R_ante=(0.8, 0.35, 0.0), torce=-28.0, inclina=-3.0)
        soco = dict(g, R_braco=(1.0, -0.08, 0.06), R_ante=(1.0, 0.04, -0.08), torce=30.0, inclina=14.0,
                    L_coxa=(0.45, -1.0, 0.1), L_canela=(0.03, -1.0, 0.03), R_coxa=(-0.28, -1.0, 0.1), R_canela=(-0.5, -1.0, 0.03))
        self.aplicar(self.mistura([(0.0, {}), (0.28, arma), (0.52, soco), (0.7, soco), (1.0, {})], u))

    def a_espada(self, u):
        """saca a espada da cintura, ergue acima do ombro e corta na diagonal"""
        pega = {"R_braco": (0.3, -0.85, -0.3), "R_ante": (0.35, -0.3, -0.9), "torce": 14.0, "inclina": 5.0}
        ergue = {"R_braco": (-0.05, 0.6, 0.6), "R_ante": (-0.35, 0.9, -0.15), "L_braco": (0.4, -0.7, 0.35), "L_ante": (0.8, 0.1, -0.1),
                 "torce": -30.0, "inclina": -7.0}
        corta = {"R_braco": (0.85, -0.4, 0.0), "R_ante": (0.85, -0.45, -0.4), "L_braco": (-0.3, -0.85, 0.4), "L_ante": (0.2, -0.7, 0.2),
                 "torce": 34.0, "inclina": 17.0, "L_coxa": (0.45, -1.0, 0.1), "L_canela": (0.03, -1.0, 0.03),
                 "R_coxa": (-0.28, -1.0, 0.1), "R_canela": (-0.5, -1.0, 0.03)}
        self.aplicar(self.mistura([(0.0, pega), (0.17, pega), (0.46, ergue), (0.68, corta), (0.84, corta), (1.0, {})], u))

    def a_talho(self, u):
        """arma grande: ergue por cima do ombro e desce na frente, com um passo"""
        ergue = {"R_braco": (0.05, 0.62, 0.62), "R_ante": (-0.10, 1.0, 0.05), "L_braco": (0.35, -0.75, 0.45), "L_ante": (0.75, -0.15, 0.1),
                 "torce": -24.0, "inclina": -9.0, "cabeca": 6.0, "R_coxa": (-0.15, -1.0, 0.12)}
        desce = {"R_braco": (0.90, -0.45, 0.12), "R_ante": (0.72, -0.75, -0.12), "L_braco": (-0.35, -0.85, 0.5), "L_ante": (0.15, -0.8, 0.3),
                 "torce": 26.0, "inclina": 21.0, "cabeca": -8.0, "L_coxa": (0.5, -1.0, 0.12), "L_canela": (0.0, -1.0, 0.03),
                 "R_coxa": (-0.3, -1.0, 0.1), "R_canela": (-0.55, -1.0, 0.03)}
        if self.cajado:
            desce["R_braco"], desce["R_ante"] = (0.95, -0.25, 0.10), (0.30, -1.0, -0.05)  # o cajado, em pé na mão, desce deitado para a frente
        self.aplicar(self.mistura([(0.0, {}), (0.38, ergue), (0.62, desce), (0.78, desce), (1.0, {})], u))

    def a_varre(self, u):
        """arma grande: puxa para o lado de fora e varre na altura da barriga"""
        puxa = {"R_braco": (-0.45, -0.45, 0.85), "R_ante": (0.05, -0.55, 0.85), "L_braco": (0.45, -0.75, 0.35), "L_ante": (0.8, -0.3, 0.0),
                "torce": -42.0, "inclina": 4.0}
        varre = {"R_braco": (0.92, -0.42, 0.05), "R_ante": (0.72, -0.35, -0.62), "L_braco": (-0.4, -0.8, 0.55), "L_ante": (0.0, -0.8, 0.4),
                 "torce": 40.0, "inclina": 13.0, "L_coxa": (0.4, -1.0, 0.14), "L_canela": (0.0, -1.0, 0.03), "R_coxa": (-0.25, -1.0, 0.12), "R_canela": (-0.45, -1.0, 0.03)}
        self.aplicar(self.mistura([(0.0, {}), (0.36, puxa), (0.64, varre), (0.78, varre), (1.0, {})], u))

    def a_estocada(self, u):
        """lança: recua o braço e crava para a frente com um passo fundo"""
        puxa = {"R_braco": (-0.75, -0.65, 0.28), "R_ante": (0.30, -0.95, 0.0), "L_braco": (0.70, -0.55, 0.15), "L_ante": (0.85, -0.10, -0.25),
                "torce": -30.0, "inclina": -4.0, "cabeca": 4.0, "R_coxa": (-0.25, -1.0, 0.12), "R_canela": (-0.2, -1.0, 0.03)}
        crava = {"R_braco": (0.95, -0.38, 0.05), "R_ante": (0.24, -0.97, -0.05), "L_braco": (-0.55, -0.75, 0.40), "L_ante": (-0.2, -0.95, 0.2),
                 "torce": 28.0, "inclina": 17.0, "cabeca": -9.0, "L_coxa": (0.62, -1.0, 0.12), "L_canela": (0.0, -1.0, 0.03),
                 "R_coxa": (-0.45, -1.0, 0.1), "R_canela": (-0.65, -1.0, 0.03)}
        self.aplicar(self.mistura([(0.0, {}), (0.36, puxa), (0.58, crava), (0.76, crava), (1.0, {})], u))

    def a_invoca(self, u):
        """cajado: ergue o cajado em pé na frente e chama a magia com a outra mão aberta"""
        ergue = {"R_braco": (0.45, -0.30, 0.55), "R_ante": (0.85, 0.42, 0.10 + 0.6 * self.cajado_abre), "L_braco": (0.30, -0.35, 0.75), "L_ante": (0.55, 0.70, 0.25),
                 "torce": 6.0, "inclina": -8.0, "cabeca": 10.0, "L_coxa": (0.15, -1.0, 0.16), "R_coxa": (-0.15, -1.0, 0.16)}
        lanca = {"R_braco": (0.90, 0.05, 0.25), "R_ante": (0.92, 0.30, 0.45 * self.cajado_abre), "L_braco": (0.80, 0.0, 0.40), "L_ante": (0.95, 0.15, 0.0),
                 "torce": 12.0, "inclina": 11.0, "cabeca": -4.0, "L_coxa": (0.40, -1.0, 0.14), "L_canela": (0.0, -1.0, 0.03), "R_coxa": (-0.25, -1.0, 0.12), "R_canela": (-0.45, -1.0, 0.03)}
        self.aplicar(self.mistura([(0.0, {}), (0.42, ergue), (0.68, lanca), (0.82, lanca), (1.0, {})], u))

    def a_kick(self, u):
        g = self.guarda_alta()
        joelho = dict(g, R_coxa=(0.85, -0.5, 0.06), R_canela=(-0.15, -1.0, 0.02), inclina=-6.0)
        chute = dict(g, R_coxa=(1.0, -0.12, 0.05), R_canela=(1.0, -0.02, 0.0), inclina=-18.0, cabeca=8.0)
        self.aplicar(self.mistura([(0.0, {}), (0.3, joelho), (0.52, chute), (0.66, chute), (0.82, joelho), (1.0, {})], u))

    def a_cast(self, u):
        junta, solta = {}, {}
        for s in ("L_", "R_"):
            junta[s + "braco"] = (0.2, 0.15, 0.7)
            junta[s + "ante"] = (0.35, 1.0, -0.1)
            solta[s + "braco"] = (1.0, -0.15, 0.22)
            solta[s + "ante"] = (1.0, 0.12, -0.05)
        junta.update(inclina=-9.0, cabeca=-6.0)
        solta.update(inclina=15.0, L_coxa=(0.35, -1.0, 0.1), R_canela=(-0.3, -1.0, 0.03))
        self.aplicar(self.mistura([(0.0, {}), (0.38, junta), (0.65, solta), (0.82, solta), (1.0, {})], u))

    def a_damage(self, u):
        dor = {"inclina": -17.0, "cabeca": -14.0, "torce": -10.0}
        for s in ("L_", "R_"):
            dor[s + "braco"] = (-0.35, -0.85, 0.45)
            dor[s + "ante"] = (0.3, -0.8, 0.3)
        self.aplicar(self.mistura([(-0.6, {}), (0.2, dor), (1.4, {})], u))

    def a_death(self, u):
        verga = {"inclina": 8.0, "cabeca": 20.0}
        caido = {"inclina": -6.0, "cabeca": -10.0, "tombo": 86.0}
        for s in ("L_", "R_"):
            verga[s + "coxa"] = (0.6, -0.8, 0.12)
            verga[s + "canela"] = (-0.55, -0.8, 0.05)
            verga[s + "braco"] = (0.15, -1.0, 0.3)
            caido[s + "braco"] = (0.1, -0.5, 0.9)
            caido[s + "ante"] = (0.3, -0.3, 0.8)
            caido[s + "coxa"] = (0.12, -1.0, 0.18)
            caido[s + "canela"] = (-0.1, -1.0, 0.1)
        self.aplicar(self.mistura([(0.0, {}), (0.35, verga), (0.65, dict(verga, tombo=38.0)), (1.0, caido)], u))
