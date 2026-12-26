extends RefCounted
## Magias de Fogo no visual aprovado (prompts/previa-fogo-isometrico.html). Só desenho: não mexe em dano.
## Cada efeito é um quadro com shader (godot/shaders/fogo_*.gdshader). Sem class_name: use preload.

const ESFERA := preload("res://shaders/fogo_esfera.gdshader")
const MASSA := preload("res://shaders/fogo_massa.gdshader")
const ANEL := preload("res://shaders/fogo_anel.gdshader")
const SELO := preload("res://shaders/fogo_selo.gdshader")
const SOPRO := preload("res://shaders/fogo_sopro.gdshader")
const CUPULA := preload("res://shaders/fogo_cupula.gdshader")
const METEORO := preload("res://shaders/fogo_meteoro.gdshader")
const MARCA := preload("res://shaders/fogo_marca.gdshader")
const TEX_SELO := preload("res://assets/vf/magia/selo_fogo.png")
const TEX_HALO := preload("res://assets/vf/magia/selo_fogo_halo.png")
const TEX_AGUA := preload("res://assets/vf/magia/selo_agua.png")
const TEX_AGUA_HALO := preload("res://assets/vf/magia/selo_agua_halo.png")
const TEX_GELO := preload("res://assets/vf/magia/selo_gelo.png")
const TEX_GELO_HALO := preload("res://assets/vf/magia/selo_gelo_halo.png")
const TEX_VENTO := preload("res://assets/vf/magia/selo_vento.png")
const TEX_VENTO_HALO := preload("res://assets/vf/magia/selo_vento_halo.png")
const TEX_RAIO := preload("res://assets/vf/magia/selo_raio.png")
const TEX_RAIO_HALO := preload("res://assets/vf/magia/selo_raio_halo.png")

const U := 330.0            # pixels por unidade do shader
const TILE_RX := 90.5       # raio de 1 quadrado na tela (losango 128x64)


## Quadro com shader que anda no tempo e some sozinho (dur <= 0: fica até ser liberado).
class Quadro:
	extends Node2D
	var area := Rect2(-50, -50, 100, 100)
	var dur := 1.0
	var t := 0.0
	var entra := 0.0         # tempo para aparecer (uniform "forca")
	var sai := 0.0           # tempo para sumir
	var usa_forca := false
	var mover := Callable()  # chamada a cada quadro com o tempo

	func _ready() -> void:
		(material as ShaderMaterial).set_shader_parameter("t", t)
		_forca()

	func _process(delta: float) -> void:
		t += delta
		if dur > 0.0 and t >= dur:
			queue_free()
			return
		(material as ShaderMaterial).set_shader_parameter("t", t)
		_forca()
		if mover.is_valid():
			mover.call(t)

	func _forca() -> void:
		if not usa_forca:
			return
		var f := 1.0
		if entra > 0.0:
			f = minf(f, t / entra)
		if sai > 0.0 and dur > 0.0:
			f = minf(f, (dur - t) / sai)
		(material as ShaderMaterial).set_shader_parameter("forca", clampf(f, 0.0, 1.0))

	func _draw() -> void:
		draw_rect(area, Color.WHITE)


static func _quadro(pai: Node, pos: Vector2, sombreador: Shader, area: Rect2, dur: float, params := {}, z := 5) -> Quadro:
	var q := Quadro.new()
	var m := ShaderMaterial.new()
	m.shader = sombreador
	m.set_shader_parameter("u", U)
	for k in params:
		m.set_shader_parameter(k, params[k])
	q.material = m
	q.area = area
	q.dur = dur
	q.position = pos
	q.z_index = z
	if pai != null:
		pai.add_child(q)
	return q


static func _quad(rx: float, ry: float) -> Rect2:
	return Rect2(-rx, -ry, rx * 2.0, ry * 2.0)


## Plano do círculo em pé, virado para a direção `dir` (tela, y para baixo).
static func _plano_em_pe(dir: Vector2) -> Vector4:
	var g := Vector2(dir.x, -dir.y * 2.0).normalized()      # direção no chão, y para cima
	var lado := Vector2(-g.y, g.x * 0.5)
	var det := lado.x * 0.866
	det = minf(det, -0.12) if det < 0.0 else maxf(det, 0.12)
	return Vector4(0.866 / det, -lado.y / det, 0.0, lado.x / det)


