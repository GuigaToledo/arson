# Monstros a partir de modelos grátis CC0 já animados (Quaternius e KayKit, ver CREDITOS abaixo):
# importa o modelo, recolore, acrescenta adereços, renderiza 8 direções com a mesma câmera
# isométrica dos personagens (2.5D) e monta as folhas em webp + sprites.json.
# uso: blender -b --factory-startup --python monstros_cc0.py -- <pasta_modelos> <godot/assets/monstros> <pasta_temp> [conjuntos] [--previa]
# CREDITOS (licença CC0): Quaternius (quaternius.com, via poly.pizza) e KayKit de Kay Lousberg
# (github.com/KayKit-Game-Assets). A pasta de modelos fica fora do repositório.
import bpy, bmesh, sys, os, math, json, time
import numpy as np
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
PREVIA = "--previa" in args
args = [a for a in args if a != "--previa"]
MODELOS, DESTINO, TEMP = [os.path.abspath(a) for a in args[:3]]
SO = args[3].split(",") if len(args) > 3 else None

DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
PXM = 70.0            # pixels por metro no quadro
ANIMS = {"idle": 4, "walk": 8, "cast": 6, "damage": 2, "death": 5}
LACO = ("idle", "walk")

K = "kay/KayKit-Character-Pack-%s-1.0/addons/kaykit_character_pack_%s/"
KA = K % ("Adventures", "adventures") + "Characters/gltf/"
KS = K % ("Skeletons", "skeletons") + "Characters/gltf/"
KSA = K % ("Skeletons", "skeletons") + "Assets/gltf/"


def humano(cast="1H_Melee_Attack_Chop", walk="Walking_A", idle="Idle"):
    return {"idle": idle, "walk": walk, "cast": cast, "damage": "Hit_A", "death": "Death_A"}


VOA = {"idle": "Flying_Idle", "walk": "Flying_Idle", "cast": "Headbutt", "damage": "HitReact", "death": "Death"}
BICHO = {"idle": "Idle", "walk": "Walk", "cast": "Attack", "damage": "Idle_HitReact_Left", "death": "Death"}
BIPE = {"idle": "Idle", "walk": "Walk", "cast": "Punch", "damage": "HitReact", "death": "Death"}
BOLHA = {"idle": "Idle", "walk": "Walk", "cast": "Bite_Front", "damage": "HitRecieve", "death": "Death"}

