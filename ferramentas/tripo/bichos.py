# Animais construídos por código -> folhas de sprites do jogo (8 direções, mesma câmera isométrica).
# A cada quadro o bicho é montado de novo na pose pedida: o corpo são "salsichas" fundidas numa
# peça lisa, com pelo, escamas ou gosma; patas, asas, presas e olhos são peças à parte.
# uso: blender -b --factory-startup --python bichos.py -- <saida> <temp> [nomes] [--previa]
import bpy, bmesh, sys, os, math, json, time, random
import numpy as np
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.append(AQUI)
from variacoes import lin, material, cone, esfera, _objeto, _ruidoso

args = sys.argv[sys.argv.index("--") + 1:]
PREVIA = "--previa" in args
args = [a for a in args if a != "--previa"]
DESTINO, TEMP = [os.path.abspath(a) for a in args[:2]]
SO = args[2].split(",") if len(args) > 2 else None
CFG = json.load(open(os.path.join(AQUI, "render_bichos.json"), encoding="utf-8"))
DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
ALTA = float(os.environ.get("ALTA", 1))      # ALTA=148: pontos por metro do corpo do jogador (tudo no mesmo padrão)
FATOR = ALTA / CFG["px_por_metro"] if ALTA > 1 else 1.0
PXM = CFG["px_por_metro"] * FATOR
QUADROS = CFG["quadros"]
LACO = ("idle", "walk")
V = Vector
TAU = math.tau


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def golpe(u):
    """0 parado, -1 armando, +1 no impacto, volta a 0"""
    if u < 0.35:
        return -suave(u / 0.35)
    if u < 0.55:
        return -1.0 + 2.0 * suave((u - 0.35) / 0.2)
    return 1.0 - suave((u - 0.55) / 0.45)


