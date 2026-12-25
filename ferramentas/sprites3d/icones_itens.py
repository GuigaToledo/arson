# Ícones 3D dos materiais, comidas, poções e ferramentas (assets/itens/mat). Os neutros são pintados pelo jogo com a cor do material.
# uso: blender -b --factory-startup --python icones_itens.py -- <pasta> [nome,nome]
import bpy, math, random, sys, os
from mathutils import Vector as V, Matrix, noise
A = sys.argv[sys.argv.index('--') + 1:]; OUT = A[0]; SO = A[1].split(',') if len(A) > 1 else None
AQUI = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 40; sc.cycles.use_denoising = True; sc.render.film_transparent = True
sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - High Contrast'; sc.view_settings.exposure = -.35
sc.render.resolution_x = sc.render.resolution_y = 128
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .5, .55, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .55
def sol(e, r, c):
    l = bpy.data.lights.new('l', 'SUN'); l.energy = e; l.color = c; l.angle = .3; o = bpy.data.objects.new('l', l); o.rotation_euler = [math.radians(x) for x in r]; sc.collection.objects.link(o)
sol(4.5, (42, -34, 0), (1, .93, .82)); sol(2.2, (60, 60, 150), (.75, .85, 1))
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = 2.5; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
el = math.radians(28); co.location = (0, -8 * math.cos(el), 8 * math.sin(el)); co.rotation_euler = (math.pi / 2 - el, 0, 0)
R = random.Random(2)
def mat(cor, rug=.5, met=0., rel=.2, esc=6., esc2=None, trans=0., emi=0., cor2=None, det=8):
    """cor base com manchas, relevo e desgaste nas quinas"""
    m = bpy.data.materials.new('m'); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; p = next(x for x in n if x.type == 'BSDF_PRINCIPLED')
    tc = n.new('ShaderNodeTexCoord'); mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = esc2 or (1, 1, 1); l.new(tc.outputs['Object'], mp.inputs[0])
    no = n.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = esc; no.inputs['Detail'].default_value = det; l.new(mp.outputs[0], no.inputs[0])
    r = n.new('ShaderNodeValToRGB'); c2 = cor2 or tuple(x * .35 for x in cor); r.color_ramp.elements[0].color = (*c2, 1); r.color_ramp.elements[1].color = (*cor, 1); r.color_ramp.elements[0].position = .34; r.color_ramp.elements[1].position = .62; l.new(no.outputs['Fac'], r.inputs[0])
    g = n.new('ShaderNodeNewGeometry'); mr = n.new('ShaderNodeMapRange'); mr.inputs[1].default_value = .5; mr.inputs[2].default_value = .6; l.new(g.outputs['Pointiness'], mr.inputs[0])
    mx = n.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.inputs[7].default_value = (*[min(1, x * 1.5 + .08) for x in cor], 1); l.new(mr.outputs[0], mx.inputs[0]); l.new(r.outputs[0], mx.inputs[6]); l.new(mx.outputs[2], p.inputs['Base Color'])
    p.inputs['Roughness'].default_value = rug; p.inputs['Metallic'].default_value = met; p.inputs['Transmission Weight'].default_value = trans; p.inputs['IOR'].default_value = 1.4
    if emi: l.new(r.outputs[0], p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = emi
    b = n.new('ShaderNodeBump'); b.inputs['Strength'].default_value = rel; b.inputs['Distance'].default_value = .05; l.new(no.outputs['Fac'], b.inputs['Height']); l.new(b.outputs[0], p.inputs['Normal']); return m
NEUTRO = (.72, .72, .72)
def poe(o, m, bev=0, liso=True):
    o.data.materials.clear(); o.data.materials.append(m)
    if bev: b = o.modifiers.new('b', 'BEVEL'); b.width = bev; b.segments = 3; b.limit_method = 'ANGLE'
    for p in o.data.polygons: p.use_smooth = liso
    return o
def malha(v, f, m, liso=True, bev=0): me = bpy.data.meshes.new('x'); me.from_pydata([tuple(a) for a in v], [], f); me.validate(); o = bpy.data.objects.new('x', me); sc.collection.objects.link(o); return poe(o, m, bev, liso)
def bola(p, r, m, e=(1, 1, 1), giro=(0, 0, 0), rug=0., fr=3., sub=4):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1, location=(0, 0, 0)); o = bpy.context.object
    for q in o.data.vertices:
        c = q.co.copy(); q.co = V((c.x * e[0], c.y * e[1], c.z * e[2])) * r * (1 + rug * noise.fractal(c * fr + V((p[0] * 7, p[1] * 5, p[2] * 3)), 1, 2, 4))
    o.location = p; o.rotation_euler = giro; return poe(o, m)
def caixa(p, t, m, bev=.04, giro=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=p, rotation=giro); o = bpy.context.object; o.scale = t; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); return poe(o, m, bev)
def cil(a, b, r0, r1, m, S=24, bev=.02, liso=True):
    a, b = V(a), V(b); d = b - a; bpy.ops.mesh.primitive_cone_add(vertices=S, radius1=r0, radius2=max(r1, .0005), depth=d.length, location=(a + b) / 2); o = bpy.context.object; o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler(); return poe(o, m, bev, liso)
def tubo(pts, rs, m, S=14, chato=1., rug=0.):
    pts = [V(p) for p in pts]; n = len(pts); rs = rs if isinstance(rs, list) else [rs] * n; v = []; f = []; up = V((.13, .2, 1)).normalized()
    for i, p in enumerate(pts):
        t = (pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]).normalized(); a = t.cross(up).normalized(); b = t.cross(a)
        for j in range(S): g = 2 * math.pi * j / S; v.append(p + (a * math.cos(g) + b * math.sin(g) * chato) * rs[i] * (1 + rug * noise.noise(V((i * .4, math.cos(g) * 2, math.sin(g) * 2 + p.x)))))
    for i in range(n - 1): f += [(i * S + j, i * S + (j + 1) % S, (i + 1) * S + (j + 1) % S, (i + 1) * S + j) for j in range(S)]
    f += [tuple(range(S - 1, -1, -1)), tuple((n - 1) * S + j for j in range(S))]; return malha(v, f, m)
def bez(P, n=24):
    P = [V(p) for p in P]; out = []
    for i in range(n):
        t = i / (n - 1); Q = P
        while len(Q) > 1: Q = [a.lerp(b, t) for a, b in zip(Q, Q[1:])]
        out.append(Q[0])
    return out
def grade(F, nu, nv, m, esp=.03):
    v = [V(F(i / nu, j / nv)) for i in range(nu + 1) for j in range(nv + 1)]; f = [(i * (nv + 1) + j, i * (nv + 1) + j + 1, (i + 1) * (nv + 1) + j + 1, (i + 1) * (nv + 1) + j) for i in range(nu) for j in range(nv)]
    o = malha(v, f, m)
    if esp: s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = esp
    return o
def cristal(p, h, r, m, giro=(0, 0, 0), S=6):
    v = []; 
    for z, k in ((-.5, .55), (-.35, 1), (.22, .9)): v += [V((math.cos(2 * math.pi * j / S) * r * k * (1 + .12 * R.uniform(-1, 1)), math.sin(2 * math.pi * j / S) * r * k, z * h)) for j in range(S)]
    v += [V((r * .1, 0, h * .5))]; f = [tuple(range(S - 1, -1, -1))] + [(i * S + j, i * S + (j + 1) % S, (i + 1) * S + (j + 1) % S, (i + 1) * S + j) for i in range(2) for j in range(S)] + [(2 * S + j, 2 * S + (j + 1) % S, 3 * S) for j in range(S)]
    o = malha(v, f, m, False, .015); o.location = p; o.rotation_euler = giro; return o
def caveira(p, k, m, giro=(0, 0, 0)):
    import numpy as np
    arg = sys.argv; tmp = os.path.join(OUT, '_c.npz'); sys.argv = ['x', '--', tmp]; exec(open(os.path.join(AQUI, 'ceifador_caveira.py'), encoding='utf-8').read(), {'__name__': 'c'}); sys.argv = arg
    z = np.load(tmp); o = malha(z['v'].tolist(), [tuple(x) for x in z['f'].tolist()], m); z.close(); os.remove(tmp); o.location = p; o.scale = (k,) * 3; o.rotation_euler = giro; return o
OSSO = lambda: mat((.78, .7, .54), .55, 0, .35, 9); MADEIRA = lambda c=(.36, .19, .085): mat(c, .6, 0, .45, 7, (1, 1, 7)); ACO = lambda: mat((.62, .64, .68), .3, 1, .1, 5); FERRO = lambda: mat((.16, .16, .18), .45, .9, .25, 8); OURO = lambda: mat((.95, .62, .2), .28, 1, .1, 6)
COURO = lambda c=(.3, .15, .07): mat(c, .65, 0, .35, 14)
I = {}
def ic(f): I[f.__name__.strip('_')] = f; return f
@ic
def gota():
    m = mat(NEUTRO, .08, 0, .05, 3, trans=.35); grade(lambda u, v: V((math.cos(v * 6.2832) * (.72 * math.sin(math.pi * u ** .62) ** .9), math.sin(v * 6.2832) * (.72 * math.sin(math.pi * u ** .62) ** .9), -.75 + 1.75 * u ** 1.15)) if 0 < u < 1 else V((0, 0, -.75 + 1.75 * u)), 30, 32, m, 0)
    for p, r in (((-.75, -.1, -.6), .2), ((.72, -.2, -.65), .26), ((.55, .1, .35), .1)): bola(p, r, m, (1, 1, .8))
