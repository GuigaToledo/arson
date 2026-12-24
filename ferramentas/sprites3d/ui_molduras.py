import bpy, math, random, sys, os
from mathutils import Vector
OUT = sys.argv[sys.argv.index('--') + 1]
random.seed(5)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.cycles.use_denoising = True
sc.render.film_transparent = True; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.view_settings.exposure = .55
sc.render.image_settings.color_mode = 'RGBA'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (.25, .22, .2, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .6
def luz(e, rot, c):
    l = bpy.data.lights.new('l', 'SUN'); l.energy = e; l.color = c; l.angle = .25
    o = bpy.data.objects.new('l', l); o.rotation_euler = rot; sc.collection.objects.link(o)
luz(4.2, (math.radians(-38), math.radians(-32), 0), (1, .86, .66)); luz(1.2, (math.radians(50), math.radians(40), 0), (1, .35, .15))
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; co = bpy.data.objects.new('c', cam); co.location = (0, 0, 10); sc.collection.objects.link(co); sc.camera = co

def metal(nome, escuro, claro, rug=.42):
    m = bpy.data.materials.new(nome); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links
    p = next(x for x in n if x.type == 'BSDF_PRINCIPLED'); p.inputs['Metallic'].default_value = .85
    tc = n.new('ShaderNodeTexCoord'); no = n.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = 9; no.inputs['Detail'].default_value = 10
    l.new(tc.outputs['Object'], no.inputs['Vector'])
    geo = n.new('ShaderNodeNewGeometry'); mr = n.new('ShaderNodeMapRange'); mr.inputs[1].default_value = .46; mr.inputs[2].default_value = .56
    l.new(geo.outputs['Pointiness'], mr.inputs[0])
    so = n.new('ShaderNodeMath'); so.operation = 'MULTIPLY_ADD'; so.inputs[1].default_value = .75; l.new(mr.outputs[0], so.inputs[0])
    m2 = n.new('ShaderNodeMath'); m2.operation = 'MULTIPLY_ADD'; m2.inputs[1].default_value = .9; m2.inputs[2].default_value = -.35; l.new(no.outputs['Fac'], m2.inputs[0]); l.new(m2.outputs[0], so.inputs[2])
    r = n.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].color = (*escuro, 1); r.color_ramp.elements[1].color = (*claro, 1); r.color_ramp.elements[0].position = .12; r.color_ramp.elements[1].position = .85
    l.new(so.outputs[0], r.inputs[0]); l.new(r.outputs[0], p.inputs['Base Color'])
    rr = n.new('ShaderNodeMapRange'); rr.inputs[3].default_value = rug - .12; rr.inputs[4].default_value = rug + .25; l.new(no.outputs['Fac'], rr.inputs[0]); l.new(rr.outputs[0], p.inputs['Roughness'])
    b = n.new('ShaderNodeBump'); b.inputs['Strength'].default_value = .35; b.inputs['Distance'].default_value = .02; l.new(no.outputs['Fac'], b.inputs['Height']); l.new(b.outputs[0], p.inputs['Normal'])
    return m
bronze = metal('bronze', (.05, .022, .01), (.62, .33, .12)); ferro = metal('ferro', (.012, .011, .012), (.2, .17, .15), .5)
osso = metal('osso', (.10, .06, .03), (.72, .6, .42), .6); next(x for x in osso.node_tree.nodes if x.type == 'BSDF_PRINCIPLED').inputs['Metallic'].default_value = 0
def brasa(nome, cor, e):
    m = bpy.data.materials.new(nome); m.use_nodes = True; p = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED')
    p.inputs['Base Color'].default_value = (*cor, 1); p.inputs['Roughness'].default_value = .12; p.inputs['Emission Color'].default_value = (*cor, 1); p.inputs['Emission Strength'].default_value = e; return m
gema = brasa('gema', (.55, .012, .006), .25)
objs = []
def novo(o, m, bev=.0):
    o.data.materials.clear(); o.data.materials.append(m); objs.append(o)
    if bev:
        b = o.modifiers.new('b', 'BEVEL'); b.width = bev; b.segments = 3; b.limit_method = 'ANGLE'
    for p in o.data.polygons: p.use_smooth = True
    return o
def anel_ret(hx, hy, larg, alt, z, m, canto=0.0):
    """moldura retangular com perfil arredondado"""
    c = bpy.data.curves.new('m', 'CURVE'); c.dimensions = '3D'; s = c.splines.new('POLY')
    P = [(-hx, -hy + canto), (-hx, hy - canto), (-hx + canto, hy), (hx - canto, hy), (hx, hy - canto), (hx, -hy + canto), (hx - canto, -hy), (-hx + canto, -hy)] if canto else [(-hx, -hy), (-hx, hy), (hx, hy), (hx, -hy)]
    s.points.add(len(P) - 1)
    for q, a in zip(s.points, P): q.co = (*a, 0, 1)
    s.use_cyclic_u = True; c.bevel_depth = larg / 2; c.bevel_resolution = 6; c.fill_mode = 'FULL'
    o = bpy.data.objects.new('m', c); sc.collection.objects.link(o); o.scale = (1, 1, alt); o.location.z = z
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.convert(target='MESH'); o = bpy.context.object; o.select_set(False)
    return novo(o, m)
