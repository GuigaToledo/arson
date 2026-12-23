extends RefCounted
## Primordiais de Fogo no visual aprovado (prompts/previa-primordial-fogo-isometrico.html): Marca da Ruína,
## Ruptura Temporal, Ascensão Primordial e Lança Solar. Só desenho: não mexe em dano. Sem class_name: use
## preload. As peças 3D saem de ferramentas/sprites3d/primordial_fogo_pecas.py.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const Floresta := preload("res://scripts/world/floresta_fx.gd")
const OLHO := preload("res://shaders/prim_olho.gdshader")
const CACO := preload("res://shaders/prim_caco.gdshader")
const EXPLODE := preload("res://shaders/prim_explode.gdshader")
const PILAR := preload("res://shaders/prim_pilar.gdshader")
const RAIOS := preload("res://shaders/prim_raios.gdshader")
const ANEL := preload("res://shaders/prim_anel.gdshader")
const QUEIMADO := preload("res://shaders/prim_queimado.gdshader")
const ESCURO := preload("res://shaders/prim_escuro.gdshader")
const BRASAS := preload("res://shaders/prim_brasas.gdshader")
const RELOGIO := preload("res://shaders/prim_relogio.gdshader")
const GOTA := preload("res://shaders/prim_gota.gdshader")
const ESPIRITO := preload("res://shaders/prim_espirito.gdshader")
const SOL := preload("res://shaders/prim_sol.gdshader")
const FEIXE := preload("res://shaders/prim_feixe.gdshader")
const VIDRO := preload("res://shaders/prim_vidro.gdshader")
const CHAMAS := preload("res://shaders/prim_chamas.gdshader")
const FITA := preload("res://shaders/prim_fita.gdshader")
const CORPO := preload("res://shaders/prim_corpo.gdshader")
const LUZ := Color(1.0, 0.7, 0.3)
const VOO := 0.3                  # bola de fogo do espírito, da mão ao alvo
const VARRE := 1.0                # Lança Solar: segundos para o raio cruzar a linha (um pulso de dano)
## linha da folha do espírito e se espelha, por direção do jogo
const DIRECOES := {"S": [0, false], "SE": [1, false], "E": [2, false], "NE": [3, false], "N": [4, false],
	"SW": [1, true], "W": [2, true], "NW": [3, true]}


## Folhas grandes: só entram na memória na primeira vez que a magia é usada.
static func _tex(nome: String) -> Texture2D:
	return load("res://assets/vf/magia/prim_%s.png" % nome)


static func _daqui(pai: Node, s: float, fn: Callable) -> void:
	pai.get_tree().create_timer(s).timeout.connect(func():
		if is_instance_valid(pai):
			fn.call())


static func _un(v: Vector2) -> Vector2:   # pixels (y para baixo) -> unidades do shader (y para cima)
	return Vector2(v.x, -v.y) / Fx.U


static func _p(q: Node2D, nome: String, v) -> void:
	(q.material as ShaderMaterial).set_shader_parameter(nome, v)


static func _tam(m: Node2D) -> float:
	var i = m.get("info")
	return clampf(float(i.get("scale", 1.0)), 0.7, 2.2) if i is Dictionary else 1.0


## `raio` em unidades do shader (1 = 330 px).
static func explode(pai: Node, pos: Vector2, raio: float, dur: float, z := 5) -> void:
	var r := raio * Fx.U * 1.95
	Fx._quadro(pai, pos, EXPLODE, Fx._quad(r, r), dur, {"u_raio": raio, "u_dur": dur, "u_sem": randf() * 40.0}, z)


static func pilar(pai: Node, pos: Vector2, larg: float, alt: float, dur: float, z := 0) -> void:
	var l := larg * Fx.U
	var a := alt * Fx.U
	Fx._quadro(pai, pos, PILAR, Rect2(-l * 2.6, -a * 1.35, l * 5.2, a * 1.35 + l * 1.3), dur,
		{"u_larg": larg, "u_alt": alt, "u_dur": dur, "u_sem": randf() * 20.0}, z)


