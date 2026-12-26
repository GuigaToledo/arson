extends RefCounted
## Armadura vestida de cada classe (game/papeis.gd): casca (Druida), magma (Arcanista) e ossos (Necromancer). Fica no lugar do
## equipamento enquanto estiver ligada. Só desenho. Folhas: ferramentas/sprites3d/armadura_ia.py e armadura_classe.py.

const FOLHAS := {"natureza": "res://assets/personagens/casca/sprites.json", "fogo": "res://assets/personagens/magma/sprites.json",
	"morte": "res://assets/personagens/ossos/sprites.json"}
const BRILHO := {"natureza": Color(0.75, 0.55, 0.3), "fogo": Color(1.0, 0.5, 0.15), "morte": Color(0.62, 0.35, 1.0)}


static func armadura_estado(dono: Node2D, visual: CharacterVisual, qual: String) -> void:
	if visual == null or qual == str(dono.get_meta("casca_armadura", "")):
		return
	var roupa: EquipmentItem = null
	if FOLHAS.has(qual) and FileAccess.file_exists(FOLHAS[qual]):
		roupa = Actor.sprite_body(FOLHAS[qual])
	dono.set_meta("casca_armadura", qual)
	visual.vestir(roupa)
	if dono.is_inside_tree():
		SpellFx.flash(dono.get_parent(), dono.global_position + Vector2(0, -40), BRILHO.get(qual, Color(0.8, 0.8, 0.8)), 1.2, 0.8, 0.35)
