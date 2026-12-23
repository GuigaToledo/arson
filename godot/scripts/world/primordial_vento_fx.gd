extends RefCounted
## Primordiais de Vento no visual aprovado (prompts/previa-primordial-vento-isometrico.html): Colapso
## Primordial, Caos Original e Aceleração Ancestral. A nuvem do Voar está em nuvem_voadora.gd e as asas em
## asas.gd. Só desenho: não mexe em dano. Sem class_name: use preload. As peças 3D saem de
## ferramentas/sprites3d/primordial_vento_pecas.py e primordial_vento_mago.py.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const FogoFx := preload("res://scripts/world/primordial_fogo_fx.gd")
const Floresta := preload("res://scripts/world/floresta_fx.gd")
const DRAGAO := preload("res://shaders/primvento_dragao.gdshader")
const CARGA := preload("res://shaders/primvento_carga.gdshader")
const VOO_AR := preload("res://shaders/primvento_voo.gdshader")
const SOLO := preload("res://shaders/primvento_solo.gdshader")
const BEIRA := preload("res://shaders/primvento_beira.gdshader")
const MURALHA := preload("res://shaders/primvento_muralha.gdshader")
const BATIDA := preload("res://shaders/primvento_batida.gdshader")
const BAFO := preload("res://shaders/primvento_bafo.gdshader")
const ESFERA := preload("res://shaders/primvento_esfera.gdshader")
const CAOSCHAO := preload("res://shaders/primvento_caoschao.gdshader")
const ELO := preload("res://shaders/primvento_elo.gdshader")
const ESTOUROC := preload("res://shaders/primvento_estouroc.gdshader")
const CAOSFIM := preload("res://shaders/primvento_caosfim.gdshader")
const DISTORCE := preload("res://shaders/primvento_distorce.gdshader")
const CONFUSO := preload("res://shaders/primvento_confuso.gdshader")
const AURA := preload("res://shaders/primvento_aura.gdshader")
const NASCE := preload("res://shaders/primvento_nasce.gdshader")
const VULTO := preload("res://shaders/primvento_vulto.gdshader")
const LUZ := Color(0.7, 1.0, 0.9)
const UC := 267.0            # pixels por unidade do que está preso ao corpo: na prévia o mago era 1,24 vez maior
const MERGULHO := 1.3        # Colapso: do comando até a cabeça do dragão bater no chão (é quando vem o dano)
const ALTO := 88.0           # Caos: altura da esfera
const MATIZ := [Color(0.62, 0.28, 1.0), Color(0.22, 0.82, 1.0), Color(1.0, 0.22, 0.68), Color(0.42, 1.0, 0.5), Color(1.0, 0.6, 0.18)]


## Folhas grandes: só entram na memória na primeira vez que a magia é usada.
static func _tex(nome: String) -> Texture2D:
	return load("res://assets/vf/magia/primvento_%s.webp" % nome)


static func _daqui(pai: Node, s: float, fn: Callable) -> void:
	FogoFx._daqui(pai, s, fn)


static func _p(q: Node2D, nome: String, v) -> void:
	(q.material as ShaderMaterial).set_shader_parameter(nome, v)


static func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


static func _un(v: Vector2) -> Vector2:
	return FogoFx._un(v)


static func _move(q: Node2D, fn: Callable) -> void:
	q.mover = fn
	fn.call(0.0)


static func _area(x: float, y: float, w: float, h: float, u: float) -> Rect2:   # em unidades, y para baixo
	return Rect2(x * u, y * u, w * u, h * u)


# ------------------------------------------------------------ Colapso Primordial
static func _carga(t: float) -> float:
	return smoothstep(0.0, 5.0, t)


static func _tam(carga: float) -> float:
	return lerpf(0.60, 1.24, pow(carga, 0.8))


