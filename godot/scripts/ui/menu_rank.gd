extends VBoxContainer
## Top Rank: os 100 primeiros em nível, magia, produção, dano por segundo e cura por segundo. Fica numa aba do menu do
## jogo e numa janela da tela inicial (top_rank.gd). Só lê o servidor. Sem class_name: quem usa faz preload.

const CATEGORIAS := [["nivel", "Nível"], ["magia", "Nível de magia"], ["producao", "Produção"], ["dano", "Maior dano por segundo"], ["cura", "Maior cura por segundo"]]
const OFICIOS := [["producao", "Total"], ["producao:mineracao", "Mineração"], ["producao:marcenaria", "Marcenaria"], ["producao:ferraria", "Ferraria"],
	["producao:joalheria", "Joalheria"], ["producao:alfaiataria", "Alfaiataria"], ["producao:encadernacao", "Encadernação"], ["producao:criacao", "Criação"],
	["producao:cultivo", "Cultivo"], ["producao:curtume", "Curtume"]]
## Ouro, prata e bronze dos três primeiros.
const METAIS := [Color(1.00, 0.80, 0.34), Color(0.84, 0.90, 1.00), Color(0.93, 0.58, 0.36)]
const ARTE := {"arcanista": ["arcano", Rect2(0.30, 0.08, 0.46, 0.33)], "druida": ["druida", Rect2(0.16, 0.06, 0.50, 0.36)], "necromancer": ["necro", Rect2(0.10, 0.14, 0.52, 0.36)]}

## Nome do personagem de quem está olhando ("" = nenhum aberto).
var nome := ""
var vocacao := ""
## Só para os testes: recebe a categoria e devolve a resposta no lugar do servidor.
static var de_mentira := Callable()

var _cat := "nivel"
var _topo: HBoxContainer
var _filtro: HBoxContainer
var _podio: HBoxContainer
var _lista: VBoxContainer
var _rolo: ScrollContainer
var _aviso: VBoxContainer
var _meu: PanelContainer
var _pedido := 0


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_topo = HBoxContainer.new()
	_topo.add_theme_constant_override("separation", 6)
	add_child(_topo)
	_filtro = HBoxContainer.new()
	_filtro.add_theme_constant_override("separation", 5)
	add_child(_filtro)
	var meio := HBoxContainer.new()
	meio.add_theme_constant_override("separation", 14)
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(meio)
	_podio = HBoxContainer.new()
	_podio.add_theme_constant_override("separation", 8)
	_podio.custom_minimum_size = Vector2(474, 0)
	meio.add_child(_podio)
	var dir := VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir.add_theme_constant_override("separation", 6)
	meio.add_child(dir)
	_rolo = ScrollContainer.new()
	_rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dir.add_child(_rolo)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 2)
	_rolo.add_child(_lista)
	_aviso = VBoxContainer.new()
	_aviso.alignment = BoxContainer.ALIGNMENT_CENTER
	_aviso.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_aviso.add_theme_constant_override("separation", 10)
	dir.add_child(_aviso)
	_meu = PanelContainer.new()
	_meu.add_theme_stylebox_override("panel", UiKit.cartao(true, 8.0))
	dir.add_child(_meu)
	_botoes()
	carregar()


func _botoes() -> void:
	for h in [_topo, _filtro]:
		for c in h.get_children():
			h.remove_child(c)
			c.queue_free()
	var geral := "producao" if _cat.begins_with("producao") else _cat
	for c in CATEGORIAS:
		_topo.add_child(_opcao(c, str(c[0]) == geral, 14))
	_filtro.visible = geral == "producao"
	for c in OFICIOS:
		_filtro.add_child(_opcao(c, str(c[0]) == _cat, 12))


func _opcao(c: Array, acesa: bool, tam: int) -> Button:
	var b := Button.new()
	b.text = str(c[1])
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 32 if tam > 12 else 26)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.vestir_botao(b, tam, false, acesa, 6)
	if acesa:
		b.set_meta("foco_primeiro", true)
	b.pressed.connect(trocar.bind(str(c[0])))
	return b


func trocar(cat: String) -> void:
	_cat = cat
	_botoes()
	carregar()


func _valor(n: float, curto := false) -> String:
	if _cat == "dano" or _cat == "cura":
		return Medidor.texto(int(n)) + ("/s" if curto else " por segundo")
	return ("%d" if curto else "nível %d") % int(n)


func _limpar(c: Node) -> void:
	for f in c.get_children():
		c.remove_child(f)
		f.queue_free()