# ---------------------------------------------------------------- peças
def carne(cadeias, mat, voxel=0.022, rugas=0.0, escala_rugas=18.0):
    """cadeias = [[(ponto, raio), ...], ...]: cada uma vira um tubo; tudo é fundido numa peça só"""
    bm = bmesh.new()
    for cad in cadeias:
        pts = [(V(p), r) for p, r in cad]
        for i, (p, r) in enumerate(pts):
            bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r, matrix=Matrix.Translation(p))
            if i + 1 < len(pts):
                q, s = pts[i + 1]
                d = q - p
                passos = max(1, int(d.length / max(0.012, min(r, s) * 0.55)))
                for k in range(1, passos):
                    t = k / passos
                    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=r + (s - r) * t, matrix=Matrix.Translation(p + d * t))
    o = _objeto("carne", bm, mat)
    m = o.modifiers.new("fundir", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = voxel
    m.use_smooth_shade = True
    s = o.modifiers.new("alisar", "SMOOTH")
    s.iterations = 4
    s.factor = 0.6
    if rugas:
        t = bpy.data.textures.new("rugas", "CLOUDS")
        t.noise_scale = 1.0 / escala_rugas
        d = o.modifiers.new("pelo", "DISPLACE")
        d.texture = t
        d.strength = rugas
        d.mid_level = 0.5
    return o


def osso(a, b, ra, rb, mat, seg=10):
    cone(a, b, ra, mat, rb, seg)
    esfera(a, ra, mat)
    esfera(b, rb, mat)


def elipse(c, raios, mat, rot=None):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    o = _objeto("elipse", bm, mat)
    M = Matrix.Diagonal(V(raios)).to_4x4()
    if rot:
        M = rot.to_4x4() @ M
    o.matrix_world = Matrix.Translation(V(c)) @ M
    return o


def folha(pontos, mat):
    """superfície em leque a partir do primeiro ponto (membranas)"""
    bm = bmesh.new()
    vs = [bm.verts.new(V(p)) for p in pontos]
    for a, b in zip(vs[1:], vs[2:]):
        bm.faces.new((vs[0], a, b))
    return _objeto("folha", bm, mat)


# ---------------------------------------------------------------- quadrúpedes (lobo, urso, felino, rato...)
class Quadrupede:
    def __init__(self, p):
        self.p = p
        self.pelo = _ruidoso("pelo", p["cor"], p["cor2"], p.get("grao", 26.0), 0.9)
        self.claro = _ruidoso("pelo_claro", p.get("barriga", p["cor"]), p["cor"], 30.0, 0.9)
        if p.get("pintas"):
            self._pintar(self.pelo, p["pintas"])
        self.preto = material("preto", "#0c0807", 0.45)
        self.olho = material("olho", p.get("olho", "#ffb020"), 0.3, p.get("brilho_olho", 3.0))
        self.dente = material("dente", "#e4d8b4", 0.35)
        self.boca = material("boca", "#5a0806", 0.5)
        self.garra = material("garra", "#d0c4a4", 0.4)
        self.chifre = material("chifre", p.get("cor_chifre", "#e8d890"), 0.35, p.get("brilho_chifre", 0.0))
        self.lava = material("brasa", "#ff5a08", 0.5, 7.0)

    def _pintar(self, mat, cor):
        """pintas escuras (onça)"""
        nt = mat.node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        antes = b.inputs["Base Color"].links[0].from_socket
        tc = nt.nodes.new("ShaderNodeTexCoord")
        vo = nt.nodes.new("ShaderNodeTexVoronoi")
        vo.inputs["Scale"].default_value = 13.0
        nt.links.new(tc.outputs["Object"], vo.inputs["Vector"])
        anel = nt.nodes.new("ShaderNodeValToRGB")
        e = anel.color_ramp.elements
        e[0].position, e[0].color = 0.30, (1, 1, 1, 1)
        e[1].position, e[1].color = 0.40, (0, 0, 0, 1)
        nt.links.new(vo.outputs["Distance"], anel.inputs["Fac"])
        mx = nt.nodes.new("ShaderNodeMix")
        mx.data_type = "RGBA"
        nt.links.new(anel.outputs["Color"], mx.inputs[0])
        nt.links.new(antes, mx.inputs[6])
        mx.inputs[7].default_value = tuple(lin(cor))
        nt.links.new(mx.outputs[2], b.inputs["Base Color"])

    def montar(self, anim, u):
        p = self.p
        comp = p.get("comprimento", 1.0)
        alt = p.get("altura", 0.62)
        peito, anca = p.get("peito", 0.21), p.get("anca", 0.17)
        gr = p.get("perna", 0.062)
        focinho = p.get("focinho", 0.22)
        cab = p.get("cabeca", 0.135)
        a = u * TAU
        bote = golpe(u) if anim == "cast" else 0.0
        dor = math.sin(u * math.pi) * 1.0 if anim == "damage" else 0.0
        if anim == "damage":
            dor = 1.0 - u * 0.5
        cai = suave(u) if anim == "death" else 0.0
        resp = math.sin(a) * 0.008 if anim == "idle" else 0.0
        trote = math.sin(a * 2) * 0.022 if anim == "walk" else 0.0
        avanco = max(0.0, bote) * 0.22 - max(0.0, -bote) * 0.08 - dor * 0.10
        sobe = max(0.0, bote) * 0.10
        zc = alt + resp + trote - cai * (alt - 0.17) - max(0.0, -bote) * 0.07
        frente = V((0, -comp * 0.36 - avanco, zc + 0.04 + sobe))
        tras = V((0, comp * 0.34 - avanco * 0.5, zc))
        meio = frente.lerp(tras, 0.5) + V((0, 0, p.get("lombo", 0.03)))
        # cabeça
        olha = math.sin(a) * 0.015 if anim == "idle" else 0.0
        cabeca = frente + V((olha, -0.24 - max(0.0, bote) * 0.16, p.get("pescoco", 0.20) - max(0.0, -bote) * 0.10 + dor * 0.06))
        cabeca = cabeca.lerp(V((0.10, frente.y - 0.30, 0.10)), cai)
        nariz = cabeca + V((0, -focinho, -0.045))
        abre = 0.015 + 0.085 * max(0.0, 1.0 - abs(u - 0.5) * 3.0) if anim == "cast" else 0.015 + 0.03 * cai
        corpo = [[(tras, anca), (meio, (peito + anca) * 0.47), (frente, peito)],
                 [(frente + V((0, -0.04, 0.03)), peito * 0.72), (cabeca + V((0, 0.07, -0.03)), cab * 0.72)],
                 [(cabeca, cab), (cabeca.lerp(nariz, 0.55), cab * 0.56), (nariz, cab * p.get("ponta_focinho", 0.34))]]
        # cauda
        cauda = p.get("cauda", 0.55)
        if cauda > 0.05:
            pts = [(tras + V((0, anca * 0.6, 0.02)), p.get("raiz_cauda", 0.065))]
            ant = pts[0][0]
            for i in range(1, 5):
                bal = math.sin(a + i * 0.8) * 0.045 * i * 0.5 if anim in ("idle", "walk") else 0.0
                q = ant + V((bal, cauda / 4.0, p.get("sobe_cauda", -0.02) * (i - 1.2)))
                q.z = max(0.04, q.z)
                pts.append((q, p.get("raiz_cauda", 0.065) * (1.0 - i * p.get("afina_cauda", 0.17))))
                ant = q
            corpo.append(pts)
        # patas: [lado, na frente?, fase]
        for lado, dianteira, fase in ((1, True, 0.0), (-1, True, math.pi), (1, False, math.pi), (-1, False, 0.0)):
            base = (frente if dianteira else tras) + V((lado * (peito if dianteira else anca) * 0.62, 0, -0.06))
            passo = math.sin(a + fase) if anim == "walk" else 0.0
            ergue = max(0.0, math.cos(a + fase)) * 0.13 if anim == "walk" else 0.0
            pata = V((base.x * 1.08, (frente.y if dianteira else tras.y) + (-0.02 if dianteira else 0.07) - passo * 0.19, 0.045 + ergue))
            if dianteira and anim == "cast":
                pata += V((0, -max(0.0, bote) * 0.30, max(0.0, bote) * (0.30 if lado > 0 else 0.20)))
            if cai > 0:
                pata = pata.lerp(base + V((lado * 0.16, (-0.30 if dianteira else 0.30), -base.z + 0.05)), cai)
            joelho = base.lerp(pata, 0.5) + V((lado * 0.012, (0.075 if dianteira else -0.115) * (1.0 - cai), 0))
            joelho.z = max(0.07, joelho.z)
            corpo.append([(base + V((0, 0, 0.03)), gr * (1.7 if dianteira else 2.1)), (joelho, gr * 0.95), (pata + V((0, 0.02, 0.03)), gr * 0.68), (pata + V((0, -0.045, 0)), gr * 0.85)])
            for k in (-1, 0, 1):
                g = pata + V((k * gr * 0.5, -0.045 - gr * 0.75, -0.012))
                cone(g, g + V((0, -gr * 0.65, -0.02)), gr * 0.17, self.garra, 0.001, 5)
        carne(corpo, self.pelo, 0.019, p.get("rugas", 0.016), p.get("escala_rugas", 28.0))
        if p.get("barriga"):
            carne([[(tras + V((0, 0, -anca * 0.45)), anca * 0.62), (frente + V((0, 0, -peito * 0.5)), peito * 0.66), (frente + V((0, -peito * 0.62, -0.04)), peito * 0.5)],
                   [(cabeca + V((0, -0.04, -cab * 0.45)), cab * 0.5), (nariz + V((0, 0.03, -cab * 0.16)), cab * 0.24)]], self.claro, 0.019, 0.012, 34.0)
        # mandíbula, boca e dentes
        queixo = nariz + V((0, 0.035, -cab * 0.30 - abre))
        raiz = cabeca + V((0, -0.03, -cab * 0.55))
        carne([[(raiz, cab * 0.34), (queixo, cab * 0.20)]], self.pelo, 0.014)
        elipse(raiz.lerp(queixo, 0.55) + V((0, -0.01, cab * 0.17)), (cab * 0.20, focinho * 0.36, 0.008 + abre * 0.25), self.boca)
        for s in (-1, 1):
            base = nariz + V((s * cab * 0.22, 0.02, -cab * 0.20))
            cone(base, base + V((0, -0.004, -0.045)), cab * 0.070, self.dente, 0.001, 6)
            cone(queixo + V((s * cab * 0.14, -0.005, 0.008)), queixo + V((s * cab * 0.14, -0.008, 0.040)), cab * 0.052, self.dente, 0.001, 6)
        esfera(nariz + V((0, -cab * 0.30, 0.012)), cab * 0.17, self.preto, (1.25, 0.8, 0.9))
        for s in (-1, 1):
            o = cabeca + V((s * cab * 0.56, -cab * 0.72, cab * 0.33))
            esfera(o, cab * 0.15, self.preto, (1.1, 0.7, 0.8))
            esfera(o + V((s * 0.004, -cab * 0.09, 0)), cab * 0.095, self.olho)
            orelha = p.get("orelha", 0.12)
            base = cabeca + V((s * cab * 0.60, cab * 0.05, cab * 0.62))
            if p.get("orelha_redonda"):
                carne([[(base, orelha * 0.42), (base + V((s * 0.025, 0, orelha * 0.45)), orelha * 0.40)]], self.pelo, 0.012)
            else:
                ponta = base + V((s * orelha * 0.35, orelha * 0.18 + dor * 0.05, orelha * (1.0 - 0.35 * dor)))
                cone(base, ponta, orelha * 0.36, self.pelo, 0.002, 7)
                cone(base + V((0, -orelha * 0.12, 0.012)), ponta.lerp(base, 0.25) + V((0, -orelha * 0.12, 0)), orelha * 0.17, self.boca, 0.001, 6)
        if p.get("chifre_testa"):
            osso(cabeca + V((0, -cab * 0.55, cab * 0.75)), cabeca + V((0, -cab * 1.35, cab * 2.1)), cab * 0.22, 0.004, self.chifre)
        if p.get("chifres"):
            for s in (-1, 1):
                x = cabeca + V((s * cab * 0.45, -cab * 0.15, cab * 0.75))
                y = x + V((s * cab * 0.8, cab * 0.25, cab * 0.75))
                osso(x, y, cab * 0.22, cab * 0.13, self.chifre)
                osso(y, y + V((s * cab * 0.15, -cab * 0.55, cab * 0.65)), cab * 0.13, 0.003, self.chifre)
        if p.get("crina"):  # pelos eriçados na nuca e no lombo
            random.seed(7)
            for i in range(26):
                t = i / 25.0
                q = (cabeca + V((0, 0.06, cab * 0.55))).lerp(frente + V((0, 0, peito * 0.80)), min(1.0, t * 1.7)) if t < 0.58 else (frente + V((0, 0, peito * 0.80))).lerp(meio + V((0, 0, peito * 0.72)), (t - 0.58) / 0.42)
                s = random.uniform(-1, 1)
                cone(q + V((s * 0.05, 0, -0.025)), q + V((s * 0.085, 0.075, p["crina"] * random.uniform(0.7, 1.2))), 0.020, self.pelo, 0.001, 5)
        if p.get("brasas"):  # rachaduras incandescentes no corpo (cão infernal)
            random.seed(11)
            for i in range(34):
                t = random.random()
                q = frente.lerp(tras, t)
                r = peito + (anca - peito) * t
                ang = random.uniform(-0.5, math.pi + 0.5)
                n = V((math.cos(ang), 0, math.sin(ang)))
                ini = q + n * (r * 0.99)
                cone(ini, ini + V((random.uniform(-0.03, 0.03), random.uniform(-0.09, 0.09), random.uniform(-0.04, 0.04))), 0.010, self.lava, 0.002, 5)


# ---------------------------------------------------------------- aranha
class Aranha:
    def __init__(self, p):
        self.p = p
        self.casca = _ruidoso("quitina", p["cor"], p["cor2"], 30.0, 0.5)
        self.pelo = _ruidoso("pelos", p["cor2"], "#050302", 60.0, 0.9)
        self.marca = _ruidoso("marca", p.get("marca", "#9a1408"), "#2a0402", 22.0, 0.4)
        self.olho = material("olho", p.get("olho", "#ff2008"), 0.2, 6.0)
        self.presa = material("presa", "#120806", 0.2)

    def montar(self, anim, u):
        a = u * TAU
        bote = golpe(u) if anim == "cast" else 0.0
        dor = 1.0 - u * 0.5 if anim == "damage" else 0.0
        cai = suave(u) if anim == "death" else 0.0
        z = 0.34 + (math.sin(a) * 0.012 if anim == "idle" else 0.0) + (math.sin(a * 2) * 0.018 if anim == "walk" else 0.0)
        z = z * (1 - cai) + 0.17 * cai
        dy = -max(0.0, bote) * 0.22 + max(0.0, -bote) * 0.10 + dor * 0.12
        torax = V((0, -0.08 + dy, z + max(0.0, bote) * 0.08))
        abd = V((0, 0.30 + dy, z + 0.10 - max(0.0, bote) * 0.04))
        carne([[(torax + V((0, -0.07, 0)), 0.115), (torax + V((0, 0.07, 0.01)), 0.135)]], self.casca, 0.014, 0.012, 30.0)
        carne([[(abd + V((0, -0.14, -0.04)), 0.09), (abd, 0.22), (abd + V((0, 0.13, -0.02)), 0.17)]], self.casca, 0.018, 0.016, 26.0)
        for k, (yy, r) in enumerate(((-0.07, 0.050), (0.02, 0.034), (0.10, 0.056))):  # ampulheta no dorso
            elipse(abd + V((0, yy, 0.215 - abs(yy) * 0.16)), (r, 0.045, 0.014), self.marca)
        random.seed(3)
        for i in range(90):
            ang = random.uniform(0, TAU)
            el = random.uniform(0.0, 1.35)
            n = V((math.cos(ang) * math.cos(el), math.sin(ang) * math.cos(el), math.sin(el)))
            q = abd + n * 0.21
            cone(q, q + n * random.uniform(0.04, 0.085) + V((0, 0.025, 0)), 0.004, self.pelo, 0.0005, 4)
        for s in (-1, 1):
            for i, (ang, alc) in enumerate(((-1.05, 0.60), (-0.35, 0.55), (0.35, 0.55), (0.95, 0.62))):
                fase = (i % 2) * math.pi + (0 if s > 0 else math.pi)
                passo = math.sin(a + fase) if anim == "walk" else 0.0
                ergue = max(0.0, math.cos(a + fase)) * 0.14 if anim == "walk" else 0.0
                quadril = torax + V((s * 0.095, (i - 1.5) * 0.055, -0.01))
                pe = V((s * math.cos(ang) * alc, torax.y + math.sin(ang) * alc - passo * 0.11, 0.012 + ergue))
                if i == 0 and anim == "cast":
                    pe += V((-s * max(0.0, bote) * 0.14, -max(0.0, bote) * 0.14, max(0.0, bote) * 0.55 + max(0.0, -bote) * 0.30))
                joelho = quadril.lerp(pe, 0.42) + V((0, 0, 0.33 - dor * 0.08))
                if cai > 0:  # as pernas se encolhem por cima do corpo
                    pe = pe.lerp(quadril + V((s * 0.10, (i - 1.5) * 0.07, 0.16)), cai)
                    joelho = joelho.lerp(quadril + V((s * 0.30, (i - 1.5) * 0.12, 0.20)), cai)
                canela = joelho.lerp(pe, 0.55) + V((s * 0.045, 0, 0.02))
                osso(quadril, joelho, 0.040, 0.027, self.casca, 8)
                osso(joelho, canela, 0.027, 0.019, self.pelo, 8)
                osso(canela, pe, 0.019, 0.004, self.casca, 8)
                for k in range(1, 5):
                    q = joelho.lerp(canela, k / 5.0)
                    cone(q, q + V((s * 0.03, 0.01, 0.045)), 0.004, self.pelo, 0.0005, 4)
        frente = torax + V((0, -0.17, 0.0))
        for s, x, zz, r in ((1, .030, .055, .020), (-1, .030, .055, .020), (1, .070, .045, .013), (-1, .070, .045, .013), (1, .022, .090, .010), (-1, .022, .090, .010), (1, .055, .082, .009), (-1, .055, .082, .009)):
            esfera(frente + V((s * x, 0.0 + abs(x) * 0.3, zz)), r, self.olho)
        abre = 0.03 + (0.04 * max(0.0, bote))
        for s in (-1, 1):
            b = frente + V((s * 0.040, -0.005, -0.015))
            m = b + V((s * abre, -0.055, -0.065))
            osso(b, m, 0.030, 0.020, self.casca, 8)
            cone(m, m + V((-s * 0.040, -0.015, -0.085)), 0.017, self.presa, 0.001, 7)
            palpo = frente + V((s * 0.11, 0.03, -0.02))
            osso(palpo, palpo + V((s * 0.02, -0.13, -0.09 + max(0.0, bote) * 0.12)), 0.018, 0.010, self.pelo, 6)


# ---------------------------------------------------------------- cobra
class Cobra:
    def __init__(self, p):
        self.p = p
        self.escama = self._escamas("escamas", p["cor"], p["cor2"])
        self.ventre = self._escamas("ventre", p.get("barriga", "#b8ac6c"), "#6a5c30")
        self.olho = material("olho", p.get("olho", "#ffd000"), 0.2, 3.0)
        self.preto = material("fenda", "#050302", 0.3)
        self.lingua = material("lingua", "#a01018", 0.4)
        self.dente = material("presa", "#ece0c0", 0.3)
        self.boca = material("boca", "#6a0c10", 0.5)

    def _escamas(self, nome, clara, escura):
        m = material(nome, clara, 0.42)
        nt = m.node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        tc = nt.nodes.new("ShaderNodeTexCoord")
        vo = nt.nodes.new("ShaderNodeTexVoronoi")
        vo.inputs["Scale"].default_value = 34.0
        nt.links.new(tc.outputs["Object"], vo.inputs["Vector"])
        rd = nt.nodes.new("ShaderNodeTexNoise")
        rd.inputs["Scale"].default_value = 6.0
        nt.links.new(tc.outputs["Object"], rd.inputs["Vector"])
        soma = nt.nodes.new("ShaderNodeMath")
        soma.operation = "ADD"
        nt.links.new(vo.outputs["Distance"], soma.inputs[0])
        nt.links.new(rd.outputs["Fac"], soma.inputs[1])
        rp = nt.nodes.new("ShaderNodeValToRGB")
        e = rp.color_ramp.elements
        e[0].position, e[0].color = 0.78, lin(escura)
        e[1].position, e[1].color = 1.0, lin(clara)
        nt.links.new(soma.outputs[0], rp.inputs["Fac"])
        nt.links.new(rp.outputs["Color"], b.inputs["Base Color"])
        return m

    def montar(self, anim, u):
        a = u * TAU
        bote = golpe(u) if anim == "cast" else 0.0
        dor = 1.0 - u * 0.5 if anim == "damage" else 0.0
        cai = suave(u) if anim == "death" else 0.0
        fase = a if anim == "walk" else 0.0
        bal = math.sin(a) * 0.025 if anim == "idle" else 0.0
        corpo = []
        N = 34
        for i in range(N):
            t = i / (N - 1.0)  # 0 = pescoço, 1 = ponta da cauda
            r = 0.082 * (1.0 if t < 0.55 else max(0.10, 1.0 - (t - 0.55) / 0.47))
            if t < 0.30:  # a frente erguida
                k = 1.0 - t / 0.30
                alto = (0.52 + max(0.0, -bote) * 0.10 - max(0.0, bote) * 0.30) * (1 - cai)
                y = -0.12 - k * k * (0.04 + max(0.0, bote) * 0.55) + max(0.0, -bote) * 0.14 * k + dor * 0.16 * k
                q = V((bal * k * 3.0, y, r + alto * suave(k)))
            else:
                s = (t - 0.30) / 0.70
                onda = math.sin(s * 8.5 - fase) * (0.19 * min(1.0, s * 3.0))
                q = V((onda, -0.12 + s * 0.85, r))
            corpo.append((q, r))
        carne([corpo], self.escama, 0.014)
        carne([[(p + V((0, -r * 0.45, -r * 0.12)), r * 0.68) for p, r in corpo[:11]]], self.ventre, 0.014)
        topo = corpo[0][0]
        cab = topo + V((0, -0.07 - cai * 0.02, 0.025 * (1 - cai)))
        abre = 0.01 + (0.09 * max(0.0, 1.0 - abs(u - 0.52) * 3.2) if anim == "cast" else 0.035 * cai)
        carne([[(topo, 0.075), (cab, 0.098), (cab + V((0, -0.12, -0.008)), 0.048)]], self.escama, 0.012)
        carne([[(topo + V((0, -0.02, -0.045)), 0.050), (cab + V((0, -0.11, -0.045 - abre)), 0.028)]], self.ventre, 0.011)
        elipse(cab + V((0, -0.07, -0.032 - abre * 0.45)), (0.040, 0.070, 0.008 + abre * 0.3), self.boca)
        for s in (-1, 1):
            o = cab + V((s * 0.068, -0.052, 0.036))
            esfera(o, 0.023, self.olho)
            esfera(o + V((s * 0.013, -0.015, 0)), 0.011, self.preto, (0.45, 0.8, 1.4))
            p = cab + V((s * 0.028, -0.135, -0.030))
            cone(p, p + V((0, -0.006, -0.040 - abre * 0.25)), 0.008, self.dente, 0.0006, 6)
        if anim in ("idle", "cast") and (anim == "cast" or u > 0.4):
            base = cab + V((0, -0.15, -0.030 - abre * 0.5))
            ponta = base + V((0, -0.10, -0.015))
            cone(base, ponta, 0.007, self.lingua, 0.004, 5)
            for s in (-1, 1):
                cone(ponta, ponta + V((s * 0.030, -0.045, -0.006)), 0.004, self.lingua, 0.0005, 5)


# ---------------------------------------------------------------- morcego
class Morcego:
    def __init__(self, p):
        self.p = p
        self.pelo = _ruidoso("pelo", p["cor"], p["cor2"], 34.0, 0.9)
        self.pele = _ruidoso("membrana", p.get("asa", "#4a2c30"), "#140a0c", 12.0, 0.6)
        self.dedo = _ruidoso("dedo", p["cor2"], "#080404", 30.0, 0.5)
        self.olho = material("olho", p.get("olho", "#ff2810"), 0.3, 6.0)
        self.dente = material("dente", "#e8dcc0", 0.35)
        self.boca = material("boca", "#5a080a", 0.5)

    def montar(self, anim, u):
        a = u * TAU
        bote = golpe(u) if anim == "cast" else 0.0
        dor = 1.0 - u * 0.5 if anim == "damage" else 0.0
        cai = suave(u) if anim == "death" else 0.0
        bate = math.sin(a * (1 if anim == "walk" else 1)) if anim in ("idle", "walk") else math.sin(u * TAU * 1.5)
        bate *= (1 - cai)
        z = 0.95 - bate * 0.07 - max(0.0, bote) * 0.28
        z = z * (1 - cai) + 0.12 * cai
        c = V((0, -max(0.0, bote) * 0.32 + dor * 0.14, z))
        carne([[(c + V((0, 0.07, -0.13)), 0.065), (c, 0.125), (c + V((0, -0.06, 0.09)), 0.10)]], self.pelo, 0.012, 0.014, 34.0)
        cab = c + V((0, -0.11, 0.18))
        abre = 0.012 + 0.05 * max(0.0, 1.0 - abs(u - 0.5) * 3.0) if anim == "cast" else 0.014
        carne([[(cab, 0.092), (cab + V((0, -0.075, -0.022)), 0.048)]], self.pelo, 0.010, 0.008, 40.0)
        elipse(cab + V((0, -0.088, -0.052 - abre * 0.4)), (0.034, 0.028, abre), self.boca)
        for s in (-1, 1):
            esfera(cab + V((s * 0.040, -0.082, 0.018)), 0.017, self.olho)
            base = cab + V((s * 0.055, 0.0, 0.060))
            ponta = cab + V((s * 0.150, 0.03, 0.215))
            cone(base, ponta, 0.052, self.pelo, 0.002, 7)
            cone(base + V((0, -0.018, 0.012)), ponta.lerp(base, 0.22) + V((0, -0.018, 0)), 0.027, self.pele, 0.001, 6)
            cone(cab + V((s * 0.019, -0.108, -0.040)), cab + V((s * 0.019, -0.114, -0.082)), 0.008, self.dente, 0.0005, 5)
            # asa: ombro, cotovelo, pulso e quatro dedos com a membrana entre eles
            ang = 0.55 * bate + 0.10
            if cai > 0:
                ang = ang * (1 - cai) - 0.15 * cai

            def asa(x, y, alt):
                d = x
                return c + V((s * (0.09 + d * math.cos(ang * (0.6 + d))), y, 0.06 + d * math.sin(ang * (0.6 + d)) + alt * (1 - cai)))
            ombro = c + V((s * 0.09, 0.0, 0.07))
            cot = asa(0.24, 0.02, 0.10)
            pulso = asa(0.43, -0.03, 0.15)
            pontas = [asa(0.80, 0.04, 0.06), asa(0.70, 0.12, -0.13), asa(0.47, 0.14, -0.23), asa(0.22, 0.14, -0.22)]
            osso(ombro, cot, 0.025, 0.017, self.dedo, 7)
            osso(cot, pulso, 0.017, 0.012, self.dedo, 7)
            cone(pulso, pulso + V((s * 0.02, -0.06, 0.05)), 0.009, self.dente, 0.0005, 5)
            for q in pontas:
                osso(pulso, q, 0.009, 0.002, self.dedo, 6)
            borda = []
            seq = pontas + [c + V((s * 0.07, 0.12, -0.11))]
            for p0, p1 in zip(seq, seq[1:]):
                borda += [p0, p0.lerp(p1, 0.5).lerp(pulso, 0.24)]
            borda.append(seq[-1])
            folha([pulso] + borda, self.pele)
            folha([pulso, borda[-1], ombro, cot], self.pele)
            pe = c + V((s * 0.05, 0.08, -0.20))
            osso(c + V((s * 0.045, 0.07, -0.13)), pe, 0.014, 0.009, self.dedo, 6)


# ---------------------------------------------------------------- slime
class Slime:
    def __init__(self, p):
        self.p = p
        self.gosma = self._gosma(p["cor"], p.get("alfa", 0.62), p.get("luz", 0.12))
        self.osso = _ruidoso("osso", "#e0d4ac", "#7a6038", 30.0)
        self.buraco = material("orbita", "#060403", 0.9)
        self.olho = material("olho", p.get("olho", "#101408"), 0.15, p.get("brilho_olho", 0.0))
        self.bolha = self._gosma(p.get("bolha", "#ffffff"), 0.35, 0.5)
        self.crosta = _ruidoso("crosta", "#2c1008", "#0a0402", 12.0, 0.85)
        self.ouro = material("ouro", "#e8b020", 0.25, 0.2, 0.9)

    def _gosma(self, cor, alfa, luz):
        m = material("gosma", cor, 0.08)
        nt = m.node_tree
        b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        borda = nt.nodes.new("ShaderNodeLayerWeight")
        borda.inputs["Blend"].default_value = 0.4
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs["To Min"].default_value = alfa
        mr.inputs["To Max"].default_value = min(0.97, 0.55 + alfa)
        nt.links.new(borda.outputs["Facing"], mr.inputs["Value"])
        nt.links.new(mr.outputs["Result"], b.inputs["Alpha"])
        b.inputs["Emission Color"].default_value = lin(cor)
        b.inputs["Emission Strength"].default_value = luz
        return m

    def montar(self, anim, u):
        p = self.p
        a = u * TAU
        bote = golpe(u) if anim == "cast" else 0.0
        dor = 1.0 - u * 0.5 if anim == "damage" else 0.0
        cai = suave(u) if anim == "death" else 0.0
        pulo = max(0.0, math.sin(a)) if anim == "walk" else 0.0
        amassa = (math.sin(a) * 0.045 if anim == "idle" else 0.0) + (-0.18 * max(0.0, -math.sin(a)) + 0.16 * pulo if anim == "walk" else 0.0)
        amassa += max(0.0, bote) * 0.28 - max(0.0, -bote) * 0.22 - dor * 0.20
        h = (1.0 + amassa) * (1.0 - 0.82 * cai)
        w = (1.0 - amassa * 0.55) * (1.0 + 0.75 * cai)
        y = -max(0.0, bote) * 0.28 + dor * 0.08
        z0 = pulo * 0.22
        R = 0.36
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1.0)
        from mathutils import noise
        for v in bm.verts:
            n = v.co.normalized()
            onda = noise.noise(n * 2.3 + V((math.sin(a) * 0.35, math.cos(a) * 0.35, 0))) * 0.11
            onda += noise.noise(n * 5.0 + V((0, 0, math.sin(a) * 0.3))) * 0.045
            r = 1.0 + onda
            q = n * r
            if q.z < -0.15:  # assenta no chão, escorrendo pelos lados
                k = min(1.0, (-0.15 - q.z) / 0.75)
                q.x *= 1.0 + 0.28 * k
                q.y *= 1.0 + 0.28 * k
                q.z = -0.15 - (-0.15 - q.z) * 0.38
            v.co = V((q.x * R * w, q.y * R * w + y, (q.z + 0.44) * R * h * 1.2 + z0))
        _objeto("slime", bm, self.gosma)
        meio = V((0, y, 0.22 * h + z0))
        if p.get("magma"):
            random.seed(5)
            for i in range(16):
                ang = random.uniform(0, TAU)
                el = random.uniform(0.15, 1.45)
                n = V((math.cos(ang) * math.cos(el), math.sin(ang) * math.cos(el), math.sin(el)))
                q = V((n.x * R * w, n.y * R * w + y, (n.z * 0.95 + 0.44) * R * h * 1.2 + z0))
                carne([[(q, random.uniform(0.055, 0.105)), (q + V((0.08, 0.03, -0.02)), 0.045)]], self.crosta, 0.012, 0.02, 30.0)
        else:
            # o que sobrou do último que ele engoliu
            cr = meio + V((0.09, -0.02, 0.01 - 0.10 * cai))
            elipse(cr, (0.092, 0.095, 0.088), self.osso)
            elipse(cr + V((0, -0.05, -0.065)), (0.052, 0.045, 0.030), self.osso)
            for s in (-1, 1):
                esfera(cr + V((s * 0.036, -0.083, -0.004)), 0.027, self.buraco)
            for p0, p1 in (((-0.20, 0.04, -0.06), (-0.04, 0.12, 0.05)), ((-0.14, -0.05, 0.08), (-0.18, 0.08, -0.03))):
                osso(meio + V(p0), meio + V(p1), 0.020, 0.020, self.osso, 7)
        random.seed(9)
        for i in range(11):
            q = meio + V((random.uniform(-0.22, 0.22) * w, random.uniform(-0.18, 0.16), (random.uniform(-0.08, 0.20) + (u if anim in LACO else 0) * 0.06) * h))
            esfera(q, random.uniform(0.010, 0.028), self.bolha)
        for s in (-1, 1):
            o = V((s * 0.12 * w, y - 0.345 * w, 0.28 * h + z0))
            elipse(o, (0.052, 0.025, 0.030 * (1 - 0.7 * cai) * (1 - 0.5 * dor)), self.buraco if p.get("magma") else self.olho)
            if p.get("brilho_olho"):
                esfera(o + V((0, -0.015, 0)), 0.020, self.olho)
        boca = V((0, y - 0.365 * w, 0.155 * h + z0))
        elipse(boca, (0.085, 0.022, 0.012 + 0.07 * max(0.0, bote)), self.buraco)
        if p.get("coroa"):
            c = V((0, y, 0.66 * h + z0 - 0.06 - 0.20 * cai))
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=False, segments=20, radius1=0.13, radius2=0.145, depth=0.075)
            aro = _objeto("aro", bm, self.ouro)
            aro.location = c
            for i in range(7):
                ang = i / 7 * TAU
                q = c + V((math.cos(ang) * 0.14, math.sin(ang) * 0.14, 0.03))
                cone(q, q + V((math.cos(ang) * 0.02, math.sin(ang) * 0.02, 0.095)), 0.030, self.ouro, 0.001, 6)
            esfera(c + V((0, -0.145, 0)), 0.026, material("rubi", "#e01020", 0.15, 1.5))