# alt = altura em metros na escala 1 (a escala do monstro no jogo multiplica); larg = limite de largura
SETS = {
    "slime": {"glb": "Slime_195565b4.glb", "alt": 0.85, "anims": {"idle": "Slime_Idle", "walk": "Slime_Walk", "cast": "Slime_Attack", "damage": None, "death": "Slime_Death"},
              "cores": {"Body": "#dcdcdc", "Eyes": "#101010"}, "liso": {"Body": 0.18}},
    "slime_rei": {"glb": "Slime_195565b4.glb", "alt": 0.95, "anims": {"idle": "Slime_Idle", "walk": "Slime_Walk", "cast": "Slime_Attack", "damage": None, "death": "Slime_Death"},
                  "cores": {"Body": "#74d84e", "Eyes": "#101010"}, "liso": {"Body": 0.18}, "aderecos": ["coroa"]},
    "slime_magma": {"glb": "Green_Spiky_Blob_cd25a048.glb", "alt": 0.95, "anims": BOLHA,
                    "cores": {"Green_Main": "#7a2008"}, "lava": {"Green_Main": 5.0}},
    "orc": {"glb": "Orc_52a479b3.glb", "alt": 1.75, "anims": BIPE,
            "cores": {"Orc_Main": "#86a84a", "Orc_Secondary": "#a8b870", "Belt": "#4a2c18", "Orc_Hair": "#241c14"}},
    "rei_goblin": {"glb": "Orc_52a479b3.glb", "alt": 1.75, "anims": BIPE, "aderecos": ["coroa"],
                   "cores": {"Orc_Main": "#8fae48", "Orc_Secondary": "#b8c474", "Belt": "#8a1818", "Orc_Hair": "#241c14"}},
    "tribal": {"glb": "Tribal_1b4759ca.glb", "alt": 1.75, "voa": 0.15, "anims": VOA},
    "zumbi": {"glb": "Zombie_c4002f69.glb", "alt": 1.75, "anims": {"idle": "Idle", "walk": "Walk", "cast": "Idle_Attack", "damage": "HitReact", "death": "Death"}},
    "esqueleto": {"glb": KS + "Skeleton_Minion.glb", "alt": 1.75, "anims": humano(walk="Walking_D_Skeletons"), "armas": [("Skeleton_Blade", "r")]},
    "esqueleto_arqueiro": {"glb": KS + "Skeleton_Rogue.glb", "alt": 1.75, "anims": humano("2H_Ranged_Shoot"), "armas": [("Skeleton_Crossbow", "r")]},
    "esqueleto_guerreiro": {"glb": KS + "Skeleton_Warrior.glb", "alt": 1.85, "anims": humano(), "armas": [("Skeleton_Axe", "r"), ("Skeleton_Shield_Large_A", "l")]},
    "lich": {"glb": KS + "Skeleton_Mage.glb", "alt": 1.9, "anims": humano("Spellcast_Shoot"), "armas": [("Skeleton_Staff", "r")],
             "tex": {"sat": 0.25, "mult": (0.55, 0.85, 0.5)}},
    "bandido": {"glb": KA + "Rogue_Hooded.glb", "alt": 1.75, "anims": humano(), "esconde": ["Knife_Offhand", "Crossbow", "Throwable"],
                "tex": {"mult": (0.72, 0.66, 0.6)}},
    "bandido_novato": {"glb": KA + "Rogue.glb", "alt": 1.7, "anims": humano(), "esconde": ["Knife_Offhand", "Crossbow", "Throwable", "Cape"]},
    "capitao": {"glb": "Pirate_Captain_c814c745.glb", "alt": 1.8, "anims": {"idle": "Idle", "walk": "Walk", "cast": "Sword", "damage": "HitReact", "death": "Death"}},
    "cultista": {"glb": KA + "Mage.glb", "alt": 1.75, "anims": humano("Spellcast_Shoot"), "esconde": ["Spellbook", "1H_Wand"],
                 "tex": {"sat": 0.15, "mult": (0.85, 0.16, 0.1)}},
    "mago_negro": {"glb": KA + "Mage.glb", "alt": 1.8, "anims": humano("Spellcast_Shoot"), "esconde": ["Spellbook", "1H_Wand"],
                   "tex": {"sat": 0.15, "mult": (0.42, 0.22, 0.72)}},
    "druida": {"glb": KA + "Mage.glb", "alt": 1.8, "anims": humano("Spellcast_Raise"), "esconde": ["Spellbook", "1H_Wand", "Mage_Hat"],
               "tex": {"sat": 0.2, "mult": (0.3, 0.55, 0.2)}, "aderecos": ["galhada"]},
    "cavaleiro": {"glb": KA + "Knight.glb", "alt": 1.85, "anims": humano(), "esconde": ["Offhand", "2H_Sword", "Badge", "Rectangle", "Round_Shield"]},
    "minotauro": {"glb": KA + "Barbarian.glb", "alt": 1.9, "anims": humano("2H_Melee_Attack_Chop"), "esconde": ["Offhand", "1H_Axe", "Mug", "Hat", "Shield"],
                  "tex": {"sat": 0.35, "mult": (0.5, 0.27, 0.16)}, "aderecos": ["chifres"]},
    "yeti": {"glb": "Yeti_40a831b3.glb", "alt": 1.85, "anims": BIPE,
             "cores": {"Yeti_Main": "#d8d8d4", "Yeti_Secondary": "#9a948c"}},
    "ciclope": {"glb": "Yeti_40a831b3.glb", "alt": 1.9, "anims": BIPE, "aderecos": ["olho_unico"],
                "cores": {"Yeti_Main": "#b89674", "Yeti_Secondary": "#c8aa88", "Eye_White": "#b89674", "Eye_Black": "#b89674"}},
    "golem": {"glb": "Giant_260aff73.glb", "alt": 1.9, "anims": {"idle": "Idle", "walk": "Walk", "cast": "Attack", "damage": "HitRecieve", "death": "Death"},
              "tex": {"sat": 0.08, "mult": (0.78, 0.76, 0.74), "pedra": True}},
    "golem_lava": {"glb": "Giant_260aff73.glb", "alt": 1.9, "anims": {"idle": "Idle", "walk": "Walk", "cast": "Attack", "damage": "HitRecieve", "death": "Death"},
                   "tex": {"sat": 0.1, "mult": (0.22, 0.13, 0.1), "pedra": True}, "lava": {"": 2.2}},
    "demonio": {"glb": "Blue_Demon_6fbb8914.glb", "alt": 1.75, "anims": BIPE, "cores": {"BlueDemon_Main": "#a01a12", "BlueDemon_Secondary": "#e8902a"}, "aderecos": ["chifres"]},
    "gargula": {"glb": "Demon_c2e39eb4.glb", "alt": 1.2, "voa": 0.45, "anims": VOA,
                "cores": {"Demon_Main": "#8a8a84", "Black": "#45443f"}, "pedra": ["Demon_Main"]},
    "fantasma": {"glb": "Ghost_810f60a2.glb", "alt": 1.4, "voa": 0.3, "anims": VOA, "cores": {"Ghost_Main": "#a8d8ee"}, "espectro": ["Ghost_Main"]},
    "morcego": {"glb": "Bat_4ae13ae9.glb", "alt": 0.8, "larg": 1.5, "voa": 0.7,
                "anims": {"idle": "Bat_Flying", "walk": "Bat_Flying", "cast": "Bat_Attack", "damage": "Bat_Hit", "death": "Bat_Death"},
                "cores": {"Main": "#8c7884", "Belly": "#b8a0a8", "Eyes": "#ff3020"}, "brilho": {"Eyes": 3.0}},
    "lobo": {"glb": "Wolf_f1d12388.glb", "alt": 1.05, "anims": BICHO, "cores": {"Main": "#b4b0a8", "Main_Light": "#dedad2"}},
    "lobo_chifre": {"glb": "Wolf_f1d12388.glb", "alt": 1.05, "anims": BICHO, "aderecos": ["chifre_testa"],
                    "cores": {"Main": "#dcd8c4", "Main_Light": "#f4f0e0", "Eyes": "#4ad8ff"}, "brilho": {"Eyes": 4.0}},
    "cao_infernal": {"glb": "Wolf_f1d12388.glb", "alt": 1.1, "anims": BICHO, "aderecos": ["chifres"],
                     "cores": {"Main": "#33150c", "Main_Light": "#5a2410", "Eyes": "#ffcf40"}, "brilho": {"Eyes": 6.0}, "lava": {"Main_Light": 4.0}},
    "urso": {"glb": "Wolf_f1d12388.glb", "alt": 1.15, "anims": BICHO, "forma": (1.55, 0.9, 1.0), "sem_ossos": ["Tail3", "Tail1"],
             "cores": {"Main": "#6e482c", "Main_Light": "#9a7450", "Eyes": "#140a04"}},
    "felino": {"glb": "Fox_e18e86df.glb", "alt": 0.95, "anims": BICHO,
               "cores": {"Main": "#d8962c", "Main_Light": "#f0d49c", "Grey": "#3a2810", "Eyes": "#c8ff40"}, "manchas": ["Main"]},
    "rato": {"glb": "Rat_64cb7150.glb", "alt": 0.55, "larg": 1.2,
             "anims": {"idle": "Rat_Idle", "walk": "Rat_Walk", "cast": "Rat_Attack", "damage": None, "death": "Rat_Death"},
             "cores": {"Grey": "#8a7664", "Pink": "#d89a90"}},
    "aranha": {"glb": "Spider_4259fbdb.glb", "alt": 0.8, "larg": 1.6,
               "anims": {"idle": "Spider_Idle", "walk": "Spider_Walk", "cast": "Spider_Attack", "damage": None, "death": "Spider_Death"},
               "cores": {"Material": "#8a7c74", "Material.001": "#ff3a20"}, "brilho": {"Material.001": 3.0}},
    "cobra": {"glb": "Snake_0f3a551e.glb", "alt": 0.95, "anims": {"idle": "Snake_Idle", "walk": "Snake_Walk", "cast": "Snake_Attack", "damage": None, "death": None},
              "cores": {"DarkGreen": "#4c7c34", "LightGreen": "#c4c488"}},
    "lagarta": {"lagarta": True, "alt": 0.6, "anims": {}},
    "boneco": {"boneco": True, "alt": 1.75, "anims": {}},
}


