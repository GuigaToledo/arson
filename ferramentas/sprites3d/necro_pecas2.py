# Peças 3D infernais das magias do Necromancer (níveis 72 a 120 e primordiais), na câmera 2:1 do jogo.
# uso: blender -b --factory-startup --python necro_pecas2.py -- <pasta> <grupo>[,<grupo>] [teste]     depois: python necro_pecas2.py <pasta> <pasta das folhas>
# "teste" desenha só algumas imagens de cada grupo. As funções de base (material de osso, tubo, luz, foto) vêm de necro_pecas.py.
import sys, os, math, random
TOM = {"vertebra": (.92, 1.10, .88), "mare": (.60, .60, .60)}
ENCOLHE = {"carruagem": .75, "dragao": .7, "dragaof": .7, "colosso": .7}
FOLHAS = {"manto": (288, 240, 6, 8), "coracao": (192, 224, 8, 1), "vertebra": (144, 144, 16, 2), "mare": (224, 176, 4, 16), "olho": (384, 288, 8, 2), "boca": (288, 176, 8, 1),
          "lapide": (144, 176, 6, 1), "foice": (512, 288, 12, 2), "carruagem": (480, 400, 8, 8), "lua": (512, 512, 1, 1), "coracaog": (416, 448, 8, 1), "obsidiana": (160, 160, 16, 1),
          "dragao": (480, 400, 8, 8), "dragaof": (480, 400, 8, 8), "trono": (320, 352, 8, 1), "colosso": (400, 400, 12, 8), "juiz": (512, 512, 8, 1)}     # larg, alt, colunas, linhas
AQUI = os.path.dirname(os.path.abspath(__file__))
try:
    import bpy
except ImportError:
    from PIL import Image
    for n, (w, a, c, l) in FOLHAS.items():
        if not os.path.exists(os.path.join(sys.argv[1], "%s_00_00.png" % n)) or (len(sys.argv) > 3 and n not in sys.argv[3:]): continue
        s = Image.new("RGBA", (w * c, a * l)); falta = 0
        for i in range(l):
            for j in range(c):
                p = os.path.join(sys.argv[1], "%s_%02d_%02d.png" % (n, i, j))
                if os.path.exists(p): s.paste(Image.open(p).convert("RGBA"), (j * w, i * a))
                else: falta += 1
        if n == "foice":                                           # o branco do verniz vira brasa e o roxo vira sangue
            import numpy as np; v = np.asarray(s).astype(float); r, g, b = v[..., 0], v[..., 1], v[..., 2]; m = np.minimum(np.minimum(r, g), b)
            br = np.clip((m - 95) / 110, 0, 1); ve = np.clip((b - g * 1.02) / 60, 0, 1); cor = np.stack([r * .80, g * (.72 - .50 * br - .30 * ve), (b * (1 - ve) + g * ve) * (.66 - .50 * br - .25 * ve), v[..., 3]], -1)
            s = Image.fromarray(np.clip(cor, 0, 255).astype("uint8"))
        if n in TOM:                                               # acerto de cor (vermelho, verde, azul) sem mexer nas luzes
            r, g, b, al = s.split(); s = Image.merge("RGBA", [x.point(lambda v, k=k: min(255, int(v * k))) for x, k in zip((r, g, b), TOM[n])] + [al])
        if n in ENCOLHE: s = s.resize((round(w * ENCOLHE[n]) * c, round(a * ENCOLHE[n]) * l), Image.LANCZOS)      # folhas grandes: menos memória de vídeo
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
NEGRA = pele("negra", (.006, .003, .007), (.095, .012, .022), 6, .32, 1.0, .03, verniz=.6)
def oss(a, b, r, pai, mat=None, n=12): return tubo("oss", linha(a, b, n), [r * (.55 + .70 * abs(i / (n - 1) * 2 - 1) ** 3) for i in range(n)], mat or OSSO2, pai, S=10, rug=.18)
def curva(pts, n):
    """passa macio por todos os pontos"""
    p = [V(x) for x in pts]; p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]; out = []; m = len(p) - 3
    for i in range(n):
        q = i / (n - 1) * m; k = min(m - 1, int(q)); t = q - k; a, b, c, d = p[k:k + 4]; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out
def focinho(pai, onde, comp, larg, alto, giro, boca, dentes, mat=None):
    """crânio comprido (cavalo, dragão) apontando para +Y, com maxilar aberto"""
    c = vazio("foc", pai, onde); c.rotation_euler = (giro, 0, 0); mat = mat or OSSO2
    def F(u, v):
        a = 6.28319 * v; w = larg * (1 - .62 * u) * (1 + .30 * math.exp(-((u - .18) / .14) ** 2)) * math.sin(3.14159 * min(1, .12 + .92 * u * .97 + .0)) ** .28; h = alto * (1 - .55 * u) * (1 + .18 * math.exp(-((u - .15) / .15) ** 2)) * math.sin(3.14159 * min(1, .12 + .90 * u)) ** .28
        p = V((math.cos(a) * w, u * comp, math.sin(a) * h * (1 if math.sin(a) > 0 else .55))); f = math.exp(-((u - .30) / .10) ** 2 - ((abs(p.x) - w * .80) / (w * .5)) ** 2) * (math.sin(a) > -.2); g = math.exp(-((u - .90) / .06) ** 2 - ((abs(p.x) - w * .45) / (w * .3)) ** 2) * (math.sin(a) > 0)
        return p * 1 - V((math.copysign(1, p.x) * w * .55 * f, 0, h * .35 * f + h * .4 * g)) + V((0, 0, .012 * noise.noise(p * 9)))
    grade("cranio_", F, 34, 36, mat, c)
    for s in (-1, 1): bola((s * larg * .70, comp * .30, alto * .22), larg * .34, fosco("orbita", (.004, .001, .003), 1), c, .1, (.6, 1.1, 1))
    j = vazio("queixo", c, (0, comp * .08, -alto * .45)); j.rotation_euler = (-boca, 0, 0)
    for s in (-1, 1): tubo("maxilar", linha((s * larg * .80, 0, 0), (s * larg * .22, comp * .86, -alto * .10), 14, (0, 0, -alto * .28)), [alto * .22 * (1 - .45 * i / 13) for i in range(14)], mat, j, S=10, rug=.2)
    for s in (-1, 1):
        for i in range(dentes):
            t = .36 + .58 * i / (dentes - 1); g = (.9 + .5 * math.sin(i * 2.3)) * (1.5 if i == dentes - 2 else 1)
            ponta((s * larg * (1 - .62 * t) * .82, t * comp, -alto * .22), (s * larg * (1 - .62 * t) * .80, t * comp + .01, -alto * .22 - alto * .42 * g), alto * .09, OSSO2, c, n=7); ponta((s * larg * (.80 - .58 * t), t * comp * .9, -alto * .10), (s * larg * (.80 - .58 * t), t * comp * .9, alto * .28 * g), alto * .08, OSSO2, j, n=7)
    return c