@ic
def osso():
    m = OSSO(); a, b = V((-.72, 0, -.62)), V((.72, 0, .62)); tubo([a.lerp(b, i / 15) for i in range(16)], [.17 + .13 * abs(i / 7.5 - 1) ** 3 for i in range(16)], m, rug=.2); d = (b - a).normalized(); q = V((-d.z, 0, d.x))
    for c, s in ((a, -1), (b, 1)): [bola(c + q * .2 * k + d * s * .06, .27, m, rug=.08) for k in (-1, 1)]
@ic
def cranio(): caveira((0, 0, .1), 6.4, OSSO(), (math.radians(8), 0, math.radians(24)))
@ic
def carne():
    m = mat((.5, .07, .05), .35, 0, .3, 5, cor2=(.25, .02, .02)); bola((-.12, 0, 0), .85, m, (1, .5, .78), (0, math.radians(-25), 0), .15, 1.6); bola((-.12, -.03, 0), .87, mat((.85, .66, .5), .45, 0, .2, 5), (.96, .44, .72), (0, math.radians(-25), 0), .15, 1.6).location.y = .12
    tubo(bez([(-.25, -.42, .15), (.0, -.46, .05), (.3, -.4, .12)]), .05, mat((.9, .75, .62), .5)); o = OSSO(); tubo(bez([(.5, 0, -.35), (.85, 0, -.62), (1.0, 0, -.75)]), .12, o); bola((1.02, 0, -.66), .15, o); bola((.9, 0, -.86), .15, o)
@ic
def pano():
    m = mat(NEUTRO, .85, 0, .25, 40); grade(lambda u, v: V(((u - .5) * 1.75 + .08 * math.sin(v * 9), -.25 + .12 * math.sin(u * 8 + v * 5) + .1 * math.cos(v * 9), (v - .5) * 1.6 + .1 * math.sin(u * 7) - (.16 * abs(math.sin(u * 23)) if v < .06 else 0))), 60, 60, m, .03)
@ic
def frasco():
    v = mat((.8, .85, .9), .05, 0, 0, trans=.92); l = mat(NEUTRO, .1, 0, 0, 3, emi=.25); perfil = [(0, -.78), (.55, -.76), (.74, -.45), (.66, -.12), (.32, .2), (.2, .34), (.2, .62), (.27, .68)]
    def gira(P, k, m): grade(lambda u, w: (lambda i, t: V((math.cos(w * 6.2832) * (P[i][0] * (1 - t) + P[i + 1][0] * t) * k, math.sin(w * 6.2832) * (P[i][0] * (1 - t) + P[i + 1][0] * t) * k, P[i][1] * (1 - t) + P[i + 1][1] * t)))(min(len(P) - 2, int(u * (len(P) - 1))), u * (len(P) - 1) - min(len(P) - 2, int(u * (len(P) - 1)))), 42, 32, m, 0)
    gira(perfil, 1, v); gira([(0, -.72), (.52, -.7), (.68, -.45), (.62, -.16), (0, -.15)], .96, l); cil((0, 0, .58), (0, 0, .92), .17, .2, mat((.45, .26, .12), .8, 0, .4, 12)); tubo([(math.cos(a) * .24, math.sin(a) * .24, .4) for a in [i * .3 for i in range(22)]], .035, COURO())
def pocao(cor):
    v = mat((.9, .9, .95), .04, 0, 0, trans=.9); l = mat(cor, .1, 0, 0, 4, emi=1.0, cor2=tuple(x * .5 for x in cor)); bola((0, 0, -.2), .72, v); bola((0, 0, -.24), .64, l, (1, 1, .9)); cil((0, 0, .4), (0, 0, .72), .2, .18, v); cil((0, 0, .7), (0, 0, .98), .17, .2, mat((.45, .26, .12), .8, 0, .4, 12))
    o = OURO(); tubo([(math.cos(a) * .24, math.sin(a) * .24, .48) for a in [i * .3 for i in range(22)]], .05, o); [tubo(bez([(s * .22, -.05, .45), (s * .85, -.2, .3), (s * .8, -.25, -.5), (s * .3, -.4, -.72)]), .035, o) for s in (-1, 1)]; tubo([(math.cos(a) * .42, math.sin(a) * .42, -.84) for a in [i * .3 for i in range(22)]], .07, o)
I['pocao_hp'] = lambda: pocao((.85, .01, .01)); I['pocao_mp'] = lambda: pocao((.02, .1, .95))
@ic
def orelha():
    m = mat(NEUTRO, .6, 0, .2, 8); grade(lambda u, v: V((-.7 + 1.75 * u, (v - .5) ** 2 * .5 - .1 * u, -.55 + 1.35 * u + (v - .5) * 1.25 * math.sin(math.pi * min(1, u * .82 + .16)) ** .8)), 30, 24, m, .1); grade(lambda u, v: V((-.5 + 1.3 * u, (v - .5) ** 2 * .4 - .17 - .08 * u, -.42 + 1.02 * u + (v - .5) * .7 * math.sin(math.pi * min(1, u * .82 + .16)))), 20, 16, mat((.42, .3, .3), .6), .03)
@ic
def pena():
    m = mat(NEUTRO, .7, 0, .5, 9, (1, 1, 1)); eixo = bez([(-.8, 0, -.95), (-.25, 0, -.2), (.2, 0, .5), (.85, 0, .95)], 40); tubo(eixo, [.05 * (1 - i / 45) + .008 for i in range(40)], OSSO())
    for i in range(6, 39):
        p = eixo[i]; t = (eixo[min(39, i + 1)] - eixo[i - 1]).normalized(); q = V((-t.z, 0, t.x)); L = .42 * math.sin(math.pi * ((i - 5) / 35) ** .7) ** .6
        for s in (-1, 1): c = p + q * s * L + t * .28; malha([p - t * .04, p + t * .05, c + t * .06 + V((0, -.03, 0)), c], [(0, 1, 2, 3)], m).modifiers.new('s', 'SOLIDIFY').thickness = .02
@ic
def dente():
    m = OSSO(); tubo(bez([(-.45, 0, .85), (-.5, 0, .1), (-.1, 0, -.6), (.62, 0, -.92)], 26), [.36 * (1 - i / 26) ** .75 + .01 for i in range(26)], m, 20, rug=.08); bola((-.45, 0, .85), .37, mat((.34, .1, .07), .5, 0, .4, 6), (1, 1, .4), rug=.2)
@ic
def garra():
    m = mat(NEUTRO, .3, 0, .2, 6)
    for x in (-.55, 0, .55): tubo(bez([(x - .1, 0, .75), (x - .25, -.05, .1), (x - .05, -.1, -.5), (x + .4, -.1, -.85)], 22), [.2 * (1 - i / 22) ** .8 + .008 for i in range(22)], m, 16); bola((x - .1, 0, .72), .24, mat((.2, .12, .08), .8, 0, .5, 10), (1, 1, .8), rug=.2)
@ic
def asa():
    m = mat(NEUTRO, .6, 0, .3, 7); o = V((-.85, 0, .55)); D = [V((-.55, 0, -.75)), V((.05, 0, -.62)), V((.65, 0, -.35)), V((1.05, 0, .25))]; [tubo(bez([o, o.lerp(d, .5) + V((.12, -.1, .3)), d], 16), [.07 * (1 - i / 17) + .01 for i in range(16)], m) for d in D]
    for a, b in zip(D, D[1:]): grade(lambda u, v, a=a, b=b: (lambda p, q: p.lerp(q, v) + V((0, .06, .18 * math.sin(math.pi * v) * u)))(bez([o, o.lerp(a, .5) + V((.12, -.1, .3)), a], 21)[round(u * 20)], bez([o, o.lerp(b, .5) + V((.12, -.1, .3)), b], 21)[round(u * 20)]), 20, 10, m, .02)
@ic
def pele():
    m = mat(NEUTRO, .95, 0, .9, 26, (1, 1, .5)); C = [(-1, .72), (-.62, .55), (-.42, .82), (0, .95), (.42, .82), (.62, .55), (1, .72), (.86, .36), (.6, .1), (.62, -.3), (.98, -.72), (.6, -.78), (.3, -.62), (0, -1.0), (-.3, -.62), (-.6, -.78), (-.98, -.72), (-.62, -.3), (-.6, .1), (-.86, .36)]
    def F(u, v): k = v * len(C); i = int(k) % len(C); t = k - int(k); x = C[i][0] * (1 - t) + C[(i + 1) % len(C)][0] * t; z = C[i][1] * (1 - t) + C[(i + 1) % len(C)][1] * t; return V((x * u, -.16 * math.cos(u * 1.4) + .06 * math.sin(x * u * 6) + .05 * math.sin(z * u * 7), z * u))
    grade(F, 20, 100, m, .06)
@ic
def seda():
    m = mat(NEUTRO, .5, 0, .2, 20); bola((0, 0, 0), .62, m); 
    for i in range(34):
        q = Matrix.Rotation(R.random() * 6.28, 3, 'Z') @ Matrix.Rotation(R.random() * 6.28, 3, 'X'); tubo([q @ (V((math.cos(a), math.sin(a), 0)) * (.66 + .05 * R.random())) for a in [k * .2 for k in range(33)]], .035, m, 6)
    tubo(bez([(.4, -.3, -.5), (.8, -.5, -.9), (1.1, -.2, -.6)]), .035, m, 6)