def lin(h):
    """cor #rrggbb (sRGB) em linear"""
    v = [int(h[i:i + 2], 16) / 255.0 for i in (1, 3, 5)]
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in v] + [1.0]


def no(nt, tipo):
    return nt.nodes.new(tipo)


def bsdf_de(m):
    if not m.use_nodes:
        m.use_nodes = True
    return next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)


def material(nome, cor, rug=0.6, brilho=0.0, metal=0.0):
    m = bpy.data.materials.new(nome)
    b = bsdf_de(m)
    b.inputs["Base Color"].default_value = lin(cor)
    b.inputs["Roughness"].default_value = rug
    b.inputs["Metallic"].default_value = metal
    if brilho:
        b.inputs["Emission Color"].default_value = lin(cor)
        b.inputs["Emission Strength"].default_value = brilho
    return m


def casa(nome, chaves):
    """chave do dicionário que combina com o nome do material (exata antes de parcial)"""
    base = nome.split(".0")[0] if nome not in chaves else nome
    if nome in chaves:
        return nome
    if base in chaves:
        return base
    return "" if "" in chaves else None


def mistura(nt, a, fator_ou_cor, modo="MULTIPLY"):
    mx = no(nt, "ShaderNodeMix")
    mx.data_type = "RGBA"
    mx.blend_type = modo
    mx.inputs[0].default_value = 1.0
    nt.links.new(a, mx.inputs[6])
    if isinstance(fator_ou_cor, (tuple, list)):
        mx.inputs[7].default_value = tuple(fator_ou_cor)
    else:
        nt.links.new(fator_ou_cor, mx.inputs[7])
    return mx.outputs[2]


def rampa(nt, entrada, p0, c0, p1, c1):
    r = no(nt, "ShaderNodeValToRGB")
    e = r.color_ramp.elements
    e[0].position, e[0].color = p0, (c0, c0, c0, 1)
    e[1].position, e[1].color = p1, (c1, c1, c1, 1)
    nt.links.new(entrada, r.inputs[0])
    return r.outputs[0]


def entrada_cor(m):
    """saída que alimenta a cor base (cria um nó RGB se a cor for fixa)"""
    nt = m.node_tree
    b = bsdf_de(m)
    p = b.inputs["Base Color"]
    if p.is_linked:
        return p.links[0].from_socket
    rgb = no(nt, "ShaderNodeRGB")
    rgb.outputs[0].default_value = p.default_value[:]
    return rgb.outputs[0]


def textura_ruido(nt, tipo, escala):
    tc = no(nt, "ShaderNodeTexCoord")
    mp = no(nt, "ShaderNodeMapping")
    # coordenadas geradas (0 a 1 no modelo): não dependem da unidade com que o arquivo veio
    nt.links.new(tc.outputs["Generated"], mp.inputs["Vector"])
    t = no(nt, tipo)
    t.inputs["Scale"].default_value = escala
    nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
    return t