## O dragão de vento nasce enrolado no mago e cresce enquanto ele carrega. `c` é a carga do prim_ctl
## {t, solto}; em `solto` tudo isto some e quem segue é colapso_solta().
static func colapso(pai: Node, pl: Node2D, c: Dictionary) -> void:
	for n in ["vooa", "voob"]:      # o voo entra na memória enquanto ele ainda está carregando
		ResourceLoader.load_threaded_request("res://assets/vf/magia/primvento_%s.webp" % n)
	Fx.selo_chao(pai, pl.global_position, 80.0, 1.2, false, false, false, true)
	var id := pl.get_instance_id()
	var partes: Array = []
	partes.append([Fx._quadro(pai, pl.global_position, SOLO, Fx._quad(1.05 * Fx.U, 0.55 * Fx.U), 0.0, {}, -3), 0.0, "solo"])
	partes.append([Fx._quadro(pai, pl.global_position, BEIRA, Fx._quad(1150.0, 580.0), 0.0, {}, -3), 0.0, "beira"])
	for frente in [false, true]:
		var s := 1.0 if frente else -1.0
		partes.append([Fx._quadro(pai, pl.global_position, CARGA, _area(-0.95, -0.85, 1.9, 1.25, UC), 0.0, {"u": UC, "lado": -s}, 0), 3.0 * s, "ar"])
		partes.append([Fx._quadro(pai, pl.global_position, DRAGAO, _area(-0.62, -0.746, 1.24, 0.93, UC), 0.0, {"u": UC, "folha_": _tex("dragb" if frente else "draga")}, 0), 2.0 * s, "dragao"])
	for p in partes:
		var q: Node2D = p[0]
		var dy: float = p[1]
		var tipo: String = p[2]
		_move(q, func(t: float):
			if c.has("solto") or not is_instance_id_valid(id) or bool((instance_from_id(id) as Node).get("dead")):
				# o dragão já levantou voo; o ar em volta some aos poucos
				if tipo == "dragao":
					q.queue_free()
					return
				q.set_meta("some", float(q.get_meta("some", 0.0)) + q.get_process_delta_time())
				_p(q, "u_f", 1.0 - _seg(q.get_meta("some"), 0.0, 0.35))
				if float(q.get_meta("some")) > 0.35:
					q.queue_free()
				return
			q.position = (instance_from_id(id) as Node2D).global_position + Vector2(0, dy)
			var k := _carga(t)
			match tipo:
				"solo":
					_p(q, "raio_", lerpf(0.30, 0.66, k))
					_p(q, "u_f", 0.8 * _seg(t, 0.0, 0.6))
					_p(q, "u_luz", 0.4 + 0.6 * k)
				"beira":
					_p(q, "u_r", float(c.raio) * Fx.TILE_RX / Fx.U)
					_p(q, "u_f", _seg(t, 0.2, 0.8))
				"ar":
					_p(q, "u_carga", k)
					_p(q, "u_f", _seg(t, 0.1, 0.8))
				"dragao":
					# 0-4 nasce, 5-8 bate as asas enrolado
					var n := t / 1.25 * 4.0
					var a := floorf(n)
					var b := a + 1.0
					if n >= 4.0:
						n = fmod((t - 1.25) * 2.6, 4.0)
						a = floorf(n) + 5.0
						b = 5.0 + fmod(a - 4.0, 4.0)
						if t < 1.63:
							a = 4.0
					elif a > 3.5:
						b = 5.0
					_p(q, "u_n", a)
					_p(q, "u_n2", b)
					_p(q, "u_k", n - floorf(n))
					_p(q, "u_s", _tam(k))
					_p(q, "u_f", smoothstep(0.0, 0.35, t))
					_p(q, "u_luz", Vector3(0.45, 0.75, 0.8) * 0.06 * k)
		)