if "carruagem" in GRUPOS:                                         # Procissão dos Mortos: dois cavalos esqueletos puxam um carro fúnebre feito de ossos; linha = direção, coluna = galope
    infernal(); mira(.72, 3.95); LAMP = fosco("lampiao", (.5, .04, .01), .4, (1, .10, .02), 1.3); luz("AREA", 120, (1, .8, .65), (-1.4, -3, 3.2), .6)
    def cavalo(pai, x0, fa):
        c = vazio("cav", pai, (x0, .46, .06 * math.sin(fa))); c.rotation_euler = (.07 * math.cos(fa), 0, 0); R = random.Random(int(x0 * 9))
        esp = curva([(0, -.46, .80), (0, -.20, .84), (0, .10, .82), (0, .34, .86), (0, .52, 1.02), (0, .64, 1.20)], 24)
        for i, p in enumerate(esp): bola(p, .046 - .010 * (i > 15), OSSO2, c, .4, (.9, .75, 1)); ponta(p, p + V((0, -.05, .10 + .05 * math.sin(i * .5))), .020, OSSO2, c, n=7)
        for i in range(8):
            y = -.26 + .075 * i; g = .155 - .006 * abs(i - 4)
            for s in (-1, 1): tubo("cost", [V((s * g * math.sin(.25 + 2.5 * j / 13), y - .05 * j / 13, .82 - .36 * (1 - math.cos(.25 + 2.5 * j / 13)) / 1.9 * 1.08)) for j in range(14)], [.018 * (1 - .4 * j / 13) for j in range(14)], OSSO2, c, S=8, rug=.15, chato=.6)
        bola((0, -.44, .76), .13, OSSO2, c, .5, (1.1, .8, .8)); bola((0, .30, .74), .12, CARNE, c, .6, (.9, .9, 1.2))
        for i in range(7): a = V((.10 * (R.random() - .5), -.25 + .09 * i, .74)); tubo("tira", linha(a, a + V((.16 * (R.random() - .5), -.10 * R.random(), -.30 - .15 * R.random())), 9, (.03, 0, 0)), [.022 * (1 - j / 9) + .002 for j in range(9)], CARNE, c, S=7, rug=.4)
        for s in (-1, 1):
            for frente in (0, 1):
                ph = fa + (0 if frente else 2.6) + (.55 if s > 0 else 0); q = V((s * .095, .30 if frente else -.42, .70)); a = .80 * math.sin(ph) + (.10 if frente else -.05); b = 1.25 * max(0, math.cos(ph)) + .12
                k = q + V((0, math.sin(a), -math.cos(a))) * .30; h = k + V((0, math.sin(a - b), -math.cos(a - b))) * .29; f = h + V((0, math.sin(a - b * 1.4 + .5), -math.cos(a - b * 1.4 + .5))) * .085
                oss(q, k, .046, c); oss(k, h, .034, c); oss(h, f, .032, c); tubo("casco", linha(f, f + (f - h).normalized() * .07, 5), [.034, .042, .050, .055, .050], FERRO, c, S=12, rug=.1); bola(q, .062, CARNE if frente else OSSO2, c, .5)
        focinho(c, (0, .60, 1.20), .46, .088, .105, math.radians(-48 + 7 * math.sin(fa)), .28, 7)
        for s in (-1, 1): ponta((s * .05, .62, 1.27), (s * .12, .46, 1.52), .026, OSSO2, c, (s * .03, -.03, 0))
        for i in range(9): p = esp[13 + i]; ponta(p + V((0, -.02, .05)), p + V((.06 * math.sin(i * 2 + fa), -.26 - .05 * math.sin(fa + i), .12 + .05 * math.cos(fa + i))), .030, NEGRA, c, (0, 0, .05), rug=.3)
        for i in range(5): ponta((0, -.48, .80), ((i - 2) * .05 + .03 * math.sin(fa + i), -.92, .66 - .04 * i + .06 * math.sin(fa + i * .6)), .028, NEGRA, c, (0, 0, .10), rug=.3)
        placa_ = grade("peitoral", lambda u, v: V((math.sin((v - .5) * 2.6) * .185, .20 + math.cos((v - .5) * 2.6) * .16, .88 - .34 * u + .03 * math.sin(v * 25) * u)), 10, 26, FERRO, c); [ponta((x, .345, .72), (x * 1.3, .47, .74), .022, FERRO, c, n=6) for x in (-.08, 0, .08)]
        return c
    def roda(pai, x, y, r, ang):
        w = vazio("roda", pai, (x, y, r)); w.rotation_euler = (-ang, 0, 0); tubo("aro", [V((0, math.cos(6.28319 * i / 48) * r, math.sin(6.28319 * i / 48) * r)) for i in range(49)], [.036 + .008 * (i % 6 == 0) for i in range(49)], FERRO, w, S=10, rug=.2)
        for i in range(8): a = 6.28319 * i / 8; d = V((0, math.cos(a), math.sin(a))); oss(d * .05, d * (r - .02), .030, w); ponta(d * r, d * (r + .07), .024, FERRO, w, n=5)
        bola((0, 0, 0), .075, FERRO, w, .2, (1.6, 1, 1)); ponta((math.copysign(.08, x), 0, 0), (math.copysign(.30, x), 0, 0), .045, FERRO, w, n=8)
    for q in range(8):
        fa = 6.28319 * q / 8; e = vazio("eixo"); e_ = vazio("m", e, (0, .28, 0)); cavalo(e_, -.24, fa); cavalo(e_, .24, fa + 1.9); R = random.Random(4); carro = vazio("carro", e_, (0, -1.02, .015 * math.sin(fa * 2))); carro.rotation_euler = (.015 * math.cos(fa * 2), .02 * math.sin(fa), 0)
        for s in (-1, 1): roda(e_, s * .44, -.74, .27, fa / 8 + .3); roda(e_, s * .46, -1.34, .34, fa / 8)
        for s in (-1, 1): tubo("varal", linha((s * .07, .92, .62), (s * .20, .30, .46), 12), [.024] * 12, FERRO, carro, S=8); tubo("redea", linha((s * .24, 1.95, 1.02), (s * .06, .34, 1.12), 16, (0, 0, -.12)), [.008] * 16, COURO, carro, S=6)
        def caixa(u, v):
            a = 6.28319 * v; c_ = abs(math.cos(a)) ** .35 * math.copysign(1, math.cos(a)); s_ = abs(math.sin(a)) ** .35 * math.copysign(1, math.sin(a)); w = .30 + .08 * u; return V((c_ * w, s_ * (.46 + .04 * u), .36 + .34 * u + .02 * math.sin(a * 9) * u))
        grade("caixa", caixa, 12, 60, NEGRA, carro); grade("fundo", lambda u, v: V((caixa(0, v).x * (1 - u), caixa(0, v).y * (1 - u), .42)), 6, 60, NEGRA, carro)
        for z, u in ((.71, 1), (.37, 0)): tubo("friso", [caixa(u, i / 60) for i in range(61)], [.030 + .010 * (i % 5 == 0) for i in range(61)], OSSO2, carro, S=8, rug=.3)
        for i in range(16): p = caixa(1, i / 16 + .02); ponta(p, p + V((p.x * .35, p.y * .20, .12)), .024, OSSO2, carro, n=7)
        for k in range(6):                                         # teto: costelas gigantes que se fecham sobre o caixão
            y = -.42 + .165 * k
            for s in (-1, 1): tubo("arcada", [V((s * (.36 + .14 * math.sin(j / 19 * 3.0)) * (1 - (j / 19) ** 3 * .92), y + .05 * math.sin(j / 19 * 3), .70 + .62 * (j / 19) ** .9)) for j in range(20)], [.038 * (1 - .5 * j / 19) for j in range(20)], OSSO2, carro, S=10, rug=.18, chato=.7)
        cr = curva([(0, -.60, 1.28), (0, -.2, 1.34), (0, .2, 1.34), (0, .46, 1.26)], 14); [(bola(p, .055, OSSO2, carro, .4), ponta(p, p + V((0, -.06, .17)), .032, OSSO2, carro, n=8)) for p in cr]
        cx = lambda u, v: V((math.cos(6.28319 * v) * (.17 + .05 * math.sin(3.14159 * min(1, u * 1.4))), -.40 + .82 * u, .80 + .12 * abs(math.sin(6.28319 * v)) ** .4 * math.copysign(1, math.sin(6.28319 * v)))); grade("caixao", cx, 14, 24, FERRO, carro); grade("tampa", lambda u, v: V((cx(1, v) * u + V((0, .42, .80)) * (1 - u))), 4, 24, FERRO, carro)
        caveira(carro, (0, .52, .62), 2.5, (0, 0, math.radians(180))); [ponta((s * .10, .50, .74), (s * .34, .62, 1.06), .045, OSSO2, carro, (s * .10, .02, -.04)) for s in (-1, 1)]
        for i in range(12): a = R.random(); p = caixa(1.05, a); caveira(carro, p * .93 + V((0, 0, .03)), .70 + .25 * R.random(), (R.random() * .6 - .3, 0, math.atan2(p.y, p.x) + 1.57))
        for s in (-1, 1): tubo("haste", linha((s * .33, .48, .70), (s * .46, .56, 1.16), 10, (s * .05, 0, 0)), [.018] * 10, FERRO, carro, S=7); bola((s * .46, .56, 1.05), .055, LAMP, carro, .2, (1, 1, 1.4)); [ponta((s * .46 + math.cos(a) * .06, .56 + math.sin(a) * .06, .97), (s * .46 + math.cos(a) * .02, .56 + math.sin(a) * .02, 1.17), .012, FERRO, carro, (math.cos(a) * .03, math.sin(a) * .03, 0), n=6) for a in (0, 1.57, 3.14, 4.71)]
        def manto_(u, v): a = 6.28319 * v; r = .06 + .17 * u ** .8 * (1 + .12 * math.sin(a * 6 + fa) * u); return V((math.cos(a) * r, .40 + math.sin(a) * r * .8 - .10 * u * (1 + .3 * math.sin(fa + v * 9)), 1.34 - .52 * u - .05 * math.sin(a * 5) * u))
        grade("cocheiro", manto_, 20, 48, COURO, carro); caveira(carro, (0, .46, 1.36), 1.05, (math.radians(12), 0, math.radians(180))); grade("capuz", lambda u, v: V((math.sin((v - .5) * 4.4) * (.115 - .02 * u), .43 - math.cos((v - .5) * 4.4) * (.12 - .03 * u) , 1.27 + .24 * u ** .7)) * 1, 12, 24, COURO, carro)
        for s in (-1, 1): oss((s * .16, .42, 1.18), (s * .20, .60, 1.04), .024, carro); oss((s * .20, .60, 1.04), (s * .10, .74, 1.10), .018, carro)
        for i in range(8): x = -.30 + .085 * i; ponta((x, -.52, .60), (x + .04 * math.sin(fa + i), -.98 - .10 * math.sin(i * 1.7), .22 + .07 * math.sin(fa + i * .9)), .075, COURO, carro, (0, 0, .08), chato=.2, rug=.2)
        for d in range(8): e.rotation_euler = (0, 0, math.radians(-d * 45 - 90)); foto("carruagem", d, q, [(1, 0), (0, 2), (6, 4), (2, 1)])
        some(e)

