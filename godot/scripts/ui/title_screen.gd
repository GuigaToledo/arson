class_name TitleScreen
extends CanvasLayer
## Tela inicial: 4 vagas de personagem. Vaga vazia → criar (escolher a classe de mago e o nome).
## O mundo aparece escuro ao fundo.

signal chosen(slot: int)

const GOLD := Color(0.92, 0.82, 0.6)
const DIM := Color(0.72, 0.66, 0.58)

var selected := "fogo"
var _slot_new := 1
var _cards := {}
var _name: LineEdit
var _desc: Label
var _page: Control
var _confirm_del := -1
## Apps (Windows e celular): tela inicial igual à do navegador, sem os downloads.
var inicio_app := false


func setup() -> void:
	layer = 10
	Chars.migrate()
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.012, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_show_menu()


func _clear() -> CenterContainer:
	if _page:
		_page.queue_free()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_page = center
	return center


func _style(bg: Color, border: Color, w := 2, radius := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(10)
	return sb


func _lbl(text: String, size: int, col: Color, center := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, cb: Callable, main := true, size := 16) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(1, 0.9, 0.7) if main else DIM)
	var c1 := Color(0.45, 0.16, 0.04) if main else Color(0.1, 0.07, 0.05)
	var c2 := Color(1, 0.6, 0.25) if main else Color(0.4, 0.3, 0.2)
	b.add_theme_stylebox_override("normal", _style(c1, c2))
	b.add_theme_stylebox_override("hover", _style(c1.lightened(0.15), c2.lightened(0.2)))
	b.add_theme_stylebox_override("pressed", _style(c1.darkened(0.3), c2))
	b.pressed.connect(cb)
	return b


# ------------------------------------------------------------ menu inicial
func _log() -> Array:
	# web/ fica fora do pacote: a publicação copia o arquivo para app/ antes de exportar
	var onde := "res://app/changelog.json" if FileAccess.file_exists("res://app/changelog.json") else "res://web/changelog.json"
	var d = JSON.parse_string(FileAccess.get_file_as_string(onde))
	return d if d is Array else []


func _versao() -> String:
	var l := _log()
	return str(l[0].get("versao", "")) if not l.is_empty() else ""


func _show_menu() -> void:
	_confirm_del = -1
	if inicio_app:
		_show_inicio_app()
		return
	var center := _clear()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	center.add_child(col)
	col.add_child(_lbl("ARSON", 64, Color(1, 0.62, 0.22)))
	col.add_child(_lbl("RPG online de magos", 16, DIM))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 14)
	col.add_child(sp)
	for b in [["Jogar", _show_slots, true], ["Wiki do jogo", _wiki, false], ["Atualizações", _show_updates, false]]:
		var bt := _button(b[0], b[1], b[2], 22)
		bt.custom_minimum_size = Vector2(340, 56)
		col.add_child(bt)
	var v := _versao()
	if v != "":
		col.add_child(_lbl("versão " + v, 13, DIM))


const WIKI := "https://guigatoledo.github.io/arson/wiki.html"
const CARTOES := [
	["Mundo online", "Todos no mesmo mundo, no navegador, no celular ou no computador. Chame os amigos e cacem juntos."],
	["Magos elementais", "Fogo e Lava, Água e Gelo, Vento e Raio, Terra e Natureza — e a Luz para curar e proteger."],
	["Magias que evoluem", "Cada elemento sobe de nível com o uso. As magias ganham força, efeitos novos e se fundem."],
	["Habitats e monstros", "Slimes e goblins na região inicial, cemitério, cavernas, selva, acampamentos e o Continente do Sul."],
	["Equipamentos", "Chapéus, mantos, cajados, grimórios e amuletos. Monte seu visual peça por peça."],
]