def pintar(spec, meshes, tam):
    mats = {}
    for o in meshes:
        for s in o.material_slots:
            if s.material:
                mats[s.material.name] = s.material
    escala = 1.0
    for nome, m in mats.items():
        b = bsdf_de(m)
        if b is None:
            continue
        nt = m.node_tree
        b.inputs["Roughness"].default_value = 0.65
        c = casa(nome, spec.get("cores", {}))
        if c is not None:
            for l in list(b.inputs["Base Color"].links):
                nt.links.remove(l)
            b.inputs["Base Color"].default_value = lin(spec["cores"][c])
        tex = spec.get("tex")
        if tex and nome != "Glow":
            saida = entrada_cor(m)
            if "sat" in tex:
                hs = no(nt, "ShaderNodeHueSaturation")
                hs.inputs["Saturation"].default_value = tex["sat"]
                nt.links.new(saida, hs.inputs["Color"])
                saida = hs.outputs["Color"]
            if "mult" in tex:
                saida = mistura(nt, saida, tuple(tex["mult"]) + (1,))
            if tex.get("pedra"):
                n = textura_ruido(nt, "ShaderNodeTexNoise", 9.0 * escala)
                saida = mistura(nt, saida, rampa(nt, n.outputs["Fac"], 0.35, 0.45, 0.68, 1.35))
            nt.links.new(saida, b.inputs["Base Color"])
        if casa(nome, {k: 0 for k in spec.get("pedra", [])}) is not None:
            n = textura_ruido(nt, "ShaderNodeTexNoise", 9.0 * escala)
            nt.links.new(mistura(nt, entrada_cor(m), rampa(nt, n.outputs["Fac"], 0.35, 0.45, 0.68, 1.35)), b.inputs["Base Color"])
        if casa(nome, {k: 0 for k in spec.get("manchas", [])}) is not None:
            v = textura_ruido(nt, "ShaderNodeTexVoronoi", 11.0 * escala)
            nt.links.new(mistura(nt, entrada_cor(m), rampa(nt, v.outputs["Distance"], 0.28, 0.12, 0.4, 1.0)), b.inputs["Base Color"])
        c = casa(nome, spec.get("liso", {}))
        if c is not None:
            b.inputs["Roughness"].default_value = spec["liso"][c]
        c = casa(nome, spec.get("brilho", {}))
        if c is not None:
            b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value[:]
            b.inputs["Emission Strength"].default_value = spec["brilho"][c]
        c = casa(nome, spec.get("lava", {}))
        if c is not None:
            # rachaduras incandescentes
            v = textura_ruido(nt, "ShaderNodeTexVoronoi", 6.0 * escala)
            v.feature = "DISTANCE_TO_EDGE"
            f = rampa(nt, v.outputs["Distance"], 0.008, 1.0, 0.045, 0.0)
            forca = no(nt, "ShaderNodeMath")
            forca.operation = "MULTIPLY"
            forca.inputs[1].default_value = spec["lava"][c]
            nt.links.new(f, forca.inputs[0])
            nt.links.new(forca.outputs[0], b.inputs["Emission Strength"])
            b.inputs["Emission Color"].default_value = lin("#ff6a14")
        if casa(nome, {k: 0 for k in spec.get("espectro", [])}) is not None:
            b.inputs["Alpha"].default_value = 0.72
            b.inputs["Emission Color"].default_value = lin("#4a88b8")
            b.inputs["Emission Strength"].default_value = 0.55


# ---------------------------------------------------------------- geometria
def pontos(meshes, grupo=None):
    """vértices no mundo (opcionalmente só os presos a um osso)"""
    dg = bpy.context.evaluated_depsgraph_get()
    out = []
    for o in meshes:
        e = o.evaluated_get(dg)
        me = e.to_mesh()
        co = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        if grupo is not None:
            if o.parent_type == "BONE":
                if o.parent_bone.lower() != grupo.lower():
                    e.to_mesh_clear()
                    continue
            else:
                gi = next((g.index for g in o.vertex_groups if g.name.lower() == grupo.lower()), None)
                if gi is None or len(o.data.vertices) != len(co):
                    e.to_mesh_clear()
                    continue
                ids = [v.index for v in o.data.vertices if any(g.group == gi and g.weight > 0.5 for g in v.groups)]
                co = co[ids]
        M = np.array(e.matrix_world)
        if len(co):
            out.append(co @ M[:3, :3].T + M[:3, 3])
        e.to_mesh_clear()
    return np.concatenate(out) if out else np.zeros((0, 3))


def objeto(nome, bm, mat):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def cone(nome, base, ponta, raio, mat, seg=8):
    base, ponta = Vector(base), Vector(ponta)
    d = ponta - base
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=raio, radius2=raio * 0.08, depth=d.length)
    o = objeto(nome, bm, mat)
    o.matrix_world = Matrix.Translation(base + d / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def esfera(nome, c, r, mat, achata=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r)
    for f in bm.faces:
        f.smooth = True
    o = objeto(nome, bm, mat)
    o.matrix_world = Matrix.Translation(Vector(c)) @ Matrix.Diagonal(Vector(achata)).to_4x4()
    return o


def prender(objs, arm, osso):
    bpy.context.view_layer.update()
    for o in objs:
        M = o.matrix_world.copy()
        o.parent = arm
        o.parent_type = "BONE"
        o.parent_bone = osso
        bpy.context.view_layer.update()
        o.matrix_world = M


def adereco(tipo, arm, meshes):
    osso = next(b.name for b in arm.data.bones if b.name.lower() == "head")
    p = pontos(meshes, osso)
    if not len(p):
        p = pontos(meshes)
    lo, hi = p.min(0), p.max(0)
    c = (lo + hi) / 2
    w, d, h = hi - lo
    r = max(w, d) * 0.5
    novos = []
    if tipo == "coroa":
        ouro = material("coroa", "#ffc828", 0.25, 0.25, 0.9)
        rr = min(w, d) * 0.3
        z = hi[2] - h * 0.07
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=False, segments=16, radius1=rr, radius2=rr * 1.1, depth=rr * 0.55)
        aro = objeto("aro", bm, ouro)
        aro.location = (c[0], c[1], z + rr * 0.27)
        novos.append(aro)
        for i in range(6):
            a = i / 6 * 2 * math.pi
            x, y = c[0] + math.cos(a) * rr * 1.05, c[1] + math.sin(a) * rr * 1.05
            novos.append(cone("ponta", (x, y, z + rr * 0.45), (x * 1.0, y, z + rr * 1.15), rr * 0.24, ouro, 6))
        novos.append(esfera("joia", (c[0], c[1] - rr * 1.1, z + rr * 0.3), rr * 0.17, material("joia", "#e01828", 0.2, 1.0)))
    elif tipo in ("chifres", "galhada"):
        osso_cor = material("chifre", "#e4d8b8" if tipo == "chifres" else "#5a3c20", 0.5)
        z = lo[2] + h * 0.72
        for s in (-1, 1):
            a = (c[0] + s * w * 0.28, c[1], z)
            b = (c[0] + s * w * 0.62, c[1] - d * 0.05, z + h * 0.16)
            t = (c[0] + s * w * 0.68, c[1] - d * 0.2, z + h * 0.55)
            novos.append(cone("ch1", a, b, r * 0.18, osso_cor))
            novos.append(cone("ch2", b, t, r * 0.12, osso_cor))
            if tipo == "galhada":
                novos.append(cone("ch3", b, (c[0] + s * w * 1.0, c[1], z + h * 0.34), r * 0.09, osso_cor))
    elif tipo == "chifre_testa":
        m = material("chifre", "#ffe14a", 0.3, 2.0)
        base = (c[0], lo[1] + d * 0.35, hi[2] - h * 0.18)
        novos.append(cone("chifre", base, (c[0], lo[1] - d * 0.05, hi[2] + h * 0.35), r * 0.22, m))
    elif tipo == "olho_unico":
        zf = lo[2] + h * 0.56
        faixa = p[(np.abs(p[:, 0] - c[0]) < w * 0.18) & (np.abs(p[:, 2] - zf) < h * 0.1)]
        yf = faixa[:, 1].min() if len(faixa) else lo[1]
        re = w * 0.17
        novos.append(esfera("branco", (c[0], yf + re * 0.25, zf), re, material("branco", "#f4ecd8", 0.25), (1, 0.7, 1)))
        novos.append(esfera("iris", (c[0], yf - re * 0.42, zf), re * 0.5, material("iris", "#ff8a1a", 0.2, 1.2), (1, 0.45, 1)))
        novos.append(esfera("pupila", (c[0], yf - re * 0.62, zf), re * 0.24, material("pupila", "#080402", 0.1), (1, 0.4, 1)))
    prender(novos, arm, osso)
    return novos