static func anel(pai: Node, pos: Vector2, raio: float, larg: float, dur: float, ar := false) -> void:
	var r := (raio + larg) * Fx.U
	Fx._quadro(pai, pos, ANEL, Fx._quad(r, r if ar else r * 0.5), dur, {"u_raio": raio, "u_larg": larg, "u_dur": dur, "u_ar": ar}, 5 if ar else -2)


static func queimado(pai: Node, pos: Vector2, raio: float, dur: float) -> void:
	var r := raio * Fx.U * 1.6
	Fx._quadro(pai, pos, QUEIMADO, Fx._quad(r, r * 0.55), dur, {"u_raio": raio, "u_dur": dur}, -2)


## Respingos de lava em arco.
static func pingos(pai: Node, pos: Vector2, forca: float) -> void:
	SpellFx.burst(pai, pos, int(14 * forca) + 6, 190.0 * forca, 0.7, 0.07, Color(1, 0.92, 0.5), Color(1, 0.25, 0.02), -60.0)


## Tinge o corpo do monstro com o shader CORPO enquanto `fn(t, material)` devolver true.
static func _tingir(pai: Node, alvo: Node2D, fn: Callable) -> void:
	var vis = alvo.get("visual")
	if not (vis is Node2D):
		return
	var id := alvo.get_instance_id()
	var m := ShaderMaterial.new()
	m.shader = CORPO
	m.set_shader_parameter("u_e", _tam(alvo))
	Floresta._vestir_pedra(vis, m)
	var q := Fx._quadro(pai, alvo.global_position, ESCURO, Rect2(0, 0, 1, 1), 0.0, {"u_f": 0.0}, -3)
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