func _dizer(titulo: String, texto: String, tentar := false) -> void:
	_limpar(_aviso)
	_aviso.visible = true
	_rolo.visible = false
	var t := UiKit.title(titulo, 20)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_child(t)
	_aviso.add_child(UiKit.fio())
	var l := UiKit.label(texto, 14, UiKit.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_child(l)
	if tentar:
		var b := UiKit.botao("Tentar de novo", carregar, 14)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size.x = 190
		_aviso.add_child(b)


func carregar() -> void:
	_pedido += 1
	var este := _pedido
	_limpar(_podio)
	_limpar(_lista)
	_limpar(_meu)
	_meu.visible = false
	_podio.visible = false
	_dizer("Consultando os nomes", "Buscando a lista no servidor...")
	var r: Dictionary = {}
	if de_mentira.is_valid():
		r = de_mentira.call(_cat)
	else:
		r = await Conta.ranking(_cat)
	if este != _pedido or not is_instance_valid(self) or not is_inside_tree():
		return
	if not bool(r.get("ok", false)):
		var erro := str(r.get("erro", ""))
		_dizer("A lista não abriu", (erro if erro != "" else "Sem internet.") + "\nO seu progresso continua contando para o Top Rank.", true)
		return
	var lista: Array = r.get("lista", [])
	if lista.is_empty():
		_dizer("Ninguém aqui ainda", "Esta lista está vazia. O primeiro nome pode ser o seu.")
	else:
		_aviso.visible = false
		_rolo.visible = true
		_podio.visible = true
		_rolo.scroll_vertical = 0
		# segundo, primeiro (mais alto) e terceiro, como num pódio
		for k in [1, 0, 2]:
			_podio.add_child(_trofeu(lista[k] if k < lista.size() else {}, k))
		for i in range(3, lista.size()):
			_lista.add_child(_linha(lista[i], i % 2 == 0))
		if lista.size() <= 3:
			var l := UiKit.label("Só estes nomes por enquanto. A quarta linha está esperando você.", 14, UiKit.DIM)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_lista.add_child(l)
	_mostrar_meu(r)


func _eh_meu(n: Dictionary) -> bool:
	return nome.strip_edges() != "" and str(n.get("nome", "")).to_lower() == nome.strip_edges().to_lower()


func _mostrar_meu(r: Dictionary) -> void:
	var eu: Dictionary = r.get("eu", {}) if r.get("eu", {}) is Dictionary else {}
	_meu.visible = true
	if eu.is_empty() or int(eu.get("pos", 0)) <= 0:
		var texto := "Entre com um personagem da sua conta para aparecer aqui." if nome == "" else "%s ainda não entrou nesta lista. Jogue com a conta ligada para aparecer." % nome
		var l := UiKit.label(texto, 13, UiKit.TEXTO)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_meu.add_child(l)
		return
	var h := _colunas(int(eu.pos), nome if nome != "" else "Você", vocacao, float(eu.get("valor", 0)), Color.WHITE)
	_meu.add_child(h)


## Uma linha: posição, retrato, nome, classe e valor.
func _linha(n: Dictionary, clara: bool) -> Control:
	var p := PanelContainer.new()
	var meu := _eh_meu(n)
	p.add_theme_stylebox_override("panel", UiKit.inner(Color(UiKit.APERTO, 0.85) if meu else Color(UiKit.NOITE2, 0.62 if clara else 0.30), UiKit.ARCANO if meu else Color(UiKit.FIO, 0.0), 4, 4))
	p.add_child(_colunas(int(n.get("pos", 0)), str(n.get("nome", "?")), str(n.get("vocacao", "")), float(n.get("valor", 0)), Color.WHITE if meu else UiKit.TEXTO))
	return p


func _colunas(pos: int, quem: String, voc: String, valor: float, cor: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var a := UiKit.title("%dº" % pos, 16, METAIS[pos - 1] if pos >= 1 and pos <= 3 else UiKit.TITULO)
	a.custom_minimum_size = Vector2(54, 0)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(a)
	if voc != "":
		h.add_child(Retrato.new().de(voc, Vector2(30, 30)))
	var b := UiKit.label(quem, 15, cor)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(b)
	var c := UiKit.label(MageClass.display_name(voc) if voc != "" else "", 13, UiKit.DIM)
	c.custom_minimum_size = Vector2(96, 0)
	h.add_child(c)
	var d := UiKit.label(_valor(valor, true), 16, UiKit.MOEDA if pos <= 3 else UiKit.ARCANO_LUZ)
	d.custom_minimum_size = Vector2(84, 0)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(d)
	for l in [a, b, c, d]:
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return h


## Um dos três primeiros: moldura de metal com o herói da classe dentro.
func _trofeu(n: Dictionary, k: int) -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.18 if k == 0 else 1.0
	v.add_theme_constant_override("separation", 2)
	v.alignment = BoxContainer.ALIGNMENT_END
	var q := Trofeu.new()
	q.lugar = k
	q.vocacao = str(n.get("vocacao", ""))
	q.vazio = n.is_empty()
	q.custom_minimum_size = Vector2(0, 268 if k == 0 else 218)
	v.add_child(q)
	var metal: Color = METAIS[k]
	var t := UiKit.title(str(n.get("nome", "Vaga aberta")), 19 if k == 0 else 16, metal if not n.is_empty() else UiKit.DIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(t)
	var voc := str(n.get("vocacao", ""))
	var c := UiKit.label(MageClass.display_name(voc) if voc != "" else " ", 12, UiKit.DIM)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(c)
	var val := UiKit.label(_valor(float(n.get("valor", 0))) if not n.is_empty() else " ", 17 if k == 0 else 15, Color.WHITE, true)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	var base := Control.new()                          # o degrau: o primeiro fica mais alto
	base.custom_minimum_size = Vector2(0, [26, 12, 0][k])
	v.add_child(base)
	return v


## Rosto da classe num quadrinho.
class Retrato:
	extends Control
	var arte := ""
	var parte := Rect2()
	var _tex: Texture2D            # presa aqui: solta no fim do _draw, a imagem sairia branca

	func de(voc: String, lado: Vector2) -> Retrato:
		var a: Array = ARTE.get(voc, [])
		if not a.is_empty():
			arte = str(a[0])
			parte = a[1]
			_tex = load("res://assets/abertura/%s.webp" % arte)
		custom_minimum_size = lado
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, UiKit.POCO)
		if arte != "":
			var t := _tex
			var q := Vector2(t.get_width() / 8.0, t.get_height())
			var lado := parte.size.x * q.x
			draw_texture_rect_region(t, r.grow(-1.0), Rect2(parte.position * q, Vector2(lado, lado)), Color(1.35, 1.35, 1.4))
		draw_rect(r, UiKit.FIO, false, 1.0)


class Trofeu:
	extends Control
	const Moldura := preload("res://scripts/ui/moldura.gd")
	var lugar := 0
	var vocacao := ""
	var vazio := false
	var _q := -1
	var _tex: Texture2D

	func _ready() -> void:
		if ARTE.has(vocacao):
			_tex = load("res://assets/abertura/%s.webp" % str(ARTE[vocacao][0]))

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		var q := int(Time.get_ticks_msec() * 0.005) % 8
		if q != _q:
			_q = q
			queue_redraw()

	func _draw() -> void:
		var metal: Color = METAIS[lugar]
		var arco: Texture2D = Moldura.tex("retrato")
		var prop := float(arco.get_width()) / float(arco.get_height())
		var alto := minf(size.y - 34.0, size.x / prop)
		var quadro := Rect2((size.x - alto * prop) * 0.5, size.y - 34.0 - alto, alto * prop, alto)
		var dentro := Rect2(quadro.position + quadro.size * Vector2(0.13, 0.17), quadro.size * Vector2(0.74, 0.76))
		draw_rect(dentro, Color(0.020, 0.022, 0.050))
		for i in 6:                                     # luz do metal subindo do chão
			var k := 1.0 - i / 6.0
			draw_rect(Rect2(dentro.position.x, dentro.end.y - dentro.size.y * 0.7 * k, dentro.size.x, dentro.size.y * 0.7 * k), Color(metal, 0.035))
		var a: Array = ARTE.get(vocacao, [])
		if not a.is_empty():
			var t := _tex
			var q := Vector2(t.get_width() / 8.0, t.get_height())
			var parte := Rect2(q * Vector2(0.02, 0.0), q * Vector2(0.96, 0.96))
			parte.size.y = minf(parte.size.y, parte.size.x * dentro.size.y / dentro.size.x)
			parte.size.x = parte.size.y * dentro.size.x / dentro.size.y
			parte.position.x = (q.x - parte.size.x) * 0.5
			parte.position.x += maxi(_q, 0) * q.x
			draw_texture_rect_region(t, dentro, parte, Color(1.3, 1.3, 1.35))
		draw_texture_rect(arco, quadro, false, metal.lerp(Color.WHITE, 0.10) if not vazio else Color(0.5, 0.5, 0.6, 0.7))
		var f := UiKit.fonte_titulo()
		var tam := 26 if lugar == 0 else 21
		var s := "%dº" % (lugar + 1)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := Vector2((size.x - w) * 0.5, size.y - 9.0)
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0.01, 0.01, 0.03, 0.95))
		draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, metal)
