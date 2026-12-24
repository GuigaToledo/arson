# Lança de Osso (Necromancer): dois ossos longos trançados, vértebras no pescoço e ponta farpada.
# 16 direções no chão (0 = direita da tela, sentido anti-horário) x 6 quadros girando no eixo, câmera 2:1 do jogo, e 6 lascas.
# uso: blender -b --factory-startup --python lanca_osso.py -- <pasta de saída>     depois: python lanca_osso.py <pasta> <folha.webp>
import sys, os
L, DIRS, GIROS = 160, 16, 6
try:
    import bpy
except ImportError:
    from PIL import Image
    s = Image.new("RGBA", (L * GIROS, L * (DIRS + 1)))
    for d in range(DIRS + 1):
        for g in range(GIROS): s.paste(Image.open(os.path.join(sys.argv[1], "l%02d_%d.png" % (d, g))).convert("RGBA"), (g * L, d * L))
    s.save(sys.argv[2], quality=90); print(s.size); sys.exit()
AQUI = os.path.dirname(os.path.abspath(__file__))
fonte = open(os.path.join(AQUI, "maos_osso.py"), encoding="utf-8").read()
exec(fonte[:fonte.index("random.seed(4)")])                       # material de osso e a função osso()
random.seed(11)
eixo = vazio("eixo"); eixo.rotation_mode = "XYZ"; rolo = vazio("rolo", eixo)      # a lança cresce em +Y local

def trancado(nome, fase, r0, y0, y1, volta, raio):
    """osso longo em hélice, com pontas alargadas"""
    bm = bmesh.new(); A, S = 90, 16; an = []
    for i in range(A + 1):
        t = i / A; a = fase + volta * t * 6.28319; k = raio * (1 - .55 * t)
        r = r0 * (.62 + .55 * math.exp(-(t / .07) ** 2) + .22 * math.exp(-((1 - t) / .06) ** 2)) * math.sqrt(min(1, t / .02 + .1)) * (1 - .25 * t)
        c = V((math.cos(a) * k, y0 + (y1 - y0) * t, math.sin(a) * k))
        an.append([bm.verts.new(c + V((math.cos(b) * r, 0, math.sin(b) * r)) * (1 + .22 * noise.noise(V((math.cos(b) * 2, t * 14 + fase, math.sin(b) * 2))))) for b in (6.28319 * j / S for j in range(S))])
    for i in range(A):
        for j in range(S): bm.faces.new((an[i][j], an[i][(j + 1) % S], an[i + 1][(j + 1) % S], an[i + 1][j]))
    bm.faces.new(an[0][::-1]); bm.faces.new(an[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new(nome, me); me.materials.append(MAT); sc.collection.objects.link(o); o.parent = rolo; return o

for f in (0, 2.094, 4.189): trancado("haste", f, .034, -.62, .30, 1.15, .036)
for i in range(4):                                                 # vértebras com espinhos
    y = .20 + i * .058
    for j in range(5):
        a = j * 1.2566 + i * .5
        e = osso("vertebra", .115 - .012 * i, .021, rolo, garra=True); e.location = (math.cos(a) * .018, y, math.sin(a) * .018)
        e.rotation_mode = "QUATERNION"; e.rotation_quaternion = V((math.cos(a), -.75, math.sin(a))).to_track_quat("Y", "Z")
def lamina():
    """ponta: lâmina de osso facetada, larga na base e com gume lascado"""
    bm = bmesh.new(); A, S = 46, 12; an = []
    for i in range(A + 1):
        t = i / A; w = .098 * (min(1, t / .20 + .30)) * (1 - t) ** .72 + .001; w *= 1 + .16 * noise.noise(V((t * 17, 3, 0))); h = .040 * (1 - t) ** .8 + .001
        an.append([bm.verts.new((math.copysign(abs(math.cos(b)) ** 1.0, math.cos(b)) * w, .40 + .44 * t, math.copysign(abs(math.sin(b)) ** 1.7, math.sin(b)) * h)) for b in (6.28319 * j / S for j in range(S))])
    for i in range(A):
        for j in range(S): bm.faces.new((an[i][j], an[i][(j + 1) % S], an[i + 1][(j + 1) % S], an[i + 1][j]))
    bm.faces.new(an[0][::-1]); bm.faces.new(an[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("ponta"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("ponta", me); me.materials.append(MAT); sc.collection.objects.link(o); o.parent = rolo
lamina(); rolo.scale = (1.4, 1, 1.4)                             # mais grossa: precisa ser lida no zoom mais longe
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = 1.90
el = math.radians(30); cam.location = V((0, -8 * math.cos(el), 8 * math.sin(el))); cam.rotation_euler = (math.radians(60), 0, 0)
corte = fonte.index("def luz("); exec(fonte[corte:fonte.index("for lado in LADOS:")].replace("(0, 0, .4)", "(0, 0, 0)").replace('("OPTIX", "CUDA", "HIP", "ONEAPI")', "()"))     # processador: 102 quadros pequenos
for o in [o for o in bpy.data.objects if o.type == "LIGHT"]: o.location.z -= .4
sc.render.resolution_x = sc.render.resolution_y = L; sc.cycles.samples = 28; sc.render.threads_mode = 'FIXED'; sc.render.threads = max(2, os.cpu_count() // 2)
def tira(nome): sc.render.filepath = os.path.join(SAIDA, nome); bpy.ops.render.render(write_still=True)
for d in range(DIRS):
    eixo.rotation_euler = (0, 0, math.radians(d * 360 / DIRS - 90))
    for g in range(GIROS): rolo.rotation_euler = (0, math.radians(g * 60 / GIROS * 2), 0); tira("l%02d_%d.png" % (d, g))
for o in list(rolo.children): o.hide_render = True
for g in range(6):                                                 # lascas para o impacto
    e = osso("lasca", .34 + .16 * random.random(), .050, None, garra=True); e.rotation_euler = (random.random() * 1.2, random.random() * 6, .5 + random.random() * .6); bpy.context.view_layer.update()
    c = sum((e.matrix_world @ V(b) for b in e.bound_box), V()) / 8; e.location = -c; tira("l16_%d.png" % g); e.hide_render = True
print("FEITO")
