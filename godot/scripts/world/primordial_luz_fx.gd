extends RefCounted
## Primordiais de Luz no visual aprovado (prompts/previa-primordial-luz-isometrico.html): cristais 3D e
## lanças de prisma (Refração Infinita), Eclipse (Domínio da Morte), Mundo Parado (Silêncio Absoluto) e
## Fênix da Aurora (Renascimento). Só desenho: o dano vem pelas chamadas que recebe. Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const FogoFx := preload("res://scripts/world/primordial_fogo_fx.gd")
const Floresta := preload("res://scripts/world/floresta_fx.gd")
const GEMA := preload("res://shaders/primluz_gema.gdshader")
const FITA := preload("res://shaders/primluz_fita.gdshader")
const FEIXE := preload("res://shaders/primluz_feixe.gdshader")
const PARTE := preload("res://shaders/primluz_parte.gdshader")
const CAUSTICA := preload("res://shaders/primluz_caustica.gdshader")
const ECLIPSE := preload("res://shaders/primluz_eclipse.gdshader")
const NOITE := preload("res://shaders/primluz_noite.gdshader")
const CORTINA := preload("res://shaders/primluz_cortina.gdshader")
const AGARRA := preload("res://shaders/primluz_agarra.gdshader")
const CORPO := preload("res://shaders/primluz_corpo.gdshader")
const MOTE := preload("res://shaders/primluz_mote.gdshader")
const FOLHA := preload("res://shaders/primluz_folha.gdshader")
const MUNDO := preload("res://shaders/primluz_mundo.gdshader")
const BOLA := preload("res://shaders/primluz_bola.gdshader")
const FENIX := preload("res://shaders/primluz_fenix.gdshader")
const CHAMA := preload("res://shaders/primluz_chama.gdshader")
const BRASA := preload("res://shaders/primluz_brasa.gdshader")
const UC := 267.0            # pixels por unidade do que está preso ao corpo
const OURO := Color(1.0, 0.74, 0.26)
const TURQ := Color(0.16, 0.95, 0.86)
const VIO := Color(0.52, 0.24, 1.0)
const PASSO := 0.032         # Refração: tempo da luz de um cristal ao outro
const VOO := 0.42            # voo do projétil
const ESPERA := 0.10
const COBRE := 0.65          # Domínio: a lua termina de cobrir o sol
const ONDA := 0.70           # e a onda de sombra sai
const CORRE := 0.90          # tempo até a borda
const CALA := 0.45           # Silêncio: tempo até a borda
const DESF := 1.5            # Renascimento: a fênix se desfaz
const TOQUE := 2.05          # e a primeira pena toca

static var _mats := {}


static func _tex(nome: String) -> Texture2D:
	return load("res://assets/vf/magia/primluz_%s.webp" % nome)


static func _daqui(pai: Node, s: float, fn: Callable) -> void:
	FogoFx._daqui(pai, s, fn)


static func _p(q: Node2D, nome: String, v) -> void:
	(q.material as ShaderMaterial).set_shader_parameter(nome, v)


static func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


static func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static func _move(q: Node2D, fn: Callable) -> void:
	q.mover = fn
	fn.call(0.0)


## Material repartido por todas as peças do mesmo tipo (muitas peças, um só envio à placa de vídeo).
static func _mat(sh: Shader, chave: String, params := {}) -> ShaderMaterial:
	if not _mats.has(chave):
		var m := ShaderMaterial.new()
		m.shader = sh
		for k in params:
			m.set_shader_parameter(k, params[k])
		_mats[chave] = m
	return _mats[chave]


## Altura de quem está voando.
static func _alto(quem: Node2D) -> float:
	return quem.visual.position.y if quem.get("voando") == true and quem.get("visual") is Node2D else 0.0


## Peças pequenas. fn(t) devolve [posição, meio lado em px, cor, giro, achatamento, número, intensidade 0..9]
## ou null para acabar.
class Pontos:
	extends Node2D
	var fn: Callable
	var dur := 1.0
	var t := 0.0
	var segue: Node2D
	var tem_dono := false
	var desl := Vector2.ZERO
	var _lista: Array = []

	func _ready() -> void:
		_passo()

	func _process(delta: float) -> void:
		t += delta
		if dur > 0.0 and t >= dur:
			queue_free()
			return
		_passo()

	func _passo() -> void:
		if tem_dono:
			if not is_instance_valid(segue):
				queue_free()
				return
			global_position = segue.global_position + desl
		var r = fn.call(t)
		if r == null:
			queue_free()
			return
		_lista = r
		queue_redraw()

	func _draw() -> void:
		for e in _lista:
			var c: Color = e[2]
			if c.a <= 0.004:
				continue
			var x := Vector2.from_angle(e[3]) * float(e[1])
			var y := x.orthogonal() * -float(e[4])
			var o: Vector2 = e[0]
			var id := Vector2(float(e[5]) * 10.0, float(e[6]) * 10.0)
			draw_primitive(PackedVector2Array([o - x - y, o + x - y, o + x + y, o - x + y]), PackedColorArray([c, c, c, c]),
				PackedVector2Array([id + Vector2(-1, -1), id + Vector2(1, -1), id + Vector2(1, 1), id + Vector2(-1, 1)]))