## O dragão desenrola, sobe, faz a curva e mergulha de cabeça; em MERGULHO segundos o chão estoura.
static func colapso_solta(pai: Node, pos: Vector2, carga_t: float, raio_tiles: float) -> void:
	var carga := _carga(carga_t)
	var s := _tam(carga)
	var k := 1.093 * s
	for frente in [false, true]:
		var q := Fx._quadro(pai, pos + Vector2(0, 2.0 if frente else -2.0), DRAGAO, _area(-0.5904 * k, -0.854 * k, k, 1.1 * k, UC), MERGULHO + 7.0 / 18.0,
			{"u": UC, "folha_": _tex("voob" if frente else "vooa"), "u_voa": true, "u_s": s}, 0)
		_move(q, func(t: float):
			_p(q, "u_n", floorf(t / MERGULHO * 19.0) if t < MERGULHO else minf(25.0, 19.0 + floorf((t - MERGULHO) * 18.0)))
			_p(q, "u_luz", Vector3(0.45, 0.75, 0.8) * (0.06 * carga + (0.34 * (0.6 + 0.4 * sin(t * 40.0)) if t >= MERGULHO else 0.0))))
	var ar := Fx._quadro(pai, pos + Vector2(0, 3), VOO_AR, _area(-0.6 * s, -0.85 * s, 1.3 * s, 1.05 * s, UC), MERGULHO, {"u": UC * s}, 0)
	_move(ar, func(t: float): _p(ar, "u_m", t / MERGULHO))
	var chao := Fx._quadro(pai, pos, SOLO, Fx._quad(1.05 * Fx.U, 0.55 * Fx.U), MERGULHO + 1.2, {"raio_": 0.66}, -3)
	_move(chao, func(t: float):
		_p(chao, "u_f", 0.8 * (1.0 - _seg(t, MERGULHO + 0.3, MERGULHO + 1.2)))
		_p(chao, "u_luz", 1.0 if t < MERGULHO else 4.0 * (1.0 - _seg(t, MERGULHO, MERGULHO + 0.8)))
		_p(chao, "u_sombra", _seg(t, MERGULHO - 0.45, MERGULHO) if t < MERGULHO else 0.0))
	_daqui(pai, MERGULHO, func(): _bate(pai, pos, raio_tiles))


static func _bate(pai: Node, pos: Vector2, raio_tiles: float) -> void:
	var r := raio_tiles * Fx.TILE_RX / Fx.U
	var h := 0.17 * clampf(r / 1.2, 0.85, 1.7)
	SpellFx.flash(pai, pos + Vector2(0, -20), LUZ, 3.4, 3.2, 0.5)
	SpellArt.shake(pai, 12.0, 0.9)
	Fx._quadro(pai, pos, BATIDA, Fx._quad((0.45 + r * 0.62) * Fx.U, (0.30 + r * 0.31) * Fx.U), 1.1, {"chao": true, "u_r": r}, -2)
	Fx._quadro(pai, pos, BATIDA, _area(-0.95, -1.0, 1.9, 1.45, Fx.U), 1.5, {"u_r": r}, 5)
	for lado in [1.0, -1.0]:
		var area := _area(-r, -r * 0.5 - h * 1.4, r * 2.0, r * 0.5 + h * 1.4 + 0.04, Fx.U) if lado > 0.0 else _area(-r, -h * 1.4, r * 2.0, r * 0.5 + h * 1.4 + 0.04, Fx.U)
		var q := Fx._quadro(pai, pos, MURALHA, area, 1.55, {"lado": lado, "u_h": h, "sem": 0.0 if lado > 0.0 else 5.0}, -1 if lado > 0.0 else 5)
		_move(q, func(t: float):
			_p(q, "u_r", r * (1.0 - pow(1.0 - clampf(t / 1.15, 0.0, 1.0), 2.2)))
			_p(q, "u_r2", r * 0.93 * (1.0 - pow(1.0 - clampf((t - 0.28) / 1.2, 0.0, 1.0), 2.2)))
			_p(q, "u_f", 1.0 - _seg(t, 0.65, 1.2))
			_p(q, "u_f2", 0.0 if t < 0.28 else 1.0 - _seg(t, 0.95, 1.55)))


## Quem a explosão alcança: folhas e poeira voam dele, e o corpo salta (menos chefe e quem já está no ar).
static func bafo(pai: Node, m: Node2D) -> void:
	var e := FogoFx._tam(m)
	Fx._quadro(pai, m.global_position, BAFO, _area(-0.5 * e, -0.62 * e, 1.0 * e, 0.8 * e, Fx.U), 1.1, {"e_": e, "sem": float(randi() % 60)}, 5)
	var vis = m.get("visual")
	if bool(m.get("boss")) or bool(m.get("dead")) or m.get("drag") != null or not (vis is Node2D) or absf((vis as Node2D).position.y) > 1.0:
		return
	var tw := m.create_tween()
	tw.tween_method(func(k: float): (vis as Node2D).position.y = -sin(k * PI) * 34.0, 0.0, 1.0, 0.5)
	tw.tween_callback(func(): (vis as Node2D).position.y = 0.0)


