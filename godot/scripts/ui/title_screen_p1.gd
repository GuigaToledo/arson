## Parte 1 de 2 de title_screen.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends CanvasLayer

## Tela inicial: 4 vagas de personagem. Vaga vazia → criar (escolher a classe de mago e o nome).
## Atrás de tudo fica a cena da abertura (abertura.gd).

signal chosen(slot: int)

const GOLD := Color(0.92, 0.82, 0.6)
const DIM := Color(0.72, 0.66, 0.58)

var selected := "arcanista"
## Mago antigo escolhendo a classe (a vaga já tem personagem).
var _antigo := false
var _slot_new := 1
var _cards := {}
var _name: LineEdit
var _desc: Label
var _page: Control
var _confirm_del := -1
var _criando := false
## Instalado no Windows (mostra o botão Sair).
var inicio_app := false


const WIKI := "https://guigatoledo.github.io/arson/wiki.html"
const Heroi := preload("res://scripts/ui/mostra.gd").Folha
const Abertura := preload("res://scripts/ui/abertura.gd")
var _abertura: Abertura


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
		_vis.retrato = true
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


func _clear() -> CenterContainer:
	if _page:
		_page.queue_free()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_page = center
	if _abertura:
		_abertura.pagina(true)
	return center


func _lbl(text: String, size: int, col: Color, center := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", UiKit.fs(size))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _style(bg: Color, border: Color, w := 2, radius := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(10)
	return sb


func _button(text: String, cb: Callable, main := true, size := 16) -> Button:
	var b := UiKit.botao(text, cb, size, main)
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## Janela de couro e metal no meio da tela; devolve a coluna do conteúdo.
func _janela(titulo: String, lado: Vector2) -> VBoxContainer:
	_clear()
	_page.queue_free()
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_page = raiz
	var col := UiKit.montar_janela(raiz, lado, Callable(self, "_show_menu"))
	col.add_child(UiKit.cabeca(titulo, 25))
	return col


# ------------------------------------------------------------ menu inicial
func _log() -> Array:
	# web/ fica fora do pacote: a publicação copia o arquivo para app/ antes de exportar
	var onde := "res://app/changelog.json" if FileAccess.file_exists("res://app/changelog.json") else "res://web/changelog.json"
	var d = JSON.parse_string(FileAccess.get_file_as_string(onde))
	return d if d is Array else []


func _versao() -> String:
	var l := _log()
	return str(l[0].get("versao", "")) if not l.is_empty() else ""


func _wiki() -> void:
	OS.shell_open(WIKI)


## Página com tudo o que já foi feito, da versão mais recente para a mais antiga.
func _show_updates() -> void:
	var col := _janela("Atualizações", Vector2(860, 560))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for ver in _log():
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiKit.quadro(16.0))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var t := str(ver.get("titulo", ""))
		v.add_child(_lbl("Versão %s%s" % [ver.get("versao", ""), (" — " + t) if t != "" else ""], 18, Color(1, 0.85, 0.55), false))
		v.add_child(_lbl(str(ver.get("data", "")), 12, DIM, false))
		for it in ver.get("itens", []):
			v.add_child(_lbl("• " + str(it), 14, Color(0.9, 0.85, 0.76), false))
		list.add_child(card)
	var vb2 := _button("Voltar", Callable(self, "_show_menu"), false, 16)
	vb2.custom_minimum_size = Vector2(200, 40)
	vb2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(vb2)


func _delete(n: int) -> void:
	if _confirm_del != n:
		_confirm_del = n
		_show_slots()
		return
	_confirm_del = -1
	if Conta.logado():
		var r: Dictionary = await Conta.apagar(n)
		if not r.get("ok", false):
			_show_slots()
			_erro(str(r.get("erro", "Não apaguei.")))
			return
	Chars.delete(n)
	_show_slots()


func _play(n: int) -> void:
	if Chars.info(n).vocacao == "":
		_show_create(n, true)      # Mago antigo: escolhe a classe antes de entrar
		return
	if Conta.logado():
		var r: Dictionary = await Conta.preparar(n)
		if not r.get("ok", false) and not (str(r.get("erro", "")) == "Sem internet." and Chars.info(n).existe):
			_show_slots()
			_erro(str(r.get("erro", "Não abri o personagem.")))
			return
	Chars.use(n)
	chosen.emit(n)
	queue_free()


func _erro(t: String) -> void:
	if _page == null or t == "":
		return
	var l := _lbl(t, 14, Color(1, 0.55, 0.45))
	l.position = Vector2(24, get_viewport().get_visible_rect().size.y - 48)
	_page.add_child(l)


func _select(c: String) -> void:
	selected = c
	for k in _cards:
		_cards[k].modulate = Color.WHITE if k == c else Color(0.76, 0.72, 0.72)
		_cards[k].add_theme_stylebox_override("panel", _moldura_da_carta(k == c))
	_desc.text = "Você fica com o nível, os itens e o ouro. Os níveis dos elementos da outra classe ficam guardados. A escolha é definitiva." if _antigo else "Cada magia que você usa treina o próprio elemento. Monte a barra com as magias do seu Grimório."


func _moldura_da_carta(acesa: bool) -> StyleBox:
	var m: StyleBox = UiKit.quadro(14.0)
	m.tom_fundo = Color(1.25, 0.86, 0.80) if acesa else Color(0.62, 0.58, 0.58)
	m.tom = Color(1.35, 1.05, 0.85) if acesa else Color.WHITE
	return m