## Fitas de luz. fn(t) devolve [pontos, larguras, cor] ou null para acabar.
class Fitas:
	extends Node2D
	var fn: Callable
	var t := 0.0
	var _lista: Array = []

	func _process(delta: float) -> void:
		t += delta
		var r = fn.call(t)
		if r == null:
			queue_free()
			return
		_lista = r
		queue_redraw()

	func _draw() -> void:
		for e in _lista:
			var pts: PackedVector2Array = e[0]
			var n := pts.size()
			var c: Color = e[2]
			if n < 2 or c.a <= 0.01 or pts[0].distance_squared_to(pts[n - 1]) < 1.0:
				continue
			var a := PackedVector2Array()
			var b := PackedVector2Array()
			for i in n:
				var d := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized().orthogonal() * float(e[1][i])
				a.append(pts[i] + d)
				b.append(pts[i] - d)
			for i in n - 1:
				var x0 := float(i) / (n - 1)
				var x1 := float(i + 1) / (n - 1)
				draw_primitive(PackedVector2Array([a[i], a[i + 1], b[i + 1], b[i]]), PackedColorArray([c, c, c, c]),
					PackedVector2Array([Vector2(x0, -1), Vector2(x1, -1), Vector2(x1, 1), Vector2(x0, 1)]))


## Penas pintadas. fn(t) devolve [posição, tamanho, giro, virada, alfa].
class Penas:
	extends Node2D
	var folha: Texture2D
	var fn: Callable
	var dur := 1.0
	var t := 0.0
	var segue: Node2D
	var tem_dono := false
	var desl := Vector2.ZERO

	func _process(delta: float) -> void:
		t += delta
		if t >= dur or (tem_dono and not is_instance_valid(segue)):
			queue_free()
			return
		if tem_dono:
			global_position = segue.global_position + desl
		queue_redraw()

	func _draw() -> void:
		for e in fn.call(t):
			if float(e[4]) <= 0.01:
				continue
			var l: float = e[1]
			var b := 1.0 + 0.18 * sin(float(e[3]) + 1.0)
			draw_set_transform(e[0], e[2], Vector2(1.0, 0.35 + 0.65 * absf(cos(e[3]))))
			draw_texture_rect(folha, Rect2(-l * 0.5, -l * 0.21, l, l * 0.42), false, Color(b, b, b, clampf(float(e[4]), 0.0, 1.0)))


static func _pontos(pai: Node, pos: Vector2, dur: float, z: int, mat: ShaderMaterial, fn: Callable, dono: Node2D = null, desl := Vector2.ZERO) -> Node2D:
	var n := Pontos.new()
	n.fn = fn
	n.dur = dur
	n.material = mat
	n.z_index = z
	n.position = pos
	n.segue = dono
	n.tem_dono = dono != null
	n.desl = desl
	pai.add_child(n)
	return n


static func _motes(pai: Node, pos: Vector2, dur: float, z: int, fn: Callable, dono: Node2D = null) -> Node2D:
	return _pontos(pai, pos, dur, z, _mat(MOTE, "mote"), fn, dono)


static func _penas(pai: Node, pos: Vector2, dur: float, z: int, fn: Callable, dono: Node2D = null, desl := Vector2.ZERO) -> Node2D:
	var n := Penas.new()
	n.folha = _tex("pena")
	n.fn = fn
	n.dur = dur
	n.z_index = z
	n.position = pos
	n.segue = dono
	n.tem_dono = dono != null
	n.desl = desl
	pai.add_child(n)
	return n


## Troca o desenho do corpo pelo shader CORPO enquanto fn(t, material) devolver true.
static func _corpo(pai: Node, alvo: Node2D, fn: Callable) -> void:
	var vis = alvo.get("visual")
	if not (vis is Node2D) or vis.material != null or vis.has_meta("estatua"):
		return
	var id := alvo.get_instance_id()
	var m := ShaderMaterial.new()
	m.shader = CORPO
	m.set_shader_parameter("u_e", FogoFx._tam(alvo))
	m.set_shader_parameter("u_pes", alvo.global_position)
	fn.call(0.0, m)
	Floresta._vestir_pedra(vis, m)
	var q := _motes(pai, alvo.global_position, 0.0, -3, func(t: float):
		if not is_instance_id_valid(id) or not fn.call(t, m):
			return null
		m.set_shader_parameter("u_pes", (instance_from_id(id) as Node2D).global_position)
		return [])
	q.tree_exiting.connect(func():
		if is_instance_id_valid(id):
			var v = instance_from_id(id).get("visual")
			if v is Node2D and v.material == m:
				Floresta._vestir_pedra(v, null))


# ------------------------------------------------------------ Refração Infinita
static func cristais_vivos(ctl: Node2D) -> bool:
	return ctl.has_meta("primluz_cristais") and is_instance_valid(ctl.get_meta("primluz_cristais"))


