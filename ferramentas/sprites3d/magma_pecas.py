# Peças 3D das misturas de Fogo: vulcão e rocha em brasa. Uso:
#   blender -b --factory-startup --python magma_pecas.py -- <pasta_de_saida>
# Saída: vulcao_cor.png / vulcao_lava.png e pedra_cor.png / pedra_lava.png (fundo transparente)
import bpy, bmesh, math, sys, random
from mathutils import Vector, noise

SAIDA = sys.argv[sys.argv.index("--") + 1]
random.seed(7)

def liso(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

def fbm(p, oit=5):
    v, a = 0.0, 0.5
    for _ in range(oit):
        v += a * noise.noise(p); p = p * 2.03; a *= 0.52
    return v

# bocas de lava: (ângulo, largura, até onde desce: 0 = pé)
RIOS = [(-1.75, 0.15, 0.00), (-1.05, 0.10, 0.22), (-2.45, 0.09, 0.30), (-0.25, 0.11, 0.08), (2.9, 0.10, 0.15), (1.3, 0.10, 0.2)]

def vulcao():
    NA, NH, NC = 420, 210, 40
    H, R0, RT = 1.55, 1.45, 0.36
    verts, lava = [], []
    for j in range(NH + NC + 1):
        for i in range(NA):
            th = 2 * math.pi * i / NA
            d = Vector((math.cos(th), math.sin(th), 0))
            if j <= NH:
                s = j / NH                                   # 0 pé, 1 borda da cratera
                r = RT + (R0 - RT) * (1 - s) ** 1.65
                z = H * s
            else:
                k = (j - NH) / NC                            # descida para dentro da cratera
                s = 1.0
                r = RT * (1 - 0.86 * k)
                z = H - 0.34 * liso(0, 0.55, k)
            p = d * r + Vector((0, 0, z))
            # cristas verticais e rocha quebrada
            torce = fbm(p * 1.3 + Vector((3, 1, 7))) * 1.1
            crista = 1 - abs(noise.noise(Vector((math.cos(th + torce * 0.35) * 4.2, math.sin(th + torce * 0.35) * 4.2, z * 0.8))))
            dr = (crista ** 3 - 0.45) * 0.20 * (1 - 0.55 * s) + fbm(p * 3.1) * 0.17 + fbm(p * 9.0) * 0.055
            cel = noise.voronoi(p * 4.6)[0]
            dr += (min(cel[1] - cel[0], 0.35) - 0.17) * 0.16
            L = 0.0
            for n, (ang, larg, fim) in enumerate(RIOS):
                meandro = fbm(Vector((s * 5.0, n * 4.7, 0.3))) * 0.55 * (1 - s * 0.6)
                dif = (th - ang - meandro + math.pi) % (2 * math.pi) - math.pi
                meia = larg * (0.55 + 0.75 * (1 - s)) * (0.85 + 0.5 * noise.noise(Vector((s * 14, n, 0))))
                dist = abs(dif) * r / max(meia * 1.05, 1e-4)
                v = liso(1.0, 0.55, dist) * liso(fim, fim + 0.12, s)
                if s < fim + 0.16 and fim > 0:
                    v *= liso(1.25, 0.5, dist + (fim + 0.16 - s) * 3)
                dr -= liso(1.9, 0.3, dist) * 0.05 * liso(fim, fim + 0.1, s)
                L = max(L, v)
            if j > NH:
                k = (j - NH) / NC
                L = max(L, liso(0.28, 0.5, k))
                dr *= 1 - liso(0.2, 0.6, k)
            elif s > 0.965:
                L = max(L, liso(0.965, 1.0, s) * 0.8)
            pf = d * max(0.02, r + dr) + Vector((0, 0, z + fbm(p * 2.2 + Vector((9, 9, 9))) * 0.09 * (1 if j <= NH else 0.3)))
            if j == 0:
                pf.z = 0
            verts.append(pf); lava.append(L)
    faces = []
    for j in range(NH + NC):
        for i in range(NA):
            a = j * NA + i; b = j * NA + (i + 1) % NA
            faces.append((a, b, b + NA, a + NA))
    faces.append(tuple((NH + NC) * NA + i for i in range(NA)))
    return verts, faces, lava

def pedregulhos(verts, faces, lava, n=70):
    for _ in range(n):
        th = random.uniform(0, 2 * math.pi); r = random.uniform(1.3, 1.68); t = random.uniform(0.045, 0.15) * (1.5 - (r - 1.3) * 1.6)
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=t)
        base = len(verts); o = Vector((math.cos(th) * r, math.sin(th) * r, t * 0.35))
        mapa = {}
        for k, v in enumerate(bm.verts):
            mapa[v] = base + k
            q = v.co * (1 + noise.noise(v.co * 14 + o * 5) * 0.55)
            q.z *= random.uniform(0.7, 1.2)
            verts.append(o + q); lava.append(0.0)
        for f in bm.faces:
            faces.append(tuple(mapa[v] for v in f.verts))
        bm.free()

