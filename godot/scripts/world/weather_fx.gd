class_name WeatherFx
extends CanvasLayer
## Parte gráfica do clima (Weather só calcula; aqui só se desenha). Chuva, neve e arco-íris saem de um shader só
## (shaders/clima_ceu.gdshader), as sombras das nuvens de outro, as folhas de outono são desenhos soltos e o
## relâmpago é um clarão curto. As poças, a neve no chão e as gotas batendo ficam no chão (clima_chao.gd).

var weather: Weather
var _tela: Node2D
var _nuvens: ColorRect
var _clarao: ColorRect
var _nuv_mat: ShaderMaterial
var _ceu: ColorRect
var _ceu_mat: ShaderMaterial
var _andou := Vector2.ZERO        # o que a câmera andou, já descontada a inclinação da chuva
var _andou_neve := Vector2.ZERO
var _origem := Vector2.INF
var _dentro := 0.0
var _casa: Node = null
var _folhas_x := PackedFloat32Array()
var _folhas_y := PackedFloat32Array()
var _folhas_f := PackedFloat32Array()
var _desloc := Vector2.ZERO
var _lv := 3
const FOLHA := preload("res://assets/clima/folhas.png")
## Arco-íris: depois de uma chuva, com o céu abrindo de dia, ele aparece por um tempo.
var _arco_resta := 0.0  # segundos que ainda pode aparecer
var _arco := 0.0        # opacidade atual (0 a 1)
const ARCO_DURA := 75.0

## Sombra das nuvens: ruído calculado na hora (a textura pequena esticada na tela aparecia em blocos) e preso
## ao mundo, para a sombra não andar junto com a câmera.
const SHADER_NUVENS := "shader_type canvas_item;
render_mode unshaded;
#include \"res://shaders/nevoa_comum.gdshaderinc\"
uniform float cobertura = 0.5;
uniform vec2 desloc = vec2(0.0);
uniform vec2 origem = vec2(0.0);
uniform vec2 vista = vec2(1745.0, 982.0);
uniform float forca = 0.3;
float hash_n(vec2 p) { return sorteio(p); }
void fragment() {
	float n = nv_bancos(origem + UV * vista + 7000.0, -desloc * 0.5);
	float a = smoothstep(0.78 - cobertura * 0.72, 1.12 - cobertura * 0.72, n) * forca;
	COLOR = vec4(0.02, 0.03, 0.07, a + (hash_n(FRAGCOORD.xy) - 0.5) * 0.006);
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
	_nuvens.material = _nuv_mat
	_nuvens.visible = false
	add_child(_nuvens)
	_clarao = ColorRect.new()
	_clarao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clarao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clarao.color = Color(0.85, 0.9, 1.0, 0.0)
	add_child(_clarao)
	add_to_group("qualidade")
	_ceu = ColorRect.new()
	_ceu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ceu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ceu_mat = ShaderMaterial.new()
	_ceu_mat.shader = preload("res://shaders/clima_ceu.gdshader")
	_ceu.material = _ceu_mat
	_ceu.visible = false
	add_child(_ceu)
	move_child(_clarao, -1)
	for i in 40:
		_folhas_x.append(randf())
		_folhas_y.append(randf())
		_folhas_f.append(randf() * TAU)
	on_quality(0)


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


## Intensidade de cada efeito por nível de qualidade (1 a 10).
## camadas = quantas camadas de chuva e neve; nuvens = sombras de nuvens (1 = ligado); folhas = fração das folhas de outono;
## relampago = força do clarão.
const Q_CAMADAS := [0, 1, 1, 1, 2, 2, 3, 3, 4, 4, 4]
const Q_FOLHAS := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.5, 0.75, 1.0]
const Q_RELAMPAGO := [0.0, 0.0, 0.0, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.0, 1.0]
const Q_NUVENS_DE := 6


func on_quality(_lv: int) -> void:
	_lv = clampi(Settings.level_now, 1, 10)


func ligar(w: Weather) -> void:
	weather = w
	w.relampago.connect(_relampago)


func _relampago(forca: float) -> void:
	# dois clarões seguidos, como um relâmpago de verdade, sem ficar piscando o tempo todo
	var tw := create_tween()
	_clarao.color.a = 0.0
	var q := float(Q_RELAMPAGO[clampi(_lv, 0, 10)])
	if q <= 0.0:
		return  # nos níveis mais baixos a tempestade só escurece, sem clarões
	forca *= q
	tw.tween_property(_clarao, "color:a", 0.34 * forca, 0.04)
	tw.tween_property(_clarao, "color:a", 0.06, 0.08)
	tw.tween_property(_clarao, "color:a", 0.26 * forca, 0.05)
	tw.tween_property(_clarao, "color:a", 0.0, 0.35)


## Camadas na qualidade atual; com o FPS baixo o clima também cede, mesmo no nível escolhido.
func _camadas() -> int:
	_lv = clampi(Settings.level_now, 1, 10)
	var n: int = Q_CAMADAS[_lv]
	return maxi(1, n - 1) if Perf.fps < 30.0 or CharacterVisual.lod else n


