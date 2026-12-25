# Enfeites das lojas em 3D (manequins vestidos, estante de tecidos, pães): mesma câmera, luz e materiais de fazenda_pecas.py.
# uso: blender -b --factory-startup --python loja_pecas.py -- <pasta> nada      depois: python fazenda_pecas.py <pasta> <godot/assets/objetos>
import os
_f = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "fazenda_pecas.py"), encoding="utf-8").read()
exec(_f[:_f.index('if tem("cerca")')])
VINHO = pele("vinho", (.10, .008, .014), (.34, .030, .045), 8, .8, .5, .005)
AZUL = pele("azul", (.010, .022, .085), (.035, .085, .30), 8, .8, .5, .005)
VERDE = pele("verde", (.012, .050, .020), (.045, .17, .065), 8, .8, .5, .005)
OCRE = pele("ocre", (.22, .12, .02), (.60, .38, .09), 8, .8, .5, .005)
OURO = pele("ouro", (.40, .24, .05), (.90, .64, .20), 9, .3, .4, .004)
PAO = pele("pao", (.26, .11, .030), (.74, .44, .15), 7, .7, .7, .010)
for nome, tec, forro in (("loja_manequim0", VINHO, LINHO), ("loja_manequim1", AZUL, OURO)):
    e = raiz(-20)
    for i in range(3): a = i * 2.094 + .4; pau((0, 0, .14), (math.cos(a) * .27, math.sin(a) * .27, .015), .026, e, MAD2, (0, 0, .03))
    pau((0, 0, .10), (0, 0, .62), .030, e, MAD2)
    perfil = [(.34, .30), (.45, .285), (.60, .255), (.78, .215), (.94, .165), (1.02, .150), (1.12, .170), (1.26, .205), (1.38, .215), (1.46, .185), (1.52, .100), (1.55, .062)]
    def corpo(u, v, k=1.0):
        q = u * (len(perfil) - 1); i = min(int(q), len(perfil) - 2); t = q - i; z = perfil[i][0] * (1 - t) + perfil[i + 1][0] * t; r = perfil[i][1] * (1 - t) + perfil[i + 1][1] * t
        a = 6.28319 * v; s = max(0, (1.0 - z) / .66); r = r * k * (1 + .13 * s * math.sin(a * 9 + z * 2) + .05 * s * math.sin(a * 5)); return V((math.cos(a) * r * 1.02, math.sin(a) * r * .78, z))
    grade("vestido", corpo, 60, 120, tec, e)
    laco((0, 0, 1.0), .150, e, 2, 2, .035, OURO, .017)                                  # cinto
    grade("frente", lambda u, v: corpo(.02 + .90 * u, .715 + .075 * v * (1 - .35 * u), 1.035), 40, 10, forro, e)
    for s in (-1, 1):                                                                    # mangas soltas
        P = linha((s * .175, 0, 1.40), (s * .37, -.05, .86), 14, (s * .05, 0, .04)); tubo("manga", P, [.075 + .0045 * i + .006 * math.sin(i * 1.3) for i in range(14)], tec, e, S=18, rug=.12); laco((s * .37, -.05, .87), .125, e, 2, 1, 0, OURO, .013)
    tubo("gola", [V((0, 0, z)) for z in (1.47, 1.53, 1.58)], [.125, .098, .110], forro, e, S=20, rug=.06)
    pau((0, 0, 1.52), (0, 0, 1.68), .045, e, TABUA); bola((0, 0, 1.75), .088, TABUA, e, .02, (.9, .95, 1.25)); bola((0, 0, 1.87), .026, OURO, e)
    foto2(nome, 150, 230, .92); some(e)
e = raiz(-45); R.seed(3)                                                                  # estante de tecidos
for x in (-.62, .62):
    for y in (-.20, .20): caixa((x, y, .66), (.07, .07, 1.34), MAD2, e)
for i in range(4): caixa((0, 0, .10 + i * .40), (1.34, .50, .045), TABUA, e)
cores = [VINHO, AZUL, OCRE, VERDE, PANOR, LINHO, CROSTA, AZUL, VINHO, LINHO, VERDE, OCRE]
for l in range(3):
    for i in range(4):
        x = -.45 + i * .30; z = .10 + l * .40 + .145; m = cores[(l * 4 + i) % 12]; tubo("rolo", linha((x, .20, z), (x + .01, -.33, z), 8), [.122 + .004 * R.random() for _ in range(8)], m, e, S=22, rug=.05)
        for r in (.10, .068, .036): laco((x + .01, -.335, z), r, e, 1, 1, 0, m, .010)
        tubo("eixo", linha((x, -.30, z), (x, -.37, z), 3), [.018] * 3, MAD, e, S=10)
grade("caido", lambda u, v: V((.20 + .34 * v, -.27 - .05 * math.sin(3.14 * min(1, u * 2)), 1.36 - .55 * u + .02 * math.sin(v * 11))), 24, 20, OCRE, e)
foto2("loja_rolos", 220, 230, .66); some(e)
e = raiz(-45); R.seed(5)                                                                  # pães sobre um pano, para o balcão
grade("toalha", lambda u, v: V((-.62 + 1.24 * u, -.26 + .52 * v, .012 + .010 * noise.noise(V((u * 6, v * 5, 0))))), 30, 16, LINHO, e)
for i, (x, y, z, g, c) in enumerate(((-.46, .08, .08, .3, 1), (-.44, -.13, .08, -.2, 1), (-.45, -.02, .19, .1, 1), (-.02, .10, .075, 1.3, 0), (.14, -.10, .075, 1.6, 0), (.08, .02, .18, 1.1, 0), (.46, .07, .07, 0, 2), (.50, -.12, .07, 0, 2), (.35, -.04, .07, 0, 2), (.44, -.02, .17, 0, 2))):
    t = ((1.9, .85, .75), (1.25, 1.15, .85), (1, 1, .8))[(1 if c == 0 else 0 if c == 1 else 2)]; b = bola((x, y, z), .092 if c < 2 else .075, PAO, e, .05, t); b.rotation_euler = (0, 0, g)
foto2("loja_paes", 200, 140, .10); some(e)
print("FEITO")
