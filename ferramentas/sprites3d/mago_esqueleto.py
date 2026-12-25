# Mago Esqueleto (Necromancer): esqueleto de trapos com cajado de vértebras; arranca o próprio crânio e o arremessa.
# Sai em duas camadas do mesmo tamanho: corpo_* (sem a cabeça) e cabeca_* (só a cabeça, já recortada pelo que está na frente dela).
# uso: blender -b --factory-startup --python mago_esqueleto.py -- <saida> <caveira.npz> [--previa anim:quadro,...] [--dirs 0,2] [--anims idle,walk,arremessa]
# A oficina (materiais, ossos, pano, câmera e luz) é a do ceifador.py.
import os
_F = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "ceifador.py"), encoding="utf8").read()
def trecho(a, b): i = _F.index(a); return _F[i:_F.index(b, i)]
exec(_F[:_F.index("# peito: origem")]); exec(trecho("# peito: origem", "# cabeça: caveira"))
for m_ in ("NUCLEOS",):
    if m_ in os.environ: sc.render.threads_mode = "FIXED"; sc.render.threads = int(os.environ[m_])
VERDE = (.16, 1., .22)
TRAPO = m_pano("trapo", (.006, .010, .006), (.070, .085, .050), .30, 9, 2.); MANTA = m_pano("manta", (.007, .006, .010), (.080, .060, .095), .38, 12, 5.); BRASA = m_luz("brasa", (.05, 1., .10), 1.7); COURO = m_liso("couro", (.020, .012, .008), (.12, .070, .045), 0, .62, 26, .9)
DOURO = m_liso("ouro", (.10, .055, .015), (.46, .30, .10), .9, .38, 14, .5)

def caveira(k, mat=OSSO):
    o = malha("cav", CAV["v"], [tuple(f) for f in CAV["f"].tolist()], mat); o.scale = (k,) * 3; return o
def poe(o, onde, rot=(0, 0, 0)): o.location = onde; o.rotation_euler = [math.radians(a) for a in rot]; return o
def chifre(a, b, r, arco, mat=OSSO, n=12):
    a, b, c = V(a), V(b), V(arco); return tubo([a.lerp(b, i / (n - 1)) + c * math.sin(math.pi * i / (n - 1)) for i in range(n)], [r * (1 - i / (n - 1)) ** .8 + .0012 for i in range(n)], mat, 9, .2)
def vertebra(c, k, ax=(0, 1, 0)):
    c, ax = V(c), V(ax); l = ax.cross(V((0, 0, 1))).normalized(); return [bola(c, (.024 * k, .022 * k, .015 * k), OSSO), chifre(c, c + ax * .052 * k + V((0, 0, -.012 * k)), .009 * k, (0, 0, 0)), chifre(c, c + l * .044 * k, .008 * k, (0, 0, .004)), chifre(c, c - l * .044 * k, .008 * k, (0, 0, .004))]

# ------------------------------------------------------------ corpo
# no peito aberto: brasa verde entre as costelas, segura por tendões; ombreiras de caveira com chifres
ex = [bola((.0, .012, .015), (.040, .036, .052), BRASA)] + [chifre((.02 * math.cos(a), .012, .015 + .02 * math.sin(a)), (.125 * math.cos(a), .03, .02 + .13 * math.sin(a)), .0055, (0, .02, 0), COURO) for a in (.3, 1.2, 2.2, 3.0, 4.0, 5.2)]
for s in (-1, 1):
    ex.append(poe(caveira(.80 if s < 0 else .72), (s * .232, -.006, .205), (-24, s * 30, s * 38)))
    for i, (dx, dy, dz) in enumerate(((.10, .02, .20), (.17, .05, .13), (.18, .08, .04))): ex.append(chifre((s * (.235 + .02 * i), .03, .23 - .03 * i), (s * (.235 + dx), .03 + dy, .23 + dz), .017 - .002 * i, (s * .035, 0, -.02)))