TIPOS = {"quadrupede": Quadrupede, "aranha": Aranha, "cobra": Cobra, "morcego": Morcego, "slime": Slime}


# ---------------------------------------------------------------- cena e folhas
def montar_cena(S):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for tipo in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = tipo
        except TypeError:
            continue
        prefs.get_devices()
        for dv in prefs.devices:
            dv.use = dv.type != "CPU"
        sc.cycles.device = "GPU"
        break
    sc.cycles.samples = 32
    sc.cycles.use_denoising = True
    try:
        sc.cycles.denoiser = "OPTIX"
    except TypeError:
        pass
    sc.cycles.transparent_max_bounces = 24
    sc.render.film_transparent = True
    sc.render.resolution_x = S
    sc.render.resolution_y = S
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    vt = [i.identifier for i in bpy.types.ColorManagedViewSettings.bl_rna.properties["view_transform"].enum_items]
    try:
        sc.view_settings.view_transform = "Filmic" if "Filmic" in vt else "AgX"
    except TypeError:
        sc.view_settings.view_transform = "AgX"
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = S / PXM
    cam = bpy.data.objects.new("cam", cd)
    sc.collection.objects.link(cam)
    el = math.radians(30)
    D = 16.0
    cam.location = (0, -D * math.cos(el), D * math.sin(el) + 0.75)
    cam.rotation_euler = (math.radians(90) - el, 0, 0)
    sc.camera = cam

    def lamp(name, energy, color, rot, size):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(size)
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(lo)
    lamp("principal", 3.8, (1.0, 0.86, 0.68), (50, 0, -55), 6)
    lamp("contraluz", 4.2, (0.55, 0.65, 1.0), (60, 0, 150), 4)
    lamp("preench", 0.8, (0.75, 0.68, 0.62), (70, 0, 40), 30)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.35, 0.36, 0.4, 1)
    bg.inputs[1].default_value = 0.45
    sc.world = world
    return cam


