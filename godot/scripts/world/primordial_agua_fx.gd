extends RefCounted
## Primordiais de Água no visual aprovado (prompts/previa-primordial-agua-isometrico.html): Eco da Eternidade,
## Transposição, Dízimo da Morte e Fenda Dimensional. Só desenho: não mexe em dano. Sem class_name: use
## preload. As peças 3D saem de ferramentas/sprites3d/primordial_agua_pecas.py.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const FogoFx := preload("res://scripts/world/primordial_fogo_fx.gd")
const Floresta := preload("res://scripts/world/floresta_fx.gd")
const Gelo := preload("res://scripts/world/gelo_fx.gd")
const Granizo := preload("res://scripts/world/granizo_fx.gd")
const FOLHA := preload("res://shaders/primagua_folha.gdshader")
const FUNDA := preload("res://shaders/primagua_funda.gdshader")
const REFLEXO := preload("res://shaders/primagua_reflexo.gdshader")
const CORRE := preload("res://shaders/primagua_corre.gdshader")
const ESTEIRA := preload("res://shaders/primagua_esteira.gdshader")
const PINGA := preload("res://shaders/primagua_pinga.gdshader")
const DIZIMO := preload("res://shaders/primagua_dizimo.gdshader")
const VIDA := preload("res://shaders/primagua_vida.gdshader")
const CURA := preload("res://shaders/primagua_cura.gdshader")
const DESPEDACA := preload("res://shaders/primagua_despedaca.gdshader")
const CORPO := preload("res://shaders/primagua_corpo.gdshader")
const LUZ := Color(0.45, 0.8, 1.0)
const ECO_LADO := Vector2(108, 22)     # onde o reflexo fica em relação ao mago
const TROCA := 0.40                    # Transposição: as ondas se fecham e os dois trocam
const SAIDA := 0.62                    # saem do outro lado
const ONDA := 0.70                     # a chegada estoura (dano)
const GELA := 0.95
const QUEBRA := 1.95
const CHEGA := 0.9                     # Dízimo: a vida roubada alcança o mago
const CONGELADO := 1.5


## Folhas grandes: só entram na memória na primeira vez que a magia é usada.
static func _tex(nome: String) -> Texture2D:
	return load("res://assets/vf/magia/primagua_%s.png" % nome)


static func _daqui(pai: Node, s: float, fn: Callable) -> void:
	FogoFx._daqui(pai, s, fn)


static func _p(q: Node2D, nome: String, v) -> void:
	(q.material as ShaderMaterial).set_shader_parameter(nome, v)


static func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


static func _suave(x: float) -> float:   # chega rápido e assenta
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


static func _un(v: Vector2) -> Vector2:
	return FogoFx._un(v)


static func _move(q: Node2D, fn: Callable) -> void:
	q.mover = fn
	fn.call(0.0)


## Quadro de folha animado: `fn(t)` devolve (quadro, força).
static func _folha(pai: Node, pos: Vector2, nome: String, grade: Vector2, area: Rect2, dur: float, mx: float, desde: float, z: int, fn: Callable) -> Node2D:
	var q := Fx._quadro(pai, pos, FOLHA, area, dur, {"folha": _tex(nome), "grade": grade, "u_max": mx, "u_desde": desde}, z)
	_move(q, func(t: float):
		var v: Vector2 = fn.call(t)
		_p(q, "u_n", v.x)
		_p(q, "u_f", v.y))
	return q


static func _jorro(pai: Node, pos: Vector2, sx: float, sy: float, n0: float, vel: float, forca := 1.0, z := 0) -> void:
	var x := sx * Fx.U
	var y := sy * Fx.U
	_folha(pai, pos, "jorro", Vector2(6, 1), Rect2(-1.2 * x, -2.21 * y, 2.4 * x, 3.0 * y), (5.9 - n0) / vel, 5.0, 0.0, z,
		func(t: float): return Vector2(n0 + t * vel, forca * (1.0 - smoothstep(5.2, 5.9, n0 + t * vel))))


static func _funda(pai: Node, pos: Vector2, raio_max: float, dur: float, calma: float, fn: Callable) -> Node2D:
	var r := raio_max * Fx.U * 1.7
	var q := Fx._quadro(pai, pos, FUNDA, Fx._quad(r, r * 0.55), dur, {"u_calma": calma}, -3)
	_move(q, func(t: float):
		var v: Vector2 = fn.call(t)
		_p(q, "u_raio", v.x)
		_p(q, "u_f", v.y))
	return q


