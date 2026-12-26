# Goblin: bicho corcunda de caverna, magro, cabeça grande, orelhas rasgadas, nariz adunco e uma boca larga demais cheia de dentes tortos.
from forja import *
def cabeca(m, P, olho="#e8b21c", olho2="#a8480a"):
    # cabeça: crânio achatado, testa pesada, bochecha funda, nariz de gancho
    c = Campo((-.40, -.46, .96), (.40, .12, 1.44), .0042); k = c; o = (0, -.17, 1.23); q = lambda x, y, z: (o[0] + x, o[1] + y, o[2] + z)
    h = une(.04, k.eli(q(0, .03, .03), (.112, .135, .092)), k.eli(q(0, -.07, -.015), (.092, .08, .066)), k.cap(q(0, .06, -.04), q(0, .10, -.10), .065, .06))
    h = uni(h, k.linha([q(0, -.135, .038), q(.045, -.132, .050), q(.098, -.075, .030)], [.021, .024, .016]), .016); h = uni(h, k.linha([q(.05, -.115, -.022), q(.098, -.055, -.018), q(.105, .0, -.01)], [.017, .021, .014]), .018)
    h = uni(h, k.curva([q(0, -.13, .035), q(0, -.185, .028), q(0, -.225, -.005), q(0, -.215, -.05)], .021, .019), .014); h = uni(h, k.eli(q(.021, -.178, -.028), (.017, .022, .015)), .010); h = tira(h, k.eli(q(.013, -.196, -.046), (.0075, .012, .008)), .004)
    h = tira(h, k.eli(q(.050, -.142, .012), (.028, .028, .020)), .012); h = tira(h, k.eli(q(.088, -.075, -.055), (.03, .045, .022)), .02)
    for a, b in ((.066, .012), (.079, .02)): h = tira(h, k.linha([q(.012, -.15 + b, a), q(.055, -.13 + b, a + .006), q(.085, -.09 + b, a - .008)], .0035), .008)
    boca = np.maximum(k.eli(q(0, -.09, -.068), (.100, .105, .026)), -(k.Y - (o[1] + .02)) * 0 - 9); h = tira(h, k.eli(q(0, -.10, -.072), (.104, .10, .022)), .010); h = tira(h, k.eli(q(0, -.02, -.12), (.082, .10, .04)), .02)
    orl = k.curva([q(.095, .0, .0), q(.17, .03, .045), q(.27, .075, .085), q(.355, .09, .075)], .040, .004, ach=(1, 2.6)); orl = tira(orl, k.curva([q(.11, -.022, .0), q(.18, .008, .045), q(.26, .055, .075), q(.33, .075, .072)], .023, .003), .008)
    for a, r in (((.235, .06, .105), .016), ((.20, .05, .012), .013), ((.30, .08, .055), .010)): orl = tira(orl, k.eli(q(*a), (r, .05, r)), .004)
    h = uni(h, orl, .018); seg = {"cabeca": (q(0, 0, .02), q(0, -.1, 0), .1)}; m.peca(c, h, P, preso="cabeca", amassa=.0028, esc=26, ferida=lambda v: np.clip(1 - np.abs(np.linalg.norm((v - np.array(q(0, -.10, -.072))) / (.108, .104, .03), axis=1) - 1) * 9, 0, 1) * .75)
    j = une(.02, k.linha([q(.085, .02, -.060), q(.082, -.04, -.115), q(.045, -.125, -.125), q(0, -.150, -.122)], [.018, .024, .023, .024]), k.eli(q(0, -.06, -.125), (.07, .085, .018))); j = uni(j, k.cap(q(0, -.155, -.13), q(0, -.185, -.150), .020, .008), .015); m.peca(c, j, P, preso="queixo", amassa=.002, esc=26)
    m.peca(c, k.eli(q(0, -.07, -.105), (.062, .08, .013)), pele("lingua", "#6d1f24", "#35090d", "#93403c", rug=.2, umido=.6), preso="queixo", amassa=.002)
    r = np.random.RandomState(5); dc = np.full(h.shape, 9., "f4"); db = dc.copy()
    for i in range(9):
        a = -1.25 + i * .3125 + r.uniform(-.05, .05); x, y = .094 * sin(a), -.045 - .118 * cos(a); L = r.uniform(.018, .034) * (1.35 if i in (2, 6) else 1); dc = np.minimum(dc, k.cap(q(x, y, -.052), q(x * 1.02 + r.uniform(-.006, .006), y - .004, -.056 - L), .0075, .0012, False))
        a += .15; x, y = .086 * sin(a), -.045 - .108 * cos(a); L = r.uniform(.018, .032) * (1.5 if i in (1, 6) else 1); db = np.minimum(db, k.cap(q(x, y, -.110), q(x * 1.03 + r.uniform(-.007, .007), y - .005, -.106 + L), .0078, .0012, False))
    D = liso("dente", "#b59a62", .28, cor2="#5b4420", esc=45, coat=.4); m.peca(c, dc, D, preso="cabeca", amassa=0); m.peca(c, db, D, preso="queixo", amassa=0)
    m.peca(c, k.eli(q(.048, -.132, .012), (.0165, .0165, .0165)), liso("olho", olho, .08, luz=.9, cor2=olho2, esc=60, coat=1.), preso="cabeca", amassa=0); m.peca(c, k.eli(q(.047, -.1475, .011), (.0035, .003, .0105)), liso("pupila", "#050302", .05), preso="cabeca", amassa=0)
