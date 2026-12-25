extends Node
## Viagens do mundo novo: os pontos liberados em cada área visitada, os teleportes das ilhas (em
## sequência, cada um depois de derrotar o chefe anterior) e o aviso de área perigosa.
## Um nó só, criado pela ilha. Sem class_name: quem usa faz preload.

## Os teleportes das ilhas pedem também o título de Primordial (promoção do regente, nível 250).
## Quem libera o primeiro teleporte (os seguintes: o chefe da ilha anterior).
const PRIMEIRO_CHEFE := "dragao_vendaval"
## Áreas cujo nível mínimo passa o do jogador em mais que isto recebem aviso.
const FOLGA_PERIGO := 15
## Já lidos com o mapa: na primeira viagem o jogo não para para carregar.
const Rota := preload("res://scripts/game/rota.gd")
const Caminho := preload("res://scripts/game/caminho.gd")

var isl: Node2D
var _t := 0.0
var _area := ""
var _painel: CanvasLayer
## Portais espalhados pelas áreas do mapa: área -> Portal. Pisar neles ativa o destino no portal da cidade.
var portais_campo := {}


## Nomes das ilhas e vales de teleporte, na ordem.
static func ilhas() -> Array:
	return load("res://scripts/world/ilhas.gd").dados().get("ilhas", [])


## O teleporte da ilha `k` (0 = primeira) já está liberado para quem derrotou `mortos`?
static func liberada(k: int, mortos: Array) -> bool:
	return mortos.has(PRIMEIRO_CHEFE if k == 0 else str(ilhas()[k - 1].chefe))


## Chefes cuja morte importa para os teleportes.
static func chefe_de_passagem(tipo: String) -> bool:
	return tipo == PRIMEIRO_CHEFE or ilhas().any(func(i): return str(i.chefe) == tipo)


## Por que o portal ainda não leva o jogador à ilha `k` ("" = leva).
static func por_que_fechada(k: int, pl) -> String:
	var il: Dictionary = ilhas()[k]
	if not pl.mago_real:
		return "%s só pelo portal: torne-se %s com o regente (nível %d)" % [il.nome, pl.titulo_primordial(), Pilares.NIVEL_REI]
	if not liberada(k, pl.chefes_mortos):
		return "Portal de %s fechado: derrote %s" % [il.nome, _nome_do_chefe(k)]
	return ""


## O chefe que abre o portal da ilha `k`.
static func _nome_do_chefe(k: int) -> String:
	var quem: String = PRIMEIRO_CHEFE if k == 0 else str(ilhas()[k - 1].chefe)
	var info: Dictionary = Monster.TYPES.get(quem, {})
	return str(info.get("name", info.get("nome", quem)))


func _ready() -> void:
	_montar_campo.call_deferred()
	# o buscador de rotas do andar sozinho (prepara o mapa aos poucos, fora da linha principal)
	var rota: Node = Rota.new()
	rota.isl = isl
	isl.add_child.call_deferred(rota)


## Um portal em cada área do continente (no meio dela). Só quem passa por ele o libera na cidade.
func _montar_campo() -> void:
	isl.faixa_de_nivel(Vector2.ZERO)  # carrega as faixas de nível por área
	var grade: Array = isl.continente.get("grade", [])
	var nomes: Array = isl.continente.get("zonas", [])
	var letras := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij"
	var somas := {}
	var lugares := {}
	for y in range(0, grade.size(), 3):
		var linha := str(grade[y])
		for x in range(0, linha.length(), 3):
			var z := letras.find(linha[x])
			if z <= 0 or z >= nomes.size():
				continue
			var n := str(nomes[z])
			if not isl._faixas.has(n) or ilhas().any(func(i): return str(i.nome) == n):
				continue
			somas[n] = Vector2(somas.get(n, Vector2.ZERO)) + Vector2(x, y)
			if not lugares.has(n):
				lugares[n] = []
			lugares[n].append(Vector2(x, y))
	var Portal_ = load("res://scripts/world/portal.gd")
	for n: String in lugares:
		var centro: Vector2 = Vector2(somas[n]) / float((lugares[n] as Array).size())
		var melhor: Vector2 = lugares[n][0]
		for v: Vector2 in lugares[n]:
			if v.distance_to(centro) < melhor.distance_to(centro):
				melhor = v
		var tile: Vector2 = isl._free_tile(melhor + Vector2(0.5, 0.5))
		var p: Node2D = Portal_.new()
		p.name = "PortalCampo_%d" % portais_campo.size()
		p.cor = Color(0.3, 0.9, 0.7)
		p.set_meta("area", n)
		p.montar(isl, tile, tile, "Portal: " + n, 0)
		p.ao_entrar = _ativar.bind(n, tile, p)
		portais_campo[n] = p


