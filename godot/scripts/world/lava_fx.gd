extends RefCounted
## Magias de Lava no visual aprovado (prompts/previa-lava-isometrico.html). Só desenho: não mexe em dano.
## Usa o quadro, o círculo e a explosão do Fogo (fogo_fx.gd). Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const POCA := preload("res://shaders/lava_poca.gdshader")
const REDEMOINHO := preload("res://shaders/lava_redemoinho.gdshader")
const PICO := preload("res://shaders/lava_pico.gdshader")
const BOLA := preload("res://shaders/lava_bola.gdshader")
const ESCUDO := preload("res://shaders/lava_escudo.gdshader")
const RIO := preload("res://shaders/lava_rio.gdshader")
const CLIMA := preload("res://shaders/lava_clima.gdshader")


static func poca(pai: Node, pos: Vector2, raio_px: float, dur: float, quente := 0.35) -> void:
	Fx._quadro(pai, pos, POCA, Fx._quad(raio_px * 1.9, raio_px * 1.1), dur,
		{"raio": raio_px / Fx.U, "dur": dur, "quente": quente}, -3)


static func redemoinho(pai: Node, pos: Vector2, raio_px: float, dur: float, buraco := 0.3, giro := 3.0, z := 0) -> void:
	Fx._quadro(pai, pos, REDEMOINHO, Fx._quad(raio_px * 1.9, raio_px * 1.9), dur,
		{"raio": raio_px / Fx.U, "dur": dur, "buraco": buraco, "giro": giro}, z)


## Um espinho com a base em `pos`; z 0 para passar na frente ou atrás dos personagens conforme a altura no mapa.
static func pico(pai: Node, pos: Vector2, alt_px: float, dur: float) -> void:
	var larg := alt_px * 0.46
	Fx._quadro(pai, pos, PICO, Rect2(-larg * 2.0, -alt_px * 1.2, larg * 4.0, alt_px * 1.45), dur,
		{"larg": larg / Fx.U, "alt": alt_px / Fx.U, "semente": randf() * 50.0, "dur": dur}, 0)


static func coroa(pai: Node, centro: Vector2, raio_px: float, alt_px: float, dur: float, quantos := 10) -> void:
	for i in quantos:
		var an := TAU * i / quantos + randf() * 0.3
		var onde := centro + Vector2(cos(an), sin(an) * 0.5) * raio_px * randf_range(0.95, 1.2)
		var h := alt_px * randf_range(0.6, 1.4) * (0.55 if sin(an) > 0.0 else 1.0)   # os da frente são baixos
		pico(pai, onde, h, dur)
		pico(pai, onde + Vector2(16, 3), h * 0.6, dur)


static func clima(pai: Node, pos: Vector2, raio_px: float, dur: float) -> void:
	Fx._quadro(pai, pos, CLIMA, Fx._quad(raio_px, raio_px * 0.65), dur,
		{"raio": raio_px / Fx.U, "dur": dur}, -2)
	Fx._quadro(pai, pos + Vector2(0, -30), CLIMA, Fx._quad(raio_px * 0.9, raio_px * 0.9), dur,
		{"raio": raio_px * 0.9 / Fx.U, "dur": dur, "centelhas": true}, 5)


## Bloco de magma voando (filho de um nó que se move). `cauda` é atualizada por quem move.
static func bola(pai: Node, raio_px: float, dir: Vector2) -> Node2D:
	var lado := raio_px * 7.5
	var q := Fx._quadro(pai, Vector2.ZERO, BOLA, Fx._quad(lado, lado), 0.0,
		{"raio": raio_px / Fx.U, "dir": Vector2(dir.x, -dir.y), "cauda": 0.0}, 0)
	return q


static func cauda(q: Node2D, comp_px: float, raio_px: float) -> void:
	(q.material as ShaderMaterial).set_shader_parameter("cauda", minf(comp_px, raio_px * 6.0) / Fx.U)


static var _ultimas: Array = []   # [quando (ms), onde] das explosões completas recentes