static func _pinga(pai: Node, pos: Vector2, e: float, quantas := 12, z := 5) -> void:
	var r := 190.0 * e
	Fx._quadro(pai, pos, PINGA, Rect2(-r, -r, r * 2.0, r + 60.0), 0.9, {"u_e": e, "u_sem": float(randi() % 90), "u_quantas": quantas}, z)


## Tinge o corpo com o shader CORPO enquanto `fn(t, material)` devolver true.
static func _tingir(pai: Node, alvo: Node2D, fn: Callable) -> void:
	var vis = alvo.get("visual")
	if not (vis is Node2D):
		return
	var id := alvo.get_instance_id()
	var m := ShaderMaterial.new()
	m.shader = CORPO
	m.set_shader_parameter("u_e", FogoFx._tam(alvo))
	m.set_shader_parameter("u_pes", alvo.global_position)
	fn.call(0.0, m)
	Floresta._vestir_pedra(vis, m)
	var q := Fx._quadro(pai, alvo.global_position, FOLHA, Rect2(0, 0, 1, 1), 0.0, {"u_f": 0.0}, -3)
	q.mover = func(t: float):
		if not is_instance_id_valid(id) or not fn.call(t, m):
			q.queue_free()
			return
		m.set_shader_parameter("u_pes", (instance_from_id(id) as Node2D).global_position)
	q.tree_exiting.connect(func():
		if is_instance_id_valid(id):
			var v = instance_from_id(id).get("visual")
			if v is Node2D and v.material == m:
				Floresta._vestir_pedra(v, null))


static func _esconder(pai: Node, quem: Node2D, dur: float) -> void:
	_tingir(pai, quem, func(t: float, m: ShaderMaterial) -> bool:
		m.set_shader_parameter("u_alfa", 0.0)
		return t < dur)


static func _congelar(pai: Node, quem: Node2D, dur: float) -> void:
	_tingir(pai, quem, func(t: float, m: ShaderMaterial) -> bool:
		m.set_shader_parameter("u_gelo", 0.9 * _seg(t, 0.0, 0.2) * (1.0 - _seg(t, dur, dur + 0.4)))
		return t < dur + 0.4 and not bool(quem.get("dead")) if is_instance_valid(quem) else false)


# ------------------------------------------------------------ Eco da Eternidade
static func eco_vivo(pl: Node2D) -> bool:
	return pl.has_meta("eco_reflexo") and is_instance_id_valid(pl.get_meta("eco_reflexo")) and not (instance_from_id(pl.get_meta("eco_reflexo")) as Node).is_queued_for_deletion()


## De onde o reflexo lança (Vector2.INF = ainda não há reflexo).
static func eco_lugar(pl: Node2D) -> Vector2:
	return (instance_from_id(pl.get_meta("eco_reflexo")) as Node2D).global_position if eco_vivo(pl) else Vector2.INF


## O reflexo repete o gesto da magia, virado para `alvo`.
static func eco_gesto(pl: Node2D, alvo: Vector2) -> void:
	if not eco_vivo(pl):
		return
	var q := instance_from_id(pl.get_meta("eco_reflexo")) as Node2D
	q.set_meta("gesto", Time.get_ticks_msec())
	q.set_meta("rumo", Iso.dir_from_vector(alvo - q.global_position))
	_jorro(q.get_parent(), q.global_position + Vector2(0, 4), 0.13, 0.06, 1.6, 7.0, 0.8)


## Boneco igual ao do jogador, com o mesmo equipamento, numa tela só dele (a imagem vira água no shader).
static func _boneco(pl: Node2D, lado: float) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(384, 384)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var orig: CharacterVisual = pl.visual
	var c := CharacterVisual.new()
	c.name = "Copia"
	c.body_item = orig.body_item
	c.body_colors = orig.body_colors.duplicate()
	c.scale = orig.scale * (384.0 / lado)
	c.position = Vector2(192.0, 384.0 * 0.8)
	vp.add_child(c)
	c.setup(pl.equipment)
	return vp


static func _posar(c: CharacterVisual, orig: CharacterVisual, olha: String, anim: String, t_anim: float, t: float) -> void:
	c.vestir(orig.armadura)
	c.dir = olha
	c.anim = anim
	var pose := PlaceholderPainter.pose(olha, anim, t * 7.0 if anim == "run" else 0.0, t, t_anim)
	for l: EquipLayer in c.layers.values():
		l.update_pose(olha, anim, int(t_anim * CharacterVisual.FPS), pose)
	c._reorder(false)


