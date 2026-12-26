# Armadura de Magma (Arcanista) e Armadura de Ossos (Necromancer), usadas por conjunto_classe.py com ARMADURA=magma|ossos.
# A forma vem de um conjunto do jogo; aqui entram a pedra vulcânica com lava nas frestas ou o osso velho.
# Folhas do jogo: ARMADURA=magma NUVEM=nuvem.blend blender -b --factory-startup --python conjunto_classe.py -- <pasta> necromancer <n> jogo
#                 python armadura_classe.py <pasta> <godot/assets/personagens/magma>
import sys, os, json, glob


def _no(m, tipo, **e):
    n = m.node_tree.nodes.new(tipo)
    for k, v in e.items(): n.inputs[k.replace("_", " ")].default_value = v
    return n


def _rampa(m, fonte, pontos):
    r = m.node_tree.nodes.new("ShaderNodeValToRGB"); m.node_tree.links.new(fonte, r.inputs[0]); e = r.color_ramp.elements
    while len(e) < len(pontos): e.new(.5)
    for q, (p, c) in zip(e, pontos): q.position = p; q.color = (*c, 1)
    return r.outputs[0]


def _base(nome):
    import bpy
    m = bpy.data.materials.new(nome); m.use_nodes = True; p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); c = m.node_tree.nodes.new("ShaderNodeAttribute"); c.attribute_name = "repouso"; return m, p, m.node_tree.links, c.outputs["Vector"]


def magma():
    m, p, l, c = _base("magma"); v = _no(m, "ShaderNodeTexVoronoi", Scale=5.2); v.feature = "DISTANCE_TO_EDGE"; n = _no(m, "ShaderNodeTexNoise", Scale=7., Detail=8.); l.new(c, n.inputs["Vector"])
    mx = m.node_tree.nodes.new("ShaderNodeVectorMath"); mx.operation = "MULTIPLY_ADD"; l.new(n.outputs["Color"], mx.inputs[0]); mx.inputs[1].default_value = (.10,) * 3; l.new(c, mx.inputs[2]); l.new(mx.outputs[0], v.inputs["Vector"])
    l.new(_rampa(m, n.outputs["Fac"], [(.3, (.012, .010, .010)), (.55, (.045, .035, .032)), (.75, (.10, .075, .065))]), p.inputs["Base Color"]); p.inputs["Roughness"].default_value = .72
    l.new(_rampa(m, v.outputs["Distance"], [(0, (1., .40, .05)), (.016, (1., .10, .004)), (.035, (.12, .005, .0)), (.06, (0, 0, 0))]), p.inputs["Emission Color"]); p.inputs["Emission Strength"].default_value = 3.2
    b = _no(m, "ShaderNodeBump", Strength=.9, Distance=.02); l.new(_rampa(m, v.outputs["Distance"], [(0, (0, 0, 0)), (.16, (1, 1, 1))]), b.inputs["Height"]); l.new(b.outputs[0], p.inputs["Normal"]); return m


def ossos():
    m, p, l, c = _base("ossos"); n = _no(m, "ShaderNodeTexNoise", Scale=9., Detail=10.); l.new(c, n.inputs["Vector"]); a = m.node_tree.nodes.new("ShaderNodeAmbientOcclusion"); a.inputs["Distance"].default_value = .09; a.samples = 6
    x = m.node_tree.nodes.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; x.inputs[0].default_value = 1.
    l.new(_rampa(m, n.outputs["Fac"], [(.30, (.045, .026, .014)), (.46, (.20, .14, .08)), (.60, (.42, .33, .20)), (.75, (.60, .51, .35))]), x.inputs[6]); l.new(_rampa(m, a.outputs["AO"], [(.45, (.03, .012, .018)), (.98, (1, 1, 1))]), x.inputs[7]); l.new(x.outputs[2], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = .55; b = _no(m, "ShaderNodeBump", Strength=.5, Distance=.012); l.new(n.outputs["Fac"], b.inputs["Height"]); l.new(b.outputs[0], p.inputs["Normal"]); return m


def vestir(qual, objs):
    """as placas de metal viram pedra ou osso; pano e couro ficam escuros. As coordenadas de repouso ficam presas na malha,
    para a pedra não escorregar quando o corpo anda"""
    import numpy as np; novo = {"magma": magma, "ossos": ossos}[qual](); nomes = {m.name for o in objs for m in o.data.materials if m}; print("MATERIAIS", sorted(nomes), flush=True)
    for o in objs:
        me = o.data; q = np.zeros(len(me.vertices) * 3, "f"); me.vertices.foreach_get("co", q); at = me.attributes.new("repouso", "FLOAT_VECTOR", "POINT"); at.data.foreach_set("vector", q)
        for i, m in enumerate(me.materials):
            if m and m.name.split(".")[0] in ("metal", "metal2", "friso") + (("osso",) if qual == "magma" else ()): me.materials[i] = novo


CORES = {"magma": {"cor": "#1a0f0c", "detalhe": "#5a2a12", "brilho": "#ff6a14"}, "ossos": {"cor": "#17121c", "detalhe": "#3a3040", "brilho": "#8a3cff"}}


def folhas(pasta, saida):
    """recortes de conjunto_classe.py -> folhas do personagem (8 direções por linha, quadros por coluna) e sprites.json"""
    from PIL import Image
    meta = json.load(open(os.path.join(pasta, "meta.json"))); os.makedirs(saida, exist_ok=True); out = {"tamanho": 256, "pe_quadro": [128.0, 200.5], "anims": {}}
    for an, nq in meta["anims"].items():
        Q = {}
        for k in range(nq):
            arq = os.path.join(pasta, "todas_%s_%02d" % (an, k))
            if not os.path.exists(arq + ".json"): continue
            im = Image.open(arq + ".png").convert("RGBA")
            for l, d, x, y, x0, y0, x1, y1 in json.load(open(arq + ".json")):
                if l == "completo": Q[(d, k)] = (im.crop((x, y, x + x1 - x0, y + y1 - y0)), x0, y0)
        if not Q: continue
        bb = [(q[1] + b[0], q[2] + b[1], q[1] + b[2], q[2] + b[3]) for q in Q.values() for b in [q[0].getbbox()] if b]; X0, Y0, X1, Y1 = min(b[0] for b in bb), min(b[1] for b in bb), max(b[2] for b in bb), max(b[3] for b in bb)
        w, h = X1 - X0, Y1 - Y0; F = Image.new("RGBA", (w * nq, h * 8))
        for (d, k), (im, x0, y0) in Q.items(): F.alpha_composite(Image.new("RGBA", F.size), (0, 0)); F.paste(im.crop((X0 - x0, Y0 - y0, X0 - x0 + w, Y0 - y0 + h)), (k * w, d * h))
        F.save(os.path.join(saida, an + ".webp"), quality=90, method=6); out["anims"][an] = {"n": nq, "quadro": [w, h], "pe": [-X0, -Y0], "ac": False}
    json.dump(out, open(os.path.join(saida, "sprites.json"), "w")); print("FOLHAS", saida, list(out["anims"]))


if __name__ == "__main__" and "bpy" not in sys.modules: folhas(*sys.argv[1:3])
