extends RefCounted
## Magias de nível 1 do Necromancer: Lança de Osso (ataque), a lasca do golpe básico e Gole de Sangue (cura).
## Só desenho, com a mesma arte de sangue e magia negra do Rei do Abismo (rei_fx.gd) e ossos 3D renderizados
## (ferramentas/sprites3d/lanca_osso.py: 16 direções no chão x 6 giros; a linha 16 são as lascas).
## Sem class_name: use preload.

const Rei := preload("res://scripts/world/rei_fx.gd")
const FOLHA := preload("res://assets/vf/magia/necro_lanca.webp")
const L := 160.0
const VEL := 900.0
const AR := 30.0                   # altura do voo em relação ao chão, em pixels
const PEITO := Vector2(0, -36)


class Peca:
	static func osso(pai: Node, linha: int, col: int, escala: float) -> Sprite2D:
		var sp := Sprite2D.new()
		sp.texture = FOLHA
		sp.region_enabled = true
		sp.region_rect = Rect2(col * L, linha * L, L, L)
		sp.scale = Vector2.ONE * escala
		sp.modulate = Color(1.45, 1.4, 1.25)
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED      # à noite só as luzes mais próximas ficam acesas
		sp.material = m
		pai.add_child(sp)
		return sp


## Junta-se na ponta do cajado, voa atrás do alvo e estilhaça nele. `on_hit` vem na batida.
class Lanca:
	extends Rei.Cena
	var alvo: Node2D
	var on_hit := Callable()
	var lasca := false             # golpe básico: só uma lasca
	var tam := 1.0
	var _sp: Sprite2D
	var _de := Vector2.ZERO        # de onde saiu, no mundo
	var _ate := Vector2.ZERO
	var _bateu := -1.0
	var _junta := 0.14

	func montar() -> void:
		ordena = false
		y_sort_enabled = false
		dur = 6.0
		_junta = 0.05 if lasca else 0.14
		_de = global_position
		_mira()

	func _mira() -> void:
		if is_instance_valid(alvo):
			_ate = alvo.global_position + PEITO + Vector2(0, AR)

	func quadro() -> void:
		_mira()
		var delta := get_process_delta_time()
		var falta := _ate - global_position
		if _bateu < 0.0 and t > _junta:
			var passo := VEL * delta
			if falta.length() <= passo + 14.0:
				global_position = _ate
				_bate()
			else:
				global_position += falta.normalized() * passo
		if _sp == null:
			_sp = Peca.osso(self, 0, 0, 1.0)
			_sp.z_index = 2
		var y := AR / Rei.U
		var rumo := (_ate - _de) if _bateu >= 0.0 else falta
		if rumo.length() > 1.0 and _bateu < 0.0:
			var a := atan2(-rumo.y * 2.0, rumo.x)
			if lasca:
				_sp.region_rect.position = Vector2(int(t * 20.0) % 6, 16) * L
				_sp.rotation = t * 16.0
			else:
				_sp.region_rect.position = Vector2(int(t * 26.0) % 6, posmod(roundi(a / TAU * 16.0), 16)) * L
		_sp.position = Vector2(0, -AR)
		var nasce := Rei.Aju.sv(Rei.Aju.lim(t, 0.0, _junta))
		_sp.scale = Vector2.ONE * tam * (0.4 + 0.6 * nasce)
		if _bateu < 0.0:
			_voo(y, rumo.normalized(), nasce)
		else:
			_impacto(t - _bateu, y)

	func _voo(y: float, d: Vector2, nasce: float) -> void:
		var k := tam * (0.55 if lasca else 1.0)
		var u := Vector2(d.x, -d.y)
		var atras := (_de - global_position) / Rei.U
		atras.y = -atras.y
		if atras.length() > 0.5:
			atras = atras.normalized() * 0.5
		if atras.length() > 0.05:
			for j in (1 if lasca else 2):
				fio(Vector2(0, y) + atras * (1.0 - 0.25 * j), Vector2(0, y), (j - 0.5) * 0.05, 0.050 * k, 1.0, j * 5.0 + 1.0, 1.02, 0.95, false)
		# chamas negras agarradas à haste, mais fracas para trás
		for i in (2 if lasca else 5):
			var p := Vector2(0, y) - u * (0.02 + 0.075 * i) * k
			poe(16, 0.0, p.x, p.y + 0.02, 0.055 * k * (1.0 - 0.09 * i), 0.070 * k * (1.0 - 0.09 * i), 0.85 * nasce, i * 3.0 + 2.0)
		clarao(u.x * 0.13 * k, y + u.y * 0.13 * k, 0.11 * k, 0.45 * nasce, 0.0, 1.0, true)
		if t < _junta + 0.1 and not lasca:
			clarao(atras.x, y + atras.y, 0.20 * k, 0.8 * (1.0 - t / (_junta + 0.1)), 0.0, 2.0, true)
		luz(0, 0, -0.42 * k, 0.55 * nasce)

	func _impacto(w: float, y: float) -> void:
		var k := tam * (0.55 if lasca else 1.0)
		_sp.visible = not lasca and w < 0.30                # fica cravada um instante e se desfaz
		_sp.modulate.a = 1.0 - Rei.Aju.lim(w, 0.12, 0.30)
		_sp.rotation = 0.0 if lasca else 0.05 * sin(w * 70.0) * (1.0 - w / 0.30)
		if w < 0.22:
			clarao(0, y, 0.30 * k, 1.0 - w / 0.22, 0.0, 3.0, true)
		if not lasca:
			onda(0, 0, w, 0.42 * k, -1.0, 0.45)
		var some := 1.0 - Rei.Aju.lim(w, 0.15, 0.55)
		for i in (3 if lasca else 7):
			var g := Rei.Aju.h(i, 3.0) * TAU
			var r := (0.05 + 0.20 * w) * k
			poe(16, 0.0, cos(g) * r, y + sin(g) * r * 0.7 + 0.10 * w, 0.075 * k * (1.0 + w), 0.095 * k * (1.0 + w), some, i * 3.0)
		if not lasca:
			fumo(0, y * 0.4, 5, 0.16 * k, 6.0, 0.55 * some, 0.0)
		luz(0, 0, -0.55 * k, some)

	func _bate() -> void:
		_bateu = t
		dur = t + 0.75
		var pai := get_parent()
		for i in (3 if lasca else 8):
			var s := Peca.osso(pai, 16, i % 6, tam * randf_range(0.45, 0.85) * (0.7 if lasca else 1.0))
			s.global_position = global_position + Vector2(0, -AR)
			s.z_index = 2
			var g := randf() * TAU
			var para := Vector2(cos(g), sin(g) * 0.5) * randf_range(26.0, 78.0) * tam
			var alto := randf_range(16.0, 58.0)
			var ini := s.global_position
			var giro := randf_range(-9.0, 9.0)
			var tw := s.create_tween()
			tw.tween_method(func(q: float):
				s.global_position = ini + para * q + Vector2(0, AR * q * q - alto * 4.0 * q * (1.0 - q))
				s.rotation = giro * q, 0.0, 1.0, randf_range(0.34, 0.5))
			tw.tween_property(s, "modulate:a", 0.0, 0.35)
			tw.tween_callback(s.queue_free)
		if on_hit.is_valid():
			on_hit.call()


