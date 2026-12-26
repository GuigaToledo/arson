extends RefCounted
## Desenho das magias de grupo de cada classe (game/papeis.gd), com a arte pintada que o jogo já tem: fênix e penas de ouro,
## raízes e árvore viva, lava, raios e o rosto que grita. Só desenho: não mexe em dano. Sem class_name: use preload.

const Fogo := preload("res://scripts/world/fogo_fx.gd")
const Lava := preload("res://scripts/world/lava_fx.gd")
const Raio := preload("res://scripts/world/raio_fx.gd")
const Agua := preload("res://scripts/world/agua_fx.gd")
const Nat := preload("res://scripts/world/primordial_natureza_fx.gd")
const Floresta := preload("res://scripts/world/floresta_fx.gd")
const LuzFx := preload("res://scripts/world/luz_fx.gd")
const PASTA := "res://assets/vf/magia/"
static var _texturas := {}


static func _tex(nome: String) -> Texture2D:
	if not _texturas.has(nome):
		_texturas[nome] = load(PASTA + nome)
	return _texturas[nome]


## Quadro que se desenha por função: `pinta(n, t)` a cada quadro e `passo(n, t)` a cada `de_em` segundos. Segue `dono` se houver.
class Tela:
	extends Node2D
	var dono: Node2D
	var segue := false
	var dur := 1.0
	var t := 0.0
	var pinta := Callable()
	var passo := Callable()
	var de_em := 0.4
	var _acc := 0.0

	func _process(delta: float) -> void:
		t += delta
		if t >= dur or (segue and (not is_instance_valid(dono) or bool(dono.get("dead")))):
			queue_free()
			return
		if segue:
			global_position = dono.global_position
		if passo.is_valid():
			_acc += delta
			if _acc >= de_em:
				_acc = 0.0
				passo.call(self, t)
		if pinta.is_valid():
			queue_redraw()

	func _draw() -> void:
		if pinta.is_valid():
			pinta.call(self, t)

	## Entra e sai devagar.
	func alfa(entra := 0.4, sai := 0.8) -> float:
		return clampf(minf(t / entra, (dur - t) / sai), 0.0, 1.0)


## Uma por dono e nome: lançar de novo troca a anterior.
static func _tela(pai: Node, dono: Node2D, nome: String, dur: float, segue := true, z := 5, brilha := false) -> Tela:
	var chave := "fx_" + nome
	if dono.has_meta(chave) and is_instance_valid(dono.get_meta(chave)):
		dono.get_meta(chave).queue_free()
	var n := Tela.new()
	n.dono = dono
	n.segue = segue
	n.dur = dur
	n.z_index = z
	n.position = dono.position
	if brilha:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		n.material = m
	dono.set_meta(chave, n)
	pai.add_child(n)
	return n


static func mostra(pai: Node, quem: Node2D, qual: String, dur: float, d := {}) -> void:
	if pai == null or not is_instance_valid(quem):
		return
	var todos: Array = [quem] + d.get("grupo", [])
	var raio := float(d.get("raio", 0.0))
	match qual:
		"incand":
			for q in todos: _incandescente(pai, q, dur)
		"brasa": _brasa(pai, quem, raio, dur)
		"guerra":
			for q in todos: _guerra(pai, q)
		"fenix": _fenix(pai, quem, dur)
		"sobrecarga":
			for q in todos:
				Raio.impacto(pai, q.global_position)
				_faiscas(pai, q, dur)
		"trovao":
			var m = d.get("alvo")
			if is_instance_valid(m):
				Raio._queda(pai, m.global_position, 60.0, randf() * 9.0)
				Raio.impacto(pai, m.global_position, true)
				_faiscas(pai, m, dur)
		"ruina": _ruina(pai, quem, todos, dur)
		"seiva": _seiva(pai, quem, d.get("grupo", []), dur)
		"chuva": _chuva(pai, quem, raio, dur)
		"arvore": _arvore(pai, quem, raio, dur)
		"provocar": _provocar(pai, quem, dur)


