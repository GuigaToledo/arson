extends RefCounted
## Misturas de Fogo + Lava no visual aprovado (prompts/previa-fogo-mistura-isometrico.html):
## Cometa de Magma e Erupção. Só desenho: não mexe em dano. Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const Lava := preload("res://scripts/world/lava_fx.gd")
const COMETA := preload("res://shaders/magma_cometa.gdshader")
const VULCAO := preload("res://shaders/magma_vulcao.gdshader")
const REPUXO := preload("res://shaders/magma_repuxo.gdshader")
const CHUVA := preload("res://shaders/magma_chuva.gdshader")
const CINZA := preload("res://shaders/magma_cinza.gdshader")
const GOLFADA := preload("res://shaders/magma_golfada.gdshader")
const TEX_VULCAO := preload("res://assets/vf/magia/magma_vulcao.png")
const TEX_PEDRA := preload("res://assets/vf/magia/magma_pedra.png")

const DUR := 6.0                 # quanto o vulcão fica, do impacto até afundar
const BOCA := Vector2(0, -92)    # boca da cratera em relação ao centro da área
## onde cada golfada cai (ângulo, y para cima): anel na frente e dos lados, nunca em cima do cone
const ANEL := [4.10, 5.32, 4.68, 5.93, 4.38, 5.62, 4.95, 0.20, 5.02]

static var _vulcoes: Array = []   # [quando (ms), onde] dos vulcões em pé


## Chama `fn` depois de `s` segundos, se o mundo ainda existir.
static func _daqui(pai: Node, s: float, fn: Callable) -> void:
	pai.get_tree().create_timer(s).timeout.connect(func():
		if is_instance_valid(pai):
			fn.call())


## A rocha cai na diagonal em `queda` segundos. `alvo` devolve onde bater (segue quem anda).
static func _cair(pai: Node, alvo: Callable, raio_px: float, queda: float, ao_bater: Callable) -> void:
	var dir := Vector2(0.73, 0.68)
	var no := Node2D.new()
	no.z_index = 6
	no.position = (alvo.call() as Vector2) - dir * 560.0
	pai.add_child(no)
	Fx._quadro(no, Vector2.ZERO, COMETA, Fx._quad(raio_px * 9.5, raio_px * 8.0), 0.0,
		{"raio": raio_px / Fx.U, "dir": Vector2(dir.x, -dir.y), "atlas": TEX_PEDRA}, 0)
	var tw := no.create_tween()
	var andar := func(k: float):
		var fim: Vector2 = alvo.call()
		no.position = fim - dir * 560.0 * (1.0 - k)
	tw.tween_method(andar, 0.0, 1.0, queda).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		var onde: Vector2 = alvo.call()
		no.queue_free()
		if is_instance_valid(pai):
			ao_bater.call(onde))


## Golfada de lava em arco de `de` até `ate` (chão); ao chegar vira poça.
static func _golfada(pai: Node, de: Vector2, ate: Vector2, alt: float, voo: float, raio_px: float) -> void:
	var q := Fx._quadro(pai, de, GOLFADA, Fx._quad(raio_px * 9.0, raio_px * 9.0), voo,
		{"raio": raio_px / Fx.U}, 6)
	q.mover = func(t: float):
		var k := clampf(t / voo, 0.0, 1.0)
		q.position = de.lerp(ate, k) + Vector2(0, -sin(PI * k) * alt)
		var v := (ate - de) + Vector2(0, -cos(PI * k) * PI * alt)
		(q.material as ShaderMaterial).set_shader_parameter("dir", Vector2(v.x, -v.y).normalized())
	_daqui(pai, voo - 0.02, func():
		Lava.poca(pai, ate, raio_px * 2.4, 2.4, 0.55)
		Fx.labareda(pai, ate, raio_px * 1.2, raio_px * 2.6, 0.45, 0.0))


