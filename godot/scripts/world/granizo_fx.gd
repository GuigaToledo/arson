extends RefCounted
## Misturas de Água + Gelo no visual aprovado (prompts/previa-agua-mistura-isometrico.html):
## Lança de Granizo e Tempestade de Granizo. Só desenho: não mexe em dano. Sem class_name: use preload.
## As peças 3D saem de ferramentas/sprites3d/gelo_pecas.py.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const Agua := preload("res://scripts/world/agua_fx.gd")
const Gelo := preload("res://scripts/world/gelo_fx.gd")
const TROMBA := preload("res://shaders/granizo_tromba.gdshader")
const COLUNA := preload("res://shaders/granizo_agua.gdshader")
const LANCA := preload("res://shaders/granizo_lanca.gdshader")
const BROTO := preload("res://shaders/granizo_broto.gdshader")
const LASCAS := preload("res://shaders/granizo_lascas.gdshader")
const ANEL := preload("res://shaders/granizo_anel.gdshader")
const TEX_TROMBA := preload("res://assets/vf/magia/granizo_tromba.png")
const TEX_LANCA := preload("res://assets/vf/magia/granizo_lanca.png")
const TEX_CRISTAIS := preload("res://assets/vf/magia/granizo_cristais.png")
const TEX_PEDRA := preload("res://assets/vf/magia/granizo_pedra.png")
const LUZ := Color(0.6, 0.88, 1.0)

const BATE := 0.6       # Lança: do lançamento até o impacto
const GELA := 0.5       # Tempestade: a tromba começa a congelar
const BUM := 1.3        # Tempestade: a tromba explode (é quando vem o dano)
const DUR := 3.6        # Tempestade: o toco e os cristais somem
const PE := 16.0        # a tromba fica um pouco à frente do centro, para a ordem com os monstros

static var _trombas: Array = []   # [quando (ms), onde] das trombas em pé


## Chama `fn` depois de `s` segundos, se o mundo ainda existir.
static func _daqui(pai: Node, s: float, fn: Callable) -> void:
	pai.get_tree().create_timer(s).timeout.connect(func():
		if is_instance_valid(pai):
			fn.call())


static func broto(pai: Node, pos: Vector2, alt_px: float, dur: float) -> void:
	Fx._quadro(pai, pos, BROTO, Rect2(-alt_px * 1.1, -alt_px * 1.45, alt_px * 2.2, alt_px * 2.2), dur,
		{"atlas": TEX_CRISTAIS, "alt": alt_px / Fx.U, "lado": 1.0 if randf() > 0.5 else -1.0, "dur": dur}, 0)


static func lascas(pai: Node, pos: Vector2, escala: float, quantas := 16, z := 6) -> void:
	Fx._quadro(pai, pos, LASCAS, Fx._quad(215.0 * escala, 215.0 * escala), 1.15,
		{"atlas": TEX_PEDRA, "escala": escala, "semente": float(randi() % 90), "quantas": quantas}, z)


static func anel(pai: Node, pos: Vector2, raio_px: float, dur: float, fecha := false) -> void:
	Fx._quadro(pai, pos, ANEL, Fx._quad(raio_px * 1.3, raio_px * 0.7), dur, {"raio": raio_px / Fx.U, "dur": dur, "fecha": fecha}, -2)


## Quadro da lança: gira para o rumo; a origem é a ponta.
static func _lanca(pai: Node, bico: Vector2, rumo: Vector2, comp_px: float, rastro_px: float, dur: float, z: int) -> Node2D:
	var q := Fx._quadro(pai, bico, LANCA, Rect2(-comp_px * 0.5 - maxf(rastro_px, comp_px * 0.6) - 20.0, -36, comp_px * 0.5 + maxf(rastro_px, comp_px * 0.6) + 62.0, 72), dur,
		{"atlas": TEX_LANCA, "comp": comp_px / Fx.U, "rastro": rastro_px / Fx.U}, z)
	q.rotation = rumo.angle()
	return q