if "dragao" in GRUPOS or "dragaof" in GRUPOS:                     # montaria: dragão esqueleto com sela; linha = direção, coluna = batida de asa. "dragaof" = só o que fica na frente do cavaleiro
    infernal(); mira(1.02, 4.70); [setattr(o.data, "energy", o.data.energy * .35) for o in bpy.data.objects if o.type == "LIGHT" and o.data.color[2] > .9]; luz("AREA", 170, (1, .8, .65), (-1.8, -3.2, 3.6), .7); FR = "dragaof" in GRUPOS; ALMA = fosco("alma", (.3, .05, .8), .5, (.42, .10, 1.0), 3.0)
    if FR: cam.data.clip_end = 8 - .24                             # o plano que passa pelo cavaleiro: a câmera só vê o que está antes dele
    def dragao(q):
        fa = 6.28319 * q / 8; e = vazio("eixo"); b = vazio("b", e, (0, -.05, .05 * math.sin(fa + 2.2))); R = random.Random(6)
        cauda = curva([(.10 * math.sin(fa + 2.4), -2.02, .74 + .13 * math.sin(fa + 1.6)), (.05 * math.sin(fa + 1.6), -1.50, .72 + .10 * math.sin(fa + .8)), (0, -.98, .86 + .05 * math.sin(fa)), (0, -.45, 1.02)], 30); tronco = curva([(0, -.45, 1.02), (0, 0, 1.08), (0, .42, 1.06)], 12); pesc = curva([(0, .42, 1.06), (0, .72, 1.20), (0, .88, 1.48), (0, 1.10, 1.70 + .02 * math.sin(fa))], 18)
        for i, p in enumerate(cauda): r = .018 + .052 * (i / 29) ** .8; bola(p, r * 1.15, OSSO2, b, .4, (1, .8, 1)); ponta(p, p + V((0, -.06, r * 2.6)), r * .60, OSSO2, b, n=7); [ponta(p, p + V((s * r * 2.2, -.05, -r * .4)), r * .45, OSSO2, b, n=6) for s in (-1, 1)]
        t = cauda[0]; [ponta(t + V((0, .06, 0)), t + V(d), .040, OSSO2, b, chato=.35) for d in ((0, -.34, .04), (.17, -.14, .02), (-.17, -.14, .02))]
        for i, p in enumerate(tronco): bola(p, .082, OSSO2, b, .4, (1, .72, 1)); (ponta(p, p + V((0, -.10, .24)), .044, OSSO2, b, n=8) if not 4 <= i <= 7 else None)
        for i, p in enumerate(pesc): bola(p, .072 - .0012 * i, OSSO2, b, .4, (1, .85, .9)); d = (pesc[min(17, i + 1)] - pesc[max(0, i - 1)]).normalized(); n_ = V((0, -d.z, d.y)); ponta(p, p + n_ * (.17 - .004 * i) - d * .07, .036, OSSO2, b, n=8); [ponta(p, p + V((s * .10, 0, 0)) - n_ * .05 - d * .05, .024, OSSO2, b, n=6) for s in (-1, 1)]
        for i in range(9):
            y = -.36 + .092 * i; g = .25 * math.sin(3.14159 * (.22 + .66 * i / 8)) ** .7
            for s in (-1, 1): tubo("cost", [V((s * g * math.sin(.2 + 2.55 * j / 15), y - .10 * j / 15, 1.05 - .50 * g / .25 * (1 - math.cos(.2 + 2.55 * j / 15)) / 1.85)) for j in range(16)], [.027 * (1 - .5 * j / 15) for j in range(16)], OSSO2, b, S=9, rug=.15, chato=.65)
        tubo("esterno", linha((0, -.20, .60), (0, .44, .72), 12, (0, 0, -.05)), [.045 * (1 - .4 * abs(i / 11 * 2 - 1)) for i in range(12)], OSSO2, b, S=10, rug=.35); bola((0, .10, .84), .105 * (1 + .10 * math.sin(fa * 2)), ALMA, b, .8, (1, 1.5, .9))
        for i in range(12): p = V((.24 * (R.random() - .5), -.35 + .8 * R.random(), .95)); tubo("tira", linha(p, p + V((.16 * (R.random() - .5), -.12 * R.random(), -.34 * R.random() - .12)), 9), [.026 * (1 - j / 9) + .002 for j in range(9)], CARNE, b, S=7, rug=.4)
        focinho(b, pesc[-1] + V((0, -.04, .02)), .62, .150, .150, math.radians(-20 + 4 * math.sin(fa)), .42 + .10 * math.sin(fa), 9)
        h = pesc[-1]
        for s in (-1, 1):
            tubo("chifre", curva([h + V((s * .09, .04, .10)), h + V((s * .20, -.18, .24)), h + V((s * .27, -.46, .26)), h + V((s * .24, -.70, .40))], 24), [.050 * (1 - i / 24) ** .7 * (1 + .12 * (i % 3 == 0)) + .001 for i in range(24)], OSSO2, b, S=12, rug=.1)
            for a_, b_ in (((.13, .06, .02), (.27, -.12, .02)), ((.12, .12, -.05), (.22, -.02, -.14)), ((.05, .16, .13), (.07, .04, .27))): ponta(h + V((s * a_[0], a_[1], a_[2])), h + V((s * b_[0], b_[1], b_[2])), .026, OSSO2, b, n=8)
        for s in (-1, 1):
            for qd, jo, ca, pe, rr in ((V((s * .13, -.40, .94)), V((s * .33, -.22, .74)), V((s * .30, -.60, .60)), V((s * .30, -.72, .46)), .055), (V((s * .20, .34, .92)), V((s * .33, .12, .72)), V((s * .28, .36, .54)), V((s * .28, .42, .44)), .044)):
                oss(qd, jo, rr, b); oss(jo, ca, rr * .8, b); oss(ca, pe, rr * .7, b); [ponta(pe, pe + V((dx, .16 if dx != 0 or pe.y > 0 else -.12, -.10)), .024, OSSO2, b, (0, .03, .03), n=8) for dx in (-.09, 0, .09)]; bola(qd, rr * 1.4, CARNE, b, .5)
        def W(s, x, y, z=0):                                       # ponto da asa: x para fora, a ponta atrasa em relação à raiz
            n = 14; px = .10; pz = 1.12
            for i in range(n): m = x * (i + .5) / n; an = .30 + .62 * math.sin(fa - m * .75) - .16 * m; px += math.cos(an) * x / n; pz += math.sin(an) * x / n
            return V((s * px, y, pz + z))
        for s in (-1, 1):
            om, co, pu = (0, .26), (.62, .12), (1.08, .36); pol = lambda a, c, n=18, ar=0: [W(s, a[0] + (c[0] - a[0]) * i / (n - 1), a[1] + (c[1] - a[1]) * i / (n - 1) + ar * math.sin(3.14159 * i / (n - 1))) for i in range(n)]
            oss_ = lambda P, r: tubo("ossoasa", P, [r * (.6 + .6 * abs(i / (len(P) - 1) * 2 - 1) ** 3) for i in range(len(P))], OSSO2, b, S=11, rug=.18)
            oss_(pol(om, co), .068); oss_(pol(co, pu), .054); bola(W(s, .02, .25), .10, CARNE, b, .5); ponta(W(s, 1.08, .36), W(s, 1.12, .60, .12), .040, OSSO2, b); ponta(W(s, .62, .12), W(s, .60, .30, .10), .034, OSSO2, b)
            dd = [pol(pu, f, 18, ar) for f, ar in (((1.92, .10), .10), ((1.76, -.42), .06), ((1.40, -.84), .02), ((.92, -.98), .0))] + [pol(om, (.10, -.62), 18, 0)]
            for D in dd[:4]: tubo("dedo", D, [.030 * (1 - .8 * i / 17) * (1 + .25 * (i % 6 == 0)) + .003 for i in range(18)], OSSO2, b, S=9, rug=.15); ponta(D[-1], D[-1] + (D[-1] - D[-3]) * .9, .012, OSSO2, b, n=6)
            for k in range(4):
                A, B = dd[k], dd[k + 1]
                def M(u, v, A=A, B=B, k=k):
                    fim = 1 - .32 * math.sin(3.14159 * v) ** .8 - .22 * max(0, noise.noise(V((v * 7 + k * 5, s * 3, 1)))) * math.sin(3.14159 * v); z = u * fim * 17; i = min(16, int(z)); w = z - i; p = A[i].lerp(A[i + 1], w).lerp(B[i].lerp(B[i + 1], w), v)
                    return p + V((0, 0, -.10 * math.sin(3.14159 * v) * u * (1 + .5 * math.cos(fa)) - .015 * noise.noise(p * 12)))
                grade("pele", M, 34, 20, COURO, b, lambda u, v, k=k: u > .28 and .06 < v < .94 and noise.noise(V((u * 6 + k * 3, v * 5, s * 2))) > .30)
        grade("sela", lambda u, v: V(((v - .5) * 2 * (.12 + .17 * math.sin(3.14159 * min(1, abs(v - .5) * 1.6))), -.24 + .44 * u, 1.17 + .10 * (2 * u - 1) ** 2 + .04 - .36 * (abs(v - .5) * 2) ** 1.8)), 20, 26, COURO, b); [tubo("arco", [V((math.sin(a) * .13, y, 1.24 + .13 * math.cos(a))) for a in [(-1.4 + 2.8 * i / 15) for i in range(16)]], [.026] * 16, FERRO, b, S=9, rug=.15) for y in (-.24, .20)]; caveira(b, (0, .24, 1.36), .85, (0, 0, math.radians(180)))
        for s in (-1, 1): tubo("redea", curva([h + V((s * .11, .10, -.04)), (s * .20, .72, 1.42), (s * .08, .24, 1.34)], 16), [.010] * 16, COURO, b, S=6)
        return e
    for q in range(8):
        e = dragao(q)
        for d in range(8): e.rotation_euler = (0, 0, math.radians(-d * 45 - 90)); foto("dragaof" if FR else "dragao", d, q, [(1, 0), (0, 2), (2, 4), (6, 1)])
        some(e)

