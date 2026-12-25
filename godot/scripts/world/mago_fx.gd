extends RefCounted
## O que se vê do Mago Esqueleto (game/mago_esqueleto.gd): o crânio em chamas verdes, a explosão, o crânio novo que chega,
## o veneno no corpo do envenenado e a morte dele, que espalha o veneno. Só desenho; as regras ficam em mago_esqueleto.gd e veneno.gd.
## Sem class_name: use preload.

const Necro := preload("res://scripts/world/necro_magias_fx.gd")
const Rei := preload("res://scripts/world/rei_fx.gd")
const Aju := Rei.Aju
const Aux := Necro.Aux
const U := Rei.U
const TOPO := Rei.TOPO
const PISO := Rei.PISO
const VERDE := Color(0.45, 1.0, 0.22)


class Cena:
	extends Necro.Cena

	func brilho(x: float, y: float, r: float, f: float) -> void:
		poe(46, PISO, x, y, r, r * 0.5, f)

	func chama(x: float, y: float, z: float, w: float, h_: float, a: float, s: float) -> void:
		poe(40, z, x, y + h_ * 0.75, w, h_, a, s)


## Um crânio: sai da mão do mago, persegue o alvo e explode nele. chegou(lugar no mundo).
class Cranio:
	extends Cena
	var alvo: Node2D
	var de := Vector2.ZERO         # de onde sai, no mundo
	var alto := 60.0               # altura da mão, em pixels, acima do chão
	var ate := Vector2.ZERO        # sem alvo, vai para cá
	var raio := 1.3
	var chegou := Callable()
	var lado := 1.0
	var _voo := 0.6
	var _fim := Vector2(0.5, 0.2)
	var _fim_y := 0.0
	var _hit := -1.0

	func montar() -> void:
		var longe := (Iso.to_grid(alvo.global_position) if is_instance_valid(alvo) else Iso.to_grid(ate)).distance_to(Iso.to_grid(global_position))
		_voo = clampf(longe / 11.0, 0.32, 0.95)
		dur = _voo + 2.2

	func _mira() -> void:
		var p := rel(alvo.global_position) if is_instance_valid(alvo) else rel(ate)
		_fim_y = p.y
		_fim = p + Vector2(0, 0.215 * (Aux.altura(alvo) if is_instance_valid(alvo) else 1.0))

	func _pos(tt: float) -> Vector3:
		var u := Aju.lim(tt, 0.0, _voo)
		var e := u * (0.62 + 0.38 * u)
		var o := rel(de)
		var w := sin(e * PI)
		var arco := 0.05 + 0.10 * _voo
		var perp := Vector2(-(_fim - o).y, (_fim - o).x).normalized() * lado
		var p := o.lerp(_fim, e) + Vector2(0, arco * w) + perp * 0.05 * w
		return Vector3(p.x, p.y + 0.012 * sin(tt * 13.0) * w, lerpf(o.y - alto / U, _fim_y, e))

	func quadro() -> void:
		if _hit < 0.0:
			_mira()
			if t >= _voo:
				_hit = t
				treme(1.0, 0.16)
				if chegou.is_valid():
					chegou.call(global_position + Vector2(_fim.x, -_fim_y) * U)
		if _hit < 0.0:
			var p := _pos(t)
			var p2 := _pos(t + 0.02)
			var v := Vector2(p2.x - p.x, p2.y - p.y)
			var an := v.angle()
			var nas := 0.4 + 0.6 * Aju.lim(t, 0.0, 0.12)
			poe(44, p.z - 0.020, p.x - cos(an) * 0.135 * nas, p.y - sin(an) * 0.135 * nas, 0.165 * nas, 0.080 * nas, 1.0, lado * 3.1 + 4.0, 0.0, 0.0, an)
			for j in 4:
				chama(p.x - cos(an) * 0.016 + (j - 1.5) * 0.019, p.y - 0.006, p.z - 0.0212, 0.040, 0.092 * (1.0 - 0.22 * absf(j - 1.5)), 0.85 * nas, j * 5 + 1)
			folha("cranio_verde", posmod(roundi((atan2(v.y * 1.2, v.x) + PI / 2.0) / TAU * 16.0), 16), 0, p.z - 0.022, p.x, p.y, 0.00122, 1.0, 0.0, 0.0, 0.0, 0.14 * sin(t * 15.0))
			for j in 3:      # por cima, línguas baixas que lambem o osso
				poe(48, p.z - 0.023, p.x - cos(an) * 0.03 + (j - 1) * 0.026, p.y - 0.012 + 0.010 * (j % 2), 0.028, 0.046, 0.55 * nas, j * 7 + 3)
			brilho(p.x, p.z, 0.34, 0.75)
			poe(3, PISO, p.x, p.z, 0.045, 0.022, 0.40, 1.0)
			return
		var w := t - _hit
		var X := _fim.x
		var Z := _fim.y
		if w < 0.85:
			poe(41, _fim_y - 0.05, X, Z, 0.30, 0.30, 1.0, lado * 3.0 + 5.0, w / 0.85)
		if w > 0.05 and w < 0.75:
			poe(41, _fim_y - 0.055, X + 0.06 * lado, Z - 0.05, 0.19, 0.19, 1.0, 9.0, (w - 0.05) / 0.70)
		if w < 0.5:
			poe(47, PISO, X, _fim_y, raio * 0.30, raio * 0.15, 1.0 - w / 0.5, 2.0, 1.0 - pow(1.0 - w / 0.5, 2.0))
		if w < 2.1:
			poe(45, PISO, X, _fim_y, raio * 0.26, raio * 0.135, 0.85, lado * 2.0 + 6.0, w / 2.1)
		ossada(X, _fim_y, Z - _fim_y, w, 8, 0.80, 7.0 + lado, 0.00058, false)
		poeira(X, _fim_y, w, 4, 0.14, 3.0, 0.40)
		brilho(X, _fim_y, 0.70, 1.7 * exp(-w * 4.2))