@ic
def teia():
    m = mat((.95, .95, 1), .3, 0, .1, 10); C = V((0, 0, 0)); T = [V((math.cos(a) * r, 0, math.sin(a) * r)) for a, r in [(k * math.pi / 5 + .15, 1.08 + .1 * R.uniform(-1, 1)) for k in range(10)]]; [tubo([C.lerp(t, i / 6) for i in range(7)], .022, m, 6) for t in T]
    for r in (.2, .38, .56, .74, .92):
        for a, b in zip(T, T[1:] + T[:1]): tubo(bez([a * r, (a + b) * r * .42, b * r], 10), .018, m, 6)
    [bola(T[i] * r, .045, m) for i, r in ((1, .56), (4, .38), (7, .74), (8, .92))]
@ic
def olho():
    bola((0, 0, 0), .85, mat((.85, .8, .72), .12, 0, .05, 4, cor2=(.6, .2, .15))); bola((-.12, -.62, .12), .42, mat(NEUTRO, .1, 0, .3, 14), (1, .55, 1)); bola((-.17, -.82, .16), .2, mat((.01, .01, .01), .05), (.5, .3, 1.1)); [tubo(bez([(.2, .7, -.2), (.3 + .2 * k, .9, -.6), (.6 + .3 * k, .6, -1.0)]), .06, mat((.5, .08, .06), .4)) for k in (-1, 0, 1)]
@ic
def cristal_():
    m = mat(NEUTRO, .08, 0, .05, 3, trans=.45, emi=.12)
    for p, h, r, g in (((0, 0, .05), 1.95, .36, (0, .08, .3)), ((-.42, -.05, -.25), 1.25, .24, (.1, -.45, .1)), ((.45, -.08, -.28), 1.15, .22, (.1, .5, .6)), ((.15, -.35, -.5), .7, .16, (.5, .2, 0)), ((-.2, -.3, -.55), .6, .15, (.4, -.3, .5))): cristal(p, h, r, m, g)
@ic
def minerio():
    p = mat((.2, .19, .19), .9, 0, .6, 5); m = mat(NEUTRO, .22, .9, .2, 6)
    for c, r in (((0, 0, -.2), .72), ((-.55, -.1, -.5), .38), ((.55, -.15, -.48), .42)): bola(c, r, p, (1.1, .9, .85), rug=.35, fr=1.8, sub=5)
    for i in range(16): a = R.uniform(-2.9, -.25); b = R.uniform(-.2, 1.2); d = V((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))); cristal(V((0, 0, -.2)) + d * .74, .26 + .16 * R.random(), .12, m, d.to_track_quat('Z', 'Y').to_euler(), 5)
@ic
def lingote():
    m = mat(NEUTRO, .28, 1, .12, 5)
    def barra(p, g): o = malha([(-.85, -.34, -.18), (.85, -.34, -.18), (.85, .34, -.18), (-.85, .34, -.18), (-.7, -.22, .18), (.7, -.22, .18), (.7, .22, .18), (-.7, .22, .18)], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m, True, .05); o.location = p; o.rotation_euler = (0, 0, g)
    barra((-.05, .32, -.4), .35); barra((.1, -.4, -.42), .3); barra((0, -.05, .02), -.35)
@ic
def pedra(): m = mat(NEUTRO, .9, 0, .6, 5); bola((0, 0, -.1), .85, m, (1.1, .9, .8), rug=.4, fr=1.6, sub=5); bola((.7, -.3, -.6), .3, m, rug=.4, sub=4)
@ic
def saco():
    m = COURO((.42, .24, .12)); bola((0, 0, -.25), .75, m, (1, .85, .88), rug=.12, fr=2); tubo(bez([(0, 0, .3), (0, 0, .5), (0, 0, .85)], 10), [.34, .26, .2, .17, .18, .22, .28, .33, .36, .37], m, 24, rug=.3); tubo([(math.cos(a) * .2, math.sin(a) * .2, .5) for a in [i * .3 for i in range(22)]], .05, mat((.7, .55, .3), .8)); o = OURO(); [cil((x, y, z), (x + .03, y - .05, z + .06), .17, .17, o) for x, y, z in ((.7, -.5, -.85), (.45, -.75, -.88), (-.6, -.6, -.88))]
@ic
def ovo(): bola((0, 0, 0), .8, mat(NEUTRO, .4, 0, .2, 5), (.8, .8, 1.08)); [bola((.64 * math.cos(a) * math.cos(b), .64 * math.sin(a) * math.cos(b), .86 * math.sin(b)), .09, mat((.3, .25, .3), .5), (1, 1, 1)) for a, b in ((-1, .3), (-2, -.2), (-1.5, .8), (-.5, -.4), (-2.6, .5))]
@ic
def coroa():
    o = OURO(); g = mat((.7, .02, .03), .06, 0, 0, trans=.4, emi=.4); grade(lambda u, v: V((math.cos(v * 6.2832) * .78, math.sin(v * 6.2832) * .78, -.55 + u * (.45 + .75 * abs(math.cos(v * math.pi * 7)) ** 2.2))), 20, 140, o, .06); [bola((math.cos(k * 6.2832 / 7) * .8, math.sin(k * 6.2832 / 7) * .8, .68), .1, o) for k in range(7)]; [bola((math.cos(a) * .82, math.sin(a) * .82, -.32), .13, g, (1, 1, 1.2)) for a in [-.35 - k * .8 for k in range(4)]]; [tubo([(math.cos(a) * .8, math.sin(a) * .8, z) for a in [i * .1 for i in range(64)]], .05, o) for z in (-.55, -.1)]
@ic
def biscoito(): m = mat((.72, .42, .17), .8, 0, .4, 9); o = cil((0, .1, -.0), (0, -.12, .08), .88, .84, m, 48, .08); o2 = mat((.12, .05, .02), .5); [bola((r * math.cos(a), -.16 , .06 + r * math.sin(a)), .12, o2, (1, .6, 1), rug=.2) for r, a in ((.5, .3), (.55, 1.6), (.5, 2.9), (.45, 4.1), (.6, 5.3), (.1, 1))]
@ic
def pao():
    m = mat((.68, .36, .12), .6, 0, .3, 5, cor2=(.42, .18, .05)); bola((0, 0, 0), .95, m, (1.05, .62, .6), (0, -.25, 0), .06, 2); c = mat((.92, .74, .46), .8, 0, .3, 14); [bola((x, -.36, .26 - x * -.27), .3, c, (.32, .5, .95), (.5, .35, 0)) for x in (-.5, 0, .5)]
@ic
def queijo():
    m = mat((.95, .64, .14), .45, 0, .1, 4); malha([(-.95, .3, -.5), (.85, -.55, -.5), (.95, .55, -.5), (-.95, .3, .35), (.85, -.55, .35), (.95, .55, .35)], [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], m, True, .06); b = mat((.55, .3, .04), .6); [bola(p, r, b, (1, .35, 1), (0, 0, -.44)) for p, r in (((-.3, -.02, -.1), .15), ((.25, -.27, .12), .11), ((.45, -.37, -.25), .17), ((-.02, -.14, -.33), .09))]
@ic
def torta():
    m = mat((.75, .42, .15), .65, 0, .3, 8); cil((0, 0, -.45), (0, 0, .0), .72, .95, m, 48, .05); [bola((math.cos(a) * .92, math.sin(a) * .92, .04), .13, m) for a in [k * 6.2832 / 22 for k in range(22)]]; cil((0, 0, -.02), (0, 0, .06), .86, .84, mat((.45, .03, .06), .2, 0, .3, 10), 48); [tubo(bez([(x, -.8 * math.cos(x * 1.2), .08), (x, 0, .22), (x, .8 * math.cos(x * 1.2), .08)], 14), .075, m, 8, .6) for x in (-.5, 0, .5)]; [tubo(bez([(-.8 * math.cos(y * 1.2), y, .1), (0, y, .26), (.8 * math.cos(y * 1.2), y, .1)], 14), .075, m, 8, .6) for y in (-.5, 0, .5)]
@ic
def ensopado():
    m = MADEIRA((.4, .2, .09)); grade(lambda u, v: V((math.cos(v * 6.2832) * (.45 + .5 * math.sin(u * 1.57)), math.sin(v * 6.2832) * (.45 + .5 * math.sin(u * 1.57)), -.65 + .75 * u)), 16, 48, m, .08); cil((0, 0, -.05), (0, 0, .0), .88, .88, mat((.5, .2, .05), .15, 0, .2, 6), 48); [bola((x, y, .02), r, mat(c, .4), (1, 1, .6), rug=.2) for x, y, r, c in ((-.3, -.3, .2, (.8, .3, .05)), (.3, -.2, .22, (.4, .16, .08)), (0, .3, .2, (.75, .6, .25)), (.5, .3, .13, (.15, .45, .08)), (-.55, .2, .12, (.15, .45, .08)))]; tubo(bez([(.2, 0, 0), (.6, .1, .5), (.95, .2, 1.0)]), .06, m)
@ic
def tora():
    c = mat((.62, .55, .5), .9, 0, 1, 5, (1, 5, 5)); m = mat((.85, .8, .72), .7, 0, .2, 2.5, cor2=(.6, .52, .42)); a, b = V((-.85, .35, .15)), V((.6, -.35, -.12)); d = (b - a).normalized(); tubo([a.lerp(b, i / 12) for i in range(13)], .5, c, 30, rug=.12); q = d.to_track_quat('Z', 'Y').to_euler()
    for r in (.44, .36, .28, .19, .1): o = cil(b + d * (.52 - r) * .05, b + d * ((.52 - r) * .05 + .015), r, r, m if int(r * 100) % 2 else mat((.6, .5, .38), .8), 32, 0)
    tubo(bez([(-.2, .0, .5), (-.25, -.05, .75), (-.4, -.1, .95)]), [.11 - .002 * i for i in range(24)], c)
