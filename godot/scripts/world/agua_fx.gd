extends RefCounted
## Magias de Água no visual aprovado (prompts/previa-agua-isometrico.html). Só desenho: não mexe em dano.
## Usa o quadro e o círculo do fogo_fx.gd (em azul). Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const LAGO := preload("res://shaders/agua_lago.gdshader")
const REDEMOINHO := preload("res://shaders/agua_redemoinho.gdshader")
const JATO := preload("res://shaders/agua_jato.gdshader")
const TROMBA := preload("res://shaders/agua_tromba.gdshader")
const ESCUDO := preload("res://shaders/agua_escudo.gdshader")
const COROA := preload("res://shaders/agua_coroa.gdshader")
const ONDA := preload("res://shaders/agua_onda.gdshader")
const TORRENTE := preload("res://shaders/agua_torrente.gdshader")
const CLIMA := preload("res://shaders/agua_clima.gdshader")
const LUZ := Color(0.35, 0.7, 1.0)

static var _ultimos: Array = []   # [quando (ms), onde] dos impactos completos recentes


static func lago(pai: Node, pos: Vector2, raio_px: float, dur: float) -> void:
	Fx._quadro(pai, pos, LAGO, Fx._quad(raio_px * 1.6, raio_px * 0.95), dur, {"raio": raio_px / Fx.U, "dur": dur}, -3)


static func redemoinho(pai: Node, pos: Vector2, raio_px: float, dur: float, buraco := 0.3, achata := 1.0, giro := 5.0, z := 0, alfa := 1.0) -> void:
	Fx._quadro(pai, pos, REDEMOINHO, Fx._quad(raio_px * 1.8, raio_px * 1.8 / maxf(1.0, achata) * 1.1), dur,
		{"raio": raio_px / Fx.U, "dur": dur, "buraco": buraco, "achata": achata, "giro": giro, "alfa": alfa}, z)


static func clima(pai: Node, pos: Vector2, raio_px: float, dur: float, modo := 0, z := -2) -> void:
	var area := Fx._quad(raio_px, raio_px * (1.0 if modo == 1 else 0.65))
	Fx._quadro(pai, pos, CLIMA, area, dur, {"raio": raio_px / Fx.U, "dur": dur, "modo": modo}, z)


## Jato d'Água: sai do círculo, vai até o alvo em `voo` segundos, fica um instante e recolhe.
static func jato(pai: Node, de: Vector2, alvo: Node2D, voo: float) -> void:
	var boca := de + Vector2(0, -46)
	var fim := [alvo.global_position + Vector2(0, -42)]   # vive em lista: o alvo pode andar ou sumir
	var dir: Vector2 = ((fim[0] as Vector2) - boca).normalized()
	Fx.selo_em_pe(pai, boca + dir * 16.0, dir, 46.0, voo + 0.55, true)
	var alcance := boca.distance_to(fim[0]) + 130.0
	var q := Fx._quadro(pai, boca, JATO, Fx._quad(alcance, alcance), voo + 0.6, {"forca": 1.0}, 6)
	var seguido := [alvo]      # numa lista: o alvo pode morrer antes do desenho
	q.mover = func(t: float):
		if is_instance_valid(seguido[0]):
			fim[0] = seguido[0].global_position + Vector2(0, -42)
		var trecho: Vector2 = (fim[0] as Vector2) - boca - dir * 16.0   # para na frente do corpo
		var vai := clampf(t / voo, 0.0, 1.0)
		var recolhe := clampf((t - voo - 0.3) / 0.3, 0.0, 1.0)
		var m := q.material as ShaderMaterial
		var ponta := trecho * vai
		var cauda := trecho * recolhe * recolhe
		m.set_shader_parameter("ponta", Vector2(ponta.x, -ponta.y) / Fx.U)
		m.set_shader_parameter("cauda", Vector2(cauda.x, -cauda.y) / Fx.U)