## Os 12 cristais em órbita. `ctl` (prim_ctl) dá a posição de cada um, o tempo que resta e a hora da última leva.
static func cristais(pai: Node, pl: Node2D, ctl: Node2D) -> void:
	var mat := _mat(GEMA, "gema", {"px": 0.08})
	for frente: bool in [false, true]:
		var y := 2.0 if frente else -2.0
		var n := _pontos(pai, pl.global_position, 0.0, 0, mat, func(t: float):
			if not is_instance_valid(ctl) or not is_instance_valid(pl) or ctl.prismas_t <= 0.0:
				return null
			var s := []
			var a := minf(minf(1.0, ctl.prismas_t / 1.5), t / 0.4)
			var ms := Time.get_ticks_msec()
			for i in 12:
				var o: Vector2 = ctl._pos_prisma(i) - pl.global_position
				if (o.y + 52.0 - _alto(pl) > 0.0) != frente:
					continue
				var g := 0.0
				for h in ctl.levas:
					var tt := (ms - int(h)) / 1000.0 - PASSO * i
					if tt > 0.0:
						g = maxf(g, exp(-8.0 * tt))
				s.append([o - Vector2(0, y - sin(t * 2.3 + i * 1.7)), 36.9, Color.from_hsv(i / 12.0, 0.62, 1.0, a), 0.10 * sin(i * 2.1 + t * 0.8), 1.0, i, roundf(g * 9.0)])
			return s, pl, Vector2(0, y))
		if frente:
			ctl.set_meta("primluz_cristais", n)
	var c := Fx._quadro(pai, pl.global_position, CAUSTICA, Fx._quad(205, 105), 0.0, {"u": UC}, -3)
	_move(c, func(t: float):
		if not is_instance_valid(ctl) or not is_instance_valid(pl) or ctl.prismas_t <= 0.0:
			c.queue_free()
			return
		c.position = pl.global_position
		var g := 0.0
		for h in ctl.levas:
			g = maxf(g, 1.0 - _seg((Time.get_ticks_msec() - int(h)) / 1000.0, 0.6, 1.3))
		_p(c, "u_ac", lerpf(float(c.get_meta("ac", 0.0)), g, 0.2))
		c.set_meta("ac", lerpf(float(c.get_meta("ac", 0.0)), g, 0.2))
		_p(c, "u_f", minf(minf(1.0, ctl.prismas_t), t / 0.4)))


## Uma leva: a luz corre pelos cristais e cada um dispara uma lança contra um alvo.
## `alvos`: 12 monstros (podem repetir). `golpe(i)` é chamado quando a lança i chega.
static func leva(pai: Node, pl: Node2D, ctl: Node2D, alvos: Array, cor: Color, golpe: Callable) -> void:
	var ls := []
	for i in 12:
		var k := Color.from_hsv(i / 12.0, 0.62, 1.0).lerp(cor, 0.6)
		var m: Node2D = alvos[i]
		ls.append({"m": m, "alto": 43.0 * FogoFx._tam(m), "b": m.global_position, "des": Vector2(randf_range(-10, 10), randf_range(-11, 11)), "a": null, "cor": k, "fim": false, "p": Vector2.ZERO, "d": Vector2.RIGHT, "voa": false})
	var ini := ESPERA + PASSO * 11.0 + VOO
	var fitas := Fitas.new()
	fitas.z_index = 5
	fitas.material = _mat(FITA, "fita")
	fitas.fn = func(t: float):
		if t > ini + 0.42 or not is_instance_valid(ctl) or not is_instance_valid(pl):
			return null
		var s := []
		for i in 12:
			var l: Dictionary = ls[i]
			var tt := t - PASSO * i - ESPERA
			if tt < 0.0:
				continue
			if l.a == null:
				l.a = ctl._pos_prisma(i)
				l.sai = ((l.a - pl.global_position + Vector2(0, 52)) * Vector2(1, 1.7) + Vector2(0, -8)).normalized() * 80.0
			if not l.fim and is_instance_valid(l.m):
				l.b = l.m.global_position + Vector2(0, -float(l.alto)) + l.des
			var a: Vector2 = l.a
			var b: Vector2 = l.b
			var m: Vector2 = a + l.sai + (b - a) * 0.12
			var v := clampf(tt / VOO, 0.0, 1.0)
			v = v * v * (1.6 - 0.6 * v)
			if v >= 1.0 and not l.fim:
				l.fim = true
				Fx._quadro(pai, b, PARTE, Rect2(-75, -75, 150, 195), 0.75, {"u": UC, "cor_": _v3(l.cor), "sem": float(i)}, 5)
				golpe.call(i)
			l.voa = not l.fim
			var cauda := maxf(0.0, v - 0.52)
			var pts := PackedVector2Array()
			var lar := PackedFloat32Array()
			for j in 11:
				var w := lerpf(v, cauda, j / 10.0)
				pts.append(a.lerp(m, w).lerp(m.lerp(b, w), w))
				lar.append(lerpf(2.6, 17.6, pow(j / 10.0, 0.8)))
			l.p = pts[0]
			if pts[0].distance_squared_to(pts[1]) > 0.01:
				l.d = (pts[0] - pts[1]).normalized()
			s.append([pts, lar, Color(l.cor, (1.0 - _seg(tt, VOO, VOO + 0.40)) * _seg(tt, 0.0, 0.05))])
		return s
	pai.add_child(fitas)
	_pontos(pai, Vector2.ZERO, ini + 0.1, 5, _mat(GEMA, "ponta", {"largura": 0.27, "gira_": 13.0, "tomba": 0.30, "px": 0.07}), func(_t: float):
		var s := []
		for i in 12:
			if ls[i].voa:
				s.append([ls[i].p, 45.0, Color(ls[i].cor), (ls[i].d as Vector2).angle() + PI * 0.5, 1.0, i, 3.0])
		return s)
	var fe := Fitas.new()
	fe.z_index = 4
	fe.material = _mat(FEIXE, "feixe")
	fe.fn = func(t: float):
		if t > PASSO * 11.0 + 0.7 or not is_instance_valid(ctl):
			return null
		var s := []
		for i in 11:
			var tt := t - PASSO * i
			if tt >= 0.0 and tt < 0.7:
				var a: Vector2 = ctl._pos_prisma(i)
				s.append([PackedVector2Array([a, a.lerp(ctl._pos_prisma(i + 1), clampf(tt / PASSO, 0.05, 1.0))]), [6.5, 6.5], Color(1, 1, 1, exp(-6.0 * tt))])
		return s
	pai.add_child(fe)