@ic
def varinha():
    m = mat(NEUTRO, .5, 0, .4, 6, (3, 3, 1)); P = bez([(-.9, 0, -.9), (-.3, 0, -.15), (.25, 0, .3), (.8, 0, .85)], 36); tubo(P, [.13 - .0018 * i + .02 * math.sin(i * .9) for i in range(36)], m, 14, rug=.25)
    for f in (0, 2.1, 4.2): tubo([P[35] + V((math.cos(f + t * 2.5) * .2 * math.sin(math.pi * t), math.sin(f + t * 2.5) * .2 * math.sin(math.pi * t), 0)) + V((.35, 0, .36)) * t * .6 for t in [i / 12 for i in range(13)]], [.05 * (1 - i / 14) + .008 for i in range(13)], m, 8)
    c = COURO(); [tubo([P[k] + V((math.cos(a) * .12, math.sin(a) * .13, -math.cos(a) * .1)) for a in [i * .45 for i in range(15)]], .035, c, 8) for k in range(3, 11, 1)]
@ic
def foco():
    g = mat(NEUTRO, .04, 0, 0, 3, trans=.5, emi=.25); o = OURO(); v = []; S = 8
    for z, r in ((.42, .42), (.16, .72), (-.75, .02)): v += [V((math.cos(2 * math.pi * (j + .5 * (z == .16)) / S) * r, math.sin(2 * math.pi * (j + .5 * (z == .16)) / S) * r, z)) for j in range(S)]
    x = malha(v, [tuple(range(S))] + [(j, (j + 1) % S, S + j) for j in range(S)] + [((j + 1) % S, S + (j + 1) % S, S + j) for j in range(S)] + [(S + j, S + (j + 1) % S, 2 * S + (j + 1) % S, 2 * S + j) for j in range(S)], g, False); x.location.z = .2; x.rotation_euler = (.35, .1, .2); [tubo(bez([(math.cos(a) * .5, math.sin(a) * .5, -.75), (math.cos(a) * 1.05, math.sin(a) * 1.05, -.2), (math.cos(a) * .66, math.sin(a) * .66, .45)]), [.09 - .003 * i for i in range(24)], o) for a in (-2.6, -1.57 + .2, -.5, .9, 2.2)]; tubo([(math.cos(a) * .5, math.sin(a) * .5, -.78) for a in [i * .1 for i in range(64)]], .08, o)
@ic
def gema_():
    g = mat(NEUTRO, .03, 0, 0, 2, trans=.5, emi=.2); S = 8; v = []
    for z, r in ((.4, .5), (.12, .88), (-.85, .02)): v += [V((math.cos(2 * math.pi * (j + .5 * (z == .12)) / S) * r, math.sin(2 * math.pi * (j + .5 * (z == .12)) / S) * r, z)) for j in range(S)]
    x = malha(v, [tuple(range(S))] + [(j, (j + 1) % S, S + j) for j in range(S)] + [((j + 1) % S, S + (j + 1) % S, S + j) for j in range(S)] + [(S + j, S + (j + 1) % S, 2 * S + (j + 1) % S, 2 * S + j) for j in range(S)], g, False); x.rotation_euler = (.3, .15, .3); x.location.z = .15
@ic
def colmeia():
    m = mat((.82, .52, .14), .8, 0, .3, 9)
    for i in range(9): z = -.75 + i * .18; r = .8 * math.sin(math.pi * (.2 + .72 * i / 8)) ** .8; tubo([(math.cos(a) * r, math.sin(a) * r, z) for a in [k * .1 for k in range(64)]], .13, m, 12, rug=.06)
    bola((0, 0, -.05), .7, m, (1, 1, 1.1)); bola((0, -.74, -.25), .18, mat((.02, .01, 0), .9), (1, .4, 1)); y = mat((.95, .65, .05), .4); p = mat((.03, .02, .01), .5); z = mat((.9, .95, 1), .1, trans=.6)
    for c in ((.75, -.6, .55), (-.8, -.5, .2), (.5, -.8, -.6)): c = V(c); bola(c, .13, y, (1.5, 1, 1)); [bola(c + V((x, 0, 0)), .135, p, (.25, 1, 1)) for x in (-.05, .09)]; [bola(c + V((-.02, s * .06, .15)), .12, z, (.6, .3, 1), (s * .5, 0, 0)) for s in (-1, 1)]
@ic
def semente(): m = mat(NEUTRO, .4, 0, .25, 6); [bola(p, .3, m, (.62, .55, 1), g) for p, g in (((-.45, -.1, -.35), (.3, .5, 0)), ((.1, -.35, -.5), (.2, -.9, 0)), ((.5, 0, -.2), (0, -.4, 0)), ((-.05, .1, .1), (0, .2, 0)), ((-.6, .2, .35), (0, 1.1, 0)), ((.35, -.1, .5), (.3, -.2, 0)))]
@ic
def papiro():
    m = mat(NEUTRO, .6, 0, .3, 8, (4, 4, .5)); 
    for i in range(9): x = -.32 + .08 * i; b = V((x * .6, .1 * math.sin(i * 2), -1.0)); t = V((x * 2.4, .15 * math.cos(i * 3), .35 + .12 * math.sin(i * 1.7))); tubo([b.lerp(t, k / 8) for k in range(9)], .06, m, 8); [tubo(bez([t, t + V((math.cos(a) * .12, math.sin(a) * .12, .35)), t + V((math.cos(a) * .42, math.sin(a) * .35, .28 + .12 * math.sin(a * 3)))], 8), [.022 - .002 * k for k in range(8)], m, 5) for a in [j * 6.2832 / 11 for j in range(11)]]
    tubo([(math.cos(a) * .3, math.sin(a) * .2, -.45) for a in [i * .1 for i in range(64)]], .06, COURO())
@ic
def fibra():
    m = mat(NEUTRO, .8, 0, .4, 12, (6, 6, .6))
    for i in range(26): x = R.uniform(-.3, .3); y = R.uniform(-.2, .2); s = R.uniform(-1, 1); tubo(bez([(x * 2 - .1, y, -1), (x * .5, y * .6, -.1), (x * .5, y * .6, .1), (x * 2.4 + s * .15, y, 1)], 18), .045, m, 6)
    tubo([(math.cos(a) * .24, math.sin(a) * .2, .0) for a in [i * .1 for i in range(64)]], .07, COURO())
@ic
def folha():
    m = mat((.86, .84, .78), .85, 0, .25, 18, (1, 1, 5))
    for i in range(4): o = grade(lambda u, v: V(((u - .5) * 1.35, .04 * math.sin(u * 5), (v - .5) * 1.75 + .02 * math.sin(u * 40) * (v > .97))), 40, 30, m, .015); o.location = (.05 * i - .1, -.09 * i + .1, 0); o.rotation_euler = (0, .12 * i - .16, .05 * i)
@ic
def tecido():
    m = mat(NEUTRO, .8, 0, .2, 50); a, b = V((-.95, .2, .15)), V((.85, .2, .15)); tubo([a.lerp(b, i / 14) for i in range(15)], .42, m, 30, rug=.03); cil(a - V((.12, 0, 0)), b + V((.12, 0, 0)), .1, .1, MADEIRA()); grade(lambda u, v: V((-.95 + 1.8 * u, -.2 - .38 * v - .05 * math.sin(u * 9) * v, .1 - .85 * v ** .8 + .05 * math.sin(u * 14) * v)), 50, 24, m, .03)
@ic
def frag(): m = mat(NEUTRO, .35, 0, .3, 5, emi=.15); [cristal(p, h, r, m, g, 5) for p, h, r, g in (((-.4, 0, .1), 1.1, .3, (0, .5, 0)), ((.45, -.1, -.1), .9, .26, (0, -.6, .4)), ((0, -.3, -.6), .6, .22, (0, 1.3, 0)))]
@ic
def runa():
    p = mat((.3, .3, .33), .85, 0, .5, 6); g = mat(NEUTRO, .2, 0, 0, emi=1.6); bola((0, 0, 0), .98, p, (.8, .32, 1), rug=.12, fr=1.5, sub=5); q = lambda *P: tubo([V((x, -.36 + .16 * (x * x + z * z), z)) for x, z in P], .055, g, 8); q((-.0, -.6), (0, -.3), (0, 0), (0, .3), (0, .6)); q((0, .55), (.15, .4), (.32, .2)); q((0, .15), (-.15, 0), (-.32, -.2)); q((0, -.05), (.15, -.2), (.32, -.4))
# ---- ferramentas
def cabo(a, b, r=.075): m = MADEIRA(); a, b = V(a), V(b); tubo([a.lerp(b, i / 14) for i in range(15)], [r * (1 + .12 * math.sin(i * .8)) for i in range(15)], m, 14); d = b - a; [tubo([a + d * k + V((math.cos(t) * .09, math.sin(t) * .09, -math.cos(t) * .08)) for t in [i * .45 for i in range(15)]], .025, COURO(), 6) for k in (.06, .1, .14, .18, .22)]
def lamina(P, esp, m, p, g):
    """perfil fechado no plano XZ, afinado na borda"""
    n = len(P); c = V((sum(x for x, z in P) / n, 0, sum(z for x, z in P) / n)); v = [V((x, 0, z)) for x, z in P] + [c.lerp(V((x, 0, z)), .72) + V((0, s * esp, 0)) for s in (-1, 1) for x, z in P]
    f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [((i + 1) % n, i, 2 * n + i, 2 * n + (i + 1) % n) for i in range(n)] + [tuple(n + i for i in range(n)), tuple(2 * n + i for i in range(n - 1, -1, -1))]; o = malha(v, f, m, False); o.location = p; o.rotation_euler = g; return o