if "trono" in GRUPOS:                                             # Trono do Rei Morto: coluna = direção para onde olha
    infernal(); mira(1.00,2.84); LAMP = fosco("lampiao", (.5, .04, .01), .4, (1, .10, .02), 1.3); luz("AREA", 110, (1, .78, .62), (-1.3, -3, 3.0), .5); e = vazio("eixo"); R = random.Random(11)
    for z, r in ((.0, .62), (.09, .52)): grade("degrau", lambda u, v, z=z, r=r: V((math.cos(6.28319 * v) * r * (1 - .02 * (u > .6)), math.sin(6.28319 * v) * r * .95, z + .10 * min(1, u / .7))) * (1 if u < .75 else 1) if u < .75 else V((math.cos(6.28319 * v) * r * (1 - u) * 4, math.sin(6.28319 * v) * r * .95 * (1 - u) * 4, z + .10)), 12, 60, PEDRA, e)
    for i in range(20): a = 6.28319 * (i + .4 * R.random()) / 20; caveira(e, (math.cos(a) * .60, math.sin(a) * .57, .07), .80 + .35 * R.random(), (R.random() * .5 - .2, 0, a + 1.57 + R.random() * .6 - .3))
    def bloco(u, v): a = 6.28319 * v; c_ = abs(math.cos(a)) ** .3 * math.copysign(1, math.cos(a)); s_ = abs(math.sin(a)) ** .3 * math.copysign(1, math.sin(a)); return V((c_ * (.30 + .03 * math.sin(u * 9)), s_ * .27, .18 + .36 * u))
    grade("bloco", bloco, 16, 56, NEGRA, e); bola((0, .02, .55), .27, CARNE, e, .25, (1.05, .95, .30))
    for i in range(9):                                             # encosto: leque de fêmures e lâminas em volta de uma caixa torácica
        a = (i - 4) * .175; oss((math.sin(a) * .20, -.24, .50), (math.sin(a) * (.95), -.34, .50 + math.cos(a) * (1.02 - .05 * abs(i - 4))), .058, e); f = V((math.sin(a) * .95, -.34, .50 + math.cos(a) * (1.02 - .05 * abs(i - 4)))); ponta(f, f + V((math.sin(a) * .26, -.05, .34 - .03 * abs(i - 4))), .050, OSSO2 if i % 2 else FERRO, e)
    for i in range(6):
        for s in (-1, 1): z = .72 + .115 * i; tubo("cost", [V((s * (.30 - .02 * i) * math.sin(.15 + 2.3 * j / 13), -.24 + .16 * math.sin(3.0 * j / 13), z + .05 * j / 13)) for j in range(14)], [.030 * (1 - .5 * j / 13) for j in range(14)], OSSO2, e, S=9, rug=.15)
    grade("estofo", lambda u, v: V(((v - .5) * .44 * (1 - .2 * u), -.235 + .03 * math.sin(v * 3.14159) * math.sin(u * 3.14159) + .012 * noise.noise(V((u * 9, v * 9, 1))), .55 + .82 * u)), 26, 20, CARNE, e); caveira(e, (0, -.20, 1.50), 2.5, (math.radians(8), 0, math.radians(180)))
    for s in (-1, 1):
        tubo("chifre", curva([(s * .15, -.22, 1.60), (s * .42, -.24, 1.70), (s * .60, -.20, 1.95), (s * .48, -.16, 2.16)], 22), [.062 * (1 - i / 22) ** .7 + .001 for i in range(22)], OSSO2, e, S=12, rug=.15)
        tubo("braco", curva([(s * .30, -.20, .82), (s * .36, .08, .84), (s * .34, .28, .80)], 14), [.056] * 14, OSSO2, e, S=12, rug=.3); oss((s * .34, .24, .80), (s * .32, .24, .22), .055, e); caveira(e, (s * .34, .30, .84), 1.25, (0, 0, math.radians(180)))
        tubo("corrente", curva([(s * .62, -.30, 1.30), (s * .66, -.10, .80), (s * .58, .20, .22)], 26), [.012 + .012 * (i % 2) for i in range(26)], FERRO, e, S=7, rug=.1); bola((s * .60, .30, .30), .050, LAMP, e, .3, (1, 1, 1.5))
    for i in range(10): x = (R.random() - .5) * .5; tubo("sangue", linha((x, .24, .56), (x * 1.1, .30, .14 + .2 * R.random()), 10), [.020 * (1 - .6 * j / 9) for j in range(10)], SANGUE, e, S=8, rug=.4)
    for d in range(8): e.rotation_euler = (0, 0, math.radians(-d * 45 - 90)); foto("trono", 0, d, [(0, 1), (0, 2), (0, 6)])