# ------------------------------------------------------------ Marca da Ruína
## O olho acompanha o meta "ruina" do monstro: {t (falta), acc, n (golpes), hit (ms do último)}.
static func ruina(pai: Node, alvo: Node2D) -> void:
	if alvo.has_meta("olho_ruina") and is_instance_id_valid(alvo.get_meta("olho_ruina")):
		return   # remarcado: o mesmo olho continua
	var id := alvo.get_instance_id()
	var e := _tam(alvo)
	var alto := 0.30 + 0.32 * e
	var tam := 0.315 * clampf(0.75 + 0.25 * e, 0.9, 1.3)
	var est := {"abre": 0.0, "pulso": 0.0, "resta": 8.0, "parado": 0.0, "incha": 0.0, "nh": 0.0}
	var vivo := func() -> bool:
		return is_instance_id_valid(id) and (instance_from_id(id) as Node2D).has_meta("ruina")
	var folga := tam * Fx.U
	var q := Fx._quadro(pai, alvo.global_position + Vector2(0, -1), OLHO, Rect2(-folga * 2.5, -alto * Fx.U - folga * 2.5, folga * 5.0, folga * 5.0), 0.0,
		{"tex_olho": _tex("olho"), "u_tam": tam, "u_alfa": 0.0}, 0)
	alvo.set_meta("olho_ruina", q.get_instance_id())
	var selo := Fx._quadro(pai, alvo.global_position, Fx.SELO, Rect2(-178, -140, 356, 242), 0.0,
		{"selo": Fx.TEX_SELO, "halo": Fx.TEX_HALO, "plano": Vector4(1, 0, 0, 2), "raio": 0.384, "colunas": true, "forca": 0.0}, -3)
	var noite := Fx._quadro(pai, alvo.global_position, ESCURO, Fx._quad(620, 420), 0.0, {"u_f": 0.0}, -1)
	var simbolo := Fx._simbolo(pai, alvo.global_position + Vector2(0, -56 * e), 0.0)
	simbolo.mover = func(_t: float):
		if vivo.call():
			simbolo.global_position = (instance_from_id(id) as Node2D).global_position + Vector2(0, -56 * e)
	var juntos := [selo.get_instance_id(), noite.get_instance_id(), simbolo.get_instance_id()]   # o símbolo some antes
	q.tree_exiting.connect(func():
		for n: int in juntos:
			if is_instance_id_valid(n):
				(instance_from_id(n) as Node).queue_free())
	q.mover = func(t: float):
		if not vivo.call():
			q.queue_free()
			return
		var m := instance_from_id(id) as Node2D
		var d: Dictionary = m.get_meta("ruina")
		var dt := m.get_process_delta_time()
		var falta := float(d.t)
		est.parado = est.parado + dt if is_equal_approx(falta, est.resta) else 0.0
		est.resta = falta
		if est.parado > 1.5:         # quem marcou saiu do mapa: a marca não anda mais
			m.remove_meta("ruina")
			q.queue_free()
			return
		est.nh = lerpf(est.nh, float(mini(int(d.get("n", 0)), 6)), minf(1.0, dt * 9.0))
		est.pulso = 1.0 - clampf((Time.get_ticks_msec() - int(d.get("hit", -9999))) / 400.0, 0.0, 1.0)
		est.incha = pow(clampf((0.9 - falta) / 0.9, 0.0, 1.0), 2.0)
		var cala := clampf((0.8 - falta) / 0.18, 0.0, 1.0)
		var vem := 1.0 - pow(1.0 - clampf(t / 0.55, 0.0, 1.0), 3.0)
		var nk: float = est.nh / 6.0
		var bal := 0.008 * sin(t * 1.7)
		q.global_position = m.global_position + Vector2(0, -1)
		selo.global_position = m.global_position
		noite.global_position = m.global_position + Vector2(0, -60)
		_p(q, "u_c", Vector2(-0.01 + sin(t * 83.0) * 0.009 * est.incha, alto - 0.2 * (1.0 - vem) + bal + sin(t * 61.0) * 0.009 * est.incha))
		_p(q, "u_tam", tam * (0.75 + 0.25 * vem) * (1.0 + 0.05 * est.pulso + 0.20 * est.incha))
		_p(q, "u_abre", minf(1.0, 0.28 * clampf((t - 0.45) / 0.4, 0.0, 1.0) + est.nh * 0.122))
		_p(q, "u_fenda", lerpf(0.10, 0.045, nk) - 0.02 * est.pulso - 0.035 * est.incha)
		_p(q, "u_ira", 0.15 * nk + 0.8 * est.pulso + 2.4 * est.incha)
		_p(q, "u_resta", clampf(falta / 8.0, 0.0, 1.0))
		_p(q, "u_alfa", clampf(t / 0.3, 0.0, 1.0))
		_p(selo, "forca", clampf(t / 0.25, 0.0, 1.0) * (1.0 - cala))
		_p(noite, "u_f", 0.8 * cala)
	_tingir(pai, alvo, func(t: float, mt: ShaderMaterial) -> bool:
		if not vivo.call():
			return false
		mt.set_shader_parameter("u_racha", (est.nh + 0.6 * clampf(t - 0.4, 0.0, 1.0)) / 6.0)
		mt.set_shader_parameter("u_calor", 0.25 * est.pulso + 1.1 * est.incha)
		return true)