## Lança de Granizo (alvo único): o jato d'água congela no meio do caminho, para um instante e dispara.
static func lanca(pai: Node, de: Vector2, alvo: Node2D, ao_bater: Callable) -> void:
	var boca := de + Vector2(0, -46)
	var ultimo := [alvo.global_position]
	var id := alvo.get_instance_id()   # guarda o número: o alvo pode morrer com a lança no ar
	var peito := func() -> Vector2:
		if is_instance_id_valid(id):
			ultimo[0] = (instance_from_id(id) as Node2D).global_position
		return (ultimo[0] as Vector2) + Vector2(0, -42)
	var fim0: Vector2 = peito.call()
	var dir := (fim0 - boca).normalized() if fim0.distance_to(boca) > 1.0 else Vector2.RIGHT
	var comp := clampf(boca.distance_to(fim0) * 0.7, 70.0, 145.0)
	Fx.selo_em_pe(pai, boca + dir * 16.0, dir, 46.0, 0.7, true)
	# a ponta: jato até 56% do caminho (0,2 s), congela, para e dispara
	var ponta_em := func(t: float) -> Vector2:
		var fim: Vector2 = peito.call()
		var k := 0.56 * (1.0 - pow(1.0 - clampf(t / 0.2, 0.0, 1.0), 3.0))
		var disparo := clampf((t - 0.44) / (BATE - 0.44), 0.0, 1.0)
		return boca.lerp(fim, lerpf(k, 1.0, disparo * disparo))
	var alcance := boca.distance_to(fim0) + 150.0
	var jato := Fx._quadro(pai, boca, Agua.JATO, Fx._quad(alcance, alcance), BATE, {"forca": 1.0}, 5)
	jato.mover = func(t: float):
		var ponta: Vector2 = ponta_em.call(t)
		var rumo := (ponta - boca).normalized()
		var gelo := clampf((t - 0.2) / 0.14, 0.0, 1.0)
		var frente := ponta - rumo * comp * 0.62 * gelo - boca
		var atras := frente.normalized() * maxf(0.0, frente.length() - 150.0) * clampf((t - 0.44) / 0.1, 0.0, 1.0)
		var m := jato.material as ShaderMaterial
		m.set_shader_parameter("ponta", Vector2(frente.x, -frente.y) / Fx.U)
		m.set_shader_parameter("cauda", Vector2(atras.x, -atras.y) / Fx.U)
	_daqui(pai, 0.2, func():
		var q := _lanca(pai, ponta_em.call(0.2), dir, comp, 0.0, BATE - 0.2, 6)
		q.mover = func(t: float):
			var onde: Vector2 = ponta_em.call(t + 0.2)
			var rumo: Vector2 = (peito.call() as Vector2) - boca
			q.position = onde
			if rumo.length() > 1.0:
				q.rotation = rumo.angle()
			(q.material as ShaderMaterial).set_shader_parameter("gelo", clampf(t / 0.14, 0.0, 1.0))
		SpellFx.flash(pai, q.position, LUZ, 1.8, 1.0, 0.25))
	_daqui(pai, BATE, func():
		var corpo: Vector2 = peito.call()
		var p: Vector2 = ultimo[0]
		# o impacto daqui já é completo: a Água e o Gelo ficam só com o estouro pequeno
		var agora := Time.get_ticks_msec()
		Agua._ultimos.append([agora, p])
		Gelo._ultimos.append([agora, p])
		ao_bater.call()
		SpellFx.flash(pai, corpo, Color(0.8, 0.95, 1.0), 2.2, 1.8, 0.4)
		Gelo.clima(pai, p, 230.0, 2.6)
		Agua.lago(pai, p, 112.0, 1.3)
		Agua._coroa(pai, p, 104.0, 88.0)
		anel(pai, p, 170.0, 0.5)
		Gelo.estouro(pai, corpo, 1.0, true, 6)
		lascas(pai, corpo, 1.15)
		_daqui(pai, 0.4, func():
			Gelo.chao(pai, p, 128.0, 2.3, 0.6)
			broto(pai, p + Vector2(-40, -16), 78.0, 1.9)
			broto(pai, p + Vector2(48, -10), 62.0, 1.9)
			broto(pai, p + Vector2(-48, 18), 42.0, 1.9)
			broto(pai, p + Vector2(40, 24), 34.0, 1.9)))