@ic
def machado(): cabo((-.75, 0, -.95), (.45, 0, .85)); lamina([(-.12, .2), (.25, .28), (.62, .62), (.78, .1), (.72, -.45), (.3, -.2), (-.12, -.16)], .07, ACO(), (.32, -.02, .6), (0, .55, 0)); caixa((.28, 0, .6), (.24, .2, .42), FERRO(), .04, (0, .58, 0))
@ic
def picareta(): cabo((-.7, 0, -.95), (.4, 0, .65)); m = ACO(); d = V((-.87, 0, .5)); q = V((.5, 0, .87)); [tubo(bez([V((.4, 0, .65)), V((.4, 0, .65)) + d * s * .5 + q * .18, V((.4, 0, .65)) + d * s * 1.0 - q * .22], 18), [.12 * (1 - i / 19) ** .6 + .006 for i in range(18)], m, 4, 1) for s in (-1, 1)]; caixa((.4, 0, .66), (.26, .24, .26), FERRO(), .04, (0, .55, 0))
@ic
def martelo(): cabo((-.65, 0, -.95), (.35, 0, .55)); m = ACO(); caixa((.4, 0, .62), (1.05, .42, .4), m, .06, (0, .55, 0)); [caixa(V((.4, 0, .62)) + V((.85, 0, -.52)) * s * .5, (.14, .5, .48), FERRO(), .04, (0, .55, 0)) for s in (-1, 1)]
@ic
def kit_joalheiro():
    a = ACO(); c = COURO((.45, .07, .05)); [tubo(bez([(s * .55, 0, -.95), (s * .5, 0, -.35), (s * .02, 0, .12)]), .085, c) for s in (-1, 1)]; [tubo(bez([(s * .04, 0, .1), (-s * .3, 0, .45), (-s * .04, 0, .98)]), [.12 * (1 - i / 30) for i in range(24)], a) for s in (-1, 1)]; cil((0, -.12, .12), (0, .12, .12), .15, .15, FERRO()); g = mat((.05, .5, .95), .04, trans=.5, emi=.5); cristal((.72, -.2, .1), .6, .26, g, (.3, .2, 0), 8)
@ic
def pilao():
    m = mat((.5, .47, .44), .85, 0, .4, 9); grade(lambda u, v: V((math.cos(v * 6.2832) * (.42 + .4 * u ** .7), math.sin(v * 6.2832) * (.42 + .4 * u ** .7), -.85 + .95 * u)), 16, 48, m, .12); cil((0, 0, -.92), (0, 0, -.78), .52, .46, m, 40); cil((0, 0, -.5), (0, 0, -.18), .5, .62, mat((.3, .5, .12), .9, 0, .8, 14)); tubo([V((-.1, -.1, -.3)).lerp(V((.75, .1, .95)), i / 10) for i in range(11)], [.19, .19, .16, .12, .1, .1, .1, .1, .11, .13, .12], m, 18)
@ic
def pena_tinta():
    v = mat((.12, .14, .2), .06, 0, 0, trans=.5); bola((-.35, 0, -.55), .5, v, (1, 1, .75)); cil((-.35, 0, -.3), (-.35, 0, .0), .2, .24, v); bola((-.35, 0, -.58), .44, mat((.01, .01, .04), .1), (1, 1, .7)); eixo = bez([(-.35, -.0, -.4), (.0, -.05, .3), (.7, -.1, 1.05)], 30); tubo(eixo, .025, OSSO(), 6); m = mat((.85, .82, .78), .8, 0, .5, 10)
    for i in range(10, 29): p = eixo[i]; t = (eixo[i + 1] - eixo[i - 1]).normalized(); q = V((-t.z, 0, t.x)); L = .3 * math.sin(math.pi * ((i - 9) / 21) ** .7) ** .6; [malha([p - t * .05, p + t * .05, p + q * s * L + t * .24, p + q * s * L + t * .16], [(0, 1, 2, 3)], m).modifiers.new('s', 'SOLIDIFY').__setattr__('thickness', .015) for s in (-1, 1)]
@ic
def tesoura():
    a = ACO(); o = OURO(); [lamina([(-.09, 0), (.1, 0), (.02, 1.25)], .035, a, (0, s * .03, -.05), (0, s * .3, 0)) for s in (-1, 1)]; [tubo([V((s * -.38, s * .03, -.62)) + V((math.cos(t) * .24, 0, math.sin(t) * .3)) for t in [i * .12 for i in range(54)]], .06, o, 10) for s in (-1, 1)]; [tubo(bez([(0, s * .03, 0), (-s * .12, s * .03, -.2), (-s * .28, s * .03, -.38)]), .07, a) for s in (-1, 1)]; cil((0, -.1, 0), (0, .1, 0), .08, .08, o)
@ic
def laco():
    m = mat((.75, .6, .35), .8, 0, .8, 16); tubo([V((math.cos(a) * .62, math.sin(a) * .22 - .1, .35 + math.sin(a) * .42)) for a in [i * .11 for i in range(58)]], .065, m, 10, rug=.2); [tubo([V((-.1 + math.cos(a) * (.42 + .02 * k), math.sin(a) * .35, -.55 + k * .1)) for a in [i * .11 for i in range(58)]], .06, m, 10, rug=.2) for k in range(4)]; tubo(bez([(.6, -.1, .3), (.75, -.2, -.2), (.3, -.3, -.4)]), .065, m, 10, rug=.2); g = mat((.5, .9, 1), .2, emi=2); [bola((math.cos(a) * .62, math.sin(a) * .22 - .16, .35 + math.sin(a) * .42), .055, g) for a in (.4, 1.7, 3, 4.2, 5.4)]
@ic
def bancada():
    m = MADEIRA(); caixa((0, 0, .1), (1.9, .95, .16), m); [caixa((x, y, -.42), (.16, .16, .9), m) for x in (-.8, .8) for y in (-.36, .36)]; caixa((0, 0, -.55), (1.6, .7, .07), m); a = ACO(); caixa((-.45, -.1, .28), (.42, .3, .2), FERRO()); cristal((.25, -.15, .35), .35, .15, mat((.9, .05, .1), .05, trans=.4, emi=.4)); bola((.65, .1, .32), .16, OURO()); tubo(bez([(.1, .2, .2), (.2, .3, .7), (.5, .1, .8)]), .03, a)
@ic
def moeda(): o = OURO(); [cil((x, y, z), (x + .04, y - .02, z + .13), .48, .48, o, 40, .03) for x, y, z in ((-.35, .2, -.8), (-.3, .22, -.64), (-.38, .18, -.48), (.45, -.1, -.8), (.42, -.12, -.64), (-.33, .2, -.32))]; cil((.1, -.52, -.25), (.13, -.4, -.2), .5, .5, o, 40, .03); cil((.09, -.55, -.26), (.1, -.5, -.24), .34, .34, mat((.7, .38, .1), .4, 1), 6, .02)
@ic
def couro():                                                         # rolo de couro curtido, com a correia
    m = mat(NEUTRO, .6, 0, .5, 9); P = []; Rr = []
    grade(lambda u, v: ((v - .5) * 1.7 + .05 * math.sin(u * 9), -(.12 + .42 * u) * math.sin(u * 15) - .05, -.05 + (.12 + .42 * u) * math.cos(u * 15)), 90, 16, m, .07)
    grade(lambda u, v: ((v - .5) * 1.7 + .10 * math.sin(v * 9) * u, -.34 - .55 * u, -.52 - .10 * u + .05 * math.sin(v * 11)), 14, 22, m, .07)
@ic
def couro_f():
    m = COURO((.16, .07, .03))
    for x in (-.45, .45): tubo([(x, -math.sin(a) * .62 - .05, -.05 + math.cos(a) * .62) for a in [i * .20 for i in range(33)]], .055, m, 10, 1.6)
    o = OURO(); [caixa((x, -.66, .10), (.20, .06, .22), o, .03) for x in (-.45, .45)]
@ic
def kit_fazenda_f():                                                 # estacas amarradas, teia e fardo de seda
    m = MADEIRA()
    for i, (x, y) in enumerate(((-.42, .2), (-.18, -.1), (.08, .2), (.32, -.12))): cil((x - .25, y, -.9), (x + .25, y, .55 + .1 * (i % 2)), .13, .12, m); cil((x + .25, y, .55 + .1 * (i % 2)), (x + .32, y, .85 + .1 * (i % 2)), .12, .01, m)
    c = mat((.75, .6, .35), .8, 0, .8, 16)
    for z in (-.5, .15): tubo([(math.cos(a) * .58 + .17 * z, math.sin(a) * .36 + .03, z + .02 * math.sin(a * 3)) for a in [i * .21 for i in range(31)]], .055, c, 8)
    s = mat((.85, .88, .95), .6, 0, .3, 9); bola((.55, -.55, -.60), .34, s, (1.15, 1, .95), rug=.1)
    for k in range(6): tubo([(.55 + math.cos(a) * .36 * math.cos(k * .5), -.55 + math.cos(a) * .33 * math.sin(k * .5) * .9, -.60 + math.sin(a) * .335) for a in [i * .21 for i in range(31)]], .018, mat((.6, .64, .72), .6), 6)
