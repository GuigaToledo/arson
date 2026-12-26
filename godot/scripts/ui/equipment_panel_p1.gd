## Parte 1 de 2 de equipment_panel.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends CanvasLayer

## Personagem e inventário (tecla I ou botão Bolsa), no estilo das fichas de personagem dos ARPGs:
## vitrine com o mago renderizado no meio e os espaços de equipamento dos dois lados, coluna de
## atributos com emblemas à direita e, embaixo, abas com os itens da bolsa, o saque e as poções.
## Fica no meio da tela, livre do joystick e dos botões de ataque; o jogo continua por trás.
## Tocar num espaço de equipamento troca pelo próximo item seu; tocar num item da bolsa equipa;
## tocar num material mostra o nome e o preço no Brann.

## Espaços: coluna da esquerda, coluna da direita e as duas mãos embaixo.
const LEFT := [EquipSlot.Slot.HEAD, EquipSlot.Slot.CHEST, EquipSlot.Slot.HANDS, EquipSlot.Slot.LEGS, EquipSlot.Slot.FEET]
const RIGHT := [EquipSlot.Slot.ACCESSORIES, EquipSlot.Slot.SHOULDERS, EquipSlot.Slot.CAPE]
## Os dois anéis, lado a lado, logo abaixo do amuleto.
const ANEIS := [EquipSlot.Slot.RING_1, EquipSlot.Slot.RING_2]
const HINTS := {0: "elmo", 1: "peito", 2: "ombros", 3: "luvas", 4: "calça", 5: "botas", 6: "capa", 7: "arma", 8: "mão", 9: "colar", 10: "anel", 11: "anel", 12: "mochila"}
const GRID_COLS := 9
const CELL := 36.0

var player: Player
var panel: PanelContainer
var buttons: Dictionary = {}
var loot_slots: Array[ItemSlot] = []
var bag_slots: Array[ItemSlot] = []
var _grade: GridContainer
const Ficha := preload("res://scripts/ui/ficha.gd")
var ficha: ScrollContainer
var _bt_ficha: Button
## O que some quando a ficha completa está aberta.
var _normais: Array[Control] = []
var info_label: Label
var gold_label: Label
var _sel_loot := ""
var _tab := 0
var _tab_btns: Array = []
var _pages: Array = []
var _stats: Control
var _show: Control
const Boneco := preload("res://scripts/ui/boneco.gd")
const Transmog := preload("res://scripts/game/transmog.gd")
var _boneco: Boneco
## Conteúdo da bolsa em ordem: ["pocao", "hp"|"mp", qtd] | ["item", id] | ["saque", id, qtd].
var _bag: Array = []
var _bag_title: Label
var _bag_ids: Array = []
## Camadas dos itens vestidos por cima do mago da vitrine.
var _olhos := {}      # espaço -> botão de mostrar/esconder a peça
var _pl_key := ""


## Espaços livres desenhados depois do último ocupado.
const FOLGA_LIVRES := 50


var _vai_registrar := false


func _grid_page(stack: Control) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var g := GridContainer.new()
	g.columns = GRID_COLS
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	sc.add_child(g)
	stack.add_child(sc)
	return sc


## A bolsa mora na aba Inventário enquanto o menu está nela; soltar() devolve para a janela rápida.
var na_aba := false
var _bt_fechar: Button


func embutir(onde: Control) -> void:
	if na_aba:
		return
	na_aba = true
	_bt_fechar.visible = false
	panel.reparent(onde, false)
	panel.custom_minimum_size = Vector2.ZERO
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.visible = true
	_bt_ficha.visible = false
	_grade_larga(true)
	_lay_show.call_deferred()
	_refresh()


## No menu a bolsa usa a largura e a altura da tela; na janela rápida volta às duas fileiras.
func _grade_larga(sim: bool) -> void:
	_grade.columns = 19 if sim else GRID_COLS
	var pilha: Control = _grade.get_parent().get_parent()
	for c in [pilha, pilha.get_parent()]:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL if sim else Control.SIZE_FILL


func soltar() -> void:
	if not na_aba:
		return
	na_aba = false
	_bt_fechar.visible = true
	_bt_ficha.visible = true
	_grade_larga(false)
	panel.reparent(self, false)
	panel.visible = false
	_place()