for o in ex: o.parent = PEITO
# bacia, cinto de couro com fivela, caveirinhas e ossos pendurados
bc = []
for s in (-1, 1):
    bc += [tubo([(s * .018, .055, .045), (s * .075, .060, .070), (s * .128, .015, .060), (s * .125, -.040, .020), (s * .085, -.050, -.030), (s * .070, -.020, -.075)], [.020, .026, .022, .021, .019, .017], OSSO, 10, .25), tubo([(s * .070, -.020, -.075), (s * .040, -.050, -.085), (s * .008, -.058, -.055)], [.016, .013, .013], OSSO, 9, .2), bola((s * .098, -.002, -.035), .028, OSSO)]
bc += [bola((0, .058, .05 - .028 * i), (.030 - .005 * i, .018, .018), OSSO) for i in range(4)]
bc += [tubo([(.142 * math.sin(a), .008 + .092 * math.cos(a), .085 + .010 * math.sin(a * 2 + dz * 90) + dz) for a in (TAU * k / 40 for k in range(40))], .014, COURO, 8, .25, True) for dz in (0, .024)]
bc.append(poe(caveira(.46, DOURO), (0, -.105, .098), (-8, 0, 0)))
for x, y, k, r in ((.105, -.080, .40, 20), (-.100, -.082, .44, -16), (-.142, -.020, .36, -60)):
    bc += [tubo([(x, y, .085), (x * 1.03, y - .012, .045), (x * 1.04, y - .016, .005)], .006, CORDA, 6, .3), poe(caveira(k), (x * 1.05, y - .022, -.035), (-6, 0, r))]
bc += [tubo([(.135, -.035, .085), (.150, -.045, .0)], .005, CORDA, 6, .3), osso((.150, -.045, .0), (.158, -.050, -.15), .012)]
BACIA = grupo("bacia", bc)
CABECA = grupo("cabeca", [caveira(1.10)] + [chifre((s * .040, -.050 + .015 * i, .115 - .012 * i), (s * (.055 + .030 * i), -.060 + .035 * i, .185 - .020 * i), .0075, (s * .006, 0, 0)) for s in (-1, 1) for i in range(3)])      # testa quebrada em pontas, como uma coroa
PESC = grupo("pescoco", [o for i in range(4) for o in vertebra((0, .035 - .006 * i, .265 + .033 * i), .95)])
exec(trecho("def mao(s)", "# ------------------------------------------------------------ poses"))
FEMUR, TIBIA = .435, .425
PER = {s: [grupo("femur", [osso((0, 0, 0), (0, 0, FEMUR), .026, 1.15)]), grupo("tibia", [osso((0, 0, 0), (0, 0, TIBIA), .021, 1.1), osso((s * .020, .012, .015), (s * .016, .010, TIBIA - .01), .010)]), grupo("pe", [osso((0, .05, .025), (0, -.03, .045), .026), bola((0, .055, .028), (.024, .030, .026), OSSO)] + [osso(((i - 2) * .014, -.02, .040), ((i - 2) * .023, -.115 + .010 * abs(i - 1.4), .018), .0105) for i in range(5)] + [chifre(((i - 2) * .023, -.112 + .010 * abs(i - 1.4), .018), ((i - 2) * .026, -.165 + .014 * abs(i - 1.4), .010), .0100, (0, 0, .008)) for i in range(5)])] for s in (-1, 1)}

