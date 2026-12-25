## Parte 6 de 7: a visão de jogo (editar vendo o cenário como na partida) e o desenho só do que está
## na tela. Fica entre editor_edicao.gd e editor.gd na cadeia de herança.
extends "res://editor/editor_edicao.gd"

var visao_jogo := false
var visao_noite := false
var previa_mundo: Node2D
var _vista: SubViewportContainer
var _porta_vista: SubViewport
var _camera: Camera2D
var _marcas := {}
var _conferir := 0.0
var _btn_jogo: Button
var _btn_noite: CheckBox
var _btn_telhado: CheckBox
var visao_telhados := true


# ------------------------------------------------------------ desenhar só o que está na tela
func visivel(p: Vector2, folga := 130.0) -> bool:
	return p.x > -folga and p.y > -folga and p.x < tela.size.x + folga and p.y < tela.size.y + folga


func visivel_quadro(q: PackedVector2Array) -> bool:
	var r := Rect2(q[0], Vector2.ZERO)
	for p in q:
		r = r.expand(p)
	return r.intersects(Rect2(Vector2.ZERO, tela.size).grow(40))


## Pedaço do mapa (em tiles) que aparece na tela.
func area_na_tela(folga := 6.0) -> Rect2:
	var r := Rect2(na_grade(Vector2.ZERO), Vector2.ZERO)
	for c in [Vector2(tela.size.x, 0), tela.size, Vector2(0, tela.size.y)]:
		r = r.expand(na_grade(c))
	return r.grow(folga)


# ------------------------------------------------------------ visão de jogo
func _montar_barra(topo: Container) -> void:
	_btn_jogo = _botao("Ver como no jogo (J)", func(): ver_como_no_jogo(not visao_jogo))
	_btn_jogo.toggle_mode = true
	_btn_jogo.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	topo.add_child(_btn_jogo)
	_btn_noite = CheckBox.new()
	_btn_noite.text = "Noite"
	_btn_noite.focus_mode = Control.FOCUS_NONE
	_btn_noite.visible = false
	_btn_noite.toggled.connect(func(v):
		visao_noite = v
		if previa_mundo:
			previa_mundo.noite(v))
	topo.add_child(_btn_noite)
	_btn_telhado = CheckBox.new()
	_btn_telhado.text = "Telhados"
	_btn_telhado.button_pressed = true
	_btn_telhado.focus_mode = Control.FOCUS_NONE
	_btn_telhado.visible = false
	_btn_telhado.toggled.connect(mostrar_telhados)
	topo.add_child(_btn_telhado)
	super(topo)


func mostrar_telhados(ligados: bool) -> void:
	visao_telhados = ligados
	if previa_mundo:
		previa_mundo.telhados(ligados)


func ver_como_no_jogo(ligar: bool) -> void:
	visao_jogo = ligar
	_btn_jogo.set_pressed_no_signal(ligar)
	_btn_noite.visible = ligar
	_btn_telhado.visible = ligar
	if ligar:
		if not iso:
			_trocar_visao()
		if previa_mundo == null:
			_diz("Montando o cenário do jogo… (alguns segundos na primeira vez)")
			await get_tree().process_frame  # deixa o aviso aparecer antes da espera
			await get_tree().process_frame
			_criar_vista()
		_vista.visible = true
		_porta_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if zoom < 0.5:
			zoom = 1.0
		_sincronizar_vista()
		_diz("Vendo como no jogo. Edite normalmente; J volta para o mapa.")
	elif _vista:
		_vista.visible = false
		_porta_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_diz("")
	tela.queue_redraw()


func _criar_vista() -> void:
	_vista = SubViewportContainer.new()
	_vista.stretch = true
	_vista.show_behind_parent = true  # o cenário fica atrás das marcações do editor
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista.set_anchors_preset(Control.PRESET_FULL_RECT)
	_porta_vista = SubViewport.new()
	_porta_vista.disable_3d = true
	_porta_vista.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	_porta_vista.size = Vector2i(maxi(2, int(tela.size.x)), maxi(2, int(tela.size.y)))
	_vista.add_child(_porta_vista)
	previa_mundo = load("res://editor/previa_jogo.gd").new()
	_porta_vista.add_child(previa_mundo)
	_camera = Camera2D.new()
	_porta_vista.add_child(_camera)
	tela.add_child(_vista)
	tela.move_child(_vista, 0)  # o minimapa continua por cima
	_camera.make_current()
	_marcas = {}
	previa_mundo.noite(visao_noite)
	previa_mundo.telhados(visao_telhados)


## Impressão de cada parte do cenário: só o que mudou é montado de novo.
func _impressoes() -> Dictionary:
	return {"chao": hash(linhas),
		"predios": hash(predios),
		"muros": hash([linhas, cidade.get("portoes"), cidade.get("castelo")]),
		"enfeites": hash([cidade.get("objetos"), cidade.get("lampioes"), cidade.get("runas"), cidade.get("plantacao"), cidade.get("criadouro"), cidade.get("praca"), continente.get("grade")]),
		"bichos": hash([spawns, regioes, niveis]),
		"gente": hash([cidade.get("moradores"), cidade.get("guardas"), cidade.get("viajante"), cidade.get("pescador")])}


## Monta de novo o que foi editado desde a última vez.
func atualizar_previa() -> Array:
	var feito: Array = []
	if previa_mundo == null:
		return feito
	var agora := _impressoes()
	if agora.chao != _marcas.get("chao"):
		previa_mundo.montar_chao(linhas)
		previa_mundo.soltar_mato()
		feito.append("chao")
	for parte in ["predios", "muros", "enfeites", "recursos", "bichos", "gente"]:
		if agora[parte] != _marcas.get(parte):
			previa_mundo.call("montar_" + parte, self)
			feito.append(parte)
	if feito.has("enfeites"):
		previa_mundo.soltar_mato()  # as clareiras das estações podem ter mudado
	_marcas = agora
	return feito


func _sincronizar_vista() -> void:
	atualizar_previa()
	_camera.position = cam
	_camera.zoom = Vector2(zoom, zoom)
	previa_mundo.atualizar_vista(area_na_tela(), 12)


func _processar_vista(delta: float) -> void:
	if not visao_jogo or previa_mundo == null or dados.visible:
		return
	_camera.position = cam
	_camera.zoom = Vector2(zoom, zoom)
	_conferir -= delta
	# depois de soltar o mouse, o que mudou aparece no cenário
	if _conferir <= 0.0 and not _pintando and not _movendo and _grupo_ant == Vector2.INF:
		_conferir = 0.5
		atualizar_previa()
	if previa_mundo.atualizar_vista(area_na_tela(), 2) > 0:
		tela.queue_redraw()


func _tecla_extra(k: InputEventKey) -> bool:
	if k.keycode == KEY_J and not k.ctrl_pressed and not dados.visible:
		ver_como_no_jogo(not visao_jogo)
		return true
	return super(k)