## O espelho d'água se abre ao lado do mago e o reflexo dele se levanta; fica enquanto `eco_t` durar.
static func eco(pai: Node, pl: Node2D) -> void:
	if eco_vivo(pl):
		return
	var id := pl.get_instance_id()
	var lado := 220.0
	var onde := pl.global_position + ECO_LADO
	var est := {"fim": 0.0, "h": -0.26, "anda": 0.0, "anim": "idle", "ini": 0.0}
	var poca := _funda(pai, onde, 0.205, 0.0, 0.7, func(t: float):
		var f := 1.0 - _suave(_seg(est.fim, 0.55, 1.4))
		var a := _suave(t / 0.6) * f
		return Vector2(0.205 * a, minf(1.0, a * 3.0)))
	var area := Rect2(-lado * 0.5, -lado * 0.8, lado, lado)
	var q := Fx._quadro(pai, onde, REFLEXO, area, 0.0, {"u_lado": lado / Fx.U, "u_pe": 0.8, "u_nasce": 0.0}, 0)
	var vp := _boneco(pl, lado)
	q.add_child(vp)
	_p(q, "copia", vp.get_texture())
	pl.set_meta("eco_reflexo", q.get_instance_id())
	Fx.selo_em_pe(pai, pl.global_position + Vector2(40, -58), Vector2(1, 0.2).normalized(), 40.0, 0.7, true)
	_daqui(pai, 0.45, func():
		_jorro(pai, q.position + Vector2(0, -5), 0.13, 0.135, 0.3, 5.0, 0.55)
		_jorro(pai, q.position + Vector2(0, 6), 0.15, 0.085, 0.3, 4.6, 0.95)
		_pinga(pai, q.position + Vector2(0, -20), 0.9)
		SpellFx.flash(pai, q.position + Vector2(0, -50), LUZ, 2.0, 1.4, 0.5))
	var poca_id := poca.get_instance_id()
	q.tree_exiting.connect(func():
		if is_instance_id_valid(poca_id):
			(instance_from_id(poca_id) as Node).queue_free())
	_move(q, func(t: float):
		var dt := q.get_process_delta_time() if t > 0.0 else 0.0
		var dono: Node2D = instance_from_id(id) if is_instance_id_valid(id) else null
		if est.fim > 0.0 or dono == null or bool(dono.get("dead")) or float(dono.get("eco_t")) <= 0.0:
			if est.fim <= 0.0:
				_jorro(pai, q.position + Vector2(0, 3), 0.15, 0.10, 2.4, 3.2, 0.9)
				_pinga(pai, q.position + Vector2(0, -36), 0.6)
			est.fim += dt + 0.0001
			_p(q, "u_some", clampf(est.fim / 0.9, 0.001, 1.0))
			if est.fim > 1.45:
				q.queue_free()
			return
		# desliza com a poça para acompanhar o mago
		var quer := dono.global_position + ECO_LADO
		var falta := q.position.distance_to(quer)
		if falta > 900.0:
			q.position = quer
		elif falta > 12.0:
			q.position = q.position.lerp(quer, 1.0 - exp(-dt * 5.0))
		est.anda = move_toward(est.anda, 1.0 if falta > 26.0 else 0.0, dt * 6.0)
		if is_instance_id_valid(poca_id):
			(instance_from_id(poca_id) as Node2D).position = q.position
		var gesto := (Time.get_ticks_msec() - int(q.get_meta("gesto", -9999))) / 1000.0
		var olha := str(dono.get("facing"))
		var anim := "run" if est.anda > 0.5 else "idle"
		if gesto < 0.5:
			anim = "cast"
			olha = str(q.get_meta("rumo", olha))
		if anim != est.anim:
			est.anim = anim
			est.ini = t
		var sobe := _suave(_seg(t, 0.5, 1.2))
		var copia := vp.get_node("Copia") as CharacterVisual
		_posar(copia, dono.visual, olha, anim, gesto if anim == "cast" else t - est.ini, t)
		_p(q, "u_nasce", sobe)
		_p(q, "u_h", -0.26 * (1.0 - sobe) + 0.006 * sin(t * 2.2) * sobe)
		_p(q, "u_luz", maxf(1.0 - _seg(t, 1.2, 1.9), 1.0 - _seg(gesto, 0.25, 0.6))))