## Círculo em pé na frente do cajado. Fica por cima da magia, que parece sair de dentro dele.
static func selo_em_pe(pai: Node, pos: Vector2, dir: Vector2, raio_px := 46.0, dur := 0.6, azul := false, gelo := false, vento := false, raio := false) -> void:
	var r := raio_px / U
	var q := _quadro(pai, pos, SELO, _quad(raio_px * 1.7, raio_px * 1.7), dur,
		{"violeta": raio, "cinza": vento, "selo": TEX_RAIO if raio else TEX_VENTO if vento else TEX_GELO if gelo else TEX_AGUA if azul else TEX_SELO, "halo": TEX_RAIO_HALO if raio else TEX_VENTO_HALO if vento else TEX_GELO_HALO if gelo else TEX_AGUA_HALO if azul else TEX_HALO, "plano": _plano_em_pe(dir), "raio": r, "azul": azul}, 7)
	q.usa_forca = true
	q.entra = 0.08
	q.sai = dur * 0.4


## Círculo deitado no chão.
static func selo_chao(pai: Node, pos: Vector2, raio_px: float, dur: float, colunas := true, azul := false, gelo := false, vento := false, raio := false) -> void:
	var q := _quadro(pai, pos, SELO, Rect2(-raio_px * 1.4, -raio_px * 1.1, raio_px * 2.8, raio_px * 1.9), dur,
		{"violeta": raio, "cinza": vento, "selo": TEX_RAIO if raio else TEX_VENTO if vento else TEX_GELO if gelo else TEX_AGUA if azul else TEX_SELO, "halo": TEX_RAIO_HALO if raio else TEX_VENTO_HALO if vento else TEX_GELO_HALO if gelo else TEX_AGUA_HALO if azul else TEX_HALO, "azul": azul, "plano": Vector4(1, 0, 0, 2), "raio": raio_px / U, "colunas": colunas}, -3)
	q.usa_forca = true
	q.entra = 0.25
	q.sai = minf(0.6, dur * 0.3)


static func esfera(pai: Node, raio_px: float, dir: Vector2) -> Quadro:
	return _quadro(pai, Vector2.ZERO, ESFERA, _quad(raio_px * 3.0, raio_px * 3.0), 0.0,
		{"raio": raio_px / U, "dir": Vector2(dir.x, -dir.y)}, 0)


static func labareda(pai: Node, pos: Vector2, larg_px: float, alt_px: float, dur: float, fumaca := 1.0, z := 5) -> void:
	_quadro(pai, pos, MASSA, Rect2(-larg_px * 1.9, -alt_px * 2.0, larg_px * 3.8, alt_px * 2.4), dur,
		{"larg": larg_px / U, "alt": alt_px / U, "dur": dur, "fumaca": fumaca}, z)


static func onda(pai: Node, pos: Vector2, raio_px: float, dur := 0.55, grossura_px := 26.0) -> void:
	_quadro(pai, pos, ANEL, _quad(raio_px * 1.25, raio_px * 0.7), dur,
		{"raio": raio_px / U, "dur": dur, "grossura": grossura_px / U}, -2)


## Impacto da Bola de Fogo.
static func explosao(pai: Node, pos: Vector2, grande := false) -> void:
	var e := 1.5 if grande else 1.0
	onda(pai, pos, 110.0 * e, 0.45)
	labareda(pai, pos, 42.0 * e, 68.0 * e, 0.8)
	SpellFx.flash(pai, pos + Vector2(0, -30), Color(1, 0.55, 0.2), 2.4, 1.2 * e, 0.5)


## Marca Ardente: o círculo aparece só no lançamento; um projétil voa e grava o símbolo no alvo.
static func marca(pai: Node, de: Vector2, centro: Vector2, alvos: Array) -> void:
	var boca := de + Vector2(0, -46)
	var fim := centro + Vector2(0, -44)
	var dir := (fim - boca).normalized()
	selo_em_pe(pai, boca + dir * 20.0, dir, 38.0, 0.55)
	var voo := clampf(boca.distance_to(fim) / 800.0, 0.08, 0.35)
	var p := Node2D.new()
	p.z_index = 6
	p.position = boca
	pai.add_child(p)
	esfera(p, 13.0, dir)
	var tw := p.create_tween()
	tw.tween_property(p, "position", fim, voo)
	tw.tween_callback(func():
		var presos := alvos.filter(func(a): return is_instance_valid(a))
		if presos.is_empty():
			_simbolo(pai, fim, 1.0)
		else:
			for i in mini(presos.size(), 8):
				var a: Node2D = presos[i]
				var q := _simbolo(pai, a.global_position + Vector2(0, -44), 1.0 if i == 0 else 0.0)
				var seguido := [a]      # numa lista: o alvo pode morrer antes do desenho
				q.mover = func(_t: float):
					if is_instance_valid(seguido[0]):
						q.global_position = seguido[0].global_position + Vector2(0, -44)
		p.queue_free())


static func _simbolo(pai: Node, pos: Vector2, corte: float) -> Quadro:
	return _quadro(pai, pos, MARCA, _quad(210, 210) if corte > 0.0 else _quad(60, 60), 3.0,
		{"dur": 3.0, "corte_forca": corte * 0.85}, 6)