# cajado: espinha inteira enrolada numa vara torta; no alto, costelas em garra seguram a brasa verde
def cajado():
    os_ = []; ps = [(.016 * math.sin(z * 3.1), .012 * math.cos(z * 4.), z) for z in (-1.16 + 2.02 * i / 50 for i in range(51))]; os_.append(tubo(ps, [.0175 + .004 * noise.noise(V((0, 3, p[2] * 9))) for p in ps], PAU, 12, .3))
    for i in range(30):
        z = -1.05 + i * .064
        if -.10 < z < .10: continue
        a = i * .42; os_ += vertebra((.016 * math.sin(z * 3.1), .012 * math.cos(z * 4.), z), 1.0 + .12 * math.sin(i * 1.7), (math.sin(a), math.cos(a), 0))
    for i in range(9): z = -.085 + i * .021; os_.append(tubo([(.016 * math.sin(z * 3.1) + .024 * math.cos(a), .012 * math.cos(z * 4.) + .024 * math.sin(a), z + .005 * math.sin(a)) for a in (TAU * k / 14 for k in range(14))], .0082, CORDA, 6, .3, True))
    for i in range(5):
        a = TAU * i / 5 + .3; u = V((math.cos(a), math.sin(a), 0)); os_.append(tubo([V((0, 0, .85)) + u * r + V((0, 0, z)) for r, z in ((.015, 0), (.085, .045), (.125, .125), (.112, .215), (.055, .275 + .03 * (i % 2)))], [.017, .016, .014, .010, .0015], OSSO, 9, .25))
    os_.append(poe(caveira(.62), (0, -.030, .845), (-10, 0, 0)))
    os_.append(bola((0, 0, .985), (.050, .050, .062), BRASA)); return grupo("cajado", os_)
CAJADO = cajado()

# ------------------------------------------------------------ poses (s=+1 esquerda, cajado; s=-1 direita, a que arranca a cabeça)
EIXO = lambda u: V(u).normalized()
BASE = dict(inc=9., tor=0., rol=0., z=-.03, y=0., cab=2., vir=0., D=V((-.36, -.26, 1.06)), E=V((.42, -.24, 1.12)), U=V((.10, -.10, 1)), PE=V((.13, -.07, 0)), PD=V((-.13, .07, 0)), G=V((-.2, -.9, -.2)))
def P(**k): return dict(BASE, **k)
CH = {"arremessa": [(0, P()), (.15, P(inc=2, cab=12, D=V((-.075, -.03, 1.975)), G=V((.15, -.8, -.6)))), (.22, P(inc=0, cab=14, D=V((-.080, -.02, 1.965)), G=V((.15, -.8, -.6)))), (.33, P(inc=-3, tor=-10, D=V((-.15, -.05, 2.13)), G=V((.10, -.8, -.5)))),
    (.47, P(inc=-9, tor=-40, y=.05, D=V((-.44, .22, 1.96)), G=V((-.2, -.5, .5)), PE=V((.15, -.20, .05)), PD=V((-.15, .15, 0)), E=V((.40, -.34, 1.18)))), (.60, P(inc=17, tor=22, y=-.09, z=-.07, D=V((-.18, -.60, 1.74)), G=V((.0, -.7, -.7)), PE=V((.15, -.32, 0)), PD=V((-.15, .20, 0)), E=V((.46, -.10, 1.10)))),
    (.74, P(inc=26, tor=44, y=-.12, z=-.10, D=V((.08, -.52, 1.16)), G=V((.3, -.5, -.8)), PE=V((.15, -.32, 0)), PD=V((-.15, .20, .02)), E=V((.50, .04, 1.08)))), (1, P())]}
PEGA, SOLTA = .19, .60      # a cabeça passa para a mão; a mão solta
ANIM = {"idle": (8, 1.8, True, 0.), "walk": (8, .95, True, 2.2), "arremessa": (12, 1.10, False, .4)}
mist = lambda a, b, k: {n: a[n] + (b[n] - a[n]) * k for n in a}
def pose(an, t):
    n, T, laco, _ = ANIM[an]; w = TAU * t / T; p = dict(BASE)
    if an == "idle":
        p["inc"] += 1.6 * math.sin(w); p["z"] += .012 * math.sin(w + .6); p["cab"] += 3 * math.sin(w + 1.6); p["rol"] = 1.0 * math.sin(w + 1); p["vir"] = 5 * math.sin(w); p["D"] = p["D"] + V((.01 * math.cos(w), 0, .020 * math.sin(w - .5))); return p
    if an == "walk":
        p["inc"] = 16; p["cab"] = -6 + 2 * math.sin(2 * w); p["z"] = -.055 + .022 * math.cos(2 * w); p["tor"] = 9 * math.sin(w); p["rol"] = 2.5 * math.sin(w)
        for s, k, f in ((1, "PE", 0), (-1, "PD", math.pi)): p[k] = V((s * .10, .27 * math.sin(w + f) - .03, .13 * max(0, math.cos(w + f + math.pi)) ** 1.0))
        p["D"] = V((-.34, -.14 + .20 * math.sin(w), 1.04 + .03 * math.cos(w))); p["E"] = V((.42, -.30 + .04 * math.sin(w), 1.13 + .02 * math.cos(2 * w))); p["U"] = V((.10, -.18 + .05 * math.sin(w), 1)); return p
    u = max(0, min(1, t / T)); c = CH[an]; i = 0
    while i < len(c) - 2 and u > c[i + 1][0]: i += 1
    k = (u - c[i][0]) / (c[i + 1][0] - c[i][0]); return mist(c[i][1], c[i + 1][1], k * k * (3 - 2 * k))