## Tela inicial dos apps: nome do jogo, versão, jogar, atualizações, wiki, destaques e novidades.
func _show_inicio_app() -> void:
	var center := _clear()
	var fundo := Brasas.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(fundo)
	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var tela := get_viewport().get_visible_rect().size
	rolagem.custom_minimum_size = Vector2(minf(980.0, tela.x - 20.0), tela.y - 12.0)
	center.add_child(rolagem)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(col)
	var logo := _lbl("ARSON", 78, Color(1.0, 0.68, 0.26))
	logo.add_theme_constant_override("outline_size", 12)
	logo.add_theme_color_override("font_outline_color", Color(0.22, 0.07, 0.02))
	logo.add_theme_color_override("font_shadow_color", Color(1.0, 0.35, 0.08, 0.35))
	logo.add_theme_constant_override("shadow_offset_y", 6)
	col.add_child(logo)
	col.add_child(_lbl("R P G   O N L I N E   D E   F A N T A S I A   S O M B R I A", 13, Color(0.79, 0.66, 0.45)))
	var log := _log()
	if not log.is_empty():
		col.add_child(_lbl("versão %s · %s" % [log[0].get("versao", ""), log[0].get("data", "")], 14, GOLD))
	var jogar := _button("JOGAR", _show_slots, true, 28)
	jogar.custom_minimum_size = Vector2(300, 58)
	jogar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(jogar)
	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.add_theme_constant_override("separation", 12)
	col.add_child(links)
	var itens := [["Atualizações", _show_updates], ["Wiki do jogo", _wiki]]
	if AppUpdate.no_pc():
		itens.append(["Sair", func(): get_tree().quit()])
	for l in itens:
		var b := _button(l[0], l[1], false, 16)
		b.custom_minimum_size = Vector2(180, 38)
		links.add_child(b)
	var grade := HBoxContainer.new()
	grade.add_theme_constant_override("separation", 8)
	col.add_child(grade)
	for c in CARTOES:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", _style(Color(0.11, 0.07, 0.045, 0.92), Color(0.29, 0.2, 0.125), 1, 8))
		var v := VBoxContainer.new()
		p.add_child(v)
		var t := _lbl(c[0], 14, Color(0.94, 0.71, 0.38), false)
		t.custom_minimum_size = Vector2(150, 0)
		v.add_child(t)
		v.add_child(_lbl(c[1], 12, Color(0.85, 0.78, 0.67), false))
		grade.add_child(p)
	if not log.is_empty():
		var nov := PanelContainer.new()
		nov.add_theme_stylebox_override("panel", _style(Color(0.06, 0.035, 0.02, 0.9), Color(0.29, 0.2, 0.125), 1, 8))
		var v2 := VBoxContainer.new()
		nov.add_child(v2)
		v2.add_child(_lbl("Novidades da versão %s — %s" % [log[0].get("versao", ""), log[0].get("titulo", "")], 15, Color(0.94, 0.71, 0.38), false))
		for it in (log[0].get("itens", []) as Array).slice(0, 4):
			v2.add_child(_lbl("• " + str(it), 13, Color(0.9, 0.85, 0.76), false))
		col.add_child(nov)


func _wiki() -> void:
	if OS.has_feature("web"):
		# no navegador abre em outra aba, sem sair do jogo
		JavaScriptBridge.eval("window.open('%s', '_blank') || location.assign('%s')" % [WIKI, WIKI])
	else:
		OS.shell_open(WIKI)


## Página com tudo o que já foi feito, da versão mais recente para a mais antiga.
func _show_updates() -> void:
	var center := _clear()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(760, 0)
	center.add_child(col)
	col.add_child(_lbl("Atualizações", 34, Color(1, 0.62, 0.22)))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(760, 440)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for ver in _log():
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(740, 0)
		card.add_theme_stylebox_override("panel", _style(Color(0.08, 0.06, 0.045, 0.95), Color(0.35, 0.26, 0.16)))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var t := str(ver.get("titulo", ""))
		v.add_child(_lbl("Versão %s%s" % [ver.get("versao", ""), (" — " + t) if t != "" else ""], 18, Color(1, 0.85, 0.55), false))
		v.add_child(_lbl(str(ver.get("data", "")), 12, DIM, false))
		for it in ver.get("itens", []):
			v.add_child(_lbl("• " + str(it), 14, Color(0.9, 0.85, 0.76), false))
		list.add_child(card)
	var vb2 := _button("Voltar", _show_menu, false, 16)
	vb2.custom_minimum_size = Vector2(200, 40)
	vb2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(vb2)


