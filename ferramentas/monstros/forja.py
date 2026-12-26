# Forja dos monstros: cada bicho é esculpido do zero em volume (campos de distância), ganha esqueleto, peso e movimentos próprios,
# e sai em folhas de 8 direções no formato de godot/assets/monstros. As receitas ficam em receita_<nome>.py.
# uso: blender -b --factory-startup --python forja.py -- <receita> <saida> <temp> previa|jogo     (NUCLEOS=4: só processador; ALTA=148 pontos por metro)
import bpy, sys, os, math, json, time, importlib
import numpy as np, openvdb
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.append(AQUI)
from mathutils import Vector
pi, sin, cos = math.pi, math.sin, math.cos


class Campo:
    """caixa de pontos onde as formas são somadas e cavadas. Tudo espelhado em X, salvo m=False"""
    def __init__(s, lo, hi, h=.007):
        s.lo, s.h = np.array(lo, float), h; n = np.ceil((np.array(hi, float) - s.lo) / h).astype(int) + 1
        s.X, s.Y, s.Z = np.meshgrid(*[(s.lo[i] + h * np.arange(n[i])).astype("f4") for i in range(3)], indexing="ij"); s.M = np.abs(s.X)
    def eli(s, c, r, m=True):
        c, r = [float(q) for q in c], [float(q) for q in r]
        p = [((s.M if m else s.X) - c[0]) / r[0], (s.Y - c[1]) / r[1], (s.Z - c[2]) / r[2]]
        k = np.sqrt(sum(q * q for q in p)) + 1e-6; return k * (k - 1) / (np.sqrt(sum((q / e) ** 2 for q, e in zip(p, r))) + 1e-6)
    def cap(s, a, b, r1, r2=None, m=True, ach=None):
        r2 = r1 if r2 is None else r2; X = [s.M if m else s.X, s.Y, s.Z]; a, b = [float(q) for q in a], [float(q) for q in b]; d = [y - x for x, y in zip(a, b)]; r1, r2 = float(r1), float(r2)
        t = np.clip(sum((X[i] - a[i]) * d[i] for i in range(3)) / max(sum(q * q for q in d), 1e-9), 0, 1); q = [X[i] - a[i] - t * d[i] for i in range(3)]
        if ach: q[ach[0]] = q[ach[0]] * ach[1]
        return np.sqrt(sum(e * e for e in q)) - (r1 + (r2 - r1) * t)
    def linha(s, ps, rs, m=True, ach=None):
        rs = rs if hasattr(rs, "__len__") else [rs] * len(ps); return np.minimum.reduce([s.cap(a, b, x, y, m, ach) for a, b, x, y in zip(ps, ps[1:], rs, rs[1:])])
    def curva(s, ps, r0, r1, m=True, n=12, ach=None): return s.linha(bezier(ps, n), np.linspace(r0, r1, n), m, ach)
    def malha(s, d):
        b = s.h * 4; G = openvdb.FloatGrid(background=b); G.copyFromArray(np.clip(d, -b, b).astype("f4"), tolerance=0); v, tr, qu = G.convertToPolygons(isovalue=0., adaptivity=0.)
        f = np.concatenate([qu[:, [0, 1, 2]], qu[:, [0, 2, 3]]] + ([tr] if len(tr) else [])); return v * s.h + s.lo, f[:, ::-1]


def bezier(ps, n=12):
    q = []; ps = np.array(ps, float)
    for t in np.linspace(0, 1, n):
        w = ps
        while len(w) > 1: w = w[:-1] * (1 - t) + w[1:] * t
        q.append(w[0])
    return q
def uni(a, b, k=.03): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def tira(a, b, k=.01): h = np.clip(.5 - .5 * (a + b) / k, 0, 1); return a + (-b - a) * h + k * h * (1 - h)
def une(k, *ds):
    d = ds[0]
    for e in ds[1:]: d = uni(d, e, k)
    return d
def ruido(p, esc, seed=1, oit=3):
    """ondas somadas em direções sorteadas: relevo suave e barato para amassar a carne"""
    r = np.random.RandomState(seed); o = np.zeros(len(p)); a = 1.
    for _ in range(oit):
        K = r.randn(7, 3) * esc; F = r.rand(7) * 6.28; o += a * np.sin(p @ K.T + F + 1.7 * np.sin(p @ K[::-1].T * .6 + F[::-1])).mean(1); a *= .5; esc *= 2.1
    return o