## O crânio novo chega no pescoço: o fogo verde se junta ali e some. Filha do próprio mago (anda com ele).
class Volta:
	extends Cena

	func montar() -> void:
		dur = 0.62

	func quadro() -> void:
		poe(42, TOPO, 0.0, 0.0, 0.165, 0.165, 1.0, 5.0, t / dur)
		if t > 0.42:
			var w := (t - 0.42) / 0.20
			for i in 7:
				var an := i / 7.0 * TAU + 0.4
				chama(cos(an) * 0.05 * (1.0 + w), sin(an) * 0.03 * (1.0 + w) - 0.02, TOPO, 0.022, 0.050, 1.0 - w, i * 3)


## O mago rompe do chão, ou cai desfeito, numa língua de fogo verde.
class Coluna:
	extends Cena
	var cai := false

	func montar() -> void:
		dur = 2.0

	func quadro() -> void:
		var f := Aju.lim(t, 0.0, 0.12) * (1.0 - Aju.lim(t, 0.45, 1.05))
		for i in 7:
			var x := (Aju.h(i, 2.0) - 0.5) * 0.24
			var y := (Aju.h(i, 5.0) - 0.5) * 0.10
			chama(x, y, y, 0.055, (0.13 + 0.12 * Aju.h(i, 8.0)) * (0.6 + 0.4 * f), f, i * 4)
		if t < 0.6:
			poe(47, PISO, 0, 0, 0.34, 0.17, 1.0 - t / 0.6, 4.0, 1.0 - pow(1.0 - t / 0.6, 2.0))
		terra(0, 0, t, 10, 0.8, 3.0)
		poeira(0, 0, t, 6, 0.16, 5.0, 0.55)
		brilho(0, 0, 0.6, 1.2 * f)
		if cai:
			ossada(0, 0, 0.22, t, 13, 0.75, 21.0, 0.00072, false)


## Vapores em volta de quem está envenenado: um desenho só por criatura. Filha dela.
class Vapor:
	extends Node2D
	var _k := 0.0
	var _sai := false
	var alt := 1.0
	var _s := randf() * 31.0

	func _ready() -> void:
		material = Aju.peca(43)
		z_as_relative = true

	func sair() -> void:
		_sai = true

	func _process(delta: float) -> void:
		var antes := _k
		_k = move_toward(_k, 0.0 if _sai else 1.0, delta * 2.5)
		if _sai and _k <= 0.0:
			queue_free()
		elif antes != _k:
			queue_redraw()

	func _draw() -> void:
		var w := 0.20 * U * (0.75 + 0.25 * alt)
		var h_ := 0.44 * U * (0.35 + 0.65 * alt)
		draw_texture_rect(Necro.Cova.Aj._textura(), Rect2(-w, -h_ + 8.0, w * 2.0, h_), false, Color(0.85 * _k, 0.0, _s / 32.0, 0.5))


