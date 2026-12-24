# Peças 3D infernais das magias do Necromancer (níveis 72 a 120 e primordiais), na câmera 2:1 do jogo.
# uso: blender -b --factory-startup --python necro_pecas2.py -- <pasta> <grupo>[,<grupo>] [teste]     depois: python necro_pecas2.py <pasta> <pasta das folhas>
# "teste" desenha só algumas imagens de cada grupo. As funções de base (material de osso, tubo, luz, foto) vêm de necro_pecas.py.
import sys, os, math, random
TOM = {"vertebra": (.92, 1.10, .88), "mare": (.60, .60, .60)}
FOLHAS = {"manto": (288, 240, 6, 8), "coracao": (192, 224, 8, 1), "vertebra": (144, 144, 16, 2), "mare": (224, 176, 4, 16), "olho": (384, 288, 8, 2), "boca": (288, 176, 8, 1),
          "lapide": (144, 176, 6, 1), "foice": (512, 288, 12, 2), "carruagem": (448, 352, 8, 8), "lua": (512, 512, 1, 1), "coracaog": (416, 448, 8, 1), "obsidiana": (160, 160, 16, 1),
          "dragao": (480, 400, 8, 8), "trono": (320, 352, 8, 1), "colosso": (400, 400, 12, 8)}     # larg, alt, colunas, linhas
AQUI = os.path.dirname(os.path.abspath(__file__))
try:
    import bpy
except ImportError:
    from PIL import Image
    for n, (w, a, c, l) in FOLHAS.items():
        if not os.path.exists(os.path.join(sys.argv[1], "%s_00_00.png" % n)): continue
        s = Image.new("RGBA", (w * c, a * l)); falta = 0
        for i in range(l):
            for j in range(c):
                p = os.path.join(sys.argv[1], "%s_%02d_%02d.png" % (n, i, j))
                if os.path.exists(p): s.paste(Image.open(p).convert("RGBA"), (j * w, i * a))
                else: falta += 1
        if n in TOM:                                               # acerto de cor (vermelho, verde, azul) sem mexer nas luzes
            r, g, b, al = s.split(); s = Image.merge("RGBA", [x.point(lambda v, k=k: min(255, int(v * k))) for x, k in zip((r, g, b), TOM[n])] + [al])
        s.save(os.path.join(sys.argv[2], n + ".webp"), quality=90); print(n, s.size, "faltam %d" % falta if falta else "")
    sys.exit()
TESTE = "teste" in sys.argv; minhas = dict(FOLHAS); arg_ = sys.argv[sys.argv.index("--") + 1:]; MEUS = arg_[1].split(",")
fonte2 = open(os.path.join(AQUI, "necro_pecas.py"), encoding="utf-8").read()
def trecho(a, b): i = fonte2.index(a); return fonte2[i:fonte2.index(b, i)]
base = trecho("import numpy as np", 'if "cranio" in GRUPOS:').replace("AQUI = os.path.dirname(os.path.abspath(__file__)); ", "").replace('"()"', '\'("OPTIX", "CUDA")\'')
exec(base); exec(trecho("def fosco(", 'if "corvo"')); exec(trecho("def prisma(", 'if "casulo"'))
FOLHAS = minhas; GRUPOS = MEUS; sc.cycles.samples = 48
no = lambda m: next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
def sai(c): return next(o for o in c.outputs if o.type in ("RGBA", "VALUE"))
def pele(nome, c0, c1, esc, rug, relevo=.5, dist=.012, brilho=None, forca=0.0, metal=0.0, verniz=0.0, p0=.36, p1=.66):
    """material com duas cores misturadas por ruído, relevo do mesmo ruído e sujeira nos cantos"""
    m = fosco(nome, c0, rug, brilho, forca); t = m.node_tree; l = t.links; b = no(m); b.inputs["Metallic"].default_value = metal
    if "Coat Weight" in b.inputs: b.inputs["Coat Weight"].default_value = verniz; b.inputs["Coat Roughness"].default_value = .08
    co = t.nodes.new("ShaderNodeTexCoord"); r = t.nodes.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = esc; r.inputs["Detail"].default_value = 7; l.new(co.outputs["Object"], r.inputs["Vector"])
    c = t.nodes.new("ShaderNodeValToRGB"); c.color_ramp.elements[0].position = p0; c.color_ramp.elements[0].color = (*c0, 1); c.color_ramp.elements[1].position = p1; c.color_ramp.elements[1].color = (*c1, 1); l.new(r.outputs[0], c.inputs[0])
    ao = t.nodes.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .08; mx = t.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; en = [i for i in mx.inputs if i.type == "RGBA"]
    en[0].default_value = (c0[0] * .15, c0[1] * .15, c0[2] * .15, 1); l.new(ao.outputs["AO"], mx.inputs[0]); l.new(c.outputs[0], en[1]); l.new(next(o for o in mx.outputs if o.type == "RGBA"), b.inputs["Base Color"])
    bp = t.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = relevo; bp.inputs["Distance"].default_value = dist; l.new(r.outputs[0], bp.inputs["Height"]); l.new(bp.outputs[0], b.inputs["Normal"]); return m
