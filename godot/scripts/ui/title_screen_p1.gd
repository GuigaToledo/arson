## Parte 1 de 5 de title_screen.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends CanvasLayer

## Peças das telas de entrada: janela, página cheia com Voltar e Avançar, espera, novidades.
## Atrás de tudo fica a cena da abertura (abertura.gd). O foco (teclado e controle) é do foco.gd.

signal chosen(slot: int)

const GOLD := UiKit.TEXTO
const DIM := UiKit.DIM
const WIKI := "https://www.guigatoledo.com.br/Arson/wiki.html"
const Heroi := preload("res://scripts/ui/mostra.gd").Folha
const Boneco := preload("res://scripts/ui/boneco.gd")
const Dicas := preload("res://scripts/ui/dicas.gd")
const Abertura := preload("res://scripts/ui/abertura.gd")
const ARTES := {"arcanista": "arcano", "druida": "druida", "necromancer": "necro"}
const DICAS := [["Setas", "Escolher", "Direcional"], ["Enter", "Confirmar", "A"], ["Esc", "Voltar", "B"]]

## Onde a próxima tela inicial começa ("" = no menu; "personagens" ou "sair_conta"). O menu do jogo escolhe.
static var abrir_em := ""
## A pessoa já escolheu jogar sem conta nesta sessão.
static var sem_conta := false

## Instalado no Windows.
var inicio_app := false
var _page: Control
var _abertura: Abertura
var _erro_l: Label


func _show_menu() -> void:
	pass


func _show_slots() -> void:
	pass


func _show_conta() -> void:
	pass


## Tira a página de agora e devolve a raiz da próxima.
func _limpar() -> Control:
	if _page and is_instance_valid(_page):
		_page.visible = false
		_page.queue_free()
	_erro_l = null
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_page = raiz
	return raiz


func _lbl(text: String, size: int, col: Color, center := true) -> Label:
	var l := UiKit.label(text, size, col, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, cb: Callable, main := true, size := 16) -> Button:
	var b := UiKit.botao(text, cb, size, main)
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _espaco(v: Container) -> void:
	var e := Control.new()
	e.size_flags_vertical = Control.SIZE_EXPAND_FILL
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(e)


## Janela no meio da tela; devolve a coluna do conteúdo. "voltar" = Esc, B e o ✕.
func _janela(titulo: String, lado: Vector2, voltar := Callable()) -> VBoxContainer:
	if not voltar.is_valid():
		voltar = Callable(self, "_show_menu")
	var raiz := _limpar()
	if _abertura:
		_abertura.pagina(true)
	var col := UiKit.montar_janela(raiz, lado, voltar)
	col.add_child(UiKit.cabeca(titulo, 25))
	Foco.janela(col.get_parent(), voltar, {"prende": true})
	return col


## Página de tela inteira: título no alto, conteúdo no meio e a barra de Voltar e Avançar embaixo.
## Devolve {"raiz", "topo", "meio", "volta", "vai"}; "vai" é o botão de avançar (null se não houver).
func _tela(titulo: String, voltar: Callable, avancar := "", vai := Callable(), abas := Callable(), dicas := DICAS) -> Dictionary:
	var raiz := _limpar()
	if _abertura:
		_abertura.pagina(true)
	raiz.add_child(UiKit.veu(0.62, 2.4))
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	for m in [["left", 34], ["right", 34], ["top", 14], ["bottom", 14]]:
		margem.add_theme_constant_override("margin_" + str(m[0]), int(m[1]))
	raiz.add_child(margem)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margem.add_child(col)
	var topo := VBoxContainer.new()
	topo.add_theme_constant_override("separation", 4)
	col.add_child(topo)
	topo.add_child(UiKit.cabeca(titulo, 28))
	var meio := MarginContainer.new()
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(meio)
	_erro_l = _lbl("", 14, UiKit.AVISO)
	_erro_l.visible = false
	col.add_child(_erro_l)
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 12)
	col.add_child(pe)
	var b := _button("Voltar", voltar, false, 16)
	b.custom_minimum_size = Vector2(210, 42)
	pe.add_child(b)
	var d: HBoxContainer = Dicas.new()
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pe.add_child(d)
	d.mostrar(dicas)
	var a: Button = null
	if avancar != "":
		a = _button(avancar, vai, true, 17)
		a.custom_minimum_size = Vector2(210, 42)
		pe.add_child(a)
	else:
		var vao := Control.new()
		vao.custom_minimum_size = Vector2(210, 0)
		pe.add_child(vao)
	Foco.janela(raiz, voltar, {"prende": true, "abas": abas})
	return {"raiz": raiz, "topo": topo, "meio": meio, "volta": b, "vai": a}


## Tela curta enquanto o servidor responde.
func _espera(titulo: String, texto: String) -> void:
	var raiz := _limpar()
	if _abertura:
		_abertura.pagina(true)
	raiz.add_child(UiKit.veu(0.72, 2.4))
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(460, 0)
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	v.add_child(UiKit.cabeca(titulo, 26))
	v.add_child(_lbl(texto, 15, DIM))
	var pulso := UiKit.fio(18.0)
	v.add_child(pulso)
	var t := pulso.create_tween().set_loops()
	t.tween_property(pulso, "modulate", Color(1.7, 1.5, 2.2), 0.6)
	t.tween_property(pulso, "modulate", Color(0.6, 0.6, 0.8), 0.6)
	Foco.janela(raiz, Callable(), {"prende": true})


## Recado curto na página aberta.
func _erro(t: String) -> void:
	if _page == null or t == "":
		return
	if _erro_l == null or not is_instance_valid(_erro_l):
		_erro_l = _lbl("", 14, UiKit.AVISO)
		_erro_l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
		_page.add_child(_erro_l)
	_erro_l.text = t
	_erro_l.visible = true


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
	var col := _janela("Atualizações", Vector2(900, 600))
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
		v.add_child(_lbl("Versão %s%s" % [ver.get("versao", ""), (" — " + t) if t != "" else ""], 18, UiKit.TITULO, false))
		v.add_child(_lbl(str(ver.get("data", "")), 12, DIM, false))
		for it in ver.get("itens", []):
			v.add_child(_lbl("• " + str(it), 14, UiKit.TEXTO, false))
		list.add_child(card)
	var vb2 := _button("Voltar", Callable(self, "_show_menu"), false, 16)
	vb2.custom_minimum_size = Vector2(200, 40)
	vb2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(vb2)
