extends RefCounted
## Magias de Vento no visual aprovado (prompts/previa-vento-isometrico.html). Só desenho: não mexe em dano.
## Usa o quadro e o círculo do fogo_fx.gd (em cinza esverdeado). Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const LAMINA := preload("res://shaders/vento_lamina.gdshader")
const GOLPE := preload("res://shaders/vento_golpe.gdshader")
const CHAO := preload("res://shaders/vento_chao.gdshader")
const ESFERA := preload("res://shaders/vento_esfera.gdshader")
const ESTOURO := preload("res://shaders/vento_estouro.gdshader")
const CONE := preload("res://shaders/vento_cone.gdshader")
const ESCUDO := preload("res://shaders/vento_escudo.gdshader")
const FUNIL := preload("res://shaders/vento_funil.gdshader")
const LUZ := Color(0.75, 0.92, 0.85)

static var _ultimos: Array = []   # [quando (ms), onde] dos impactos completos recentes


static func chao(pai: Node, pos: Vector2, raio_px: float, dur: float, giro := 7.0) -> void:
	Fx._quadro(pai, pos, CHAO, Fx._quad(raio_px * 1.6, raio_px * 0.9), dur, {"raio": raio_px / Fx.U, "dur": dur, "giro": giro}, -3)


static func golpe(pai: Node, pos: Vector2, dir: Vector2, escala := 1.0, cortes := true) -> void:
	Fx._quadro(pai, pos, GOLPE, Fx._quad(190.0 * escala, 170.0 * escala), 1.3,
		{"dir": Vector2(dir.x, -dir.y), "escala": escala, "cortes": cortes}, 5)


## Projétil da Lâmina: filho do nó que voa. A cauda cresce em cauda().
static func lamina(pai: Node2D, rumo: Vector2, grande := false) -> Node2D:
	var e := 1.3 if grande else 1.0
	return Fx._quadro(pai, Vector2.ZERO, LAMINA, Fx._quad(190.0 * e, 190.0 * e), 0.0,
		{"dir": Vector2(rumo.x, -rumo.y), "cauda": 0.02, "escala": e}, 0)


static func cauda(q: Node2D, andou_px: float) -> void:
	(q.material as ShaderMaterial).set_shader_parameter("cauda", clampf(andou_px / Fx.U, 0.02, 0.34))


## Impacto da Lâmina. Golpes em rajada no mesmo lugar ganham só o sopro pequeno.
static func explosao(pai: Node, pos: Vector2, grande := false) -> void:
	var e := 1.3 if grande else 1.0
	var agora := Time.get_ticks_msec()
	_ultimos = _ultimos.filter(func(u): return agora - int(u[0]) < 700)
	if _ultimos.size() >= 3 or _ultimos.any(func(u): return (u[1] as Vector2).distance_to(pos) < 110.0):
		golpe(pai, pos + Vector2(0, -40), Vector2.RIGHT, 0.55 * e, false)
		return
	_ultimos.append([agora, pos])
	chao(pai, pos, 80.0 * e, 1.4, 5.0)
	golpe(pai, pos + Vector2(0, -44), Vector2(0.9, -0.45).normalized(), e)
	SpellFx.flash(pai, pos + Vector2(0, -40), LUZ, 1.2, 0.8 * e, 0.35)


## Rajada: uma esfera de ar se junta em volta de cada alvo (do tamanho dele) e estoura.
static func rajada(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := maxf(1.0, raio_tiles) * Fx.TILE_RX
	var estoura := 0.45   # o empurrão do jogo é imediato: a esfera junta rápido
	Fx.selo_chao(pai, centro, rx * 0.75, 1.0, true, false, false, true)
	chao(pai, centro, rx, 2.4)
	var alvos := []
	for m in pai.get_tree().get_nodes_in_group("monsters"):
		if not m.dead and ((m.global_position - centro) * Vector2(1, 2)).length() < rx * 1.15:
			alvos.append(m)
	alvos = alvos.slice(0, 5)
	if alvos.is_empty():
		_esfera(pai, centro, 120.0, estoura, null)
	for m in alvos:
		_esfera(pai, m.global_position, 90.0 * float(m.info.get("scale", 1.0)) + 20.0, estoura, m)
	pai.get_tree().create_timer(estoura).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		for frente in [false, true]:
			Fx._quadro(pai, centro + Vector2(0, 1.0 if frente else -1.0), ESTOURO, Rect2(-rx * 2.2, -rx * 1.7, rx * 4.4, rx * 2.6), 1.6,
				{"frente": frente}, 0)
		SpellFx.flash(pai, centro + Vector2(0, -40), LUZ, 1.6, 1.2, 0.4))