## `de` = ponto no ar (ponta do cajado).
static func lanca(pai: Node, de: Vector2, alvo: Node2D, on_hit: Callable, tam := 1.0, lasca := false) -> void:
	var c := Lanca.new()
	c.alvo = alvo
	c.on_hit = on_hit
	c.tam = tam
	c.lasca = lasca
	c.position = de + Vector2(0, AR)
	pai.add_child(c)


## Gole de Sangue: fios de sangue saem do inimigo mais perto (ou do chão em volta) até o peito e sobem girando pelo corpo.
class Gole:
	extends Rei.Cena
	const FECHA := 0.42
	var dono: Node2D
	var vitima: Node2D
	var tam := 1.0
	var _v := Vector2.ZERO

	func montar() -> void:
		dur = 1.75

	func quadro() -> void:
		if is_instance_valid(dono):
			global_position = dono.global_position
		var peito := Vector2(0, 0.24)
		var q := Rei.Aju.lim(t, 0.0, FECHA) + 1.05 * Rei.Aju.lim(t, FECHA + 0.1, FECHA + 0.6)
		var a := 1.0 - Rei.Aju.lim(t, FECHA + 0.2, FECHA + 0.65)
		if vitima != null:
			if is_instance_valid(vitima):
				_v = (vitima.global_position - global_position) / Rei.U
				_v.y = -_v.y
			for j in 3:
				fio(_v + Vector2((j - 1) * 0.045, 0.09 + 0.05 * j), peito, (j - 1) * 0.07 + 0.10, 0.044 - 0.006 * j, 0.0, j * 1.7, q - 0.07 * j, 1.0)
			gotas(_v.x, _v.y + 0.17, 7, 0.09, 4.0, a, 0.10)
			luz(_v.x, _v.y, 0.36, 0.4 * a)
		else:
			for j in 5:
				var g := j * TAU / 5.0 + 0.5
				var p := Vector2(cos(g) * 0.42, sin(g) * 0.21)
				fio(p, peito, 0.10 + 0.02 * j, 0.034, 0.0, j * 1.9, q - 0.05 * j, 1.0, p.y < 0.0)
				gotas(p.x, p.y + 0.02, 2, 0.05, j * 3.0, a, 0.02)
		var w := t - FECHA
		if w <= 0.0:
			return
		var c := Rei.Aju.lim(w, 0.0, 0.12) * (1.0 - Rei.Aju.lim(w, 0.75, 1.3))
		for j in 6:
			var g := j * 1.05 + w * 5.2
			var al := 0.03 + 0.42 * fposmod(j / 6.0 + w * 0.6, 1.0)
			var r := 0.17 * tam * (1.0 - 0.6 * al)
			var frente := sin(g + 0.75) < 0.0
			fio(Vector2(cos(g) * r, al + sin(g) * r * 0.4), Vector2(cos(g + 1.5) * r, al + 0.08 + sin(g + 1.5) * r * 0.4), -0.03 if frente else 0.03, 0.028, 0.0, j * 2.1, 1.02, c, frente)
		gotas(0, 0.30, 8, 0.15, 9.0, 0.9 * c, -0.10)
		luz(0, 0, 0.75 * tam, 0.8 * c)
		if w < 0.28:
			clarao(0, 0.24, 0.24 * tam, 0.8 * (1.0 - w / 0.28), Rei.TOPO)
		onda(0, 0, w, 0.45 * tam, 0.9, 0.6)


static func gole(pai: Node, dono: Node2D, vitima: Node2D = null, tam := 1.0) -> void:
	var c := Gole.new()
	c.dono = dono
	c.vitima = vitima
	c.tam = tam
	c.position = dono.global_position
	pai.add_child(c)


## Onda de magia negra em volta do corpo (conjuntos de equipamento).
class Onda:
	extends Rei.Cena
	var raio := 1.0

	func montar() -> void:
		dur = 0.9

	func quadro() -> void:
		var u := Rei.Aju.lim(t, 0.0, 0.55)
		var a := 1.0 - Rei.Aju.lim(t, 0.35, 0.9)
		onda(0, 0, t, raio, -1.0, 0.6)
		for i in 14:
			var g := i * TAU / 14.0 + Rei.Aju.h(i, 2.0) * 0.4
			var r := raio * 0.85 * (1.0 - pow(1.0 - u, 2.0))
			negras(cos(g) * r, sin(g) * r * 0.5, 0.75, a, i, 2)
		luz(0, 0, -raio, a)


static func onda(pai: Node, onde: Vector2, quadrados: float) -> void:
	var c := Onda.new()
	c.raio = quadrados * 45.0 / Rei.U
	c.position = onde
	pai.add_child(c)