## O envenenado morre: incha de verde, estoura, e o veneno salta para os que estão perto.
class Estouro:
	extends Cena
	const SALTO := 0.38
	var para: Array = []           # criaturas que vão ser contaminadas
	var raio := 2.4
	var altura := 1.0

	func montar() -> void:
		dur = 3.2

	func quadro() -> void:
		var z := 0.17 * altura
		if t < 1.0:
			poe(41, -0.05, 0, z, 0.40 * (0.7 + 0.3 * altura), 0.40 * (0.7 + 0.3 * altura), 1.0, 11.0, t)
		if t > 0.06 and t < 0.9:
			for i in 3:
				poe(41, -0.055, (i - 1) * 0.12, z + 0.05 * (i % 2), 0.20, 0.20, 1.0, i * 7 + 2, (t - 0.06) / 0.84)
		if t < 0.6:
			poe(47, PISO, 0, 0, raio * 0.26, raio * 0.13, 1.0 - t / 0.6, 7.0, 1.0 - pow(1.0 - t / 0.6, 2.0))
		poe(45, PISO, 0, 0, raio * 0.25, raio * 0.13, 1.0, 13.0, t / dur)
		if t < 1.6:
			for i in 4:
				var y := (Aju.h(i, 3.0) - 0.5) * 0.10
				poe(45, y, (Aju.h(i, 1.0) - 0.5) * 0.36, 0.06 + y + 0.10 * t, 0.15, 0.095, 0.7 * (1.0 - t / 1.6), i * 5 + 1, t / 1.6)
		respingo(0, 0, z, t, 12, 0.9, 6.0)
		brilho(0, 0, 0.85, 1.8 * exp(-t * 3.6))
		var u := t / SALTO
		if u >= 1.0:
			return
		for i in para.size():
			if not is_instance_valid(para[i]):
				continue
			var f := rel(para[i].global_position) + Vector2(0, 0.18)
			var p := Vector2(0, z).lerp(f, u) + Vector2(0, 0.13 * sin(u * PI))
			var q := Vector2(0, z).lerp(f, u + 0.05) + Vector2(0, 0.13 * sin((u + 0.05) * PI))
			var an := (q - p).angle()
			poe(44, TOPO, p.x - cos(an) * 0.07, p.y - sin(an) * 0.07, 0.10, 0.045, 1.0, i * 4, 0.0, 0.0, an)


static func cranio(pai: Node, de: Vector2, alto: float, alvo: Node2D, ate: Vector2, raio: float, lado: float, chegou := Callable()) -> Cranio:
	var c := Cranio.new()
	c.alvo = alvo
	c.ate = ate
	c.de = de
	c.alto = alto
	c.raio = raio
	c.lado = lado
	c.chegou = chegou
	c.position = de + Vector2(0, alto)
	pai.add_child(c)
	return c


static func volta(mago: Node2D, pescoco: Vector2) -> void:
	var c := Volta.new()
	c.ordena = false
	c.position = pescoco
	mago.add_child(c)


static func coluna(pai: Node, onde: Vector2, cai := false) -> void:
	var c := Coluna.new()
	c.cai = cai
	c.position = onde
	pai.add_child(c)


static func estouro(pai: Node, onde: Vector2, para: Array, raio: float, altura := 1.0) -> void:
	var c := Estouro.new()
	c.para = para
	c.raio = raio
	c.altura = altura
	c.position = onde
	pai.add_child(c)


## Põe ou tira os vapores de uma criatura.
static func vapor(m: Node2D, liga: bool) -> void:
	var v = m.get_meta("vapor") if m.has_meta("vapor") else null
	if not is_instance_valid(v):
		v = null
	if liga and v == null:
		v = Vapor.new()
		v.alt = Aux.altura(m)
		m.add_child(v)
		m.set_meta("vapor", v)
	elif not liga and v != null:
		v.sair()
		m.remove_meta("vapor")
