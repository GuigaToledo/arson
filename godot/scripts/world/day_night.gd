class_name DayNight
extends Node
## Iluminação do dia e da noite. A hora vem do WorldTime (relógio único; padrão: dia de 16 min e noite de
## 8 min), então todos os jogadores online veem a mesma hora. O clima (Weather) escurece a luz.
## Muda a cor do mundo (CanvasModulate) e o sol (DirectionalLight2D); luzes, cogumelos,
## cristais e lava brilham muito mais à noite.

static var CYCLE: float:
	get: return WorldTime.ciclo()
static var DAY: float:
	get: return WorldTime.fracao_dia()
const C_DAY := Color(0.62, 0.6, 0.55)
const C_DUSK := Color(0.5, 0.36, 0.32)
const C_NIGHT := Color(0.13, 0.15, 0.27)
const C_DAWN := Color(0.46, 0.4, 0.46)

var cm: CanvasModulate
var sun: DirectionalLight2D
## Material do chão: precisa saber quanto o dia já clareia a neve.
static var chao: ShaderMaterial
var player: Node2D
## 0..1 no ciclo (0 = nascer do sol).
var phase := 0.0
var _was_night := -1
## Teste: força uma fase (-1 = relógio).
static var force := -1.0


static func now_phase() -> float:
	if force >= 0.0:
		return force
	return WorldTime.fase()


## Quanto está escuro (0 = dia claro, 1 = noite): acende as janelas e os lampiões desenhados.
static func escuro() -> float:
	var f := now_phase()
	return maxf(clampf((f - DAY + 0.09) / 0.09, 0.0, 1.0) * (1.0 - clampf((f - 0.97) / 0.03, 0.0, 1.0) * 0.4), 0.6 * (1.0 - clampf(f / 0.06, 0.0, 1.0)))


static var _aceso: CanvasItemMaterial


## Material do que tem luz própria: a noite não escurece.
static func aceso() -> CanvasItemMaterial:
	if _aceso == null:
		_aceso = CanvasItemMaterial.new()
		_aceso.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _aceso


static func is_night_now() -> bool:
	return now_phase() >= DAY


func _process(_d: float) -> void:
	phase = now_phase()
	var dia := DAY
	var d0 := dia - 0.09  # começo do entardecer
	var col: Color
	var sun_e: float
	var sun_c := Color(1.0, 0.85, 0.65)
	# dia: amanhecer (0-0.06), dia cheio, entardecer (0.66-0.75); noite: 0.75-0.97, aurora 0.97-1
	if phase < 0.06:
		var k := phase / 0.06
		col = C_DAWN.lerp(C_DAY, k)
		sun_e = lerpf(0.12, 0.38, k)
		sun_c = Color(1.0, 0.7, 0.55).lerp(sun_c, k)
	elif phase < d0:
		col = C_DAY
		sun_e = 0.38
	elif phase < dia:
		var k := (phase - d0) / (dia - d0)
		col = C_DAY.lerp(C_DUSK, minf(1.0, k * 1.6)).lerp(C_NIGHT, maxf(0.0, k - 0.6) / 0.4)
		sun_e = lerpf(0.38, 0.06, k)
		sun_c = Color(1.0, 0.55, 0.35)
	elif phase < 0.97:
		col = C_NIGHT
		sun_e = 0.06
		sun_c = Color(0.55, 0.65, 1.0)
	else:
		var k := (phase - 0.97) / 0.03
		col = C_NIGHT.lerp(C_DAWN, k)
		sun_e = lerpf(0.06, 0.12, k)
		sun_c = Color(0.55, 0.65, 1.0).lerp(Color(1.0, 0.7, 0.55), k)
	# clima: nuvens, chuva e tempestade escurecem e esfriam a luz (suave, sem mudança brusca)
	var tint := Weather.tint_luz if Weather.inst != null else Color.WHITE
	col = Color(col.r * tint.r, col.g * tint.g, col.b * tint.b)
	if cm:
		cm.color = col
	if sun:
		sun_e *= Weather.fator_sol if Weather.inst != null else 1.0
		sun.energy = sun_e
		sun.color = sun_c
	if chao:
		chao.set_shader_parameter("claridade", smoothstep(0.35, 0.85, col.get_luminance() + sun_e))
	var night := 1 if phase >= dia else 0
	if night != _was_night:
		if _was_night != -1 and is_instance_valid(player):
			CombatText.add(player.global_position + Vector2(0, -150), "A noite caiu..." if night else "O sol nasceu!", Color(0.6, 0.7, 1.0) if night else Color(1, 0.85, 0.45), true)
		_was_night = night


## Hora do jogo em texto (06:00 = nascer do sol, 21:00 = começo da noite).
static func clock_text() -> String:
	if force >= 0.0:
		var d := WorldTime.fracao_dia()
		var hh := 6.0 + force / d * 15.0 if force < d else fmod(21.0 + (force - d) / (1.0 - d) * 9.0, 24.0)
		return "%02d:%02d" % [int(hh), int(fmod(hh, 1.0) * 60.0)]
	return WorldTime.relogio()