# ------------------------------------------------------------ Domínio da Morte: Eclipse
static func eclipse(pai: Node, pl: Node2D, dur: float, raio_tiles: float) -> void:
	var some := func(t: float) -> float: return 1.0 - _seg(t, dur - 0.4, dur + 0.5)
	SpellArt.shake(pai, 5.0, 0.7)
	var e := Fx._quadro(pai, pl.global_position, ECLIPSE, Fx._quad(230, 230), dur + 0.5, {}, 6)
	_move(e, func(t: float):
		if not is_instance_valid(pl):
			e.queue_free()
			return
		var f: float = some.call(t)
		e.position = pl.global_position + Vector2(0, -205.0 + 26.0 * (1.0 - _ease(t / 0.4)) + _alto(pl))
		_p(e, "u_r", 0.092 * _ease(t / 0.4) * (1.0 - pow(1.0 - f, 2.0)))
		_p(e, "u_f", smoothstep(0.0, 0.12, f))
		_p(e, "u_cob", _seg(t, 0.25, COBRE))
		_p(e, "u_brilho", (exp(-absf(t - COBRE) * 6.0) * 1.5 + (0.16 + 0.05 * sin(t * 3.0)) * _seg(t, COBRE, COBRE + 0.1)) * f * _seg(t, 0.2, 0.4)))
	var r := raio_tiles * Fx.TILE_RX
	var no := Fx._quadro(pai, pl.global_position, NOITE, Fx._quad(r * 1.15, r * 0.58), dur + 0.5, {"u_raio": r / Fx.U}, -3)
	_move(no, func(t: float):
		if is_instance_valid(pl):
			no.position = pl.global_position
		_p(no, "u_f", _seg(t, 0.1, COBRE) * float(some.call(t)))
		_p(no, "u_onda", r / Fx.U * 1.1 * _seg(t, ONDA, ONDA + CORRE)))
	_daqui(pai, ONDA, func():
		if not is_instance_valid(pl):
			return
		SpellArt.shake(pai, 8.0, 0.5)
		SpellFx.flash(pai, pl.global_position + Vector2(0, -150), Color(0.75, 0.6, 1.0), 2.2, 2.6, 0.4)
		var c := pl.global_position
		for lado: float in [1.0, -1.0]:
			var q := Fx._quadro(pai, c, CORTINA, Fx._quad(10, 10), CORRE + 0.15, {"lado_": lado}, 0)
			_move(q, func(t: float):
				var rr := r / Fx.U * _seg(t, 0.0, CORRE) + 0.05
				q.position = c + Vector2(0, -lado * 0.5 * rr * Fx.U)
				q.area = Rect2(-rr * Fx.U, (-0.27 if lado > 0.0 else -0.27 - rr * 0.5) * Fx.U, rr * 2.0 * Fx.U, (0.33 + rr * 0.5) * Fx.U)
				q.queue_redraw()
				_p(q, "u_r", rr)
				_p(q, "u_f", _seg(t, 0.0, 0.1) * (1.0 - _seg(t, CORRE * 0.75, CORRE + 0.15)))))


## Quando a onda chega a um ponto (segundos depois do lançamento).
static func eclipse_chega(tiles: float, raio_tiles: float) -> float:
	return ONDA + CORRE * clampf(tiles / raio_tiles, 0.0, 1.0)