# ------------------------------------------------------------ Transposição
static func _fecha(pai: Node, quem: Node2D, tam: float) -> void:
	var id := quem.get_instance_id()
	var s := tam * Fx.U
	for frente in [false, true]:
		var dy := 2.0 if frente else -2.0
		var q := _folha(pai, quem.global_position + Vector2(0, dy), "fecha", Vector2(6, 2), Rect2(-1.45 * s, -2.0735 * s, 2.9 * s, 2.9 * s), TROCA + 0.34, 5.0, 6.0 if frente else 0.0, 0,
			func(t: float): return Vector2(t / TROCA * 4.3 + smoothstep(TROCA, TROCA + 0.18, t) * 1.2, 1.0 - _seg(t, TROCA + 0.12, TROCA + 0.34)))
		var anima: Callable = q.mover
		q.mover = func(t: float):       # até fechar, a onda acompanha quem está dentro
			anima.call(t)
			if t < TROCA - 0.03 and is_instance_id_valid(id):
				q.position = (instance_from_id(id) as Node2D).global_position + Vector2(0, dy)


## Uma onda se fecha sobre cada um. Em TROCA segundos chame `troca_feita`.
static func transposicao(pai: Node, mago: Node2D, alvo: Node2D) -> void:
	for quem: Node2D in [mago, alvo]:
		_fecha(pai, quem, 0.28 * (clampf(FogoFx._tam(alvo), 0.9, 1.7) if quem == alvo else 1.0))
		_funda(pai, quem.global_position, 0.2, TROCA + 0.1, 0.1, func(t: float): return Vector2(0.19 * _suave(t / 0.3), 1.0))
		_daqui(pai, TROCA - 0.12, func():
			if is_instance_valid(quem):
				_esconder(pai, quem, SAIDA - TROCA + 0.12))


## Os dois já trocaram: `a` = de onde o mago saiu, `b` = onde ele chega. A onda estoura em ONDA - TROCA segundos.
static func troca_feita(pai: Node, a: Vector2, b: Vector2, raio_tiles: float) -> void:
	for l in [1.0, -1.0]:
		var de := a if l > 0.0 else b
		var ate := b if l > 0.0 else a
		var q := Fx._quadro(pai, de, CORRE, Rect2(Vector2.ZERO, Vector2.ZERO).expand(ate - de).grow(95.0), 0.75, {"u_b": _un(ate - de), "u_lado": l}, -2)
		_move(q, func(t: float):
			_p(q, "u_k", smoothstep(0.0, SAIDA - TROCA + 0.02, t))
			_p(q, "u_f", 1.0 - _seg(t, 0.24, 0.75)))
	_funda(pai, a, 0.19, 1.6, 0.1, func(t: float): return Vector2(0.185, 1.0 - _seg(t, 0.7, 1.5)))
	_funda(pai, b, 0.42, GELA - TROCA + 0.4, 0.1, func(t: float): return Vector2(0.20 + 0.20 * _suave((t - ONDA + TROCA) / 0.35), 1.0 - _seg(t, GELA - TROCA, GELA - TROCA + 0.35)))
	_daqui(pai, SAIDA - TROCA - 0.03, func():
		for p: Vector2 in [a, b]:
			_jorro(pai, p + Vector2(0, -4), 0.17, 0.16, 0.6, 7.2, 0.9)
		_jorro(pai, a + Vector2(0, 8), 0.17, 0.09, 0.8, 7.5, 0.95)
		_pinga(pai, a + Vector2(0, -26), 0.9))
	_daqui(pai, ONDA - TROCA, func():
		var rx := raio_tiles * Fx.TILE_RX
		var s := 0.215 * Fx.U * clampf(raio_tiles / 3.5, 0.8, 1.4)
		var gela := GELA - ONDA
		var quebra := QUEBRA - ONDA
		for frente in [false, true]:
			_folha(pai, b + Vector2(0, 2.0 if frente else -2.0), "coroa", Vector2(5, 4), Rect2(-2.3 * s, -2.158 * s, 4.6 * s, 3.45 * s), quebra + 0.75, 9.0, 10.0 if frente else 0.0, 0,
				func(t: float):
					var n := t / 0.25 * 4.0 if t < 0.25 else 4.0 + _suave((t - gela) / 0.28)
					if t > quebra:
						n = 5.0 + minf(4.0, 1.0 + (t - quebra) * 5.4)
					return Vector2(n, 1.0 - smoothstep(0.45, 0.75, t - quebra)))
		SpellFx.flash(pai, b + Vector2(0, -20), LUZ, 3.0, 2.4, 0.4)
		SpellArt.shake(pai, 7.0, 0.45)
		_pinga(pai, b + Vector2(0, -50), 1.5)
		_pinga(pai, b + Vector2(0, -30), 1.1)
		_daqui(pai, gela - 0.05, func():
			Gelo.chao(pai, b, rx * 0.62, quebra - gela + 2.2, 0.5, 0.0, 0.4)
			Gelo.clima(pai, b, rx * 1.4, quebra - gela + 1.6))
		_daqui(pai, quebra, func():
			Granizo.lascas(pai, b + Vector2(0, -40), 1.5)
			Granizo.lascas(pai, b + Vector2(0, -20), 1.1, 12)
			SpellFx.flash(pai, b + Vector2(0, -30), Color(0.8, 0.95, 1.0), 2.6, 1.6, 0.35)
			SpellArt.shake(pai, 4.0, 0.35)))