func _place() -> void:
	if panel == null or na_aba:
		return
	var vp := get_viewport().get_visible_rect().size
	var r := UiKit.center_rect(vp, Vector2(600, 470))
	panel.position = Vector2(r.position.x, maxf(6.0, r.position.y - 20.0))
	panel.size = Vector2(r.size.x, 0)
	panel.custom_minimum_size = Vector2(r.size.x, 0)


## O personagem como ele está no jogo: corpo, roupa e aparência.
func _fit_portrait() -> void:
	if player == null or _show == null or _boneco == null:
		return
	_boneco.escala = _show.size.y * 0.80 / 96.0
	var key := "%s %s %s %d" % [player.classe, Transmog.ids(player), player.aparencia, int(_show.size.y)]
	if key != _pl_key:
		_pl_key = key
		_boneco.mostrar(player.classe, Transmog.ids(player), player.aparencia)
	for slot: int in _olhos:
		(_olhos[slot] as Control).visible = player.equipment.get_item(slot) != null
		(_olhos[slot] as Control).queue_redraw()


## Olhinho no canto do espaço: mostra ou esconde a peça no corpo, sem tirar os atributos.
func _olho(slot: int) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(21, -3)
	b.size = Vector2(20, 17)
	b.tooltip_text = "Mostrar ou esconder no personagem. Os atributos continuam valendo."
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.draw.connect(func():
		var fora: bool = player != null and Aparencia.escondida(player.aparencia, slot)
		var cor := Color(1.0, 0.50, 0.42) if fora else (Color.WHITE if b.is_hovered() else Color(0.82, 0.86, 1.0, 0.9))
		var c := b.size * 0.5
		b.draw_style_box(UiKit.inner(Color(0.03, 0.03, 0.08, 0.88), Color(cor, 0.55), 5, 0), Rect2(Vector2(1, 1), b.size - Vector2(2, 2)))
		var alto := PackedVector2Array()
		var baixo := PackedVector2Array()
		for i in 9:
			var x := i / 8.0 * 2.0 - 1.0
			alto.append(c + Vector2(x * 6.0, -3.6 * (1.0 - x * x)))
			baixo.append(c + Vector2(x * 6.0, 3.6 * (1.0 - x * x)))
		b.draw_polyline(alto, cor, 1.3, true)
		b.draw_polyline(baixo, cor, 1.3, true)
		b.draw_circle(c, 1.9, cor)
		if fora:
			b.draw_line(c + Vector2(-6, 5), c + Vector2(6, -5), cor, 1.8, true))
	b.pressed.connect(func():
		var sim := not Aparencia.escondida(player.aparencia, slot)
		player.aparencia = Aparencia.esconder(player.aparencia, slot, sim)
		Aparencia.aplicar(player.visual, player.aparencia)
		player.save()
		info_label.text = "%s %s. Os atributos continuam valendo." % [EquipSlot.slot_name(slot), "não aparece mais no personagem" if sim else "aparece de novo"]
		_fit_portrait())
	_olhos[slot] = b
	return b


## Espaços em volta do mago: 5 à esquerda; à direita a mochila, o amuleto, os dois anéis, os
## ombros e a capa; as mãos nos cantos de baixo.
func _lay_show() -> void:
	var w := _show.size.x
	var h := _show.size.y
	var step := (h - 4.0) / 6.0
	for i in LEFT.size():
		(buttons[LEFT[i]] as Control).position = Vector2(5, 2 + i * step)
	for i in RIGHT.size():
		# amuleto na segunda linha; ombros e capa descem uma por causa dos anéis
		(buttons[RIGHT[i]] as Control).position = Vector2(w - 44, 2 + (i + 1 if i == 0 else i + 2) * step)
	for i in ANEIS.size():
		(buttons[ANEIS[i]] as Control).position = Vector2(w - 84 + i * 40, 2 + 2 * step)
	(buttons[EquipSlot.Slot.MAIN_HAND] as Control).position = Vector2(5, 2 + 5 * step)
	(buttons[EquipSlot.Slot.OFF_HAND] as Control).position = Vector2(w - 44, 2 + 5 * step)
	(buttons[EquipSlot.Slot.BACKPACK] as Control).position = Vector2(w - 44, 2)      # em cima do amuleto
	_fit_portrait()