## Sombra agarrada nos pés e corpo sem cor, enquanto `ativo` devolver verdadeiro. Se o alvo morre, vira pó.
static func eclipse_alvo(pai: Node, m: Node2D, ativo: Callable) -> void:
	var tam := FogoFx._tam(m)
	var vivo := func() -> bool: return is_instance_valid(m) and not m.get("dead") and ativo.call()
	for lado: float in [0.0, 1.0]:
		var q := Fx._quadro(pai, m.global_position, AGARRA, Rect2(-86.0 * tam, -100.0 * tam, 172.0 * tam, 150.0 * tam), 0.0, {"u": Fx.U * tam, "lado_": lado, "sem": randf() * 9.0}, 0)
		var est := {"fim": -1.0}
		_move(q, func(t: float):
			if float(est.fim) < 0.0 and not vivo.call():
				est.fim = t
			if float(est.fim) >= 0.0:
				_p(q, "u_f", 1.0 - (t - float(est.fim)) / 0.6)
				if t - float(est.fim) >= 0.6:
					q.queue_free()
				return
			q.position = m.global_position + Vector2(0, lado * 4.0 - 2.0)
			_p(q, "u_f", _ease(t / 0.35)))
	var g := {"v": 0.0, "t": 0.0, "po": -1.0}
	_corpo(pai, m, func(t: float, mat: ShaderMaterial) -> bool:
		var dt := t - float(g.t)
		g.t = t
		if not is_instance_valid(m):
			return false
		if m.get("dead"):
			# aranha nocauteada fica no chão para o Laço de Captura; chefe tem a própria queda
			if float(g.po) < 0.0:
				g.po = t if not m.get("boss") == true and float(m.get("nocaute_t")) <= 0.0 else -2.0
			if float(g.po) >= 0.0:
				mat.set_shader_parameter("u_po", _seg(t, float(g.po) + 0.1, float(g.po) + 1.2))
				return m.visible
			return false
		if float(g.po) >= 0.0:
			return false       # renasceu
		g.v = move_toward(float(g.v), 1.0 if ativo.call() else 0.0, dt / 0.35)
		mat.set_shader_parameter("u_g", 0.9 * float(g.v))
		return t < 0.1 or float(g.v) > 0.0)


## Essência de quem morreu: um pequeno eclipse que segue es.pos até es.fim.
static func essencia(pai: Node, pl: Node2D, es: Dictionary) -> void:
	var rastro := []
	var q := Fx._quadro(pai, es.pos, ECLIPSE, Fx._quad(48, 48), 0.0, {"u_r": 0.021, "sem": randf() * 9.0 + 3.0}, 5)
	_move(q, func(t: float):
		if es.has("fim"):
			if is_instance_valid(pl):
				_mana(pai, pl)
			q.queue_free()
			return
		if not is_instance_valid(pl) or t > 20.0:
			q.queue_free()
			return
		q.position = (es.pos as Vector2) + Vector2(0, -26.0 + 4.0 * sin(t * 3.0))
		rastro.push_front(q.position)
		if rastro.size() > 12:
			rastro.pop_back()
		_p(q, "u_f", _ease(t / 0.5)))
	_motes(pai, Vector2.ZERO, 0.0, 5, func(t: float):
		if not is_instance_valid(q):
			return null
		var s := []
		if t > 2.0:
			for j in range(1, rastro.size()):
				s.append([rastro[j], 17.0 - j, Color(Color(0.95, 0.85, 1.0).lerp(VIO, j / 11.0), 0.6 * (1.0 - j / 12.0)), 0.0, 1.0, 0, 0])
		for j in 5:
			var an := j * 1.2566 + t * 2.4
			s.append([q.position + Vector2(cos(an) * 15.0, sin(an) * 6.6), 7.0, Color(0.8, 0.6, 1.0, 0.8), 0.0, 1.0, 0, 0])
		return s)


static func _mana(pai: Node, pl: Node2D) -> void:
	var h := randf() * 9.0
	_motes(pai, pl.global_position, 0.8, 5, func(t: float):
		var s := [[Vector2(0, -36), 95.0, Color(0.55, 0.55, 1.0, 0.45 * (1.0 - t / 0.8)), 0.0, 1.0, 0, 0]]
		for j in 9:
			var a := fmod(j * 0.618 + h, 1.0)
			s.append([Vector2((a - 0.5) * 52.0, -6.0 - 66.0 * fmod(a * 7.0, 1.0) - t * 44.0), 9.0, Color(0.55, 0.65, 1.0, 1.0 - t / 0.8), 0.0, 1.0, 0, 0])
		return s, pl)


## O corpo de quem morreu solta pó de luz.
static func morte_po(pai: Node, m: Node2D) -> void:
	var tam := FogoFx._tam(m)
	_motes(pai, m.global_position, 2.1, 5, func(t: float):
		var s := []
		for i in 14:
			var h := fmod(i * 0.618 + 0.13, 1.0)
			var tp := t - h * 0.8
			if tp > 0.0 and tp < 1.3:
				s.append([Vector2((fmod(i * 0.377, 1.0) - 0.5) * 56.0 + sin(tp * 4.0 + i) * 6.0, -10.0 - 66.0 * h - tp * 46.0) * tam, 13.0, Color(VIO.lerp(Color(1, 0.9, 1), h), 1.0 - tp / 1.3), 0.0, 1.0, 0, 0])
		return s)


