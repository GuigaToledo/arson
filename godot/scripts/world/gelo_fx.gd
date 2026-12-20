extends RefCounted
## Magias de Gelo no visual aprovado (prompts/previa-gelo-isometrico.html). Só desenho: não mexe em dano.
## Usa o quadro e o círculo do fogo_fx.gd (em azul, com o floco). Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const CHAO := preload("res://shaders/gelo_chao.gdshader")
const CRISTAIS := preload("res://shaders/gelo_cristais.gdshader")
const BLOCO := preload("res://shaders/gelo_bloco.gdshader")
const ESTOURO := preload("res://shaders/gelo_estouro.gdshader")
const COMETA := preload("res://shaders/gelo_cometa.gdshader")
const RAJADA := preload("res://shaders/gelo_rajada.gdshader")
const CLIMA := preload("res://shaders/gelo_clima.gdshader")
const LANCA := preload("res://shaders/gelo_lanca.gdshader")
const ESCUDO := preload("res://shaders/gelo_escudo.gdshader")
const FOLHA := preload("res://assets/vf/magia/gelo_cristais.png")
const LUZ := Color(0.6, 0.85, 1.0)

static var _ultimos: Array = []   # [quando (ms), onde] dos impactos completos recentes


static func _q(pai: Node, pos: Vector2, sombreador: Shader, area: Rect2, dur: float, params := {}, z := 5) -> Node2D:
	params["cristais"] = FOLHA
	return Fx._quadro(pai, pos, sombreador, area, dur, params, z)


static func chao(pai: Node, pos: Vector2, raio_px: float, dur: float, neve := 0.8, floco_px := 0.0, cresce := 0.45) -> void:
	_q(pai, pos, CHAO, Fx._quad(raio_px * 1.7, raio_px * 1.0), dur,
		{"raio": raio_px / Fx.U, "dur": dur, "neve": neve, "floco_r": floco_px / Fx.U, "cresce": cresce, "semente": fposmod(pos.x * 0.13 + pos.y * 0.29, 40.0)}, -3)


static func touceira(pai: Node, pos: Vector2, alt_px: float, dur: float, semente: float, z := 0) -> void:
	_q(pai, pos, CRISTAIS, Rect2(-alt_px * 1.6, -alt_px * 1.6, alt_px * 3.2, alt_px * 2.0), dur,
		{"alt": alt_px / Fx.U, "dur": dur, "semente": semente}, z)


static func clima(pai: Node, pos: Vector2, raio_px: float, dur: float, modo := 0, z := -2) -> void:
	var area := Fx._quad(raio_px * 1.3, raio_px * (1.1 if modo == 1 else 0.85))
	_q(pai, pos, CLIMA, area, dur, {"raio": raio_px / Fx.U, "dur": dur, "modo": modo}, z)


static func estouro(pai: Node, pos: Vector2, escala := 1.0, estrela := true, z := 5) -> void:
	_q(pai, pos, ESTOURO, Fx._quad(150.0 * escala, 140.0 * escala), 1.3, {"escala": escala, "estrela": estrela}, z)


## Projétil do Estilhaço: filho do nó que voa. A cauda cresce em cauda().
static func cometa(pai: Node2D, rumo: Vector2, grande := false) -> Node2D:
	var e := 1.3 if grande else 1.0
	return _q(pai, Vector2.ZERO, COMETA, Fx._quad(170.0 * e, 170.0 * e), 0.0,
		{"dir": Vector2(rumo.x, -rumo.y), "cauda": 0.02, "escala": e}, 0)


static func cauda(q: Node2D, andou_px: float) -> void:
	(q.material as ShaderMaterial).set_shader_parameter("cauda", clampf(andou_px / Fx.U, 0.02, 0.36))