# ---------------------------------------------------------------- materiais
def rgb(h): return tuple(((c / 12.92) if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))) + (1.,)
def _no(nt, t, **k):
    n = nt.nodes.new(t)
    for a, b in k.items(): setattr(n, a, b)
    return n
TOM = {}      # variação de um monstro (receita_var.py): tinge pele, pano, metal e luz, acende veias, deixa espectral
def recolore(h, alvo, k, ref):
    """leva a cor h para o alvo guardando o claro-escuro que ela tinha em relação à cor principal"""
    l = lambda q: .3 * q[0] + .59 * q[1] + .11 * q[2]; a, b, r = [[int(x[i:i + 2], 16) / 255 for i in (1, 3, 5)] for x in (h, alvo, ref)]; f = min(2.2, (l(a) + .01) / (l(r) + .01)); c = [min(1, x * (1 - k) + min(1, y * f) * k) for x, y in zip(a, b)]; return "#" + "".join("%02x" % round(x * 255) for x in c)
def pele(nome, base, escura, clara, manchas=None, esc=9., rug=.48, veias=None, poros=1., sss=.12, umido=0., carne="#5c1713", tipo=None):
    """pele viva: cor em camadas, vale escuro e crista clara (atributo cav), poros, rugas, veias e carne exposta (atributo ferida)"""
    tipo = tipo or ("pele" if sss > 0 else "pano"); acesa = None
    if tipo in TOM:
        a, k = TOM[tipo]; ref = base; base, escura, clara, manchas, veias = [recolore(h, a, k, ref) if h else h for h in (base, escura, clara, manchas, veias)]
        if tipo in ("pele", "pano"): manchas = TOM.get("manchas", manchas)
    if tipo in TOM.get("veia_em", ("pele",)) and "veia" in TOM: veias, acesa = TOM["veia"]
    m = bpy.data.materials.new(nome); m.use_nodes = True; nt = m.node_tree; L = nt.links.new; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tc = _no(nt, "ShaderNodeAttribute", attribute_name="rep"); co = tc.outputs["Vector"]
    def nz(e, det=6, dist=0.):
        n = _no(nt, "ShaderNodeTexNoise"); n.inputs["Scale"].default_value = e; n.inputs["Detail"].default_value = det; n.inputs["Distortion"].default_value = dist; L(co, n.inputs["Vector"]); return n.outputs[0]
    def faixa(f, a, z):
        r = _no(nt, "ShaderNodeMapRange"); r.inputs["From Min"].default_value = a; r.inputs["From Max"].default_value = z; L(f, r.inputs["Value"]); return r.outputs[0]
    def mix(f, a, c, tipo="MIX"):
        x = _no(nt, "ShaderNodeMix", data_type="RGBA", blend_type=tipo); L(f, x.inputs[0]) if not isinstance(f, float) else setattr(x.inputs[0], "default_value", f)
        for v, i in ((a, 6), (c, 7)): L(v, x.inputs[i]) if not isinstance(v, tuple) else setattr(x.inputs[i], "default_value", v)
        return x.outputs[2]
    cor = mix(faixa(nz(esc, 7, .6), .36, .64), rgb(base), rgb(escura)); cor = mix(faixa(nz(esc * 2.7, 6, 1.2), .52, .72), cor, rgb(clara))
    if manchas: cor = mix(faixa(nz(esc * 1.6, 5, 2.), .58, .66), cor, rgb(manchas))
    av = _no(nt, "ShaderNodeAttribute", attribute_name="cav").outputs["Fac"]; cor = mix(faixa(av, .46, .08), cor, tuple(c * .22 for c in rgb(escura)[:3]) + (1.,)); cor = mix(faixa(av, .55, .95), cor, tuple(min(1, c * 1.5) for c in rgb(clara)[:3]) + (1.,))
    if veias:
        vo = _no(nt, "ShaderNodeTexVoronoi", feature="DISTANCE_TO_EDGE"); vo.inputs["Scale"].default_value = esc * 1.3
        d = _no(nt, "ShaderNodeVectorMath", operation="ADD"); n3 = _no(nt, "ShaderNodeTexNoise"); n3.inputs["Scale"].default_value = 7.; L(co, n3.inputs["Vector"]); s = _no(nt, "ShaderNodeVectorMath", operation="SCALE"); s.inputs["Scale"].default_value = .35; L(n3.outputs[1], s.inputs[0]); L(co, d.inputs[0]); L(s.outputs[0], d.inputs[1]); L(d.outputs[0], vo.inputs["Vector"])
        fv = faixa(vo.outputs[0], .035, .0)
        if acesa: mu = _no(nt, "ShaderNodeMath", operation="MULTIPLY"); L(fv, mu.inputs[0]); L(faixa(nz(esc * .55, 3, .8), .44, .60), mu.inputs[1]); fv = mu.outputs[0]      # brasa em manchas, não em rede
        cor = mix(fv, cor, rgb(veias))
        if acesa: L(mix(fv, (0., 0., 0., 1.), rgb(veias)), b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = acesa
    fe = _no(nt, "ShaderNodeAttribute", attribute_name="ferida").outputs["Fac"]; cor = mix(fe, cor, mix(faixa(nz(38., 4, 2.), .4, .6), rgb(carne), tuple(c * .25 for c in rgb(carne)[:3]) + (1.,)))
    L(cor, b.inputs["Base Color"]); r = mix(fe, (rug,) * 3 + (1.,), (.16,) * 3 + (1.,)); L(r, b.inputs["Roughness"]); b.inputs["Subsurface Weight"].default_value = sss; b.inputs["Subsurface Radius"].default_value = (.03, .012, .006); b.inputs["Coat Weight"].default_value = umido; b.inputs["Coat Roughness"].default_value = .25
    an = None
    for e, f, dist in ((esc * 2.2, .9, 1.), (55., .55 * poros, 0.), (130., .35 * poros, 0.)):
        bu = _no(nt, "ShaderNodeBump"); bu.inputs["Strength"].default_value = f; bu.inputs["Distance"].default_value = .22 / e; L(nz(e, 5, dist), bu.inputs["Height"])
        if an: L(an, bu.inputs["Normal"])
        an = bu.outputs[0]
    L(an, b.inputs["Normal"])
    if "alfa" in TOM:      # corpo de fantasma: some no meio, aparece na borda
        o = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"); tr = _no(nt, "ShaderNodeBsdfTransparent"); mx = _no(nt, "ShaderNodeMixShader"); lw = _no(nt, "ShaderNodeLayerWeight"); lw.inputs[0].default_value = .45; r = _no(nt, "ShaderNodeMapRange"); r.inputs["To Min"].default_value = TOM["alfa"]; r.inputs["To Max"].default_value = 1.; L(lw.outputs["Facing"], r.inputs["Value"]); L(r.outputs[0], mx.inputs[0]); L(tr.outputs[0], mx.inputs[1]); L(b.outputs[0], mx.inputs[2]); L(mx.outputs[0], o.inputs["Surface"])
    return m
def liso(nome, cor, rug=.35, metal=0., luz=0., cor2=None, esc=20., relevo=.3, coat=0.):
    if luz and "luz" in TOM: cor2 = recolore(cor2 or cor, TOM["luz"], 1., cor); cor = TOM["luz"]
    m = pele(nome, cor, cor2 or cor, cor, esc=esc, rug=rug, poros=relevo, sss=0., tipo="luz_" if luz else "metal" if metal > .5 else "liso"); b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Metallic"].default_value = metal; b.inputs["Coat Weight"].default_value = coat
    if luz: b.inputs["Emission Color"].default_value = rgb(cor); b.inputs["Emission Strength"].default_value = luz
    if luz and "luz" in TOM and b.inputs["Base Color"].is_linked: m.node_tree.links.new(b.inputs["Base Color"].links[0].from_socket, b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = luz * .6      # brasa manchada, nunca cor chapada
    return m


# ---------------------------------------------------------------- monstro
class Monstro:
    def __init__(s): s.J, s.pai, s.pecas = {}, {}, []
    def junta(s, nome, p, pai=None): s.J[nome] = np.array(p, float); s.pai[nome] = pai
    def par(s, nome, p, pai):
        """junta dos dois lados: nome.e (x>0) e nome.d"""
        s.junta(nome + ".e", p, pai + ".e" if pai + ".e" in s.J else pai); s.junta(nome + ".d", (-p[0], p[1], p[2]), pai + ".d" if pai + ".d" in s.J else pai)
    def peca(s, c, d, mat, segs=None, preso=None, amassa=.004, esc=16., ferida=None, macio=.028, seed=3):
        """transforma o volume em carne. segs = {junta: (a, b, raio)}: quem puxa cada pedaço; preso = junta única (.* vira o lado do ponto)"""
        v, f = c.malha(d)
        if not len(v): print("VAZIA", mat.name); return
        o = s.liga(v, f, mat, segs, preso, amassa, esc, macio, seed); o["ferida"] = np.zeros(len(v)) if ferida is None else np.clip(ferida(v), 0, 1); return o
    def liga(s, v, f, mat, segs=None, preso=None, amassa=0., esc=16., macio=.028, seed=3):
        v = np.array(v, float); f = np.array(f, int); e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
        def media(q):
            so = np.zeros_like(q); n = np.bincount(e.ravel(), minlength=len(v)).astype(float)
            for a, b in ((0, 1), (1, 0)):
                for k in range(3): so[:, k] += np.bincount(e[:, a], q[e[:, b], k], len(v))
            return so / np.maximum(n, 1)[:, None]
        def normal(q):
            n = np.zeros_like(q); t = np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]])
            for i in range(3):
                for k in range(3): n[:, k] += np.bincount(f[:, i], t[:, k], len(v))
            return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)
        if amassa: v = v + normal(v) * (ruido(v, esc, seed) * amassa)[:, None]
        q = v
        for _ in range(8): q = media(q)
        cav = np.einsum("ij,ij->i", v - q, normal(v)); cav = np.clip(.5 + cav / (.0065), 0, 1)
        nomes = list(s.J); W = np.zeros((len(v), len(nomes)), "f4")
        if preso:
            if preso.endswith(".*"): W[v[:, 0] >= 0, nomes.index(preso[:-1] + "e")] = 1; W[v[:, 0] < 0, nomes.index(preso[:-1] + "d")] = 1
            else: W[:, nomes.index(preso)] = 1
        else:
            D = np.full((len(v), len(nomes)), 9., "f4")
            for n, (a, b, r) in segs.items():
                a, b = np.array(a, float), np.array(b, float); d = b - a; t = np.clip((v - a) @ d / max(d @ d, 1e-9), 0, 1); D[:, nomes.index(n)] = np.linalg.norm(v - a - t[:, None] * d, axis=1) - r
            W = np.exp(-(D - D.min(1)[:, None]) / macio); W[W < .02] = 0; W /= W.sum(1)[:, None]
        if not preso:      # mão que encosta na coxa não pode sair colada nela: corta a pele que liga braço e perna
            r = [n.split(".")[0] for n in nomes]; br = [i for i, n in enumerate(r) if n in ("braco", "ante", "mao")]; pe = [i for i, n in enumerate(r) if n in ("coxa", "perna", "canela", "pe", "ponta")]
            if br and pe: B, P = W[:, br].sum(1), W[:, pe].sum(1); cola = (B[f].max(1) > .12) & (P[f].max(1) > .12); f = f[~cola]; cola.any() and print("SOLTA", mat.name, int(cola.sum()))
        o = dict(v=v, f=f, mat=mat, W=W, cav=cav, ferida=np.zeros(len(v))); s.pecas.append(o); return o
    # ------- pose: rotações (graus) em x, y, z no eixo do mundo em repouso, aplicadas da raiz para a ponta; "raiz": deslocamento
    def matrizes(s, pose):
        M = {}
        for n, p in s.J.items():
            r = pose.get(n, (0, 0, 0)); rx, ry, rz = [math.radians(a) for a in r[:3]]
            Rx = np.array([[1, 0, 0], [0, cos(rx), -sin(rx)], [0, sin(rx), cos(rx)]]); Ry = np.array([[cos(ry), 0, sin(ry)], [0, 1, 0], [-sin(ry), 0, cos(ry)]]); Rz = np.array([[cos(rz), -sin(rz), 0], [sin(rz), cos(rz), 0], [0, 0, 1]])
            A = np.eye(4); A[:3, :3] = Rz @ Ry @ Rx; A[:3, 3] = p - A[:3, :3] @ p
            if s.pai[n] is None: A[:3, 3] += np.array(pose.get("raiz", (0, 0, 0)), float)
            M[n] = A if s.pai[n] is None else M[s.pai[n]] @ A
        return np.stack([M[n] for n in s.J])
    def montar(s, piv):
        for i, o in enumerate(s.pecas):
            me = bpy.data.meshes.new("p%d" % i); me.from_pydata(o["v"].tolist(), [], o["f"].tolist()); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.materials.append(o["mat"])
            for n in ("cav", "ferida"): a = me.attributes.new(n, "FLOAT", "POINT"); a.data.foreach_set("value", o[n].astype("f4"))
            a = me.attributes.new("rep", "FLOAT_VECTOR", "POINT"); a.data.foreach_set("vector", o["v"].astype("f4").ravel())
            ob = bpy.data.objects.new("p%d" % i, me); bpy.context.collection.objects.link(ob); ob.parent = piv; o["ob"] = ob
    def posar(s, pose):
        M = s.matrizes(pose); base = 9.
        for o in s.pecas:
            T = np.tensordot(o["W"], M, 1); p = np.einsum("nij,nj->ni", T[:, :3, :3], o["v"]) + T[:, :3, 3]
            if "estica" in pose: p = p * (1 + np.array(pose["estica"], float))       # corpo mole: achata e estica
            if "onda" in pose: am, fa, _ = pose["onda"]; p = p + np.stack([am * np.sin(p[:, 2] * 7 + fa), am * .6 * np.cos(p[:, 2] * 6 + fa), am * .5 * np.sin(p[:, 0] * 9 + fa)], 1) * np.clip(p[:, 2] * 4, 0, 1)[:, None]
            o["p"] = p; base = min(base, np.percentile(p[:, 2], .05))
        for o in s.pecas:
            p = o["p"]
            if pose.get("chao", True): p = p - (0, 0, base)      # o pé (ou o corpo caído) sempre encosta no chão
            o["ob"].data.vertices.foreach_set("co", p.astype("f4").ravel()); o["ob"].data.update()