func _process(delta: float) -> void:
	if weather == null:
		return
	if _painel != null:
		_painel.text = weather.descricao() + "\n[F4 fecha]  ]  [  troca o clima   barra invertida: natural   =  e  -  mudam a hora"
	var w := weather
	# no modo 60 fps a chuva, a neve e as nuvens somem durante a batalha
	var ativo := w.bioma != Weather.B.INTERIOR and not (Settings.modo60() and Perf.em_batalha)
	_tela.visible = ativo
	var sz := get_viewport().get_visible_rect().size
	# nuvens (sombras que passam pelo chão): só no médio e no alto
	_nuvens.visible = ativo and _lv >= Q_NUVENS_DE and w.nuvem > 0.25 and not CharacterVisual.lod
	if _nuvens.visible:
		_desloc += w.vento_dir * (0.012 + 0.06 * w.vento) * delta
		_nuv_mat.set_shader_parameter("desloc", _desloc)
		var inv := get_tree().root.get_canvas_transform().affine_inverse()
		_nuv_mat.set_shader_parameter("origem", inv * Vector2.ZERO)
		_nuv_mat.set_shader_parameter("vista", inv.basis_xform(sz))
		_nuv_mat.set_shader_parameter("cobertura", clampf(w.nuvem * 0.85, 0.0, 0.95))
		_nuv_mat.set_shader_parameter("forca", (0.16 + 0.14 * w.nuvem) * (1.0 - 0.6 * smoothstep(0.75, 1.0, w.nuvem)))      # céu todo fechado não faz sombra recortada
	if not ativo:
		_ceu.visible = false
		_origem = Vector2.INF
		return
	if w.chuva > 0.35:
		_arco_resta = ARCO_DURA
	var abriu := w.chuva < 0.12 and w.neve < 0.05 and w.nuvem < 0.75 and not DayNight.is_night_now()
	if abriu and _arco_resta > 0.0:
		_arco_resta -= delta
	_arco = move_toward(_arco, 1.0 if abriu and _arco_resta > 0.0 else 0.0, delta * 0.2)
	var vx := w.vento_dir.x * (0.12 + 0.55 * w.vento)
	_cair(delta, sz)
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
	# níveis baixos desenham o clima a 30 quadros por segundo (as posições continuam andando todo quadro)
	if _lv >= 7 or Engine.get_process_frames() % 2 == 0:
		_tela.queue_redraw()


func _folhas_ativas() -> bool:
	return weather != null and WorldTime.estacao() == 2 and weather.chuva < 0.5 and weather.neve < 0.05 \
		and (weather.bioma == Weather.B.FLORESTA or weather.bioma == Weather.B.PLANICIE) and Q_FOLHAS[clampi(_lv, 0, 10)] > 0.0 and not CharacterVisual.lod


## Passa para o shader o que está caindo, por onde a câmera andou e a casa onde o jogador está.
func _cair(delta: float, sz: Vector2) -> void:
	var w := weather
	_ceu.visible = w.chuva > 0.02 or w.neve > 0.02 or _arco > 0.01
	if not _ceu.visible:
		_origem = Vector2.INF
		return
	var inv := get_tree().root.get_canvas_transform().affine_inverse()
	var o := inv * Vector2.ZERO
	var incl := w.vento_dir.x * (0.1 + 0.42 * w.vento)
	if _origem != Vector2.INF and o.distance_to(_origem) < 600.0:
		var d := o - _origem
		_andou += Vector2(d.x - incl * d.y, d.y)
		_andou_neve += d
	_origem = o
	_andou_neve.x -= w.vento_dir.x * (12.0 + 150.0 * w.vento) * delta
	var pl = w.jogador
	var casa = pl.get_meta("dentro_de_casa") if pl != null and is_instance_valid(pl) and pl.has_meta("dentro_de_casa") else null
	if casa != null and is_instance_valid(casa):
		_casa = casa
	_dentro = move_toward(_dentro, 1.0 if casa != null else 0.0, delta * 3.5)
	if _dentro > 0.0 and _casa != null and is_instance_valid(_casa):
		_ceu_mat.set_shader_parameter("casa", Vector4(_casa.og.x, _casa.og.y, _casa.og.x + _casa.rect.size.x, _casa.og.y + _casa.rect.size.y))
	_ceu_mat.set_shader_parameter("dentro", _dentro)
	_ceu_mat.set_shader_parameter("origem", o)
	_ceu_mat.set_shader_parameter("vista", inv.basis_xform(sz))
	_ceu_mat.set_shader_parameter("andou", _andou)
	_ceu_mat.set_shader_parameter("andou_neve", _andou_neve)
	_ceu_mat.set_shader_parameter("chuva", w.chuva)
	_ceu_mat.set_shader_parameter("neve", w.neve if w.chuva < 0.02 else 0.0)
	_ceu_mat.set_shader_parameter("incl", incl)
	_ceu_mat.set_shader_parameter("vento", w.vento)
	_ceu_mat.set_shader_parameter("claro", 1.0 - DayNight.escuro())
	_ceu_mat.set_shader_parameter("camadas", _camadas())
	_ceu_mat.set_shader_parameter("arco", _arco if _lv >= 3 else 0.0)


## Folhas de outono: rodopiam enquanto caem (a largura muda como se virassem de lado).
func _desenhar() -> void:
	if weather == null or not _folhas_ativas():
		return
	var sz := get_viewport().get_visible_rect().size
	var qtd := int(_folhas_x.size() * float(Q_FOLHAS[clampi(_lv, 0, 10)]) * (1.0 - _dentro))
	for i in qtd:
		var a := _folhas_f[i]
		var t := (9.0 + 5.0 * float(i % 7) / 6.0) * sz.y / 720.0
		_tela.draw_set_transform(Vector2(_folhas_x[i] * sz.x, _folhas_y[i] * sz.y), a * 0.55 + i, Vector2(0.25 + 0.75 * absf(cos(a * 0.9 + i)), 1.0))
		_tela.draw_texture_rect_region(FOLHA, Rect2(-t, -t, t * 2.0, t * 2.0), Rect2(64 * (i % 4), 0, 64, 64), Color(1, 1, 1, 0.95).darkened(0.55 * DayNight.escuro()))
	_tela.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