## Pisou no portal da área: ele passa a valer como destino no portal da cidade.
func _ativar(pl, area: String, tile: Vector2, _portal: Node2D) -> void:
	if pl.pontos.has(area):
		abrir_menu(pl, area)
		return
	pl.pontos[area] = [snappedf(tile.x, 0.1), snappedf(tile.y, 0.1)]
	pl._msg("Portal ativado: %s! Ele leva à cidade e, de lá, de volta para cá." % area, Color(0.55, 0.95, 0.85))
	SpellFx.ring(pl.get_parent(), pl.global_position, 1.8, Color(0.3, 0.9, 0.7), 0.6)
	pl.save()


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	var pl = isl.get("player")
	if pl == null or not is_instance_valid(pl) or pl.dead:
		return
	for n: String in portais_campo:
		portais_campo[n].titulo = "Portal: %s%s" % [n, " (ativo)" if pl.pontos.has(n) else " (inativo)"]
	var area: String = isl.nome_regiao(pl.global_position)
	if area == "" or area == _area:
		return
	_area = area
	var faixa: Array = isl.faixa_de_nivel(pl.global_position)
	if not faixa.is_empty() and int(faixa[0]) > pl.level + FOLGA_PERIGO:
		pl._msg("Área perigosa: monstros do nível %d ou mais" % int(faixa[0]), Color(1.0, 0.35, 0.3))
	if portais_campo.has(area) and not pl.pontos.has(area):
		pl._msg("Há um portal nesta área: fique sobre ele para ativar", Color(0.55, 0.95, 0.85))


## Lista de destinos do portal da cidade, ou do portal ativo da área `aqui`.
func abrir_menu(pl, aqui := "") -> void:
	if _painel != null and is_instance_valid(_painel):
		return
	# andando sozinho para uma missão: o destino já está escolhido
	if pl.caminho != null and is_instance_valid(pl.caminho) and pl.caminho.portal_para() != Vector2.INF:
		_ir(pl, pl.caminho.portal_para())
		return
	_painel = CanvasLayer.new()
	_painel.layer = 60
	add_child(_painel)
	var fundo := PanelContainer.new()
	fundo.add_theme_stylebox_override("panel", UiKit.janela())
	var vp := get_viewport().get_visible_rect().size
	var r := UiKit.center_rect(vp, Vector2(460, 470))
	fundo.position = r.position
	fundo.size = r.size
	_painel.add_child(fundo)
	UiKit.fechar_x(fundo, fechar)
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
	if aqui != "":
		lista.add_child(UiKit.botao("Voltar para a cidade", _ir.bind(pl, load("res://scripts/world/ilhas.gd").ponto("portal_cidade") + Vector2(3.0, 0.0)), 15, true))
		lista.add_child(UiKit.sep())
	lista.add_child(UiKit.label("Ilhas do Fim", 15))
	var lis := ilhas()
	for k in lis.size():
		var il: Dictionary = lis[k]
		if not pl.mago_real:
			lista.add_child(UiKit.label("%s: torne-se %s com o regente (nível %d)" % [il.nome, pl.titulo_primordial(), Pilares.NIVEL_REI], 13, Color(0.7, 0.55, 0.8)))
		elif liberada(k, pl.chefes_mortos):
			var destino := Vector2(float(il.chegada[0]), float(il.chegada[1]))
			lista.add_child(UiKit.botao("%s (nível %d+)" % [il.nome, int(il.faixa[0])], _ir.bind(pl, destino)))
		else:
			lista.add_child(UiKit.label("%s: derrote %s" % [il.nome, _nome_do_chefe(k)], 13, UiKit.DIM))
	lista.add_child(UiKit.sep())
	lista.add_child(UiKit.label("Portais ativados", 15))
	if pl.pontos.is_empty():
		lista.add_child(UiKit.label("Encontre os portais espalhados pelas áreas do mapa e fique sobre eles para ativar.", 13, UiKit.DIM))
	var nomes: Array = pl.pontos.keys()
	nomes.sort_custom(func(a, b): return int(isl._faixas.get(a, [0])[0]) < int(isl._faixas.get(b, [0])[0]))
	for n: String in nomes:
		if n == aqui:
			continue
		var p: Array = pl.pontos[n]
		var faixa: Array = isl._faixas.get(n, [])
		var txt := n if faixa.is_empty() else "%s (nível %d a %d)" % [n, int(faixa[0]), int(faixa[1])]
		lista.add_child(UiKit.botao(txt, _ir.bind(pl, Vector2(float(p[0]), float(p[1])))))
	col.add_child(UiKit.botao("Ficar na cidade" if aqui == "" else "Ficar aqui", fechar, 15, true))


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