@ic
def kit_plantacao_f():                                               # caixote com terra e mudas de papiro
    m = MADEIRA(); [caixa((0, y, z), (1.6, .07, .24), m, .03) for y in (-.5, .5) for z in (-.72, -.46, -.20)]; [caixa((x, 0, z), (.07, 1.0, .24), m, .03) for x in (-.78, .78) for z in (-.72, -.46, -.20)]
    bola((0, 0, -.42), .5, mat((.12, .07, .04), .95, 0, 1.0, 9), (1.5, .95, .7), rug=.2); v = mat((.18, .42, .08), .5, 0, .2, 9)
    for i, (x, y, h) in enumerate(((-.45, .1, 1.0), (-.15, -.15, 1.25), (.12, .15, 1.45), (.42, -.05, 1.05), (.25, -.25, .8), (-.35, -.25, .75))):
        t = V((x * 1.35, y, -.15 + h)); tubo(bez([(x, y, -.2), (x, y, h * .5), t], 12), .032, v, 8)
        for k in range(16): a = k * 2.4; q = math.sqrt((k + .5) / 16); d = V((math.cos(a) * q, math.sin(a) * q, 1 - q * .8)); tubo(bez([t, t + d * .2, t + d * .34 - V((0, 0, .10 * q))], 6), [.018, .016, .014, .012, .010, .004], v, 5)
@ic
def frag_sangue_f():                                                 # coágulo que virou cristal
    m = mat((.62, .01, .02), .10, 0, .4, 5, trans=.25, emi=.30, cor2=(.10, 0, .005)); [cristal(p, h, r, m, g, 5) for p, h, r, g in (((-.35, 0, .12), 1.25, .30, (0, .45, 0)), ((.42, -.1, .0), .95, .26, (0, -.55, .4)), ((.05, -.3, -.5), .7, .24, (0, 1.2, 0)))]
    b = mat((.5, .0, .01), .05, 0, .1, 4, emi=.15); [tubo(bez([p, V(p) + V((.02, -.05, -.25)), V(p) + V((-.01, -.02, -.5 * k))], 12), [.05 + .05 * (i / 11) ** 3 for i in range(12)], b, 10) for p, k in (((-.55, -.2, -.25), 1), ((.5, -.25, -.3), 1.2), ((.02, -.42, -.62), .7))]
@ic
def frag_osso_f():                                                   # lascas de osso lavradas, com a alma ainda acesa nas rachaduras
    m = OSSO(); g = mat((.35, 1, .6), .4, emi=2.2)
    for p, a, k in (((-.42, 0, 0), .45, 1.15), ((.35, -.15, .05), -.5, 1.0), ((.0, -.35, -.35), 1.35, .75)):
        q = V((math.sin(a), 0, math.cos(a))); P = [V(p) + q * (t - .5) * 1.5 * k for t in [i / 15 for i in range(16)]]; tubo(P, [(.17 * (1 - abs(i / 15 - .15) ** 1.2) * (1 - (i / 15) ** 5) + .012) * k for i in range(16)], m, 9, rug=.35)
        n = V((q.z, 0, -q.x)); [tubo([V(p) + q * ((t - .55) * k + .12 * j) + n * (.02 * math.sin(i * 2.1)) + V((0, -.155 * k, 0)) for i, t in enumerate([.2 + z * .035 for z in range(7)])], .014, g, 6) for j in (0, 2, 4)]
@ic
def frag_sombra_f():                                                 # estilhaço negro com luz roxa por dentro
    m = mat((.05, .03, .08), .12, .3, .5, 5, cor2=(.004, .002, .008)); g = mat((.5, .15, 1), .3, emi=2.6); [cristal(p, h, r, m, a, 4) for p, h, r, a in (((-.32, 0, .1), 1.5, .26, (0, .35, 0)), ((.40, -.1, -.05), 1.2, .22, (0, -.5, .4)), ((.05, .1, .25), 1.1, .18, (0, -.08, .2)), ((.0, -.3, -.55), .8, .2, (0, 1.3, 0)))]
    [tubo([V(p) + V((x * i / 8 + .03 * math.sin(i * 2.2), -.21, z * i / 8)) for i in range(9)], [.030 * math.sin(3.14 * (i + .5) / 9) + .004 for i in range(9)], g, 6) for p, x, z in (((-.52, 0, -.3), .34, .85), ((.58, -.1, -.45), -.30, .65), ((-.3, -.32, -.62), .55, .12))]
def _joia(m, lados=8, fundo=-.85):
    v = []
    for z, r in ((.40, .46), (.14, .86), (fundo, .02)): v += [V((math.cos(2 * math.pi * (j + .5 * (z == .14)) / lados) * r, math.sin(2 * math.pi * (j + .5 * (z == .14)) / lados) * r, z)) for j in range(lados)]
    S = lados; x = malha(v, [tuple(range(S))] + [(j, (j + 1) % S, S + j) for j in range(S)] + [((j + 1) % S, S + (j + 1) % S, S + j) for j in range(S)] + [(S + j, S + (j + 1) % S, 2 * S + (j + 1) % S, 2 * S + j) for j in range(S)], m, False); x.rotation_euler = (.3, .15, .3); x.location.z = .15; return x
@ic
def gema_rubi_sangue_f():                                            # rubi em gota presa por garras, pingando
    _joia(mat((.85, .0, .03), .03, 0, 0, 3, trans=.45, emi=.45, cor2=(.25, 0, .01)), 7, -.95); a = ACO(); [tubo(bez([(math.cos(t) * .25, math.sin(t) * .25, -.95), (math.cos(t) * 1.05, math.sin(t) * 1.05, -.45), (math.cos(t) * .80, math.sin(t) * .80, .34)], 14), [.055 * (1 - i / 15) + .008 for i in range(14)], a, 8) for t in (.4, 1.7, 2.9, 4.2, 5.4)]
    b = mat((.6, 0, .01), .04, 0, .1, 4, emi=.25); bola((.12, -.2, -1.18), .13, b, (.8, .8, 1.3))
@ic
def gema_perola_osso_f():                                            # pérola na mão de osso
    bola((0, -.05, .18), .60, mat((.86, .80, .70), .12, .15, .05, 2, cor2=(.62, .55, .48)), rug=.02); o = OSSO()
    for i in range(5): t = -2.5 + i * .62; [tubo(P, [r * (.7 + .6 * abs(k / 9 * 2 - 1) ** 3) for k in range(10)], o, 10, rug=.15) for P, r in ((bez([(math.cos(t) * .16, math.sin(t) * .16, -.95), (math.cos(t) * .5, math.sin(t) * .5, -.75), (math.cos(t) * .66, math.sin(t) * .66, -.40)], 10), .085), (bez([(math.cos(t) * .67, math.sin(t) * .67, -.38), (math.cos(t) * .76, math.sin(t) * .76, -.1), (math.cos(t) * .68, math.sin(t) * .68, .18)], 10), .07), (bez([(math.cos(t) * .67, math.sin(t) * .67, .2), (math.cos(t) * .58, math.sin(t) * .58, .42), (math.cos(t) * .42, math.sin(t) * .42, .55)], 10), .05))]
    bola((0, 0, -.98), .24, o, (1.1, 1, .7), rug=.2)
@ic
def gema_onix_sombra_f():                                            # ônix com um olho de luz roxa dentro
    _joia(mat((.045, .03, .07), .04, .1, 0, 3, cor2=(.006, .004, .012)), 9, -.8); g = mat((.55, .18, 1), .3, emi=3.0); [tubo(bez([(-.50, -.86, .02), (0, -1.02, z), (.50, -.86, .02)], 16), [.036 * math.sin(3.14 * (i + .5) / 16) + .006 for i in range(16)], g, 6) for z in (.42, -.34)]; bola((0, -.98, .03), .12, g, (.50, .3, 1.35))
    a = mat((.16, .10, .24), .3, .9, .2, 8); [tubo(bez([(math.cos(t) * .2, math.sin(t) * .2, -.9), (math.cos(t) * 1.1, math.sin(t) * 1.1, -.35), (math.cos(t) * .82, math.sin(t) * .82, .42)], 14), [.07 * (1 - i / 15) + .008 for i in range(14)], a, 8) for t in (.9, 2.3, 3.9, 5.5)]
@ic
def almas_f():                                                       # frasco de vidro com as almas acesas, tampa de caveira
    v = mat((.55, .85, .72), .03, 0, 0, 2, trans=.94); g = mat((.35, 1, .62), .4, emi=1.8, cor2=(.04, .4, .2)); perfil = [(-.92, .30), (-.80, .58), (-.45, .74), (-.05, .66), (.22, .40), (.34, .24), (.60, .23)]
    grade(lambda u, w: (lambda i, t: V((math.cos(w * 6.2832) * (perfil[i][1] * (1 - t) + perfil[i + 1][1] * t), math.sin(w * 6.2832) * (perfil[i][1] * (1 - t) + perfil[i + 1][1] * t), perfil[i][0] * (1 - t) + perfil[i + 1][0] * t)))(min(5, int(u * 6)), u * 6 - min(5, int(u * 6))), 48, 48, v, .03)
    for t, k in ((0, 1.), (2.1, .8), (4.2, .9)): tubo([V((math.cos(t + i * .42) * .36 * k * (1 - i / 22), math.sin(t + i * .42) * .36 * k * (1 - i / 22), -.68 + i * .062)) for i in range(18)], [.13 * k * (1 - i / 18) ** .8 + .006 for i in range(18)], g, 10, rug=.3)
    caveira((0, 0, .86), 2.6, OSSO(), (.1, 0, .35)); a = ACO(); [tubo([(math.cos(q) * r, math.sin(q) * r, z) for q in [i * .21 for i in range(31)]], .04, a, 8) for r, z in ((.26, .58), (.75, -.42))]
