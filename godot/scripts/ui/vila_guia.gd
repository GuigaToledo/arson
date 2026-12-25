extends CanvasLayer
## Quadro do treinamento da Vila do Cais Velho, no alto da tela: o que fazer agora, com a tecla certa, e quanto falta.
## Também percebe o que não passa por outro lugar (andar, câmera, teclas) e cuida do ataque à vila. Sem class_name: use load().

const Vila := preload("res://scripts/game/vila.gd")
const TECLAS := {"mapa": "mapa", "ficha": "ficha"}

var player: Player
var _caixa: PanelContainer
var _titulo: Label
var _texto: Label
var _conta: Label
var _barra: ProgressBar
var _pular: Button
var _certeza := false
var _t := 0.0
var _feito_t := 0.0
var _antes := Vector2.INF
var _anda := 0.0
var _zoom := 0.0
var _passo := ""
var _pede_t := 0.0
var _fogo_t := 0.0
var _casas: Array = []


func _ready() -> void:
	layer = 9
	add_to_group("vila_guia")
	_caixa = PanelContainer.new()
	var est: StyleBox = UiKit.quadro(16.0)
	_caixa.add_theme_stylebox_override("panel", est)
	_caixa.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caixa.offset_top = 14
	_caixa.custom_minimum_size = Vector2(470, 0)
	add_child(_caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	_caixa.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	_titulo = UiKit.label("", 18, UiKit.TITULO, true)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_titulo)
	_conta = UiKit.label("", 12, UiKit.AVISO, true)
	topo.add_child(_conta)
	_texto = UiKit.label("", 14, UiKit.TEXTO, true)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(440, 0)
	v.add_child(_texto)
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(0, 6)
	_barra.max_value = 1.0
	_barra.add_theme_stylebox_override("background", UiKit.inner(Color(0.03, 0.02, 0.02, 0.9), UiKit.FIO, 2, 0))
	_barra.add_theme_stylebox_override("fill", UiKit.inner(UiKit.ARCANO, UiKit.FIO, 2, 0))
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 10)
	v.add_child(pe)
	_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pe.add_child(_barra)
	_pular = UiKit.botao("Pular o treinamento", _ao_pular, 11)
	_pular.focus_mode = Control.FOCUS_NONE
	pe.add_child(_pular)
	if Vila.n_passo(player) < 13 and Settings.pausa.is_empty():
		Settings.alternar_pausa()      # os primeiros passos são na mão; o Grande Sábio entra no passo dele
	_atualizar()


func _ao_pular() -> void:
	if not _certeza:
		_certeza = true
		_pular.text = "Pular mesmo? Você ganha o conjunto e vai para a cidade"
		get_tree().create_timer(5.0).timeout.connect(func():
			if is_instance_valid(self) and _certeza:
				_certeza = false
				_pular.text = "Pular o treinamento")
		return
	Vila.terminar(player, true)
	_para_a_cidade(player.get_parent().get_parent().map.spawn)


func embarcar() -> void:
	Vila.terminar(player)
	_para_a_cidade(Vila.ponto("porto_cidade"))
	CombatText.add(player.global_position + Vector2(0, -160), "Bem-vindo à cidade! Procure a Lira, no templo", Color(1, 0.9, 0.5), true)


func _para_a_cidade(g: Vector2) -> void:
	var isl: Node = player.get_parent().get_parent()
	player.spawn_pos = Iso.to_screen(isl.map.spawn)
	Vila.viajar(player, isl, g)
	queue_free()


func _input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.echo or not Vila.ativa(player) or player.Teclas.esperando:
		return
	var id := str(Vila.passo(player).id)
	if id == "menu" and k.physical_keycode == KEY_ESCAPE:
		Vila.evento(player, "menu")
	elif TECLAS.has(id) and player.Teclas.acao(player.Teclas.do_evento(k)) == TECLAS[id]:
		Vila.evento(player, id)