# ------------------------------------------------------------ Dízimo da Morte
static func _peito(alvo: Node2D) -> float:
	var info = alvo.get("info")
	var corpo := str(info.get("body", "humano")) if info is Dictionary else "humano"
	return float({"quadrupede": 30.0, "slime": 14.0, "aranha": 20.0, "cobra": 12.0, "morcego": 44.0, "fantasma": 44.0}.get(corpo, 47.0)) * _escala(alvo)


static func _escala(alvo: Node2D) -> float:
	var info = alvo.get("info")
	return clampf(float(info.get("scale", 1.0)), 0.5, 5.0) if info is Dictionary else 1.0


## O coração salta do peito preso por uma corrente e acompanha o monstro, que continua andando.
## `e` é o vínculo do prim_ctl: {t, dur, tick, fim}. fim: 0 drenando, 1 explodiu com o alvo vivo, 2 alvo morto, 3 vínculo perdido.
static func dizimo(pai: Node, mago: Node2D, alvo: Node2D, e: Dictionary) -> void:
	var id := alvo.get_instance_id()
	var mid := mago.get_instance_id()
	var alto := _peito(alvo)
	var k := clampf(0.7 + 0.3 * _escala(alvo), 0.85, 1.6)
	var dir := (alvo.global_position - mago.global_position).normalized()
	Fx.selo_em_pe(pai, mago.global_position + Vector2(0, -46) + dir * 22.0, dir, 40.0, 0.8, true, true)
	var peito0 := alvo.global_position + Vector2(0, -alto)
	var est := {"h": peito0, "lado": signf(mago.global_position.x - alvo.global_position.x), "boom": -1.0, "pe": alvo.global_position, "bat": 0.0, "sai": 0.0}
	if est.lado == 0.0:
		est.lado = -1.0
	var folga := Vector2(0.27 * k + 0.36, 0.13 * k + 0.36) * Fx.U
	var q := Fx._quadro(pai, peito0, DIZIMO, Fx._quad(folga.x, folga.y), 0.0, {"folha": _tex("coracao"), "elos": _tex("corrente"), "u_e": k, "u_sai": 0.0, "u_liga": 0.0}, 2)
	e["fx"] = q.get_instance_id()
	_daqui(pai, 0.25, func():
		if is_instance_valid(q):
			Granizo.lascas(pai, q.position, 0.7, 9)
			SpellFx.flash(pai, q.position, Color(1, 0.3, 0.35), 1.6, 1.0, 0.3))
	q.mover = func(t: float):
		var dt := q.get_process_delta_time()
		if est.boom < 0.0 and int(e.fim) != 0:
			est.boom = 0.0
		if est.boom < 0.0 and not is_instance_id_valid(id):
			q.queue_free()
			return
		if est.boom < 0.0:
			var m := instance_from_id(id) as Node2D
			q.position = m.global_position + Vector2(0, -alto)
			if is_instance_id_valid(mid):
				var dx: float = (instance_from_id(mid) as Node2D).global_position.x - m.global_position.x
				if absf(dx) > 20.0:
					est.lado = move_toward(est.lado, signf(dx), dt * 3.0)
			est.sai = _suave(_seg(t, 0.25, 0.75))
			var quer: Vector2 = q.position + Vector2(0.265 * est.lado * k + 0.012 * sin(t * 2.3), -0.10 * k - 0.012 * sin(t * 3.1 + 1.0)) * Fx.U * est.sai
			est.h = (est.h as Vector2).lerp(quer, 1.0 - exp(-dt * 9.0))      # fica um pouco para trás quando ele anda
			est.h = q.position + (est.h - q.position).limit_length(0.36 * k * Fx.U)
			# geada nas pegadas, mais forte quanto mais vida perdida
			if m.global_position.distance_to(est.pe) > 30.0:
				est.pe = m.global_position
				Gelo.chao(pai, m.global_position, 17.0 + 8.0 * float(e.t) / float(e.dur), 2.4, 0.5)
		else:
			est.boom += dt
			if est.boom > 0.65:
				q.queue_free()
				return
		var bt := clampf(float(e.tick) / 0.5, 0.0, 1.0)
		var qtd := clampf(float(e.t) / float(e.dur), 0.0, 1.0)
		est.bat = exp(-bt * 5.0) * smoothstep(0.0, 0.08, bt) * 1.35 if est.sai > 0.9 and est.boom < 0.0 else 0.0
		var n := 4.0
		if est.boom >= 0.0:
			n = 5.0 + minf(3.0, est.boom * 7.5)
		elif bt < 0.36:
			n = bt / 0.12 * 2.0 if bt < 0.12 else 2.0 + (bt - 0.12) / 0.24 * 2.0
		_p(q, "u_h", _un(est.h - q.position))
		_p(q, "u_tam", 0.27 * k * est.sai * (1.0 + 0.05 * est.bat + 0.14 * qtd) * (1.2 if est.boom >= 0.0 else 1.0 + 0.12 * _seg(float(e.t), float(e.dur) - 0.35, float(e.dur))))
		_p(q, "u_n", n)
		_p(q, "u_sai", est.sai)
		_p(q, "u_bat", est.bat)
		_p(q, "u_bt", bt)
		_p(q, "u_qtd", qtd)
		_p(q, "u_bar", 0.02 + 0.006 * sin(t * 3.7))
		_p(q, "u_liga", _seg(t, 0.2, 0.35) * (1.0 if est.boom < 0.0 else 1.0 - _seg(est.boom, 0.0, 0.1)))
		_p(q, "u_boom", est.boom)
	_tingir(pai, alvo, func(t: float, m: ShaderMaterial) -> bool:
		if int(e.fim) >= 2:
			return false
		var b := maxf(0.0, est.boom) if int(e.fim) == 1 else 0.0
		if int(e.fim) == 1:             # o quadro do coração some antes: conta o tempo daqui
			est["pos"] = float(est.get("pos", t))
			b = t - float(est.pos)
		m.set_shader_parameter("u_veia", (0.18 * est.sai + 0.8 * clampf(float(e.t) / float(e.dur), 0.0, 1.0)) * (1.0 - _seg(b, 3.5, 5.0)))
		m.set_shader_parameter("u_pulso", est.bat)
		m.set_shader_parameter("u_gelo", 0.92 * _seg(b, 0.1, 0.35) * (1.0 - 0.6 * _seg(b, CONGELADO, CONGELADO + 0.3)) * (1.0 - _seg(b, 3.5, 5.0)))
		return b < 5.0)