if "colosso" in GRUPOS:                                           # Fusão Profana: gigante costurado de ossos, carne e pedra; colunas 0-5 andando, 6-11 a marretada com os dois punhos
    infernal(); mira(1.28, 3.95); luz("AREA", 150, (1, .75, .6), (-1.6, -3.2, 3.4), .6); ALMA = fosco("alma", (.3, .05, .8), .5, (.42, .10, 1.0), 3.0)
    def corpo(q):
        e = vazio("eixo"); R = random.Random(12); anda = q < 6; fa = 6.28319 * q / 6 if anda else 0; k = q - 6
        incl = .30 if anda else (.10, -.10, -.18, .30, .62, .45)[k]; brs = None if anda else (.7, 2.0, 2.75, 2.0, .75, .55)[k]; sobe = .03 * abs(math.sin(fa)) if anda else (.0, .04, .08, .0, -.12, -.06)[k]
        t = vazio("tronco", e, (0, 0, .78 + sobe)); t.rotation_euler = (-incl, 0, .06 * math.sin(fa))
        def F(u, v): a = 6.28319 * v; r = .22 + .26 * math.sin(3.14159 * min(1, .10 + .80 * u)) ** 1.2 * (.55 + .6 * u); p = V((math.cos(a) * r * 1.18, math.sin(a) * r * .80, -.05 + .86 * u)); return p * 1 + V((math.cos(a), math.sin(a), 0)) * (.07 * noise.noise(p * 3.2) + .03 * noise.noise(p * 8))
        grade("tronco_", F, 40, 56, NEGRA, t, lambda u, v: .30 < u < .74 and .14 < v < .36); bola((0, .08, .42), .20, ALMA, t, .7)
        for i in range(6):
            for s in (-1, 1): tubo("cost", [V((s * .36 * math.sin(.35 + 1.9 * (1 - j / 13)), .06 + .34 * math.cos(1.2 - 1.2 * j / 13), .22 + .095 * i - .06 * j / 13)) for j in range(14)], [.034 * (1 - .4 * j / 13) for j in range(14)], OSSO2, t, S=9, rug=.2)
        for i in range(17): a = R.random() * 6.283; u = .15 + .80 * R.random(); p = F(u, a / 6.28319); (caveira(t, p * .98, .95 + .7 * R.random(), (R.random() * .8 - .4, R.random() * .8 - .4, a + 1.57)) if not (.14 < a / 6.28319 < .36 and u < .78) else None)
        for i in range(9): a = R.random() * 6.283; p = F(.2 + .7 * R.random(), a / 6.28319); d = V((math.cos(a), math.sin(a), 0)); oss(p - d * .05, p + d * (.18 + .12 * R.random()) + V((0, 0, .16 * R.random())), .034, t)
        for i in range(8): p = V((0, -.30, .10 + .11 * i)); ponta(p, p + V((0, -.24, .20)), .055, OSSO2, t)
        focinho(t, (0, .22, .90), .38, .17, .19, math.radians(-14 + incl * 40), .5 if not anda else .2, 7); tubo("pescoco", linha((0, 0, .74), (0, .26, .90), 8), [.16] * 8, CARNE, t, S=14, rug=.4)
        for s in (-1, 1): tubo("chifre", curva([(s * .14, .26, 1.02), (s * .40, .20, 1.14), (s * .52, .30, 1.36), (s * .40, .42, 1.52)], 22), [.070 * (1 - i / 22) ** .7 + .001 for i in range(22)], OSSO2, t, S=12, rug=.15)
        for s in (-1, 1):
            o = V((s * .52, .02, .74)); bola(o, .20, NEGRA, t, .6); [ponta(o + V((s * .06, -.02, .10)), o + V((s * (.20 + .10 * i), -.06 * i, .42 - .12 * i)), .055, OSSO2 if i % 2 else FERRO, t) for i in range(3)]
            a = (.45 * math.sin(fa + (0 if s > 0 else 3.14159)) + .25) if anda else brs; c = o + V((s * .12 * (1 if anda else .4), math.sin(a), -math.cos(a))) * .46; a2 = a + (.55 if anda else .35); m = c + V((-s * (.0 if anda else .22), math.sin(a2), -math.cos(a2))) * .52
            tubo("braco", linha(o, c, 12), [.120 * (1 + .35 * math.sin(i * .57)) for i in range(12)], CARNE, t, S=14, rug=.35); tubo("ante", linha(c, m, 12), [.105 * (1 + .45 * math.sin(i * .30)) for i in range(12)], NEGRA, t, S=14, rug=.4); oss(c + V((s * .09, 0, .06)), m + V((s * .10, 0, 0)), .048, t); bola(m, .155, NEGRA, t, .5); caveira(t, c + V((s * .08, 0, 0)), 1.1, (0, 0, s * 1.57))
            d = (m - c).normalized(); [ponta(m + V((x * .5, 0, 0)), m + d * .30 + V((x * 1.2, .06, 0)), .046, OSSO2, t) for x in (-.16, -.05, .06, .16)]
            tubo("corrente", [m - d * .08 + V((math.cos(i * .5) * .15, math.sin(i * .5) * .15, .012 * i - .1)) for i in range(26)], [.014 + .012 * (i % 2) for i in range(26)], FERRO, t, S=7)
            b_ = o + V((-s * .10, .16, -.24)); a3 = a * .6 + .8 + .2 * math.sin(fa * 2); c3 = b_ + V((s * .10, math.sin(a3), -math.cos(a3))) * .28; oss(b_, c3, .046, t); m3 = c3 + V((-s * .06, .20, .10)); oss(c3, m3, .036, t); [ponta(m3, m3 + V((x, .13, .02)), .016, OSSO2, t, n=7) for x in (-.05, 0, .05)]      # par de braços menores
        for s in (-1, 1):
            ph = fa + (0 if s < 0 else 3.14159); a = .42 * math.sin(ph) if anda else (.12 * -s); fl = .55 * max(0, math.cos(ph)) if anda else (.15, .1, .05, .25, .55, .4)[k]; h = V((s * .22, 0, .80 + sobe)); j = h + V((s * .08, math.sin(a + fl * .6), -math.cos(a + fl * .6))) * .40; p = j + V((0, math.sin(a - fl * .7), -math.cos(a - fl * .7))) * .38; p.z = max(.06, p.z)
            tubo("coxa", linha(h, j, 10), [.165 * (1 - .25 * i / 9) for i in range(10)], CARNE, e, S=14, rug=.35); tubo("canela", linha(j, p, 10), [.125 * (1 - .15 * i / 9) for i in range(10)], NEGRA, e, S=14, rug=.4); oss(j + V((s * .05, .09, 0)), p + V((s * .04, .07, .02)), .044, e); caveira(e, j + V((0, .11, 0)), 1.25, (0, 0, math.radians(180))); bola(p + V((0, .06, 0)), .145, NEGRA, e, .5, (1, 1.4, .6)); [ponta(p + V((x, .16, 0)), p + V((x * 1.4, .36, -.04)), .040, OSSO2, e, n=8) for x in (-.09, 0, .09)]
        for i in range(9): x = (R.random() - .5) * .7; p = V((x, (R.random() - .5) * .3, .0)); tubo("tripa", linha(p, p + V((.1 * (R.random() - .5), .08 * math.sin(fa + i), -.34 - .2 * R.random())), 10), [.032 * (1 - j_ / 10) + .003 for j_ in range(10)], CARNE, t, S=8, rug=.4)
        return e
    for q in range(12):
        e = corpo(q)
        for d in range(8): e.rotation_euler = (0, 0, math.radians(-d * 45 - 90)); foto("colosso", d, q, [(1, 0), (2, 3), (0, 8), (1, 10), (6, 2)])
        some(e)
