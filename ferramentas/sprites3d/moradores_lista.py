# Quem é quem (lido por moradores.py): GENTE[nome] = (sexo, função que veste). Ordem: pele e medidas, roupa de baixo, de cima, cabeça, o que carrega.
CLARA, MORENA, PARDA, NEGRA = (1.05, 1., .96), (.80, .68, .58), (.62, .47, .37), (.40, .29, .23)
GENTE = {}
def gente(nome, sexo):
    def d(f): GENTE[nome] = (sexo, f); return f
    return d
def corpo(tom, sobr="#2a1a10", barriga=0.): E.sobr = sobr; E.barriga = barriga; pintar_pele(tom); medir()
def leva(tipo, f=None, *a, **k):
    if tipo == "frente": E.kw = k; k = {}
    E.poses.append((tipo, len(E.grupos))); [E.grupos.append(grupo(x, *a, **k) if not k else grupo(lambda: x(*a, **k))) for x in (f if isinstance(f, list) else [f] if f else [])]
osso_g = lambda n, o=P: [prende(x, o) for x in C.lista[n:]]
def nas_costas(f, p, giro=None, osso=S3):
    """objeto preso nas costas ou no quadril, no lugar p"""
    n = len(C.lista); f(); M4 = Matrix.Translation(p) @ (giro or Matrix.Identity(3)).to_4x4()
    for o in C.lista[n:]: o.matrix_world = M4 @ o.matrix_world; bpy.context.view_layer.update(); mw = o.matrix_world.copy(); b = C.arm.data.bones[osso]; o.parent = C.arm; o.parent_type = "BONE"; o.parent_bone = osso; o.matrix_parent_inverse = (C.arm.matrix_world @ b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted(); o.matrix_basis = mw
RX, RY, RZ = [lambda g, e=e: Matrix.Rotation(rad(g), 3, e) for e in "XYZ"]


@gente("padeira", "F")
def _():
    corpo(CLARA, "#5a3216", .035); camisa(pn("#efe3c8"), .52, fofa=.020); saia(pn("#8a3d22"), .09, .33, barra=pn("#d9a35a")); corpete(cr("#5b3218"), pn("#e8d9b0"), 1.03, 1.24); decote(pn("#efe3c8")); avental(pn("#f4efe2"), .36, False, 58, off=.036); sapato(cr("#4a2c18"))
    touca(pn("#f6f1e6"), pn("#b5482f")); cabelo("coque", "#6b3a18"); leva("frente", cesto, .15, .10, paes)
@gente("cozinheira", "F")
def _():
    corpo(MORENA, "#1c120c", .06); camisa(pn("#d8c79c"), .52); saia(pn("#3f5a3a"), .09, .34, barra=pn("#c7a45c")); corpete(pn("#2f4a30"), pn("#d8c79c")); avental(pn("#e9ddc4", "sujo", "#a5825a", 5), .30, True, 62, tira=pn("#e9ddc4")); decote(pn("#d8c79c")); sapato(cr("#3a2416"))
    lenco(estampa(pn("#a83a2c"), "poa", hx("#f0dcb0"), (9, 0, 9), .30), pn("#7d2418")); brincos(LATAO()); cabelo("coque", "#2b1a10"); leva("ergue", colherpau); leva("cintura")
@gente("taverneira", "F")
def _():
    corpo(CLARA, "#6e2a10"); camisa(pn("#f0e6d0"), .40, 1.47, fofa=.030); decote(pn("#f0e6d0"), 1.455, .022); saia(pn("#5a2430"), .11, .33, barra=pn("#c98f3a")); corpete(cr("#3c2418"), pn("#d9b45c"), 1.03, 1.33, .026); avental(pn("#e6dac0"), .55, False, 48, off=.040); cinto(cr("#2c1a10"), off=.044)
    bolsinha(-40, .97, cr("#6a4020")); cabelo("ondulado", "#8a3415"); colar(LATAO(), gema("rubi", (.6, .02, .02), .2)); botas(cr("#3c2418"), .30); leva("frente", bandeja, z=-.24, y=-.34)
@gente("tecela", "F")
def _():
    corpo(MORENA, "#1c120c"); camisa(pn("#e8d6b8"), 1., fofa=.012); saia(estampa(pn("#5b2f6e"), "listra", hx("#d8a742"), (0, 0, 9), .14), .08, .34, barra=pn("#d8a742")); colete(pn("#442356"), 1.0, .03, borda=pn("#d8a742")); anel(B.TOR, 1.0, 1.075, .034, .036, pn("#d8a742"), S1, esp=.010, borda=pn("#8c5a1e"))
    xale(estampa(pn("#c2553a"), "xadrez", hx("#f0d9a0"), (12, 12, 0), .4), pn("#f0d9a0"), 1.30); sapato(cr("#4a2c18")); cabelo("trancas", "#22140c"); brincos(LATAO()); leva("debaixo", tecido_, "#2f6f7c", "#e6c36a"); leva("cintura" if False else "fecha")
@gente("costureira", "F")
def _():
    corpo(CLARA, "#3a2010"); camisa(pn("#f1ead8"), .98, fofa=.022); saia(pn("#2f4f7a"), .09, .32, barra=pn("#dfe6ee")); colete(pn("#23405f"), .98, .05, borda=pn("#dfe6ee"), bot=4); gola(pn("#f1ead8"), 1.50, 1.565, .022, .024); avental(pn("#dfe3e6"), .62, False, 40, off=.042); cinto(cr("#4a2c18"), off=.046)
    P_ = cola([tronco(FR - .55, z, .0, 1.) for z in np.linspace(1.12, 1.44, 8)] + [V((-.09, .05, 1.555)), V((0, .10, 1.55)), V((.09, .05, 1.555))] + [tronco(FR + .55, z, .0, 1.) for z in np.linspace(1.44, 1.04, 9)], .036); tubo(P_, .010, mat("fita", (.72, .55, .12), (.5, .3, .05), 8, .6), S3, 6, chato=.35)
    bolsinha(-32, 1.02, pn("#b03540"), .050, .055); cabelo("rabo", "#4a2814"); oculos(LATAO()); sapato(cr("#3a2416")); leva("debaixo", tecido_, "#a83a4a", "#f1ead8"); leva("fecha")
def _lenhador(xad, cab, barba, tom, colete_, chap):
    corpo(tom, cab, .02); camisa(estampa(pn(xad), "xadrez", (.012, .010, .012), (9, 0, 12), .5, 1.6), .55); calca(pn("#5a4630"), .12, .016, .012); suspensorio(cr("#3a2214")) if not colete_ else colete(cr(colete_), .96, .06, borda=mat("la", (.55, .46, .33), (.30, .22, .13), 40, .95, 0, 1., .02, .3, pelo=.6)); cinto(cr("#2c1a10")); botas(cr("#4a2c18"), .40, mat("la2", (.50, .42, .30), (.28, .2, .12), 40, .95, 0, 1., .02, .3, pelo=.6)); luvas(cr("#6b4a28"), .03); bolsinha(125, 1.0, cr("#5a3a1c"), .06); cabelo("curto", cab, barba); chap()
    leva("ombro", machado); leva("fecha")
gente("lenhador", "M")(lambda: _lenhador("#a5241a", "#7a3412", "cheia", CLARA, None, lambda: gorro(pn("#3f4a2c"), pn("#6b7a44"))))
gente("lenhador2", "M")(lambda: _lenhador("#3c6a34", "#20140c", "longa", MORENA, "#6a4524", lambda: None))
@gente("escriba", "M")
def _():
    corpo(CLARA, "#b8b2a8"); baixo("#d9ceb4"); casaco(pn("#27365e"), .10, pn("#c39a45"), off=.030, abre=.05, bot=0); gola(pn("#d9ceb4"), 1.50, 1.57); cinto(cr("#4a2c18"), off=.048); [nas_costas(lambda q=q: pergaminho((0, 0, 0), (0, .25, 1), .24, q), p, None, P) for q, p in (("#8c2a22", (-.215, .06, .98)), ("#2f6b35", (-.225, .00, .95)))]; bolsinha(-128, 1.0, cr("#5a3a1c"), .065, .06)
    sapato(cr("#3a2416")); cabelo(None, "#c9c4ba", "longa"); boina(pn("#1f2b4c")); oculos(LATAO()); leva("livro", livro, True); leva("escreve", pena_escrever)
@gente("encarregada", "F")
def _():
    corpo(NEGRA, "#0e0806", .02); camisa(pn("#efe6d2"), 1., fofa=.012); saia(pn("#1f4a48"), .08, .31, barra=pn("#d2a850")); colete(pn("#17383a"), .97, .045, borda=pn("#d2a850"), bot=4); colar(LATAO(), gema("esm", (.05, .4, .2), .2)); sapato(cr("#3a2416")); cabelo("coque", "#0e0806"); brincos(LATAO()); oculos(LATAO()); leva("livro", livro, True); leva("escreve", pena_escrever)
@gente("papeleira", "F")
def _():
    corpo(PARDA, "#140d08"); camisa(pn("#e9dfc6"), 1., fofa=.010); saia(pn("#b98a3c"), .08, .31, barra=pn("#6b2f22")); colete(pn("#6b2f22"), .97, .045, borda=pn("#e2bd66"), bot=4); xale(pn("#e0cfa2"), pn("#b98a3c"), 1.30, False); cinto(cr("#4a2c18"), off=.044); sapato(cr("#4a2c18")); cabelo("coque", "#1b110a"); brincos(LATAO()); oculos(LATAO())
    nas_costas(lambda: [tubo([(0, 0, -.24), (0, 0, .24)], .060, cr("#6a4020"), None, 18), [pergaminho((x, y, .26), (0, .06, 1), .22, "#8c2a22") for x, y in ((-.025, 0), (.025, .012), (0, -.026))]], (.02, .205, 1.28), RY(24)); leva("frente", pergaminhos, z=-.26)
@gente("feirante", "F")
def _():
    corpo(PARDA, "#140d08", .015); camisa(pn("#f0e4c6"), .45, 1.50, fofa=.026); saia(estampa(pn("#b5432a"), "listra", hx("#f0c04c"), (0, 0, 8), .20), .09, .35, barra=pn("#2f6b5a")); anel(B.TOR, .99, 1.08, .032, .036, pn("#2f6b5a"), S1, esp=.010, borda=pn("#f0c04c")); decote(pn("#f0e4c6"), 1.475, .02); sapato(cr("#5a3a1c")); avental(pn("#e8d49c"), .60, False, 44, off=.044)
    lenco(pn("#e0a52c"), pn("#b5432a")); brincos(LATAO()); colar(pn("#b5432a"), LATAO(), 1.42); pulseira(LATAO(), 3); cabelo("longo", "#1b110a"); leva("frente", cesto, .16, .11, frutas)
@gente("feirante2", "M")
def _():
    corpo(MORENA, "#20140c", .05); camisa(pn("#e6d9b8"), .52); calca(pn("#4d5a3c"), .12, .018, .015); avental(estampa(pn("#2f6f4e"), "listra", hx("#e9e0c8"), (11, 0, 0), .5), .55, True, 60, tira=cr("#4a2c18")); botas(cr("#5a3a1c"), .30); chapeu(PALHA(), .20, .105, .10, pn("#a8331f"), .012, .02); cabelo("curto", "#20140c", "curta"); leva("frente", cesto, .17, .12, frutas)
@gente("oleira", "F")
def _():
    corpo(MORENA, "#1c120c"); camisa(pn("#c9b48a"), .50); saia(pn("#6f7a4a"), .10, .32, barra=pn("#c9763a")); avental(cr("#8a5632"), .40, True, 60, off=.036); [bola(tronco(rad(-90 + a), z, .036, 1.), .018 + .008 * (i % 3), BARRO(), S1, (1, .25, 1.2), .3) for i, (a, z) in enumerate(((-22, 1.12), (14, 1.2), (30, 1.08), (-8, 1.27)))]; sapato(cr("#5a3a1c"))
    lenco(pn("#c9763a"), pn("#7a3a1c")); cabelo("coque", "#2b1a10"); brincos(BARRO()); leva("frente", jarra, .92, z=-.34, y=-.27)
@gente("carregador", "M")
def _():
    corpo(PARDA, "#140d08"); camisa(pn("#b9a67c"), 0, 1.50); calca(pn("#54432c"), .12, .018, .016); cinto(pn("#a8331f"), CORDA(), .026, 1.03, .07); suspensorio(cr("#4a2c18")); botas(cr("#4a2c18"), .24); luvas(cr("#7a5530"), .02); lenco(pn("#a8331f"), None); cabelo(None, "#1b110a", "curta"); nas_costas(corda_, (.205, .02, .95), RZ(90) @ RX(8), P); E.carga = (-.02, .03, .095); E.giro = RZ(84); leva("carga", caixote, 1.05); leva("fecha")
def _ferreiro(cab, barba, tom, cor):
    corpo(tom, cab, .03); camisa(pn(cor), .30, 1.52); calca(pn("#3b3128"), .12, .016, .010); botas(cr("#2c1c12"), .38); avental(cr("#6a3f20"), .40, True, 72, barra=cr("#3a2212"), tira=cr("#3a2212"), larg=.135); cinto(cr("#2c1a10"), ACO(), .044, 1.03, .055); luvas(cr("#7a4a22"), .09); nas_costas(lambda: [haste(.34, PAU((.2, .1, .05)), .011), tubo(bez([(0, 0, .22), (.02, 0, .28), (.03, 0, .36)], 8), .009, ACO(), None, 7), tubo(bez([(0, 0, .22), (-.02, 0, .28), (-.02, 0, .36)], 8), .009, ACO(), None, 7)], (.195, .04, .92), RX(12), P)
    cabelo("curto" if cab != "#8f8a82" else None, cab, barba); leva("martelo", martelo); leva("fecha")
gente("ferreiro", "M")(lambda: _ferreiro("#3a1c0c", "longa", MORENA, "#8c2f1c")); gente("ferreiro2", "M")(lambda: _ferreiro("#8f8a82", "cheia", CLARA, "#4a5058"))
@gente("druida", "F")
def _():
    corpo(CLARA, "#5a3a1c"); camisa(pn("#7c8a4a"), 1.); saia(pn("#35502c"), .07, .30, barra=pn("#a5873c"), ras=.12, sem=3); colete(cr("#5a3f22"), .97, .02, borda=pn("#a5873c")); manto(pn("#2c4426"), z1=.16, sem=2, ras=.18, barra=pn("#6b7a34")); capuz(pn("#2c4426"), pn("#a5873c")); gola(pn("#2c4426"), 1.46, 1.56, .050, .030)
    [folha(tronco(a, 1.47 - .035 * j, .050 + .010 * j), (math.cos(a), math.sin(a), -.9), .085, VERDE() if (i + j) % 4 else mat("outono", (.45, .20, .03), (.2, .07, .01), 14, .6), S3, (0, 0, 1)) for j in range(3) for i, a in enumerate(np.linspace(0, TAU, 22, endpoint=False) + j * .14)]; [flor(volta(CAB, FR + s, 1.79, .050), (math.sin(s), -1, .5), .034, pn("#f3ead2"), LATAO(), H) for s in (-.62, -.30, .30, .62)]
    cinto(cr("#4a2c18"), LATAO(), .042); bolsinha(-42, 1.0, cr("#5a3a1c"), .055, .05); bolsinha(-138, 1.0, cr("#5a3a1c"), .055, .05); cabelo("longo", "#a5642c"); sapato(cr("#4a2c18")); m = PAU((.24, .13, .06))
    def topo(): [tubo(bez([(0, 0, 1.02), (math.cos(a) * .10, math.sin(a) * .10, 1.10), (math.cos(a) * .09, math.sin(a) * .09, 1.24), (math.cos(a + 1) * .03, math.sin(a + 1) * .03, 1.33)], 14), [.016 - .0008 * i for i in range(14)], m, None, 8, .1) for a in (0, 2.1, 4.2)]; cristal((0, 0, 1.12), .13, .030, gema("seiva", (.12, .55, .12), .8)); [folha((math.cos(a) * .09, math.sin(a) * .09, 1.05 + .05 * (i % 4)), (math.cos(a), math.sin(a), .5), .075, VERDE()) for i, a in enumerate(np.linspace(0, 6, 9))]
    leva("cajado", cajado_, m, topo); leva("fecha")
@gente("boticaria", "F")
def _():
    corpo(CLARA, "#20140c"); camisa(pn("#d8d2c0"), 1., fofa=.012); saia(pn("#1f4f52"), .07, .32, barra=pn("#b98f46")); corpete(pn("#173a40"), pn("#b98f46"), 1.03, 1.33); manto(pn("#1b3f46"), z1=.55, sem=5, ras=.05, barra=pn("#b98f46")); gola(pn("#d8d2c0"), 1.49, 1.57); cinto(cr("#4a2c18"), LATAO(), .034, 1.03, .06)
    for i, (a, c) in enumerate(((-150, (.10, .55, .20)), (-128, (.60, .10, .12)), (-52, (.15, .35, .75)), (-30, (.65, .45, .06)))): p = tronco(rad(a), .985, .062, 1.); torno([(.001, -.035), (.022, -.033), (.024, .012), (.009, .028), (.009, .044)], gema("frasco%d" % i, c, .35), P, p, seg=14); bola(p + V((0, 0, .048)), .011, PAU(), P, seg=8)
    chapeu(pn("#173a40"), .175, .100, .15, pn("#b98f46"), .018, .03); pena((.10, .02, 1.80), (.35, .6, .8), .20, pn("#6f9a7a"), H, (0, -1, 0)); cabelo("longo", "#24140c"); sapato(cr("#3a2416")); leva("frente", cesto, .14, .09, ervas)
@gente("lavadeira", "F")
def _():
    corpo(PARDA, "#140d08", .02); camisa(pn("#a9c4d4"), .46, fofa=.012); saia(pn("#d9cdb2"), .16, .31, barra=pn("#6f95ad")); avental(pn("#6f95ad"), .45, False, 60, off=.034); cinto(pn("#e8dfc8"), CORDA(), .038, 1.03, .05); lenco(estampa(pn("#e8dfc8"), "poa", hx("#6f95ad"), (9, 0, 9), .35), pn("#6f95ad")); decote(pn("#a9c4d4")); sapato(cr("#5a3a1c")); cabelo("coque", "#1b110a"); leva("quadril", cesto, .165, .12, roupas_); leva("fecha")
@gente("mestra", "F")
def _():
    corpo(CLARA, "#6b5a4a"); camisa(pn("#e6dcc4"), 1.); saia(pn("#2f4a3c"), .08, .31, barra=pn("#b98f46")); colete(pn("#23382e"), .97, .04, borda=pn("#b98f46"), bot=5); gola(pn("#e6dcc4"), 1.50, 1.575); avental(cr("#7a5030"), .66, False, 56, off=.040); cinto(cr("#3a2212"), LATAO(), .046, 1.03, .055)
    [nas_costas(lambda i=i: [tubo([(0, 0, -.05), (0, 0, .05)], .010, PAU(), None, 8), tubo([(0, 0, .05), (0, 0, .11)], .006, ACO(), None, 7)], tuple(tronco(rad(a), .985, .070, 1.)), RX(5), P) for i, a in enumerate((-122, -112, -64, -54))]; cabelo("coque", "#9a8f84"); oculos(LATAO()); sapato(cr("#3a2416")); leva("livro", livro, True); leva("escreve", pena_escrever)
@gente("vo", "F")
def _():
    corpo(CLARA, "#c9c4ba", .03); camisa(pn("#b7a5b8"), 1.); saia(pn("#5b4a63"), .07, .33, barra=pn("#d9cdb8")); xale(estampa(pn("#d9cdb8"), "xadrez", hx("#8a5a78"), (16, 16, 0), .35), pn("#8a5a78"), 1.20); avental(pn("#e6dcc8"), .42, False, 50, off=.036); sapato(cr("#3a2416")); cabelo("coque", "#d8d4cc"); oculos(LATAO()); leva("bengala", bengala); leva("fecha")
@gente("joalheira", "F")
def _():
    o = LATAO(); r = gema("rubi", (.62, .01, .04), .35); corpo(MORENA, "#140d08"); camisa(pn("#8c1f36"), 1., 1.48, fofa=.010); saia(pn("#7a1830"), .06, .36, barra=o, nd=9); saia(pn("#c9a04a"), .30, .24, .032, 1.05, o, .05, 7, FR - rad(24), FR + rad(24)); corpete(pn("#5c1024"), o, 1.03, 1.32, .025); decote(pn("#c9a04a"), 1.455, .024); colar(o, r, 1.40); colar(o, gema("safira", (.03, .10, .6), .35), 1.45); brincos(r); pulseira(o, 3)
    cinto(o, r, .038, 1.035, .035); tubo([volta(CAB, a, 1.772, .017) for a in np.linspace(FR - 1.45, FR + 1.45, 30)], .006, o, H, 7); bola(volta(CAB, FR, 1.782, .020), .015, r, H, (1, .7, 1.3)); cabelo("ondulado", "#1b110a"); sapato(cr("#5c1024")); leva("ergue_l", lambda: [torno([(.022, -.02), (.022, 0), (.019, .002)], o, None, esp=.004), bola((0, 0, .022), .026, gema("diam", (.35, .65, .8), .6), None, (1, 1, 1.1), seg=8)]); leva("fecha")
@gente("carteiro", "M")
def _():
    corpo(CLARA, "#3a2010"); baixo("#efe6cf"); calca(pn("#c9b88e"), .12, .014); casaco(pn("#28508a"), .62, LATAO(), pn("#a8331f"), .026, .045, bot=6, roda=.28); botas(cr("#2c1c12"), .44, cr("#7a4a24")); cinto(cr("#4a2c18"), off=.042); chapeu(pn("#28508a"), .165, .105, .10, pn("#a8331f"), -.02, .05); pena((-.10, .0, 1.81), (-.3, .7, .8), .22, pn("#f1ead9"), H, (0, -1, 0)); cabelo("curto", "#4a2814", "curta")
    tubo(cola([(.12, -.03, 1.54), (.10, -.155, 1.36), (-.05, -.170, 1.18), (-.20, -.06, 1.03), (-.21, .05, 1.02), (-.02, .20, 1.22), (.10, .17, 1.42), (.12, .03, 1.55), (.12, -.03, 1.54)], .042), .013, cr("#5a3a1c"), S2, 6, chato=.4); nas_costas(lambda: [caixa((0, 0, 0), (.24, .10, .19), cr("#7a4a24"), None, .014), grade(lambda u, v: V(((u - .5) * .25, -.058 - .004, .10 - v * .13)), 6, 5, cr("#5a3416"), None, .010, borda=cr("#3a2212")), bola((0, -.070, -.02), .014, LATAO()), [caixa((x, 0, .11 + .012 * i), (.13, .012, .10), PAPEL(), None, .002, RY(g)) for i, (x, g) in enumerate(((-.05, 8), (.04, -10), (0, 3)))]], (-.255, -.01, .93), RZ(-82), P)
    leva("ergue", lambda: [caixa((0, 0, .03), (.15, .010, .10), PAPEL(), None, .002), bola((0, -.010, .03), .013, pn("#a8331f"), None, (1, .4, 1))]); leva("fecha")
def _peixe(f, tom, cab):
    corpo(tom, "#140d08"); camisa(estampa(pn("#e4dcc4"), "listra", hx("#2f5a7c"), (0, 0, 13), .42, 1.), .52); (saia(pn("#3f5a63"), .16, .30, barra=pn("#223a42")) if f else calca(pn("#3b4a50"), .12, .018, .014)); avental(mat("oleado", (.44, .33, .10), (.24, .16, .04), 6, .3, 0, .4, .01, .3, verniz=.5), .38, True, 66, tira=cr("#3a2416"), off=.038); botas(mat("bota", (.10, .12, .10), (.04, .05, .04), 9, .35, 0, .3, .005, .4, verniz=.4), .42); lenco(pn("#2f5a7c"), None) if f else gorro(pn("#2f5a7c"), pn("#e4dcc4")); cabelo("coque" if f else None, cab, None if f else "cheia"); leva("frente", cesto, .16, .09, peixes)
gente("peixeira", "F")(lambda: _peixe(True, PARDA, "#1b110a")); gente("peixeiro", "M")(lambda: _peixe(False, MORENA, "#2b1a10"))
@gente("barqueiro", "M")
def _():
    corpo(MORENA, "#8f8a82"); camisa(pn("#d9d0b8"), .52, 1.50); calca(pn("#5a6a72"), .36, .020, .012); colete(pn("#6b4a2c"), .97, .07, borda=cr("#3a2212")); cinto(CORDA(), CORDA(), .030, 1.03, .035); chapeu(PALHA(), .235, .105, .095, pn("#2f5a7c"), .03, .03); cabelo("curto", "#9a948a", "cheia"); nas_costas(corda_, (.21, .02, .93), RZ(90) @ RX(8), P); leva("fecha")
@gente("cavalarico", "M")
def _():
    corpo(CLARA, "#5a3216"); camisa(pn("#c7b48a"), .52); calca(cr("#7a5a34"), .12, .014, .018); colete(cr("#4a2a16"), .95, .05, borda=cr("#a5763c"), bot=3); botas(cr("#24160e"), .50, cr("#6a4020")); cinto(cr("#2c1a10")); luvas(cr("#5a3a1c"), .03); chapeu(cr("#5a3a1c"), .175, .105, .105, cr("#2c1a10"), -.012, .10); cabelo("curto", "#6b3f1c", "curta"); nas_costas(manta_sela, (.145, .02, 1.555), None, "clavicle_l"); nas_costas(corda_, (-.21, .02, .93), RZ(90) @ RX(8), P); leva("cintura"); leva("fecha")
    E.poses.reverse()
@gente("moleiro", "M")
def _():
    f = pn("#e9e0cc", "farinha", "#b8a582", 4); corpo(CLARA, "#8a7a68", .08); camisa(f, .52); calca(pn("#a89a7c", "calcaf", "#d8ccb0", 5), .12, .018, .014); avental(pn("#f2ebdc", "farinha2", "#c4b08c", 5), .46, True, 66, tira=cr("#6a4a2a")); botas(cr("#6a4a2a"), .28); boina(f); lenco if False else None; cabelo("curto", "#8a6a48", "cheia"); E.carga = (.0, .055, .075); E.giro = RX(-74) @ RZ(0); leva("carga", saco, 1.12); leva("fecha")
@gente("mercador", "M")
def _():
    o = LATAO(); pl = mat("pele", (.42, .29, .16), (.18, .10, .05), 40, .95, 0, 1., .02, .3, pelo=.6); corpo(MORENA, "#140d08", .08); baixo("#e8d8a8"); calca(pn("#3a2c4a"), .18, .020, .02); casaco(pn("#5a2a70"), .16, o, None, .030, .06, bot=5); anel(B.TOR, 1.44, 1.57, .055, .035, pl, S3, FR + rad(22), FR + TAU - rad(22), 44, 5, .02, forma=lambda a, v: (0, 0, .012 * math.sin(a * 23))); mechas_(pl); cinto(pn("#c9a04a"), gema("esm", (.02, .4, .12), .3), .044, 1.03, .07); bolsinha(-38, .97, cr("#7a4a24"), .070, .06); bolsinha(-140, .97, cr("#7a4a24"), .06, .06); turbante(pn("#e6d6a6"), gema("rubi", (.62, .01, .04), .35)); cabelo(None, "#1b110a", "cheia"); sapato(cr("#7a2a1c")); colar(o, o, 1.36); leva("ergue", lambda: [bola((0, 0, 0), .052, cr("#8a5a2c"), None, (1, 1, 1.1), .12), bola((0, 0, .05), .022, cr("#8a5a2c")), [bola((.02 * i - .02, -.03, .07), .014, o, None, (1, 1, .4)) for i in range(3)]]); leva("fecha")
def mechas_(m): [tufo(tronco(a, z, .062), (math.cos(a), math.sin(a), -.7), .055, m, S3, 5, .6, i) for i, (a, z) in enumerate([(a, z) for z in (1.46, 1.51) for a in np.linspace(FR + rad(24), FR + TAU - rad(24), 24)])]
@gente("prefeito", "M")
def _():
    o = LATAO(); corpo(CLARA, "#c9c4ba", .05); baixo("#efe6cf"); calca(pn("#2c2430"), .12, .014); casaco(pn("#6b1a1e"), .12, o, pn("#efe6cf"), .030, .06, bot=6); manto(pn("#2b2434"), z1=.40, sem=1, ras=0, barra=o, folga=.10); cinto(cr("#2c1a10"), o, .044)
    [bola(tronco(a, 1.30 + .16 * (1 + math.sin(a)) / 2 + .10 * abs(math.cos(a)), .044, 1.), .012, o, S3, seg=8) for a in np.linspace(FR - 1.35, FR + 1.35, 19)]; torno([(.001, .004), (.030, .003), (.034, -.003), (.001, -.004)], o, S3, tronco(FR, 1.275, .050, 1.), seg=20, giro=RX(90)); chapeu(pn("#2b2434"), .155, .108, .115, o, -.015, .04); cabelo("curto", "#d8d4cc", "longa"); botas(cr("#24160e"), .36); leva("bengala", bengala); leva("fecha")
@gente("aprendiz", "M")
def _():
    corpo(CLARA, "#7a4a1c"); camisa(pn("#d8c79c"), .50); calca(pn("#4a5a6a"), .12, .014, .008); colete(cr("#7a5030"), .97, .05, borda=cr("#4a2c18"), bot=3); cinto(cr("#3a2212"), off=.036, larg=.055); [bolsinha(a, .99, cr("#5a3a1c"), .055, .05) for a in (-42, 150)]; nas_costas(martelo, (-.205, .03, .94), RX(168) @ RZ(90), P); botas(cr("#4a2c18"), .30); lenco2(pn("#a8331f")); cabelo("curto", "#a5682c"); leva("fecha")
def lenco2(m): anel(B.TOR, 1.47, 1.565, .034, .018, m, S3, nu=50, nv=5, borda=m, forma=lambda a, v: (0, -.01 * (1 - v), -.05 * max(0, -math.sin(a)) ** 5 * (1 - v)))
@gente("viajante", "M")
def _():
    corpo(MORENA, "#2b1a10"); camisa(pn("#b9a67c"), 1.); calca(pn("#4a4032"), .12, .014, .010); colete(cr("#5a3a1c"), .92, .035, borda=cr("#2c1a10"), bot=4); cinto(cr("#2c1a10"), off=.036); manto(pn("#3f5a4a"), z1=.30, sem=4, ras=.16); gola(pn("#3f5a4a"), 1.45, 1.57, .056, .030); botas(cr("#4a2c18"), .46, cr("#7a5030")); chapeu(cr("#5a4024"), .200, .105, .115, cr("#2c1a10"), .0, .09); cabelo("curto", "#3a2212", "curta"); bolsinha(-40, .97, cr("#6a4020"), .06, .05)
    nas_costas(lambda: [tubo([(-.20, 0, 0), (.20, 0, 0)], .062, pn("#8a4a2c"), None, 18, .04), [tubo([(x, 0, 0), (x + .02, 0, 0)], .066, cr("#3a2212"), None, 16) for x in (-.12, .10)]], (0, .30, 1.42), RY(6)); leva("cajado", cajado_); leva("fecha")
@gente("bardo", "M")
def _():
    o = LATAO(); corpo(CLARA, "#5a3216"); camisa(pn("#f0e6cc"), 1., fofa=.022); calca(estampa(pn("#7a1f3a"), "listra", hx("#e0b040"), (14, 0, 0), .12), .2, .012); colete(pn("#1f5a5c"), .94, .05, borda=o, bot=4); gola(pn("#f0e6cc"), 1.50, 1.57, .026, .034); cinto(cr("#5a3a1c"), o, .036); botas(cr("#5a3a1c"), .42, cr("#8a5a30")); manto(pn("#7a1f3a"), z1=.62, larg=.40, sem=6, ras=0, barra=o); chapeu(pn("#1f5a5c"), .175, .105, .095, o, -.01, .10); pena((.10, .02, 1.80), (.5, .7, .55), .30, pn("#e8a53a"), H, (0, -1, 0)); cabelo("ondulado", "#7a4a1c", "curta"); leva("alaude", alaude)
@gente("fregues", "M")
def _():
    corpo(CLARA, "#5a3216", .07); camisa(pn("#7a8a5a"), .52); calca(pn("#5a4630"), .12, .016, .010); suspensorio(cr("#3a2214")); cinto(cr("#2c1a10")); botas(cr("#4a2c18"), .30); boina(pn("#6b4a34")); cabelo("curto", "#7a4a22", "cheia"); leva("ergue", caneca); leva("cintura"); leva("fecha")
    E.poses = [E.poses[2], E.poses[0], E.poses[1]]
# ---- gente que se contrata na Casa dos Ofícios (game/empregados.gd): E.obra diz o gesto do trabalho
@gente("trab_fazendeiro", "M")
def _():
    corpo(MORENA, "#3a2212"); camisa(pn("#c9b27a"), .50); calca(pn("#5a6a3a"), .30, .018, .014); suspensorio(cr("#4a2c18")); cinto(cr("#2c1a10")); botas(cr("#4a2c18"), .36, cr("#6a4a2a")); chapeu(estampa(pn("#cfae62"), "listra", hx("#a8823c"), (0, 0, 40), .4), .215, .110, .100, pn("#7a2f22"), .02, .03); cabelo("curto", "#3a2212", "curta"); lenco2(pn("#7a2f22")); bolsinha(125, .99, pn("#b8a070"), .075, .06); E.obra = "golpe"; leva("ombro", enxada); leva("fecha")
@gente("trab_minerador", "M")
def _():
    corpo(CLARA, "#5a2a12", .05); camisa(pn("#8a8274", "po", "#5a5448", 6), .52); calca(pn("#3f3a34"), .12, .018, .014); colete(cr("#5a3f26"), .96, .06, borda=cr("#2c1a10"), bot=3); cinto(cr("#2c1a10"), off=.036, larg=.06); botas(cr("#2f2018"), .40, cr("#5a3a22")); luvas(cr("#5a3a1c"), .03); cupula(ACO(), 1.775, 1.68, .030, .050, LATAO(), .0, volume=.02); cabelo(None, "#6b3014", "longa"); nas_costas(corda_, (-.21, .02, .93), RZ(90) @ RX(8), P); bolsinha(-40, .97, cr("#5a3a1c"), .07, .06); E.obra = "golpe"; leva("ombro", picareta); leva("fecha")
@gente("trab_aranhas", "F")
def _():
    corpo(CLARA, "#1c1418"); camisa(pn("#3a3348"), 1.); saia(pn("#2c2838"), .12, .30, barra=pn("#8a86a8")); corpete(cr("#2a1c26"), pn("#c9c4dc"), 1.03, 1.33); avental(pn("#6a6480"), .50, False, 50, off=.040); cinto(cr("#1c1218"), LATAO(), .044, 1.03, .05); luvas(cr("#4a3a30"), .10); botas(cr("#1c1412"), .34); capuz(pn("#3a3348"), pn("#8a86a8")); cabelo("longo", "#1c1418"); E.obra = "colhe"; leva("quadril", cesto, .15, .11, lambda r, h: [grupo_em(novelo_, p) for p in ((-.05, .02, h), (.06, -.03, h), (0, .06, h + .03))]); leva("ergue", novelo_)
@gente("trab_cozinheiro", "M")
def _():
    corpo(CLARA, "#4a2a14", .13); camisa(pn("#f2ecdf"), .60); calca(pn("#4a4a52"), .12, .018, .012); avental(pn("#f7f2e6", "chef", "#cbb894", 5), .34, True, 66, tira=pn("#e9ddc4")); lenco2(pn("#a8331f")); touca(pn("#f7f2e6"), pn("#e2d8c2")); cabelo("curto", "#4a2a14", "bigode") if False else cabelo("curto", "#4a2a14", "cheia"); sapato(cr("#2c1a10")); E.obra = "mexe"; leva("ergue", concha); leva("cintura")
@gente("trab_pocoes", "M")
def _():
    o = LATAO(); corpo(MORENA, "#c9c4ba"); baixo("#d9ceb4"); casaco(pn("#3a1f4a"), .14, o, None, .030, .05, bot=4); gola(pn("#2a1636"), 1.49, 1.58); cinto(cr("#3a2212"), o, .048, 1.03, .06)
    for i, (a, c) in enumerate(((-145, (.62, .03, .08)), (-122, (.08, .20, .75)), (-55, (.62, .03, .08)), (-32, (.10, .50, .18)))): p = tronco(rad(a), .985, .066, 1.); torno([(.001, -.035), (.022, -.033), (.024, .012), (.009, .028), (.009, .044)], gema("vidro%d" % i, c, .35), P, p, seg=14); bola(p + V((0, 0, .048)), .011, PAU(), P, seg=8)
    luvas(cr("#4a2c18"), .06); sapato(cr("#2c1a10")); cabelo("curto", "#cfcac0", "longa"); oculos(o); E.obra = "mexe"; E.pe = True; leva("ergue", frasco); leva("cintura")
@gente("trab_estabulo", "F")
def _():
    corpo(MORENA, "#4a2210"); camisa(estampa(pn("#3a5a7a"), "xadrez", (.55, .50, .40), (9, 0, 12), .15, 1.4), .52); calca(cr("#8a6a42"), .12, .012, .012); colete(cr("#5a3418"), .95, .06, borda=cr("#a5763c"), bot=2); cinto(cr("#2c1a10")); botas(cr("#2c1a10"), .50, cr("#6a4020")); chapeu(cr("#7a5230"), .18, .105, .105, cr("#2c1a10"), -.01, .10); cabelo("longo", "#5a2a12"); nas_costas(corda_, (-.21, .02, .93), RZ(90) @ RX(8), P); E.obra = "escova"; leva("ergue", escova); leva("cintura")
@gente("trab_lenhador", "M")
def _():
    corpo(CLARA, "#c07a2a", .03); camisa(estampa(pn("#2f5a34"), "xadrez", (.012, .012, .010), (9, 0, 12), .5, 1.6), .55); calca(pn("#4a3a28"), .14, .016, .012); suspensorio(cr("#5a3014")); cinto(cr("#2c1a10")); botas(cr("#5a3418"), .42, cr("#7a5230")); luvas(cr("#6b4a28"), .05); gorro(pn("#8a2f1c"), pn("#c98f3a")); cabelo("curto", "#a8621c", "cheia"); nas_costas(corda_, (-.21, .02, .93), RZ(90) @ RX(8), P); E.obra = "golpe"; leva("ombro", machado); leva("fecha")
@gente("trab_pescador", "M")
def _():
    corpo(PARDA, "#8f8a80", .04); camisa(estampa(pn("#e4dcc6"), "listra", hx("#2f4f6e"), (0, 0, 16), .42), .62); calca(pn("#38495a"), .30, .020, .014); colete(cr("#7a6236"), .95, .07, borda=cr("#4a3a1c"), bot=0); cinto(cr("#2c1a10")); botas(cr("#26231f"), .52, cr("#3f3a32")); chapeu(pn("#b9a468"), .19, .105, .10, pn("#2f4f6e"), .0, .03); cabelo("curto", "#8f8a80", "cheia"); bolsinha(122, .99, cr("#6a4a26"), .075, .06); E.obra = "pesca"; leva("ergue", vara_pesca); leva("fecha")
@gente("trab_ajudante", "M")
def _():
    corpo(NEGRA, "#120b08", .02); camisa(pn("#8c7a5e", "fuligem", "#3a3028", 6), .42); calca(pn("#2e2a28"), .12, .018, .014); avental(cr("#5a3418"), .40, True, 60, tira=cr("#3a2010")); cinto(cr("#1f140c"), off=.050); botas(cr("#241810"), .36); luvas(cr("#4a3018"), .12); lenco2(pn("#8a2a1a")); cabelo("curto", "#120b08"); E.obra = "malha"; leva("martelo", martelo); leva("fecha")
@gente("trab_vendedor", "M")
def _():
    o = LATAO(); corpo(MORENA, "#1f130c", .09); baixo("#e6d9bc"); casaco(pn("#6a1f2c"), .12, o, None, .030, .05, bot=4); gola(pn("#e6d9bc"), 1.49, 1.56); cinto(cr("#3a2212"), o, .048, 1.03, .06); bolsinha(-42, .98, cr("#8a5a26"), .07, .065); sapato(cr("#2c1a10")); boina(pn("#6a1f2c")); cabelo("curto", "#1f130c", "curta"); E.obra = "anuncia"; leva("livro", livro, True, cr("#1f4a48")); leva("escreve", pena_escrever)