## Raios correndo pelo corpo de quem está sobrecarregado ou marcado.
static func _faiscas(pai: Node, q: Node2D, dur: float) -> void:
	var info = q.get("info")
	var e := clampf(float(info.get("scale", 1.0)), 0.7, 2.2) if info is Dictionary else 0.8
	var n := _tela(pai, q, "faiscas", dur, true, 0)      # some junto com o alvo
	Fogo._quadro(n, Vector2(0, 1), Raio.ARDER, Rect2(-90.0 * e, -200.0 * e, 180.0 * e, 220.0 * e), dur, {"escala": e, "dur": dur}, 0)


## Chamas pequenas saindo das mãos, com um clarão ao acender.
static func _incandescente(pai: Node, q: Node2D, dur: float) -> void:
	Fogo.labareda(pai, q.global_position, 60.0, 96.0, 0.9, 0.4)
	var n := _tela(pai, q, "incand", dur)
	n.de_em = 0.3
	n.passo = func(a: Tela, _t: float):
		var lado := -1.0 if randf() < 0.5 else 1.0
		Fogo.labareda(pai, a.global_position + Vector2(lado * randf_range(12, 17), randf_range(-32, -24)), 13.0, 26.0, 0.55, 0.0)


static func _brasa(pai: Node, quem: Node2D, raio: float, dur: float) -> void:
	var pos := quem.global_position
	var rx := raio * Fogo.TILE_RX
	Floresta.cova(pai, pos, 0.12, rx * 0.9 / 330.0, dur)
	Fogo.onda(pai, pos, rx, 0.6)
	for i in 7:
		var a := TAU * i / 7.0 + randf() * 0.5
		var r := rx * randf_range(0.35, 0.8)
		Lava.poca(pai, pos + Vector2(cos(a), sin(a) * 0.5) * r, rx * randf_range(0.12, 0.2), dur, 0.7)
	var n := _tela(pai, quem, "brasa", dur, false)
	n.de_em = 0.16
	n.passo = func(_a: Tela, _t: float):
		var a := randf() * TAU
		var r := rx * sqrt(randf())
		Fogo.labareda(pai, pos + Vector2(cos(a), sin(a) * 0.5) * r, randf_range(16, 34), randf_range(28, 62), randf_range(0.6, 1.1), 0.3)


## Penas de ouro descem em volta de quem foi abençoado.
static func _guerra(pai: Node, q: Node2D) -> void:
	LuzFx.aura(pai, q.global_position, q)
	var n := _tela(pai, q, "guerra", 3.2, true, 6, true)
	var semente := randf() * 9.0
	n.pinta = func(a: Tela, t: float):
		for i in 12:
			var f := fposmod(t * 0.42 + i * 0.37 + semente, 1.0)
			var ang := i * 2.4 + t * 1.6
			var p := Vector2(cos(ang) * (18.0 + 16.0 * f), -112.0 + 108.0 * f + sin(ang) * 9.0)
			a.draw_set_transform(p, sin(ang * 1.7) * 0.8 + 0.5, Vector2.ONE)
			a.draw_texture_rect(_tex("primluz_pena.webp"), Rect2(-13, -4, 26, 8), false, Color(1, 1, 1, sin(f * PI) * a.alfa(0.3, 0.8)))
		a.draw_set_transform(Vector2.ZERO)


## A fênix voa em volta do Arcanista; no mergulho (abaixo) ela sai daqui e volta.
static func _fenix(pai: Node, quem: Node2D, dur: float) -> void:
	Fogo.labareda(pai, quem.global_position, 80.0, 130.0, 1.0, 0.3)
	var n := _tela(pai, quem, "fenix", dur, true, 7, true)
	n.pinta = func(a: Tela, t: float):
		if t < float(a.get_meta("fora", -1.0)):
			return
		_ave(a, Vector2(cos(t * 1.5) * 44.0, -112.0 + sin(t * 1.5) * 13.0 + sin(t * 5.0) * 3.0), 0.085, t, sin(t * 1.5) * -0.25, a.alfa())