## Impacto do Projétil de Lava. Golpes seguidos (cadeia, vários tiros) no mesmo lugar ou em rajada
## ganham só a chama curta, para não empilhar tela cheia de efeito.
static func explosao(pai: Node, pos: Vector2, grande := false) -> void:
	var e := 1.45 if grande else 1.0
	var agora := Time.get_ticks_msec()
	_ultimas = _ultimas.filter(func(u): return agora - int(u[0]) < 700)
	if _ultimas.size() >= 3 or _ultimas.any(func(u): return (u[1] as Vector2).distance_to(pos) < 120.0):
		Fx.labareda(pai, pos, 30.0 * e, 48.0 * e, 0.6, 0.0)
		return
	_ultimas.append([agora, pos])
	clima(pai, pos, 240.0 * e, 1.8)
	poca(pai, pos, 62.0 * e, 2.6)
	redemoinho(pai, pos + Vector2(0, -36), 78.0 * e, 1.3, 0.22, 3.2, 4)
	Fx.onda(pai, pos, 130.0 * e, 0.5)
	Fx.labareda(pai, pos, 40.0 * e, 72.0 * e, 0.85)
	coroa(pai, pos, 58.0 * e, 34.0 * e, 2.0, 7)
	SpellFx.flash(pai, pos + Vector2(0, -30), Color(1, 0.5, 0.15), 2.6, 1.3 * e, 0.5)


## Poça de Lava: círculo no chão, o lago se abre com rochas, redemoinho e gêiseres.
static func lago(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := maxf(1.0, raio_tiles) * Fx.TILE_RX
	Fx.selo_chao(pai, centro, rx * 0.75, 1.1)
	clima(pai, centro, rx * 2.2, 4.4)
	poca(pai, centro, rx, 4.6, 0.45)
	coroa(pai, centro, rx * 0.98, 46.0, 4.4)
	redemoinho(pai, centro + Vector2(0, -52), rx * 0.75, 3.4, 0.42, 2.6, 0)
	Fx.labareda(pai, centro, 36.0, 52.0, 1.4, 0.0, 1)
	for i in 3:
		var onde := centro + Vector2.from_angle(TAU * i / 3.0 + 0.6) * rx * 0.6 * Vector2(1.0, 0.5)
		pai.get_tree().create_timer(0.5 + 0.55 * i).timeout.connect(func():
			if is_instance_valid(pai):
				Fx.labareda(pai, onde, 18.0, 66.0, 0.9, 0.0))


## Rio de Lava: corre do personagem até a ponta, com rochas nas margens, e endurece.
static func rio(pai: Node, a: Vector2, b: Vector2) -> void:
	var d := b - a
	var folga := 110.0
	Fx._quadro(pai, a, RIO, Rect2(minf(0.0, d.x) - folga, minf(0.0, d.y) - folga * 0.7, absf(d.x) + folga * 2.0, absf(d.y) + folga * 1.4), 6.4,
		{"fim": Vector2(d.x, -d.y) / Fx.U, "dur": 6.4}, -3)
	Fx.selo_em_pe(pai, a + Vector2(0, -46) + d.normalized() * 24.0, d, 40.0, 1.2)
	clima(pai, a + d * 0.6, maxf(260.0, d.length() * 0.8), 3.6)
	var chao := Vector2(d.x, d.y * 2.0)
	var comp := chao.length()
	var eixo := chao / maxf(1.0, comp)
	var lado := Vector2(-eixo.y, eixo.x)
	var quantos := 8
	for i in quantos:
		var f := (i + 0.8) / (quantos + 0.3)
		for s in [-1.0, 1.0]:
			var larg := lerpf(30.0, 74.0, f) + randf_range(0.0, 16.0)
			var g: Vector2 = eixo * comp * f + lado * s * larg
			var onde := a + Vector2(g.x, g.y * 0.5)
			if onde.distance_to(a) < 55.0:
				continue
			var h := randf_range(22.0, 52.0) * (0.6 if g.y * 0.5 > d.y * f else 1.0)
			pai.get_tree().create_timer(f).timeout.connect(func():
				if is_instance_valid(pai):
					pico(pai, onde, h, 6.2 - f))
	pai.get_tree().create_timer(0.85).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		redemoinho(pai, b + Vector2(0, -48), 92.0, 1.8, 0.3, 3.2, 0)
		Fx.labareda(pai, b, 34.0, 62.0, 1.0, 0.6)
		SpellFx.flash(pai, b + Vector2(0, -30), Color(1, 0.5, 0.15), 2.4, 1.5, 0.7))