# ------------------------------------------------------------ vagas
func _show_slots() -> void:
	var center := _clear()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	center.add_child(col)
	col.add_child(_lbl("ARSON", 38, Color(1, 0.62, 0.22)))
	col.add_child(_lbl("Escolha o seu personagem — até 4 por navegador", 15, DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for n in range(1, Chars.MAX + 1):
		row.add_child(_slot_card(n))
	var vb := _button("Voltar", _show_menu, false, 15)
	vb.custom_minimum_size = Vector2(200, 36)
	vb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(vb)


func _slot_card(n: int) -> Control:
	var inf := Chars.info(n)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(214, 400)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	if not inf.existe:
		p.add_theme_stylebox_override("panel", _style(Color(0.05, 0.04, 0.035, 0.85), Color(0.3, 0.24, 0.16)))
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, 70)
		v.add_child(sp)
		v.add_child(_lbl("Vaga %d livre" % n, 17, DIM))
		var sp2 := Control.new()
		sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(sp2)
		v.add_child(_button("+ Criar personagem", func(): _show_create(n)))
		return p
	var d := MageClass.info(inf.classe)
	p.add_theme_stylebox_override("panel", _style(Color(0.09, 0.065, 0.05, 0.95), d.cor.darkened(0.3)))
	var av := Avatar.new()
	av.classe = inf.classe
	av.equip = Chars.equip_ids(n)
	av.custom_minimum_size = Vector2(194, 190)
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(av)
	v.add_child(_lbl(inf.nome, 19, Color(1, 0.92, 0.78)))
	v.add_child(_lbl(d.nome, 14, d.cor.lightened(0.15)))
	v.add_child(_lbl("Nível %d" % inf.nivel, 14, GOLD))
	var sp3 := Control.new()
	sp3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp3)
	v.add_child(_button("Jogar", func(): _play(n), true, 18))
	var del := _button("Apagar" if _confirm_del != n else "Confirmar: apagar!", func(): _delete(n), false, 12)
	del.custom_minimum_size = Vector2(0, 30)
	v.add_child(del)
	return p


func _delete(n: int) -> void:
	if _confirm_del != n:
		_confirm_del = n
	else:
		_confirm_del = -1
		Chars.delete(n)
	_show_slots()


func _play(n: int) -> void:
	Chars.use(n)
	chosen.emit(n)
	queue_free()


# ------------------------------------------------------------ criar
func _show_create(n: int) -> void:
	_slot_new = n
	_confirm_del = -1
	var center := _clear()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	center.add_child(col)
	col.add_child(_lbl("Novo personagem (vaga %d)" % n, 30, Color(1, 0.62, 0.22)))
	col.add_child(_lbl("Escolha a classe de mago — todas também dominam a magia de Luz", 15, DIM))
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 10)
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(grid)
	_cards.clear()
	for c in MageClass.ORDER:
		var card := _class_card(c)
		grid.add_child(card)
		_cards[c] = card
	_desc = _lbl("", 13, GOLD)
	_desc.custom_minimum_size = Vector2(880, 40)
	col.add_child(_desc)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	row.add_child(_button("Voltar", _show_slots, false, 15))
	var nl := _lbl("Nome:", 16, GOLD, false)
	nl.autowrap_mode = TextServer.AUTOWRAP_OFF
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nl)
	_name = LineEdit.new()
	_name.placeholder_text = "nome do personagem"
	_name.max_length = 16
	_name.custom_minimum_size = Vector2(240, 42)
	_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name.add_theme_font_size_override("font_size", 16)
	_name.text_submitted.connect(func(_t): _create())
	row.add_child(_name)
	var go := _button("Criar e entrar", _create, true, 18)
	go.custom_minimum_size = Vector2(190, 46)
	row.add_child(go)
	_select(selected)


func _class_card(c: String) -> Control:
	var d := MageClass.info(c)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(214, 236)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			_select(c))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var emb := Emblem.new()
	emb.c1 = d.cor
	emb.c2 = d.cor2
	emb.custom_minimum_size = Vector2(0, 86)
	emb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(emb)
	v.add_child(_lbl(d.nome, 18, d.cor.lightened(0.15)))
	v.add_child(_lbl("%s · %s · Luz" % d.elementos, 13, GOLD))
	var ds := _lbl(d.desc, 12, DIM)
	ds.custom_minimum_size = Vector2(194, 0)
	v.add_child(ds)
	return p