func _draw_show(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	# chão iluminado embaixo do mago e moldura
	ElemArt.circle(c, Vector2(w * 0.5, h * 0.86), w * 0.22, Color(UiKit.ARCANO, 0.10))
	var cls: Color = MageClass.info(player.classe).cor if player else Color(1, 0.7, 0.4)
	ElemArt.circle(c, Vector2(w * 0.5, h * 0.45), w * 0.3, Color(cls, 0.06))
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0, 0, 0, 0.9), false, 3.0)
	c.draw_rect(Rect2(Vector2(2, 2), c.size - Vector2(4, 4)), Color(UiKit.FIO, 0.8), false, 1.0)


## Nome e valor: em duas linhas se couber, senão na mesma linha (valor à direita).
func _row(c: Control, font: Font, y: float, step: float, nome: String, val: String, col: Color) -> void:
	var w := c.size.x
	if step >= 31.0:
		c.draw_string(font, Vector2(42, y + 5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
		c.draw_string(font, Vector2(42, y + 20), val, HORIZONTAL_ALIGNMENT_LEFT, w - 46, 14, Color(0.95, 0.92, 0.86))
	else:
		c.draw_string(font, Vector2(40, y + 14), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
		c.draw_string(font, Vector2(40, y + 14), val, HORIZONTAL_ALIGNMENT_RIGHT, w - 48, 13, Color(0.95, 0.92, 0.86))


func _emblem(c: Control, p: Vector2, k: String, col: Color) -> void:
	ElemArt.circle(c, p, 12, Color(0, 0, 0, 0.6))
	ElemArt.arc(c, p, 12, 0, TAU, 24, UiKit.FIO_LUZ, 1.5)
	var cc := col.lightened(0.1)
	match k:
		"poder":
			ElemArt.star(c, p, 8, cc, PI / 8.0)
		"defesa":
			var pts := PackedVector2Array([p + Vector2(-6, -6), p + Vector2(6, -6), p + Vector2(6, 1), p + Vector2(0, 7), p + Vector2(-6, 1)])
			ElemArt.poly(c, pts, cc)
			c.draw_rect(Rect2(p + Vector2(-1, -4), Vector2(2, 8)), Color(0.15, 0.15, 0.18))
			c.draw_rect(Rect2(p + Vector2(-4, -2), Vector2(8, 2)), Color(0.15, 0.15, 0.18))
		"vida":
			ElemArt.circle(c, p + Vector2(-3, -2), 3.8, cc)
			ElemArt.circle(c, p + Vector2(3, -2), 3.8, cc)
			ElemArt.poly(c, PackedVector2Array([p + Vector2(-6.6, -1), p + Vector2(6.6, -1), p + Vector2(0, 7)]), cc)
		"mana":
			SpellTree._tear(c, p + Vector2(0, -1), 7, cc)


func _ctext(c: Control, font: Font, p: Vector2, s: String, fs: int, col: Color) -> void:
	var tw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(font, p - Vector2(tw * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Coluna de atributos: faixa com o nível e emblemas redondos.
func _draw_stats() -> void:
	if player == null:
		return
	var c := _stats
	var font := ThemeDB.fallback_font
	var w := c.size.x
	var h := c.size.y
	var sb := UiKit.inner(Color(0.07, 0.09, 0.09), Color(0.32, 0.36, 0.34), 4, 0)
	c.draw_style_box(sb, Rect2(Vector2.ZERO, c.size))
	# faixa do nível (fita pendurada)
	var rb := Rect2(8, 0, 40, 46)
	ElemArt.poly(c, PackedVector2Array([rb.position, Vector2(rb.end.x, rb.position.y), rb.end, Vector2(rb.get_center().x, rb.end.y - 9), Vector2(rb.position.x, rb.end.y)]), Color(0.45, 0.16, 0.14))
	ElemArt.polyline(c, PackedVector2Array([Vector2(rb.position.x + 2, 0), Vector2(rb.position.x + 2, rb.end.y - 3), Vector2(rb.get_center().x, rb.end.y - 11), Vector2(rb.end.x - 2, rb.end.y - 3), Vector2(rb.end.x - 2, 0)]), Color(UiKit.TITULO, 0.7), 1.0)
	_ctext(c, font, Vector2(rb.get_center().x, 27), str(player.level), 18, UiKit.TEXTO)
	c.draw_string(font, Vector2(56, 22), "NÍVEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.TEXTO)
	var xl := Rules.level_for(player.xp)
	var a := Rules.xp_to_reach(xl)
	var b := Rules.xp_to_reach(xl + 1)
	var f := clampf(float(player.xp - a) / maxf(1.0, float(b - a)), 0, 1)
	c.draw_rect(Rect2(56, 30, w - 64, 4), Color(0, 0, 0, 0.8))
	c.draw_rect(Rect2(56, 30, (w - 64) * f, 4), UiKit.ARCANO)
	var g := player.gear()
	var rows := [
		["Poder", "+%d%% magias" % int(g.get("magia", 0)), "poder", Color(1, 0.6, 0.3)],
		["Defesa", str(player.elem_level("defesa") + int(g.get("defesa", 0))), "defesa", Color(0.7, 0.8, 0.9)],
		["Vida", "%d / %d" % [int(player.hp), int(player.max_hp)], "vida", Color(1, 0.4, 0.4)],
		["Mana", "%d / %d" % [int(player.mp), int(player.max_mp)], "mana", Color(0.45, 0.65, 1)],
	]
	var y := 56.0
	var step := minf(34.0, (h - 56.0) / 7.2)
	for r in rows:
		_emblem(c, Vector2(22, y + 9), str(r[2]), r[3])
		_row(c, font, y, step, str(r[0]), str(r[1]), (r[3] as Color).lightened(0.25))
		y += step
	c.draw_line(Vector2(10, y - 4), Vector2(w - 10, y - 4), Color(0.4, 0.4, 0.36, 0.6), 1.0)
	# o nível mágico é um só: aumenta dano e cura de todas as magias
	var els := Spellbook.elements_of(player.classe)
	var linhas := [[els[0], "Nível mágico", str(player.magia())],
		[els[1], Spellbook.ELEMENTS[els[1]].nome, "ativo"],
		["luz", "Luz", "ativa"]]
	var necro: bool = player.vocacao == "necromancer"
	if necro:
		linhas = [["poder", "Nível mágico", str(player.magia())], ["poder", "Morte", "ativa"], ["vida", "Sangue", "ativo"]]
	for ln in linhas:
		var el: String = ln[0]
		if necro:
			var cn := Color(0.9, 0.22, 0.26) if el == "vida" else Color(0.68, 0.42, 1.0)
			_emblem(c, Vector2(22, y + 9), el, cn)
			_row(c, font, y, step, str(ln[1]), str(ln[2]), cn.lightened(0.25))
			y += step
			continue
		var ce: Color = Spellbook.ELEMENTS[el].cor
		ElemArt.circle(c, Vector2(22, y + 9), 12, Color(0, 0, 0, 0.6))
		ElemArt.arc(c, Vector2(22, y + 9), 12, 0, TAU, 24, Color(ce, 0.7), 1.5)
		SpellTree._motif(c, Vector2(22, y + 9), 5.5, el, ce)
		_row(c, font, y, step, str(ln[1]), str(ln[2]), ce.lightened(0.3))
		y += step


func _stats_text(d: Dictionary) -> String:
	var parts := PackedStringArray()
	var nomes := {"vida": "vida", "mana": "mana", "defesa": "defesa", "magia": "% magias", "ataque": "ataque", "velocidade": "% velocidade", "espacos": "espaços"}
	for k in d:
		var nm: String = nomes.get(k, "% " + Rules.skill_name(k))
		parts.append("+%d %s" % [d[k], nm])
	return ", ".join(parts)


## Atributos e, nos itens únicos, madeira, núcleo e temperamento.
func _texto_item(it: EquipmentItem) -> String:
	var s := _stats_text(it.stats)
	if ItemSets.de(String(it.id)) != "":
		return s + "\n" + ItemSets.texto(String(it.id), player.equipment)
	return s if it.detalhes == "" else s + "\n" + it.detalhes


func _pick_bag(i: int) -> void:
	if i < 0 or i >= _bag_ids.size():
		return
	var it := ItemDB.get_item(str(_bag_ids[i]))
	if player.level < it.level_req:
		info_label.text = "%s  ·  precisa do nível %d (você é %d)\n%s" % [it.display_name, it.level_req, player.level, _stats_text(it.stats)]
		return
	player.try_equip(it)
	info_label.text = "Equipado: %s  ·  nv %d\n%s" % [it.display_name, it.level_req, _texto_item(it)]
	_refresh()


## Pilhas do saque em ordem (uma pilha por espaço, até 999 cada).
func _loot_list() -> Array:
	var out := []
	for k in player.loot.keys():
		var q := int(player.loot[k])
		while q > 0:
			out.append([str(k), mini(q, Loot.STACK)])
			q -= Loot.STACK
	return out


func _pick_loot(i: int) -> void:
	var ids := _loot_list()
	if i >= ids.size():
		_sel_loot = ""
		info_label.text = "Espaço livre. Materiais caem das criaturas (elites e chefes deixam mais)."
	else:
		var id: String = ids[i][0]
		if player.Comida.eh(id) and _sel_loot == id:
			# segundo toque: come
			player.comer(id)
			info_label.text = "Você comeu: %s. Vida e mana em dobro por %d min." % [Loot.nome(id), int(ceil(player.saciedade / 60.0))]
			if int(player.loot.get(id, 0)) <= 0:
				_sel_loot = ""
			_refresh()
			return
		var kit: String = load("res://scripts/game/construcoes.gd").tipo_do_kit(id)
		if kit != "" and _sel_loot == id:
			_sel_loot = ""
			panel.visible = false
			player.construir(kit)
			return
		_sel_loot = id
		var q := int(player.loot.get(_sel_loot, 0))
		info_label.text = "%s  ·  %d unid.  ·  %d ouro cada no Brann (total %d)" % [Loot.nome(_sel_loot), q, Loot.preco(_sel_loot), q * Loot.preco(_sel_loot)]
		if player.Comida.eh(_sel_loot):
			info_label.text = "%s  ·  %d unid.  ·  só a Dona Berta (padaria) compra comida" % [Loot.nome(_sel_loot), q]
		if player.Posses.no_bau(id) > 0:
			info_label.text += "  ·  mais %d no baú" % player.Posses.no_bau(id)
		if kit != "":
			info_label.text = "%s  ·  %d unid.\nToque de novo para escolher o lugar no chão." % [Loot.nome(id), q]
		if player.Comida.eh(id):
			info_label.text += "\nToque de novo para comer: %d min de vida e mana em dobro." % int(player.Comida.segundos(id) / 60)
	_refresh()


## Toque num espaço da bolsa.
func _pick(i: int) -> void:
	if i >= _bag.size():
		_sel_loot = ""
		info_label.text = "Espaço livre. Saque, itens e poções dividem os %d espaços da mochila." % player.espacos()
		_refresh()
		return
	var e: Array = _bag[i]
	match str(e[0]):
		"cantil":
			_sel_loot = ""
			var nao: String = player.Cantil.encher(player)
			info_label.text = player.Cantil.texto(player) + ("  Enchendo..." if nao == "" else "  O personagem bebe sozinho quando a sede chega a 10%.\n" + nao)
			if nao == "" and not na_aba:
				panel.visible = false
			_refresh()
		"pocao":
			_sel_loot = ""
			info_label.text = ("Poção de vida  ·  %d  ·  %s (ou o botão vermelho)" if e[1] == "hp" else "Poção de mana  ·  %d  ·  %s (ou o botão azul)") % [int(e[2]), Player.Teclas.da("vida" if e[1] == "hp" else "mana")]
			_refresh()
		"item":
			_pick_bag(_bag_ids.find(str(e[1])))
		"saque":
			_pick_loot(_loot_list().map(func(x): return x[0]).find(str(e[1])))


## A grade tem os espaços ocupados, alguns livres (e os que passarem do limite, para nada sumir).
func _ajustar_espacos(n: int) -> void:
	while bag_slots.size() < n:
		var s := ItemSlot.new()
		s.custom_minimum_size = Vector2(CELL, CELL)
		# deixa o arrasto passar para a rolagem no toque
		s.mouse_filter = Control.MOUSE_FILTER_PASS
		s.pressed.connect(_pick.bind(bag_slots.size()))
		_grade.add_child(s)
		bag_slots.append(s)
	while bag_slots.size() > n:
		var fora: ItemSlot = bag_slots.pop_back()
		_grade.remove_child(fora)
		fora.queue_free()


## Itens da bolsa que não estão vestidos (tocar equipa).
func _bag_list() -> Array:
	var worn := {}
	for s in EquipSlot.all():
		var it := player.equipment.get_item(s)
		if it:
			worn[String(it.id)] = true
	var out := []
	for id in player.bag:
		if not worn.has(str(id)) and ItemDB.get_item(str(id)):
			out.append(str(id))
	return out


func _refresh() -> void:
	if panel == null or not panel.visible:
		return
	player.compactar_bolsa()
	for slot in buttons:
		var it := player.equipment.get_item(slot)
		buttons[slot].set_item(it, slot)
		buttons[slot].tooltip_text = (it.display_name + "\n" + _stats_text(it.stats)) if it else EquipSlot.slot_name(slot)
	(buttons[EquipSlot.Slot.BACKPACK] as Control).tooltip_text += "\n%d espaços" % player.espacos()
	_bag_ids = _bag_list()
	var ids := _loot_list()
	var total := 0
	for k in player.loot:
		if not player.Comida.eh(str(k)):
			total += int(player.loot[k]) * Loot.preco(str(k))
	_bag = [["cantil", player.cantil]]      # não ocupa espaço
	if player.hp_pot > 0:
		_bag.append(["pocao", "hp", player.hp_pot])
	if player.mp_pot > 0:
		_bag.append(["pocao", "mp", player.mp_pot])
	for id in _bag_ids:
		_bag.append(["item", id])
	for l in ids:
		_bag.append(["saque", l[0], l[1]])
	# com mochila grande (até 1275) só desenha os usados e uma folga de livres: menos nós, menos travadas
	_ajustar_espacos(maxi(mini(player.espacos() + 1, _bag.size() + FOLGA_LIVRES), _bag.size()))
	for i in bag_slots.size():
		var bs := bag_slots[i]
		var e: Array = _bag[i] if i < _bag.size() else []
		# com muitos itens, só redesenha o espaço que mudou
		var passou := i > player.espacos()
		var marca := str(e) + str(passou)
		if not e.is_empty() and str(e[0]) == "item":
			marca += str(player.level >= ItemDB.get_item(str(e[1])).level_req)
		elif not e.is_empty() and str(e[0]) == "saque":
			marca += str(str(e[1]) == _sel_loot)
		if str(bs.get_meta("marca", "?")) == marca:
			continue
		bs.set_meta("marca", marca)
		bs.modulate = Color.WHITE
		# além do limite: fica avermelhado até sobrar espaço
		bs.self_modulate = Color(1.0, 0.5, 0.45) if passou else Color.WHITE
		bs.selected = false
		if e.is_empty():
			bs.set_item(null, -1)
			bs.tooltip_text = ""
			continue
		match str(e[0]):
			"cantil":
				bs.set_loot("*cantil", int(e[1]))
				bs.tooltip_text = player.Cantil.texto(player)
				if int(e[1]) == 0:
					bs.modulate = Color(0.62, 0.58, 0.58)
			"pocao":
				bs.set_potion(str(e[1]), int(e[2]))
				bs.tooltip_text = "Poção de vida" if e[1] == "hp" else "Poção de mana"
			"item":
				var bi := ItemDB.get_item(str(e[1]))
				bs.set_item(bi, bi.slot)
				bs.modulate = Color.WHITE if player.level >= bi.level_req else Color(0.6, 0.55, 0.55)
				bs.tooltip_text = "%s (nv %d)" % [bi.display_name, bi.level_req]
			"saque":
				bs.set_loot(str(e[1]), int(e[2]))
				bs.selected = str(e[1]) == _sel_loot
				bs.tooltip_text = Loot.nome(str(e[1]))
		bs.queue_redraw()
	_bag_title.text = "Mochila  %d/%d  ·  o saque vale %d ouro no Brann" % [_bag.size() - 1, player.espacos(), total]
	_bag_title.add_theme_color_override("font_color", Color(1, 0.45, 0.35) if _bag.size() - 1 > player.espacos() else UiKit.GOLD)
	gold_label.text = "Ouro: %s" % player.Posses.texto_ouro(player)
	if info_label.text == "":
		info_label.text = "Toque num espaço para trocar de item, ou num item da bolsa para vestir."
	_fit_portrait()
	_stats.queue_redraw()
	_show.queue_redraw()
	for ch in _show.get_children():
		if ch is Control:
			(ch as Control).queue_redraw()


func toggle() -> void:
	if na_aba:
		return
	panel.visible = not panel.visible
	if panel.visible:
		_place()
		_lay_show.call_deferred()
		_refresh()