def importar(arq):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELOS, arq))
    return [o for o in bpy.data.objects if o not in antes]


def dar_armas(spec, arm):
    ref_objs = importar(KA + "Knight.glb")
    refs = {}
    for o in ref_objs:
        if o.name.startswith("1H_Sword") and "Offhand" not in o.name:
            refs["r"] = (o.matrix_parent_inverse.copy(), o.matrix_basis.copy())
        if o.name.startswith("Badge_Shield"):
            refs["l"] = (o.matrix_parent_inverse.copy(), o.matrix_basis.copy())
    for o in ref_objs:
        bpy.data.objects.remove(o)
    novos = []
    for nome, lado in spec["armas"]:
        for o in importar(KSA + nome + ".gltf"):
            if o.type != "MESH":
                continue
            o.parent = arm
            o.parent_type = "BONE"
            o.parent_bone = "handslot." + lado
            o.matrix_parent_inverse, o.matrix_basis = refs[lado]
            novos.append(o)
    return novos


# ---------------------------------------------------------------- lagarta (modelo próprio, sem esqueleto)
def criar_lagarta():
    corpo = material("lagarta", "#8fb83c", 0.45)
    barriga = material("barriga", "#d8d870", 0.5)
    preto = material("preto", "#180c04", 0.2)
    segs = []
    for i in range(7):
        r = 0.27 - 0.022 * abs(i - 1.5) if i < 5 else 0.2 - 0.04 * (i - 4)
        grupo = [esfera("seg%d" % i, (0, 0, 0), r, corpo, (1.0, 0.95, 0.95))]
        if i == 0:
            for s in (-1, 1):
                grupo.append(esfera("olho", (s * r * 0.45, -r * 0.82, r * 0.25), r * 0.2, preto))
                grupo.append(cone("antena", (s * r * 0.35, -r * 0.2, r * 0.8), (s * r * 0.8, -r * 0.8, r * 1.75), r * 0.12, barriga))
                grupo.append(cone("presa", (s * r * 0.4, -r * 0.85, -r * 0.3), (s * r * 0.1, -r * 1.35, -r * 0.55), r * 0.16, preto))
        else:
            for s in (-1, 1):
                grupo.append(esfera("pe", (s * r * 0.75, 0, -r * 0.75), r * 0.3, barriga))
            grupo.append(cone("espinho", (0, 0, r * 0.75), (0, r * 0.3, r * 1.35), r * 0.2, barriga))
        pai = bpy.data.objects.new("g%d" % i, None)
        bpy.context.scene.collection.objects.link(pai)
        bpy.context.view_layer.update()
        for o in grupo:
            o.parent = pai
        segs.append((pai, r))

    def posar(anim, u):
        a = u * 2 * math.pi
        q = u * u * (3 - 2 * u)
        y = -0.75
        for i, (g, r) in enumerate(segs):
            z, x, dy, rz = r, 0.0, 0.0, 0.0
            if anim == "idle":
                z += 0.015 * math.sin(a - i * 0.7)
                x = 0.03 * math.sin(a - i * 0.9)
            elif anim == "walk":
                z += 0.11 * max(0.0, math.sin(a - i * 1.05))
                x = 0.05 * math.sin(a - i * 0.8)
            elif anim == "cast":
                s = math.sin(u * math.pi)
                alto = max(0.0, 1.0 - i / 3.0)
                z += 0.5 * s * alto
                dy = -0.35 * math.sin(max(0.0, u - 0.4) / 0.6 * math.pi) * alto
            elif anim == "damage":
                z += 0.06 * (1 - u) * (i % 2)
                dy = 0.12 * (1.0 - u * 0.5) * max(0.0, 1.0 - i / 4.0)
            else:
                x = 0.35 * q * math.sin(i * 1.2)
                z = r * (1.0 - 0.35 * q)
                rz = 1.3 * q * (1 if i % 2 else -1)
            g.location = (x, y + dy, z)
            g.rotation_euler = (0, rz, 0)
            y += r * 1.25
    posar("idle", 0.0)
    return [o for o in bpy.context.scene.objects if o.type == "MESH"], posar