def liga(a, b, ref=V((0, 1, .01))): z = (b - a).normalized(); x = z.cross(ref).normalized(); return Matrix.Translation(a) @ Matrix((x, z.cross(x), z)).transposed().to_4x4()
def dobra(o, h, l1, l2, lado):
    d = h - o; mx = l1 + l2 - .004
    if d.length > mx: d *= mx / d.length; h = o + d
    dn = d.normalized(); a = (l1 * l1 - l2 * l2 + d.length_squared) / (2 * d.length); hh = math.sqrt(max(0, l1 * l1 - a * a)); f = (lado - dn * lado.dot(dn)).normalized(); return o + dn * a + f * hh, h
_na_mao = None
def corpo(p, u=None):
    global _na_mao
    M = {}; R = math.radians; q = Matrix.Translation((0, p["y"], .93 + p["z"])) @ Matrix.Rotation(R(p["tor"]) * .40, 4, "Z") @ Matrix.Rotation(R(p["inc"]) * .4, 4, "X") @ Matrix.Rotation(R(p["rol"]), 4, "Y"); M["quadril"] = q
    pe = q @ Matrix.Translation((0, 0, .47)) @ Matrix.Rotation(R(p["tor"]) * .60, 4, "Z") @ Matrix.Rotation(R(p["inc"]) * .6, 4, "X"); M["peito"] = pe
    M["cabeca"] = pe @ Matrix.Translation((0, -.022, .428)) @ Matrix.Rotation(R(p["vir"] - p["tor"] * .7), 4, "Z") @ Matrix.Rotation(R(p["cab"] - 9 - p["inc"] * .85), 4, "X") @ Matrix.Diagonal((1.12, 1.12, 1.12, 1)); M["colo"] = M["cabeca"].copy()
    for s, al in ((1, "E"), (-1, "D")):
        o = pe @ V((s * .205, 0, .150)); h = V(p[al]) + V((0, p["y"], p["z"])); c, h = dobra(o, h, UMERO, ANTE + .05, V((s * .8, .55, -.6))); pu = c + (h - c).normalized() * ANTE; M[s] = (o, c, pu, h); M[("u", s)] = liga(o, c); M[("a", s)] = liga(c, pu)
        g = EIXO(p["U"]) if s > 0 else EIXO(p["G"]).cross(V((1, 0, 0))).normalized(); y = pu - h; y = y - g * y.dot(g); y = (y if y.length > 1e-4 else V((0, 1, 0))).normalized(); M[("m", s)] = Matrix.Translation(h) @ Matrix((y.cross(g), y, g)).transposed().to_4x4()
        b = q @ V((s * .098, -.002, -.035)); f = V(p["PE" if s > 0 else "PD"]); t = f + V((0, .03, .075)); j, t = dobra(b, t, FEMUR, TIBIA, V((s * .22, -1, .1))); M[("f", s)] = liga(b, j, V((1, 0, .01))); M[("t", s)] = liga(j, t, V((1, 0, .01))); M[("p", s)] = Matrix.Translation(t - V((0, .03, .075))) @ Matrix.Rotation(R(s * 14), 4, "Z") @ Matrix.Rotation(-min(.7, f.z * 3.2), 4, "X"); M[("j", s)] = (b, j, t)
    M["cajado"] = Matrix.Translation(M[1][3]) @ liga(V((0, 0, 0)), EIXO(p["U"])); M["pega"] = False
    if u is not None and u >= PEGA:
        if _na_mao is None: _na_mao = M[("m", -1)].inverted() @ M["cabeca"]
        M["cabeca"] = M[("m", -1)] @ _na_mao; M["pega"] = True
    M["solta"] = u is not None and u > SOLTA + .02; return M