## Impacto do Jato d'Água: a espiral bate de frente e espirra. Golpes em rajada no mesmo lugar ganham só o espirro.
static func explosao(pai: Node, pos: Vector2, grande := false) -> void:
	var e := 1.4 if grande else 1.0
	var agora := Time.get_ticks_msec()
	_ultimos = _ultimos.filter(func(u): return agora - int(u[0]) < 700)
	if _ultimos.size() >= 3 or _ultimos.any(func(u): return (u[1] as Vector2).distance_to(pos) < 120.0):
		clima(pai, pos + Vector2(0, -40), 70.0 * e, 0.8, 1, 5)
		return
	_ultimos.append([agora, pos])
	clima(pai, pos, 210.0 * e, 1.6)
	lago(pai, pos, 82.0 * e, 2.4)
	redemoinho(pai, pos + Vector2(0, -40), 74.0 * e, 1.1, 0.24, 1.0, 8.0, 5, 0.72)
	clima(pai, pos + Vector2(0, -40), 150.0 * e, 1.1, 1, 6)
	SpellFx.flash(pai, pos + Vector2(0, -40), LUZ, 2.0, 1.1 * e, 0.4)


## Maré Sufocante: sorvedouro no chão e uma tromba d'água enrolada no alvo.
static func mare(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := maxf(1.0, raio_tiles) * Fx.TILE_RX
	var dur := 3.4
	Fx.selo_chao(pai, centro, rx * 0.8, 1.1, true, true)
	clima(pai, centro, rx * 2.2, dur + 0.4)
	lago(pai, centro, rx, dur + 0.6)
	redemoinho(pai, centro, rx * 1.02, dur, 0.2, 2.0, 4.5, -2)
	var alt := 172.0
	var larg := 46.0
	for frente in [false, true]:
		Fx._quadro(pai, centro + Vector2(0, 1.0 if frente else -1.0), TROMBA, Rect2(-larg * 2.2, -alt * 1.3, larg * 4.4, alt * 1.4), dur,
			{"frente": frente, "alt": alt / Fx.U, "raio": larg / Fx.U, "dur": dur}, 0)
	redemoinho(pai, centro + Vector2(0, -alt), 62.0, dur, 0.25, 2.4, 8.0, 5, 0.85)
	pai.get_tree().create_timer(dur - 0.25).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		lago(pai, centro, rx * 1.3, 1.6)
		clima(pai, centro + Vector2(0, -30), rx * 1.4, 1.0, 1, 6)
		SpellFx.flash(pai, centro + Vector2(0, -40), LUZ, 2.4, 1.5, 0.45))


## Onda: parede d'água que avança em leque. `dir` é a direção do cone na tela.
static func onda(pai: Node, pos: Vector2, dir: Vector2, comprimento_px: float, meio_ang: float) -> void:
	var v := Vector2(dir.x, dir.y * 0.55) * comprimento_px
	var chao := Vector2(v.x, -v.y * 2.0)
	var comp := chao.length() / Fx.U
	var abre := clampf(tan(minf(meio_ang, 1.0)) * comp * 0.6, 0.24, 0.55)
	var folga := abre * Fx.U + 70.0
	var area := Rect2(minf(0.0, v.x) - folga, minf(0.0, v.y) - folga - 130.0, absf(v.x) + folga * 2.0, absf(v.y) + folga * 2.0 + 130.0)
	var params := {"rumo": chao.normalized(), "comp": comp, "abre": abre, "anda": 0.55, "dur": 2.8}
	var rastro := params.duplicate()
	rastro["rastro"] = true
	Fx._quadro(pai, pos, ONDA, area, 2.8, rastro, -3)
	Fx._quadro(pai, pos, ONDA, area, 1.0, params, 4)
	Fx.selo_em_pe(pai, pos + Vector2(0, -46) + v.normalized() * 24.0, v.normalized(), 46.0, 0.8, true)
	clima(pai, pos + v * 0.6, maxf(240.0, v.length()), 2.2)
	pai.get_tree().create_timer(0.55).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		clima(pai, pos + v + Vector2(0, -30), 150.0, 0.9, 1, 6)
		SpellFx.flash(pai, pos + v + Vector2(0, -30), LUZ, 2.2, 1.4, 0.4))


