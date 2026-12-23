extends RefCounted
## Misturas de Vento + Raio no visual aprovado (prompts/previa-vento-mistura-isometrico.html):
## Lança da Tempestade e Furacão Elétrico. Só desenho: não mexe em dano. Sem class_name: use preload.
## As peças 3D saem de ferramentas/sprites3d/tempestade_pecas.py.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const Vento := preload("res://scripts/world/vento_fx.gd")
const Raio := preload("res://scripts/world/raio_fx.gd")
const Granizo := preload("res://scripts/world/granizo_fx.gd")
const BROCA := preload("res://shaders/tempestade_broca.gdshader")
const AR := preload("res://shaders/tempestade_ar.gdshader")
const DESCARGA := preload("res://shaders/tempestade_descarga.gdshader")
const NUVEM := preload("res://shaders/tempestade_nuvem.gdshader")
const FUNIL := preload("res://shaders/tempestade_funil.gdshader")
const RAIOS := preload("res://shaders/tempestade_raios.gdshader")
const TEX_BROCA := preload("res://assets/vf/magia/tempestade_broca.png")
const TEX_NUVEM := preload("res://assets/vf/magia/tempestade_nuvem.png")
const TEX_FUNIL := preload("res://assets/vf/magia/tempestade_funil.png")
const TEX_DETRITOS := preload("res://assets/vf/magia/tempestade_detritos.png")
const LUZ := Color(0.7, 0.65, 1.0)

const VAI := 0.3        # Lança: o vento terminou de se juntar e ela dispara
const VOO := 0.1        # Lança: tempo da boca até sumir atrás do alvo
const RAIO := 0.5       # Lança: o raio entra no túnel
const BATE := 0.58      # Lança: o raio estoura no alvo (é quando vem o dano)
const ALEM := 150.0     # Lança: quanto ela passa do alvo
const BUM := 1.4        # Furacão: o raio gigante cai (é quando vem o dano)
const DUR := 3.2        # Furacão: a nuvem some

static var _furacoes: Array = []   # [quando (ms), onde] dos furacões em pé


static func _daqui(pai: Node, s: float, fn: Callable) -> void:
	pai.get_tree().create_timer(s).timeout.connect(func():
		if is_instance_valid(pai):
			fn.call())


static func _cima(v: Vector2) -> Vector2:
	return Vector2(v.x, -v.y)


## Lança da Tempestade (alvo único): a broca de vento fura o alvo, deixa um túnel e o raio corre por ele.
static func lanca(pai: Node, de: Vector2, alvo: Node2D, ao_bater: Callable) -> void:
	var boca := de + Vector2(0, -46)
	var ultimo := [alvo.global_position]
	var id := alvo.get_instance_id()   # guarda o número: o alvo pode morrer com a lança no ar
	var peito := func() -> Vector2:
		if is_instance_id_valid(id):
			ultimo[0] = (instance_from_id(id) as Node2D).global_position
		return (ultimo[0] as Vector2) + Vector2(0, -42)
	var mira := func() -> Vector2:   # da boca até o peito, nunca zero
		var v: Vector2 = (peito.call() as Vector2) - boca
		return v if v.length() > 20.0 else Vector2.RIGHT * 20.0
	var v0: Vector2 = mira.call()
	Fx.selo_em_pe(pai, boca + v0.normalized() * 10.0, v0.normalized(), 46.0, 0.85, false, false, false, true)
	var lado := v0.length() + ALEM + 130.0
	var ar := Fx._quadro(pai, boca, AR, Fx._quad(lado, lado), VAI + 1.2, {"vai": VAI, "dur": VAI + 1.2}, 5)
	var ajusta := func(v: Vector2):
		var m := ar.material as ShaderMaterial
		m.set_shader_parameter("rumo", _cima(v.normalized()))
		m.set_shader_parameter("alvo", v.length() / Fx.U)
		m.set_shader_parameter("longe", (v.length() + ALEM) / Fx.U)
		m.set_shader_parameter("bate", VAI + VOO * v.length() / (v.length() + ALEM))
	ajusta.call(v0)
	var comp := 128.0
	var q := Fx._quadro(pai, boca, BROCA, Rect2(-comp * 1.35, -58, comp * 1.35 + 45.0, 116), VAI + VOO + 0.06, {"atlas": TEX_BROCA}, 6)
	var rumo := [v0]
	var voa := func(t: float):
		if t < VAI:   # mira até o disparo; depois segue reto
			rumo[0] = mira.call()
			if is_instance_valid(ar):
				ajusta.call(rumo[0])
		var v: Vector2 = rumo[0]
		var cresce := 1.0 - pow(1.0 - clampf(t / (VAI * 0.8), 0.0, 1.0), 3.0)
		var k := clampf((t - VAI) / VOO, 0.0, 1.0)
		var recua := 16.0 * smoothstep(VAI * 0.6, VAI, t) * (1.0 - k)
		q.rotation = v.angle()
		q.position = boca + v.normalized() * (lerpf(comp * 0.9 * cresce, v.length() + ALEM, k) - recua)
		var m := q.material as ShaderMaterial
		m.set_shader_parameter("tam_px", comp * maxf(cresce, 0.1) / Fx.U)
		m.set_shader_parameter("afina", lerpf(1.5, 1.0, clampf(t / VAI, 0.0, 1.0)))
		m.set_shader_parameter("visivel", clampf(t / 0.1, 0.0, 1.0) * (1.0 - smoothstep(VAI + VOO * 0.7, VAI + VOO + 0.05, t)))
	q.mover = voa
	voa.call(0.0)
	_daqui(pai, VAI + VOO * 0.6, func():
		peito.call()
		Vento.chao(pai, ultimo[0], 84.0, 1.3, 6.0)
		SpellFx.flash(pai, (ultimo[0] as Vector2) + Vector2(0, -42), Vento.LUZ, 1.4, 0.9, 0.2))
	_daqui(pai, RAIO, func():
		var v: Vector2 = mira.call()
		Fx._quadro(pai, boca, DESCARGA, Rect2(Vector2(minf(0.0, v.x), minf(0.0, v.y)), v.abs()).grow(150.0), 0.8,
			{"destino": _cima(v) / Fx.U, "chega": BATE - RAIO, "dur": 0.75, "semente": float(randi() % 90)}, 6))
	_daqui(pai, BATE, func():
		var corpo: Vector2 = peito.call()
		# o impacto daqui já é completo: o Vento fica só com o sopro pequeno
		Vento._ultimos.append([Time.get_ticks_msec(), ultimo[0]])
		ao_bater.call()
		SpellFx.flash(pai, corpo, LUZ, 2.2, 1.8, 0.35))


