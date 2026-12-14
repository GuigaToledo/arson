extends Node
## Viagens do mundo novo: os pontos liberados em cada área visitada, os teleportes das ilhas (em
## sequência, cada um depois de derrotar o chefe anterior) e o aviso de área perigosa.
## Um nó só, criado pela ilha. Sem class_name: quem usa faz preload.

## Quem libera o primeiro teleporte (os seguintes: o chefe da ilha anterior).
const PRIMEIRO_CHEFE := "dragao_vendaval"
## Áreas cujo nível mínimo passa o do jogador em mais que isto recebem aviso.
const FOLGA_PERIGO := 15

var isl: Node2D
var _t := 0.0
var _area := ""
var _painel: CanvasLayer


## Nomes das ilhas e vales de teleporte, na ordem.
static func ilhas() -> Array:
	return load("res://scripts/world/ilhas.gd").dados().get("ilhas", [])


## O teleporte da ilha `k` (0 = primeira) já está liberado para quem derrotou `mortos`?
static func liberada(k: int, mortos: Array) -> bool:
	return mortos.has(PRIMEIRO_CHEFE if k == 0 else str(ilhas()[k - 1].chefe))


## Chefes cuja morte importa para os teleportes.
static func chefe_de_passagem(tipo: String) -> bool:
	return tipo == PRIMEIRO_CHEFE or ilhas().any(func(i): return str(i.chefe) == tipo)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	var pl = isl.get("player")
	if pl == null or not is_instance_valid(pl) or pl.dead:
		return
	var area: String = isl.nome_regiao(pl.global_position)
	if area == "" or area == _area:
		return
	_area = area
	var faixa: Array = isl.faixa_de_nivel(pl.global_position)
	if not faixa.is_empty() and int(faixa[0]) > pl.level + FOLGA_PERIGO:
		pl._msg("Área perigosa: monstros do nível %d ou mais" % int(faixa[0]), Color(1.0, 0.35, 0.3))
	# cada área visitada a pé vira um ponto de viagem (as de teleporte já têm o seu)
	if faixa.is_empty() or pl.pontos.has(area) or ilhas().any(func(i): return str(i.nome) == area):
		return
	var g := Iso.to_grid(pl.global_position)
	pl.pontos[area] = [snappedf(g.x, 0.1), snappedf(g.y, 0.1)]
	pl._msg("Ponto de viagem liberado: %s" % area, Color(0.55, 0.95, 0.85))
	pl.save()


## Lista de destinos do portal da cidade.
func abrir_menu(pl) -> void:
	if _painel != null and is_instance_valid(_painel):
		return
	_painel = CanvasLayer.new()
	_painel.layer = 60
	add_child(_painel)
	var fundo := PanelContainer.new()
	fundo.add_theme_stylebox_override("panel", UiKit.box())
	var vp := get_viewport().get_visible_rect().size
	var r := UiKit.center_rect(vp, Vector2(460, 470))
	fundo.position = r.position
	fundo.size = r.size
	_painel.add_child(fundo)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	fundo.add_child(col)
	col.add_child(UiKit.title("Para onde viajar?"))
	col.add_child(UiKit.sep())
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 4)
	rolagem.add_child(lista)
	lista.add_child(UiKit.label("Ilhas do Fim", 15))
	var lis := ilhas()
	for k in lis.size():
		var il: Dictionary = lis[k]
		if liberada(k, pl.chefes_mortos):
			var destino := Vector2(float(il.chegada[0]), float(il.chegada[1]))
			lista.add_child(UiKit.button("%s (nível %d+)" % [il.nome, int(il.faixa[0])], _ir.bind(pl, destino)))
		else:
			var quem: String = PRIMEIRO_CHEFE if k == 0 else str(lis[k - 1].chefe)
			var nome := str(Monster.TYPES.get(quem, {}).get("name", Monster.TYPES.get(quem, {}).get("nome", quem)))
			lista.add_child(UiKit.label("%s: derrote %s" % [il.nome, nome], 13, Color(0.55, 0.5, 0.45)))
	lista.add_child(UiKit.sep())
	lista.add_child(UiKit.label("Lugares já visitados", 15))
	if pl.pontos.is_empty():
		lista.add_child(UiKit.label("Ande pelo mundo para liberar pontos de viagem.", 13, Color(0.55, 0.5, 0.45)))
	var nomes: Array = pl.pontos.keys()
	nomes.sort_custom(func(a, b): return int(isl._faixas.get(a, [0])[0]) < int(isl._faixas.get(b, [0])[0]))
	for n: String in nomes:
		var p: Array = pl.pontos[n]
		var faixa: Array = isl._faixas.get(n, [])
		var txt := n if faixa.is_empty() else "%s (nível %d a %d)" % [n, int(faixa[0]), int(faixa[1])]
		lista.add_child(UiKit.button(txt, _ir.bind(pl, Vector2(float(p[0]), float(p[1])))))
	col.add_child(UiKit.button("Ficar na cidade", fechar, 15, true))


func fechar() -> void:
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
	_painel = null


func _ir(pl, destino: Vector2) -> void:
	fechar()
	for p in get_tree().get_nodes_in_group("portais"):
		if p.name == "PortalIlhas":
			p.atravessar(pl, destino)
			return