func _process(d: float) -> void:
	if player == null or not is_instance_valid(player) or not Vila.ativa(player):
		queue_free()
		return
	_t -= d
	_feito_t -= d
	var id := str(Vila.passo(player).id)
	if id == "ataque":
		_ataque(d)
	if _t > 0.0:
		return
	_t = 0.2
	var aqui := Iso.to_grid(player.global_position)
	if id == "andar" and _antes != Vector2.INF:
		_anda += minf(aqui.distance_to(_antes), 2.0)
		if _anda >= 1.0:
			Vila.evento(player, "andar", int(_anda))
			_anda -= int(_anda)
	_antes = aqui
	if id == "zoom" and _zoom > 0.0 and not is_equal_approx(_zoom, Settings.zoom):
		Vila.evento(player, "zoom")
	_zoom = Settings.zoom
	if id == "menu" and get_tree().get_nodes_in_group("menu_aberto").size() > 0:
		Vila.evento(player, "menu")
	if id == "sabio" and Settings.pausa.is_empty():
		Vila.evento(player, "sabio")
	var feito: Dictionary = Vila.conferir(player)
	if not feito.is_empty():
		_festa(feito)
	_atualizar()


func _festa(s: Dictionary) -> void:
	_feito_t = 1.2
	CombatText.add(player.global_position + Vector2(0, -150), "%s: feito!" % s.t, Color(1, 0.9, 0.5), true)
	SpellFx.ring(player.get_parent(), player.global_position, 1.4, Color(1.0, 0.85, 0.45), 0.5)
	_caixa.pivot_offset = Vector2(_caixa.size.x * 0.5, 0)
	var tw := create_tween()
	tw.tween_property(_caixa, "scale", Vector2(1.04, 1.04), 0.12)
	tw.tween_property(_caixa, "scale", Vector2.ONE, 0.2)


func _atualizar() -> void:
	var s: Dictionary = Vila.passo(player)
	var n: int = Vila.contagem(player)
	var q := int(s.quer)
	_titulo.text = str(s.t)
	_texto.text = Vila.frase(player, s)
	_conta.text = ("%d de %d   ·   " % [n, q] if q > 1 and str(s.id) != "andar" else "") + "Passo %d de %d" % [Vila.n_passo(player) + 1, Vila.total(player)]
	_barra.value = (Vila.n_passo(player) + float(n) / maxf(1.0, q)) / Vila.total(player)
	_caixa.visible = not NpcDialog.talking
	if str(s.id) != _passo:
		_passo = str(s.id)
		_caixa.size = Vector2.ZERO
		var hud = get_tree().get_first_node_in_group("quests_hud")
		if hud != null:
			hud.seguindo = "tut"
			hud.atualizar()


# ------------------------------------------------------------ o ataque
## Pede a leva de bandidos ao servidor (sem servidor, valem os que rondam a estrada) e põe brasas nos telhados.
func _ataque(d: float) -> void:
	_pede_t -= d
	_fogo_t -= d
	if _pede_t <= 0.0 and Rules.gdist(player.global_position, Iso.to_screen(Vila.ponto("ataque"))) < 26.0:
		_pede_t = 40.0
		CombatText.add(player.global_position + Vector2(0, -170), "O sino da vila toca: ATAQUE!", Color(1, 0.45, 0.3), true)
		if NetSync.inst != null and NetSync.inst.enabled:
			NetSync.inst.send({"t": "comuna", "op": "vila_ataque", "r": 0})
	if _fogo_t > 0.0:
		return
	_fogo_t = 0.8
	if _casas.is_empty():
		_casas = player.get_parent().get_parent().predios.values().filter(func(b): return str(b.id).begins_with("vila_"))
	var perto := _casas.filter(func(b): return Rules.gdist(player.global_position, Iso.to_screen(b.og + b.rect.size * 0.5)) < 24.0)
	if perto.is_empty():
		return
	var b: Building = perto[randi() % perto.size()]
	var onde := Iso.to_screen(b.og + b.rect.size * Vector2(randf_range(0.2, 0.8), randf_range(0.2, 0.8))) + Vector2(0, -170)
	load("res://scripts/world/fogo_fx.gd").labareda(player.get_parent(), onde, randf_range(70.0, 120.0), randf_range(110.0, 170.0), 3.4, 1.0, 40)
