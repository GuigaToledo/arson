extends RefCounted
## Magias de Raio no visual aprovado (prompts/previa-raio-isometrico.html). Só desenho: não mexe em dano.
## Usa o quadro e o círculo do fogo_fx.gd (em violeta). Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const ELO := preload("res://shaders/raio_elo.gdshader")
const MARCA := preload("res://shaders/raio_marca.gdshader")
const ESTALO := preload("res://shaders/raio_estalo.gdshader")
const GAIOLA := preload("res://shaders/raio_gaiola.gdshader")
const QUEDA := preload("res://shaders/raio_queda.gdshader")
const NUVEM := preload("res://shaders/raio_nuvem.gdshader")
const CLIMA := preload("res://shaders/raio_clima.gdshader")
const CORRENTE := preload("res://shaders/raio_corrente.gdshader")
const RASTRO := preload("res://shaders/raio_rastro.gdshader")
const ARDER := preload("res://shaders/raio_arder.gdshader")
const ESCUDO := preload("res://shaders/raio_escudo.gdshader")
const ESTOURO := preload("res://shaders/raio_estouro.gdshader")
const LUZ := Color(0.7, 0.65, 1.0)

static var _marcas: Array = []   # [quando (ms), onde] das marcas recentes (para não empilhar)


static func _semente() -> float:
	return randf() * 90.0


## Descarga entre dois pontos da tela (salto do Chain Lightning).
static func elo(pai: Node, de: Vector2, para: Vector2) -> void:
	var v := para - de
	var area := Rect2(Vector2(minf(0.0, v.x), minf(0.0, v.y)), v.abs()).grow(95.0)
	Fx._quadro(pai, de, ELO, area, 0.42, {"ponta": Vector2(v.x, -v.y) / Fx.U, "dur": 0.42, "semente": _semente()}, 6)


static func marca(pai: Node, pos: Vector2, raio_px: float, dur := 3.0, fogo := false) -> void:
	Fx._quadro(pai, pos, MARCA, Rect2(-raio_px * 1.5, -raio_px * 1.1, raio_px * 3.0, raio_px * 1.8), dur,
		{"raio_m": raio_px / Fx.U, "dur": dur, "semente": _semente(), "com_fogo": fogo}, -3)


static func _estalo(pai: Node, pos: Vector2, escala := 1.0) -> void:
	Fx._quadro(pai, pos, ESTALO, Fx._quad(120.0 * escala, 120.0 * escala), 0.9, {"escala": escala, "semente": _semente()}, 6)


## Golpe de raio num alvo: faíscas no corpo e a marca em brasa no chão.
static func impacto(pai: Node, pos: Vector2, grande := false) -> void:
	var e := 1.35 if grande else 1.0
	_estalo(pai, pos + Vector2(0, -40), e)
	var agora := Time.get_ticks_msec()
	_marcas = _marcas.filter(func(u): return agora - int(u[0]) < 900)
	if _marcas.size() >= 5 or _marcas.any(func(u): return (u[1] as Vector2).distance_to(pos) < 60.0):
		return
	_marcas.append([agora, pos])
	marca(pai, pos, 62.0 * e, 2.6)
	SpellFx.flash(pai, pos + Vector2(0, -40), LUZ, 1.2, 0.8 * e, 0.25)


static func _perto(pai: Node, centro: Vector2, raio_px: float, quantos: int) -> Array:
	var lista := []
	for m in pai.get_tree().get_nodes_in_group("monsters"):
		if not m.dead and ((m.global_position - centro) * Vector2(1, 2)).length() < raio_px:
			lista.append(m)
	return lista.slice(0, quantos)


static func _seguir(q: Node2D, alvo: Node2D, desvio: Vector2) -> void:
	var seguido := [alvo]      # numa lista: o alvo pode morrer antes do desenho
	q.mover = func(_t: float):
		if is_instance_valid(seguido[0]):
			q.global_position = seguido[0].global_position + desvio


## Alvo atingido pegando fogo (só na Corrente e na Tempestade). Visual: não causa dano.
static func _arder(pai: Node, alvo: Node2D, dur: float) -> void:
	var e := clampf(float(alvo.info.get("scale", 1.0)), 0.7, 2.2)
	var q := Fx._quadro(pai, alvo.global_position + Vector2(0, 1), ARDER, Rect2(-90.0 * e, -200.0 * e, 180.0 * e, 220.0 * e), dur,
		{"escala": e, "dur": dur}, 0)
	_seguir(q, alvo, Vector2(0, 1))


