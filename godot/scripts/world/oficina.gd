extends Node2D
## Forja e bigorna da ferraria: tocar (estando dentro) leva até ela e abre o painel. A batida do
## martelo é desenhada por código sobre o personagem. Sem class_name: quem usa faz preload.

const Ferraria := preload("res://scripts/game/ferraria.gd")
const ALCANCE := 2.0  # tiles
const Joalheria := preload("res://scripts/game/joalheria.gd")
const Marcenaria := preload("res://scripts/game/marcenaria.gd")
const Runas := preload("res://scripts/game/runas.gd")
const Series_ := preload("res://scripts/equipment/item_series.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Decor := preload("res://scripts/world/continent_decor.gd")
const Livros := preload("res://scripts/game/livros.gd")
## Onde fica a plantação: ao sul das muralhas.
const PLANTACAO := Vector2(304.5, 383.5)
var _tipo_escrita := "alvo"
var _livro_escolhido := ""
const PROFISSOES := {"ferraria": "Ferraria", "joalheria": "Joalheria", "marcenaria": "Marcenaria", "criacao": "Criação", "alfaiataria": "Alfaiataria", "cultivo": "Cultivo", "encadernacao": "Encadernação"}
## Onde fica o criadouro: a oeste das muralhas.
const CRIADOURO := Vector2(258.5, 322.5)
var elemento := ""  # das pedras rúnicas
## Bancada de joalheiro: imagem e onde fica na ferraria (nas casas, o primeiro canto livre).
const BANCADA_FERRARIA := Vector2(5.9, 2.7)
const BANCADA_TAM := Vector2(1.6, 0.8)
var em_casa := false
var _segunda := ""  # segunda gema do colar

var tipo := "forja"
var predio: Node
var _painel: CanvasLayer
var _col: VBoxContainer
var _pl
var _ordem := 1
var _ocupado := false


## Cria as duas estações nos lugares da forja e da bigorna do interior.
static func montar(isl: Node2D, b) -> void:
	for mv in b.moveis():
		var t := "forja" if str(mv[0]) == "mov_forja" else ("bigorna" if str(mv[0]) == "mov_bigorna" else "")
		if t == "":
			continue
		var o = load("res://scripts/world/oficina.gd").new()
		o.tipo = t
		o.predio = b
		o.position = Iso.to_screen(b.og + b.local(Vector2(float(mv[1]) + float(mv[3]) * 0.5, float(mv[2]) + float(mv[4]) * 0.5)))
		isl.entities.add_child(o)


## As 8 pedras rúnicas, uma por elemento, num anel em volta da cidade.
static func pedras(isl: Node2D) -> void:
	var centro := Vector2(isl.CIDADE.position) + Vector2(isl.CIDADE.size) * 0.5
	for i in Runas.ELEMENTOS.size():
		var ang := TAU * i / Runas.ELEMENTOS.size() + 0.4
		var alvo := (centro + Vector2(cos(ang) * 33.0, sin(ang) * 49.0)).floor() + Vector2(0.5, 0.5)
		var o = load("res://scripts/world/oficina.gd").new()
		o.tipo = "runa"
		o.elemento = Runas.ELEMENTOS[i]
		# cidade.json "runas": {elemento: [x, y]} é o lugar escolhido no editor de mapas
		var postas = CityData.tudo().get("runas", {})
		if postas is Dictionary and postas.get(Runas.ELEMENTOS[i]) is Array:
			alvo = CityData.v(postas[Runas.ELEMENTOS[i]])
		var onde := _chao_livre(isl, alvo)
		Decor.clareiras.append(Vector3(onde.x, onde.y, 3.5))
		o.position = Iso.to_screen(onde)
		isl.entities.add_child(o)


static func criadouro(isl: Node2D) -> void:
	var o = load("res://scripts/world/oficina.gd").new()
	o.tipo = "criadouro"
	var onde := _chao_livre(isl, _lugar("criadouro", CRIADOURO))
	Decor.clareiras.append(Vector3(onde.x, onde.y, 6.0))
	o.position = Iso.to_screen(onde)
	isl.entities.add_child(o)


static func plantacao(isl: Node2D) -> void:
	var o = load("res://scripts/world/oficina.gd").new()
	o.tipo = "plantacao"
	var onde := _chao_livre(isl, _lugar("plantacao", PLANTACAO))
	Decor.clareiras.append(Vector3(onde.x, onde.y, 6.0))
	o.position = Iso.to_screen(onde)
	isl.entities.add_child(o)


## Onde o editor de mapas pôs a estação (cidade.json); sem isso, o lugar de sempre.
static func _lugar(chave: String, padrao: Vector2) -> Vector2:
	var a = CityData.tudo().get(chave)
	return CityData.v(a) if a is Array and a.size() >= 2 else padrao


## Chão aberto (3×3) mais perto de um ponto.
static func _chao_livre(isl: Node2D, alvo: Vector2) -> Vector2:
	for r in 14:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var p := alvo + Vector2(dx, dy)
				var livre := true
				for y in range(-1, 2):
					for x in range(-1, 2):
						livre = livre and isl.map.walkable_grid(p + Vector2(x, y))
				if livre:
					return p
	return alvo


## Bancada de joalheiro: na ferraria (sempre) ou numa casa (só depois de comprada).
static func bancada(isl: Node2D, b, casa: bool, qual := "joalheria", desenho := "mov_joalheria", lugar := BANCADA_FERRARIA, pular := 0) -> void:
	var o = load("res://scripts/world/oficina.gd").new()
	o.tipo = qual
	o.predio = b
	o.em_casa = casa
	var canto: Vector2 = _canto_livre(b, pular) if casa or lugar.x < 0.0 else lugar
	var proprio = b.bancadas_proprias.get(qual)  # [x, y, virada] escolhidos no editor de mapas
	var virada := false
	if proprio is Array and proprio.size() >= 2:
		canto = Vector2(float(proprio[0]), float(proprio[1]))
		virada = proprio.size() > 2 and int(proprio[2]) == 1
	var ocupa := Vector2(BANCADA_TAM.y, BANCADA_TAM.x) if virada else BANCADA_TAM
	o.position = Iso.to_screen(b.og + b.local(canto + ocupa * 0.5))
	var anc = JSON.parse_string(FileAccess.get_file_as_string("res://assets/objetos/ancoras.json"))
	var img := Sprite2D.new()
	img.texture = load("res://assets/objetos/%s.png" % desenho)
	img.centered = false
	img.scale = Vector2(-0.5 if bool(b.giro) != virada else 0.5, 0.5)
	var a: Array = anc.get(desenho, [0, 0])
	img.offset = (Iso.to_screen(b.og - BANCADA_TAM * 0.5) - Iso.to_screen(b.og)) / 0.5 - Vector2(float(a[0]), float(a[1]))
	o.add_child(img)
	isl.entities.add_child(o)


## Primeiro lugar do interior sem móvel, longe da porta.
static func _canto_livre(b, pular := 0) -> Vector2:
	var ocupados: Array = b.moveis()
	if b.atras:  # não pôr bancada na frente da porta dos fundos
		ocupados = ocupados + [["porta", b.door_u - 0.9, 0.0, 1.8, 1.4]]
	return canto_livre(ocupados, b.medida(), pular)


static func canto_livre(moveis: Array, tam: Vector2, pular := 0) -> Vector2:
	var ocupados: Array = []
	for mv in moveis:
		ocupados.append(Rect2(float(mv[1]), float(mv[2]), float(mv[3]), float(mv[4])).grow(0.15))
	var y := 0.6
	while y < tam.y - 2.0:
		var x := 0.5
		while x < tam.x - BANCADA_TAM.x - 0.4:
			var r := Rect2(Vector2(x, y), BANCADA_TAM)
			if not ocupados.any(func(q): return q.intersects(r)):
				if pular <= 0:
					return r.position
				pular -= 1
				ocupados.append(r.grow(0.15))
			x += 0.25
		y += 0.25
	return Vector2(0.6, 0.6)


func _ready() -> void:
	add_to_group("oficinas")
	if tipo == "runa":
		scale = Vector2(1.4, 1.4)
	if em_casa:
		_atualizar_casa()


func jogador_dentro(pl: Node2D) -> bool:
	if tipo == "runa" or tipo == "criadouro" or tipo == "plantacao":
		return true  # ficam ao ar livre
	var g := Iso.to_grid(pl.global_position)
	return Rect2(predio.og, predio.medida()).has_point(g)


## Toque na posição `p` acerta esta estação?
func tocada(pl: Node2D, p: Vector2) -> bool:
	return visible and jogador_dentro(pl) and absf(p.x - global_position.x) < 40.0 and p.y < global_position.y + 16.0 and p.y > global_position.y - 70.0


func abrir(pl) -> void:
	fechar()
	_pl = pl
	HouseStore.puxar_materiais(pl)  # o que está no baú da casa vale para a receita
	_ordem = clampi((pl.nivel_de(_profissao()) - 1) / 10 + 1, 1, 50)
	_painel = CanvasLayer.new()
	_painel.layer = 60
	add_child(_painel)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UiKit.box())
	var r := UiKit.center_rect(get_viewport().get_visible_rect().size, Vector2(520, 480))
	caixa.position = r.position
	caixa.size = r.size
	_painel.add_child(caixa)
	UiKit.fechar_x(caixa, fechar)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	caixa.add_child(_col)
	_render("")


