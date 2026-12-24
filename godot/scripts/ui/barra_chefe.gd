extends Control
## Nome e vida do chefe que está lutando comigo, logo abaixo do painel do Grande Sábio. Aparece quando ele mira em mim
## ou nas minhas invocações e some quando larga de todos nós. Com mais de um, mostra o que eu escolhi como alvo, senão o mais perto. Sem class_name: use preload.

const LARG := 300.0
const ALT := 38.0
const TOPO := 76.0                  # o painel do Sábio vai até 72
const TOLERA := 0.5                 # segundos sem alvo antes de sumir (ele reescolhe o alvo a cada 0,4 s)
const OURO := Color(1.0, 0.82, 0.38)

var player: Node2D
var chefe: Monster
var regiao: Control                 # nome da região: desce para não ficar por cima da barra
var _sem := 0.0
var _fade := 0.0
var _rastro := 1.0                  # a parte clara, que desce atrás da vida
var _nome: Label
var _num: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -LARG * 0.5
	offset_right = LARG * 0.5
	offset_top = TOPO
	offset_bottom = TOPO + ALT
	visible = false
	_nome = _rotulo(12, OURO, Rect2(0, 1, LARG, 17))
	_num = _rotulo(10, Color.WHITE, Rect2(0, 17, LARG, 16))


func _rotulo(tam: int, cor: Color, r: Rect2) -> Label:
	var l := UiKit.label("", tam, cor, true)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _luta(m) -> bool:
	return m is Monster and m.boss and not m.dead and m.visible and not m.info.get("dummy", false) and m.mira_em(player)


func _escolher() -> Monster:
	if not is_instance_valid(player) or player.dead:
		return null
	if is_instance_valid(player.foe) and _luta(player.foe):
		return player.foe
	var melhor: Monster = null
	var bd := 1e9
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.boss and _luta(m):
			var d := player.global_position.distance_squared_to(m.global_position)
			if m == chefe:
				d *= 0.6      # não fica pulando de um para o outro
			if d < bd:
				bd = d
				melhor = m
	return melhor


func _process(delta: float) -> void:
	var novo := _escolher()
	if novo != null:
		if novo != chefe:
			chefe = novo
			_rastro = _fracao()
		_sem = 0.0
	else:
		_sem += delta
	var valido := is_instance_valid(chefe)
	# morto: a barra vazia fica um instante; largou de mim: some
	var fica: bool = valido and (_sem < (1.4 if chefe.dead else TOLERA)) and is_instance_valid(player) and not player.dead
	_fade = move_toward(_fade, 1.0 if fica else 0.0, delta * 5.0)
	visible = _fade > 0.01
	modulate.a = _fade
	if regiao != null:
		regiao.offset_top = TOPO + ALT + 4.0 if visible else 70.0
		regiao.offset_bottom = regiao.offset_top + 50.0
	if not visible:
		chefe = null
		return
	if valido:
		var f := _fracao()
		_rastro = f if f > _rastro else move_toward(_rastro, f, delta * maxf(0.12, (_rastro - f) * 1.5))
		_nome.text = "%s  ·  Nv %d" % [chefe.display_name, chefe.level]
		var hp := 0 if chefe.dead else maxi(1, ceili(chefe.hp))
		_num.text = "%s / %s  (%d%%)" % [Medidor.texto(hp), Medidor.texto(int(chefe.max_hp)), 0 if chefe.dead else maxi(1, ceili(f * 100.0))]
	queue_redraw()


func _fracao() -> float:
	return 0.0 if not is_instance_valid(chefe) or chefe.dead else clampf(chefe.hp / maxf(1.0, chefe.max_hp), 0.0, 1.0)


func _corte(r: Rect2, c: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + r.size.y * 0.5), Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, a.y + r.size.y * 0.5)])


func _draw() -> void:
	var r := Rect2(0, 19, size.x, 15)
	var fundo := _corte(r, 7.0)
	draw_colored_polygon(fundo, Color(0.05, 0.02, 0.03, 0.86))
	var dentro := Rect2(r.position + Vector2(7, 2), r.size - Vector2(14, 4))
	var f := _fracao()
	if _rastro > f:
		draw_rect(Rect2(dentro.position, Vector2(dentro.size.x * _rastro, dentro.size.y)), Color(1.0, 0.78, 0.55, 0.85))
	var w := dentro.size.x * f
	draw_rect(Rect2(dentro.position, Vector2(w, dentro.size.y)), Color(0.70, 0.07, 0.09))
	draw_rect(Rect2(dentro.position, Vector2(w, dentro.size.y * 0.45)), Color(0.92, 0.22, 0.20))
	draw_polyline(fundo + PackedVector2Array([fundo[0]]), OURO, 1.5)
