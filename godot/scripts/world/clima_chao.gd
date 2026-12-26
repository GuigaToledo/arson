extends Node2D
## O que o clima deixa no chão: com chuva o chão escurece e junta poças; com neve ela vai
## acumulando. Seca e derrete aos poucos depois. Aqui só se calcula o quanto: quem desenha é o
## próprio chão (shaders/terrain.gdshader). É só visual. Sem class_name: quem usa faz preload.

const Vento := preload("res://scripts/world/vento_arvores.gd")
const SECA := 110.0                # segundos para uma poça cheia secar
const DERRETE := 45.0              # segundos para a neve sumir quando esquenta
const NeveObj := preload("res://scripts/world/neve_objetos.gd")

var map: WorldMap
var weather: Weather
var molhado := 0.0  # 0..1
var nevado := 0.0   # 0..1


func _process(delta: float) -> void:
	if weather == null:
		return
	Vento.definir(weather.vento if weather.bioma != Weather.B.INTERIOR else 0.0)
	if weather.chuva > 0.1:
		molhado = minf(1.0, molhado + delta * weather.chuva / 22.0)
	else:
		molhado = maxf(0.0, molhado - delta / SECA)
	if weather.neve > 0.05:
		nevado = minf(1.0, nevado + delta * weather.neve / 35.0)
		molhado = maxf(0.0, molhado - delta / 20.0)  # a neve cobre as poças
	else:
		var antes := nevado
		nevado = maxf(0.0, nevado - delta / (DERRETE if weather.temperatura > 2.0 else DERRETE * 4.0))
		molhado = minf(1.0, molhado + (antes - nevado) * 0.5)  # neve derretida vira poça
	NeveObj.ajustar(get_tree(), nevado if weather.bioma != Weather.B.INTERIOR and Settings.level_now >= 3 else 0.0)
	var mat: ShaderMaterial = DayNight.chao
	if mat == null:
		return
	var fora := weather.bioma != Weather.B.INTERIOR
	mat.set_shader_parameter("molhado", molhado if fora else 0.0)
	mat.set_shader_parameter("nevado", nevado if fora else 0.0)
	mat.set_shader_parameter("pingos", weather.chuva if fora else 0.0)
	mat.set_shader_parameter("vento", weather.vento if fora else 0.0)
