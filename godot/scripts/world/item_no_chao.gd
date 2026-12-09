extends Node2D
## Item largado no chão: brilha, mostra o nome e vai para a mochila de quem passar por cima.
## Existe só neste jogo (não vai pela rede). Sem class_name: quem usa faz preload.

const PEGA := 0.8        # distância (tiles) para pegar
const ESPERA := 1.2      # segundos antes de poder ser pego (para dar tempo de ver cair)

var id := ""
var quantidade := 1
var eh_material := false
var nome := ""
var cor := Color(1.0, 0.82, 0.35)
var _icone: Texture2D
var _t := 0.0
var _cheio_t := 0.0


## null se o item não existe.
static func criar(item_id: String, qtd := 1, material_ := false) -> Node2D:
	var n = load("res://scripts/world/item_no_chao.gd").new()
	n.id = item_id
	n.quantidade = maxi(1, qtd)
	n.eh_material = material_
	if material_:
		if not Loot.DATA.has(item_id):
			n.free()
			return null
		n.nome = "%s x%d" % [Loot.nome(item_id), n.quantidade] if n.quantidade > 1 else Loot.nome(item_id)
		n.cor = Loot.cor(item_id)
	else:
		var it := ItemDB.get_item(item_id)
		if it == null:
			n.free()
			return null
		n.nome = it.display_name
		n._icone = ItemSlot.icon_tex(String(it.get_meta("icone", it.id)))
	n.add_to_group("itens_no_chao")
	return n


func _process(delta: float) -> void:
	_t += delta
	_cheio_t -= delta
	queue_redraw()
	if _t < ESPERA or _cheio_t > 0.0:
		return
	var p = get_tree().get_first_node_in_group("player")
	if p == null or p.dead or Rules.gdist(global_position, p.global_position) > PEGA:
		return
	var coube: bool = p.add_loot(id, quantidade) if eh_material else p.give_item(id)
	if not coube:
		_cheio_t = 3.0  # mochila cheia: tenta de novo depois
		CombatText.add(p.global_position + Vector2(0, -110), "Mochila cheia", Color(1.0, 0.6, 0.4))
		return
	CombatText.add(p.global_position + Vector2(0, -110), "Pegou %s" % nome, Color(1.0, 0.85, 0.35))
	p.save()
	queue_free()


func _draw() -> void:
	var cai := clampf(_t / 0.35, 0.0, 1.0)
	var y := -10.0 - (1.0 - cai) * 60.0 + sin(_t * 2.6) * 2.5 * cai
	var pulso := 0.5 + 0.5 * sin(_t * 3.2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 13.0, Color(0, 0, 0, 0.45))
	draw_arc(Vector2.ZERO, 17.0 + 3.0 * pulso, 0.0, TAU, 28, Color(cor, 0.35 + 0.3 * pulso), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _icone != null:
		draw_texture_rect(_icone, Rect2(Vector2(-14, y - 18), Vector2(28, 28)), false)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-9, y + 4), Vector2(-5, y - 9), Vector2(5, y - 9), Vector2(9, y + 4), Vector2(0, y + 8)]), cor.darkened(0.25))
		draw_circle(Vector2(0, y - 10), 3.5, cor.lightened(0.3))
	var fonte := ThemeDB.fallback_font
	var larg := fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var onde := Vector2(-larg * 0.5, y - 24)
	draw_string_outline(fonte, onde, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color.BLACK)
	draw_string(fonte, onde, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, cor.lightened(0.25))