CARNE = pele("carne", (.050, .002, .004), (.40, .026, .024), 9, .24, .8, .02, verniz=.8)
SANGUE = pele("sangue_", (.11, .0, .003), (.40, .003, .008), 5, .08, .5, .02, (.45, .0, .005), .20, verniz=1.0)
FERRO = pele("ferro_", (.030, .024, .028), (.16, .125, .12), 14, .36, .7, .01, metal=.85)
COURO = pele("couro", (.010, .004, .010), (.085, .022, .038), 7, .42, .9, .012, verniz=.25)
PEDRA = pele("pedra_", (.040, .038, .046), (.23, .215, .22), 8, .85, 1.0, .02)
BRASA = fosco("brasa", (.9, .10, .02), .5, (1.0, .17, .03), 2.3)
OSSO2 = pele("osso_velho", (.10, .055, .035), (.60, .48, .32), 11, .5, .8, .012)
def grade(nome, F, nu, nv, mat, pai=None, fura=None):
    """superfície a partir de F(u, v), u e v de 0 a 1"""
    vs = [F(i / (nu - 1), j / (nv - 1)) for i in range(nu) for j in range(nv)]
    fs = [(i * nv + j, i * nv + j + 1, (i + 1) * nv + j + 1, (i + 1) * nv + j) for i in range(nu - 1) for j in range(nv - 1) if fura is None or not fura(i / (nu - 1), j / (nv - 1))]
    return malha(nome, vs, fs, mat, pai)
def linha(a, b, n, arco=(0, 0, 0)): a, b, c = V(a), V(b), V(arco); return [a.lerp(b, i / (n - 1)) + c * math.sin(3.14159 * i / (n - 1)) for i in range(n)]
def ponta(a, b, r, mat, pai, arco=(0, 0, 0), n=12, rug=.06, chato=.8): return tubo("ponta", linha(a, b, n, arco), [r * (1 - i / (n - 1)) ** .75 + .0008 for i in range(n)], mat, pai, S=12, rug=rug, chato=chato)
def bola(c, r, mat, pai, rug=.1, esc=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, radius=1); o = bpy.context.object; o.data.materials.append(mat); o.parent = pai
    for v in o.data.vertices: d = v.co.normalized(); k = 1 + rug * noise.noise(d * 2.4 + V(c) * 9); v.co = V((d.x * r * k * esc[0] + c[0], d.y * r * k * esc[1] + c[1], d.z * r * k * esc[2] + c[2]))
    for p in o.data.polygons: p.use_smooth = True
    return o
_cav = []
def caveira(pai, onde=(0, 0, 0), k=1.0, giro=(0, 0, 0), mat=None):
    """a caveira esculpida do Ceifador (olha para -Y), com chifres só se pedirem"""
    if not _cav:
        argv = sys.argv; tmp = os.path.join(SAIDA, "caveira_%s.npz" % os.getpid()); sys.argv = ["x", "--", tmp]; exec(open(os.path.join(AQUI, "ceifador_caveira.py"), encoding="utf-8").read(), {"__name__": "c"}); sys.argv = argv; z = np.load(tmp); _cav.extend([z["v"].copy(), z["f"].copy()]); z.close(); os.remove(tmp)
    o = malha("caveira", _cav[0], _cav[1], mat or MAT, pai); o.location = onde; o.scale = (k, k, k); o.rotation_euler = giro; return o
def pula(n, l, c): return os.path.exists(os.path.join(SAIDA, "%s_%02d_%02d.png" % (n, l, c)))       # retoma de onde parou
def foto(n, l, c, so=None):
    if TESTE and so is not None and (l, c) not in so: return
    if not pula(n, l, c): tira_foto(n, l, c)
def infernal():
    """luz de baixo em brasa e contraluz violeta: o clima das peças grandes"""
    luz("AREA", 60, (1, .22, .06), (0, -1.4, -1.2), 1.4); luz("AREA", 150, (.50, .22, 1), (0, 2.8, 1.8), 1.0)

if "manto" in GRUPOS:                                             # asas de demônio rasgadas, abertas nas costas: 8 direções (sentido do jogo) x 6 quadros de batida
    infernal(); mira(.74, 2.62)
    def asa(s, fa, e):
        ab = math.sin(fa); sobe = .10 * ab; fecha = .10 * math.cos(fa - .5)
        omb = V((s * .07, -.10, .60)); cot = V((s * (.40 - .05 * ab), -.26, .98 + sobe)); pul = V((s * (.78 - .05 * ab), -.18 + fecha, 1.16 + sobe * 2.0)); dedos = []
        for k, (x, z, y) in enumerate(((1.10, .98, .02), (1.02, .52, .04), (.72, .20, .00), (.40, .12, -.08))): dedos.append(linha(pul, (s * (x - .04 * ab), -.20 + y + fecha * 1.5, z + sobe * (2.2 - .4 * k)), 16, (s * .06, -.03, .10 - .02 * k)))
        dedos.append(linha(omb, (s * .12, -.16, .10 + sobe), 16, (s * .05, -.05, 0)))
        tubo("braco", linha(omb, cot, 14, (0, -.03, .03)), [.050 * (1 + .35 * math.cos(6.28 * i / 13)) for i in range(14)], COURO, e, S=14, rug=.22); tubo("ante", linha(cot, pul, 14, (0, 0, .03)), [.040 * (1 + .30 * math.cos(6.28 * i / 13)) for i in range(14)], COURO, e, S=14, rug=.2)
        ponta(pul, pul + V((s * .05, -.03, .24)), .036, MAT, e, (s * .05, 0, 0)); ponta(cot, cot + V((-s * .02, -.10, .14)), .028, MAT, e, (0, -.03, 0))
        for k in range(4): tubo("dedo", dedos[k], [.020 * (1 - .75 * i / 15) + .003 for i in range(16)], COURO, e, S=10, rug=.15); f = dedos[k][-1]; ponta(f, f + (dedos[k][-1] - dedos[k][-3]) * 1.0 + V((0, 0, -.03)), .012, MAT, e)
        for k in range(4):
            A, B = dedos[k], dedos[k + 1]
            def F(u, v, A=A, B=B, k=k):
                fim = 1 - .30 * math.sin(3.14159 * v) ** .8 - .16 * max(0, noise.noise(V((v * 7 + k * 5, s * 3, 1)))) * math.sin(3.14159 * v)
                q = u * fim * 15; i = min(14, int(q)); w = q - i; a = A[i].lerp(A[i + 1], w); b = B[i].lerp(B[i + 1], w); p = a.lerp(b, v)
                if k == 3: p = a.lerp(b, v)
                return p + V((0, -.09 * math.sin(3.14159 * v) * u - .012 * noise.noise(p * 16), 0))
            grade("pele", F, 30, 18, COURO, e, lambda u, v, k=k: u > .45 and .08 < v < .92 and noise.noise(V((u * 6 + k * 3, v * 5, s * 2))) > .44)
    for q in range(6):
        e = vazio("eixo"); fa = 6.28319 * q / 6
        for s in (-1, 1): asa(s, fa, e)
        for d in range(8): e.rotation_euler = (0, 0, math.radians(-d * 45 - 90)); foto("manto", d, q, [(2, 0), (6, 3), (0, 1), (1, 4)])
        some(e)