# ------------------------------------------------------------ Silêncio Absoluto: Mundo Parado
static func silencio(pai: Node, pos: Vector2, raio_tiles: float, dur: float) -> void:
	var r := raio_tiles * Fx.TILE_RX
	var ru := r / Fx.U
	SpellFx.flash(pai, pos + Vector2(0, -40), Color(0.8, 1.0, 1.0), 1.6, 2.0, 0.35)
	var q := Fx._quadro(pai, pos, MUNDO, Fx._quad(r + 42.0, r * 0.5 + 21.0), dur, {"selo": Fx.TEX_VENTO, "u_raio": ru}, -1)
	_move(q, func(t: float): _p(q, "u_b", ru * minf(_seg(t, 0.0, CALA), 1.0 - _seg(t, dur - CALA, dur))))
	# folhas e poeira caem, param quando a onda passa e voltam a cair no fim
	var fs := []
	for i in 44:
		var a := randf() * TAU
		var d := sqrt(randf())
		fs.append([Vector2(cos(a), sin(a) * 0.5) * d * r * 0.96, d * CALA, randf(), randf()])
	var hora := func(t: float, f: Array) -> float: return minf(t, float(f[1])) + maxf(0.0, t - (dur - float(f[1])))
	var cor := func(t: float, f: Array, viva: Color, a: float) -> Color:
		var g := _seg(t, float(f[1]), float(f[1]) + 0.12) * (1.0 - _seg(t, dur - float(f[1]), dur - float(f[1]) + 0.12))
		return Color(viva.lerp(Color(0.80, 0.87, 0.95), g), a * _seg(t, 0.0, 0.15) * (1.0 - _seg(t, dur, dur + 0.6)))
	_pontos(pai, pos, dur + 0.6, 4, _mat(FOLHA, "folha"), func(t: float):
		var s := []
		for i in 20:
			var f: Array = fs[i]
			var tl: float = hora.call(t, f)
			var al := maxf(2.0, 30.0 + 120.0 * float(f[2]) - tl * 40.0)
			s.append([f[0] + Vector2(sin(tl * 2.0 + i) * 16.0, -al), 9.0 + 4.0 * float(f[3]), cor.call(t, f, Color(0.50, 0.62, 0.36) if i % 4 else Color(0.66, 0.50, 0.30), 1.0), tl * (1.2 + float(f[2])) + i * 2.0, 0.35 + 0.65 * absf(cos(tl * 5.0 + i * 3.0)), 0, 0])
		return s)
	_motes(pai, pos, dur + 0.6, 4, func(t: float):
		var s := []
		for i in range(20, 44):
			var f: Array = fs[i]
			var tl: float = hora.call(t, f)
			s.append([f[0] + Vector2(sin(tl * 1.3 + i * 2.0) * 20.0, -20.0 - 112.0 * fmod(float(f[2]) + tl * 0.12, 1.0)), 9.0 + 8.0 * float(f[3]), cor.call(t, f, Color(1.0, 0.8, 0.45), 0.8), 0.0, 1.0, 0, 0])
		return s)


## Quando a onda do silêncio chega a um ponto.
static func silencio_chega(tiles: float, raio_tiles: float) -> float:
	return CALA * clampf(tiles / raio_tiles, 0.0, 1.0)


## Monstro calado: perde a cor enquanto `ativo`; se estava conjurando, a magia para na mão e vira cinza.
static func calado(pai: Node, m: Node2D, ativo: Callable, conjurava: bool) -> void:
	var g := {"v": 0.0, "t": 0.0}
	_corpo(pai, m, func(t: float, mat: ShaderMaterial) -> bool:
		var dt := t - float(g.t)
		g.t = t
		var on: bool = is_instance_valid(m) and not m.get("dead") and ativo.call()
		g.v = move_toward(float(g.v), 1.0 if on else 0.0, dt / 0.2)
		mat.set_shader_parameter("u_g", g.v)
		mat.set_shader_parameter("cor_", Vector3(0.98, 1.05, 1.14))
		return is_instance_valid(m) and (t < 0.1 or float(g.v) > 0.0))
	if conjurava:
		var o := m.global_position + Vector2(-34, -56) * FogoFx._tam(m)
		_apaga(pai, o, Vector2.ZERO, Color(1.0, 0.36, 0.04), 0.0)


## Magia inimiga lançada contra alguém dentro da área: voa até a beirada, para no ar e se apaga.
static func barrada(pai: Node, de: Vector2, para: Vector2, centro: Vector2, raio_tiles: float, cor: Color) -> void:
	var r := raio_tiles * Fx.TILE_RX * 0.9
	var a := de + Vector2(0, -50)
	var b := para + Vector2(0, -40)
	var pare := b
	for i in 40:
		var p := a.lerp(b, i / 40.0)
		if ((p + Vector2(0, 45) - centro) * Vector2(1, 2)).length() < r:
			pare = p
			break
	_apaga(pai, pare, a, cor, a.distance_to(pare) / 380.0)