# ---------------------------------------------------------------- boneco de treino (modelo próprio, sem esqueleto)
def cilindro(nome, base, topo, raio, mat, seg=12):
    base, topo = Vector(base), Vector(topo)
    d = topo - base
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=raio, radius2=raio, depth=d.length)
    o = objeto(nome, bm, mat)
    o.matrix_world = Matrix.Translation(base + d / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def criar_boneco():
    """Poste de madeira com base em cruz, saco de palha amarrado com corda, braços numa travessa,
    cabeça de saco com olhos costurados em X e um alvo pintado no peito."""
    madeira = material("madeira", "#6b4a2b", 0.75)
    madeira_e = material("madeira_escura", "#4a3220", 0.8)
    saco = material("saco", "#c7a35c", 0.9)
    palha = material("palha", "#e0c36a", 0.85)
    corda = material("corda", "#7a5a32", 0.9)
    linha = material("linha", "#2a1a10", 0.8)
    verm = material("alvo_verm", "#b02a20", 0.7)
    branco = material("alvo_branco", "#e8dcc0", 0.8)
    fixos = []
    # base em cruz (não balança)
    for ang in (0.0, math.pi / 2):
        c, s = math.cos(ang) * 0.42, math.sin(ang) * 0.42
        fixos.append(cilindro("pe_base", (-c, -s, 0.06), (c, s, 0.06), 0.06, madeira_e, 8))
    fixos.append(cilindro("toco", (0, 0, 0.0), (0, 0, 0.22), 0.11, madeira_e))
    corpo = []
    corpo.append(cilindro("poste", (0, 0, 0.15), (0, 0, 1.42), 0.06, madeira))
    corpo.append(esfera("tronco", (0, 0, 0.98), 0.3, saco, (1.0, 0.78, 1.35)))
    for z in (0.7, 1.26):
        corpo.append(cilindro("corda", (0, 0, z - 0.025), (0, 0, z + 0.025), 0.255 if z < 1 else 0.22, corda, 16))
    corpo.append(cilindro("travessa", (-0.6, 0, 1.18), (0.6, 0, 1.18), 0.045, madeira))
    for s in (-1, 1):
        corpo.append(esfera("braco", (s * 0.42, 0, 1.18), 0.11, saco, (1.7, 0.85, 0.85)))
        for k in range(9):
            ang = k * 2.4
            corpo.append(cone("palha_mao", (s * 0.56, 0, 1.18), (s * (0.74 + 0.04 * math.sin(k * 1.7)), 0.07 * math.cos(ang), 1.16 + 0.07 * math.sin(ang)), 0.018, palha, 5))
    corpo.append(esfera("cabeca", (0, 0, 1.56), 0.19, saco, (1.0, 0.95, 1.05)))
    corpo.append(cilindro("pescoco", (0, 0, 1.36), (0, 0, 1.42), 0.12, corda, 16))
    for k in range(11):
        ang = k * 2.4
        corpo.append(cone("tufo", (0.03 * math.cos(ang), 0.03 * math.sin(ang), 1.7), (0.11 * math.cos(ang), 0.11 * math.sin(ang), 1.8 + 0.04 * math.sin(k * 1.3)), 0.016, palha, 5))
    # olhos costurados em X e boca, na frente (-Y)
    for sx in (-1, 1):
        for d in (-1, 1):
            corpo.append(cilindro("x", (sx * 0.075 - 0.035, -0.178, 1.6 - d * 0.035), (sx * 0.075 + 0.035, -0.178, 1.6 + d * 0.035), 0.009, linha, 6))
    corpo.append(cilindro("boca", (-0.06, -0.182, 1.5), (0.06, -0.182, 1.5), 0.008, linha, 6))
    # alvo no peito
    for i, (r, m) in enumerate([(0.17, verm), (0.12, branco), (0.07, verm), (0.03, branco)]):
        y = -0.236 - 0.004 * i
        corpo.append(cilindro("alvo", (0, y, 1.0), (0, y - 0.004, 1.0), r, m, 24))
    giro = bpy.data.objects.new("giro", None)
    bpy.context.scene.collection.objects.link(giro)
    bpy.context.view_layer.update()
    for o in corpo:
        o.parent = giro

    def posar(anim, u):
        a = u * 2 * math.pi
        rx, ry = 0.0, 0.0
        if anim in ("idle", "walk"):
            rx = 0.025 * math.sin(a)
            ry = 0.015 * math.sin(a * 2)
        elif anim == "cast":
            # leva a pancada e volta balançando
            rx = 0.22 * math.sin(u * math.pi * 2.5) * (1.0 - u)
        elif anim == "damage":
            rx = 0.18 * (1.0 - u * 0.6)
        else:
            q = u * u * (3 - 2 * u)
            rx = 1.35 * q
            ry = 0.25 * q
        giro.location = (0, 0, 0.15)
        giro.rotation_euler = (rx, ry, 0)
    # o giro fica na base do poste: os filhos estão em coordenadas absolutas, então desloca o corpo
    for o in corpo:
        o.matrix_world = Matrix.Translation(Vector((0, 0, -0.15))) @ o.matrix_world
    posar("idle", 0.0)
    return [o for o in bpy.context.scene.objects if o.type == "MESH"], posar


# ---------------------------------------------------------------- cena
def montar_cena(tam_px):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for tipo in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = tipo
        except TypeError:
            continue
        prefs.get_devices()
        for dv in prefs.devices:
            dv.use = dv.type != "CPU"
        sc.cycles.device = "GPU"
        break
    sc.cycles.samples = 24
    sc.cycles.use_denoising = True
    try:
        sc.cycles.denoiser = "OPTIX"
    except TypeError:
        pass
    sc.render.use_persistent_data = True
    sc.render.film_transparent = True
    sc.render.resolution_x = tam_px
    sc.render.resolution_y = tam_px
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    vt = [i.identifier for i in bpy.types.ColorManagedViewSettings.bl_rna.properties["view_transform"].enum_items]
    try:
        sc.view_settings.view_transform = "Filmic" if "Filmic" in vt else "AgX"
    except TypeError:
        sc.view_settings.view_transform = "AgX"
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = tam_px / PXM
    cam = bpy.data.objects.new("cam", cd)
    sc.collection.objects.link(cam)
    el = math.radians(30)
    D = 14.0
    cam.location = (0, -D * math.cos(el), D * math.sin(el) + 1.25)
    cam.rotation_euler = (math.radians(90) - el, 0, 0)
    sc.camera = cam

    def lamp(name, energy, color, rot, size):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        ld.color = color
        ld.angle = math.radians(size)
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(lo)
    lamp("principal", 4.5, (1.0, 0.86, 0.68), (50, 0, -55), 6)
    lamp("contraluz", 3.5, (0.55, 0.65, 1.0), (60, 0, 150), 4)
    lamp("preench", 0.9, (0.75, 0.68, 0.62), (70, 0, 40), 30)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.35, 0.36, 0.4, 1)
    bg.inputs[1].default_value = 0.45
    sc.world = world
    return cam