def tubo(pts, r0, r1, m, z=0, lados=10):
    c = bpy.data.curves.new('t', 'CURVE'); c.dimensions = '3D'; s = c.splines.new('NURBS'); s.points.add(len(pts) - 1); n = len(pts)
    for i, (q, a) in enumerate(zip(s.points, pts)):
        q.co = (a[0], a[1], (a[2] if len(a) > 2 else 0) + z, 1); q.radius = r0 + (r1 - r0) * i / (n - 1)
    s.use_endpoint_u = True; s.order_u = 3; s.resolution_u = 8; c.bevel_depth = 1; c.bevel_resolution = 4; c.use_fill_caps = True
    o = bpy.data.objects.new('t', c); sc.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.convert(target='MESH'); o = bpy.context.object; o.select_set(False)
    return novo(o, m)
def esfera(p, r, m, esc=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=p, segments=32, ring_count=18); o = bpy.context.object; o.scale = esc; return novo(o, m)
_cav = []
def caveira(x, y, r, ang=0.0):
    """a caveira esculpida do Ceifador, virada para a câmera"""
    import numpy as np
    if not _cav:
        arg = sys.argv; tmp = os.path.join(OUT, '_cav.npz'); sys.argv = ['x', '--', tmp]; exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'ceifador_caveira.py'), encoding='utf-8').read(), {'__name__': 'c'}); sys.argv = arg
        z = np.load(tmp); _cav.extend([z['v'].tolist(), z['f'].tolist()]); z.close(); os.remove(tmp)
    me = bpy.data.meshes.new('cav'); me.from_pydata(_cav[0], [], _cav[1]); o = bpy.data.objects.new('cav', me); sc.collection.objects.link(o)
    k = r / .11; o.scale = (k, k, k); o.rotation_euler = (math.radians(-90), 0, 0); o.location = (x, y, .55); novo(o, osso)
    bpy.context.view_layer.update(); o.matrix_world = __import__('mathutils').Matrix.Translation((x, y, .55)) @ __import__('mathutils').Matrix.Rotation(ang, 4, 'Z') @ __import__('mathutils').Matrix.Rotation(math.radians(-90), 4, 'X') @ __import__('mathutils').Matrix.Scale(k, 4)
    for s in (-1, 1):
        q = Vector((s * .034 * k, 0)); q.rotate(__import__('mathutils').Matrix.Rotation(ang, 2)); esfera((x + q.x, y + q.y, .55 + .062 * k), .012 * k, gema)
def limpa():
    for o in list(sc.collection.objects):
        if o.type == 'MESH': bpy.data.objects.remove(o, do_unlink=True)
    objs.clear()
def foto(nome, wx, wy, px, py):
    cam.ortho_scale = max(wx, wy); sc.render.resolution_x = px; sc.render.resolution_y = py; sc.render.filepath = os.path.join(OUT, nome + '.png'); bpy.ops.render.render(write_still=True)

# --- janela 512x512 (cantos de 128 px): 8 x 8 unidades, 64 px por unidade
def cantos(h, f):
    for sx in (-1, 1):
        for sy in (-1, 1): f(sx, sy)
def janela(rica):
    anel_ret(3.72, 3.72, .34, .8, 0, ferro); anel_ret(3.72, 3.72, .13, 1, .2, bronze); anel_ret(3.46, 3.46, .1, 1, .05, bronze)
    def canto(sx, sy):
        q = lambda x, y, z=0: (sx * (3.72 - x), sy * (3.72 - y), z)
        # chifres que saem do canto e correm pelas bordas
        for t in (0, 1):
            g = (lambda a, b, z=0: q(a, b, z)) if t == 0 else (lambda a, b, z=0: q(b, a, z))
            tubo([g(.1, .1, .1), g(.55, -.12, .22), g(1.05, .02, .24), g(1.4, .22, .16), g(1.72, .1, .1)], .2, .015, bronze)
            tubo([g(.2, .3, .1), g(.62, .42, .2), g(.95, .36, .2), g(1.02, .14, .15)], .1, .02, bronze)
            tubo([g(.05, .05, 0), g(-.12, .4, .1), g(-.16, .8, .1), g(-.02, 1.15, .05)], .1, .01, osso)
        if rica: caveira(sx * 3.5, sy * 3.5, .4, (-sx * .55) if sy > 0 else (sx * .55))
        else: esfera(q(.12, .12, .25), .26, bronze, (1, 1, .6)); esfera(q(.12, .12, .38), .15, gema, (1, 1, .7))
    cantos(0, canto)