static func _apaga(pai: Node, onde: Vector2, de: Vector2, cor: Color, voo: float) -> void:
	var d := Vector2.ZERO if voo <= 0.0 else (onde - de).normalized()
	var fica := 0.35
	var q := Fx._quadro(pai, onde if voo <= 0.0 else de, BOLA, Fx._quad(120, 120), voo + fica + 1.3, {"u_dir": Vector2(d.x, -d.y), "cor_": _v3(cor), "sem": randf() * 20.0}, 5)
	_move(q, func(t: float):
		if voo > 0.0:
			q.position = de.lerp(onde, 1.0 - pow(1.0 - _seg(t, 0.0, voo), 1.3))
		_p(q, "u_tl", minf(t, voo) + 0.12 * (1.0 - exp(-maxf(0.0, t - voo) * 5.0)))
		_p(q, "u_g", _seg(t, voo, voo + 0.3))
		_p(q, "u_po", _seg(t, voo + fica, voo + fica + 1.2)))
	_daqui(pai, voo + fica, func():
		_motes(pai, onde, 2.5, 5, func(t: float):
			var s := []
			for i in 20:
				var h := fmod(i * 0.618, 1.0)
				var tp := t - h * 0.7
				if tp > 0.0:
					s.append([Vector2.from_angle(i * 2.4) * 25.0 * sqrt(fmod(i * 0.377, 1.0)) * (1.0 + 0.35 * _ease(tp)) + Vector2(sin(tp * 1.4 + i) * 4.0, 15.0 * tp + 6.0 * tp * tp), 5.5 + 6.0 * h, Color(0.93, 0.98, 1.0, _seg(tp, 0.0, 0.15) * (1.0 - _seg(t, 1.5 + 0.3 * h, 2.4))), i + tp * 0.8, 1.0, 1, 0])
			return s))


# ------------------------------------------------------------ Renascimento Primordial: Fênix da Aurora
## `alvos`: quem recebe uma pena. `toca(alvo)` é chamado quando a pena chega.
static func fenix(pai: Node, pl: Node2D, alvos: Array, toca: Callable) -> void:
	var pos := pl.global_position
	SpellArt.shake(pai, 6.0, 1.0)
	var c := Fx._quadro(pai, pos, BRASA, Fx._quad(1.45 * Fx.U, 0.75 * Fx.U), 3.2, {}, -3)
	_move(c, func(t: float):
		_p(c, "u_r", 0.30 * _ease(t / 0.6))
		_p(c, "u_f", _seg(t, 0.0, 0.35) * (1.0 - _seg(t, 1.3, 2.4)))
		_p(c, "u_o", 1.3 * _ease(_seg(t, 0.4, 1.5)))
		_p(c, "u_of", _seg(t, 0.4, 0.5) * (1.0 - _seg(t, 0.8, 1.5)))
		_p(c, "u_luz", _seg(t, 0.1, 0.5) * (1.0 - _seg(t, 2.0, 3.2))))
	var ch := _chama(pai, pos + Vector2(0, -2), Vector2(0.24, 0.50), 1.5, 0.9, 0)
	_move(ch, func(t: float): _p(ch, "u_f", _seg(t, 0.0, 0.3) * (1.0 - _seg(t, 0.8, 1.4))))
	var topo := pos + Vector2(0, -0.63 * Fx.U)
	_daqui(pai, 0.15, func():
		var f := Fx._quadro(pai, pos, FENIX, Fx._quad(262, 262), DESF + 0.75, {"folha_": _tex("fenix")}, 6)
		_move(f, func(t: float):
			var s := _ease(t / 1.0)
			f.position = pos + Vector2(0, -(lerpf(0.02, 0.63, s) + 0.015 * sin(t * 3.0)) * Fx.U)
			_p(f, "u_s", lerpf(0.35, 1.26, _ease(t / 1.2)))
			_p(f, "u_abre", smoothstep(0.35, 1.0, t))
			_p(f, "u_bat", sin((t - 1.0) * 5.2) * 0.6)
			_p(f, "u_f", _seg(t, 0.0, 0.3))
			_p(f, "u_po", _seg(t, DESF - 0.15, DESF + 0.65))))
	_motes(pai, pos, 2.6, 5, func(t: float):
		var s := []
		for i in 18:
			var h := fmod(i * 0.618, 1.0)
			var tt := t - 0.2 - h * 1.1
			if tt > 0.0 and tt < 1.2:
				s.append([Vector2((fmod(i * 0.377, 1.0) - 0.5) * 180.0 + sin(tt * 5.0 + i) * 7.0, -6.0 - tt * (115.0 + 100.0 * h)), 13.0, Color(TURQ if h > 0.7 else OURO, 1.0 - tt / 1.2), 0.0, 1.0, 0, 0])
		return s)
	_daqui(pai, DESF, func():
		SpellArt.shake(pai, 5.0, 0.5)
		SpellFx.flash(pai, topo, Color(1.0, 0.92, 0.7), 3.4, 3.4, 0.6)
		var ps := []
		for i in 26:
			ps.append([randf(), randf()])
		_penas(pai, topo, 3.6, 6, func(t: float) -> Array:
			var s := []
			for i in 26:
				var h: float = ps[i][0]
				var h2: float = ps[i][1]
				var t3 := maxf(0.0, t - h * 0.25)
				var o := Vector2((h - 0.5) * 1.05, -((h2 - 0.45) * 0.40 + absf(h - 0.5) * 0.25)) * (0.85 + 0.25 * _ease(t3))
				o += Vector2(sin(t3 * 2.3 + i) * 0.055, 0.135 * t3 + 0.012 * t3 * t3)
				s.append([o * Fx.U, 28.0 + 15.0 * h2, -(sin(t3 * 2.3 + i + 1.57) * 0.7 + (0.3 if h2 > 0.5 else 2.8)), t3 * 2.6 + i, _seg(t3, 0.0, 0.12) * (1.0 - _seg(t3, 2.3, 3.3))])
			return s))
	for i in alvos.size():
		_pena_leva(pai, topo, alvos[i], TOQUE + 0.12 * i, toca)


