extends HBoxContainer
## Vitrine das lojas, das vendas e das recompensas: categorias em cima, itens em grade e, ao lado, o detalhe do escolhido
## com a comparação com o que está vestido e os botões. Clique duplo faz a primeira ação. Sem class_name: quem usa faz preload.
##
## Receitas trazem também `precisa` [[material, quantos, nome?, tem?, no baú?]] e `apagado` (ainda não dá).
## Cada entrada: {id, nome, grupo, preco, item | loot + q | pot + q | arte (+ arte_cor), texto, aviso, acoes: [[rótulo, chamada, principal, liberado]]}

const Posses := preload("res://scripts/game/posses.gd")
const LADO := 54.0
var entradas: Array = []
var player: Player
## guarda a escolha e a categoria entre uma compra e outra (o painel é refeito a cada negócio)
var memoria := {}
var vazio := "Nada por aqui."
## No leilão só vale o ouro que está com o personagem.
var so_mochila := false
## Sem campo de busca e em seções, uma por grupo, com tudo à mostra (o baú de casa).
var em_secoes := false
const POR_QUADRO := 150      # com muita coisa, a grade enche aos poucos em vez de travar a tela
const COM_BUSCA := 36

var _grade: VBoxContainer
var _enche := 0              # qual enchimento está valendo
var _detalhe: VBoxContainer
var _filtros: HFlowContainer


func montar(lista: Array, p: Player, mem: Dictionary) -> Control:
	entradas = lista
	player = p
	memoria = mem
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var esq := VBoxContainer.new()
	esq.add_theme_constant_override("separation", 6)
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(esq)
	_filtros = HFlowContainer.new()
	_filtros.add_theme_constant_override("h_separation", 4)
	_filtros.add_theme_constant_override("v_separation", 4)
	esq.add_child(_filtros)
	if em_secoes:
		memoria.erase("busca")
	elif entradas.size() > COM_BUSCA or str(memoria.get("busca", "")) != "":
		var le := LineEdit.new()
		le.placeholder_text = "Buscar pelo nome..."
		le.text = str(memoria.get("busca", ""))
		le.clear_button_enabled = true
		le.add_theme_font_size_override("font_size", UiKit.fs(13))
		le.add_theme_stylebox_override("normal", UiKit.inner(Color(UiKit.POCO, 0.95), UiKit.FIO, 4, 6))
		le.add_theme_stylebox_override("focus", UiKit.inner(Color(0, 0, 0, 0), UiKit.FIO_LUZ, 4, 6))
		le.text_changed.connect(func(t: String):
			memoria.busca = t
			_encher())
		esq.add_child(le)
	var rol := ScrollContainer.new()
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rol.custom_minimum_size = Vector2(0, 120)
	esq.add_child(rol)
	_grade = VBoxContainer.new()
	_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grade.add_theme_constant_override("separation", 6)
	rol.add_child(_grade)
	var ficha := PanelContainer.new()
	ficha.add_theme_stylebox_override("panel", UiKit.quadro(16.0))
	ficha.custom_minimum_size = Vector2(262, 0)
	ficha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(ficha)
	_detalhe = VBoxContainer.new()
	_detalhe.add_theme_constant_override("separation", 5)
	ficha.add_child(_detalhe)
	_montar_filtros()
	_encher()
	return self


func _montar_filtros() -> void:
	var grupos := []
	for e in entradas:
		if not grupos.has(str(e.get("grupo", ""))):
			grupos.append(str(e.get("grupo", "")))
	if grupos.size() < 2:
		memoria.erase("grupo")
		return
	if not grupos.has(str(memoria.get("grupo", ""))):
		memoria.grupo = ""
	for g: String in [""] + grupos.filter(func(x): return x != ""):
		var b := Button.new()
		b.text = "Tudo" if g == "" else g
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", UiKit.fs(12))
		b.set_meta("grupo", g)
		b.pressed.connect(func():
			memoria.grupo = g
			_encher())
		_filtros.add_child(b)