func _profissao() -> String:
	if tipo == "criadouro":
		return "criacao"
	if tipo == "plantacao":
		return "cultivo"
	if tipo == "livraria" or tipo == "escrita":
		return "encadernacao"
	if tipo == "uniao":
		return "marcenaria"
	if tipo == "tear" or tipo == "corte":
		return "alfaiataria"
	return tipo if tipo in ["joalheria", "marcenaria"] else "ferraria"


## A plantação: canteiros de terra com o papiro de cada um, no ponto de crescimento dele.
func _desenhar_plantacao() -> void:
	var pl = get_tree().get_first_node_in_group("player")
	var lista: Array = pl.plantio.get("canteiros", []) if pl != null else []
	var total: int = Livros.canteiros(pl) if pl != null else 6
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 92.0, Color(0.12, 0.2, 0.1, 0.35))
	draw_set_transform(Vector2.ZERO)
	for i in mini(total, 24):
		var c := Vector2((i % 6 - 2.5) * 30.0, (i / 6 - 1.5) * 15.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 0), c + Vector2(0, -6), c + Vector2(13, 0), c + Vector2(0, 6)]), Color(0.3, 0.2, 0.12))
		if i < lista.size():
			var faixa := int(lista[i][0])
			var f := clampf(float(lista[i][1]) / Livros.tempo_crescer(faixa), 0.0, 1.0)
			var cor := Color(Loot.cor("papiro_%d" % faixa)).lerp(Color(0.4, 0.75, 0.3), 0.3)
			for k in 4:
				var x := c.x + (k - 1.5) * 5.0
				draw_line(Vector2(x, c.y), Vector2(x + (k - 1.5), c.y - 4.0 - 20.0 * f), cor, 2.0)
				if f >= 1.0:
					draw_circle(Vector2(x + (k - 1.5), c.y - 24.0), 3.0, cor.lightened(0.3))
	var fonte := ThemeDB.fallback_font
	draw_string_outline(fonte, Vector2(-80, 62), "Plantação de papiro", HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 4, Color(0, 0, 0, 0.8))
	draw_string(fonte, Vector2(-80, 62), "Plantação de papiro", HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(0.9, 1.0, 0.85))