static func _chama(pai: Node, pos: Vector2, r: Vector2, dur: float, al: float, z: int) -> Node2D:
	return Fx._quadro(pai, pos, CHAMA, Rect2(-r.x * 1.7 * Fx.U, -r.y * 1.75 * Fx.U, r.x * 3.4 * Fx.U, r.y * 2.2 * Fx.U), dur, {"u_r": r, "u_al": al, "sem": randf() * 20.0}, z)


static func _pena_leva(pai: Node, topo: Vector2, alvo: Node2D, chega: float, toca: Callable) -> void:
	var sai := DESF + 0.05
	_daqui(pai, sai, func():
		if not is_instance_valid(alvo):
			return
		var lado := signf(alvo.global_position.x - topo.x + 0.1)
		var a := topo + Vector2(lado * 90.0, -6.0)
		var dur := chega - sai
		var est := {"b": alvo.global_position, "p": a, "g": 0.0, "k": 0.0}
		var onde := func(k: float) -> Vector2:
			var b: Vector2 = est.b + Vector2(0, -20)
			var m := a.lerp(b, 0.5) + Vector2(lado * 52.0, -46.0)
			return a.lerp(m, k).lerp(m.lerp(b, k), k)
		_motes(pai, Vector2.ZERO, dur + 0.1, 6, func(t: float):
			if is_instance_valid(alvo):
				est.b = alvo.global_position
			est.k = smoothstep(0.0, 1.0, t / dur)
			var s := []
			for j in range(1, 12):
				s.append([onde.call(maxf(0.0, float(est.k) - j * 0.028)), 26.0 - j, Color(Color(1.0, 0.95, 0.7).lerp(TURQ, j / 12.0), 0.45 * (1.0 - j / 12.0)), 0.0, 1.0, 0, 0])
			return s)
		_penas(pai, Vector2.ZERO, dur, 6, func(t: float) -> Array:
			var p: Vector2 = onde.call(est.k)
			var d: Vector2 = p - onde.call(maxf(0.0, float(est.k) - 0.03))
			return [[p, 63.0, d.angle() if d.length() > 0.1 else PI * 0.5, sin(t * 9.0) * 0.6, 1.0]]))
	_daqui(pai, chega, func():
		if is_instance_valid(alvo):
			renascido(pai, alvo)
			toca.call(alvo))


## Chamas de luz em quem a pena tocou e, depois, penas girando em volta por 3 s.
static func renascido(pai: Node, alvo: Node2D) -> void:
	var p := alvo.global_position
	SpellFx.flash(pai, p + Vector2(0, -30), Color(1.0, 0.88, 0.5), 1.8, 1.8, 0.35)
	var c := Fx._quadro(pai, p, BRASA, Fx._quad(150, 78), 1.5, {}, -3)
	_move(c, func(t: float):
		_p(c, "u_o", 0.34 * _ease(t / 0.9))
		_p(c, "u_of", 1.0 - _seg(t, 0.6, 1.4))
		_p(c, "u_luz", _seg(t, 0.0, 0.1) * (1.0 - _seg(t, 0.8, 1.5))))
	for fr: bool in [false, true]:
		var y := 3.0 if fr else -3.0
		var q := _chama(pai, p, Vector2(0.12, 0.17) if fr else Vector2(0.17, 0.36), 1.6, 0.5 if fr else 0.85, 0)
		_move(q, func(t: float):
			if is_instance_valid(alvo):
				q.position = alvo.global_position + Vector2(0, y)
			_p(q, "u_f", _seg(t, 0.0, 0.12) * (1.0 - _seg(t, 0.8, 1.6)) * (0.7 if fr else 0.95)))
	protegido(pai, alvo, 3.0)


static func protegido(pai: Node, alvo: Node2D, dur: float) -> void:
	for fr: bool in [false, true]:
		var y := 2.5 if fr else -2.5
		_penas(pai, alvo.global_position, dur, 0, func(t: float) -> Array:
			var s := []
			var al := _seg(t, 0.2, 0.6) * (1.0 - _seg(t, dur - 0.4, dur))
			for n in 5:
				var an := n * TAU / 5.0 + t * 2.1
				if (sin(an) > 0.0) != fr:
					continue
				s.append([Vector2(cos(an) * 36.0, sin(an) * 14.0 - 42.0 - 6.0 * sin(t * 2.0 + n) - y + _alto(alvo)), 33.0, -(1.35 + 0.25 * cos(an)), an * 0.5, al])
			return s, alvo, Vector2(0, y))
	_corpo(pai, alvo, func(t: float, m: ShaderMaterial) -> bool:
		m.set_shader_parameter("u_luz", (0.10 + 0.04 * sin(t * 6.0)) * _seg(t, 0.0, 0.3) * (1.0 - _seg(t, dur - 0.4, dur)) + 0.5 * exp(-t * 5.0))
		return is_instance_valid(alvo) and t < dur)