## O olho estoura e a explosão desce sobre o monstro (junto com o dano).
static func ruina_bum(pai: Node, pos: Vector2, e: float, raio_tiles: float) -> void:
	var ce := pos + Vector2(-3, -(0.30 + 0.32 * e) * Fx.U)
	var R := raio_tiles * Fx.TILE_RX / Fx.U
	var peito := pos + Vector2(0, -60 * e)
	SpellFx.flash(pai, ce, Color(1, 0.8, 0.45), 4.0, 2.6, 0.45)
	Fx._quadro(pai, ce, RAIOS, Fx._quad(460, 460), 0.5, {"u_f": 2.2, "u_comp": 0.56, "u_clarao": 1.3}, 6).usa_forca = false
	explode(pai, ce, 0.62, 1.35, 5)
	anel(pai, ce, 1.15, 0.05, 0.45, true)
	queimado(pai, pos, 0.44, 3.2)
	pingos(pai, ce, 2.0)
	var olho := _tex("olho")
	for i in 16:
		var an := i * TAU / 16.0 + randf() * 0.15
		var v := randf_range(2.2, 4.6)
		var h := Vector2(cos(an) * 1.05, sin(an) * 0.64 + 0.05)
		var c := Fx._quadro(pai, ce, CACO, Fx._quad(46, 46), 1.9, {"tex_olho": olho, "u_h": h, "u_giro": randf_range(-6.5, 6.5), "u_sem": float(i)}, 6)
		c.mover = func(t: float):
			var o := h + Vector2(cos(an) * 1.15, sin(an)) * v * (1.0 - exp(-t * 1.7)) / 1.7 + Vector2(0.0, 1.1 * t - 2.6 * t * t)
			c.position = ce + Vector2(o.x, -o.y) * 0.36 * Fx.U
		c.mover.call(0.0)
	_daqui(pai, 0.1, func():
		explode(pai, ce + Vector2(-72, 33), 0.30, 0.9, 6)
		explode(pai, ce + Vector2(79, -20), 0.32, 0.9, 6)
		explode(pai, peito, 0.26, 0.9, 6)
		pilar(pai, pos, 0.12, 0.70, 0.95, 5)
		anel(pai, pos, R * 1.15, 0.06, 0.6)
		anel(pai, pos, R * 0.75, 0.03, 0.7)
		pingos(pai, peito, 1.4)
		for i in 5:
			var an := i * 1.257 + 0.4
			_daqui(pai, 0.05 * i, func(): explode(pai, pos + Vector2(cos(an), sin(an) * 0.5) * 112.0 * clampf(R, 0.7, 1.2) + Vector2(0, -16), 0.17, 0.9, 5)))


# ------------------------------------------------------------ Ruptura Temporal
## Tempo dentro da área: dispara, quase para e volta a correr no fim.
static func _ritmo(t: float, dur: float) -> float:
	var a := 1.6
	var b := 2.3
	var s := minf(t, a)
	if t > a:
		var x := clampf((t - a) / (b - a), 0.0, 1.0)
		s += (b - a) * (x - 0.47 * x * x) + 0.06 * clampf(t - b, 0.0, dur - b)
	return s + maxf(0.0, t - dur) * 0.8


static func ruptura(pai: Node, centro: Vector2, raio_tiles: float, dur: float) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var k := rx / Fx.U / 1.14
	var fim := dur + 0.8
	Fx.selo_chao(pai, centro, rx * 0.8, 1.2, false)
	var q := Fx._quadro(pai, centro, RELOGIO, Fx._quad(rx * 1.6, rx * 0.86), fim, {"tex_relogio": _tex("relogio"), "tex_rodas": _tex("rodas"), "u_k": k, "u_fim": dur}, -3)
	q.mover = func(t: float): _p(q, "u_te", _ritmo(t, dur))
	Fx._quadro(pai, centro + Vector2(0, -50), BRASAS, Fx._quad(rx * 1.05, rx * 0.75), dur, {"u_dur": dur, "u_vel": 0.04}, 5)
	for i in 16:
		var an := randf() * TAU
		var onde := centro + Vector2(cos(an), sin(an) * 0.5) * rx * sqrt(randf()) * 0.95
		var vy := randf_range(0.75, 1.2)
		var t0 := randf_range(1.05, 1.5)
		var r := randf_range(0.013, 0.026)
		_daqui(pai, t0, func():
			var g := Fx._quadro(pai, onde, GOTA, Rect2(-r * 5.0 * Fx.U, -0.42 * Fx.U, r * 10.0 * Fx.U, 0.42 * Fx.U + r * 3.0 * Fx.U), fim - t0, {"u_raio": r, "u_sem": float(i) * 3.0}, 0)
			var i0 := _ritmo(t0, dur)
			g.mover = func(t: float):
				var x := _ritmo(t + t0, dur) - i0
				var alt := vy * x - 0.95 * x * x
				if alt < 0.0 and x > 0.1:
					g.queue_free()
					return
				_p(g, "u_alt", maxf(0.0, alt))
				_p(g, "u_f", clampf((fim - t0 - t) / 0.4, 0.0, 1.0)))
	_daqui(pai, 1.75, func():       # o tique: o tempo trava
		anel(pai, centro, rx / Fx.U * 1.4, 0.05, 0.8)
		SpellFx.flash(pai, centro + Vector2(0, -30), LUZ, 2.8, 2.6, 0.4))