# ------------------------------------------------------------ Caos Original
## A esfera paira no meio da zona. `z` é a zona do prim_ctl; z.surto = 1 a cada explosão.
static func caos(pai: Node, pl: Node2D, pos: Vector2, raio_tiles: float, z: Dictionary) -> void:
	var dur := float(z.dur)
	var de: Vector2 = pl.staff_tip() + Vector2(0, -40)
	var alto := pos + Vector2(0, -ALTO)
	Fx.selo_em_pe(pai, de, (alto - de).normalized() if alto.distance_to(de) > 4.0 else Vector2.RIGHT, 38.0, 0.8, false, false, false, true)
	Fx._quadro(pai, de, ELO, Rect2(Vector2.ZERO, Vector2.ZERO).expand(alto - de).grow(85.0), 0.7, {"u_b": _un(alto - de), "muda": true, "u_dur": 0.7}, 5)
	var r := raio_tiles * Fx.TILE_RX
	var ch := Fx._quadro(pai, pos, CAOSCHAO, Fx._quad(r * 1.35, r * 0.72), dur + 0.7, {"u_r": r / Fx.U}, -3)
	_move(ch, func(t: float):
		_p(ch, "u_f", _seg(t, 0.0, 0.5) * (1.0 - _seg(t, dur, dur + 0.7)))
		_p(ch, "u_surto", float(z.get("surto", 0.0))))
	var q := Fx._quadro(pai, pos, ESFERA, _area(-0.80, -0.80, 1.6, 1.6, Fx.U), dur, {"folha_": _tex("caos")}, 0)
	# o nó fica no chão (é por ele que se decide quem está na frente) e o desenho sobe
	q.area.position.y -= ALTO
	_p(q, "u_y", ALTO / Fx.U)
	_move(q, func(t: float):
		var dt := q.get_process_delta_time() if t > 0.0 else 0.0
		z["surto"] = maxf(0.0, float(z.get("surto", 0.0)) - dt / 0.4)
		var implode := _seg(t, dur - 0.45, dur)
		var surto: float = maxf(float(z.surto), implode)
		_p(q, "u_s", 0.56 * (1.0 - pow(1.0 - _seg(t, 0.0, 0.7), 3.0)) * (1.0 + 0.05 * sin(t * 6.0) + 0.10 * float(z.surto) - 0.62 * implode * implode))
		_p(q, "u_y", (ALTO + 4.0 * sin(t * 3.1)) / Fx.U)
		_p(q, "u_f", _seg(t, 0.0, 0.2))
		_p(q, "u_surto", surto))
	_daqui(pai, dur, func():
		SpellFx.flash(pai, alto, MATIZ[0], 3.0, 2.6, 0.5)
		SpellArt.shake(pai, 8.0, 0.5)
		Fx._quadro(pai, alto, CAOSFIM, Fx._quad(0.85 * Fx.U, 0.8 * Fx.U), 1.2, {}, 5)
		_estouro(pai, alto, 0.34, 0)
		_daqui(pai, 0.07, func(): _estouro(pai, alto + Vector2(-40, 20), 0.20, 2))
		_daqui(pai, 0.11, func(): _estouro(pai, alto + Vector2(46, -7), 0.19, 1)))


static func _estouro(pai: Node, pos: Vector2, raio: float, cor: int) -> void:
	var r := raio * 2.35 * Fx.U
	Fx._quadro(pai, pos, ESTOUROC, Fx._quad(r, r), 1.1, {"u_r": raio, "u_k": float(cor), "sem": float(randi() % 50)}, 5)