## Cometa de Magma (mistura de alvo único): o cometa acerta, abre a cratera e esguicha lava.
static func cometa(pai: Node, alvo: Node2D, ao_bater: Callable, queda := 0.55) -> void:
	var ultimo := [alvo.global_position]
	var id := alvo.get_instance_id()   # guarda o número: o alvo pode morrer com a rocha no ar
	var onde := func() -> Vector2:
		if is_instance_id_valid(id):
			ultimo[0] = (instance_from_id(id) as Node2D).global_position
		return ultimo[0]
	Fx.selo_chao(pai, ultimo[0], 80.0, queda + 0.2)
	_cair(pai, onde, 40.0, queda, func(p: Vector2):
		ao_bater.call()
		SpellFx.flash(pai, p + Vector2(0, -30), Color(1, 0.75, 0.35), 3.0, 1.8, 0.45)
		Lava.clima(pai, p, 230.0, 1.8)
		Lava.poca(pai, p, 72.0, 3.0, 0.55)
		Lava.coroa(pai, p, 62.0, 34.0, 2.0, 7)
		Fx.onda(pai, p, 160.0, 0.55, 34.0)
		Fx.labareda(pai, p, 36.0, 92.0, 0.9)
		for i in 5:
			var an := TAU * i / 5.0 + randf() * 0.7
			var fim := p + Vector2(cos(an), sin(an) * 0.5) * randf_range(80.0, 125.0)
			_golfada(pai, p + Vector2(0, -20), fim, randf_range(55.0, 95.0), randf_range(0.45, 0.65), 9.0))


## Erupção (mistura de área): o cometa abre a cratera e um vulcão sobe dela e entra em erupção.
## O impacto acontece em `queda` segundos, junto com o dano. `tremer` recebe (força, duração).
static func erupcao(pai: Node, centro: Vector2, raio_tiles: float, tremer: Callable, queda := 0.6) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var agora := Time.get_ticks_msec()
	_vulcoes = _vulcoes.filter(func(v): return agora - int(v[0]) < int(DUR * 1000.0))
	# já há um vulcão ali (repetição de conjunto) ou dois em pé: só o cometa e a explosão
	var com_vulcao := _vulcoes.size() < 2 and not _vulcoes.any(func(v): return (v[1] as Vector2).distance_to(centro) < 200.0)
	if com_vulcao:
		_vulcoes.append([agora, centro])
	Fx.selo_chao(pai, centro, rx * 0.8, queda + 0.3)
	var no_centro := func() -> Vector2:
		return centro
	_cair(pai, no_centro, 46.0, queda, func(_p: Vector2):
		SpellFx.flash(pai, centro + Vector2(0, -40), Color(1, 0.85, 0.55), 3.6, 2.4, 0.5)
		Lava.clima(pai, centro, rx * 2.2, DUR if com_vulcao else 2.0)
		Lava.poca(pai, centro, rx * 0.75, DUR if com_vulcao else 3.0, 0.55)
		Fx.onda(pai, centro, rx * 1.6, 0.6, 40.0)
		Fx.onda(pai, centro, rx * 1.0, 0.9, 24.0)
		Lava.coroa(pai, centro, rx * 0.6, 48.0, 1.6, 9)
		Fx.labareda(pai, centro, 50.0, 140.0, 0.9)
		if com_vulcao:
			_vulcao(pai, centro, tremer))


static func _vulcao(pai: Node, centro: Vector2, tremer: Callable) -> void:
	tremer.call(5.0, 1.4)
	# o nó fica um pouco à frente do centro: quem está atrás some atrás do cone, quem está à frente passa na frente
	Fx._quadro(pai, centro + Vector2(0, 20), VULCAO, Rect2(-180, -245, 360, 340), DUR,
		{"atlas": TEX_VULCAO, "meia": 0.37, "pe": -20.0 / Fx.U, "dur": DUR}, 0)
	var boca := centro + BOCA
	_daqui(pai, 0.65, func():
		tremer.call(4.0, 2.6)
		Fx._quadro(pai, boca, CINZA, Rect2(-290, -420, 580, 440), 3.8, {"dur": 3.8}, 5)
		Fx._quadro(pai, boca, REPUXO, Rect2(-150, -310, 300, 325), 3.2, {"dur": 3.2}, 5)
		Fx._quadro(pai, boca, CHUVA, Rect2(-330, -330, 660, 500), 3.3, {"dur": 3.3}, 6)
		SpellFx.flash(pai, boca, Color(1, 0.5, 0.15), 3.2, 2.0, 2.6)
		for i in ANEL.size():
			var an: float = ANEL[i]
			var fim := centro + Vector2(cos(an) * 238.0, -sin(an) * 132.0 + 7.0) * randf_range(0.94, 1.08)
			_daqui(pai, i * 0.28, func():
				_golfada(pai, boca, fim, randf_range(105.0, 175.0), randf_range(0.9, 1.2), randf_range(12.0, 17.0))))