func _pintar_filtros() -> void:
	for b: Button in _filtros.get_children():
		var on: bool = str(b.get_meta("grupo")) == str(memoria.get("grupo", ""))
		b.set_pressed_no_signal(on)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, UiKit.inner(UiKit.APERTO if on else Color(UiKit.NOITE2, 0.9), UiKit.FIO_LUZ if on else UiKit.FIO, 4, 5))
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, UiKit.TEXTO if on else UiKit.TEXTO)


func _visiveis() -> Array:
	var g := str(memoria.get("grupo", ""))
	var b := str(memoria.get("busca", "")).strip_edges().to_lower()
	if g == "" and b == "":
		return entradas
	return entradas.filter(func(e): return (g == "" or str(e.get("grupo", "")) == g) and (b == "" or str(e.nome).to_lower().contains(b)))


func _encher() -> void:
	_pintar_filtros()
	for c in _grade.get_children():
		c.queue_free()
	var lista := _visiveis()
	if lista.is_empty():
		var l := UiKit.label(vazio, 14, UiKit.DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 260
		_grade.add_child(l)
		_mostrar({})
		return
	if not lista.any(func(e): return str(e.id) == str(memoria.get("sel", ""))):
		memoria.sel = str(lista[0].id)
	_por_celulas(lista)
	_mostrar(lista.filter(func(e): return str(e.id) == str(memoria.sel))[0])


## Põe as células na grade; o que passa do primeiro punhado entra nos quadros seguintes.
func _por_celulas(lista: Array) -> void:
	_enche += 1
	var minha := _enche
	var grupo := "?"
	var fila: HFlowContainer
	for i in lista.size():
		if i > 0 and i % POR_QUADRO == 0:
			await get_tree().process_frame
			if not is_inside_tree() or minha != _enche:
				return
		var g := str(lista[i].get("grupo", "")) if em_secoes else ""
		if fila == null or g != grupo:
			grupo = g
			if em_secoes and g != "":
				_grade.add_child(UiKit.label("%s  (%d)" % [g, lista.filter(func(e): return str(e.get("grupo", "")) == g).size()], 14, UiKit.TITULO))
			fila = HFlowContainer.new()
			fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fila.add_theme_constant_override("h_separation", 6)
			fila.add_theme_constant_override("v_separation", 6)
			_grade.add_child(fila)
		fila.add_child(_celula(lista[i]))


## Todas as células da grade.
func celulas() -> Array:
	var out := []
	for f in _grade.get_children():
		if f is HFlowContainer:
			out.append_array(f.get_children())
	return out


static func espaco(e: Dictionary, lado: float) -> Control:
	if e.has("arte"):
		var t := TextureRect.new()
		t.texture = e.arte
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(lado, lado)
		t.modulate = e.get("arte_cor", Color.WHITE)
		return t
	var s := ItemSlot.new()
	s.custom_minimum_size = Vector2(lado, lado)
	if e.has("item"):
		s.set_item(e.item, e.item.slot)
	elif e.has("mochila"):
		s.set_mochila(int(e.mochila))
	elif e.has("pot"):
		s.set_potion(str(e.pot), int(e.get("q", 1)))
	else:
		s.set_loot(str(e.get("loot", "")), int(e.get("q", 1)))
	return s


func _celula(e: Dictionary) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	var s := espaco(e, LADO)
	if s is ItemSlot:
		s.selected = str(e.id) == str(memoria.get("sel", ""))
	s.tooltip_text = str(e.nome)
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.gui_input.connect(_toque.bind(e))
	s.set_meta("foco_clique", true)
	s.set_meta("entrada", str(e.id))
	if e.has("item") and player != null and player.level < int(e.item.level_req):
		s.modulate = Color(0.75, 0.45, 0.42)
	elif bool(e.get("apagado", false)):
		s.modulate *= Color(0.5, 0.47, 0.45)
	elif bool(e.get("feito", false)):
		s.modulate = Color(0.5, 0.5, 0.5)
	if str(e.get("grupo", "")) == "No baú":  # guardado em casa: leva a figura do baú no canto
		var b := TextureRect.new()
		b.texture = preload("res://assets/objetos/mov_bau.png")
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.size = Vector2(24, 22)
		b.position = Vector2(2, 2)
		b.modulate = Color(2.0, 1.85, 1.6)  # a figura é escura demais nesse tamanho
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(b)
	v.add_child(s)
	var p := int(e.get("preco", -1))
	var l := UiKit.label(curto(p) if p >= 0 else str(e.get("rotulo", "")), 11, UiKit.MOEDA if player == null or bool(e.get("venda", false)) or _ouro() >= p else Color(1, 0.42, 0.34))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = LADO
	v.add_child(l)
	return v


func _ouro() -> int:
	return player.gold if so_mochila else Posses.ouro(player)


## 1200 vira 1.200 e 2500000 vira 2,5 mi.
static func curto(n: int) -> String:
	if n >= 1000000:
		return ("%.1f mi" % (n / 1000000.0)).replace(".", ",")
	return milhar(n)


static func milhar(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + out


func _toque(ev: InputEvent, e: Dictionary) -> void:
	var b := ev as InputEventMouseButton
	if b == null or not b.pressed or b.button_index != MOUSE_BUTTON_LEFT:
		return
	if b.double_click and not (e.get("acoes", []) as Array).is_empty():
		var a: Array = e.acoes[0]
		if a.size() < 4 or bool(a[3]):
			a[1].call()
		return
	escolher(str(e.id))


func escolher(id: String) -> void:
	memoria.sel = id
	for c in celulas():
		if c.get_child_count() > 0 and c.get_child(0) is ItemSlot:
			var s: ItemSlot = c.get_child(0)
			s.selected = str(s.get_meta("entrada", "")) == id
			s.queue_redraw()
	for e in entradas:
		if str(e.id) == id:
			_mostrar(e)


func _linha(t: String, tam: int, cor: Color) -> void:
	if t == "":
		return
	var l := UiKit.label(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 200
	_detalhe.add_child(l)


func _mostrar(e: Dictionary) -> void:
	for c in _detalhe.get_children():
		c.queue_free()
	if e.is_empty():
		return
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	var ic := espaco(e, 72)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var cor := UiKit.TITULO
	if ic is ItemSlot and e.has("item"):
		cor = (ic as ItemSlot)._rarity().lerp(Color.WHITE, 0.25)
	var nome := UiKit.label(str(e.nome), 16, cor, true)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nome)
	if e.has("item"):
		var it: EquipmentItem = e.item
		var baixo: bool = player != null and player.level < it.level_req
		v.add_child(UiKit.label("%s  ·  nível %d" % [EquipSlot.slot_name(it.slot), it.level_req], 12, Color(1, 0.4, 0.34) if baixo else UiKit.DIM))
	topo.add_child(v)
	_detalhe.add_child(topo)
	_detalhe.add_child(UiKit.divisor())
	var rol := ScrollContainer.new()
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var corpo := VBoxContainer.new()
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 3)
	rol.add_child(corpo)
	_detalhe.add_child(rol)
	var receita: bool = not (e.get("precisa", []) as Array).is_empty()
	if receita:
		_precisa(corpo, e.precisa)
	if e.has("item") and not receita:
		_atributos(corpo, e.item, bool(e.get("venda", false)))
	for par in [[str(e.get("texto", "")), UiKit.TEXTO], [str(e.get("aviso", "")), UiKit.AVISO]]:
		if par[0] != "":
			var l := UiKit.label(par[0], 13, par[1])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			corpo.add_child(l)
	if e.has("item") and receita:  # na receita, os materiais vêm antes dos atributos
		corpo.add_child(UiKit.divisor())
		_atributos(corpo, e.item, bool(e.get("venda", false)))
	var p := int(e.get("preco", -1))
	if p >= 0:
		var falta: bool = not bool(e.get("venda", false)) and player != null and _ouro() < p
		_linha((str(e.get("prefixo", "Pago")) + " %s de ouro" if bool(e.get("venda", false)) else "%s de ouro") % milhar(p) + (" cada" if bool(e.get("cada", false)) else "") + (" (faltam %s)" % milhar(p - _ouro()) if falta else (" (%s do baú)" % milhar(p - player.gold) if not bool(e.get("venda", false)) and player != null and player.gold < p else "")), 14, Color(1, 0.42, 0.34) if falta else UiKit.MOEDA)
	var bts := HFlowContainer.new()
	bts.add_theme_constant_override("h_separation", 5)
	bts.add_theme_constant_override("v_separation", 5)
	for a: Array in e.get("acoes", []):
		var b := UiKit.botao(str(a[0]), a[1], 13, a.size() > 2 and bool(a[2]))
		b.disabled = a.size() > 3 and not bool(a[3])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bts.add_child(b)
	_detalhe.add_child(bts)


## Os materiais da receita: figura, nome e quanto você tem do que precisa.
func _precisa(onde: Control, lista: Array) -> void:
	for m: Array in lista:
		var id := str(m[0])
		var quer := int(m[1])
		var tem := int(m[3]) if m.size() > 3 else (Posses.quantos(player, id) if player != null else 0)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		var ic := espaco({"loot": id, "q": 1}, 30)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		var n := UiKit.label(str(m[2]) if m.size() > 2 and str(m[2]) != "" else Loot.nome(id), 13, UiKit.TEXTO)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(n)
		var conta := VBoxContainer.new()
		conta.add_theme_constant_override("separation", -2)
		conta.alignment = BoxContainer.ALIGNMENT_CENTER
		var total := UiKit.label("%s/%d" % [milhar(tem), quer], 14, Color(0.5, 0.95, 0.48) if tem >= quer else Color(1, 0.42, 0.34))
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		conta.add_child(total)
		var bau := int(m[4]) if m.size() > 4 else (Posses.no_bau(id) if player != null and m.size() < 4 else 0)
		if bau > 0:
			var do_bau := UiKit.label("%s no baú" % milhar(bau), 10, UiKit.DIM)
			do_bau.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			conta.add_child(do_bau)
		h.add_child(conta)
		onde.add_child(h)


## Atributos do item, com a diferença para o que está vestido no mesmo espaço.
func _atributos(onde: Control, it: EquipmentItem, venda: bool) -> void:
	var nomes := {"vida": "Vida", "mana": "Mana", "defesa": "Defesa", "magia": "Magias", "ataque": "Ataque", "velocidade": "Velocidade", "espacos": "Espaços"}
	var usado: EquipmentItem = null
	if player != null and not venda:
		usado = player.equipment.get_item(it.slot)
	var chaves := it.stats.keys()
	if usado != null and usado.id != it.id:
		for k in usado.stats:
			if not chaves.has(k):
				chaves.append(k)
	for k in chaves:
		var h := HBoxContainer.new()
		var n := UiKit.label(str(nomes.get(str(k), Rules.skill_name(str(k)))), 13, UiKit.TEXTO)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(UiKit.label("+%d" % int(it.stats.get(k, 0)), 13, UiKit.TEXTO))
		if usado != null and usado.id != it.id:
			var d := int(it.stats.get(k, 0)) - int(usado.stats.get(k, 0))
			var c := UiKit.label("%+d" % d if d != 0 else "=", 12, Color(0.45, 0.95, 0.45) if d > 0 else (Color(1, 0.42, 0.36) if d < 0 else UiKit.DIM))
			c.custom_minimum_size.x = 44
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			h.add_child(c)
		onde.add_child(h)
	if usado != null and usado.id != it.id:
		var u := UiKit.label("Comparado com: %s" % usado.display_name, 11, UiKit.DIM)
		u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		onde.add_child(u)
	if it.detalhes != "":
		var t := UiKit.label(it.detalhes, 12, Color(0.75, 0.68, 0.9))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		onde.add_child(t)