def musculo(pai, bate, mat, sem=0):
    """coração de verdade: ventrículos, átrios, veias grossas saltadas; bate de 0 (solto) a 1 (contraído)"""
    k = 1 - .13 * bate
    def F(u, v):
        a = 6.28319 * v; z = .30 - .62 * u; r = .27 * math.sin(3.14159 * min(1, .10 + u * .90) ** .72) ** .75 * (1 - .10 * u); d = V((math.cos(a) * r * 1.12, math.sin(a) * r * .86, z)); d.x += -.10 * u * u + .03 * math.sin(a * 2) * (1 - u)
        fen = math.exp(-((math.sin(a - .9 + u * 1.2)) / .16) ** 2) * (math.cos(a - .9 + u * 1.2) < 0); n = noise.noise(d * 5 + V((sem, 0, 0))) * .035 + noise.noise(d * 13) * .012
        f = 1 + (n - .045 * fen) / max(.08, r); return V((d.x * f * k, d.y * f * k, d.z * (1 - .06 * bate)))
    grade("ventre", F, 60, 64, mat, pai)
    for x, y, z, r in ((-.17, -.05, .26, .115), (.17, -.03, .27, .125), (.03, .07, .31, .13)): bola((x * k, y, z), r * (1 + .10 * bate), mat, pai, .35, (1.15, .9, .85))
    for P, r in ((linha((.02, 0, .28), (-.20, .03, .52), 16, (.17, 0, .22)), .062), (linha((-.06, -.06, .28), (.20, -.02, .56), 14, (-.05, -.02, .08)), .050), (linha((.15, .02, .30), (.26, .06, .55), 12, (.02, 0, 0)), .044), (linha((-.16, .02, .28), (-.30, .02, .42), 10, (-.02, 0, .03)), .036)):
        n = len(P); tubo("arteria", P, [r * (1 + .10 * bate + .08 * math.sin(i * 1.9)) for i in range(n)], mat, pai, S=18, rug=.14); d = (P[-1] - P[-2]).normalized(); tubo("corte", [P[-1] - d * .005, P[-1] + d * .012, P[-1] + d * .013], [r * 1.12, r * 1.04, r * .1], SANGUE, pai, S=18, rug=.25)
    R = random.Random(4 + sem)
    for i in range(13):                                           # veias saltadas descendo
        a = R.random() * 6.28; P = [F(.12 + .74 * j / 23, (a + .55 * math.sin(j * .30 + i) + j * .02) / 6.28319) * 1.022 for j in range(24)]; tubo("veia", P, [(.017 if i % 3 else .024) * (1 - .75 * j / 23) + .002 for j in range(24)], SANGUE, pai, S=8, rug=.2)
    return F

if "coracao" in GRUPOS:                                           # Marca Rubra: coração arrancado, coroado de espinhos de osso e atravessado por cravos; coluna = batida
    infernal(); luz("AREA", 40, (1, .6, .5), (-1, -2.4, 1.2), .4); mira(.10, 1.36); cam.rotation_euler = (math.radians(74), 0, 0); cam.location = V((0, -8 * math.sin(math.radians(74)), 8 * math.cos(math.radians(74)) + .10))
    for q in range(8):
        ba = (0, .55, 1, .75, .30, .55, .30, .10)[q]; e = vazio("eixo"); F = musculo(e, ba, CARNE); R = random.Random(9)
        P = [F(.30 + .05 * math.sin(i * .9), i / 48) * 1.10 for i in range(49)]; tubo("coroa", P, [.020] * 49, OSSO2, e, S=10, rug=.3)
        for i in range(0, 48, 3): d = V((P[i].x, P[i].y, 0)).normalized(); ponta(P[i], P[i] + d * (.08 + .07 * R.random()) + V((0, 0, .10 * (R.random() - .35))), .017, OSSO2, e)
        for a, u, c in ((-1.9, .55, .30), (-.9, .42, .26), (2.6, .50, .26)):
            p = F(u, (a % 6.28319) / 6.28319); d = V((p.x, p.y, .10)).normalized(); ponta(p + d * c, p - d * .10, .026, FERRO, e, n=8); tubo("cabeca", [p + d * (c - .01), p + d * c, p + d * (c + .025), p + d * (c + .03)], [.03, .055, .052, .01], FERRO, e, S=8, rug=.1)
        foto("coracao", 0, q, [(0, 0), (0, 2)]); some(e)