## Meteoro: a área é marcada, uma rocha de magma cai em `queda` segundos (junto com o dano) e explode.
static func meteoro(pai: Node, centro: Vector2, raio_tiles: float, queda := 0.6) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	Fx.selo_chao(pai, centro, rx, queda + 0.25)
	var dir := Vector2(0.34, 0.94).normalized()
	var de := centro + Vector2(0, -20) - dir * 520.0
	var no := Node2D.new()
	no.position = de
	no.z_index = 6
	pai.add_child(no)
	var r := 42.0
	var pedra := bola(no, r, dir)
	var tw := no.create_tween()
	tw.tween_property(no, "position", centro + Vector2(0, -20), queda).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_method(func(x: float): cauda(pedra, x, r), 0.0, 520.0, queda)
	tw.tween_callback(func():
		if is_instance_valid(pai):
			SpellFx.flash(pai, centro + Vector2(0, -40), Color(1, 0.85, 0.55), 3.6, 2.6, 0.5)
			clima(pai, centro, rx * 2.6, 4.2)
			poca(pai, centro, rx * 1.05, 5.0, 0.5)
			Fx.onda(pai, centro, rx * 2.0, 0.6, 40.0)
			Fx.onda(pai, centro, rx * 1.4, 0.9, 24.0)
			redemoinho(pai, centro + Vector2(0, -55), rx * 1.15, 2.4, 0.35, 2.4, 0)
			Fx.labareda(pai, centro, rx * 0.4, rx * 0.7, 1.6)
			coroa(pai, centro, rx * 1.02, 62.0, 4.6, 12)
		no.queue_free())


## Escudo de Lava: asas e fitas enquanto o escudo existe; quando ele acaba, explode.
static func escudo_estado(dono: Node2D, ativo: bool) -> void:
	var atual: Array = dono.get_meta("lava_cupula") if dono.has_meta("lava_cupula") else []
	if ativo:
		if not atual.is_empty() and is_instance_valid(atual[0]):
			return
		var tras := Fx._quadro(null, Vector2(0, -44), ESCUDO, Rect2(-210, -190, 420, 260), 0.0, {"frente": false}, -1)
		var frente := Fx._quadro(null, Vector2(0, -44), ESCUDO, Fx._quad(115, 120), 0.0, {"frente": true}, 4)
		dono.add_child(tras)
		dono.add_child(frente)
		dono.set_meta("lava_cupula", [tras, frente])
		Fx.selo_chao(dono.get_parent(), dono.global_position, 78.0, 0.9)
	elif dono.has_meta("lava_cupula"):
		dono.remove_meta("lava_cupula")
		for q in atual:
			if is_instance_valid(q):
				q.queue_free()
		var pai := dono.get_parent()
		if pai == null:
			return
		var p := dono.global_position
		clima(pai, p, 320.0, 2.2)
		poca(pai, p, 90.0, 2.8)
		Fx.onda(pai, p, 250.0, 0.75, 44.0)
		redemoinho(pai, p + Vector2(0, -44), 140.0, 1.3, 0.45, 3.0, 4)
		coroa(pai, p, 96.0, 40.0, 2.4, 10)
		SpellFx.flash(pai, p + Vector2(0, -40), Color(1, 0.65, 0.25), 3.2, 1.9, 0.5)