## Sopro de Chamas: cone saindo do meio do círculo.
static func sopro(pai: Node, pos: Vector2, dir: Vector2, comprimento_px: float, meio_ang: float) -> void:
	var d := Vector2(dir.x, dir.y * 0.55).normalized()
	var boca := pos + Vector2(0, -46) + d * 22.0
	var comp := comprimento_px * Vector2(dir.x, dir.y * 0.55).length()
	var meia := minf(comp * tan(minf(meio_ang, 1.0)) * 0.55, 110.0)
	var lado := comp + meia * 2.0 + 40.0
	_quadro(pai, boca, SOPRO, _quad(lado, lado), 1.0,
		{"dir": Vector2(d.x, -d.y), "comp": comp / U, "abertura": meia / U, "dur": 1.0}, 5)
	selo_em_pe(pai, boca, d, 42.0, 1.0)
	SpellFx.flash(pai, boca + d * comp * 0.6, Color(1, 0.5, 0.15), 2.2, 1.6, 0.9)


## Chuva de Fogo: círculo na área e meteoros caindo dentro dela.
static func chuva(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var rx := raio_tiles * TILE_RX
	selo_chao(pai, centro, rx, 2.2)
	var quantos := clampi(int(6 + raio_tiles * 3.0), 8, 14)
	for i in quantos:
		var an := randf() * TAU
		var ra := sqrt(randf()) * 0.9
		var alvo := centro + Vector2(cos(an) * rx * ra, sin(an) * rx * ra * 0.5)
		var espera := 0.15 + 1.25 * float(i) / quantos
		pai.get_tree().create_timer(espera).timeout.connect(func():
			if is_instance_valid(pai):
				_meteoro(pai, alvo, 11.0 if i % 4 else 16.0))
	# o primeiro grande cai junto com o dano (0,6 s)
	_meteoro(pai, centro, 24.0, 0.6)


static func _meteoro(pai: Node, alvo: Vector2, raio_px: float, queda := 0.45) -> void:
	var dir := Vector2(0.287, 0.958)
	var de := alvo - dir * 430.0
	var lado := raio_px * 13.0
	var q := _quadro(pai, de, METEORO, _quad(lado, lado), queda + 0.02,
		{"dir": Vector2(dir.x, -dir.y), "raio": raio_px / U}, 6)
	q.mover = func(t: float):
		q.position = de.lerp(alvo, clampf(t / queda, 0.0, 1.0))
	pai.get_tree().create_timer(queda).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		var e := raio_px / 14.0
		onda(pai, alvo, 55.0 * e, 0.4, 14.0 * e)
		labareda(pai, alvo, 24.0 * e, 38.0 * e, 0.75))


## Escudo de Chamas: cria a cúpula enquanto o escudo existe; quando ele acaba, explode.
static func escudo_estado(dono: Node2D, ativo: bool) -> void:
	var atual = dono.get_meta("fogo_cupula") if dono.has_meta("fogo_cupula") else null
	if ativo:
		if atual != null and is_instance_valid(atual):
			return
		var r := 62.0
		var q := _quadro(null, Vector2(0, -44), CUPULA, _quad(r * 1.8, r * 1.8), 0.0, {"raio": r / U}, 4)
		dono.add_child(q)
		dono.set_meta("fogo_cupula", q)
		selo_chao(dono.get_parent(), dono.global_position, 70.0, 0.9)
	elif atual != null:
		dono.remove_meta("fogo_cupula")
		if is_instance_valid(atual):
			atual.queue_free()
		var pai := dono.get_parent()
		if pai == null:
			return
		var p := dono.global_position
		onda(pai, p, 230.0, 0.7, 34.0)
		SpellFx.flash(pai, p + Vector2(0, -40), Color(1, 0.6, 0.2), 3.0, 1.8, 0.5)
		for i in 8:
			var an := TAU * i / 8.0 + 0.3
			var fim := p + Vector2(cos(an), sin(an) * 0.5) * 170.0 + Vector2(0, -20)
			var c := Node2D.new()
			c.position = p + Vector2(0, -44)
			c.z_index = 5
			pai.add_child(c)
			esfera(c, 9.0, (fim - c.position).normalized())
			var tw := c.create_tween()
			tw.tween_property(c, "position", fim, 0.45)
			tw.tween_callback(c.queue_free)


## O escudo de mana fica ligado o tempo todo: aparece forte e depois fica leve, para não esconder o personagem.
static func acalma(quadros: Array, ate: float) -> void:
	for q: CanvasItem in quadros:
		var tw := q.create_tween()
		tw.tween_interval(0.7)
		tw.tween_method(func(v: float): (q.material as ShaderMaterial).set_shader_parameter("calma", v), 1.0, ate, 0.9)