## Impacto do Estilhaço. Golpes em rajada no mesmo lugar ganham só o estouro pequeno.
static func explosao(pai: Node, pos: Vector2, grande := false) -> void:
	var e := 1.35 if grande else 1.0
	var agora := Time.get_ticks_msec()
	_ultimos = _ultimos.filter(func(u): return agora - int(u[0]) < 700)
	if _ultimos.size() >= 3 or _ultimos.any(func(u): return (u[1] as Vector2).distance_to(pos) < 110.0):
		estouro(pai, pos + Vector2(0, -40), 0.55 * e, false)
		return
	_ultimos.append([agora, pos])
	chao(pai, pos, 92.0 * e, 2.4, 0.75)
	estouro(pai, pos + Vector2(0, -42), e)
	touceira(pai, pos + Vector2(-24, 14) * e, 40.0 * e, 1.6, 47.0)
	touceira(pai, pos + Vector2(30, -8) * e, 52.0 * e, 1.6, 33.0)
	SpellFx.flash(pai, pos + Vector2(0, -40), LUZ, 2.0, 1.0 * e, 0.4)


## Congelar: chão de gelo, coroa de cristais, o alvo preso no prisma e, no fim, tudo estilhaça.
static func congelar(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := maxf(1.0, raio_tiles) * Fx.TILE_RX
	var dur := 2.6
	Fx.selo_chao(pai, centro, rx * 0.8, 1.1, true, true, true)
	clima(pai, centro, rx * 2.0, dur + 0.6)
	chao(pai, centro, rx, dur + 0.8, 0.6)
	var coroa := [[Vector2(-0.62, -0.18), 66.0, 2.0], [Vector2(0.62, -0.2), 78.0, 9.0], [Vector2(0.05, -0.4), 92.0, 17.0],
		[Vector2(-0.55, 0.2), 42.0, 41.0], [Vector2(0.58, 0.19), 46.0, 53.0]]
	var k := clampf(rx / 130.0, 0.8, 1.6)
	for c in coroa:
		var d: Vector2 = c[0]
		touceira(pai, centro + d * rx, float(c[1]) * k, dur, float(c[2]))
	_q(pai, centro + Vector2(0, 2), BLOCO, Rect2(-90, -170, 180, 200), dur, {"alt": 0.36, "larg": 0.12, "dur": dur}, 0)
	clima(pai, centro + Vector2(0, -60), rx * 0.9, dur, 1, 6)
	pai.get_tree().create_timer(dur - 0.05).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		estouro(pai, centro + Vector2(0, -52), 1.25, false, 6)
		estouro(pai, centro + Vector2(-rx * 0.5, -24), 0.8, false, 6)
		estouro(pai, centro + Vector2(rx * 0.5, -26), 0.8, false, 6)
		SpellFx.flash(pai, centro + Vector2(0, -50), LUZ, 1.4, 1.0, 0.4))


## Rajada Glacial: jorro de neve do círculo e uma muralha de cristais crescendo até a ponta do cone.
static func rajada(pai: Node, pos: Vector2, dir: Vector2, comprimento_px: float) -> void:
	var v := Vector2(dir.x, dir.y * 0.55) * comprimento_px
	var rumo := v.normalized()
	var boca := pos + Vector2(0, -46) + rumo * 22.0
	var alcance := v.length()
	Fx.selo_em_pe(pai, boca, rumo, 44.0, 1.5, true, true)
	clima(pai, pos + v * 0.6, maxf(220.0, alcance), 3.0)
	_q(pai, boca, RAJADA, Fx._quad(alcance + 140.0, alcance + 140.0), 1.9, {"rumo": Vector2(rumo.x, -rumo.y), "comp": alcance / Fx.U, "dur": 1.9}, 5)
	var lateral := Vector2(-rumo.y, rumo.x)
	for i in 6:
		var f := float(i + 1) / 6.0
		var espera := 0.1 + f * 0.55
		var p := pos + v * f + lateral * (13.0 if i % 2 else -13.0) * (0.5 + f)
		pai.get_tree().create_timer(espera).timeout.connect(func():
			if not is_instance_valid(pai):
				return
			chao(pai, p, 38.0 + 50.0 * f, 2.8 - espera, 0.9)
			touceira(pai, p, 26.0 + 78.0 * f * f, 2.4 - espera, float(i) * 7.0 + 3.0))
	pai.get_tree().create_timer(2.35).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		for f in [0.35, 0.65, 1.0]:
			estouro(pai, pos + v * f + Vector2(0, -26), 0.75 + 0.3 * f, false)
		SpellFx.flash(pai, pos + v + Vector2(0, -30), LUZ, 2.0, 1.2, 0.4))