static func _coracao_em(e: Dictionary, reserva: Vector2) -> Vector2:
	var fid := int(e.get("fx", 0))
	if fid != 0 and is_instance_id_valid(fid):
		var q := instance_from_id(fid) as Node2D
		var h: Vector2 = (q.material as ShaderMaterial).get_shader_parameter("u_h")
		return q.position + Vector2(h.x, -h.y) * Fx.U
	return reserva


## O coração estoura e a vida roubada corre até o mago (chega em CHEGA segundos).
static func dizimo_fim(pai: Node, mago: Node2D, alvo: Node2D, e: Dictionary) -> void:
	var pos := alvo.global_position
	var peito := pos + Vector2(0, -_peito(alvo))
	var h := _coracao_em(e, peito)
	var tam := _escala(alvo)
	var luz := Color(0.8, 0.95, 1.0)
	SpellFx.flash(pai, h, luz, 2.6, 1.8, 0.35)
	SpellArt.shake(pai, 5.0, 0.4)
	Granizo.lascas(pai, h, 1.0, 14)
	Gelo.clima(pai, pos, 150.0, 2.0)
	_correr_vida(pai, mago, h)
	if int(e.fim) == 1:
		_daqui(pai, 0.08, func():
			Gelo.chao(pai, pos, 70.0 * clampf(tam, 0.8, 1.8), 2.8, 0.5, 0.0, 0.3)
			Gelo.estouro(pai, peito, 0.8 * clampf(tam, 0.8, 1.6), false))
		return
	Gelo.chao(pai, pos, 95.0 * clampf(tam, 0.8, 2.0), 3.2, 0.4, 0.0, 0.35)
	var inteiro := _despedacar(pai, alvo)
	_daqui(pai, 0.14, func():
		SpellFx.flash(pai, peito, luz, 2.8 * clampf(tam, 0.8, 1.6), 1.8, 0.35)
		SpellArt.shake(pai, 6.0, 0.4)
		Granizo.lascas(pai, peito, 1.35, 12)
		if not inteiro:                   # criatura desenhada por código: só os estilhaços de gelo
			Granizo.lascas(pai, peito, 1.0, 16)
			Gelo.estouro(pai, peito, 1.0, true))