def mist(a, b, k):
    r = {}
    for n in set(a) | set(b):
        if n == "chao": r[n] = a.get(n, True); continue
        x, y = np.array(a.get(n, (0, 0, 0)), float), np.array(b.get(n, (0, 0, 0)), float); r[n] = x * (1 - k) + y * k
    return r
def chaves(ks, u):
    """ks = [(tempo, pose)...]: passa de uma a outra com entrada e saída suaves"""
    for (a, p), (b, q) in zip(ks, ks[1:]):
        if u <= b: t = (u - a) / max(b - a, 1e-6); return mist(p, q, t * t * (3 - 2 * t))
    return ks[-1][1]


def cena(S, pxm, alto):
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; pr = bpy.context.preferences.addons["cycles"].preferences; cy = sc.cycles
    if os.environ.get("NUCLEOS"): cy.device = "CPU"; cy.denoiser = "OPENIMAGEDENOISE"; sc.render.threads_mode = "FIXED"; sc.render.threads = int(os.environ["NUCLEOS"])
    else:
        for t in ("OPTIX", "CUDA"):
            try: pr.compute_device_type = t
            except TypeError: continue
            pr.get_devices(); [setattr(d, "use", d.type != "CPU") for d in pr.devices]; cy.device = "GPU"; break
        try: cy.denoiser = "OPTIX"
        except TypeError: pass
    cy.samples = int(os.environ.get("AMO", 32)); cy.use_denoising = True; sc.render.use_persistent_data = False; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = S
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    vt = [i.identifier for i in bpy.types.ColorManagedViewSettings.bl_rna.properties["view_transform"].enum_items]
    try: sc.view_settings.view_transform = "Filmic" if "Filmic" in vt else "AgX"
    except TypeError: sc.view_settings.view_transform = "AgX"
    cd = bpy.data.cameras.new("cam"); cd.type = "ORTHO"; cd.ortho_scale = S / pxm; cam = bpy.data.objects.new("cam", cd); sc.collection.objects.link(cam); el = math.radians(30)
    cam.location = (0, -16 * cos(el), 16 * sin(el) + alto); cam.rotation_euler = (math.radians(90) - el, 0, 0); sc.camera = cam
    for e, c, r, t in ((3.6, (1., .86, .68), (50, 0, -55), 6), (4.6, (.55, .65, 1.), (60, 0, 150), 4), (.5, (.75, .68, .62), (70, 0, 40), 30)):
        ld = bpy.data.lights.new("l", "SUN"); ld.energy, ld.color, ld.angle = e, c, math.radians(t); lo = bpy.data.objects.new("l", ld); lo.rotation_euler = [math.radians(a) for a in r]; sc.collection.objects.link(lo)
    w = bpy.data.worlds.new("w"); w.use_nodes = True; bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.33, .34, .4, 1); bg.inputs[1].default_value = .36; sc.world = w; sc.view_settings.exposure = .08; return cam


DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
def vira(piv, d): a = DIRS.index(d) * pi / 4; piv.rotation_euler = (0, 0, math.atan2(-sin(a) * 2, cos(a)) + pi / 2)
def medida(mo, Q, laco):
    """tamanho do quadro que cabe todas as poses nas 8 direções, e a altura para onde a câmera olha"""
    xm, b, c = 0., 9., -9.
    for a in Q:
        for k in range(Q[a]):
            n = Q[a]; mo.posar(mo.pose(a, k / n if a in laco else k / max(1, n - 1)))
            for o in mo.pecas:
                p = np.empty(len(o["v"]) * 3, "f4"); o["ob"].data.vertices.foreach_get("co", p); p = p.reshape(-1, 3)[::3]
                for d in range(8): g = math.atan2(-sin(d * pi / 4) * 2, cos(d * pi / 4)) + pi / 2; x = p[:, 0] * cos(g) - p[:, 1] * sin(g); y = p[:, 0] * sin(g) + p[:, 1] * cos(g); v = p[:, 2] * cos(pi / 6) + y * .5; xm = max(xm, float(np.abs(x).max())); b = min(b, float(v.min())); c = max(c, float(v.max()))
    return max(2 * xm, c - b) + .10, (b + c) / 2 / cos(pi / 6)