## Brasa subindo pelos pés de quem está preso na área. `dentro` devolve se ainda está.
static func aquecer(pai: Node, alvo: Node2D, dentro: Callable) -> void:
	var f := [0.0]
	_tingir(pai, alvo, func(t: float, m: ShaderMaterial) -> bool:
		f[0] = move_toward(f[0], 1.0 if dentro.call() else 0.0, 0.03)
		m.set_shader_parameter("u_pe", f[0])
		return t < 0.2 or f[0] > 0.0)


## Cada passo dentro da área solta uma labareda, maior que a anterior.
static func passo(pai: Node, pos: Vector2, n: int) -> void:
	var e := 0.55 + 0.28 * minf(float(n - 1), 4.0)
	pilar(pai, pos + Vector2(0, 1), 0.045 * e + 0.012, 0.34 * e, 0.75)
	anel(pai, pos, 0.20 * e, 0.02, 0.5)
	pingos(pai, pos + Vector2(0, -8), 0.5 * e)
	SpellFx.flash(pai, pos + Vector2(0, -20), Color(1, 0.5, 0.15), 1.4 * e, 0.8, 0.35)


# ------------------------------------------------------------ Ascensão Primordial
## O espírito de fogo sobe atrás da invocação e repete os golpes dela até `sm.asc` acabar.
static func ascensao(pai: Node, sm: Node2D) -> void:
	if sm.has_meta("espirito_fogo") and is_instance_id_valid(sm.get_meta("espirito_fogo")):
		return
	var id := sm.get_instance_id()
	var pos := sm.global_position
	Fx.selo_chao(pai, pos, 165.0, 2.2, false)
	for i in 7:                       # chamas chamadas do chão para a invocação
		var an := i * 0.898 + 0.3
		var b := Node2D.new()
		b.z_index = 1
		b.position = pos + Vector2(cos(an), sin(an) * 0.5) * 205.0
		pai.add_child(b)
		Fx.esfera(b, 11.0, (pos - b.position).normalized())
		var tw := b.create_tween()
		tw.tween_interval(0.03 * i)
		tw.tween_property(b, "position", pos + Vector2(0, -12), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(b.queue_free)
	var w := 0.98
	var area := Rect2(-w * 0.66 * Fx.U, -(0.57 + w * 0.92) * Fx.U, w * 1.32 * Fx.U, w * 1.75 * Fx.U)
	var q := Fx._quadro(pai, pos + Vector2(0, -1), ESPIRITO, area, 0.0, {"tex_espirito": _tex("espirito"), "u_nasce": 0.0}, 0)
	sm.set_meta("espirito_fogo", q.get_instance_id())
	_daqui(pai, 0.4, func():
		if is_instance_id_valid(id):
			pilar(pai, (instance_from_id(id) as Node2D).global_position + Vector2(0, -2), 0.18, 1.15, 1.3))
	_daqui(pai, 1.5, func():
		if is_instance_id_valid(id):
			var p := (instance_from_id(id) as Node2D).global_position
			anel(pai, p, 1.3, 0.05, 0.8)
			anel(pai, p, 0.9, 0.025, 0.9)
			SpellFx.flash(pai, p + Vector2(0, -210), LUZ, 3.2, 2.2, 0.45)
			SpellArt.shake(pai, 5.0, 0.4))
	var est := {"some": 0.0, "anim": "", "ini": 0.0, "ira": 0.0}
	q.mover = func(t: float):
		var vivo := is_instance_id_valid(id)
		var s: Node2D = instance_from_id(id) if vivo else null
		var dt := q.get_process_delta_time()
		if not vivo or not bool(s.get("asc")) or bool(s.get("dead")):
			est.some += dt
			_p(q, "u_some", clampf(est.some, 0.001, 1.0))
			if est.some >= 1.0:
				q.queue_free()
			if not vivo:
				return
		# quadro do golpe: segue o golpe marcial, a animação simples ou o arremesso
		var k := -1.0
		var g = s.get("golpe")
		if g is Dictionary and not g.is_empty():
			k = float(g.t) / maxf(0.1, float(g.g.dur))
		elif str(s.get("anim")) in ["punch", "kick", "cast"]:
			if est.anim != str(s.get("anim")):
				est.ini = t
			k = (t - est.ini) / 0.5
		est.anim = str(s.get("anim"))
		var tiro := (Time.get_ticks_msec() - int(s.get_meta("espirito_tiro", -9999))) / 450.0
		if tiro < 1.0:
			k = 0.3 + tiro * 0.7
			est.ira = 0.8
		est.ira = maxf(0.0, est.ira - dt * 2.0)
		_p(q, "u_quadro", float(int(t * 7.0) % 6) if k < 0.0 or k >= 1.0 else 6.0 + floorf(k * 7.0))
		var olha := str(s.get_meta("espirito_mira")) if tiro < 1.0 and s.has_meta("espirito_mira") else str(s.get("facing"))
		var l: Array = DIRECOES.get(olha, DIRECOES.S)
		_p(q, "u_linha", float(l[0]))
		_p(q, "u_espelho", l[1])
		var nasce := clampf((t - 0.5) / 1.0, 0.0, 1.0)
		var frente := Iso.dir_vector(olha) if k >= 0.0 and k < 1.0 else Vector2.ZERO
		var inv := _un(frente) * 30.0 * sin(PI * clampf(k, 0.0, 1.0))
		_p(q, "u_nasce", nasce)
		_p(q, "u_ira", est.ira + maxf(0.0, 1.0 - absf(t - 1.5) * 1.5))
		_p(q, "u_c", Vector2(0.0, 0.50 + 0.07 * nasce + 0.01 * sin(t * 1.9)) + inv)
		_p(q, "u_w", w * (0.62 + 0.38 * nasce))
		q.global_position = s.global_position + Vector2(0, -1)


static func _mao(sm: Node2D, alvo: Vector2) -> Vector2:
	var d := (alvo - sm.global_position).normalized()
	return sm.global_position + Vector2(d.x * 80.0, -190.0 + d.y * 22.0)


static func _rastro(pai: Node, de: Vector2, ate: Vector2, voo: float, raio: float, arco: float) -> void:
	var fim := ate - de
	var area := Rect2(Vector2.ZERO, Vector2.ZERO).expand(fim).grow(raio * Fx.U * 3.0)
	area = area.grow_side(SIDE_TOP, arco * Fx.U)
	Fx._quadro(pai, de, FITA, area, voo + 0.08, {"u_b": _un(fim), "u_voo": voo, "u_raio": raio, "u_arco": arco}, 6)


## Punho de fogo do espírito acompanhando o golpe da invocação.
static func punho(pai: Node, sm: Node2D, alvo: Vector2) -> void:
	var agora := Time.get_ticks_msec()
	if agora - int(sm.get_meta("espirito_punho", -9999)) < 160:
		return
	sm.set_meta("espirito_punho", agora)
	var peito := alvo + Vector2(0, -58)
	_rastro(pai, _mao(sm, alvo), peito, 0.1, 0.09, 0.0)
	_daqui(pai, 0.09, func():
		explode(pai, peito, 0.22, 0.7)
		anel(pai, alvo, 0.5, 0.03, 0.45)
		pingos(pai, peito, 0.8))


## O espírito arremessa uma bola de fogo; `ao_bater` roda quando ela chega.
static func arremesso(pai: Node, sm: Node2D, alvo: Node2D, ao_bater: Callable) -> void:
	var id := alvo.get_instance_id()
	var ate := alvo.global_position
	sm.set_meta("espirito_tiro", Time.get_ticks_msec())
	sm.set_meta("espirito_mira", Iso.dir_from_vector(ate - sm.global_position))
	_rastro(pai, _mao(sm, ate), ate + Vector2(0, -50), VOO, 0.075, 0.10)
	_daqui(pai, VOO, func():
		var p := (instance_from_id(id) as Node2D).global_position if is_instance_id_valid(id) else ate
		explode(pai, p + Vector2(0, -50), 0.28, 0.9)
		anel(pai, p, 0.65, 0.04, 0.5)
		pingos(pai, p + Vector2(0, -50), 1.1)
		SpellFx.flash(pai, p + Vector2(0, -50), LUZ, 2.4, 1.3, 0.3)
		ao_bater.call())


# ------------------------------------------------------------ Lança Solar
## O sol nasce atrás do mago e o raio corre pela linha até `fim`, indo e voltando uma vez por pulso de dano.
static func lanca(pai: Node, mago: Node2D, fim: Vector2, dur: float) -> void:
	var id := mago.get_instance_id()
	var est := {"de": mago.global_position, "ponta": mago.global_position, "estouro": 0.0, "foi": 0.2}
	var total := dur + 0.8
	var forca := func(t: float) -> float: return clampf((t - 0.25) / 0.17, 0.0, 1.0) * clampf((dur + 0.15 - t) / 0.2, 0.0, 1.0)
	var luz := func(t: float) -> float: return (1.0 - pow(1.0 - clampf(t / 0.4, 0.0, 1.0), 3.0)) * clampf((total - t) / 0.7, 0.0, 1.0)
	# contas de um quadro: sol, foco (na frente do sol) e ponta do raio, em unidades a partir dos pés do mago
	var geo := func(t: float) -> Dictionary:
		var c := Vector2(-0.07, 0.16 + 0.5 * luz.call(minf(t, dur)))
		var b := _un(est.ponta - est.de) + Vector2(0.0, 0.02)
		var e := (b - c).normalized() if b.distance_to(c) > 0.01 else Vector2.RIGHT
		return {"c": c, "b": b, "e": e, "f": c + e * 0.09, "plano": Vector4(e.x / 0.74, -e.y, e.y / 0.74, e.x)}
	var sol := Fx._quadro(pai, est.de + Vector2(0, -1), SOL, Rect2(-380, -575, 760, 720), total, {"u_disco": 0.38}, 0)
	var fachos := Fx._quadro(pai, est.de, RAIOS, Fx._quad(420, 420), total, {"u_comp": 0.5, "u_sem": 8.0, "u_f": 0.0}, 1)
	var selos := []
	for r: float in [0.384, 0.2]:
		selos.append(Fx._quadro(pai, est.de, Fx.SELO, Fx._quad(r * 1.4 * Fx.U, r * 1.4 * Fx.U), total, {"selo": Fx.TEX_SELO, "halo": Fx.TEX_HALO, "raio": r, "forca": 0.0}, 6))
	var raio := Fx._quadro(pai, est.de, FEIXE, Rect2(0, 0, 1, 1), total, {"u_f": 0.0}, 7)
	var chao := Fx._quadro(pai, est.de, VIDRO, Rect2(0, 0, 1, 1), total, {"u_raio": 0.25, "u_f": 0.0}, -3)
	sol.mover = func(t: float):
		if is_instance_id_valid(id):
			est.de = (instance_from_id(id) as Node2D).global_position
		var x := pingpong(maxf(0.0, t - 0.25) / VARRE, 1.0)
		est.ponta = (est.de as Vector2).lerp(fim, 0.18 + 0.82 * x)
		var g: Dictionary = geo.call(t)
		var f: float = forca.call(t)
		var l: float = luz.call(t)
		var vi := clampf(t / 0.25, 0.0, 1.0) * clampf((dur + 0.5 - t) / 0.4, 0.0, 1.0)
		sol.global_position = est.de + Vector2(0, -1)
		for par in [["u_c", g.c], ["u_raio", 0.235 * (0.35 + 0.65 * l) * (1.0 + 0.05 * f * sin(t * 40.0))], ["u_f", l], ["u_foco", g.f], ["u_plano", g.plano], ["u_vidro", vi]]:
			_p(sol, par[0], par[1])
		fachos.global_position = est.de + Vector2(g.c.x, -g.c.y) * Fx.U
		_p(fachos, "u_f", l * (0.35 + 0.3 * f))
		for i in 2:
			var c: Vector2 = g.f + g.e * 0.07 * i
			selos[i].global_position = est.de + Vector2(c.x, -c.y) * Fx.U
			_p(selos[i], "plano", g.plano)
			_p(selos[i], "forca", vi)
		var a: Vector2 = g.f + g.e * 0.04
		raio.global_position = est.de
		raio.area = Rect2(Vector2(a.x, -a.y) * Fx.U, Vector2.ZERO).expand(Vector2(g.b.x, -g.b.y) * Fx.U).grow(135.0)
		raio.queue_redraw()
		_p(raio, "u_a", a)
		_p(raio, "u_b", g.b)
		_p(raio, "u_f", f)
		if f > 0.0:                          # o chão só derrete por onde o raio já passou
			est.foi = maxf(est.foi, 0.18 + 0.82 * x)
		var ate: Vector2 = (fim - est.de) * est.foi
		chao.global_position = est.de
		chao.area = Rect2((fim - est.de) * 0.12, Vector2.ZERO).expand(ate).grow(120.0)
		chao.queue_redraw()
		_p(chao, "u_a", _un((fim - est.de) * 0.12))
		_p(chao, "u_b", _un(ate))
		_p(chao, "u_mundo", _un(est.de))
		_p(chao, "u_f", clampf((t - 0.3) / 0.2, 0.0, 1.0) * clampf((total - t) / 0.7, 0.0, 1.0))
		_p(chao, "u_quente", 0.55 + 0.25 * sin(t * PI / VARRE))
		if f > 0.5 and t >= est.estouro:      # estouros em sequência na ponta e fogo por onde passou
			est.estouro = t + 0.16
			explode(pai, est.ponta + Vector2(randf_range(-20, 20), randf_range(-26, -8)), 0.19, 0.5, 6)
			_chama(pai, est.ponta + Vector2(randf_range(-30, 30), randf_range(-14, 14)), 0.16, 1.3)
	sol.mover.call(0.0)
	_daqui(pai, 0.3, func():
		anel(pai, est.de, 1.4, 0.05, 0.6)
		SpellFx.flash(pai, (est.de as Vector2) + Vector2(0, -210), LUZ, 3.2, 3.0, dur))


static func _chama(pai: Node, pos: Vector2, meia: float, dur: float, alto := 1.0) -> void:
	var m := meia * Fx.U
	Fx._quadro(pai, pos, CHAMAS, Rect2(-m * 1.05, -92.0 * alto, m * 2.1, 92.0 * alto + 22.0), dur, {"u_meia": meia, "u_dur": dur, "u_sem": randf() * 30.0, "u_alto": alto}, 0)


## Fim da Lança: o ponto de impacto vira vidro e queima por `dur` segundos.
static func brasa_solar(pai: Node, centro: Vector2, raio_tiles: float, dur: float) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	explode(pai, centro + Vector2(0, -30), 0.42, 1.1)
	anel(pai, centro, rx / Fx.U * 1.3, 0.05, 0.6)
	var q := Fx._quadro(pai, centro, VIDRO, Fx._quad(rx * 1.4, rx * 0.72), dur + 0.6, {"u_raio": rx / Fx.U, "u_mundo": _un(centro)}, -3)
	q.mover = func(t: float):
		_p(q, "u_quente", exp(-t * 0.62))
		_p(q, "u_f", clampf(t / 0.15, 0.0, 1.0) * clampf((dur + 0.6 - t) / 0.8, 0.0, 1.0))
	for i in 6:
		var y := lerpf(-0.82, 0.9, i / 5.0)
		_chama(pai, centro + Vector2(0, y * rx * 0.5), rx / Fx.U * sqrt(1.0 - y * y), dur + 0.3, 1.1)
	Fx._quadro(pai, centro + Vector2(0, -60), BRASAS, Fx._quad(rx, rx * 0.8), dur, {"u_dur": dur, "u_vel": 0.22}, 5)
