extends RefCounted
## Casca de Árvore (escudo de Natureza): o personagem veste a armadura de casca enquanto o escudo existir.
## Só desenho: não mexe em dano. As folhas saem de ferramentas/sprites3d/armadura_ia.py. Sem class_name: use preload.

const FOLHAS := "res://assets/personagens/casca/sprites.json"


static func escudo_estado(dono: Node2D, visual: CharacterVisual, ativo: bool) -> void:
	if visual == null or ativo == dono.has_meta("casca_armadura"):
		return
	var roupa: EquipmentItem = null
	if ativo:
		roupa = Actor.sprite_body(FOLHAS)
		if roupa == null:
			return
		dono.set_meta("casca_armadura", true)
	else:
		dono.remove_meta("casca_armadura")
	visual.vestir(roupa)
	if dono.is_inside_tree():
		SpellFx.flash(dono.get_parent(), dono.global_position + Vector2(0, -40), Color(0.75, 0.55, 0.3), 1.2, 0.8, 0.35)