def rocha():
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=7, radius=1.0)
    bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
    verts, lava = [], []
    for v in bm.verts:
        d = v.co.normalized()
        cel = noise.voronoi(d * 2.1 + Vector((fbm(d * 3) * 0.35,) * 3))[0]
        borda = cel[1] - cel[0]
        r = 1.0 + fbm(d * 1.4) * 0.55 + fbm(d * 5.0) * 0.12 + min(borda, 0.45) * 0.34 - 0.08
        r -= liso(0.10, 0.0, borda) * 0.07
        verts.append(d * r)
        lava.append(liso(0.13, 0.025, borda) * liso(-0.35, 0.15, fbm(d * 2.6 + Vector((5, 0, 0)))))
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    return verts, faces, lava

def material_rocha():
    m = bpy.data.materials.new("rocha"); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tc = nt.nodes.new("ShaderNodeNewGeometry")
    nz = nt.nodes.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 5.0; nz.inputs["Detail"].default_value = 9.0
    nt.links.new(tc.outputs["Position"], nz.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB"); e = ramp.color_ramp.elements
    e[0].position = 0.36; e[0].color = (0.012, 0.005, 0.006, 1); e[1].position = 0.68; e[1].color = (0.20, 0.095, 0.070, 1)
    nt.links.new(nz.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.85
    bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.75; bump.inputs["Distance"].default_value = 0.12
    n2 = nt.nodes.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 17.0; n2.inputs["Detail"].default_value = 6.0
    nt.links.new(tc.outputs["Position"], n2.inputs["Vector"])
    nt.links.new(n2.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    # brilho da lava na rocha vizinha
    at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "lava"
    b.inputs["Emission Color"].default_value = (1.0, 0.16, 0.0, 1)
    mul = nt.nodes.new("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = 2.2
    nt.links.new(at.outputs["Fac"], mul.inputs[0]); nt.links.new(mul.outputs[0], b.inputs["Emission Strength"])
    return m

def material_mascara():
    m = bpy.data.materials.new("mascara"); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "lava"
    em = nt.nodes.new("ShaderNodeEmission"); out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(at.outputs["Color"], em.inputs["Color"]); nt.links.new(em.outputs[0], out.inputs["Surface"])
    return m

def sol(nome, cor, forca, dire):
    l = bpy.data.lights.new(nome, "SUN"); l.energy = forca; l.color = cor; l.angle = 0.2
    o = bpy.data.objects.new(nome, l); bpy.context.collection.objects.link(o)
    o.rotation_euler = Vector(dire).to_track_quat("Z", "Y").to_euler()

def render(nome, malha, centro, largura, px, chapado, pontos):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    verts, faces, lava = malha
    me = bpy.data.meshes.new(nome); me.from_pydata([tuple(v) for v in verts], [], faces); me.update()
    at = me.attributes.new("lava", "FLOAT_COLOR", "POINT")
    for i, v in enumerate(lava):
        at.data[i].color = (v, v, v, 1)
    for p in me.polygons:
        p.use_smooth = not chapado
    ob = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(ob)
    sc = bpy.context.scene
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = largura
    co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    el = math.radians(30)
    dire = Vector((0, -math.cos(el), math.sin(el)))
    co.location = Vector(centro) + dire * 10
    co.rotation_euler = dire.to_track_quat("Z", "Y").to_euler()
    sc.render.resolution_x = sc.render.resolution_y = px
    sc.render.film_transparent = True
    sc.render.engine = "CYCLES"; sc.cycles.samples = 48; sc.cycles.use_denoising = True
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.16, 0.06, 0.09, 1); bg.inputs["Strength"].default_value = 0.8
    sol("chave", (1.0, 0.72, 0.55), 3.2, (-0.75, -0.35, 0.55))
    sol("contra", (1.0, 0.28, 0.05), 3.5, (0.8, 0.45, 0.3))
    for pos, forca in pontos:
        l = bpy.data.lights.new("p", "POINT"); l.energy = forca; l.color = (1.0, 0.3, 0.02); l.shadow_soft_size = 0.2
        o = bpy.data.objects.new("p", l); o.location = pos; sc.collection.objects.link(o)
    me.materials.clear(); me.materials.append(material_rocha())
    sc.render.filepath = SAIDA + "/" + nome + "_cor.png"
    bpy.ops.render.render(write_still=True)
    me.materials.clear(); me.materials.append(material_mascara())
    sc.cycles.samples = 16; sc.cycles.use_denoising = False
    sc.render.filepath = SAIDA + "/" + nome + "_lava.png"
    bpy.ops.render.render(write_still=True)

v, f, l = vulcao(); pedregulhos(v, f, l)
render("vulcao", (v, f, l), (0, 0, 0.72), 4.0, 768, True, [((0, 0, 2.0), 45), ((0, -2.0, 0.15), 14), ((1.9, -0.6, 0.15), 10)])
render("pedra", rocha(), (0, 0, 0), 3.0, 256, True, [])