## A esfera cospe um raio de uma cor e o lugar explode.
static func caos_golpe(pai: Node, centro: Vector2, onde: Vector2, z: Dictionary) -> void:
	var cor := randi() % 5
	z["surto"] = 1.0
	var a := centro + Vector2(0, -ALTO)
	var b := onde + Vector2(0, -14)
	Fx._quadro(pai, a, ELO, Rect2(Vector2.ZERO, Vector2.ZERO).expand(b - a).grow(85.0), 0.32, {"u_b": _un(b - a), "u_k": float(cor), "u_dur": 0.32}, 5)
	_estouro(pai, b + Vector2(0, -12), 0.17, cor)
	SpellFx.flash(pai, b, MATIZ[cor], 1.6, 1.0, 0.3)


## Estado do monstro na zona: levado para o lado errado (2), corpo distorcido (1) ou sem magia (silêncio).
static func caos_alvo(pai: Node, m: Node2D) -> void:
	if m.has_meta("caos_fx") and is_instance_id_valid(m.get_meta("caos_fx")):
		return
	var id := m.get_instance_id()
	var e := FogoFx._tam(m)
	var f := {"gira": 0.0, "dist": 0.0, "cala": 0.0, "mat": null}
	for frente in [true, false]:
		var q := Fx._quadro(pai, m.global_position, CONFUSO, _area(-0.24 * e, -0.40 * e, 0.48 * e, 0.52 * e, Fx.U), 0.0, {"lado": -1.0 if frente else 1.0, "e_": e}, 0)
		if frente:
			m.set_meta("caos_fx", q.get_instance_id())
		_move(q, func(_t: float):
			var dt := q.get_process_delta_time()
			var vivo := is_instance_id_valid(id) and not bool((instance_from_id(id) as Node).get("dead"))
			var o: Node2D = instance_from_id(id) if vivo else null
			var modo := int(o.get("caos_modo")) if vivo and float(o.get("caos_t")) > 0.0 else 0
			var mudo := vivo and float(o.get("silencio_t")) > 0.0
			if frente:       # um dos dois quadros cuida da conta; o outro só lê
				f.gira = move_toward(f.gira, 1.0 if modo == 2 else 0.0, dt * 5.0)
				f.dist = move_toward(f.dist, 1.0 if modo == 1 else 0.0, dt * 5.0)
				f.cala = move_toward(f.cala, 1.0 if mudo else 0.0, dt * 5.0)
				_distorcer(o, f)
			_p(q, "u_gira", f.gira)
			_p(q, "u_cala", f.cala)
			if vivo:
				q.position = o.global_position + Vector2(0, 2.0 if frente else -2.0)
			if (not vivo or (modo == 0 and not mudo)) and f.gira + f.dist + f.cala <= 0.0:
				q.queue_free())
		if frente:
			q.tree_exiting.connect(func():
				if f.mat != null and is_instance_id_valid(id):
					var v = instance_from_id(id).get("visual")
					if v is Node2D and v.material == f.mat:
						Floresta._vestir_pedra(v, null))


static func _distorcer(m: Node2D, f: Dictionary) -> void:
	var vis = m.get("visual") if m != null else null
	if not (vis is Node2D):
		return
	if f.dist > 0.0 and f.mat == null and vis.material == null and not vis.has_meta("estatua"):
		f.mat = ShaderMaterial.new()
		f.mat.shader = DISTORCE
		Floresta._vestir_pedra(vis, f.mat)
	if f.mat == null:
		return
	if f.dist <= 0.0:
		if vis.material == f.mat:
			Floresta._vestir_pedra(vis, null)
		f.mat = null
		return
	f.mat.set_shader_parameter("u_f", f.dist)
	f.mat.set_shader_parameter("u_pes", m.global_position)


# ------------------------------------------------------------ Aceleração Ancestral
static func acel_viva(pl: Node2D) -> bool:
	return pl.has_meta("acel_fx") and is_instance_id_valid(pl.get_meta("acel_fx")) and not (instance_from_id(pl.get_meta("acel_fx")) as Node).is_queued_for_deletion()


