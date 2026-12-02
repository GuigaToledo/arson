class_name WeatherFx
extends CanvasLayer
## Parte gráfica do clima (Weather só calcula; aqui só se desenha). Tudo é leve: UM nó desenha as
## gotas, os flocos e as folhas com algumas dezenas de traços reutilizados (nada de criar e destruir nós),
## as sombras das nuvens são um shader simples, e o relâmpago é um clarão curto. A quantidade de gotas
## depende da qualidade gráfica do jogo; a simulação do clima é a mesma em qualquer qualidade.

var weather: Weather
var _tela: Node2D
var _nuvens: ColorRect
var _clarao: ColorRect
var _nuv_mat: ShaderMaterial
var _gx := PackedFloat32Array()  # posição x/y e velocidade de cada partícula (reaproveitadas)
var _gy := PackedFloat32Array()
var _gv := PackedFloat32Array()
var _gs := PackedFloat32Array()  # sorteio fixo de cada partícula (tamanho/fase)
var _folhas_x := PackedFloat32Array()
var _folhas_y := PackedFloat32Array()
var _folhas_f := PackedFloat32Array()
var _desloc := Vector2.ZERO
var _lv := 3
const MAX_GOTAS := 520

const SHADER_NUVENS := "shader_type canvas_item;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float cobertura = 0.5;
uniform vec2 desloc = vec2(0.0);
uniform float forca = 0.3;
void fragment() {
	float n = texture(ruido, UV * vec2(1.6, 0.9) + desloc).r;
	float a = smoothstep(1.0 - cobertura, 1.0 - cobertura + 0.28, n) * forca;
	COLOR = vec4(0.02, 0.03, 0.07, a);
}
"


func _ready() -> void:
	layer = 1
	_tela = Node2D.new()
	_tela.draw.connect(_desenhar)
	add_child(_tela)
	_nuvens = ColorRect.new()
	_nuvens.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nuvens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_NUVENS
	_nuv_mat = ShaderMaterial.new()
	_nuv_mat.shader = sh
	var tex := NoiseTexture2D.new()
	var rn := FastNoiseLite.new()
	rn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rn.frequency = 0.012
	tex.noise = rn
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	_nuv_mat.set_shader_parameter("ruido", tex)
	_nuvens.material = _nuv_mat
	_nuvens.visible = false
	add_child(_nuvens)
	_clarao = ColorRect.new()
	_clarao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clarao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clarao.color = Color(0.85, 0.9, 1.0, 0.0)
	add_child(_clarao)
	add_to_group("qualidade")
	_gx.resize(MAX_GOTAS)
	_gy.resize(MAX_GOTAS)
	_gv.resize(MAX_GOTAS)
	_gs.resize(MAX_GOTAS)
	for i in MAX_GOTAS:
		_gx[i] = randf()
		_gy[i] = randf()
		_gv[i] = randf_range(0.8, 1.25)
		_gs[i] = randf()
	for i in 40:
		_folhas_x.append(randf())
		_folhas_y.append(randf())
		_folhas_f.append(randf() * TAU)
	on_quality(Settings.level_now)


var _painel: Label


func _input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.echo or not Weather.dev() or weather == null:
		return
	match k.physical_keycode:
		KEY_F4:
			if _painel == null:
				_painel = Label.new()
				_painel.position = Vector2(10, 120)
				_painel.add_theme_font_size_override("font_size", 12)
				_painel.add_theme_color_override("font_outline_color", Color.BLACK)
				_painel.add_theme_constant_override("outline_size", 4)
				add_child(_painel)
			else:
				_painel.queue_free()
				_painel = null
		KEY_BRACKETRIGHT:
			weather.forcar((weather.estado + 1) % Weather.NOMES.size())
		KEY_BRACKETLEFT:
			weather.forcar((weather.estado + Weather.NOMES.size() - 1) % Weather.NOMES.size())
		KEY_BACKSLASH:
			weather.natural()
		KEY_EQUAL:
			WorldTime.deslocamento += WorldTime.ciclo() / 24.0
		KEY_MINUS:
			WorldTime.deslocamento -= WorldTime.ciclo() / 24.0


func on_quality(lv: int) -> void:
	_lv = lv


func ligar(w: Weather) -> void:
	weather = w
	w.relampago.connect(_relampago)


func _relampago(forca: float) -> void:
	# dois clarões seguidos, como um relâmpago de verdade, sem ficar piscando o tempo todo
	var tw := create_tween()
	_clarao.color.a = 0.0
	tw.tween_property(_clarao, "color:a", 0.34 * forca, 0.04)
	tw.tween_property(_clarao, "color:a", 0.06, 0.08)
	tw.tween_property(_clarao, "color:a", 0.26 * forca, 0.05)
	tw.tween_property(_clarao, "color:a", 0.0, 0.35)


## Quantidade de partículas desenhadas na qualidade atual (1-2 baixo, 3-4 médio, 5-6 alto).
func _fator() -> float:
	if _lv <= 2:
		return 0.2
	if _lv <= 4:
		return 0.55
	return 1.0


