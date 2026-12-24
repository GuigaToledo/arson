extends PanelContainer
## Vitrine do menu inicial: o que existe no jogo, com os desenhos do próprio jogo e os números lidos dos dados.
## Sem class_name: quem usa é title_screen.gd.

const TROCA := 7.0
const Progressao := preload("res://scripts/game/progressao.gd")

var _paginas: Array = []
var _i := -1
var _onde := Rect2()
var _t := 0.0
var _palco: Control
var _titulo: Label
var _texto: Label
var _bolas: HBoxContainer


## Um boneco do jogo (monstro ou invocação) tocando uma animação, desenhado direto da folha.
class Bicho:
	extends Control
	var tex: Texture2D
	var info: Dictionary = {}
	var linha := 2
	var ritmo := 8.0
	var alto := 1.0
	var _q := -1

	func carregar(pasta: String, anim: String, dir: int, r: float, tam: float) -> Bicho:
		linha = dir
		ritmo = r
		alto = tam
		var js = JSON.parse_string(FileAccess.get_file_as_string(pasta + "/sprites.json"))
		if js is Dictionary and js.anims.has(anim):
			info = js.anims[anim]
			for e in [".webp", ".png"]:
				if ResourceLoader.exists(pasta + "/" + anim + e):
					tex = load(pasta + "/" + anim + e)
					break
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _process(_d: float) -> void:
		var q := int(Time.get_ticks_msec() * 0.001 * ritmo)
		if q != _q:
			_q = q
			queue_redraw()

	func _draw() -> void:
		if tex == null or info.is_empty():
			return
		var n := int(info.n)
		var c := maxi(_q, 0) % n
		var w := float(info.quadro[0])
		var h := float(info.quadro[1])
		var pe := Vector2(info.pe[0], info.pe[1])
		var e := size.y / 300.0 * alto
		var o := Vector2(size.x * 0.5, size.y * 0.93)
		if info.has("recortes"):
			var r: Array = info.recortes[linha * n + c]
			draw_texture_rect_region(tex, Rect2(o + (Vector2(r[4], r[5]) - pe) * e, Vector2(r[2], r[3]) * e), Rect2(r[0], r[1], r[2], r[3]))
		else:
			draw_texture_rect_region(tex, Rect2(o - pe * e, Vector2(w, h) * e), Rect2(c * w, linha * h, w, h))


## Imagem parada ou folha simples (colunas x linhas).
class Folha:
	extends Control
	var tex: Texture2D
	var col := 1
	var lin := 1
	var linha := 0
	var ritmo := 0.0
	var _q := -1

	func carregar(c: String, colunas := 1, linhas := 1, l := 0, r := 0.0) -> Folha:
		tex = load(c)
		col = colunas
		lin = linhas
		linha = l
		ritmo = r
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _process(_d: float) -> void:
		var q := int(Time.get_ticks_msec() * 0.001 * ritmo) % col
		if q != _q:
			_q = q
			queue_redraw()

	func _draw() -> void:
		var q := Vector2(tex.get_width() / float(col), tex.get_height() / float(lin))
		var e := minf(size.x / q.x, size.y * 0.94 / q.y)
		draw_texture_rect_region(tex, Rect2(Vector2((size.x - q.x * e) * 0.5, size.y * 0.97 - q.y * e), q * e), Rect2(Vector2(maxi(_q, 0), linha) * q, q))