def criar(var):
    m = Monstro(); m.quadro, m.sombra, m.fator, m.alta = 2.9, [22, 9], 1.28, 170
    bacia, lombo, peito, pesc, cab = (0, .05, .62), (0, .10, .76), (0, .08, .98), (0, -.06, 1.12), (0, -.15, 1.17)
    m.junta("bacia", bacia); m.junta("lombo", lombo, "bacia"); m.junta("peito", peito, "lombo"); m.junta("cabeca", pesc, "peito"); m.junta("queixo", (0, -.12, 1.10), "cabeca")
    om, co, pu, de = (.185, .02, 1.05), (.36, .06, .82), (.47, -.05, .60), (.51, -.10, .47)
    m.par("braco", om, "peito"); m.par("ante", co, "braco"); m.par("mao", pu, "ante"); qd, jo, to, pt = (.105, .04, .60), (.165, -.10, .36), (.145, .07, .115), (.165, -.10, .03)
    m.par("coxa", qd, "bacia"); m.par("canela", jo, "coxa"); m.par("pe", to, "canela")
    c = Campo((-.62, -.36, -.02), (.62, .36, 1.28), .0068); k = c
    # tronco: costela marcada, barriga caída, corcunda e espinha saltada
    d = une(.07, k.eli((0, .05, .97), (.165, .125, .155)), k.eli((0, .13, 1.04), (.13, .10, .11)), k.eli((0, .06, .78), (.115, .095, .13)), k.eli((0, .0, .73), (.125, .105, .105)), k.eli((0, .05, .60), (.125, .10, .085)))
    d = uni(d, k.eli((.075, -.045, 1.02), (.085, .045, .06)), .025); d = uni(d, k.linha([(0, .10, 1.10), (0, -.05, 1.135), (0, -.12, 1.15)], [.075, .06, .06]), .05)
    for i in range(5): z = 1.005 - i * .043; d = tira(d, k.linha([(.030, -.088, z - .035), (.10, -.062, z - .012), (.155, .03, z + .02), (.13, .13, z + .03)], .011), .012)
    for i in range(11): t = i / 10; y = .235 - .05 * abs(t - .3) - .09 * max(0, t - .45) * 1.2; d = uni(d, k.cap((0, y - .03, 1.10 - t * .50), (0, y + .012, 1.105 - t * .50), .017, .008), .016)
    d = uni(d, k.linha([(.05, -.10, 1.10), (.15, -.05, 1.095), om], [.014, .014, .02]), .02); d = uni(d, k.eli((.10, .16, 1.03), (.06, .03, .09)), .02)
    # braços compridos demais
    b = une(.03, k.linha([om, (.25, .035, .95), co], [.062, .056, .036]), k.eli((.20, .01, 1.05), (.07, .065, .07)), k.eli((.265, .0, .94), (.038, .04, .075)), k.eli((.29, .07, .93), (.033, .035, .08)))
    b = une(.02, b, k.linha([co, (.405, .03, .75), pu], [.040, .046, .024]), k.eli((.40, .055, .755), (.03, .03, .07)), k.cap(co, (.375, .10, .81), .022, .012)); d = uni(d, b, .035)
    # pernas de bicho, dobradas
    p = une(.03, k.linha([qd, (.15, -.03, .48), jo], [.085, .075, .046]), k.eli((.165, -.03, .49), (.05, .055, .09)), k.eli((.12, .07, .50), (.05, .045, .09)), k.eli((jo[0], jo[1] - .02, jo[2]), (.038, .034, .042)))
    p = une(.022, p, k.linha([jo, (.158, .015, .25), to], [.043, .042, .024]), k.eli((.155, .045, .26), (.034, .036, .075)), k.linha([to, (.155, -.02, .05), (.16, -.09, .032)], [.030, .032, .028], ach=(2, 1.15)), k.eli((.145, .085, .06), (.027, .03, .035))); d = uni(d, p, .035)
    for i, x in enumerate((.115, .155, .195)): d = uni(d, k.linha([(.15 + (x - .155) * .5, -.07, .035), (x, -.145, .034), (x + (x - .155) * .3, -.185, .018)], [.018, .016, .012]), .012)
    segs = {"bacia": (bacia, (0, .04, .56), .10), "lombo": ((0, .05, .70), lombo, .10), "peito": ((0, .08, .88), (0, .06, 1.06), .13), "cabeca": ((0, -.09, 1.14), cab, .05)}
    for s, l in ((1, ".e"), (-1, ".d")):
        E = lambda q: (q[0] * s, q[1], q[2]); segs.update({"braco" + l: (E(om), E(co), .045), "ante" + l: (E(co), E(pu), .035), "mao" + l: (E(pu), E(de), .03), "coxa" + l: (E((.13, 0, .54)), E(jo), .06), "canela" + l: (E(jo), E(to), .035), "pe" + l: (E(to), E(pt), .03)})
    P = pele("goblin", "#5f6b32", "#2e3a1c", "#8f8f4e", manchas="#3d2a1c", veias="#39401f", rug=.62, umido=.02); m.peca(c, d, P, segs, amassa=.0045, ferida=lambda v: (ruido(v, 11, 8) - .47) * 7)
    # mãos: palma ossuda e dedos longos com garras
    c = Campo((.38, -.26, .28), (.66, .08, .68), .0042); k = c; F = lambda *a, **q: k.linha(*a, m=False, **q); g = une(.02, k.eli((.50, -.075, .545), (.030, .045, .055), False), k.cap(pu, (.49, -.06, .57), .024, .028, False)); un = np.full(g.shape, 9., "f4")
    for i in range(4):
        y = -.125 + i * .036; x = .505 - abs(i - 1.3) * .006; L = 1. - .12 * abs(i - 1.2); a, b, e, u = (x, y + .012, .515), (x + .028, y - .008, .455), (x + .008, y - .022, .455 - .055 * L), (x - .022, y - .036, .455 - .098 * L)
        g = uni(g, F([a, b, e, u], [.0165, .0135, .0125, .010]), .010); g = uni(g, k.eli(b, (.0155,) * 3, False), .006); un = np.minimum(un, k.curva([u, (u[0] - .012, u[1] - .008, u[2] - .018), (u[0] - .034, u[1] - .012, u[2] - .045)], .0095, .0012, False))
    g = uni(g, F([(.49, -.10, .56), (.465, -.145, .53), (.45, -.165, .485)], [.018, .015, .010]), .012); un = np.minimum(un, k.curva([(.45, -.165, .485), (.44, -.175, .465), (.425, -.17, .435)], .009, .001, False))
    U = liso("unha", "#2a2118", .3, cor2="#0e0b08", esc=30)
    for esp in (1, -1):
        for dd, mt in ((g, P), (un, U)):
            v, f = c.malha(dd); v = v * (esp, 1, 1); m.liga(v, f if esp > 0 else f[:, ::-1], mt, preso="mao.e" if esp > 0 else "mao.d", amassa=.001 if mt is P else 0)
    c = Campo((.06, -.27, -.03), (.27, -.12, .08), .004); un = np.minimum.reduce([c.curva([(x + (x - .155) * .3, -.18, .020), (x + (x - .155) * .35, -.21, .022), (x + (x - .155) * .4, -.235, .0)], .011, .0015, False) for x in (.115, .155, .195)])
    for esp in (1, -1): v, f = c.malha(un); m.liga(v * (esp, 1, 1), f if esp > 0 else f[:, ::-1], U, preso="pe.e" if esp > 0 else "pe.d")
    cabeca(m, P)
    # trapo de couro com ossinhos, cinto de corda e pulseira
    c = Campo((-.24, -.24, .26), (.24, .28, .72), .0055); k = c; base = une(.05, k.eli((0, .045, .60), (.140, .118, .095)), k.eli((0, .0, .70), (.136, .117, .10))); an = np.arctan2(k.X, -k.Y); ond = .010 * np.sin(an * 7) + .006 * np.sin(an * 17 + 2); saia = np.abs(np.sqrt((k.X / (1.0 + .35 * np.clip(.62 - k.Z, 0, 1))) ** 2 + ((k.Y - .04) / (.86 + .5 * np.clip(.62 - k.Z, 0, 1))) ** 2) - .150 - ond) - .006
    fim = .40 + .05 * np.sin(an * 3 + 1) + .035 * np.sin(an * 11) + .02 * np.sin(an * 23 + 1) + .10 * np.clip(np.abs(np.sin(an)) - .55, 0, 1); saia = np.maximum(np.maximum(saia, k.Z - .635), -(k.Z - fim)); sg = {"bacia": ((0, .04, .64), (0, .04, .56), .16)}
    for s, l in ((1, ".e"), (-1, ".d")): sg["coxa" + l] = ((.12 * s, -.02, .47), (.15 * s, -.07, .36), .10)
    m.peca(c, saia, pele("couro", "#4a3220", "#1d120a", "#7a5a38", esc=14, rug=.7, sss=0.), sg, amassa=.006, esc=30, macio=.05); c2 = np.abs(k.Z - .632 - .012 * np.sin(an * 2)) ; m.peca(c, np.sqrt(np.maximum(np.abs(np.sqrt(k.X ** 2 + ((k.Y - .035) / .86) ** 2) - .150), 0) ** 2 + c2 ** 2) - .015 - .003 * np.sin(an * 40 + k.Z * 200), liso("corda", "#7d6640", .85, cor2="#33260f", esc=60, relevo=1.), preso="bacia", amassa=0)
    cr = np.full(k.X.shape, 9., "f4")
    for i, x in enumerate((-.09, -.03, .035, .095)): y = .035 - .155 * .86 * cos(x / .155) - .012; cr = np.minimum(cr, une(.006, k.cap((x, y, .60), (x + .004, y - .008, .545), .007, .005, False), k.eli((x, y, .605), (.011, .009, .010), False), k.eli((x + .004, y - .008, .54), (.010, .008, .009), False)))
    m.peca(c, cr, liso("osso", "#c9b88c", .55, cor2="#6b5530", esc=40), preso="bacia", amassa=.0012, esc=60)
    B = dict(lombo=(6, 0, 0), peito=(12, 0, 0), cabeca=(-14, 0, 0)); B["ante.e"] = B["ante.d"] = (-28, 0, 0); B["braco.e"] = (4, 6, 0); B["braco.d"] = (4, -6, 0)
    def pos(**q): r = dict(B); r.update({n.replace("_", "."): v for n, v in q.items()}); return r
    def pose(an, u):
        w = 2 * pi * u; s, c_ = sin(w), cos(w)
        if an == "idle": return pos(peito=(13 + 3 * s, 0, 2 * c_), cabeca=(-15 - 3 * s, 4 * sin(w + 1), 9 * s), queixo=(6 + 5 * max(0, sin(w * 2)), 0, 0), ante_e=(-34 - 6 * s, 0, 0), ante_d=(-30 + 6 * s, 0, 0), braco_e=(6, 4 + 3 * s, 0), braco_d=(2, -4 - 3 * s, 0), raiz=(.008 * s, 0, 0))
        if an == "walk": return pos(bacia=(4, 4 * s, 9 * s), lombo=(8, 0, -4 * s), peito=(20, -3 * s, -10 * s), cabeca=(-26, 0, 6 * s), queixo=(9, 0, 0), coxa_e=(-32 * s, 0, 0), coxa_d=(32 * s, 0, 0), canela_e=(8 + 34 * max(0, c_), 0, 0), canela_d=(8 + 34 * max(0, -c_), 0, 0), pe_e=(16 * s, 0, 0), pe_d=(-16 * s, 0, 0), braco_e=(34 * s, 8, 0), braco_d=(-34 * s, -8, 0), ante_e=(-38 - 12 * s, 0, 0), ante_d=(-38 + 12 * s, 0, 0))
        arma = pos(bacia=(0, 0, 26), lombo=(-4, 0, 14), peito=(-4, 0, 22), cabeca=(-8, 0, -40), queixo=(16, 0, 0), braco_d=(-70, -38, 0), ante_d=(-74, 0, 0), braco_e=(-30, 10, 0), coxa_e=(-24, 0, 0), canela_e=(26, 0, 0), coxa_d=(18, 0, 0)); bate = pos(bacia=(10, 0, -24), lombo=(14, 0, -16), peito=(26, 0, -26), cabeca=(-36, 0, 38), queixo=(28, 0, 0), braco_d=(-78, 18, 0), ante_d=(-6, 0, 0), mao_d=(20, 0, 0), braco_e=(38, 14, 0), coxa_e=(-40, 0, 0), canela_e=(34, 0, 0), coxa_d=(34, 0, 0), raiz=(0, -.10, 0))
        if an == "punch": return chaves([(0, B), (.33, arma), (.55, bate), (.72, bate), (1, B)], u)       # garrada
        ag = pos(bacia=(14, 0, 0), lombo=(16, 0, 0), peito=(24, 0, 0), cabeca=(-38, 0, 0), queixo=(4, 0, 0), coxa_e=(-52, 8, 0), coxa_d=(-52, -8, 0), canela_e=(66, 0, 0), canela_d=(66, 0, 0), pe_e=(-14, 0, 0), pe_d=(-14, 0, 0), braco_e=(30, 14, 0), braco_d=(30, -14, 0)); pu_ = pos(bacia=(-6, 0, 0), peito=(6, 0, 0), cabeca=(-22, 0, 0), queixo=(34, 0, 0), braco_e=(-96, 22, 0), braco_d=(-96, -22, 0), ante_e=(-34, 0, 0), ante_d=(-34, 0, 0), coxa_e=(24, 6, 0), coxa_d=(10, -6, 0), canela_e=(40, 0, 0), canela_d=(52, 0, 0), raiz=(0, -.16, .20), chao=False)
        if an == "kick": return chaves([(0, B), (.33, ag), (.6, pu_), (.75, pu_), (1, B)], u)       # bote com as duas mãos
        gr = pos(bacia=(-4, 0, 0), lombo=(-12, 0, 0), peito=(-14, 0, 0), cabeca=(-14, 0, 0), queixo=(27, 0, 0), braco_e=(-20, -52, 0), braco_d=(-20, 52, 0), ante_e=(-70, 0, 0), ante_d=(-70, 0, 0), coxa_e=(-10, -8, 0), coxa_d=(-10, 8, 0), canela_e=(14, 0, 0), canela_d=(14, 0, 0))
        if an == "cast": return chaves([(0, B), (.45, gr), (.8, mist(gr, B, .15)), (1, B)], u)       # guincho
        if an == "damage": return mist(B, pos(lombo=(-16, 0, 8), peito=(-14, 0, 16), cabeca=(-20, 0, 24), queixo=(26, 0, 0), braco_e=(-30, -20, 0), braco_d=(-40, 24, 0)), .6 + .4 * (1 - u))
        cai = pos(bacia=(-30, 0, 10), lombo=(-10, 0, 0), peito=(6, 0, 10), cabeca=(-20, 0, 20), coxa_e=(-40, 0, 0), coxa_d=(-20, 0, 0), canela_e=(60, 0, 0), canela_d=(50, 0, 0), braco_e=(-50, -30, 0), braco_d=(-40, 30, 0)); fim_ = pos(bacia=(-86, 0, 8), lombo=(-6, 0, 0), peito=(4, 0, 0), cabeca=(6, 0, 34), queixo=(30, 0, 0), coxa_e=(-34, -16, 0), coxa_d=(-8, 16, 0), canela_e=(52, 0, 0), canela_d=(20, 0, 0), braco_e=(8, -46, 0), braco_d=(14, 40, 0), ante_e=(-30, 0, 0), ante_d=(-10, 0, 0))
        return chaves([(0, B), (.35, cai), (.75, fim_), (1, fim_)], u)
    m.pose = pose; return m