## Nevasca: círculo, chão cobrindo de neve, rajadas e lanças de gelo caindo pela área.
static func nevasca(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var dur := 3.6
	Fx.selo_chao(pai, centro, rx, 1.0, true, true, true)
	clima(pai, centro, rx * 2.4, dur + 0.6)
	chao(pai, centro, rx * 1.05, dur + 0.8, 0.66, rx * 0.85, 1.0)
	clima(pai, centro + Vector2(0, -34), rx * 1.05, dur, 2, 4)
	clima(pai, centro + Vector2(0, -90), rx * 1.1, dur, 1, 6)
	var quantas := clampi(int(5 + raio_tiles * 2.5), 7, 11)
	for i in quantas:
		var an := i * 2.399
		var ra := sqrt((i + 0.5) / quantas) * 0.9
		var alvo := centro + Vector2(cos(an) * rx * ra, sin(an) * rx * ra * 0.5)
		var espera := 0.2 + 2.2 * float(i) / quantas
		var tam := 0.24 + 0.1 * fposmod(i * 0.37, 1.0)
		pai.get_tree().create_timer(espera).timeout.connect(func():
			if not is_instance_valid(pai):
				return
			_q(pai, alvo, LANCA, Rect2(-230, -520, 330, 580), dur - espera + 0.3, {"tam": tam, "dur": dur - espera + 0.3, "semente": float(i) * 11.0 + 1.0}, 0))
	pai.get_tree().create_timer(dur).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		estouro(pai, centro + Vector2(0, -30), 1.5, false, 6)
		SpellFx.flash(pai, centro + Vector2(0, -40), LUZ, 1.6, 1.4, 0.45))


## Armadura de Gelo: arcos e flocos enquanto o escudo existe; quando ele acaba, estilhaça.
static func escudo_estado(dono: Node2D, ativo: bool) -> void:
	var atual: Array = dono.get_meta("gelo_cupula") if dono.has_meta("gelo_cupula") else []
	if ativo:
		if not atual.is_empty() and is_instance_valid(atual[0]):
			return
		var tras := _q(null, Vector2(0, -44), ESCUDO, Fx._quad(110, 115), 0.0, {"frente": false}, -1)
		var frente := _q(null, Vector2(0, -44), ESCUDO, Fx._quad(110, 115), 0.0, {"frente": true}, 4)
		var piso := _q(null, Vector2.ZERO, CHAO, Fx._quad(160, 95), 0.0, {"raio": 80.0 / Fx.U, "dur": 100000.0, "neve": 0.35, "semente": 8.0}, -3)
		for q in [tras, frente, piso]:
			dono.add_child(q)
		dono.set_meta("gelo_cupula", [tras, frente, piso])
		Fx.selo_chao(dono.get_parent(), dono.global_position, 74.0, 0.9, true, true, true)
	elif dono.has_meta("gelo_cupula"):
		dono.remove_meta("gelo_cupula")
		for q in atual:
			if is_instance_valid(q):
				q.queue_free()
		var pai := dono.get_parent()
		if pai == null:
			return
		var p := dono.global_position
		chao(pai, p, 190.0, 2.6, 0.7)
		estouro(pai, p + Vector2(0, -44), 1.4, true)
		for i in 8:
			var an := TAU * i / 8.0 + 0.3
			touceira(pai, p + Vector2(cos(an), sin(an) * 0.5) * 130.0, 56.0, 1.4, float(i) * 5.0)
		SpellFx.flash(pai, p + Vector2(0, -40), LUZ, 1.6, 1.3, 0.45)