if __name__ == "__main__":
    sys.modules["forja"] = sys.modules["__main__"]; A = sys.argv[sys.argv.index("--") + 1:]; NOME, SAIDA, TEMP, MODO = A[:4]; t0 = time.time(); bpy.ops.wm.read_factory_settings(use_empty=True)
    arq, _, var = NOME.partition(":"); R = importlib.import_module("receita_" + arq); mo = R.criar(var or arq); nome = var or arq; print("ESCULPIDO %.1fs" % (time.time() - t0), sum(len(p["v"]) for p in mo.pecas), flush=True)
    piv = bpy.data.objects.new("piv", None); bpy.context.collection.objects.link(piv); mo.montar(piv); tab = os.path.join(os.path.dirname(os.path.abspath(__file__)), "alta.json"); tab = json.load(open(tab)) if MODO == "jogo" and os.path.exists(tab) else {}; pxm = float(os.environ.get("ALTA", tab.get(nome, getattr(mo, "alta", 148)))); Q = getattr(mo, "quadros", {"idle": 6, "walk": 8, "punch": 7, "kick": 7, "cast": 6, "damage": 2, "death": 5}); LACO = getattr(mo, "laco", ("idle", "walk")); alto = mo.quadro * .5 - .28
    if MODO == "jogo": mo.quadro, alto = medida(mo, Q, LACO); print("QUADRO %.2f" % mo.quadro, flush=True)
    S = int(mo.quadro * pxm + 3) // 4 * 4; cam = cena(S, pxm, alto); sc = bpy.context.scene
    tmp = os.path.join(TEMP, nome); os.makedirs(tmp, exist_ok=True)
    lista = [("idle", 0, d) for d in ("S", "E", "N", "SW")] + [("walk", 2, "SE"), ("punch", 3, "SE"), ("kick", 3, "S"), ("cast", 3, "S"), ("death", 4, "SE")][:4 if hasattr(mo, "quadros") else 9] + getattr(mo, "mostra", []) if MODO == "previa" else [(a, k, d) for a in Q for k in range(Q[a]) for d in DIRS]
    lista = [x for x in lista if x[0] in Q]
    if os.environ.get("SOP"): lista = mo.mostra      # prévia só das poses pedidas
    if os.environ.get("SO"): lista = lista[:int(os.environ["SO"])]
    ult = None
    for a, k, d in lista:
        arqv = os.path.join(tmp, "%s_%s_%02d.png" % (a, d, k))
        if MODO == "jogo" and os.path.exists(arqv): continue
        if ult != (a, k): n = Q[a]; mo.posar(mo.pose(a, k / n if a in LACO else k / max(1, n - 1))); ult = (a, k)
        vira(piv, d); sc.render.filepath = arqv; bpy.ops.render.render(write_still=True)
    from bpy_extras.object_utils import world_to_camera_view as wc
    bpy.context.view_layer.update(); pe = wc(sc, cam, Vector((0, 0, 0))); json.dump({"S": S, "pe": [pe.x * S, (1 - pe.y) * S], "Q": Q, "pxm": pxm, "sombra": getattr(mo, "sombra", [22, 9]), "fator": getattr(mo, "fator", 1.)}, open(os.path.join(tmp, "meta.json"), "w")); print("DESENHADO", nome, len(lista), "%.0fs" % (time.time() - t0), flush=True)