static func _ave(a: Node2D, p: Vector2, tam: float, t: float, giro: float, al: float) -> void:
	var bate := 0.72 + 0.28 * sin(t * 9.0)
	var s := Vector2(1024, 683) * tam
	a.draw_set_transform(p, giro, Vector2(bate, 1.0))
	a.draw_texture_rect(_tex("primluz_fenix.webp"), Rect2(-s * 0.5, s), false, Color(1.0, 0.86, 0.7, al))
	a.draw_set_transform(Vector2.ZERO)


static func mergulho(pai: Node, quem: Node2D, alvo: Node2D, bateu: Callable) -> void:
	var de := quem.global_position + Vector2(0, -112)
	var casa = quem.get_meta("fx_fenix") if quem.has_meta("fx_fenix") else null
	if is_instance_valid(casa):
		casa.set_meta("fora", casa.t + 0.9)
	var n := _tela(pai, quem, "mergulho", 0.62, false, 8, true)
	n.position = Vector2.ZERO
	var feito := [false]
	var fim := [alvo.global_position, alvo]
	n.pinta = func(a: Tela, t: float):
		if is_instance_valid(fim[1]):
			fim[0] = fim[1].global_position
		var ate: Vector2 = fim[0] + Vector2(0, -30)
		var k := clampf(t / 0.42, 0.0, 1.0)
		var meio := (de + ate) * 0.5 + Vector2(0, -70)
		for i in 5:      # rastro de fogo
			var c := clampf(k - i * 0.06, 0.0, 1.0)
			var p := de.lerp(meio, c).lerp(meio.lerp(ate, c), c)
			_ave(a, p, 0.10 - i * 0.012, t * 1.6, (ate - de).angle() * 0.25 if ate.x > de.x else 0.0, (0.95 - i * 0.2) * (1.0 - clampf((t - 0.42) / 0.2, 0.0, 1.0)))
		if k >= 1.0 and not feito[0]:
			feito[0] = true
			Fogo.explosao(pai, fim[0])
			bateu.call()


static func _ruina(pai: Node, quem: Node2D, todos: Array, dur: float) -> void:
	SpellArt.shake(pai, 9.0, 0.6)
	Fogo.onda(pai, quem.global_position, 420.0, 0.9, 40.0)
	Lava.clima(pai, quem.global_position, 620.0, dur)
	for q in todos:
		Lava.explosao(pai, q.global_position)
		var n := _tela(pai, q, "ruina", dur)
		n.de_em = 0.13
		n.passo = func(a: Tela, _t: float):
			Fogo.labareda(pai, a.global_position + Vector2(randf_range(-20, 20), randf_range(-8, 5)), randf_range(20, 32), randf_range(50, 92), 0.7, 0.2)


## Raízes vivas correm do Druida até cada aliado; sozinho, elas se enrolam nele.
static func _seiva(pai: Node, quem: Node2D, grupo: Array, dur: float) -> void:
	for q in [quem] + grupo:
		Nat.curado(q, dur)
		Nat.faisca(pai, q.global_position + Vector2(0, -20), Color(0.45, 0.95, 0.4))
	Nat.enlaca(pai, quem, func(): return is_instance_valid(quem) and quem.has_meta("fx_seiva") and is_instance_valid(quem.get_meta("fx_seiva")), 0.45)
	var n := _tela(pai, quem, "seiva", dur, true, -1)
	n.pinta = func(a: Tela, t: float):
		for q in grupo:
			if not is_instance_valid(q):
				continue
			var v: Vector2 = q.global_position - a.global_position
			var c := minf(v.length(), 900.0)
			if c < 20.0:
				continue
			var k := clampf(t / 0.7, 0.0, 1.0)
			var pulsa := 0.85 + 0.15 * sin(t * 4.0)
			a.draw_set_transform(Vector2.ZERO, v.angle(), Vector2.ONE)
			a.draw_texture_rect_region(_tex("primnat_raizes.webp"), Rect2(0, -17, c * k, 34), Rect2(0, 0, 1600 * k, 400), Color(pulsa, pulsa * 1.1, pulsa, a.alfa()))
		a.draw_set_transform(Vector2.ZERO)