## Uma lança do leque: voa reto do meio da tromba até o chão e vira cristal; com `fura`, some longe.
static func _disparo(pai: Node, centro: Vector2, an: float, raio_px: float, voo: float, fura: bool) -> void:
	var lado := Vector2(cos(an), sin(an) * 0.5)   # y para baixo: sin > 0 vem para a frente
	var de := centro + Vector2(0, -24) + lado * 34.0
	var ate := centro + lado * raio_px + (Vector2(0, -40) if fura else Vector2.ZERO)
	var rumo := (ate - de).normalized()
	var comp := lerpf(74.0, 102.0, absf(rumo.x))   # encurta quando aponta para o fundo ou para a frente
	var q := _lanca(pai, de, rumo, comp, 105.0, voo, 4 if lado.y > 0.0 else 0)
	q.mover = func(t: float):
		var k := clampf(t / voo, 0.0, 1.0)
		q.position = de.lerp(ate, k * (0.55 + 0.45 * k))
		var m := q.material as ShaderMaterial
		m.set_shader_parameter("comp", comp / Fx.U * clampf(k / 0.12, 0.05, 1.0))
		m.set_shader_parameter("rastro", minf(105.0, q.position.distance_to(de)) / Fx.U)
		if fura:
			m.set_shader_parameter("alfa", 1.0 - smoothstep(0.75, 1.0, k))
	if fura:
		return
	_daqui(pai, voo - 0.01, func():
		broto(pai, ate, randf_range(40.0, 60.0), DUR - BUM - voo - randf() * 0.3)
		lascas(pai, ate + Vector2(0, -10), 0.6, 6))


## Tempestade de Granizo (área): alaga, sobe a tromba, ela congela, trinca, explode e dispara
## lanças em 360 graus. A explosão acontece em BUM segundos, junto com o dano.
static func tempestade(pai: Node, centro: Vector2, raio_tiles: float, tremer: Callable) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var agora := Time.get_ticks_msec()
	_trombas = _trombas.filter(func(v): return agora - int(v[0]) < int(DUR * 1000.0))
	# repetição de conjunto no mesmo lugar ou mais de duas em pé: versão leve, com menos lanças
	var completa := _trombas.size() < 2 and not _trombas.any(func(v): return (v[1] as Vector2).distance_to(centro) < 200.0)
	if completa:
		_trombas.append([agora, centro])
	Fx.selo_chao(pai, centro, rx, 0.8, true, true)
	Agua.lago(pai, centro, rx * 0.95, 1.7)
	if completa:
		Agua.clima(pai, centro, rx * 2.4, 1.5)
		Agua.redemoinho(pai, centro, rx * 1.1, 1.0, 0.2, 2.0, 7.0, -2)
	var area := Rect2(-160, -225, 320, 345)
	Fx._quadro(pai, centro + Vector2(0, PE), COLUNA, area, 0.95, {"pe": -PE / Fx.U, "gela": GELA, "dur": 0.95}, 0)
	Fx._quadro(pai, centro + Vector2(0, PE + 0.5), TROMBA, area, DUR,
		{"atlas": TEX_TROMBA, "pe": -(PE + 0.5) / Fx.U, "gela": GELA, "bum": BUM, "dur": DUR}, 0)
	_daqui(pai, GELA, func():
		Gelo.clima(pai, centro, rx * 2.4, DUR - GELA)
		Gelo.chao(pai, centro, rx, DUR - GELA, 0.55)
		anel(pai, centro, rx, 0.4, true))
	_daqui(pai, 0.9, func(): anel(pai, centro, rx, 0.4, true))
	_daqui(pai, BUM, func():
		tremer.call(9.0, 0.6)
		SpellFx.flash(pai, centro + Vector2(0, -56), Color(0.8, 0.95, 1.0), 3.8, 2.4, 0.35)
		anel(pai, centro, rx * 1.5, 0.6)
		lascas(pai, centro + Vector2(0, -66), 1.5)
		lascas(pai, centro + Vector2(0, -100), 1.8)
		var n := 16 if completa else 8
		for i in n:
			_disparo(pai, centro, TAU * (i + 0.27) / n, rx * randf_range(0.92, 1.06), randf_range(0.4, 0.46), false)
		if completa:
			_daqui(pai, 0.3, func():
				anel(pai, centro, rx * 1.2, 0.5)
				for i in 12:
					_disparo(pai, centro, TAU * (i + 0.07) / 12.0, maxf(500.0, rx * 2.0), 0.6, true)))