static func _correr_vida(pai: Node, mago: Node2D, de: Vector2) -> void:
	var id := mago.get_instance_id()
	_daqui(pai, 0.12, func():
		var q := Fx._quadro(pai, de, VIDA, Rect2(0, 0, 1, 1), 1.3, {}, 6)
		_move(q, func(_t: float):
			if is_instance_id_valid(id):
				var ate: Vector2 = (instance_from_id(id) as Node2D).global_position + Vector2(0, -44) - de
				q.area = Rect2(Vector2.ZERO, Vector2.ZERO).expand(ate).grow(75.0)
				q.queue_redraw()
				_p(q, "u_b", _un(ate))))
	_daqui(pai, CHEGA, func():
		if not is_instance_id_valid(id):
			return
		var m := instance_from_id(id) as Node2D
		var q := Fx._quadro(pai, m.global_position + Vector2(0, 1), CURA, Rect2(-110, -150, 220, 210), 1.9, {}, 1)
		q.mover = func(_t: float):
			if is_instance_id_valid(id):
				q.position = (instance_from_id(id) as Node2D).global_position + Vector2(0, 1)
		_tingir(pai, m, func(t: float, mt: ShaderMaterial) -> bool:
			mt.set_shader_parameter("u_vida", _seg(t, 0.0, 0.3) * (1.0 - _seg(t, 1.1, 1.9)))
			mt.set_shader_parameter("u_fase", t * 1.1)
			return t < 1.9))


## Copia os desenhos do monstro (só sprites) para `para`. Devolve quantos.
static func _retratar(de: Node, para: Node2D) -> int:
	var n := 0
	for f in de.get_children():
		if not (f is Node2D) or f is Light2D or not (f as Node2D).visible:
			continue
		var c: Node2D
		if f is AnimatedSprite2D or f is Sprite2D:
			c = f.duplicate(0)
			for g in c.get_children():
				c.remove_child(g)
				g.free()
			c.use_parent_material = false
			c.material = null
			n += 1
		else:
			c = Node2D.new()
			c.transform = f.transform
			c.modulate = f.modulate
		para.add_child(c)
		n += _retratar(f, c)
	return n