def _amarra(a, b, r, ks, n):                                         # tiras de couro em volta e as runas acesas
    d = (b - a).normalized(); c = COURO((.16, .05, .03)); w = d.cross(n)
    for k in ks: q = a.lerp(b, k); tubo([q + n * math.cos(t) * r + w * math.sin(t) * r + d * .05 * math.sin(t) for t in [i * .21 for i in range(31)]], .038, c, 8)
@ic
def osso_chefe_f():                                                  # fêmur enorme amarrado com couro e dentes
    m = mat((.86, .78, .62), .5, 0, .4, 9, cor2=(.26, .17, .10)); a, b = V((-.62, 0, -.72)), V((.58, 0, .66)); d = (b - a).normalized(); n = V((d.z, 0, -d.x)); tubo([a.lerp(b, i / 23) for i in range(24)], [.22 * (.72 + .75 * abs(i / 23 * 2 - 1) ** 3.2) for i in range(24)], m, 20, rug=.12)
    for p, r in (((-.86, -.05, -.70), .28), ((-.60, .0, -.95), .26), ((.86, -.05, .60), .30), ((.56, .05, .92), .24)): bola(p, r, m, rug=.16)
    _amarra(a, b, .20, (.38, .45, .52, .59), n); g = mat((1, .10, .04), .4, emi=2.8); [tubo([a.lerp(b, k) + n * x + d * z + V((0, -.23, 0)) for x, z in P], .024, g, 6) for k, P in ((.24, ((-.09, -.05), (0, .08), (.09, -.05))), (.75, ((-.08, 0), (.08, 0), (0, .11), (-.08, 0))))]
    for k in (.38, .48, .58): q = a.lerp(b, k) + n * .18 + V((0, -.12, 0)); tubo(bez([q, q + n * .24 - V((0, 0, .08)), q + n * .34 - V((0, 0, .34))], 10), [.085 * (1 - i / 10) + .006 for i in range(10)], OSSO(), 10)
@ic
def presa_dragao_f():                                                # presa de dragão com a raiz em brasa
    m = mat((.88, .80, .64), .28, 0, .35, 5, (1, 1, .4), cor2=(.34, .20, .10)); P = bez([(-.62, 0, .88), (.10, -.05, .62), (.55, 0, -.10), (.38, 0, -1.05)], 30); tubo(P, [.42 * (1 - (i / 29) ** 1.5) + .01 for i in range(30)], m, 24, rug=.10); g = mat((1, .25, .03), .4, 0, .6, 6, emi=2.2, cor2=(.35, .01, 0)); bola((-.66, 0, .92), .36, g, (1, .9, .8), rug=.35)
    for k in (.18, .26): i = int(k * 29); q = P[i]; d = (P[i + 1] - P[i - 1]).normalized(); n = V((d.z, 0, -d.x)); r = .44 * (1 - k ** 1.5); tubo([q + n * math.cos(t) * r + V((0, math.sin(t) * r, 0)) for t in [j * .21 for j in range(31)]], .045, COURO((.16, .05, .03)), 8)
    [tubo([P[i] + V((x, -.30 + .012 * i, z)) for x, z in Q], .024, g, 6) for i, Q in ((13, ((-.10, .06), (.02, -.02), (.10, .08))), (17, ((-.08, 0), (.04, .05), (.02, -.09), (-.08, 0))))]
@ic
def garra_fera_f():                                                  # três garras de fera num anel de osso e pelo
    for i, x in enumerate((-.52, 0, .52)): tubo(bez([(x * .8, 0, .62), (x * 1.5, -.35, .35), (x * 1.35, -.30, -.40), (x * .85, 0, -1.02 + .18 * abs(i - 1))], 22), [.21 * (1 - (k / 21) ** 1.4) + .008 for k in range(22)], mat((.16, .11, .09), .18, 0, .4, 7, (1, 1, .4), cor2=(.03, .015, .012)), 16)
    m = OSSO(); [bola((x * .85, .02, .72), .25, m, (1, .9, .8), rug=.2) for x in (-.52, 0, .52)]; tubo(bez([(-.85, .1, .72), (0, -.16, 1.05), (.85, .1, .72)], 20), .10, COURO((.16, .05, .03)), 10); p = mat((.20, .13, .08), .9, 0, .4, 14)
    for k in range(46): x = -.72 + 1.44 * k / 45; tubo(bez([(x, -.08 + .1 * math.sin(k * 2.4), .86), (x * 1.05, -.24, .84 + .1 * math.sin(k)), (x * 1.12 + .05 * math.sin(k * 1.7), -.22, .58 + .10 * math.sin(k * 3.1))], 7), [.030 * (1 - j / 7) + .003 for j in range(7)], p, 5)
    g = mat((1, .10, .04), .4, emi=2.6); [tubo([(x * 1.42 + a, -.52, .06 + z) for a, z in ((-.05, .08), (.04, .0), (-.03, -.09))], .020, g, 6) for x in (-.52, 0, .52)]
I['cristal'] = cristal_; I['gema'] = gema_
fixos = [o for o in sc.collection.objects]
# ---- pesca: cada peixe tem o próprio corpo, e o assado é neutro (leva a cor do peixe)
def _peixe(cor, cor2, comp=1.0, alt=.36, larg=.2, curva=.18, cauda=.42, dorso=.2, manchas=5., brilho=.25, emi=0., olho=(.02, .02, .02), extra=None):
    m = mat(cor, brilho, .25, .35, manchas, cor2=cor2, emi=emi); b = mat(tuple(min(1, .55 + x * .4) for x in cor), brilho, .2, .2, 9); nd = mat(tuple(x * .8 for x in cor), .45, 0, .5, 14, (1, 1, 6), cor2=cor2, emi=emi * .7)
    L = [V(((t - .5) * 1.9 * comp, 0, curva * math.sin(t * 3.14159) - .05 + .35 * (t - .5))) for t in [i / 40 for i in range(41)]]
    h = lambda t: max(.02, (math.sin(3.14159 * min(1, (1 - t) * 1.04) ** .72) ** .75) * (1 if t < .9 else 1)); v = []; f = []; S_ = 28
    for i, p in enumerate(L):
        t = i / 40; g = (L[min(40, i + 1)] - L[max(0, i - 1)]).normalized(); n = V((-g.z, 0, g.x)); r = h(t)
        for j in range(S_): a = 2 * math.pi * j / S_; v.append(p + n * math.sin(a) * alt * r + V((0, math.cos(a) * larg * r, 0)))
    f = [(i * S_ + j, i * S_ + (j + 1) % S_, (i + 1) * S_ + (j + 1) % S_, (i + 1) * S_ + j) for i in range(40) for j in range(S_)] + [tuple(range(S_ - 1, -1, -1)), tuple(40 * S_ + j for j in range(S_))]; malha(v, f, m)
    def nad(pts, esp=.025): o = malha([(x, y, z) for x, y, z in pts], [tuple(range(len(pts)))], nd, False); w_ = o.modifiers.new('s', 'SOLIDIFY'); w_.thickness = esp; w_.offset = 0
    c = L[0]; nad([c + V((.10, 0, .05)), c + V((-.22, 0, .20 + cauda * .6)), c + V((-.42, 0, .10 + cauda)), c + V((-.26, 0, .02)), c + V((-.40, 0, -cauda * .9)), c + V((-.18, 0, -.16 - cauda * .4)), c + V((.10, 0, -.05))])
    d = [L[i] + V((0, 0, alt * h(i / 40) * .9)) for i in range(12, 31, 3)]; nad(d + [q + V((-.10, 0, dorso * (1.2 - abs(k - 3) * .22))) for k, q in list(enumerate(d))[::-1]]); q = L[27]; nad([q + V((.05, -larg * .95, -.05)), q + V((-.12, -larg * 1.5, .06)), q + V((-.34, -larg * 1.6, -.14)), q + V((-.10, -larg * 1.1, -.18))]); q = L[18]; nad([q + V((.08, -.02, -alt * .85)), q + V((-.12, -.02, -alt * 1.45)), q + V((-.16, -.02, -alt * .85))])
    q = L[35]; [bola(q + V((.02, s_ * larg * h(35 / 40) * .82, alt * .22)), .062, mat((.9, .85, .6), .1), (1, .5, 1)) for s_ in (-1, 1)]; bola(q + V((.03, -larg * h(35 / 40) * .82 - .025, alt * .22)), .036, mat(olho, .05, emi=(2. if max(olho) > .2 else 0)), (1, .5, 1))
    tubo([L[32] + V((.02 * math.sin(k), -larg * h(.8) * math.cos(k * .9 - .9) * 1.02, alt * h(.8) * math.sin(k * .9 - .9) * .9)) for k in [i * .22 for i in range(10)]], .014, mat(tuple(x * .3 for x in cor), .6), 6)
    if extra: extra(L, alt, larg, m, nd)
@ic
def peixe_lambari_f(): _peixe((.62, .66, .62), (.20, .26, .30), .82, .22, .13, .10, .30, .13)
@ic
def peixe_truta_f(): _peixe((.62, .42, .26), (.14, .10, .05), 1.0, .28, .16, .16, .34, .16, 16.)
@ic
def peixe_carpa_f(): _peixe((.95, .38, .05), (.9, .78, .62), 1.0, .42, .26, .2, .46, .24, 3.2)
@ic
def peixe_enguia_f():
    m = mat((.16, .24, .14), .12, .1, .3, 9, cor2=(.03, .05, .03)); P = [V((-.98 + i * .0268, .10 * math.sin(i * .12), .40 * math.sin(i * .118 + .5) * (1 - i * .003))) for i in range(74)]; tubo(P, [.20 * min(1, (i + 3) / 14) * (1 - max(0, i - 40) / 34 * .92) for i in range(74)], m, 18, 1.15)
    n = mat((.22, .34, .18), .4, 0, .4, 12, cor2=(.05, .08, .04)); tubo([p + V((0, 0, .15 - .0018 * i)) for i, p in enumerate(P[16:68])], [.06 * (1 - i / 56) + .01 for i in range(52)], n, 6, .3); [bola(P[1] + V((.02, s_ * .12, .07)), .04, mat((.95, .8, .1), .1, emi=1.)) for s_ in (-1, 1)]