## Vento em volta do mago enquanto `acel_t` durar, com vultos dele ficando para trás na corrida.
static func aceleracao(pai: Node, pl: Node2D, nova := true) -> void:
	var id := pl.get_instance_id()
	if nova:
		Fx.selo_chao(pai, pl.global_position, 74.0, 1.0, false, false, false, true)
		var n := Fx._quadro(pai, pl.global_position, NASCE, _area(-0.48, -1.02, 0.96, 1.2, UC), 0.75, {"u": UC}, 5)
		n.mover = func(_t: float):
			if is_instance_id_valid(id):
				n.position = (instance_from_id(id) as Node2D).global_position + Vector2(0, float(pl.visual.position.y))
		_daqui(pai, 0.33, func():
			if is_instance_id_valid(id):
				SpellFx.flash(pai, pl.global_position + Vector2(0, -50), Color(0.7, 0.75, 1.0), 2.8, 1.8, 0.4)
				SpellArt.shake(pai, 5.0, 0.3))
	if acel_viva(pl):
		return
	var chao := Fx._quadro(pai, pl.global_position, AURA, Fx._quad(0.44 * UC, 0.24 * UC), 0.0, {"u": UC, "chao": true, "u_f": 0.0}, -3)
	var q := Fx._quadro(pai, pl.global_position, AURA, _area(-0.34, -0.50, 0.68, 0.62, UC), 0.0, {"u": UC, "u_f": 0.0}, 4)
	pl.set_meta("acel_fx", q.get_instance_id())
	var chao_id := chao.get_instance_id()
	q.tree_exiting.connect(func():
		if is_instance_id_valid(chao_id):
			(instance_from_id(chao_id) as Node).queue_free())
	var est := {"f": 0.0, "prox": 0.0, "n": 0}
	_move(q, func(t: float):
		var dt := q.get_process_delta_time() if t > 0.0 else 0.0
		var dono: Node2D = instance_from_id(id) if is_instance_id_valid(id) else null
		var liga := dono != null and float(dono.get("acel_t")) > 0.3 and not bool(dono.get("dead"))
		est.f = move_toward(est.f, 1.0 if liga else 0.0, dt * 2.5)
		if not liga and est.f <= 0.0:
			q.queue_free()
			return
		if dono == null:
			return
		var y := float(dono.visual.position.y)
		q.position = dono.global_position + Vector2(0, y)
		_p(q, "u_f", est.f)
		if is_instance_id_valid(chao_id):
			chao.position = dono.global_position
			_p(chao, "u_f", est.f * (0.3 if y < -8.0 else 1.0))
		est.prox -= dt
		if liga and est.prox <= 0.0 and (dono.velocity as Vector2).length() > 150.0:
			est.prox = 0.085
			est.n += 1
			vulto(pai, dono, Color(0.30, 0.75, 1.0).lerp(Color(0.55, 0.35, 1.0), 0.5 + 0.5 * sin(est.n * 1.1))))


## Imagem parada do personagem, vestido como está, que some em meio segundo.
class Vulto:
	extends Node2D
	var partes: Array = []      # [textura, lugar, tamanho]
	var _t := 0.0

	func _process(d: float) -> void:
		_t += d
		if _t > 0.5:
			queue_free()
			return
		(material as ShaderMaterial).set_shader_parameter("u_f", 0.42 * (1.0 - smoothstep(0.05, 0.5, _t)))

	func _draw() -> void:
		for p in partes:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * float(p[2]))
			draw_texture(p[0], p[1])


static func vulto(pai: Node, dono: Node2D, cor: Color) -> void:
	var vis: CharacterVisual = dono.visual
	if not vis.visible:
		return
	var v := Vulto.new()
	for l in vis.get_children():
		if not (l is EquipLayer) or not l.visible:
			continue
		for sp in l.get_children():
			if sp is AnimatedSprite2D and sp.visible and sp.sprite_frames != null:
				var tx: Texture2D = sp.sprite_frames.get_frame_texture(sp.animation, sp.frame)
				if tx != null:
					v.partes.append([tx, sp.offset - tx.get_size() * 0.5, sp.scale.x])
	var m := ShaderMaterial.new()
	m.shader = VULTO
	m.set_shader_parameter("cor_", Vector3(cor.r, cor.g, cor.b))
	m.set_shader_parameter("u_f", 0.42)
	v.material = m
	v.position = dono.global_position + Vector2(0, vis.position.y - 1.0)
	v.rotation = vis.rotation
	v.scale = vis.scale
	pai.add_child(v)
