# Troca o desenho provisório de um item (cajado, livro) pelo modelo 3D próprio dele (Tripo).
# O objeto que segue a mão continua o mesmo; só a forma e a textura mudam. Usado por camadas.py.
import bpy
from mathutils import Matrix, Vector

# cajado: comprimento total, onde fica a ponta de baixo (em relação ao centro da haste) e grossura
CAJADO = {"staff": (1.95, -0.875, 1.15), "rod": (1.1, -0.475, 1.3), "wand": (0.55, -0.21, 1.3)}
LIVRO_LARGURA = 0.45


def _importar(arq):
    """importa o .glb e devolve uma única malha com as transformações já aplicadas"""
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=arq)
    novos = [o for o in bpy.data.objects if o not in antes]
    bpy.context.view_layer.update()
    malhas = [o for o in novos if o.type == "MESH" and not o.name.startswith("Icosphere")]
    for o in malhas:
        m = o.matrix_world.copy()
        o.data = o.data.copy()
        o.data.transform(m)
        o.parent = None
        o.matrix_world = Matrix()
    if len(malhas) > 1:
        with bpy.context.temp_override(active_object=malhas[0], selected_editable_objects=malhas):
            bpy.ops.object.join()
    unico = malhas[0]
    for o in novos:
        try:
            if o != unico:
                bpy.data.objects.remove(o)
        except ReferenceError:
            pass
    return unico


def _limites(me):
    pts = [v.co for v in me.vertices]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def trocar(pecas, estilo, arq):
    novo = _importar(arq)
    me = novo.data
    lo, hi = _limites(me)
    d = hi - lo
    if estilo in CAJADO:
        comp, fundo, gros = CAJADO[estilo]
        # o eixo mais comprido fica de pé
        if d.x > d.z and d.x > d.y:
            me.transform(Matrix.Rotation(-1.5707963, 4, "Y"))
        elif d.y > d.z:
            me.transform(Matrix.Rotation(1.5707963, 4, "X"))
        lo, hi = _limites(me)
        base = [v.co for v in me.vertices if v.co.z < lo.z + (hi.z - lo.z) * 0.35]
        cx = sum(p.x for p in base) / len(base)
        cy = sum(p.y for p in base) / len(base)
        k = comp / (hi.z - lo.z)
        me.transform(Matrix.Diagonal((k * gros, k * gros, k, 1)) @ Matrix.Translation((-cx, -cy, -lo.z)))
        me.transform(Matrix.Translation((0, 0, fundo)))
        haste = next(o for o in pecas if o.name.endswith("_haste"))
        haste.modifiers.clear()
        haste.data = me
        bpy.data.objects.remove(novo)
        fica = [haste]
        for o in pecas:
            if o == haste:
                continue
            try:
                if o.type == "LIGHT":
                    o.parent = haste
                    o.location = (0, 0, fundo + comp - 0.15)
                    fica.append(o)
                else:
                    bpy.data.objects.remove(o)
            except ReferenceError:
                pass
        return fica
    if estilo == "book":
        raiz = next(o for o in pecas if o.name.endswith("_livro"))
        # a lombada vai da frente para trás (páginas uma de cada lado)
        me.transform(Matrix.Rotation(1.5707963, 4, "Z"))
        lo, hi = _limites(me)
        d = hi - lo
        k = LIVRO_LARGURA / max(d.x, 1e-3)
        c = (lo + hi) / 2
        me.transform(Matrix.Scale(k, 4) @ Matrix.Translation((-c.x, -c.y, -lo.z)))
        for o in pecas:
            if o != raiz:
                try:
                    bpy.data.objects.remove(o)
                except ReferenceError:
                    pass
        # inclinado para a frente, para as páginas aparecerem
        me.transform(Matrix.Rotation(0.4, 4, "X"))
        novo.parent = raiz
        novo.matrix_parent_inverse = Matrix()
        novo.matrix_basis = Matrix.Translation((0, 0, 0.02))
        return [raiz, novo]
    raise RuntimeError("estilo sem troca de modelo: " + estilo)