func _class_card(c: String) -> Control:
	var d: Dictionary = Pilares.VOCACOES[c]
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(278, 306)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
			_select(c))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var av: Control = Heroi.new().carregar("res://assets/abertura/%s.webp" % {"arcanista": "arcano", "druida": "druida", "necromancer": "necro"}[c], 8, 1, 0, 5.0)
	av.custom_minimum_size = Vector2(250, 158)
	v.add_child(av)
	v.add_child(_lbl(d.nome, 22, d.cor.lightened(0.15)))
	v.add_child(_lbl(d.elementos, 13, GOLD))
	if d.get("teste", false):
		v.add_child(_lbl("EM TESTE", 14, Color(1, 0.8, 0.4)))
	var ds := _lbl(d.desc, 12, DIM)
	ds.custom_minimum_size = Vector2(250, 0)
	v.add_child(ds)
	return p


func _create() -> void:
	if _antigo:
		if Chars.escolher_vocacao(_slot_new, selected):
			_play(_slot_new)
		else:
			_desc.text = "Não consegui salvar a escolha. Tente de novo."
		return
	if _criando:
		return
	var nm := _name.text.strip_edges().substr(0, 16)
	if nm == "":
		nm = "Mago %d" % randi_range(100, 999)
	for i in range(1, Chars.MAX + 1):
		if i != _slot_new and Chars.info(i).existe and str(Chars.info(i).nome).to_lower() == nm.to_lower():
			_desc.text = "Você já tem um personagem com esse nome."
			return
	_criando = true
	var livre: Dictionary = await Conta.nome_livre(nm)
	_criando = false
	if not is_instance_valid(self):
		return
	if livre.get("ok", false) and not livre.get("livre", false):
		_desc.text = str(livre.get("erro", "Esse nome já está em uso."))
		return
	if Conta.logado() and not livre.get("ok", false):
		_desc.text = str(livre.get("erro", "Sem internet."))
		return
	Chars.create(_slot_new, str(Pilares.VOCACOES[selected].kit), nm, selected)
	# personagem novo: toda a automação ligada e a Cura Maior como magia de treino
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			# o filtro de saque e o modo 60 fps não são automação: começam desligados
			if k != "modo60":
				Settings.auto[k] = k != "so_meu_nivel"
	Settings.auto["treino_id"] = "luz:1"
	Settings.save()
	_play(_slot_new)


# ------------------------------------------------------------ criar
func _show_create(n: int, antigo := false) -> void:
	_antigo = antigo
	_slot_new = n
	_confirm_del = -1
	var col := _janela("%s, escolha a sua classe" % Chars.info(n).nome if antigo else "Novo personagem", Vector2(920, 500))
	col.add_child(_lbl("O Mago se dividiu: agora cada classe domina os próprios elementos" if antigo else "Escolha a classe: cada uma domina os próprios elementos", 15, DIM))
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 10)
	grid.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(grid)
	_cards.clear()
	for c in MageClass.CRIAVEIS:
		var card := _class_card(c)
		grid.add_child(card)
		_cards[c] = card
	_desc = _lbl("", 13, GOLD)
	_desc.custom_minimum_size = Vector2(840, 22)
	col.add_child(_desc)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	row.add_child(_button("Voltar", _show_slots, false, 15))
	var nl := _lbl("Nome:", 16, GOLD, false)
	nl.autowrap_mode = TextServer.AUTOWRAP_OFF
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nl.visible = not antigo
	row.add_child(nl)
	_name = LineEdit.new()
	_name.placeholder_text = "nome do personagem"
	_name.max_length = 16
	_name.custom_minimum_size = Vector2(240, 42)
	_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name.add_theme_font_size_override("font_size", UiKit.fs(16))
	_name.text_submitted.connect(func(_t): _create())
	_name.visible = not antigo
	row.add_child(_name)
	var go := _button("Confirmar e entrar" if antigo else "Criar e entrar", _create, true, 18)
	go.custom_minimum_size = Vector2(190, 46)
	row.add_child(go)
	_select(selected)


func _slot_card(n: int) -> Control:
	var inf := Chars.info(n)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(208, 366)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	if not inf.existe:
		p.add_theme_stylebox_override("panel", _moldura_da_carta(false))
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, 70)
		v.add_child(sp)
		v.add_child(_lbl("Vaga %d livre" % n, 17, DIM))
		var sp2 := Control.new()
		sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(sp2)
		v.add_child(_button("+ Criar personagem", func(): _show_create(n)))
		return p
	var d: Dictionary = Pilares.VOCACOES.get(inf.vocacao, MageClass.info(inf.classe))
	p.add_theme_stylebox_override("panel", _moldura_da_carta(true))
	var av := Avatar.new()
	av.classe = inf.classe
	av.equip = Chars.equip_ids(n)
	av.custom_minimum_size = Vector2(194, 190)
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(av)
	v.add_child(_lbl(inf.nome, 19, Color(1, 0.92, 0.78)))
	v.add_child(_lbl(MageClass.display_name(inf.vocacao) if inf.vocacao != "" else "Mago · escolha a classe", 14, d.cor.lightened(0.15)))
	v.add_child(_lbl("Nível %d" % inf.nivel, 14, GOLD))
	var sp3 := Control.new()
	sp3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp3)
	v.add_child(_button("Jogar", func(): _play(n), true, 18))
	var del := _button("Apagar" if _confirm_del != n else "Confirmar: apagar!", func(): _delete(n), false, 12)
	del.custom_minimum_size = Vector2(0, 30)
	v.add_child(del)
	return p


# ------------------------------------------------------------ vagas
func _show_slots() -> void:
	var col := _janela("Escolha o seu personagem", Vector2(930, 500))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for n in range(1, Chars.MAX + 1):
		row.add_child(_slot_card(n))
	var vb := _button("Voltar", Callable(self, "_show_menu"), false, 15)
	vb.custom_minimum_size = Vector2(200, 36)
	vb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(vb)