if "vertebra" in GRUPOS:                                          # Muralha de Ossos: trecho de espinha com costelas em lâmina (linha 0) e com caveira cravada (linha 1); coluna = direção em que corre
    infernal(); mira(.0, 1.10); [setattr(o.data, "energy", o.data.energy * .75) for o in bpy.data.objects if o.type == "LIGHT"]
    for l in range(2):
        e = vazio("eixo"); R = random.Random(3 + l)
        for k in (-1, 0, 1):
            y = k * .21; tubo("corpo", linha((0, y - .085, 0), (0, y + .085, 0), 14), [.105 * (.82 + .30 * abs(i / 13 * 2 - 1) ** 2) * (.55 if i in (0, 13) else 1) for i in range(14)], OSSO2, e, S=20, rug=.22, chato=.85); bola((0, y + .105, 0), .078, CARNE, e, .2, (1, .5, .9))
            ponta((0, y, .07), (0, y - .10, .40 + .05 * R.random()), .050, OSSO2, e, (0, -.05, 0), chato=.45)
            for s in (-1, 1):
                ponta((s * .07, y, .04), (s * .27, y - .06, .16), .040, OSSO2, e, chato=.6)
                P = [V((s * (.08 + .34 * math.sin(i / 21 * 2.0)), y - .10 * i / 21, -.02 + .10 * math.sin(i / 21 * 3.1) - .34 * (i / 21) ** 2)) for i in range(22)]; tubo("lamina", P, [.036 * (1 - i / 21) ** .55 + .001 for i in range(22)], OSSO2, e, S=12, rug=.10, chato=.55)
        if l == 1: caveira(e, (0, 0, .24), 1.55, (math.radians(-12), 0, math.radians(90)))
        for d in range(16): e.rotation_euler = (0, 0, math.radians(d * 22.5 - 90)); foto("vertebra", l, d, [(0, 0), (0, 3), (1, 12), (1, 6)])
        some(e)

if "mare" in GRUPOS:                                              # Maré Rubra: trecho da crista de sangue que quebra para fora; linha = para onde avança, coluna = movimento em ciclo
    luz("AREA", 160, (1, .72, .62), (-1.6, -2.4, 3.0), .5); luz("AREA", 90, (1, .25, .15), (0, 2.8, 1.8), 1.2); mira(.20, 1.62); [setattr(o.data, "color", (1, .30, .22)) for o in bpy.data.objects if o.type == "LIGHT" and o.data.color[2] > .9]
    for q in range(4):
        fa = 6.28319 * q / 4; e = vazio("eixo"); of = V((math.cos(fa) * .35, math.sin(fa) * .35, 0))
        def F(u, v):
            x = (v - .5) * 1.36; lado = math.sin(3.14159 * min(1, max(0, v))) ** .55; h = lado * (.52 + .20 * noise.noise(V((x * 2.6, 3, 1)) + of) + .10 * noise.noise(V((x * 7, 1, 4)) + of * 1.5))
            if u < .55: t = u / .55; y = -.02 - .44 * lado * (1 - t); z = h * t ** 1.8                        # costas da onda
            else: t = (u - .55) / .45; a = 1.5708 - t * 3.9; r = h * .30 * (1 - .28 * t); y = -.02 + math.cos(a) * r; z = h * .70 + math.sin(a) * r        # a crista enrola
            p = V((x, y, z)); n = noise.noise(p * 5 + of) * .050 + noise.noise(p * 12 + of * 2) * .022; dedo = max(0, noise.noise(V((x * 9, 2, 8)) + of)) * .16 * max(0, (u - .72) / .28) * lado
            return p + V((0, n + dedo * .9, n - dedo * .7)) * (.25 + .75 * lado)
        o = grade("onda", F, 64, 70, SANGUE, e); s_ = o.modifiers.new("s", "SOLIDIFY"); s_.thickness = .02; R = random.Random(q)
        for i in range(26): x = (R.random() - .5) * 1.25; z = .25 + .50 * R.random(); bola((x, .16 + .34 * R.random(), z), .010 + .022 * R.random() ** 2, SANGUE, e, .3, (1, 1.3, 1))
        for d in range(16): e.rotation_euler = (0, 0, math.radians(d * 22.5 - 90)); foto("mare", d, q, [(12, 0), (0, 1), (4, 2), (14, 0)])
        some(e)