func _select(c: String) -> void:
	selected = c
	for k in _cards:
		var d := MageClass.info(k)
		var on: bool = k == c
		_cards[k].add_theme_stylebox_override("panel", _style(
			Color(0.1, 0.07, 0.05, 0.95) if on else Color(0.05, 0.04, 0.035, 0.88),
			d.cor if on else Color(0.3, 0.24, 0.16), 3 if on else 2))
		_cards[k].modulate = Color.WHITE if on else Color(0.75, 0.75, 0.75)
	var d2 := MageClass.info(c)
	_desc.text = "Efeitos: %s\nInvocações: %s" % [d2.efeitos, d2.summon]


func _create() -> void:
	var nm := _name.text.strip_edges().substr(0, 16)
	if nm == "":
		nm = "Mago %d" % randi_range(100, 999)
	Chars.create(_slot_new, selected, nm)
	_play(_slot_new)


## Brasas subindo no fundo da tela inicial dos apps (como na página do navegador).
class Brasas:
	extends Control
	var _p: Array = []
	var _t := 0.0

	func _ready() -> void:
		for i in 60:
			_p.append([randf(), randf(), 0.8 + randf() * 2.0, 0.025 + randf() * 0.07, randf() * 6.0])

	func _process(d: float) -> void:
		for p in _p:
			p[1] -= p[3] * d
			p[4] += d * 1.8
			if p[1] < -0.05:
				p[1] = 1.05
				p[0] = randf()
		_t += d
		if _t > 1.0 / 30.0:
			_t = 0.0
			queue_redraw()

	func _draw() -> void:
		var tela := get_viewport_rect().size
		var o := -global_position
		draw_rect(Rect2(o, tela), Color(0.035, 0.018, 0.012, 0.8))
		for p in _p:
			var a: float = clampf(p[1] * 1.4, 0.0, 1.0) * (0.5 + 0.5 * sin(p[4]))
			ElemArt.circle(self, o + Vector2(p[0] * tela.x + sin(p[4]) * 8.0, p[1] * tela.y), p[2], Color(1.0, 0.45 + p[2] * 0.15, 0.16, a))


## Personagem de corpo inteiro com o equipamento atual (num SubViewport próprio, parado).
class Avatar:
	extends SubViewportContainer
	var classe := "fogo"
	var equip: Dictionary = {}
	var _vis: CharacterVisual
	var _eq: EquipmentComponent
	var _t := 0.0
	var _acc := 0.0

	func _ready() -> void:
		stretch = true
		var sv := SubViewport.new()
		sv.transparent_bg = true
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		var root := Node2D.new()
		sv.add_child(root)
		_eq = EquipmentComponent.new()
		root.add_child(_eq)
		var ci := MageClass.info(classe)
		if equip.is_empty():
			for id in ci.itens:
				_eq.equip(ItemDB.get_item(id))
		else:
			_eq.load_ids(equip)
		_vis = CharacterVisual.new()
		_vis.body_colors = {"eyes": ci.olhos, "core_col": ci.nucleo}
		var bp := Actor.class_body(classe)
		if bp.ends_with(".json"):
			_vis.body_item = Actor.sprite_body(bp)
		_vis.is_main = true
		root.add_child(_vis)
		_vis.setup(_eq)
		_vis.scale = Vector2(1.6, 1.6)
		_vis.tick(0.0, "S", "idle", 0.0)

	func _process(d: float) -> void:
		if _vis == null:
			return
		_t += d
		_vis.position = Vector2(size.x * 0.5, size.y - 18.0)
		_acc += d
		if _acc > 1.0 / 20.0:
			_vis.tick(_acc, "S", "idle", 0.0)
			_acc = 0.0


## Emblema da classe: dois elementos girando em volta de um ponto de luz.
class Emblem:
	extends Control
	var c1 := Color.WHITE
	var c2 := Color.WHITE
	var _t := 0.0

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		var o := size / 2
		for i in 6:
			var f := 1.0 - i / 6.0
			ElemArt.circle(self, o, 34.0 * f + 4, Color(c1.r, c1.g, c1.b, 0.08 + 0.05 * i))
		for i in 2:
			var a := _t * 1.4 + PI * i
			var p := o + Vector2(cos(a) * 26, sin(a) * 12)
			var cc := c1 if i == 0 else c2
			ElemArt.circle(self, p, 11, Color(cc.r, cc.g, cc.b, 0.35))
			ElemArt.circle(self, p, 7, cc)
		ElemArt.circle(self, o, 6, Color(1, 0.97, 0.85))
		ElemArt.circle(self, o, 10, Color(1, 0.95, 0.7, 0.3))