func _process(delta: float) -> void:
	if weather == null:
		return
	if _painel != null:
		_painel.text = weather.descricao() + "\n[F4 fecha]  ]  [  troca o clima   barra invertida: natural   =  e  -  mudam a hora"
	var w := weather
	var ativo := w.bioma != Weather.B.INTERIOR
	_tela.visible = ativo
	var sz := get_viewport().get_visible_rect().size
	# nuvens (sombras que passam pelo chão): só no médio e no alto
	_nuvens.visible = ativo and _lv >= 3 and w.nuvem > 0.25
	if _nuvens.visible:
		_desloc += w.vento_dir * (0.004 + 0.02 * w.vento) * delta
		_nuv_mat.set_shader_parameter("desloc", _desloc)
		_nuv_mat.set_shader_parameter("cobertura", clampf(w.nuvem * 0.85, 0.0, 0.95))
		_nuv_mat.set_shader_parameter("forca", 0.16 + 0.14 * w.nuvem)
	if not ativo:
		return
	var n := int(MAX_GOTAS * _fator() * maxf(w.chuva, w.neve * 0.7))
	var queda := 1.0 / 1.0
	var vx := w.vento_dir.x * (0.12 + 0.55 * w.vento)
	if w.chuva > 0.02:
		var vel := 1.1 + 0.8 * w.chuva
		for i in n:
			_gy[i] += delta * vel * _gv[i]
			_gx[i] += delta * vx * _gv[i] * 0.6
			if _gy[i] > 1.05:
				_gy[i] = -0.05
				_gx[i] = randf()
			if _gx[i] > 1.1:
				_gx[i] -= 1.2
			elif _gx[i] < -0.1:
				_gx[i] += 1.2
	elif w.neve > 0.02:
		for i in n:
			_gy[i] += delta * (0.07 + 0.08 * _gs[i]) * _gv[i] * (1.0 + 0.5 * w.vento) * queda
			_gx[i] += delta * (vx * 0.5 + sin(Time.get_ticks_msec() * 0.001 * (0.6 + _gs[i]) + _gs[i] * 20.0) * 0.02)
			if _gy[i] > 1.05:
				_gy[i] = -0.05
				_gx[i] = randf()
			if _gx[i] > 1.1:
				_gx[i] -= 1.2
			elif _gx[i] < -0.1:
				_gx[i] += 1.2
	# folhas de outono (só em bioma com árvores)
	if _folhas_ativas():
		for i in _folhas_x.size():
			_folhas_y[i] += delta * (0.05 + 0.05 * w.vento) * (0.7 + 0.6 * float(i % 5) / 5.0)
			_folhas_x[i] += delta * (vx * 0.8 + 0.02 * sin(Time.get_ticks_msec() * 0.0012 + _folhas_f[i]))
			_folhas_f[i] += delta * 2.0
			if _folhas_y[i] > 1.05:
				_folhas_y[i] = -0.05
				_folhas_x[i] = randf()
			if _folhas_x[i] > 1.1:
				_folhas_x[i] -= 1.2
			elif _folhas_x[i] < -0.1:
				_folhas_x[i] += 1.2
	_tela.queue_redraw()


func _folhas_ativas() -> bool:
	return weather != null and WorldTime.estacao() == 2 and weather.chuva < 0.5 and weather.neve < 0.05 \
		and (weather.bioma == Weather.B.FLORESTA or weather.bioma == Weather.B.PLANICIE) and _lv >= 3


func _desenhar() -> void:
	var w := weather
	if w == null:
		return
	var sz := get_viewport().get_visible_rect().size
	var n := int(MAX_GOTAS * _fator() * maxf(w.chuva, w.neve * 0.7))
	if w.chuva > 0.02 and n > 0:
		var pts := PackedVector2Array()
		pts.resize(n * 2)
		var comp := (12.0 + 14.0 * w.chuva) * (sz.y / 720.0)
		var dir := Vector2(w.vento_dir.x * (0.15 + 0.6 * w.vento), 1.0).normalized()
		for i in n:
			var p := Vector2(_gx[i] * sz.x, _gy[i] * sz.y)
			pts[i * 2] = p
			pts[i * 2 + 1] = p - dir * comp * (0.7 + 0.6 * _gs[i])
		var a := 0.22 + 0.22 * w.chuva
		_tela.draw_multiline(pts, Color(0.72, 0.8, 0.95, a), 1.0 if _lv <= 3 else 1.3)
	elif w.neve > 0.02 and n > 0:
		var grandes := PackedVector2Array()
		var pequenos := PackedVector2Array()
		for i in n:
			var p := Vector2(_gx[i] * sz.x, _gy[i] * sz.y)
			if _gs[i] > 0.6:
				grandes.append(p)
				grandes.append(p + Vector2(0.6, 1.4))
			else:
				pequenos.append(p)
				pequenos.append(p + Vector2(0.4, 0.9))
		_tela.draw_multiline(grandes, Color(1, 1, 1, 0.85), 3.4)
		_tela.draw_multiline(pequenos, Color(0.95, 0.97, 1.0, 0.7), 2.0)
	if _folhas_ativas():
		var cores := [Color(0.85, 0.45, 0.12, 0.9), Color(0.7, 0.3, 0.08, 0.9), Color(0.9, 0.7, 0.2, 0.9), Color(0.55, 0.25, 0.1, 0.9)]
		var qtd := int(_folhas_x.size() * (0.45 if _lv <= 4 else 1.0))
		for i in qtd:
			var p := Vector2(_folhas_x[i] * sz.x, _folhas_y[i] * sz.y)
			var a := _folhas_f[i]
			var f := Vector2.from_angle(a)
			var pts := PackedVector2Array([p + f * 5.0, p + f.orthogonal() * 2.5, p - f * 5.0, p - f.orthogonal() * 2.5])
			_tela.draw_colored_polygon(pts, cores[i % 4])