## Esfera em volta de um alvo de `alt` pixels: metade atrás e metade na frente, seguindo o alvo.
static func _esfera(pai: Node, pos: Vector2, alt: float, estoura: float, alvo: Node2D) -> void:
	var raio := alt * 0.62
	var meio := Vector2(0, -alt * 0.48)
	for frente in [false, true]:
		var q := Fx._quadro(pai, pos + meio, ESFERA, Fx._quad(raio * 2.3, raio * 2.3), estoura + 1.0,
			{"raio": raio / Fx.U, "frente": frente, "estoura": estoura}, 4 if frente else -1)
		if alvo != null:
			var seguido := [alvo]      # numa lista: o alvo pode morrer antes do desenho
			q.mover = func(_t: float):
				if is_instance_valid(seguido[0]):
					q.global_position = seguido[0].global_position + meio


## Vendaval: túnel de anéis até a ponta do cone; o último anel passa atrás dos alvos.
static func vendaval(pai: Node, pos: Vector2, dir: Vector2, comprimento_px: float) -> void:
	var v := Vector2(dir.x, dir.y * 0.55) * comprimento_px
	var rumo := v.normalized()
	var boca := pos + Vector2(0, -46) + rumo * 22.0
	var lado := v.length() + 150.0
	var params := {"rumo": Vector2(rumo.x, -rumo.y), "comp": v.length() / Fx.U, "dur": 2.4}
	Fx.selo_em_pe(pai, boca, rumo, 46.0, 1.8, false, false, true)
	var longe := params.duplicate()
	longe["so_longe"] = true
	Fx._quadro(pai, boca, CONE, Fx._quad(lado, lado), 2.4, longe, -1)
	Fx._quadro(pai, boca, CONE, Fx._quad(lado, lado), 2.4, params, 5)
	for i in 3:
		var f := 0.3 + 0.3 * i
		chao(pai, pos + v * f, 30.0 + 45.0 * f, 2.2, 4.0 + i)


## Tornado: funil em duas metades (quem está atrás do centro fica atrás dele).
static func tornado(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var dur := 3.4
	var e := clampf(rx / 180.0, 0.9, 1.5)
	Fx.selo_chao(pai, centro, rx, 1.0, true, false, false, true)
	chao(pai, centro, rx * 1.15, dur + 0.4, 6.0)
	for frente in [false, true]:
		Fx._quadro(pai, centro + Vector2(0, 1.0 if frente else -1.0), FUNIL, Rect2(-230.0 * e, -290.0 * e, 460.0 * e, 340.0 * e), dur,
			{"frente": frente, "dur": dur, "raio_base": e}, 0)
	pai.get_tree().create_timer(dur - 0.3).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		golpe(pai, centro + Vector2(0, -70), Vector2.RIGHT, 1.5, false)
		SpellFx.flash(pai, centro + Vector2(0, -60), LUZ, 1.6, 1.4, 0.4))


## Escudo de Vento: esfera e aros enquanto o escudo existe; quando ele acaba, estoura para fora.
static func escudo_estado(dono: Node2D, ativo: bool) -> void:
	var atual: Array = dono.get_meta("vento_cupula") if dono.has_meta("vento_cupula") else []
	if ativo:
		if not atual.is_empty() and is_instance_valid(atual[0]):
			return
		var tras := Fx._quadro(null, Vector2(0, -44), ESCUDO, Fx._quad(115, 115), 0.0, {"frente": false}, -1)
		var frente := Fx._quadro(null, Vector2(0, -44), ESCUDO, Fx._quad(115, 115), 0.0, {"frente": true}, 4)
		for q in [tras, frente]:
			dono.add_child(q)
		dono.set_meta("vento_cupula", [tras, frente])
		Fx.acalma([tras, frente], 0.32)
		Fx.selo_chao(dono.get_parent(), dono.global_position, 74.0, 0.9, true, false, false, true)
	elif dono.has_meta("vento_cupula"):
		dono.remove_meta("vento_cupula")
		for q in atual:
			if is_instance_valid(q):
				q.queue_free()
		var pai := dono.get_parent()
		if pai == null:
			return
		var p := dono.global_position
		chao(pai, p, 190.0, 1.8, 9.0)
		for f in [false, true]:
			Fx._quadro(pai, p + Vector2(0, 1.0 if f else -1.0), ESTOURO, Rect2(-320, -260, 640, 390), 1.6, {"frente": f}, 0)
		golpe(pai, p + Vector2(0, -44), Vector2.RIGHT, 1.3, false)
		golpe(pai, p + Vector2(0, -44), Vector2.LEFT, 1.3, false)
		SpellFx.flash(pai, p + Vector2(0, -40), LUZ, 1.6, 1.4, 0.45)