def fazer(nome, spec):
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    S = int(spec.get("quadro", 360) * FATOR) // 4 * 4
    cam = montar_cena(S)
    bicho = TIPOS[spec["tipo"]](spec)
    fixos = set(bpy.data.objects)
    piv = bpy.data.objects.new("pivo", None)
    sc.collection.objects.link(piv)
    fixos.add(piv)
    from bpy_extras.object_utils import world_to_camera_view
    bpy.context.view_layer.update()
    pe = world_to_camera_view(sc, cam, V((0, 0, 0)))
    pe = [round(pe.x * S, 1), round((1 - pe.y) * S, 1)]
    tmp = os.path.join(TEMP, nome)
    os.makedirs(tmp, exist_ok=True)
    arqs = {}
    amostra = {"idle": 0, "walk": 2, "cast": 3, "damage": 0, "death": 4}
    for anim, n in QUADROS.items():
        for k in ([amostra[anim]] if PREVIA else range(n)):
            u = k / n if anim in LACO else k / max(1, n - 1)
            for o in list(bpy.data.objects):
                if o not in fixos:
                    bpy.data.objects.remove(o)
            for me in list(bpy.data.meshes):
                if me.users == 0:
                    bpy.data.meshes.remove(me)
            bicho.montar(anim, u)
            bpy.context.view_layer.update()
            esc = float(spec.get("escala", 1.0))
            for o in list(sc.objects):
                if o not in fixos and o.parent is None:
                    o.parent = piv
            piv.scale = (esc, esc, esc)
            for d in (["S", "E"] if PREVIA else DIRS):
                a = DIRS.index(d) * math.pi / 4.0
                gx, gy = math.cos(a), math.sin(a) * 2.0
                piv.rotation_euler = (0, 0, math.atan2(-gy, gx) + math.pi / 2.0)
                arq = os.path.join(tmp, "%s_%s_%02d.png" % (anim, d, 0 if PREVIA else k))
                sc.render.filepath = arq
                bpy.ops.render.render(write_still=True)
                arqs[(anim, d, k)] = arq
    if PREVIA:
        print("PREVIA", nome, flush=True)
        return
    dst = os.path.join(DESTINO, nome)
    os.makedirs(dst, exist_ok=True)
    saida = {"tamanho": S, "pe_quadro": pe, "anims": {}, "escala": round(0.47 * (256 / 2.6) / PXM, 3), "sombra": spec.get("sombra", [22, 9])}
    for anim, n in QUADROS.items():
        fr = {}
        x0, y0, x1, y1 = S, S, 0, 0
        for d in DIRS:
            for kk in range(n):
                im = bpy.data.images.load(arqs[(anim, d, kk)])
                px = np.empty(S * S * 4, dtype=np.float32)
                im.pixels.foreach_get(px)
                px = px.reshape(S, S, 4)[::-1]
                bpy.data.images.remove(im)
                fr[(d, kk)] = px
                ys, xs = np.nonzero(px[:, :, 3] > 0.03)
                if len(xs):
                    x0, x1 = min(x0, xs.min()), max(x1, xs.max())
                    y0, y1 = min(y0, ys.min()), max(y1, ys.max())
                    if xs.min() == 0 or ys.min() == 0 or xs.max() == S - 1 or ys.max() == S - 1:
                        print("CORTADO", nome, anim, d, kk, flush=True)
        x0, y0 = max(0, x0 - 2), max(0, y0 - 2)
        x1, y1 = min(S - 1, x1 + 2), min(S - 1, y1 + 2)
        fw, fh = int(x1 - x0 + 1), int(y1 - y0 + 1)
        atlas = np.zeros((fh * 8, fw * n, 4), dtype=np.float32)
        for di, d in enumerate(DIRS):
            for kk in range(n):
                atlas[di * fh:(di + 1) * fh, kk * fw:(kk + 1) * fw] = fr[(d, kk)][y0:y1 + 1, x0:x1 + 1]
        h_, w_ = atlas.shape[:2]
        im = bpy.data.images.new(anim, w_, h_, alpha=True)
        im.pixels.foreach_set(atlas[::-1].ravel())
        im.file_format = "WEBP"
        im.save(filepath=os.path.join(dst, anim + ".webp"), quality=int(spec.get("qualidade", 86)))
        bpy.data.images.remove(im)
        saida["anims"][anim] = {"n": n, "quadro": [fw, fh], "pe": [round(pe[0] - int(x0), 1), round(pe[1] - int(y0), 1)]}
    json.dump(saida, open(os.path.join(dst, "sprites.json"), "w"))
    print("FEITO", nome, "%.0fs" % (time.time() - t0), flush=True)


falhas = []
for nome, spec in CFG["bichos"].items():
    if SO and nome not in SO:
        continue
    try:
        fazer(nome, spec)
    except Exception as e:
        import traceback
        traceback.print_exc()
        falhas.append(nome)
        print("FALHA", nome, e, flush=True)
print("FIM falhas:", falhas, flush=True)