## O criadouro: cercado com teia, as aranhas e as abelhas do próprio jogador.
func _desenhar_criadouro() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 74.0, Color(0.16, 0.13, 0.1, 0.55))
	for i in 8:
		var v := Vector2.from_angle(TAU * i / 8.0) * 66.0
		draw_line(Vector2.ZERO, v, Color(0.9, 0.92, 0.95, 0.45), 1.2)
	for r in [20.0, 38.0, 56.0]:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 8, Color(0.9, 0.92, 0.95, 0.45), 1.2)
	draw_set_transform(Vector2.ZERO)
	for i in 16:
		var p := Vector2.from_angle(TAU * i / 16.0) * Vector2(76, 38)
		draw_line(p, p + Vector2(0, -20), Color(0.36, 0.25, 0.15), 4.0)
		var q := Vector2.from_angle(TAU * (i + 1) / 16.0) * Vector2(76, 38)
		draw_line(p + Vector2(0, -15), q + Vector2(0, -15), Color(0.36, 0.25, 0.15), 2.0)
	var pl = get_tree().get_first_node_in_group("player")
	var fz: Dictionary = pl.fazenda if pl != null else {}
	var aranhas: Array = fz.get("aranhas", [])
	for i in mini(aranhas.size(), 24):
		var c := Vector2.from_angle(i * 2.4) * Vector2(1.0, 0.5) * (14.0 + (i % 5) * 9.0)
		for k in 4:
			for lado in [-1.0, 1.0]:
				draw_line(c, c + Vector2(lado * (6.0 + k % 2), -4.0 + k * 2.6), Color(0.08, 0.05, 0.04), 1.4)
		draw_circle(c + Vector2(0, -2), 4.4, Color(0.2, 0.12, 0.1))
		draw_circle(c + Vector2(0, -6), 2.6, Color(0.3, 0.17, 0.13))
	var colmeias: int = fz.get("colmeias", []).size()
	for i in mini(colmeias, 6):
		var c2 := Vector2(-62 + i * 25, -52)
		draw_line(c2, c2 + Vector2(0, 30), Color(0.3, 0.2, 0.12), 2.5)
		draw_circle(c2, 8.0, Color(0.9, 0.66, 0.18))
		draw_circle(c2 + Vector2(0, 2), 2.0, Color(0.15, 0.08, 0.02))
	var fonte := ThemeDB.fallback_font
	draw_string_outline(fonte, Vector2(-80, 56), "Criadouro", HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 4, Color(0, 0, 0, 0.8))
	draw_string(fonte, Vector2(-80, 56), "Criadouro", HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(0.9, 0.95, 1.0))


## Pedra rúnica: o monólito e o sinal do elemento, desenhados por código.
func _draw() -> void:
	if tipo == "criadouro":
		_desenhar_criadouro()
		return
	if tipo == "plantacao":
		_desenhar_plantacao()
		return
	if tipo != "runa":
		return
	var cor: Color = Spellbook.ELEMENTS[elemento].cor
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.35))
	draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, Color(cor, 0.55), 3.0)
	draw_set_transform(Vector2.ZERO)
	var frente := PackedVector2Array([Vector2(-16, -2), Vector2(-13, -60), Vector2(1, -74), Vector2(3, 6)])
	var lado := PackedVector2Array([Vector2(3, 6), Vector2(1, -74), Vector2(14, -58), Vector2(17, -3)])
	draw_colored_polygon(frente, Color(0.42, 0.43, 0.49))
	draw_colored_polygon(lado, Color(0.27, 0.28, 0.33))
	draw_polyline(PackedVector2Array([frente[0], frente[1], frente[2], lado[2], lado[3], frente[3], frente[0]]), Color(0.1, 0.1, 0.13), 1.6)
	var n := Runas.ELEMENTOS.find(elemento)
	var c := Vector2(-6, -36)
	draw_circle(c, 13.0, Color(cor, 0.22))
	# cada elemento tem o seu traçado
	var bracos := 3 + n % 4
	for k in bracos:
		var v := Vector2.from_angle(TAU * k / bracos - PI * 0.5 + n * 0.3) * Vector2(7.0, 10.0)
		draw_line(c, c + v, cor, 2.0)
		if n >= 4:
			draw_line(c + v, c + v.rotated(0.5) * 0.6, cor, 1.6)
	draw_circle(c, 2.6, cor.lightened(0.5))
	var nome := str(Spellbook.ELEMENTS[elemento].nome)
	var fonte := ThemeDB.fallback_font
	draw_string_outline(fonte, Vector2(-50, 24), nome, HORIZONTAL_ALIGNMENT_CENTER, 100, 13, 4, Color(0, 0, 0, 0.8))
	draw_string(fonte, Vector2(-50, 24), nome, HORIZONTAL_ALIGNMENT_CENTER, 100, 13, cor.lightened(0.3))


func fechar() -> void:
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
		if is_instance_valid(_pl):
			HouseStore.devolver_excedente(_pl)  # o que passou do espaço da mochila volta ao baú
	_painel = null


func _unhandled_input(ev: InputEvent) -> void:
	if _painel != null and ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


var _t_casa := 0.0


func _atualizar_casa() -> void:
	visible = HouseStore.bancada and HouseStore.tem(predio.id)


func _process(delta: float) -> void:
	if em_casa:
		_t_casa -= delta
		if _t_casa <= 0.0:
			_t_casa = 0.5
			_atualizar_casa()
	# saiu de perto: o painel fecha
	if _painel != null and (not is_instance_valid(_pl) or _pl.dead or Rules.gdist(_pl.global_position, global_position) > ALCANCE + 2.0):
		fechar()


func _render(aviso: String) -> void:
	if _painel == null:
		return
	for f in _col.get_children():
		f.queue_free()
	_col.add_child(UiKit.title({"forja": "Forja", "bigorna": "Bigorna", "joalheria": "Bancada de joalheiro", "marcenaria": "Serraria", "uniao": "Junção e encantamento de varinhas", "escrita": "Escrita e encantamento de livros", "runa": "Pedra rúnica", "criadouro": "Criadouro de aranhas", "tear": "Tear", "corte": "Mesa de corte", "plantacao": "Plantação de papiro", "livraria": "Papel e livros"}[tipo]
		+ (" de " + str(Spellbook.ELEMENTS[elemento].nome) if tipo == "runa" else ""), 22))
	var prof: String = _profissao()
	if tipo == "runa":
		_col.add_child(UiKit.label("Funda 4 fragmentos numa runa e grave no cajado, na armadura ou na joia.", 13, Color(1, 0.85, 0.35)))
	else:
		_col.add_child(UiKit.label("%s nível %d" % [PROFISSOES[prof], _pl.nivel_de(prof)], 14, Color(1, 0.85, 0.35)))
	if aviso != "":
		_col.add_child(UiKit.label(aviso, 14, Color(0.75, 0.95, 0.7)))
	_col.add_child(UiKit.sep())
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_col.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	rolagem.add_child(lista)
	if tipo == "forja":
		_forja(lista)
	elif tipo == "bigorna":
		_bigorna(lista)
	elif tipo == "marcenaria":
		_marcenaria(lista)
	elif tipo == "runa":
		_pedra(lista)
	elif tipo == "criadouro":
		_criadouro(lista)
	elif tipo == "plantacao":
		_plantacao(lista)
	elif tipo == "livraria":
		_livraria(lista)
	elif tipo == "escrita":
		_escrita(lista)
	elif tipo == "uniao":
		_uniao(lista)
	elif tipo == "tear":
		_tear(lista)
	elif tipo == "corte":
		_corte(lista)
	else:
		_joalheria(lista)
	_col.add_child(UiKit.button("Fechar", fechar, 15, true))