@ic
def peixe_bagre_f():
    def bigode(L, alt, larg, m, nd): q = L[39]; [tubo(bez([q + V((-.02, s_ * .06, -.03)), q + V((.24, s_ * .22, .12 * k)), q + V((.10 + .1 * k, s_ * .34 - .1, -.5 - .1 * k))], 14), [.026 * (1 - i / 15) + .004 for i in range(14)], nd, 6) for s_ in (-1, 1) for k in (0, 1)]
    _peixe((.28, .24, .24), (.08, .06, .07), 1.0, .33, .30, .08, .30, .18, 5., .12, extra=bigode)
@ic
def peixe_espectro_f(): _peixe((.35, .95, .75), (.03, .22, .22), 1.0, .30, .16, .22, .52, .30, 4., .1, .9, (.6, 1, .8))
@ic
def peixe_gelo_f():
    def lascas(L, alt, larg, m, nd): g = mat((.62, .88, 1), .04, 0, .2, 4, trans=.5, emi=.3, cor2=(.2, .5, .8)); [cristal(L[i] + V((0, -.02, alt * .8)), .34 + .12 * (k % 2), .07, g, (0, -.5 + .1 * k, 0), 5) for k, i in enumerate((12, 17, 22, 27, 31))]
    _peixe((.55, .80, .95), (.12, .30, .52), 1.0, .32, .18, .16, .40, .10, 6., .08, .15, extra=lascas)
@ic
def peixe_leviata_f():
    def espinhos(L, alt, larg, m, nd):
        o = OSSO(); [cil(L[i] + V((0, 0, alt * .7)), L[i] + V((-.16, 0, alt * .7 + .36 - .03 * abs(k - 3))), .06, .003, o) for k, i in enumerate((9, 13, 17, 21, 25, 29, 33))]; q = L[40]; [cil(q + V((-.06 - .05 * k, s_ * .09, .03)), q + V((-.02 - .05 * k, s_ * .10, -.12)), .022, .002, o) for k in range(4) for s_ in (-1, 1)]
    _peixe((.45, .05, .04), (.05, .01, .015), 1.05, .40, .27, .2, .52, .06, 5., .2, .25, (1, .55, .05), espinhos)
@ic
def assado():                                                        # o corpo do peixe assado, com as marcas da grelha
    m = mat(NEUTRO, .42, 0, .5, 9); _peixe((.62, .62, .62), (.30, .30, .30), .92, .34, .24, .08, .34, .12, 9., .4); q = mat((.10, .10, .10), .8); [tubo(bez([(x - .10, -.20, -.22), (x, -.31, .02), (x + .10, -.18, .24)], 10), .024, q, 6) for x in (-.42, -.16, .10, .36)]
@ic
def assado_f():                                                      # tábua, folhas e limão
    m = MADEIRA(); caixa((0, .05, -.55), (2.0, 1.0, .12), m, .05); v = mat((.16, .40, .07), .5, 0, .3, 8)
    for x, g in ((-.85, .5), (.85, -.4), (.62, .9)): grade(lambda u, w_: V((x + (u - .5) * .62 * math.cos(g) , -.38 + (w_ - .5) * .26 * math.sin(3.14 * u), -.42 + .10 * math.sin(3.14 * u) + (u - .5) * .3 * math.sin(g))), 12, 6, v, .02)
    cil((-.62, -.55, -.42), (-.55, -.62, -.30), .17, .17, mat((.95, .85, .2), .35, 0, .2, 12))
def _saco(cor, terra, extra=None):
    m = mat(cor, .85, 0, .6, 26); P = [(-.95, .40), (-.80, .66), (-.35, .74), (.12, .62), (.36, .46), (.46, .54)]
    grade(lambda u, w_: (lambda i, t: V((math.cos(w_ * 6.2832) * (P[i][1] * (1 - t) + P[i + 1][1] * t) * (1 + .04 * math.sin(w_ * 25)), math.sin(w_ * 6.2832) * (P[i][1] * (1 - t) + P[i + 1][1] * t) * .8, P[i][0] * (1 - t) + P[i + 1][0] * t)))(min(4, int(u * 5)), u * 5 - min(4, int(u * 5))), 40, 48, m, .05)
    t = mat(terra, .95, 0, 1., 11); bola((0, 0, .36), .48, t, (1, .8, .55), rug=.35, fr=4.); [bola((R.uniform(-.8, .8), -.62 - R.random() * .2, -.92), .07 + R.random() * .07, t, rug=.4, sub=2) for _ in range(9)]; tubo([(math.cos(a) * .64, math.sin(a) * .52, .10 + .02 * math.sin(a * 3)) for a in [i * .21 for i in range(31)]], .035, mat((.7, .55, .3), .8, 0, .8, 16), 8)
    if extra: extra()
@ic
def adubo_f(): _saco((.50, .38, .22), (.13, .08, .045))
@ic
def adubo_forte_f():                                                 # terra escura com cinza quente e brotos
    def e(): b = mat((1, .32, .04), .4, emi=2.4); [bola((R.uniform(-.36, .36), -.30 + R.uniform(-.06, .1), .48 + R.uniform(0, .12)), .035 + R.random() * .03, b, sub=2) for _ in range(12)]; v = mat((.2, .6, .1), .4); [tubo(bez([(x, -.1, .5), (x + .02, -.1, .8), (x + d, -.15, .98)], 10), [.035 * (1 - i / 11) + .006 for i in range(10)], v, 6) for x, d in ((-.18, -.2), (.1, .16), (.2, .28))]
    _saco((.24, .15, .12), (.05, .03, .03), e)
@ic
def cura_planta_f():                                                 # frasco verde com ramo dentro e rolha
    v = mat((.25, .9, .35), .04, 0, 0, trans=.7, emi=.12); bola((0, 0, -.35), .62, v, (1, 1, .92)); cil((0, 0, .15), (0, 0, .62), .22, .2, v); cil((0, 0, .58), (0, 0, .82), .21, .25, mat((.5, .32, .16), .9, 0, .5, 14)); l = mat((.12, .5, .06), .4, emi=.25)
    tubo(bez([(-.1, -.3, -.8), (.05, -.45, -.4), (.0, -.35, .0)], 14), .03, l, 6); [bola((x, -.52, z), .13, l, (1, .3, .5), (0, g, 0)) for x, z, g in ((-.16, -.5, .6), (.18, -.38, -.6), (-.12, -.2, .5), (.12, -.08, -.5))]; tubo([(math.cos(a) * .25, math.sin(a) * .25, .5) for a in [i * .21 for i in range(31)]], .04, COURO(), 8)
@ic
def vara_f():                                                        # vara de bambu com linha, boia e anzol
    b = mat((.62, .45, .18), .4, 0, .3, 12); P = bez([(-.95, 0, -.95), (.1, 0, .4), (.85, 0, 1.0)], 30); tubo(P, [.075 * (1 - i / 36) for i in range(30)], b, 12); [bola(P[i], .085 * (1 - i / 36), mat((.4, .26, .1), .6), (1, 1, .7)) for i in range(3, 28, 5)]; tubo([V(p) + V((.01, -.01, 0)) for p in P[0:6]], .10, COURO((.3, .1, .05)), 10)
    a = ACO(); cil((-.42, -.16, -.34), (-.42, .02, -.34), .16, .16, a); tubo(bez([P[-1], (.98, -.1, .4), (.72, -.2, -.1)], 14), .013, mat((.9, .9, .9), .5), 5); bola((.72, -.2, -.2), .13, mat((.8, .05, .03), .2)); cil((.72, -.2, -.22), (.72, -.2, -.08), .1, .06, mat((.9, .9, .85), .3)); tubo([(.72, -.2, -.3), (.72, -.2, -.62)] , .012, mat((.9, .9, .9), .5), 5); tubo([(.72 + .1 - .1 * math.cos(t), -.2, -.64 - .13 * math.sin(t)) for t in [i * .2 for i in range(18)]], .025, a, 6)
for nome, f in I.items():
    if SO and nome not in SO or (not SO and os.path.exists(os.path.join(OUT, nome + '.png'))): continue
    R.seed(4)
    try: f()
    except Exception as e: print('Error', nome, repr(e))
    bpy.context.view_layer.update(); M = [o for o in sc.collection.objects if o.type == 'MESH']; dg = bpy.context.evaluated_depsgraph_get(); inv = co.matrix_world.inverted(); P = [inv @ (o.matrix_world @ V(c)) for o in M for c in o.evaluated_get(dg).bound_box]
    x0, x1, y0, y1 = min(p.x for p in P), max(p.x for p in P), min(p.y for p in P), max(p.y for p in P); cam.ortho_scale = max(x1 - x0, y1 - y0) * 1.04; cam.shift_x = (x0 + x1) / 2 / cam.ortho_scale; cam.shift_y = (y0 + y1) / 2 / cam.ortho_scale
    sc.render.filepath = os.path.join(OUT, nome + '.png'); bpy.ops.render.render(write_still=True)
    for o in M: bpy.data.objects.remove(o, do_unlink=True)
print('FEITO', len(I))