## Paralisia: cada alvo da área fica preso numa gaiola de eletricidade do tamanho dele.
static func paralisia(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := maxf(1.0, raio_tiles) * Fx.TILE_RX
	Fx.selo_chao(pai, centro, rx * 0.8, 1.0, true, false, false, false, true)
	marca(pai, centro, rx * 0.95, 3.0)
	var alvos := _perto(pai, centro, rx * 1.15, 5)
	for m in alvos:
		var alt: float = (90.0 * float(m.info.get("scale", 1.0)) + 30.0) / Fx.U
		for frente in [false, true]:
			var lado := alt * Fx.U
			var q := Fx._quadro(pai, m.global_position, GAIOLA, Rect2(-lado, -lado * (2.3 if frente else 1.4), lado * 2.0, lado * (2.6 if frente else 1.7)), 2.6,
				{"alt": alt, "frente": frente, "dur": 2.6}, 4 if frente else -1)
			_seguir(q, m, Vector2.ZERO)
	if alvos.is_empty():
		_estalo(pai, centro + Vector2(0, -30), 1.6)
	SpellFx.flash(pai, centro + Vector2(0, -40), LUZ, 2.0, 1.4, 0.35)


## Corrente Elétrica: feixe em linha, rastro queimado no chão e os alvos pegando fogo.
static func corrente(pai: Node, a: Vector2, b: Vector2) -> void:
	var boca := a + Vector2(0, -46)
	var v := (b + Vector2(0, -36)) - boca
	Fx.selo_em_pe(pai, boca + v.normalized() * 20.0, v.normalized(), 46.0, 1.6, false, false, false, true)
	var area := Rect2(Vector2(minf(0.0, v.x), minf(0.0, v.y)), v.abs()).grow(120.0)
	Fx._quadro(pai, boca, CORRENTE, area, 2.2, {"ponta": Vector2(v.x, -v.y) / Fx.U, "dur": 2.2}, 6)
	var chao := b - a
	var area_chao := Rect2(Vector2(minf(0.0, chao.x), minf(0.0, chao.y)), chao.abs()).grow(90.0)
	Fx._quadro(pai, a, RASTRO, area_chao, 4.0, {"ate": Vector2(chao.x, -chao.y) / Fx.U, "dur": 4.0}, -3)
	var comp := maxf(1.0, chao.length_squared())
	var n := 0
	for m in pai.get_tree().get_nodes_in_group("monsters"):
		if m.dead or n >= 6:
			continue
		var k := clampf((m.global_position - a).dot(chao) / comp, 0.0, 1.0)
		if ((m.global_position - (a + chao * k)) * Vector2(1, 2)).length() < 70.0:
			_arder(pai, m, 2.8)
			n += 1
	SpellFx.flash(pai, a + chao * 0.5 + Vector2(0, -40), LUZ, 2.2, 1.6, 0.4)


## Tempestade de Raios: nuvem, cortina e raios caindo na área, com marcas e fogo.
static func tempestade(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var dur := 4.6
	var e := clampf(rx / 180.0, 0.9, 1.6)
	Fx.selo_chao(pai, centro, rx, 1.0, true, false, false, false, true)
	Fx._quadro(pai, centro, CLIMA, Fx._quad(rx * 2.8, rx * 2.0), dur, {"raio_c": rx * 2.4 / Fx.U, "dur": dur}, -2)
	Fx._quadro(pai, centro, NUVEM, Rect2(-380.0 * e, -300.0 * e, 760.0 * e, 370.0 * e), dur, {"dur": dur, "escala": e}, 5)
	var quantas := 9
	for i in quantas:
		var an := i * 2.399
		var ra := sqrt(fposmod(i * 0.618 + 0.13, 1.0))
		var alvo := centro + Vector2(cos(an) * rx * ra, sin(an) * rx * ra * 0.5)
		var espera := 0.25 + 0.36 * i
		pai.get_tree().create_timer(espera).timeout.connect(func():
			if not is_instance_valid(pai):
				return
			_queda(pai, alvo, 0.0085, float(i))
			marca(pai, alvo, 66.0, 2.8, true))
	pai.get_tree().create_timer(dur - 0.7).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		for i in 3:
			_queda(pai, centro + Vector2((i - 1) * 36.0, (i % 2) * 14.0 - 6.0), 0.012, 83.0 + i * 8.0)
		marca(pai, centro, rx * 0.9, 3.2, true)
		SpellFx.flash(pai, centro + Vector2(0, -60), Color(0.85, 0.82, 1.0), 2.4, 2.0, 0.4))
	pai.get_tree().create_timer(0.5).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		for m in _perto(pai, centro, rx * 1.1, 6):
			_arder(pai, m, 3.6))


static func _queda(pai: Node, pos: Vector2, largura: float, semente: float) -> void:
	var desvio := (fposmod(semente * 0.37, 1.0) - 0.5) * 0.4
	Fx._quadro(pai, pos, QUEDA, Rect2(-190, -390, 380, 460), 0.9,
		{"largura": largura, "desvio": desvio, "semente": semente}, 6)
	_estalo(pai, pos + Vector2(0, -6), 1.0)


## Escudo Elétrico: gaiola e descargas enquanto o escudo existe; quando ele acaba, raios para todos os lados.
static func escudo_estado(dono: Node2D, ativo: bool) -> void:
	var atual: Array = dono.get_meta("raio_cupula") if dono.has_meta("raio_cupula") else []
	if ativo:
		if not atual.is_empty() and is_instance_valid(atual[0]):
			return
		var tras := Fx._quadro(null, Vector2(0, -46), ESCUDO, Fx._quad(120, 120), 0.0, {"frente": false}, -1)
		var frente := Fx._quadro(null, Vector2(0, -46), ESCUDO, Fx._quad(200, 160), 0.0, {"frente": true}, 4)
		for q in [tras, frente]:
			dono.add_child(q)
		dono.set_meta("raio_cupula", [tras, frente])
		Fx.acalma([tras, frente], 0.35)
		Fx.selo_chao(dono.get_parent(), dono.global_position, 74.0, 0.9, true, false, false, false, true)
	elif dono.has_meta("raio_cupula"):
		dono.remove_meta("raio_cupula")
		for q in atual:
			if is_instance_valid(q):
				q.queue_free()
		var pai := dono.get_parent()
		if pai == null:
			return
		var p := dono.global_position
		marca(pai, p, 190.0, 3.0)
		Fx._quadro(pai, p + Vector2(0, -44), ESTOURO, Fx._quad(330, 300), 0.9, {}, 6)
		SpellFx.flash(pai, p + Vector2(0, -40), LUZ, 2.6, 1.8, 0.4)