print("FEITO")

if "juiz" in GRUPOS:                                              # Julgamento das Almas: o juiz encapuzado é a balança; colunas = os braços pendem de um lado e do outro
    infernal(); mira(1.62, 4.1); luz("AREA", 190, (1, .80, .66), (-1.8, -3.4, 3.8), .6); luz("AREA", 40, (.55, .20, 1), (2.4, 1.6, 3.0), .7); [setattr(o.data, "energy", o.data.energy * .45) for o in bpy.data.objects if o.type == "LIGHT" and o.data.color[2] > .9]; ALMA = fosco("alma", (.3, .05, .8), .5, (.42, .10, 1.0), 5.0); R = random.Random(21)
    PANO = pele("pano", (.002, .001, .003), (.026, .010, .020), 7, .55, 1.0, .02, verniz=.15)
    def juiz(q):
        e = vazio("eixo"); th = (0, .08, .17, .25, .10, -.12, -.27, -.33)[q]; R = random.Random(21)
        def manto(u, v):                                          # u de baixo para cima; aberto na frente, com pregas fundas e barra rasgada
            a = 6.28319 * v - 1.5708; r = .30 + .62 * (1 - u) ** 1.6; pr = 1 + (.13 * (1 - u) + .03) * math.sin(a * 13 + 2 * math.sin(a * 3) + .3 * math.sin(q * .785 + u * 5)); z = .02 + 2.02 * u
            return V((math.cos(a) * r * pr * 1.08, math.sin(a) * r * pr * .74 + .08, z + (.16 * noise.noise(V((a * 4, 3, 1))) if u < .02 else 0)))
        grade("manto", manto, 50, 150, PANO, e, lambda u, v: (u > .42 and (v < .075 or v > .925)) or (u < .34 and noise.noise(V((v * 42, u * 4, 2))) > -.05 + u * 1.6))
        bola((0, .06, 1.52), .20, ALMA, e, .5, (1, .6, 1.5))
        for i in range(7):
            for s in (-1, 1): tubo("cost", [V((s * (.34 - .012 * i) * math.sin(.10 + 2.2 * j / 13), -.30 + .30 * (1 - math.cos(1.5 * j / 13)), 1.10 + .115 * i + .06 * math.sin(3 * j / 13))) for j in range(14)], [.032 * (1 - .3 * j / 13) for j in range(14)], OSSO2, e, S=9, rug=.2)
        tubo("esterno", linha((0, -.32, 1.12), (0, -.31, 1.86), 12), [.035 + .012 * (i % 2) for i in range(12)], OSSO2, e, S=9, rug=.2)
        def capuz(u, v): a = 3.14159 * (v * 1.36 - .18); r = .40 * (1 + .05 * math.sin(v * 40)) * (1 - .30 * u ** 2); return V((math.cos(a) * r * (1 - .15 * u), -.40 + .74 * u + .05 * math.sin(a), 2.32 + math.sin(a) * r * 1.35 + .08 * u))
        grade("capuz", capuz, 26, 60, PANO, e); caveira(e, (0, -.20, 2.34), 3.2, (math.radians(-16), 0, 0), OSSO2); [bola((s * .105, -.34, 2.40), .060, fosco("vazio_", (.001, .0, .001), 1, spec=0), e, .1, (1, .7, 1)) for s in (-1, 1)]
        for s in (-1, 1):
            tubo("chifre", curva([(s * .20, -.10, 2.62), (s * .52, -.06, 2.66), (s * .80, -.10, 2.96), (s * .62, -.16, 3.30)], 24), [.085 * (1 - i / 24) ** .7 + .002 for i in range(24)], OSSO2, e, S=13, rug=.18)
            for i in range(3): p = V((s * (.36 + .15 * i), -.06, 2.02 + .03 * i)); ponta(p, p + V((s * .10, -.04, .30 - .05 * i)), .050, FERRO if i % 2 else OSSO2, e)
        for i in range(5): x = (i - 2) * .13; p = V((x, -.16, 2.72 - abs(x) * .5)); ponta(p, p + V((x * .5, 0, .34 - abs(x) * .7)), .042, FERRO, e)
        for s in (-1, 1):                                         # braço, mão, corrente e prato
            o = V((s * .36, -.04, 1.98)); inc = th * s; d1 = V((s * math.cos(.12 + inc), -.10, math.sin(.12 + inc))); c = o + d1 * .52; d2 = V((s * math.cos(-.10 + inc), -.22, math.sin(.22 + inc))); m = c + d2 * .56
            def manga(u, v, o=o, c=c, d1=d1): a = 6.28319 * v; r = .13 + .16 * u ** 1.5; p = o.lerp(c, u * 1.30); return p + V((0, math.cos(a) * r * .8, math.sin(a) * r - .22 * u * max(0, -math.sin(a)) - .02)) * (1 + .10 * math.sin(a * 9))
            grade("manga", manga, 44, 90, PANO, e, lambda u, v: u > .45 and noise.noise(V((v * 24, u * 3, s * 5))) > .55 - u * .75); oss(c - d1 * .10, m, .060, e); oss(c + V((0, .05, .02)), m + V((0, .04, .02)), .042, e); bola(m, .070, OSSO2, e, .3)
            for i in range(4): f = m + V((s * .04, (i - 1.5) * .045, .0)); ponta(f, f + V((s * .06, 0, -.20)), .022, OSSO2, e, (s * .06, 0, 0), n=9)
            pr = m + V((s * .03, -.02, -1.02)); tubo("corrente", linha(m, pr + V((0, 0, .46)), 26), [.014 + .013 * (i % 2) for i in range(26)], FERRO, e, S=7)
            for i in range(3): a = i * 2.0944 + .5; tubo("corr", linha(pr + V((0, 0, .46)), pr + V((math.cos(a) * .24, math.sin(a) * .24, .06)), 16), [.009 + .009 * (j % 2) for j in range(16)], FERRO, e, S=6)
            grade("prato", lambda u, v, pr=pr: pr + V((math.cos(6.28319 * v) * .27 * math.sin(1.6 * u), math.sin(6.28319 * v) * .27 * math.sin(1.6 * u), .10 - .20 * math.cos(1.6 * u))), 14, 40, FERRO, e)
            if s < 0: bola(pr + V((0, 0, .10)), .13, CARNE, e, .5, (1, 1, 1.1)); [tubo("veia", linha(pr + V((0, 0, .18)), pr + V((x, 0, .34)), 7), [.026 * (1 - .4 * j / 6) for j in range(7)], CARNE, e, S=9) for x in (-.07, .06)]; [tubo("pinga", linha(pr + V((x, -.24, .04)), pr + V((x, -.26, -.14 - .1 * R.random())), 7), [.014 * (1 - j / 8) for j in range(7)], SANGUE, e, S=7) for x in (-.10, .02, .12)]
            else: [caveira(e, pr + V((x, y, .10 + z)), 1.05, (0, 0, g)) for x, y, z, g in ((-.10, -.06, 0, .3), (.10, -.05, 0, -.4), (0, .06, .02, 0), (0, -.02, .15, .1))]
        for i in range(12): a = 6.28319 * i / 12; caveira(e, (math.cos(a) * .92, math.sin(a) * .68 + .08, .08), .9 + .5 * R.random(), (R.random() * .6 - .3, 0, a + 1.57 + R.random() - .5))
        return e
    for q in range(8):
        if TESTE and q not in (0, 6): continue
        if not TESTE and pula("juiz", 0, q): continue
        e = juiz(q); foto("juiz", 0, q); some(e)