## "onde" = o canto da tela que a vitrine ocupa.
func montar(onde: Rect2) -> void:
	position = onde.position
	_onde = onde
	add_theme_stylebox_override("panel", UiKit.quadro(16.0))
	var bichos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/monstros.json"))
	var chefes := 0
	var tipos := 0
	for k in bichos:
		if bichos[k] is Dictionary and not bichos[k].get("dummy", false):
			tipos += 1
			if bichos[k].get("chefe", false):
				chefes += 1
	var magias := {}
	for v in MageClass.CRIAVEIS:
		for id in Progressao.da_classe(v):
			magias[id] = true
	var mo := "res://assets/monstros/"
	var su := "res://assets/summons/"
	var ab := "res://assets/abertura/"
	var ob := "res://assets/objetos/"
	_paginas = [
		["%d chefes" % chefes, "Dragões, titãs e reis mortos, cada um com o próprio golpe. O aviso aparece no chão: saia ou morra.",
			func(): return [Bicho.new().carregar(mo + "dragao", "cast", 2, 7.0, 1.55)]],
		["3 classes, %d magias" % magias.size(), "Arcanista, Druida e Necromancer. Do nível 1 ao 400 sempre há um poder novo esperando.",
			func(): return [Folha.new().carregar(ab + "arcano.webp", 8, 1, 0, 5.0), Folha.new().carregar(ab + "necro.webp", 8, 1, 0, 5.0), Folha.new().carregar(ab + "druida.webp", 8, 1, 0, 5.0)]],
		["Um exército só seu", "O Necromancer levanta quem matou, até chefes. O Ceifador e o Rei do Abismo lutam ao lado dele.",
			func(): return [Bicho.new().carregar(su + "ceifador", "idle", 1, 6.0, 1.22), Bicho.new().carregar(su + "rei_abismo", "idle", 2, 5.0, 1.30)]],
		["%d criaturas" % tipos, "Do rato da vila ao Colosso Prismático: cemitérios, selvas, geleiras e vulcões cheios de caça.",
			func(): return [Bicho.new().carregar(mo + "minotauro", "walk", 1, 9.0, 1.40), Bicho.new().carregar(mo + "demonio", "idle", 2, 6.0, 1.45), Bicho.new().carregar(mo + "lich", "cast", 3, 7.0, 1.40)]],
		["Monte e voe", "Nuvem voadora, dragão esqueleto e asas: atravesse o continente por cima dos monstros.",
			func(): return [Folha.new().carregar("res://assets/vf/magia/necro_dragao.webp", 8, 8, 1, 9.0)]],
		["Tudo feito à mão", "Mineração, ferraria, couro, joias, runas, livros e fazendas. O seu equipamento sai da sua oficina.",
			func(): return [Folha.new().carregar(ob + "faz_colmeia.png"), Folha.new().carregar(ob + "faz_armacao_x.png"), Folha.new().carregar(ob + "faz_ovos.png")]],
	]
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	add_child(col)
	_palco = Control.new()
	_palco.custom_minimum_size = Vector2(0, 110)
	_palco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_palco.clip_contents = true
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_palco)
	_titulo = UiKit.title("", 19)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_titulo)
	_texto = UiKit.label("", 13, Color(0.9, 0.83, 0.74))
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.custom_minimum_size = Vector2(onde.size.x - 34.0, 52)
	col.add_child(_texto)
	_bolas = HBoxContainer.new()
	_bolas.alignment = BoxContainer.ALIGNMENT_CENTER
	_bolas.add_theme_constant_override("separation", 5)
	col.add_child(_bolas)
	for k in _paginas.size():
		var g := TextureRect.new()
		g.texture = _gema()
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		g.custom_minimum_size = Vector2(18, 18)
		g.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed:
				_ir(k))
		_bolas.add_child(g)
	_ir(0)


static func _gema() -> Texture2D:
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/abertura/brasas.webp")
	a.region = Rect2(0, 0, 48, 48)
	return a


func _ir(k: int) -> void:
	_i = posmod(k, _paginas.size())
	_t = 0.0
	for c in _palco.get_children():
		c.queue_free()
	var p: Array = _paginas[_i]
	_titulo.text = p[0]
	_texto.text = p[1]
	var lista: Array = (p[2] as Callable).call()
	for j in lista.size():
		var n: Control = lista[j]
		_palco.add_child(n)
		n.anchor_left = float(j) / lista.size() - (0.06 if lista.size() > 1 else 0.0)
		n.anchor_right = float(j + 1) / lista.size() + (0.06 if lista.size() > 1 else 0.0)
		n.anchor_bottom = 1.0
	for j in _bolas.get_child_count():
		_bolas.get_child(j).modulate = Color.WHITE if j == _i else Color(0.42, 0.36, 0.36, 0.8)


func _process(d: float) -> void:
	size = _onde.size      # o texto que quebra linha não pode esticar o quadro
	position = _onde.position
	_t += d
	var a := clampf(minf(_t / 0.45, (TROCA - _t) / 0.35), 0.0, 1.0)
	_palco.modulate.a = a
	_titulo.modulate.a = a
	_texto.modulate.a = a
	if _t >= TROCA:
		_ir(_i + 1)