## O monstro morto vira gelo e se parte: 24 blocos do próprio corpo. Devolve false se ele não tem sprite.
static func _despedacar(pai: Node, alvo: Node2D) -> bool:
	var vis = alvo.get("visual")
	if not (vis is Node2D):
		return false
	var e := _escala(alvo)
	var lado := 250.0 * e
	var px := clampi(int(lado * 1.6), 256, 768)
	var raiz := Node2D.new()
	raiz.scale = vis.scale * (px / lado)
	raiz.position = Vector2(0.5, 0.78) * px
	if _retratar(vis, raiz) == 0:
		raiz.free()
		return false
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.add_child(raiz)
	var info: Dictionary = alvo.info
	var forma := Vector2(1.7, 0.6) if str(info.get("body", "humano")) in ["quadrupede", "aranha", "cobra", "slime"] else Vector2.ONE
	var centros := PackedVector2Array()
	var voos := []
	for i in 24:
		var c := Vector2((i % 4 - 1.5) * 0.052 + randf_range(-0.02, 0.02), 0.03 + (i / 4) * 0.054 + randf_range(-0.02, 0.02)) * forma
		var vz := 0.22 + 0.55 * randf() + c.y * 0.6
		centros.append(c)
		voos.append([c.x * 5.0 + randf_range(-0.35, 0.35), randf_range(-0.21, 0.21), vz, (vz + sqrt(vz * vz + 6.4 * maxf(c.y - 0.012, 0.0))) / 3.2, randf_range(-4.5, 4.5)])
	var q := Fx._quadro(pai, alvo.global_position, DESPEDACA, Rect2(-0.62 * Fx.U * e, -0.62 * Fx.U * e, 1.24 * Fx.U * e, 0.86 * Fx.U * e), 3.1,
		{"u_e": e, "u_lado": lado / Fx.U, "u_pe": 0.78, "u_centro": centros, "u_raio2": 0.008 * forma.x * forma.x}, 0)
	q.add_child(vp)
	_p(q, "copia", vp.get_texture())
	_move(q, func(t: float):
		if t > 0.1:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var tq := maxf(0.0, t - 0.14)
		var lugares := []
		for i in 24:
			var c: Vector2 = centros[i]
			var v: Array = voos[i]
			var a := minf(tq, v[3])
			var chao := Vector2(c.x + v[0] * a * 0.62, v[1] * a * 0.62)
			lugares.append(Vector4(chao.x, chao.y + c.y + v[2] * a - 1.6 * a * a, v[4] * a, chao.y))
		_p(q, "u_lugar", lugares)
		_p(q, "u_t", tq)
		_p(q, "u_f", 1.0 - smoothstep(2.2, 2.9, tq)))
	return true


# ------------------------------------------------------------ Fenda Dimensional
## O mago mergulha em `a`, corre por baixo da água e salta em `b` (a posição já mudou: aqui só se esconde o corpo).
static func fenda(pai: Node, mago: Node2D, a: Vector2, b: Vector2) -> void:
	var vel := 1.3
	_esconder(pai, mago, 0.38 / vel)
	_funda(pai, a, 0.155, 0.95 / vel, 0.0, func(t: float): return Vector2(0.155 * _suave(t * vel / 0.10), 1.0 - smoothstep(0.45, 0.95, t * vel)))
	var est := Fx._quadro(pai, a, ESTEIRA, Rect2(Vector2.ZERO, Vector2.ZERO).expand(b - a).grow(85.0), 1.5 / vel, {"u_b": _un(b - a)}, -2)
	_move(est, func(t: float):
		var x := t * vel
		_p(est, "u_k", smoothstep(0.05, 0.44, x))
		_p(est, "u_r", smoothstep(0.45, 1.4, x) * 1.05)
		_p(est, "u_f", 1.0 - smoothstep(0.75, 1.5, x)))
	_jorro(pai, a + Vector2(0, -4), 0.115, 0.11, 1.6, 7.0 * vel, 0.9)
	_jorro(pai, a + Vector2(0, 7), 0.125, 0.075, 1.4, 7.0 * vel, 0.95)
	_pinga(pai, a + Vector2(0, -10), 0.75, 10)
	var lado := (b - a).normalized().orthogonal()
	for i in 8:                       # ondinhas que se levantam em fila quando a frente passa
		var x := (i + 0.6) / 8.2
		var onde := a.lerp(b, x) + lado * (4.6 if i % 2 else -4.6)
		_daqui(pai, (0.08 + 0.34 * x) / vel, func(): _jorro(pai, onde + Vector2(0, 2), 0.125, 0.05, 1.8, 11.0 * vel, 0.9))
	_daqui(pai, 0.34 / vel, func():
		_funda(pai, b, 0.165, 1.2 / vel, 0.0, func(t: float): return Vector2(0.165 * _suave(t * vel / 0.12), 1.0 - smoothstep(0.46, 1.16, t * vel)))
		_jorro(pai, b + Vector2(0, -4), 0.13, 0.125, 0.4, 8.5 * vel, 0.9)
		_jorro(pai, b + Vector2(0, 7), 0.135, 0.07, 0.4, 8.2 * vel, 0.95)
		_pinga(pai, b + Vector2(0, -16), 0.9)
		SpellFx.flash(pai, b + Vector2(0, -26), LUZ, 1.8, 1.2, 0.3))