# ------------------------------------------------------------ pano
exec(trecho("class Pano:", "def cinto(a, v)"))
def saia(a, v): r0 = (.148, .098); r = lambda i: r0[i] + ((.40, .36)[i] - r0[i]) * v ** .9; return (r(0) * math.sin(a), .008 + r(1) * math.cos(a), .098 - (.90 - .16 * math.cos(a * 2)) * v)
SAIA = Pano("saia", TRAPO, rad(-128, 128, 92), 40, saia, [0], lambda M: M["quadril"], False, .50, 2.2)
AVENTAL = Pano("avental", MANTA, rad(-1, 1, 14), 30, lambda a, v: (a / math.radians(1) * (.050 + .02 * v), -.110 - .03 * v, .085 - .66 * v), [0], lambda M: M["quadril"], False, .10, .35)
MANTO_ = Pano("manto", MANTA, rad(-150, 150, 100), 30, anel(.262, .66, (.120, .112), (.44, .34), .012), [0], lambda M: M["peito"], False, .26, 2.4)
PANOS = [SAIA, AVENTAL, MANTO_]
def colisores(M):
    n = lambda v: np.array(v); p, q = M["peito"], M["quadril"]; B = lambda x: n(p @ V(x)); tr = [(B((0, .01, .12)), B((0, .012, -.05)), .158, .154), (B((0, .01, -.05)), B((0, .012, -.24)), .150, .11), (B((-.235, .0, .175)), B((.235, .0, .175)), .088, .088), (n(q @ V((-.05, .01, .02))), n(q @ V((.05, .01, .02))), .115, .115)]
    pr = [c for s in (-1, 1) for c in ((n(M[("j", s)][0]), n(M[("j", s)][1]), .060, .045), (n(M[("j", s)][1]), n(M[("j", s)][2]), .042, .040))]; br = [c for s in (-1, 1) for c in ((n(M[s][0]), n(M[s][1]), .045, .036), (n(M[s][1]), n(M[s][2]), .034, .032))]
    return tr, pr, br
def simular(an):
    global _na_mao
    _na_mao = None; n, T, laco, vento = ANIM[an]; H = 1 / 70; ini = -T * 3 if laco else -1.4; t = ini; U = lambda t: None if laco else t / T; M = corpo(pose(an, t if laco else 0)); t0 = time.time()
    for p in PANOS: p.inicia(M)
    fora = []; quando = [T * i / n for i in range(n)] if laco else [T * i / (n - 1) for i in range(n)]
    while len(fora) < n:
        M = corpo(pose(an, t), U(t)); tr, pr, br = colisores(M); w = TAU * t / T if laco else TAU * t / 1.4; entra = min(1, (t - ini) / .8)
        for p in PANOS:
            X = p.P; v = np.linspace(0, 1, p.nv)[:, None]; f = np.zeros_like(X); f[..., 2] = -8.5; r = np.sin(w + X[..., 2] * 5.2 + X[..., 0] * 4.) + .6 * np.sin(2 * w + X[..., 2] * 9. - X[..., 0] * 7. + 1.)
            f[..., 1] += (vento * 1.5 + .8 * r) * v * entra; f[..., 0] += .7 * v * np.sin(w + 2 + X[..., 2] * 4.) * entra; f[..., 2] += (.6 + .3 * vento) * v ** 2 * entra; f *= H * H
            p.passo(M, f, tr + br if p is MANTO_ else tr[-1:] + pr, 10)
        if t >= quando[len(fora)] - H / 2: fora.append(dict(M=M, panos=[p.P.copy() for p in PANOS]))
        t += H
    print("PANO", an, "%.0fs" % (time.time() - t0), flush=True); return fora