janela(True); foto('janela', 8, 8, 512, 512); limpa()
# --- quadro simples 192x192 (cantos de 48)
anel_ret(1.36, 1.36, .16, .8, 0, ferro); anel_ret(1.36, 1.36, .06, 1, .1, bronze)
cantos(0, lambda sx, sy: (tubo([(sx * 1.36, sy * .8, .05), (sx * 1.4, sy * 1.25, .12), (sx * 1.25, sy * 1.4, .12), (sx * .8, sy * 1.36, .05)], .1, .1, bronze), esfera((sx * 1.33, sy * 1.33, .15), .12, bronze)))
foto('quadro', 3, 3, 192, 192); limpa()
# --- botões 256x64 (4 x 1): placa de metal com borda
def placa(cor_m, luz_m):
    bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; o.scale = (3.74, .78, .16); bpy.ops.object.transform_apply(scale=True); novo(o, cor_m, .07)
    anel_ret(1.86, .38, .1, .8, .1, bronze, .12)
    for s in (-1, 1):
        tubo([(s * 1.9, .3, .1), (s * 1.62, .1, .16), (s * 1.62, -.1, .16), (s * 1.9, -.3, .1)], .05, .05, bronze); esfera((s * 1.84, 0, .14), .11, luz_m, (1, 1.3, .7))
cinza = brasa('apag', (.05, .04, .04), 0)
for nome, base, claro, g in [('botao', (.012, .007, .005), (.075, .04, .022), brasa('g1', (.3, .05, .01), .15)), ('botao_luz', (.03, .014, .007), (.17, .08, .03), brasa('g2', (.9, .2, .02), .8)),
                             ('botao_ouro', (.03, .003, .002), (.16, .016, .006), brasa('g3', (.9, .25, .02), .7)), ('botao_ouro_luz', (.06, .006, .003), (.32, .04, .012), brasa('g4', (1, .4, .05), 1.2)), ('botao_off', (.02, .018, .017), (.06, .055, .05), cinza)]:
    placa(metal(nome, base, claro, .55), g); foto(nome, 4, 1, 256, 64); limpa()
# --- divisor 512x32
tubo([(-3.9, 0, 0), (-2, .0, .02), (-.5, 0, .05)], .008, .045, bronze); tubo([(3.9, 0, 0), (2, 0, .02), (.5, 0, .05)], .008, .045, bronze); esfera((0, 0, .1), .15, gema, (1.5, 1, .7))
for s in (-1, 1): tubo([(s * .15, 0, .05), (s * .35, .2, .1), (s * .6, .12, .1), (s * .75, 0, .05)], .05, .01, bronze); tubo([(s * .15, 0, .05), (s * .35, -.2, .1), (s * .6, -.12, .1), (s * .75, 0, .05)], .05, .01, bronze)
foto('divisor', 8, .5, 512, 32); limpa()
# --- moldura do retrato 256x320 (4 x 5): arco com caveira no alto e chifres
import mathutils
arco = [(-1.55, -2.0), (-1.55, 1.0)] + [(1.55 * math.cos(math.pi - math.pi * i / 16), 1.0 + 1.05 * math.sin(math.pi * i / 16)) for i in range(1, 16)] + [(1.55, 1.0), (1.55, -2.0)]
def fech(pts, r, m, z):
    c = bpy.data.curves.new('a', 'CURVE'); c.dimensions = '3D'; s = c.splines.new('POLY'); s.points.add(len(pts) - 1)
    for q, a in zip(s.points, pts): q.co = (*a, z, 1)
    s.use_cyclic_u = True; c.bevel_depth = r; c.bevel_resolution = 6; o = bpy.data.objects.new('a', c); sc.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.convert(target='MESH'); o = bpy.context.object; o.select_set(False); novo(o, m)
fech(arco, .19, ferro, 0); fech(arco, .08, bronze, .18); fech([(x * .9, y * .9 - .02) for x, y in arco], .04, bronze, .05)
caveira(0, 1.96, .4)
for s in (-1, 1):
    tubo([(s * .3, 2.0, .2), (s * .8, 2.25, .3), (s * 1.3, 2.1, .3), (s * 1.6, 2.42, .2)], .17, .01, osso)
    tubo([(s * 1.55, -1.2, .1), (s * 1.75, -1.6, .2), (s * 1.6, -2.1, .2), (s * 1.0, -2.15, .15), (s * .5, -1.98, .1)], .14, .02, bronze); esfera((s * 1.55, -2.0, .2), .17, gema, (1, 1, .7))
foto('retrato', 4, 5, 256, 320); limpa()