static func _chuva(pai: Node, quem: Node2D, raio: float, dur: float) -> void:
	var pos := quem.global_position
	var rx := raio * Fogo.TILE_RX
	Agua.lago(pai, pos, rx * 0.75, dur)
	Agua.clima(pai, pos + Vector2(0, -50), rx * 1.3, dur, 2, 6)
	Floresta.flores(pai, pos, rx * 0.8 / 330.0, dur)
	var n := _tela(pai, quem, "chuva", dur, false, 6)
	n.de_em = 0.22
	n.passo = func(_a: Tela, _t: float):
		var a := randf() * TAU
		var r := rx * sqrt(randf())
		Nat.faisca(pai, pos + Vector2(cos(a), sin(a) * 0.5) * r, Color(0.5, 0.95, 0.85), 0.45)


## Dez quadros de crescimento da árvore pintada; depois ela balança e solta folhas de luz.
static func _arvore(pai: Node, quem: Node2D, raio: float, dur: float) -> void:
	var pos := quem.global_position + Vector2(0, -26)
	var rx := raio * Fogo.TILE_RX
	SpellArt.shake(pai, 8.0, 0.7)
	Floresta.po(pai, pos, 1.0)
	Floresta.cova(pai, pos, 0.16, 0.5, dur)
	Floresta.flores(pai, pos, rx * 0.7 / 330.0, dur)
	var n := _tela(pai, quem, "arvore", dur, false, 0)
	n.position = pos
	n.pinta = func(a: Tela, t: float):
		var q := mini(9, int(t / 0.17))
		var s := Vector2(480, 576) * 1.15
		var al := a.alfa(0.05, 1.2)
		a.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(sin(t * 1.1) * 0.02, 1), Vector2.ZERO))
		a.draw_texture_rect_region(_tex("primnat_arvore.webp"), Rect2(-s.x * 0.5, -s.y * 0.9, s.x, s.y), Rect2((q % 5) * 480, (q / 5) * 576, 480, 576), Color(1, 1, 1, al))
		a.draw_set_transform(Vector2.ZERO)
	n.de_em = 0.14
	n.passo = func(_a: Tela, t: float):
		if t < 1.5:
			return
		var a := randf() * TAU
		var r := rx * sqrt(randf())
		Nat.faisca(pai, pos + Vector2(cos(a), sin(a) * 0.5) * r + Vector2(0, -randf_range(0, 60)), Color(0.55, 1.0, 0.5), 0.5)


## O rosto do abismo se ergue atrás do Necromancer e grita.
static func _provocar(pai: Node, quem: Node2D, dur: float) -> void:
	SpellArt.shake(pai, 7.0, 0.5)
	var n := _tela(pai, quem, "provocar", dur, true, 6)
	n.pinta = func(a: Tela, t: float):
		var k := clampf(t / 0.45, 0.0, 1.0)
		var q := mini(7, int(k * 8.0))
		var treme := Vector2(randf_range(-2, 2), randf_range(-1.5, 1.5)) if k >= 1.0 else Vector2.ZERO
		for i in 3:      # o grito se espalha em ecos do próprio rosto
			var e := 1.0 + i * 0.35 * clampf((t - 0.4) / 0.6, 0.0, 1.0)
			var s := Vector2(320, 384) * 0.36 * e
			a.draw_texture_rect_region(_tex("necro_rosto.webp"), Rect2(Vector2(-s.x * 0.5, -96.0 - s.y * 0.62) + treme, s), Rect2(q * 320, 0, 320, 384),
				Color(0.72, 0.6, 1.0, a.alfa(0.2, 0.4) * [0.85, 0.3, 0.14][i]))