## Dilúvio: chuva pesada, alagamento, redemoinho e a torrente despencando no centro. A torrente tem z 0:
## quem está atrás do centro fica atrás dela e quem está à frente passa na frente.
static func diluvio(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var dur := 3.2
	Fx.selo_chao(pai, centro, rx, 0.9, true, true)
	clima(pai, centro, rx * 2.8, dur + 1.0)
	clima(pai, centro + Vector2(0, -80), rx * 2.4, dur + 0.6, 2, 6)
	lago(pai, centro, rx * 1.05, dur + 1.2)
	redemoinho(pai, centro, rx * 1.3, dur + 0.4, 0.25, 2.0, 3.0, -2)
	Fx._quadro(pai, centro, TORRENTE, Rect2(-150, -560, 300, 620), dur, {"dur": dur, "raio": 46.0 / Fx.U}, 0)
	pai.get_tree().create_timer(0.4).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		clima(pai, centro + Vector2(0, -30), rx * 1.5, 2.6, 1, 6)
		SpellFx.flash(pai, centro + Vector2(0, -40), Color(0.7, 0.9, 1.0), 3.0, 2.2, 0.5))


static func _coroa(pai: Node, pos: Vector2, raio_px: float, alt_px: float) -> void:
	for f in [0.0, 1.0]:
		Fx._quadro(pai, pos + Vector2(0, 1.0 if f > 0.0 else -1.0), COROA, Rect2(-raio_px * 1.3, -alt_px * 2.0 - raio_px * 0.45, raio_px * 2.6, alt_px * 2.0 + raio_px * 0.95), 1.1,
			{"raio": raio_px / Fx.U, "alt": alt_px / Fx.U, "frente": f, "dur": 1.1}, 0)


## Escudo d'Água: anéis em volta enquanto o escudo existe; quando ele acaba, explode numa onda.
static func escudo_estado(dono: Node2D, ativo: bool) -> void:
	var atual: Array = dono.get_meta("agua_cupula") if dono.has_meta("agua_cupula") else []
	if ativo:
		if not atual.is_empty() and is_instance_valid(atual[0]):
			return
		var tras := Fx._quadro(null, Vector2(0, -44), ESCUDO, Fx._quad(105, 115), 0.0, {"frente": false}, -1)
		var frente := Fx._quadro(null, Vector2(0, -44), ESCUDO, Fx._quad(105, 115), 0.0, {"frente": true}, 4)
		var chao := Fx._quadro(null, Vector2.ZERO, LAGO, Fx._quad(145, 85), 0.0, {"raio": 88.0 / Fx.U, "dur": 100000.0}, -3)
		for q in [tras, frente, chao]:
			dono.add_child(q)
		dono.set_meta("agua_cupula", [tras, frente, chao])
		Fx.acalma([tras, frente, chao], 0.42)
		Fx.selo_chao(dono.get_parent(), dono.global_position, 78.0, 0.9, true, true)
	elif dono.has_meta("agua_cupula"):
		dono.remove_meta("agua_cupula")
		for q in atual:
			if is_instance_valid(q):
				q.queue_free()
		var pai := dono.get_parent()
		if pai == null:
			return
		var p := dono.global_position
		clima(pai, p, 300.0, 2.0)
		lago(pai, p, 190.0, 2.4)
		_coroa(pai, p, 270.0, 120.0)
		redemoinho(pai, p + Vector2(0, -26), 170.0, 1.2, 0.55, 1.8, 5.0, 4)
		clima(pai, p + Vector2(0, -40), 260.0, 1.2, 1, 6)
		SpellFx.flash(pai, p + Vector2(0, -40), Color(0.7, 0.92, 1.0), 3.0, 1.8, 0.5)