func _linha(lista: VBoxContainer, texto: String, botoes: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := UiKit.label(texto, 13)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	for b: Array in botoes:
		var bt := UiKit.button(b[0], b[1], 13)
		bt.custom_minimum_size = Vector2(82, 36)
		bt.disabled = _ocupado or not bool(b[2])
		h.add_child(bt)
	lista.add_child(h)


func _pedra(lista: VBoxContainer) -> void:
	var el := elemento
	var algo := false
	# fundir
	for grau in range(1, Runas.GRAUS + 1):
		for tam in range(-1, Runas.TAMANHOS.size() - 1):
			var id := Runas.frag(el, grau) if tam < 0 else Runas.runa(el, grau, tam)
			var q := int(_pl.loot.get(id, 0))
			if q == 0:
				continue
			algo = true
			var vezes := q / Runas.PARA_FUNDIR
			_linha(lista, "%s: %d" % [Loot.nome(id), q], [["Fundir 4 (5 s)", _tr(5.0, func(): return Runas.fundir(_pl, el, grau, tam)), q >= Runas.PARA_FUNDIR], ["Tudo (%d)" % vezes, _serie.bind(vezes, 5.0, func(): return Runas.fundir(_pl, el, grau, tam), "Fusão"), vezes > 1]])
	if not algo:
		lista.add_child(UiKit.label("Você não tem fragmentos de %s. Eles caem dos monstros desse elemento (e, dos que não têm elemento, ao acaso)." % Spellbook.ELEMENTS[el].nome, 13))
	lista.add_child(UiKit.sep())
	if not _pl.ferramentas.has(Marcenaria.AULA):
		lista.add_child(UiKit.label("Para gravar a runa, peça a aula de encantamento à Aveline, a Druida (de graça).", 13))
		return
	# gravar: a melhor runa deste elemento que cada item aceita
	var vestidos: Array = _pl.equipment.to_ids().values()
	var itens: Array = _pl.bag.filter(func(i): return Runas.profissao_de(str(i)) != "")
	itens.sort_custom(func(a, b): return vestidos.has(a) and not vestidos.has(b))
	if itens.is_empty():
		lista.add_child(UiKit.label("Nada para gravar: aceitam runas o cajado e as armaduras de conjunto, os anéis e os amuletos.", 13))
	for i in itens:
		var id := str(i)
		var melhor := []
		for grau in range(1, Runas.grau_maximo(id) + 1):
			for tam in Runas.TAMANHOS.size():
				if int(_pl.loot.get(Runas.runa(el, grau, tam), 0)) > 0 and (melhor.is_empty() or Runas.bonus_pct(grau, tam) > Runas.bonus_pct(melhor[0], melhor[1])):
					melhor = [grau, tam]
		var texto := "%s%s\nelementos %d/%d" % [ItemDB.get_item(id).display_name, " (vestido)" if vestidos.has(i) else "", Runas.runas_de(id).size(), Runas.vagas(_pl, id)]
		var botoes := []
		if not melhor.is_empty():
			var por_que: String = Runas.falta(_pl, id, el, melhor[0], melhor[1])
			texto += " · runa %s %s" % [Runas.TAMANHOS[melhor[1]], Runas.ROMANOS[melhor[0]]]
			if por_que != "":
				texto += " · " + por_que
			botoes = [["Gravar", _tr(5.0, func(): return Runas.gravar(_pl, id, el, melhor[0], melhor[1])), por_que == ""]]
		_linha(lista, texto, botoes)


func _plantacao(lista: VBoxContainer) -> void:
	Livros.atualizar(_pl)
	queue_redraw()
	var f: Dictionary = Livros._plantio(_pl)
	lista.add_child(UiKit.label("Canteiros %d/%d · prontos: %d" % [f.canteiros.size(), Livros.canteiros(_pl), Livros.prontos(_pl)], 14))
	_linha(lista, "Colher os prontos (%d papiros cada canteiro)" % Livros.COLHEITA, [["Colher", _tr(2.0, func(): return Livros.colher(_pl)), Livros.prontos(_pl) > 0]])
	for faixa: int in Aranhas.FAIXAS:
		var q := int(_pl.loot.get("semente_%d" % faixa, 0))
		if q > 0:
			_linha(lista, "%s: %d sementes · cresce em %d min" % [Livros.nome(faixa), q, int(Livros.tempo_crescer(faixa) / 60.0)], [["Plantar", _tr(1.0, func(): return Livros.plantar(_pl, faixa)), true]])
	if f.canteiros.is_empty():
		lista.add_child(UiKit.label("Compre sementes com a Zaira, a Aguadeira. Elas crescem mesmo com o jogo fechado (até 12 horas).", 13))


func _livraria(lista: VBoxContainer) -> void:
	if not _pl.ferramentas.has(Marcenaria.AULA_PAPEL):
		lista.add_child(UiKit.label("Peça a aula de papel e livros à Zaira, a Aguadeira (é de graça). Ela ensina a moer, prensar e montar o livro.", 14))
		return
	# moer e prensar
	var algum := false
	for faixa: int in Aranhas.FAIXAS:
		var pap := int(_pl.loot.get("papiro_%d" % faixa, 0))
		var fib := int(_pl.loot.get("fibra_%d" % faixa, 0))
		if pap > 0 or fib > 0:
			algum = true
			_linha(lista, "%s (nível %d)\n%d papiros · %d fibras" % [Livros.nome(faixa), faixa, pap, fib],
				[["Moer", _tr(5.0 * (pap / 3), func(): return Livros.moer(_pl, faixa, 99)), pap >= 3], ["Prensar", _tr(5.0 * (fib / 2), func(): return Livros.prensar(_pl, faixa, 99)), fib >= 2]])
	if not algum:
		lista.add_child(UiKit.label("Sem papiro. Plante na plantação, ao sul da cidade (a Zaira vende as sementes). Moer e prensar pedem o pilão (Borin).", 13))
	lista.add_child(UiKit.sep())
	# montar o livro do conjunto
	var faixa_c: int = Livros.faixa_do_conjunto(_ordem)
	var mat: Array = _pl.Series.MATERIAIS[_ordem - 1]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for passo in [-5, -1]:
		h.add_child(UiKit.button("‹" if passo == -1 else "«", _mudar.bind(passo), 16))
	var t := UiKit.label("Livro do conjunto %d · %s\nníveis %d a %d" % [_ordem, mat[0], (_ordem - 1) * 10 + 1, _ordem * 10], 14, mat[2])
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(t)
	for passo in [1, 5]:
		h.add_child(UiKit.button("›" if passo == 1 else "»", _mudar.bind(passo), 16))
	lista.add_child(h)
	var falta: String = Livros.falta_livro(_pl, _ordem)
	_linha(lista, "Livro: %d × %s + 1 × %s%s" % [Livros.FOLHAS_LIVRO, Loot.nome("folha_%d" % faixa_c), Loot.nome(Livros.COURO), "" if falta == "" else "\nfalta: " + falta],
		[["Montar", _tr(float(Series_.nivel_confeccao(_ordem, "livro")), func(): return Livros.montar(_pl, _ordem)), falta == ""]])


## Biblioteca do Corvin: escrever páginas nos livros (cada página dá força a um tipo de magia).
func _escrita(lista: VBoxContainer) -> void:
	if not _pl.ferramentas.has(Marcenaria.AULA_ESCRITA):
		lista.add_child(UiKit.label("Peça a aula de escrita ao Corvin, o Escriba (é de graça). Ele ensina a escrever nos livros e a encantá-los.", 14))
		return
	_pl.compactar_bolsa()
	var livros: Array = _pl.bag.filter(func(i): return Livros.eh_livro(str(i)))
	if livros.is_empty():
		lista.add_child(UiKit.label("Nenhum livro de conjunto na mochila.", 13))
		return
	var tipos: Array = Livros.TIPOS.keys()
	lista.add_child(UiKit.button("Escrever: " + str(Livros.TIPOS[_tipo_escrita]) + "  (toque para trocar)", func():
		_tipo_escrita = tipos[(tipos.find(_tipo_escrita) + 1) % tipos.size()]
		_render(""), 13))
	for i in livros:
		var id := str(i)
		var por_que: String = Livros.falta_pagina(_pl, id, _tipo_escrita)
		var pags: Array = Livros.paginas_de(id)
		var texto := "%s\npáginas %d/%d: %s" % [ItemDB.get_item(id).display_name, pags.size(), Livros.vagas(_pl), ", ".join(PackedStringArray(pags.map(func(p): return str(Livros.TIPOS[p]))))]
		if por_que != "":
			texto += "\nfalta: " + por_que
		_linha(lista, texto, [["Escrever", _tr(float(Series_.nivel_confeccao(Runas.ordem_do_item(id), "livro")), func(): return Livros.escrever(_pl, id, _tipo_escrita)), por_que == ""]])


func _criadouro(lista: VBoxContainer) -> void:
	Aranhas.atualizar(_pl)
	queue_redraw()
	var f: Dictionary = Aranhas._fazenda(_pl)
	var comem: int = Aranhas.alimentadas(_pl).size()
	lista.add_child(UiKit.label("Aranhas %d/%d (alimentadas: %d) · colmeias %d/%d" % [f.aranhas.size(), Aranhas.vagas(_pl), comem, f.colmeias.size(), Aranhas.vagas_colmeia(_pl)], 14))
	if f.aranhas.is_empty():
		lista.add_child(UiKit.label("Vazio. Aprenda o Laço de Captura com Corvin, atordoe uma aranha e capture. Sem abelha não há teia: capture também uma colmeia.", 13))
	elif comem < f.aranhas.size():
		lista.add_child(UiKit.label("Há aranha com fome: ponha uma colmeia da faixa dela ou maior.", 13, Color(1.0, 0.7, 0.4)))
	_linha(lista, "Teias prontas: %d" % Aranhas.teias_prontas(_pl), [["Colher", _tr(2.0, func(): return Aranhas.colher(_pl)), Aranhas.teias_prontas(_pl) > 0]])
	for faixa: int in Aranhas.FAIXAS:
		var q: int = f.aranhas.filter(func(a): return int(a[0]) == faixa).size()
		if q > 0:
			_linha(lista, "%d aranha(s) de %s · uma teia a cada %d min" % [q, Aranhas.nome_tecido(faixa), int(Aranhas.tempo_teia(faixa) / 60.0)], [["Soltar 1", _tr(1.0, func(): return Aranhas.soltar(_pl, faixa)), true]])
		var c := int(_pl.loot.get("colmeia_%d" % faixa, 0))
		if c > 0:
			_linha(lista, "Colmeia de nível %d na mochila: %d" % [faixa, c], [["Colocar", _tr(2.0, func(): return Aranhas.por_colmeia(_pl, faixa)), true]])


func _tear(lista: VBoxContainer) -> void:
	var algum := false
	for faixa: int in Aranhas.FAIXAS:
		var q := int(_pl.loot.get("teia_%d" % faixa, 0))
		if q == 0:
			continue
		algum = true
		var da: int = q / Aranhas.TEIAS_POR_TECIDO
		var pode: bool = da > 0 and _pl.nivel_de("alfaiataria") >= faixa
		_linha(lista, "%s (nível %d)\n%d teias · %d por tecido" % [Aranhas.nome_tecido(faixa), faixa, q, Aranhas.TEIAS_POR_TECIDO],
			[["Tecer 1", _tr(5.0, func(): return Aranhas.tecer(_pl, faixa, 1)), pode], ["Tudo (%d)" % da, _tr(5.0 * da, func(): return Aranhas.tecer(_pl, faixa, da)), pode]])
	if not algum:
		lista.add_child(UiKit.label("Você não tem teias. Elas vêm do criadouro, a oeste da cidade.", 13))


func _corte(lista: VBoxContainer) -> void:
	var faixa: int = Aranhas.faixa_do_conjunto(_ordem)
	var mat: Array = _pl.Series.MATERIAIS[_ordem - 1]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for passo in [-5, -1]:
		h.add_child(UiKit.button("‹" if passo == -1 else "«", _mudar.bind(passo), 16))
	var t := UiKit.label("Conjunto %d · %s\níveis %d a %d · tecido: %s" % [_ordem, mat[0], (_ordem - 1) * 10 + 1, _ordem * 10, Aranhas.nome_tecido(faixa)], 14, mat[2])
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(t)
	for passo in [1, 5]:
		h.add_child(UiKit.button("›" if passo == 1 else "»", _mudar.bind(passo), 16))
	lista.add_child(h)
	for peca: Array in Aranhas.PECAS:
		var por_que: String = Aranhas.falta_peca(_pl, _ordem, peca)
		var texto := "%s: %d × %s" % [peca[1], int(peca[2]), Aranhas.nome_tecido(faixa)]
		if por_que != "":
			texto += "\nfalta: " + por_que
		_linha(lista, texto, [["Cortar", _tr(float(Series_.nivel_confeccao(_ordem, str(peca[0]))), func(): return Aranhas.cortar(_pl, _ordem, peca)), por_que == ""]])


func _forja(lista: VBoxContainer) -> void:
	var metais: Dictionary = Ferraria.Rocha.metais()
	var algum := false
	for id: String in metais:
		var m: Dictionary = metais[id]
		var tem := int(_pl.loot.get("min_" + id, 0))
		if tem == 0 and int(_pl.loot.get("lingote_" + id, 0)) == 0:
			continue
		algum = true
		var da: int = Ferraria.lingotes_possiveis(_pl, id)
		var pode: bool = da > 0 and _pl.nivel_de("ferraria") >= int(m.nivel)
		_linha(lista, "%s (nível %d)\n%d minérios · %d por lingote · 5 s cada · %d lingotes guardados" % [m.nome, int(m.nivel), tem, Ferraria.minerio_por_lingote(m), int(_pl.loot.get("lingote_" + id, 0))],
			[["Fundir 1 (5 s)", _tr(5.0, func(): return Ferraria.fundir(_pl, id, 1)), pode], ["Tudo (%d · %d s)" % [da, 5 * da], _serie.bind(da, 5.0, func(): return Ferraria.fundir(_pl, id, 1)), pode]])
	if not algum:
		lista.add_child(UiKit.label("Você não tem minérios. Compre uma picareta com o Borin e minere rochas pelo mapa.", 13))


func _bigorna(lista: VBoxContainer) -> void:
	var metal: String = Ferraria.metal_do_conjunto(_ordem)
	var mat: Array = _pl.Series.MATERIAIS[_ordem - 1]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for passo in [-5, -1]:
		h.add_child(UiKit.button("‹" if passo == -1 else "«", _mudar.bind(passo), 16))
	var t := UiKit.label("Conjunto %d · %s\níveis %d a %d · metal: %s" % [_ordem, mat[0], (_ordem - 1) * 10 + 1, _ordem * 10, Ferraria.Rocha.metais()[metal].nome], 14, mat[2])
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(t)
	for passo in [1, 5]:
		h.add_child(UiKit.button("›" if passo == 1 else "»", _mudar.bind(passo), 16))
	lista.add_child(h)
	for peca: Array in Ferraria.PECAS:
		var por_que: String = Ferraria.falta(_pl, _ordem, peca)
		var texto := "%s: %d lingotes + %d × %s" % [peca[1], int(peca[2]), Ferraria.ACABAMENTOS, Loot.nome(str(Ferraria.FAIXAS[metal][2]))]
		if por_que != "":
			texto += "\nfalta: " + por_que
		_linha(lista, texto, [["Forjar", _tr(float(Series_.nivel_confeccao(_ordem, str(peca[0]))), func(): return Ferraria.forjar(_pl, _ordem, peca)), por_que == ""]])
	var falta_v: String = Ferraria.falta_varinha(_pl, _ordem)
	var tv := "Varinha de metal (sem pedra): %d lingotes de %s. A Aveline junta com a pedra." % [Ferraria.CORPO_LINGOTES, Ferraria.Rocha.metais()[metal].nome]
	if falta_v != "":
		tv += "\nfalta: " + falta_v
	_linha(lista, tv, [["Forjar", _tr(5.0, func(): return Ferraria.varinha(_pl, _ordem)), falta_v == ""]])


func _marcenaria(lista: VBoxContainer) -> void:
	var madeira := Marcenaria.madeira_do_conjunto(_ordem)
	var mat: Array = _pl.Series.MATERIAIS[_ordem - 1]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for passo in [-5, -1]:
		h.add_child(UiKit.button("‹" if passo == -1 else "«", _mudar.bind(passo), 16))
	var t := UiKit.label("Varinha do conjunto %d · %s\nníveis %d a %d · madeira: %s" % [_ordem, mat[0], (_ordem - 1) * 10 + 1, _ordem * 10, Marcenaria.Rocha.madeiras()[madeira].nome], 14, mat[2])
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(t)
	for passo in [1, 5]:
		h.add_child(UiKit.button("›" if passo == 1 else "»", _mudar.bind(passo), 16))
	lista.add_child(h)
	var por_que: String = Marcenaria.falta_corpo(_pl, _ordem)
	var texto := "Varinha de madeira (sem pedra): %d toras. A Aveline junta com a pedra e encanta." % Marcenaria.TORAS
	if por_que != "":
		texto += "\nfalta: " + por_que
	var vezes: int = int(_pl.loot.get("tora_" + madeira, 0)) / Marcenaria.TORAS
	_linha(lista, texto, [["Serrar (5 s)", _tr(5.0, func(): return Marcenaria.serrar(_pl, _ordem)), por_que == ""], ["Tudo (%d)" % vezes, _serie.bind(vezes, 5.0, func(): return Marcenaria.serrar(_pl, _ordem), "Varinha"), por_que == "" and vezes > 1]])
	lista.add_child(UiKit.label("Toras: %d de %s" % [int(_pl.loot.get("tora_" + madeira, 0)), Marcenaria.Rocha.madeiras()[madeira].nome], 13, UiKit.DIM))


## Casa da Aveline: junta o corpo da varinha (madeira ou metal) com a pedra e grava runas.
func _uniao(lista: VBoxContainer) -> void:
	if elemento == "" or not Spellbook.ELEMENTS.has(elemento):
		elemento = "fogo"
	if not _pl.ferramentas.has(Marcenaria.AULA):
		lista.add_child(UiKit.label("Peça a aula de junção à Aveline, a Druida (é de graça). Ela ensina a juntar a varinha com a pedra e a encantá-la.", 14))
		return
	var mat: Array = _pl.Series.MATERIAIS[_ordem - 1]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for passo in [-5, -1]:
		h.add_child(UiKit.button("‹" if passo == -1 else "«", _mudar.bind(passo), 16))
	var t := UiKit.label("Cajado do conjunto %d · %s\nníveis %d a %d" % [_ordem, mat[0], (_ordem - 1) * 10 + 1, _ordem * 10], 14, mat[2])
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(t)
	for passo in [1, 5]:
		h.add_child(UiKit.button("›" if passo == 1 else "»", _mudar.bind(passo), 16))
	lista.add_child(h)
	for tipo_c in ["madeira", "metal"]:
		var por_que: String = Marcenaria.falta(_pl, _ordem, tipo_c)
		var texto := "Juntar: %s + %s" % [Loot.nome(Marcenaria.corpo_id(_ordem, tipo_c)), Loot.nome("foco_" + Joalheria.metal(_ordem))]
		if por_que != "":
			texto += "\nfalta: " + por_que
		_linha(lista, texto, [["Juntar", _tr(float(Series_.nivel_confeccao(_ordem, "cajado")), func(): return Marcenaria.fazer(_pl, _ordem, tipo_c)), por_que == ""]])
	lista.add_child(UiKit.sep())
	lista.add_child(UiKit.label("Encantar: escolha o elemento da runa (toque para trocar)", 13, Color(1, 0.85, 0.35)))
	var els: Array = Runas.ELEMENTOS
	lista.add_child(UiKit.button("Elemento: " + str(Spellbook.ELEMENTS[elemento].nome), func():
		elemento = els[(els.find(elemento) + 1) % els.size()]
		_render(""), 13))
	_pedra(lista)


func _joalheria(lista: VBoxContainer) -> void:
	var metal := Joalheria.metal(_ordem)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for passo in [-5, -1]:
		h.add_child(UiKit.button("‹" if passo == -1 else "«", _mudar.bind(passo), 16))
	var t := UiKit.label("Joias dos níveis %d a %d\n2 lingotes de %s (tem %d)" % [(_ordem - 1) * 10 + 1, _ordem * 10, metal, int(_pl.loot.get("lingote_" + metal, 0))], 14)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(t)
	for passo in [1, 5]:
		h.add_child(UiKit.button("›" if passo == 1 else "»", _mudar.bind(passo), 16))
	lista.add_child(h)
	var minhas: Array = Joalheria.GEMAS.keys().filter(func(g): return int(_pl.loot.get("gema_" + g, 0)) > 0)
	if minhas.is_empty():
		lista.add_child(UiKit.label("Você não tem gemas. Elas caem de monstros (raramente) e de chefes (sempre).", 13))
		return
	if not minhas.has(_segunda):
		_segunda = ""
	var rot := "2ª gema do colar: %s" % (Joalheria.GEMAS[_segunda][0] if _segunda != "" else "nenhuma")
	lista.add_child(UiKit.button(rot, _trocar_segunda.bind(minhas), 13))
	for g: String in minhas:
		var d: Array = Joalheria.GEMAS[g]
		var colar: Array = [g] if _segunda == "" else [g, _segunda]
		var falta_a: String = Joalheria.falta(_pl, _ordem, [g])
		var falta_c: String = Joalheria.falta(_pl, _ordem, colar, true)
		var txt := "%s (%d) · +%d%% de %s" % [d[0], int(_pl.loot.get("gema_" + g, 0)), int(round(float(d[4]) * 100.0)), " e ".join(PackedStringArray(d[3]))]
		if falta_a != "":
			txt += "\nfalta: " + falta_a
		_linha(lista, txt, [["Anel", _tr(float(Series_.nivel_confeccao(_ordem, "anel")), func(): return Joalheria.criar(_pl, _ordem, false, [g])), falta_a == ""],
			["Colar", _tr(float(Series_.nivel_confeccao(_ordem, "amuleto")), func(): return Joalheria.criar(_pl, _ordem, true, colar)), falta_c == ""],
			["Foco", _tr(float(Series_.nivel_confeccao(_ordem, "foco")), func(): return Joalheria.criar_foco(_pl, _ordem, g)), Joalheria.falta_foco(_pl, _ordem, g) == ""]])
		var n_g := int(_pl.loot.get("gema_" + g, 0))
		var n_l := int(_pl.loot.get("lingote_" + metal, 0))
		var n_a := mini(n_g, n_l / Joalheria.LINGOTES)
		var n_c := mini(n_g / colar.count(g), n_l / Joalheria.LINGOTES)
		if colar.size() > 1:
			n_c = mini(n_c, int(_pl.loot.get("gema_" + _segunda, 0)))
		var n_f := mini(n_g, n_l)
		var t_a := float(Series_.nivel_confeccao(_ordem, "anel"))
		var t_c := float(Series_.nivel_confeccao(_ordem, "amuleto"))
		var t_f := float(Series_.nivel_confeccao(_ordem, "foco"))
		_linha(lista, "   Fazer tudo com %s" % d[0], [["Anéis (%d)" % n_a, _serie.bind(n_a, t_a, func(): return Joalheria.criar(_pl, _ordem, false, [g]), "Anel"), falta_a == "" and n_a > 1],
			["Colares (%d)" % n_c, _serie.bind(n_c, t_c, func(): return Joalheria.criar(_pl, _ordem, true, colar), "Colar"), falta_c == "" and n_c > 1],
			["Focos (%d)" % n_f, _serie.bind(n_f, t_f, func(): return Joalheria.criar_foco(_pl, _ordem, g), "Foco"), Joalheria.falta_foco(_pl, _ordem, g) == "" and n_f > 1]])


func _trocar_segunda(minhas: Array) -> void:
	var opcoes: Array = [""] + minhas
	_segunda = opcoes[(opcoes.find(_segunda) + 1) % opcoes.size()]
	_render("")


func _mudar(passo: int) -> void:
	_ordem = clampi(_ordem + passo, 1, 50)
	_render("")


## O personagem trabalha um instante (martelo desenhado) e então o resultado sai.
## Tempo de trabalho: lingote 5 s cada; item 1 s por nível dele (nível 50 = 50 s). O resultado só
## sai no fim; fechar o painel ou sair de perto cancela sem gastar nada.
func _tr(segundos: float, fazer: Callable) -> Callable:
	return _trabalhar.bind(fazer, segundos)


var _trabalho := 0  # número do trabalho em curso (para cancelar)
var _barra: ProgressBar
var _barra_txt: Label


func _trabalhar(fazer: Callable, segundos := 1.0) -> void:
	if _ocupado:
		return
	_ocupado = true
	_trabalho += 1
	var meu := _trabalho
	segundos = 0.0 if Rules.craft_instantaneo else maxf(segundos, 1.0)
	_pl.facing = Iso.dir_from_vector(global_position - _pl.global_position)
	_render_ocupado(segundos)
	var t := 0.0
	var prox_golpe := 0.0
	var prox_fx := 0.0
	while t < segundos:
		await get_tree().process_frame
		if meu != _trabalho or _painel == null or not is_instance_valid(_pl):
			_ocupado = false
			if is_instance_valid(_pl) and CharacterVisual.FERRAMENTAS.has(_pl.anim):
				_pl.play_action("idle", 0.0)
			return  # cancelado
		var dt := get_process_delta_time()
		t += dt
		prox_golpe -= dt
		prox_fx -= dt
		if prox_golpe <= 0.0:
			# forja, bigorna, joalheria, marcenaria e pedras: o golpe de martelo; o resto, o gesto de trabalho
			prox_golpe = 0.4
			_pl.play_action("forge" if tipo in ["forja", "bigorna", "joalheria", "marcenaria", "runa", "uniao"] else "cast", 0.55)
		if _barra != null and is_instance_valid(_barra):
			_barra.value = t / segundos
			_barra_txt.text = "Trabalhando... %d s" % int(ceil(segundos - t))
	_ocupado = false
	if CharacterVisual.FERRAMENTAS.has(_pl.anim):
		_pl.play_action("idle", 0.0)  # guarda o martelo
	_render(str(fazer.call()))


## Vários de uma vez (lingotes): cada unidade leva `cada` segundos e sai pronta uma a uma, somando
## no total. Fechar o painel ou sair de perto para; o que já saiu fica com você.
func _serie(quantos: int, cada: float, um: Callable, rotulo := "Lingote") -> void:
	if _ocupado or quantos < 1:
		return
	if Rules.craft_instantaneo:
		cada = 0.0
	_ocupado = true
	_trabalho += 1
	var meu := _trabalho
	_pl.facing = Iso.dir_from_vector(global_position - _pl.global_position)
	_render_ocupado(cada)
	var feitos := 0
	var ultimo := ""
	var parou := false
	for i in quantos:
		var t := 0.0
		var prox_golpe := 0.0
		while t < cada:
			await get_tree().process_frame
			if meu != _trabalho or _painel == null or not is_instance_valid(_pl):
				_ocupado = false
				if is_instance_valid(_pl) and CharacterVisual.FERRAMENTAS.has(_pl.anim):
					_pl.play_action("idle", 0.0)
				return
			var dt := get_process_delta_time()
			t += dt
			prox_golpe -= dt
			if prox_golpe <= 0.0:
				prox_golpe = 0.4
				_pl.play_action("forge" if tipo in ["forja", "bigorna", "joalheria", "marcenaria", "runa", "uniao"] else "cast", 0.55)
			if _barra != null and is_instance_valid(_barra):
				_barra.value = t / cada
				_barra_txt.text = "%s %d de %d · %d s · prontos: %d de %d" % [rotulo, i + 1, quantos, int(ceil(cada - t)), feitos, quantos]
		ultimo = str(um.call())
		if ultimo.begins_with("Falta") or ultimo.begins_with("Sem espaço") or ultimo.contains("pede"):
			parou = true
			break
		feitos += 1
	_ocupado = false
	if CharacterVisual.FERRAMENTAS.has(_pl.anim):
		_pl.play_action("idle", 0.0)
	_render("%d de %d prontos." % [feitos, quantos] + (" " + ultimo if parou else ""))


## Painel com a barra de tempo enquanto trabalha.
func _render_ocupado(segundos: float) -> void:
	_render("")
	_barra = ProgressBar.new()
	_barra.max_value = 1.0
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(0, 18)
	_col.add_child(_barra)
	_col.move_child(_barra, 2)
	_barra_txt = UiKit.label("Trabalhando... %d s" % int(ceil(segundos)), 13, Color(0.8, 0.95, 0.8))
	_col.add_child(_barra_txt)
	_col.move_child(_barra_txt, 3)


class Martelo extends Node2D:
	var lado := 1.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t >= 1.0:
			queue_free()

	func _draw() -> void:
		var mao := Vector2(13.0 * lado, -52)
		var f := fmod(_t, 0.5) / 0.5
		var ang := lerpf(0.2, -2.0, f / 0.65) if f < 0.65 else lerpf(-2.0, 0.5, (f - 0.65) / 0.2)
		var dir := Vector2(cos(ang) * lado, sin(minf(ang, 0.5)))
		var ponta := mao + dir * 24.0
		var n := dir.orthogonal()
		draw_line(mao - dir * 4.0, ponta, Color(0.55, 0.37, 0.18), 3.2)
		draw_colored_polygon(PackedVector2Array([ponta + n * 9 - dir * 5, ponta + n * 9 + dir * 5, ponta + dir * 5, ponta - dir * 5]), Color(0.68, 0.7, 0.76))
		draw_colored_polygon(PackedVector2Array([ponta - dir * 5, ponta + dir * 5, ponta - n * 9 + dir * 5, ponta - n * 9 - dir * 5]), Color(0.4, 0.42, 0.48))
		if f > 0.82:
			var alvo := Vector2(30.0 * lado, -30)
			for i in 6:
				var v := Vector2.from_angle(-PI * 0.5 + (i - 2.5) * 0.5) * (8.0 + (f - 0.82) * 90.0)
				draw_line(alvo + v * 0.5, alvo + v, Color(1.0, 0.75, 0.3, 1.0 - (f - 0.82) * 5.0), 1.6)