def mostra(q):
    M = q["M"]; PEITO.matrix_local = M["peito"]; PESC.matrix_local = M["peito"]; BACIA.matrix_local = M["quadril"]; CABECA.matrix_local = M["cabeca"]; CAJADO.matrix_local = M["cajado"]
    for s in (-1, 1): BR[s][0].matrix_local = M[("u", s)]; BR[s][1].matrix_local = M[("a", s)]; MAO[s].matrix_local = M[("m", s)]; PER[s][0].matrix_local = M[("f", s)]; PER[s][1].matrix_local = M[("t", s)]; PER[s][2].matrix_local = M[("p", s)]
    for p, X in zip(PANOS, q["panos"]): p.o.data.vertices.foreach_set("co", X.reshape(-1).astype("f4")); p.o.data.update()

exec(trecho("# ------------------------------------------------------------ câmera e luz dos monstros", "ped = {}").replace('for tp in ("OPTIX", "CUDA"):', 'for tp in (("OPTIX", "CUDA") if "PLACA" in os.environ else ()):'))
sc.cycles.samples = int(os.environ.get("AMO", 40)); sc.render.use_border = True; sc.render.use_crop_to_border = False; sc.render.border_min_x, sc.render.border_max_x, sc.render.border_min_y, sc.render.border_max_y = .14, .86, .16, .86
lv = bpy.data.lights.new("v", "POINT"); lv.color = VERDE; lv.energy = 9; lv.shadow_soft_size = .06; LV = bpy.data.objects.new("v", lv); sc.collection.objects.link(LV); LV.parent = CAJADO; LV.location = (0, 0, .985)
lp = bpy.data.lights.new("p", "POINT"); lp.color = VERDE; lp.energy = 2.2; lp.shadow_soft_size = .05; LP = bpy.data.objects.new("p", lp); sc.collection.objects.link(LP); LP.parent = PEITO; LP.location = (0, .0, .015)
CAB = list(CABECA.children); RESTO = [o for o in sc.objects if o.type == "MESH" and o not in CAB]
def camada(qual, tem_cabeca):
    for o in CAB: o.hide_render = qual == "corpo" or not tem_cabeca
    for o in RESTO: o.is_holdout = qual == "cabeca"
ped = {}
for x in PREV.split(",") if PREV else []: a, k = x.split(":"); ped.setdefault(a, []).append(int(k))
PT = {}
for an in list(ped) if ped else op("--anims", ",".join(ANIM)).split(","):
    qs = simular(an); PT[an] = [[None] * len(qs) for _ in range(8)]
    for k, q in enumerate(qs):
        if ped and k not in ped[an]: continue
        mostra(q); M = q["M"]
        for d in DIRS:
            a = d * math.pi / 4; PIV.rotation_euler = (0, 0, math.atan2(-math.sin(a) * 2, math.cos(a)) + math.pi / 2); bpy.context.view_layer.update()
            PT[an][d][k] = tela(M["cabeca"] @ V((0, 0, .02))) + tela(M["colo"] @ V((0, 0, .02))) + tela(M["cajado"] @ V((0, 0, .985))) + tela(M["peito"] @ V((0, 0, .015))) + [round((PIV.matrix_world @ (M["cajado"] @ V((0, 0, .985)))).y, 2), 0 if M["solta"] else 1]      # cabeça, pescoço, brasa do cajado, brasa do peito, profundidade, tem cabeça
            for c in ("corpo", "cabeca"):
                sc.render.filepath = os.path.join(SAIDA, "%s_%s_%d_%02d.png" % (c, an, d, k))
                if os.path.exists(sc.render.filepath) or (c == "cabeca" and M["solta"]): continue
                camada(c, True); bpy.ops.render.render(write_still=True)
    if not ped: json.dump(PT[an], open(os.path.join(SAIDA, "pontos_%s.json" % an), "w"))
from bpy_extras.object_utils import world_to_camera_view as wc; PIV.rotation_euler = (0, 0, 0); p = wc(sc, cam, V((0, 0, 0))); print("PE", round(p.x * TAM, 1), round((1 - p.y) * TAM, 1), "FEITO", flush=True)
