# Ícones das 12 peças de um conjunto numa foto só (4 x 3), cada uma girada para o melhor lado e enquadrada. Chamado por conjunto_classe.py.
import bpy, math, os, json
import numpy as np
from mathutils import Vector as V, Matrix
ORDEM = ["cabeca", "peito", "ombros", "maos", "pernas", "pes", "capa", "arma", "secundaria", "anel", "amuleto", "mochila"]
GIRO = {"cabeca": 28, "peito": 22, "ombros": 14, "pernas": 22, "pes": 38, "capa": 205, "arma": 62, "secundaria": 24, "anel": 0, "amuleto": 0, "mochila": 205}


def fazer(OUT, PECAS, CLASSE, N, spec, sc, cam, SOIS, SO, L=256):
    NL = -(-len(ORDEM) // 4)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE"); arm.data.pose_position = "REST"; bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); novos = {}
    for k in ORDEM:
        l = []
        for o in PECAS.get(k, []):
            if o.type != "MESH": continue
            me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg); me.transform(o.evaluated_get(dg).matrix_world); l.append(me)
        novos[k] = l
    for o in list(bpy.data.objects):
        if o.type == "MESH": o.hide_render = True
    el = math.radians(16); D = V((1, 0, 0)); A = V((0, math.sin(el), math.cos(el))); F = V((0, math.cos(el), -math.sin(el))); cd = cam.data; cd.ortho_scale = float(max(4, NL)); sc.render.resolution_x = 4 * L; sc.render.resolution_y = NL * L; cam.location = -F * 40; cam.rotation_euler = (math.pi / 2 - el, 0, 0)
    for i, k in enumerate(ORDEM):
        if not novos[k]: continue
        T = [Matrix.Rotation(math.radians(GIRO.get(k, 205 if k.startswith("mochila") else 20)), 4, "Z")]; corta = None
        if k == "maos": corta = 0; T = [Matrix.Rotation(math.radians(200), 4, "Z") @ Matrix.Rotation(math.radians(-76), 4, "Y") @ Matrix.Translation((-.68, -.05, -1.45)), Matrix.Translation((.16, .14, .02)) @ Matrix.Rotation(math.radians(150), 4, "Z") @ Matrix.Rotation(math.radians(-104), 4, "Y") @ Matrix.Diagonal((1, -1, 1, 1)) @ Matrix.Translation((-.68, -.05, -1.45))]
        if k == "arma": T = [Matrix.Rotation(math.radians(38), 4, F) @ T[0]]
        if k == "secundaria" and CLASSE != "arcanista": T = [T[0] @ Matrix(((0, 0, 1, 0), (-1, 0, 0, 0), (0, -1, 0, 0), (0, 0, 0, 1))).inverted()]
        if k == "secundaria" and CLASSE == "arcanista": T = [Matrix.Rotation(math.radians(-24), 4, "X") @ Matrix.Rotation(math.radians(18), 4, "Z")]
        if k == "ombros": corta = 0; T = [T[0] @ Matrix.Translation((-.05, 0, 0)), T[0] @ Matrix.Translation((.05, 0, 0))]
        baixo = None
        if k == "arma": a = np.concatenate([np.array([v.co.z for v in me.vertices]) for me in novos[k]]); baixo = float(a.min() + (a.max() - a.min()) * .40) if a.max() - a.min() > 1.2 else None
        os_ = []; pts = []
        for iM, M in enumerate(T):
            for me in novos[k]:
                q = me.copy()
                if corta is not None or baixo is not None:
                    import bmesh; bm = bmesh.new(); bm.from_mesh(q); sai = -1 if k == "ombros" and iM else 1
                    if baixo is not None: bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, baixo), plane_no=(0, 0, -1), clear_outer=True)
                    else: bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x * sai < 0], context="VERTS")
                    bm.to_mesh(q); bm.free()
                    if not q.vertices: continue
                q.transform(M); q.materials.update() if hasattr(q.materials, "update") else None; o = bpy.data.objects.new("ico", q); sc.collection.objects.link(o); os_.append(o); a = np.zeros(len(q.vertices) * 3); q.vertices.foreach_get("co", a); pts.append(a.reshape(-1, 3))
        P = np.concatenate(pts); x = P @ np.array(D); y = P @ np.array(A); z = P @ np.array(F); s = .93 / max(x.max() - x.min(), y.max() - y.min()); c = D * float(x.max() + x.min()) / 2 + A * float(y.max() + y.min()) / 2 + F * float(z.max() + z.min()) / 2
        lugar = D * (i % 4 - 1.5) + A * ((NL - 1) / 2 - i // 4) + F * (i * 3.0)
        for o in os_: o.matrix_world = Matrix.Translation(lugar) @ Matrix.Scale(s, 4) @ Matrix.Translation(-c)
    for o, r in zip(SOIS, ((48, 0, -38), (62, 0, 150), (60, 0, 60))): o.rotation_euler = [math.radians(a) for a in r]
    SOIS[2].data.energy = 1.4; sc.world.node_tree.nodes["Background"].inputs[1].default_value = .32; os.makedirs(OUT, exist_ok=True); sc.render.filepath = os.path.join(OUT, "icones.png"); bpy.ops.render.render(write_still=True); json.dump(ORDEM, open(os.path.join(OUT, "icones.json"), "w"))