## Corrente de raios só no desenho, para quem assiste: mesmos saltos da magia de verdade.
static func corrente_vista(pai: Node, primeiro: Node2D, salto: float) -> void:
	var vistos := {}
	var atual: Node2D = primeiro
	for i in 30:
		if not is_instance_valid(atual):
			return
		vistos[atual.get_instance_id()] = true
		var de := atual.global_position
		await pai.get_tree().create_timer(0.1).timeout
		if not is_instance_valid(pai):
			return
		var prox: Node2D = null
		var perto := salto
		for m in pai.get_tree().get_nodes_in_group("monsters"):
			if m.dead or vistos.has(m.get_instance_id()):
				continue
			var d := Rules.gdist(de, m.global_position)
			if d <= perto:
				perto = d
				prox = m
		if prox == null:
			return
		Raio.elo(pai, de + Vector2(0, -30), prox.global_position + Vector2(0, -30))
		Raio.impacto(pai, prox.global_position)
		atual = prox


## Furacão Elétrico (área): nuvem, funil com raios, tudo se comprime num fio, silêncio e o raio gigante.
## O raio cai em BUM segundos, junto com o dano.
static func furacao(pai: Node, centro: Vector2, raio_tiles: float, tremer: Callable) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var agora := Time.get_ticks_msec()
	_furacoes = _furacoes.filter(func(v): return agora - int(v[0]) < int(DUR * 1000.0))
	# repetição de conjunto no mesmo lugar ou mais de dois em pé: versão leve, com menos raios
	var completa := _furacoes.size() < 2 and not _furacoes.any(func(v): return (v[1] as Vector2).distance_to(centro) < 200.0)
	if completa:
		_furacoes.append([agora, centro])
	var e := clampf(rx / 205.0, 0.85, 1.25)
	var px := Fx.U * e
	Fx.selo_chao(pai, centro, rx, 1.0, true, false, false, false, true)
	Vento.chao(pai, centro, rx * 1.05, BUM + 0.1, 8.0)
	for frente in [false, true]:
		Fx._quadro(pai, centro + Vector2(0, 1.0 if frente else -1.0), FUNIL, Rect2(-0.88 * px, -0.95 * px, 1.76 * px, 1.42 * px), BUM + 1.7,
			{"atlas": TEX_FUNIL, "pecas": TEX_DETRITOS, "frente": frente, "escala": e, "bum": BUM}, 0)
	Fx._quadro(pai, centro, RAIOS, Rect2(-0.95 * px, -0.95 * px, 1.9 * px, 1.45 * px), BUM + 1.7,
		{"escala": e, "bum": BUM, "leve": not completa}, 5)
	var larg := 1.3 * px
	Fx._quadro(pai, centro + Vector2(0, -0.76 * px), NUVEM, Fx._quad(larg * 0.52, larg * 0.33), DUR,
		{"atlas": TEX_NUVEM, "vao": larg / Fx.U, "bum": BUM, "dur": DUR}, 6)
	_daqui(pai, BUM - 0.4, func(): Granizo.anel(pai, centro, rx, 0.35, true))
	_daqui(pai, BUM, func():
		tremer.call(11.0, 0.7)
		SpellFx.flash(pai, centro + Vector2(0, -40), LUZ, 4.0, 2.4, 0.35)
		Granizo.anel(pai, centro, rx * 1.4, 0.6)
		Raio.marca(pai, centro, rx * 0.55, 2.8, completa)
		var n := 8 if completa else 4
		for i in n:
			var an := TAU * (i + 0.3) / n
			var onde := centro + Vector2(cos(an), sin(an) * 0.5) * rx * randf_range(0.72, 0.95)
			_daqui(pai, 0.12 + 0.02 * i, func(): Raio.marca(pai, onde, 44.0, 2.4)))