if "olho" in GRUPOS:                                              # Olho do Vazio: linha 0 as pálpebras se abrem; linha 1 aberto, olhando para 8 lados do chão
    infernal(); luz("AREA", 90, (1, .85, .75), (-1.2, -3, 2.4), .5); mira(0, 2.05); PALP = pele("palpebra", (.035, .006, .010), (.24, .040, .040), 7, .38, 1.0, .03, verniz=.4)
    def globo(pai, az, al):
        NU, NV = 150, 220; vs, cs, fs = [], [], []
        for i in range(NU):
            th = 3.14159 * i / (NU - 1)                            # 0 = centro da pupila
            for j in range(NV):
                ph = 6.28319 * j / NV; d = V((math.sin(th) * math.cos(ph), -math.cos(th), math.sin(th) * math.sin(ph))); g = math.degrees(th); fi = noise.noise(V((math.cos(ph) * 9, math.sin(ph) * 9, g * .05))) + .6 * noise.noise(V((math.cos(ph) * 26, math.sin(ph) * 26, g * .08))); x, z = d.x, d.z
                fenda = abs(x) / (.052 * math.sqrt(max(0, 1 - (z / .40) ** 2)) + 1e-6) if abs(z) < .40 else 9
                if g < 36:
                    t = g / 36; c = V((1.0, .62, .10)).lerp(V((.95, .10, .01)), min(1, max(0, t * 1.5 - .1 + fi * .35))).lerp(V((.10, .0, .01)), max(0, (t - .74) / .26) ** 1.4) * (.75 + .9 * fi); em = max(0, 1.1 - t)
                    if fenda < 1.25: k = min(1, max(0, (fenda - 1) / .25)); c = c * k; em *= k
                else:
                    ve = abs(noise.noise(d * 3.2 + V((3, 0, 0))) + .5 * noise.noise(d * 8)); v2 = max(0, 1 - ve * 9) + .5 * max(0, 1 - abs(noise.noise(d * 9 + V((0, 5, 0)))) * 10); c = V((.62, .50, .36)).lerp(V((.50, .02, .015)), min(1, v2 * .9 + max(0, (g - 62) / 40))); em = 0
                    if g < 40: c = c * ((g - 36) / 4 * .8 + .1)
                rel = 1 + (.035 * math.exp(-(g / 26) ** 2)) + .004 * fi * (g < 36)
                vs.append(d * .50 * rel); cs.append((max(0, c.x), max(0, c.y), max(0, c.z), em))
        for i in range(NU - 1):
            for j in range(NV): fs.append((i * NV + j, i * NV + (j + 1) % NV, (i + 1) * NV + (j + 1) % NV, (i + 1) * NV + j))
        o = malha("globo", vs, fs, GLOBO, pai); at = o.data.color_attributes.new("cor", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", [x for c in cs for x in c]); o.rotation_euler = (al, 0, az); return o
    GLOBO = fosco("globo", (1, 1, 1), .10, (1, 1, 1), 0); t = GLOBO.node_tree; b = no(GLOBO); a = t.nodes.new("ShaderNodeVertexColor"); a.layer_name = "cor"; t.links.new(a.outputs["Color"], b.inputs["Base Color"]); t.links.new(a.outputs["Color"], b.inputs["Emission Color"]); mu = t.nodes.new("ShaderNodeMath"); mu.operation = "MULTIPLY"; mu.inputs[1].default_value = 1.5; t.links.new(a.outputs["Alpha"], mu.inputs[0]); t.links.new(mu.outputs[0], b.inputs["Emission Strength"])
    if "Coat Weight" in b.inputs: b.inputs["Coat Weight"].default_value = 1
    def olho(ab, az, al):
        e = vazio("eixo"); e.rotation_euler = (math.radians(-22), 0, 0); globo(e, az, al); R = random.Random(5)
        for s in (1, -1):                                          # pálpebra de cima e de baixo, com dentes no lugar dos cílios
            borda = lambda v, s=s: s * ((.80 if s > 0 else .62) * ab * math.sin(3.14159 * v) ** .75) - .02
            def F(u, v, s=s):
                x = (v - .5) * 2; ph = x * 1.42; z0 = borda(v); zt = s * 1.62; z = z0 + (zt - z0) * u; r = .555 + .055 * math.sin(3.14159 * min(1, u * 3)) + .10 * u; p = V((math.sin(ph) * math.cos(z) * r * 1.10, -math.cos(ph) * math.cos(z) * r, math.sin(z) * r)); rg = .030 * math.sin(u * 26 + 2 * noise.noise(p * 4)) * u + .035 * noise.noise(p * 7); return p * (1 + rg)
            grade("palpebra", F, 40, 80, PALP, e); P = [F(0, .02 + .96 * i / 39) * 1.01 for i in range(40)]; tubo("beira", P, [.034 * (.5 + .5 * math.sin(3.14159 * i / 39)) for i in range(40)], CARNE, e, S=12, rug=.3)
            for i in range(3, 37, 2): p = P[i]; c = (.13 + .08 * R.random()) * (.55 + .45 * math.sin(3.14159 * i / 39)); ponta(p + V((0, -.005, s * .012)), p + V((p.x * .10, -.05, -s * c * (.25 + .75 * ab) + s * .03)), .021, OSSO2, e, (0, -.05, 0))
        for i in range(26):                                        # tendões e nervos que se perdem no escuro
            a = 6.28319 * (i + .5 * R.random()) / 26; c = .34 + .30 * R.random(); o_ = V((math.cos(a) * .60, .05 + .1 * R.random(), math.sin(a) * .50)); f = V((math.cos(a + .25 * (R.random() - .5)) * (.60 + c), .10, math.sin(a) * (.42 + c * .55))); tubo("nervo", linha(o_, f, 18, (.10 * (R.random() - .5), -.06, .12 * (R.random() - .5))), [(.052 if i % 2 else .034) * (1 - j / 17) ** .8 + .001 for j in range(18)], PALP if i % 3 else CARNE, e, S=10, rug=.35)
        return e
    for q in range(8): e = olho((q / 7) ** .8, 0, math.radians(4)); foto("olho", 0, q, [(0, 1), (0, 4)]); some(e)
    for d in range(8): a = d * math.pi / 4; e = olho(1, -math.cos(a) * -.42, math.radians(4) + math.sin(a) * .30); foto("olho", 1, d, [(1, 0), (1, 2)]); some(e)

if "boca" in GRUPOS:                                              # bocarra no chão: gengiva viva, três fileiras de dentes, goela escura; coluna = abertura
    infernal(); mira(.04, 1.46); sc.cycles.samples = 40; GOELA = fosco("goela", (.002, .0, .0), 1, (.30, .006, .002), .05, spec=0); FURO = bpy.data.materials.new("furo"); FURO.use_nodes = True; FURO.node_tree.nodes.clear(); h_ = FURO.node_tree.nodes.new("ShaderNodeHoldout"); s_ = FURO.node_tree.nodes.new("ShaderNodeOutputMaterial"); FURO.node_tree.links.new(h_.outputs[0], s_.inputs[0])
    for q in range(8):
        ab = (.06, .22, .42, .62, .80, .92, 1, .97)[q]; e = vazio("eixo"); R = random.Random(2); rx = .50; ry = .50 * ab ** .85 + .02
        grade("goela", lambda u, v: V((math.cos(6.28319 * v) * rx * (1 - u) * 1.02, math.sin(6.28319 * v) * ry * (1 - u) * 1.02, -.42 * math.sin(u * 1.57))), 20, 64, GOELA, e)
        grade("chao", lambda u, v: V((math.cos(6.28319 * v) * (rx * 1.04 + 2 * u), math.sin(6.28319 * v) * (ry * 1.04 + .02 + 2 * u), -.012)), 2, 96, FURO, e)
        for r_, z, g in ((1.02, .035, .092), (1.17, .010, .062)): P = [V((math.cos(6.28319 * i / 72) * (rx * r_ + .03), math.sin(6.28319 * i / 72) * (ry * r_ + .03 * (r_ > 1.1)), z + .020 * math.sin(i * .9) + .03 * abs(math.sin(6.28319 * i / 72)))) for i in range(73)]; tubo("labio", P, [g * (1 + .25 * noise.noise(p * 6)) for p in P], CARNE, e, S=16, rug=.30)
        for f, (n, rr, c, inc) in enumerate(((30, .98, .25, .20), (24, .82, .20, .34), (16, .62, .15, .4))):
            for i in range(n):
                a = 6.28319 * (i + .5 * (f % 2) + .3 * (R.random() - .5)) / n; b_ = V((math.cos(a) * rx * rr, math.sin(a) * ry * rr, .05 - .13 * f)); cc = c * (.7 + .6 * R.random()); d = V((-math.cos(a) * inc * (1.2 - ab * .5), -math.sin(a) * inc * (1.2 - ab * .5) * max(ab, .3), 1)); ponta(b_ - V((0, 0, .03)), b_ + d.normalized() * cc, .030 - .005 * f, OSSO2, e, (-math.cos(a) * .02, -math.sin(a) * .02, 0), n=9)
        for i in range(12): a = 6.28319 * (i + R.random() * .5) / 12; ponta((math.cos(a) * (rx + .08), math.sin(a) * (ry + .08), .0), (math.cos(a) * (rx + .30 + .12 * R.random()), math.sin(a) * (ry + .22), -.02), .050, CARNE, e, (0, 0, .06), rug=.35)
        foto("boca", 0, q, [(0, 1), (0, 6)]); some(e)

if "lapide" in GRUPOS:                                            # Cemitério: seis lápides tortas de pedra gasta, cada uma de um jeito
    infernal(); mira(.42, 1.24); LIMO = pele("limo", (.010, .018, .008), (.055, .070, .030), 12, .9, 1, .02)
    def placa(pts, esp, mat, pai):
        """contorno extrudado, com quinas quebradas"""
        n = len(pts); v = []
        for y, k in ((-esp, .96), (-esp * .7, 1), (esp * .7, 1), (esp, .96)): v += [V((x * k, y, .02 + (z - .02) * (k if z > .3 else 1))) for x, z in pts]
        f = [(a * n + i, a * n + (i + 1) % n, (a + 1) * n + (i + 1) % n, (a + 1) * n + i) for a in range(3) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(3 * n, 4 * n))]
        o = malha("placa", v, f, mat, pai); bpy.context.view_layer.objects.active = o; m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = .012; dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data = me
        for w in me.vertices: q = w.co * 3.3 + V((len(pts), 0, 0)); w.co += w.normal * (.030 * noise.noise(q) - .05 * max(0, noise.noise(q * 1.7) - .32) + .008 * noise.noise(q * 5))
        for p in me.polygons: p.use_smooth = True
        return o
    arco = lambda w, h, t, n=14: [(-w, -.2), (w, -.2)] + [(w * math.cos(a) , h + (t * math.sin(a))) for a in (3.14159 * i / n for i in range(n + 1))]
    cruz = [(-.09, -.2), (.09, -.2), (.08, .48), (.30, .47), (.31, .66), (.08, .66), (.07, .92), (-.07, .92), (-.08, .66), (-.31, .66), (-.30, .47), (-.08, .48)]
    for q in range(6):
        e = vazio("eixo"); e.rotation_euler = (math.radians((-9, 6, 12, -5, 8, -14)[q]), math.radians((7, -10, 5, 13, -6, -8)[q]), math.radians((-24, 18, -8, 26, -30, 10)[q])); R = random.Random(q)
        if q in (0, 3): placa(arco(.25, .50, .26), .075, PEDRA, e); caveira(e, (0, -.085, .50), 1.15, (0, 0, 0), PEDRA)
        elif q in (1, 4): placa(cruz, .075, PEDRA, e); caveira(e, (0, -.05, .57), .95, (0, 0, 0), OSSO2)
        elif q == 2: placa(arco(.21, .55, .50), .080, PEDRA, e); [ponta((s * .20, 0, .45), (s * .34, 0, .85), .05, PEDRA, e, (s * .05, 0, 0)) for s in (-1, 1)]; caveira(e, (0, -.09, .62), 1.0, (0, 0, 0), PEDRA)
        else: placa([(-.24, -.2), (.24, -.2), (.25, .34), (.12, .44), (.05, .36), (-.06, .55), (-.15, .48), (-.24, .60)], .08, PEDRA, e)
        for i in range(3): tubo("risco", [V(((R.random() - .5) * .26 + .05 * math.sin(j + i), -.088, .10 + .055 * i + .003 * j)) for j in range(5)], [.007] * 5, BRASA, e, S=6, rug=0)
        for i in range(7): x = (R.random() - .5) * .75; bola((x, -.10 - .16 * R.random(), 0), .05 + .06 * R.random(), LIMO if i % 2 else PEDRA, None, .6, (1.4, 1, .55)).name = "eixo_solta"
        P = [V((.26 * math.cos(i * .55) , -.12 + .10 * math.sin(i * .55), .10 + .030 * i)) for i in range(12)]; tubo("corrente", P, [.014 + .008 * (i % 2) for i in range(12)], FERRO, e, S=8, rug=.2) if q in (0, 4) else None
        foto("lapide", 0, q); some(e); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.name.startswith("eixo_solta")]