def achar_acao(acoes, nome):
    exatas = [a for a in acoes if nome in a.name.split("|")]
    if not exatas:
        # nomes longos aparecem cortados e com o prefixo repetido
        exatas = [a for a in acoes if any(p == nome for p in a.name.replace(".", "|").split("|"))]
    return exatas[0] if exatas else None


def fazer(nome, spec):
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    arm = None
    posar_proc = None
    acoes = {}
    if spec.get("lagarta"):
        meshes, posar_proc = criar_lagarta()
    elif spec.get("boneco"):
        meshes, posar_proc = criar_boneco()
    else:
        objs = importar(spec["glb"])
        for o in list(objs):
            if o.type == "MESH" and (o.name.startswith("Icosphere") or any(e in o.name for e in spec.get("esconde", []))):
                objs.remove(o)
                bpy.data.objects.remove(o)
        arm = next(o for o in objs if o.type == "ARMATURE")
        meshes = [o for o in objs if o.type == "MESH"]
        for a, n in spec["anims"].items():
            if n:
                acoes[a] = achar_acao(list(bpy.data.actions), n)
                if acoes[a] is None:
                    raise RuntimeError("%s: sem a animação %s em %s" % (nome, n, [x.name for x in bpy.data.actions]))

    base_pose = {}
    if arm:
        # vários arquivos deixam braços sem chave no "parado" (sairiam em pose T): a pose de partida
        # é o primeiro quadro da queda, que é a pessoa em pé relaxada
        parte = acoes.get("death")
        ad = arm.animation_data or arm.animation_data_create()
        ad.action = None
        for pb in arm.pose.bones:
            pb.matrix_basis = Matrix()
        if parte:
            ad.action = parte
            if len(parte.slots):
                ad.action_slot = parte.slots[0]
            sc.frame_set(int(parte.frame_range[0]))
            bpy.context.view_layer.update()
        base_pose = {pb.name: pb.matrix_basis.copy() for pb in arm.pose.bones}

    def pose(anim, u):
        if posar_proc:
            posar_proc(anim, u)
            return
        a = acoes.get(anim) or acoes["idle"]
        ad = arm.animation_data or arm.animation_data_create()
        # canais que a animação não mexe voltam à pose com que o arquivo veio (não à pose T)
        ad.action = None
        for pb in arm.pose.bones:
            pb.matrix_basis = base_pose[pb.name]
        ad.action = a
        if hasattr(ad, "action_slot") and len(a.slots):
            ad.action_slot = a.slots[0]
        ini, fim = a.frame_range
        if anim not in acoes:
            u = 0.0
        f = ini + (fim - ini) * u
        # sair do quadro e voltar: repetir o mesmo quadro não reavalia a animação (ficaria na pose de repouso)
        sc.frame_set(int(f) + 7)
        sc.frame_set(int(f), subframe=f - int(f))
        for o in spec.get("sem_ossos", []):
            if o in arm.pose.bones:
                arm.pose.bones[o].scale = (0.15, 0.15, 0.15)
        bpy.context.view_layer.update()

    pose("idle", 0.0)
    p = pontos(meshes)
    dim = p.max(0) - p.min(0)
    pintar(spec, meshes, float(max(dim)))
    if arm and spec.get("armas"):
        meshes += dar_armas(spec, arm)
        pose("idle", 0.0)
    for ad_ in spec.get("aderecos", []):
        meshes += adereco(ad_, arm, meshes)
    # normaliza: altura pedida, pés no chão (ou voando), centro na origem
    pose("idle", 0.0)
    p = pontos(meshes)
    lo, hi = p.min(0), p.max(0)
    forma = spec.get("forma", (1.0, 1.0, 1.0))
    k = spec["alt"] / (hi[2] - lo[2])
    if "larg" in spec:
        k = min(k, spec["larg"] / max((hi - lo)[0], (hi - lo)[1]))
    piv = bpy.data.objects.new("pivo", None)
    norm = bpy.data.objects.new("norm", None)
    queda = bpy.data.objects.new("queda", None)
    for e in (piv, queda, norm):
        sc.collection.objects.link(e)
    queda.parent = piv
    norm.parent = queda
    for o in list(sc.objects):
        if o.parent is None and o not in (piv, norm, queda) and o.type not in ("CAMERA", "LIGHT"):
            o.parent = norm
    # o centro do corpo sem as pontas (caudas e armas) vira o eixo de rotação
    cx, cy = (lo[0] + hi[0]) / 2, float(np.percentile(p[:, 1], 50))
    cy = (cy + (lo[1] + hi[1]) / 2) / 2
    norm.scale = (k * forma[0], k * forma[1], k * forma[2])
    norm.location = (-cx * k * forma[0], -cy * k * forma[1], -lo[2] * k * forma[2] + spec.get("voa", 0.0))
    bpy.context.view_layer.update()

    def quadro_de(anim, kk, n):
        u = kk / n if anim in LACO else kk / max(1, n - 1)
        queda.rotation_euler = (0, 0, 0)
        queda.location = (0, 0, 0)
        if anim in ("damage", "death") and not posar_proc and acoes.get(anim) is None:
            if anim == "damage":
                pose("cast", 0.0)
                v = [1.0, 0.45][kk]
                queda.rotation_euler = (-0.22 * v, 0, 0)
                queda.location = (0, 0.12 * v, 0)
            else:
                pose("idle", 0.0)
                q = u * u * (3 - 2 * u)
                queda.rotation_euler = (0, 1.45 * q, 0)
                queda.location = (-0.1 * q, 0, 0.1 * q)
        else:
            # a queda para um pouco antes do fim (algumas animações somem no último quadro)
            pose(anim, u * 0.96 if anim == "death" else u)

    # tamanho do quadro: o bastante para a largura e a queda
    ext = float(max((hi - lo)[0] * forma[0], (hi - lo)[1] * forma[1], (hi - lo)[2])) * k
    S = int(min(640, max(320, (ext * 1.9 + 1.6) * PXM)) // 8 * 8)
    cam = montar_cena(S)
    from bpy_extras.object_utils import world_to_camera_view
    bpy.context.view_layer.update()
    pe = world_to_camera_view(sc, cam, Vector((0, 0, 0)))
    pe = [round(pe.x * S, 1), round((1 - pe.y) * S, 1)]
    tmp = os.path.join(TEMP, nome)
    os.makedirs(tmp, exist_ok=True)
    anims = {"idle": 1} if PREVIA else ANIMS
    dirs = ["SE", "SW"] if PREVIA else DIRS
    quadros = {}
    for anim, n in anims.items():
        for kk in range(n):
            quadro_de(anim, kk, n)
            for d in dirs:
                a = DIRS.index(d) * math.pi / 4.0
                gx, gy = math.cos(a), math.sin(a) * 2.0
                piv.rotation_euler = (0, 0, math.atan2(-gy, gx) + math.pi / 2.0)
                arq = os.path.join(tmp, "%s_%s_%02d.png" % (anim, d, kk))
                sc.render.filepath = arq
                bpy.ops.render.render(write_still=True)
                quadros[(anim, d, kk)] = arq
    if PREVIA:
        print("PREVIA", nome, "S=%d escala=%.3f" % (S, k), flush=True)
        return
    dst = os.path.join(DESTINO, nome)
    os.makedirs(dst, exist_ok=True)
    escala = round(0.47 * (256 / 2.6) / PXM, 3)
    larg = float(max((hi - lo)[0] * forma[0], min((hi - lo)[1] * forma[1], (hi - lo)[0] * forma[0] * 1.8))) * k
    sombra = round(min(52.0, max(11.0, larg * 0.36 * 46.0)), 1)
    saida = {"tamanho": S, "pe_quadro": pe, "anims": {}, "escala": escala, "sombra": [sombra, round(sombra * 0.42, 1)]}
    for anim, n in anims.items():
        fr = {}
        x0, y0, x1, y1 = S, S, 0, 0
        for d in DIRS:
            for kk in range(n):
                im = bpy.data.images.load(quadros[(anim, d, kk)])
                px = np.empty(S * S * 4, dtype=np.float32)
                im.pixels.foreach_get(px)
                px = px.reshape(S, S, 4)[::-1]
                bpy.data.images.remove(im)
                fr[(d, kk)] = px
                ys, xs = np.nonzero(px[:, :, 3] > 0.03)
                if len(xs):
                    x0, x1 = min(x0, xs.min()), max(x1, xs.max())
                    y0, y1 = min(y0, ys.min()), max(y1, ys.max())
                    if xs.min() == 0 or ys.min() == 0 or xs.max() == S - 1 or ys.max() == S - 1:
                        print("CORTADO", nome, anim, d, kk, flush=True)
        x0, y0 = max(0, x0 - 2), max(0, y0 - 2)
        x1, y1 = min(S - 1, x1 + 2), min(S - 1, y1 + 2)
        fw, fh = int(x1 - x0 + 1), int(y1 - y0 + 1)
        atlas = np.zeros((fh * 8, fw * n, 4), dtype=np.float32)
        for di, d in enumerate(DIRS):
            for kk in range(n):
                atlas[di * fh:(di + 1) * fh, kk * fw:(kk + 1) * fw] = fr[(d, kk)][y0:y1 + 1, x0:x1 + 1]
        h, w = atlas.shape[:2]
        im = bpy.data.images.new(anim, w, h, alpha=True)
        im.pixels.foreach_set(atlas[::-1].ravel())
        im.file_format = "WEBP"
        im.save(filepath=os.path.join(dst, anim + ".webp"), quality=90)
        bpy.data.images.remove(im)
        saida["anims"][anim] = {"n": n, "quadro": [fw, fh], "pe": [round(pe[0] - int(x0), 1), round(pe[1] - int(y0), 1)]}
    json.dump(saida, open(os.path.join(dst, "sprites.json"), "w"))
    print("FEITO", nome, "%.0fs" % (time.time() - t0), flush=True)


falhas = []
for nome, spec in SETS.items():
    if SO and nome not in SO:
        continue
    try:
        fazer(nome, spec)
    except Exception as e:
        import traceback
        traceback.print_exc()
        falhas.append(nome)
        print("FALHA", nome, e, flush=True)
print("FIM falhas:", falhas, flush=True)