if "foice" in GRUPOS:                                             # Ceifa Rubra: foice colossal deitada, lâmina de sangue endurecido com fio aceso; coluna = giro
    infernal(); mira(.10, 3.1); luz("AREA", 160, (1, .55, .45), (0, -3, 3.4), 1.0); LAM = pele("lamina", (.040, .0, .004), (.30, .004, .010), 4, .10, .6, .02, (.6, .0, .005), .25, verniz=1.0); FIO = fosco("fio", (1, .2, .1), .4, (1.0, .22, .10), 5.0)
    e = vazio("eixo"); cabo = linha((-.10, -.10, 0), (.98, .50, 0), 40, (.10, -.16, 0)); tubo("cabo", cabo, [.042 + .014 * abs(math.sin(i * .55)) for i in range(40)], OSSO2, e, S=16, rug=.25)
    for i in range(3, 38, 5): p = cabo[i]; ponta(p, p + V((.05, .02, .13)), .024, OSSO2, e); ponta(p, p + V((.02, -.12, -.02)), .020, OSSO2, e)
    for a in range(0, 80): pass
    tubo("tira", [cabo[8 + i // 6] + V((math.cos(i * .8) * .05, math.sin(i * .8) * .05, math.sin(i * .8) * .055)) for i in range(60)], [.012] * 60, CARNE, e, S=8, rug=.3)
    c0 = V(cabo[-1]); ce = V((.02, .03, 0))
    def lam(u, v):                                               # arco grande que volta em torno do centro
        a = .47 + 2.55 * u; r1 = 1.16 + .10 * math.sin(u * 3); w = .36 * math.sin(3.14159 * min(1, .16 + .84 * u)) ** .7 * (1 - u) ** .22 + .002; r = r1 - w * v; q = V((math.cos(a) * r * .98, math.sin(a) * r, .035 * math.sin(3.14159 * min(1, v * 1.4)) * 1.0)); return q
    grade("face", lambda u, v: lam(u, v) + V((0, 0, .012 * noise.noise(lam(u, v) * 9))), 90, 16, LAM, e); grade("verso", lambda u, v: lam(u, v) * 1 - V((0, 0, 2 * lam(u, v).z)), 90, 16, LAM, e)
    tubo("fio", [lam(.03 + .955 * i / 59, 1) for i in range(60)], [.016 * math.sin(3.14159 * min(1, .08 + i / 62)) ** .5 for i in range(60)], FIO, e, S=8, rug=.1); tubo("dorso", [lam(.0 + .80 * i / 49, 0) for i in range(50)], [.046 * (1 - i / 50) ** .6 + .004 for i in range(50)], OSSO2, e, S=12, rug=.35)
    for i in range(9): p = lam(.04 + .085 * i, 0); d = V((p.x, p.y, 0)).normalized(); ponta(p, p + d * (.22 - .014 * i) + V((-d.y, d.x, 0)) * -.08, .034, OSSO2, e)
    caveira(e, c0 + V((-.02, .02, .10)), 1.6, (math.radians(-60), 0, math.radians(35)))
    for q in range(24): e.rotation_euler = (0, 0, math.radians(q * 15)); foto("foice", q // 12, q % 12, [(0, 0), (0, 5), (1, 1)])

if "lua" in GRUPOS:                                               # Lua de Sangue: crateras em forma de caveira, sangue que escorre
    [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type == "LIGHT"]; cam.rotation_euler = (math.radians(90), 0, 0); cam.location = (0, -8, 0); cam.data.ortho_scale = 2.30; sc.cycles.samples = 128; luz("AREA", 230, (1, .60, .46), (-3.2, -2.4, 2.6), .5); luz("AREA", 30, (1, .10, .05), (2.5, -.8, -1.5), 2)
    LUA = pele("lua", (.10, .001, .003), (.60, .050, .034), 3.2, .8, 1.0, .03, (.55, .010, .008), .07); t = LUA.node_tree; b = no(LUA); at = t.nodes.new("ShaderNodeVertexColor"); at.layer_name = "cor"; mu = t.nodes.new("ShaderNodeMix"); mu.data_type = "RGBA"; mu.blend_type = "MULTIPLY"; en = [i for i in mu.inputs if i.type == "RGBA"]; mu.inputs[0].default_value = 1; old = b.inputs["Base Color"].links[0].from_socket; t.links.new(old, en[0]); t.links.new(at.outputs["Color"], en[1]); t.links.new(next(o for o in mu.outputs if o.type == "RGBA"), b.inputs["Base Color"]); cs = []; NU, NV = 420, 640; R = random.Random(8); vs = []
    cr = [(V((math.sin(a) * math.cos(b), -math.cos(a), math.sin(a) * math.sin(b))), r) for a, b, r in [(R.random() ** .6 * 1.6, R.random() * 6.283, .03 + .15 * R.random() ** 3) for _ in range(95)]]
    ma = [(V((-.27, -.93, .20)).normalized(), .235), (V((.27, -.93, .17)).normalized(), .245), (V((0, -.98, -.13)).normalized(), .085)] + [(V((x, -.88, -.42 - .05 * (1 - abs(x) * 3))).normalized(), .058) for x in (-.33, -.22, -.11, 0, .11, .22, .33)]
    for i in range(NU):
        th = 3.14159 * i / (NU - 1)
        for j in range(NV):
            ph = 6.28319 * j / NV; d = V((math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th))); h = .020 * noise.noise(d * 2.2) + .012 * noise.noise(d * 6) + .005 * noise.noise(d * 18); fu = 0
            if d.y < .2:
                for c, r in cr:
                    q = (d - c).length / r
                    if q < 1.5: h += r * (.16 * (q * q - 1) if q < 1 else .055 * (1.5 - q) / .5 * 1.0) * .8
                for c, r in ma:
                    w = d - c; w.z *= .45 if r < .07 else 1.12; q = w.length / (r * (1 + .16 * noise.noise(d * 5)))
                    if q < 1.4: h += r * (.30 * (q * q - 1) * (1 + q * q * .3) if q < 1 else .10 * math.sin((1.4 - q) / .4 * 3.14159)); fu = max(fu, min(1, max(0, (1.08 - q) / .35)))
            cs += [1 - .90 * fu] * 3 + [1]
            vs.append(d * (1 + h))
    malha("lua", vs, [(i * NV + j, i * NV + (j + 1) % NV, (i + 1) * NV + (j + 1) % NV, (i + 1) * NV + j) for i in range(NU - 1) for j in range(NV)], LUA, None).data.color_attributes.new("cor", "FLOAT_COLOR", "POINT").data.foreach_set("color", cs); foto("lua", 0, 0)

if "coracaog" in GRUPOS:                                          # Coração do Abismo: coração negro colossal preso ao chão por raízes de carne, brasa nas fendas
    infernal(); mira(.98, 2.95); NEGRO = pele("negro", (.006, .003, .007), (.095, .012, .022), 6, .26, 1.0, .03, verniz=.7); luz("AREA", 160, (1, .5, .4), (-1.8, -3, 2.6), .6)
    for q in range(8):
        ba = (0, .55, 1, .75, .30, .55, .30, .10)[q]; e = vazio("eixo"); c = vazio("c", e, (0, 0, 1.02)); c.scale = (2.0, 2.0, 2.0); F = musculo(c, ba, NEGRO, 5); R = random.Random(3)
        for i in range(10):                                        # fendas acesas
            a = R.random(); P = [F(.16 + .70 * j / 27, (a + .035 * math.sin(j * .35 + i * 2) + .02 * math.sin(j * .9 + i)) % 1) * (1.004 + .008 * ba) for j in range(28)]; tubo("fenda", P, [.0085 * math.sin(3.14159 * (j + .5) / 28) * (1 + .7 * ba) for j in range(28)], BRASA, c, S=6, rug=.2)
        for i in range(13):                                        # raízes que descem e se agarram no chão
            a = 6.28319 * (i + .4 * R.random()) / 13; r0 = .34; r1 = .72 + .36 * R.random(); P = []
            for j in range(26): t = j / 25; rr = r0 + (r1 - r0) * t ** 1.5; an = a + .35 * math.sin(t * 5 + i); P.append(V((math.cos(an) * rr, math.sin(an) * rr, .86 * (1 - t) ** 1.7 + .10 * math.sin(t * 7 + i) * t * (1 - t) * 2 + .01)))
            tubo("raiz", P, [(.095 + .03 * ba * math.sin(j * .5 - q * .78)) * (1 - .86 * j / 25) + .004 for j in range(26)], NEGRO if i % 3 else CARNE, e, S=14, rug=.40)
        foto("coracaog", 0, q, [(0, 0), (0, 2)]); some(e)

if "obsidiana" in GRUPOS:                                         # lança negra do Eclipse: estilhaço comprido com fio violeta; coluna = direção na tela
    mira(0, 1.46); m = fosco("obs", (.008, .004, .014), .06, (.35, .05, .85), .0, spec=1); b = no(m); fr = m.node_tree.nodes.new("ShaderNodeLayerWeight"); fr.inputs[0].default_value = .28; m.node_tree.links.new(fr.outputs["Facing"], b.inputs["Emission Strength"]); cam.rotation_euler = (math.radians(90), 0, 0); cam.location = (0, -8, 0); luz("AREA", 200, (.75, .5, 1), (1.4, -3, 2), .5); luz("AREA", 160, (1, .3, .2), (-2, -1, -2), .8)
    e = vazio("eixo"); prisma(V((-.55, 0, 0)), V((1, 0, 0)), 1.12, .085, m, e, 11); prisma(V((-.60, 0, .03)), V((1, .05, .22)), .52, .05, m, e, 12); prisma(V((-.60, 0, -.03)), V((1, -.05, -.20)), .44, .045, m, e, 13); prisma(V((-.30, .03, 0)), V((-1, 0, .35)), .28, .04, m, e, 14)
    for q in range(16): e.rotation_euler = (math.radians(q * 40), -math.radians(q * 22.5), 0); foto("obsidiana", 0, q, [(0, 0), (0, 5), (0, 12)])
print("FEITO")
