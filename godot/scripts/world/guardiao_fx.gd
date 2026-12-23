extends RefCounted
## Escudo Primordial: Guardião Ancestral. As placas da armadura de tartaruga voam até o corpo, dos pés à
## cabeça, e ela fica no lugar do equipamento enquanto o escudo durar; ao quebrar, as placas estouram com
## fragmentos dos dois elementos da classe. Só desenho: não mexe em dano. Sem class_name: use preload.
## Folhas: ferramentas/sprites3d/armadura_tartaruga.py (modos jogo, veste8 e quebra).

const Fx := preload("res://scripts/world/fogo_fx.gd")
const Nat := preload("res://scripts/world/primordial_natureza_fx.gd")
const VentoFx := preload("res://scripts/world/primordial_vento_fx.gd")
const Floresta := preload("res://scripts/world/floresta_fx.gd")
const VESTE := preload("res://shaders/primnat_veste.gdshader")
const CASCO := preload("res://shaders/primnat_casco.gdshader")
const FRAGM := preload("res://shaders/primnat_fragm.gdshader")
const CORTE := preload("res://shaders/primnat_corte.gdshader")
const FOLHAS := "res://assets/personagens/guardiao/sprites.json"
const DIRS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const VESTIR := 1.25          # segundos até a última placa encaixar
const METRO := 40.07          # pixels de altura na tela por metro do corpo
const LADO := 157.4           # quadro das placas (3,4 m)


## Cor viva de um elemento e o tipo do fragmento dele (0 lâmina, 1 labareda).
static func _elemento(el: String) -> Array:
	var c: Color = Spellbook.ELEMENTS[el].cor if Spellbook.ELEMENTS.has(el) else Nat.JADE
	if el == "natureza":
		c = Color(0.25, 1.0, 0.4)
	return [c, 1.0 if el in ["fogo", "lava"] else 0.0]


## Chamado a cada quadro por quem tem (ou pode ter) o escudo. `forca`: vida do escudo, de 0 a 1.
static func estado(dono: Node2D, visual: CharacterVisual, ativo: bool, forca: float, els: Array) -> void:
	if visual == null:
		return
	var tem := dono.has_meta("guardiao")
	if not ativo and not tem:
		return
	if ativo and not tem:
		var roupa := Actor.sprite_body(FOLHAS)
		if roupa == null:
			return
		var n := Guardiao.new()
		n.dono = dono
		n.visual = visual
		n.roupa = roupa
		n.els = els.duplicate()
		n.k1 = Nat._v3(_elemento(str(els[0]) if els.size() > 0 else "natureza")[0])
		n.k2 = Nat._v3(_elemento(str(els[1]) if els.size() > 1 else "natureza")[0])
		dono.set_meta("guardiao", n)
		dono.add_child(n)
	var g = dono.get_meta("guardiao")
	if not is_instance_valid(g):
		dono.remove_meta("guardiao")
		return
	if ativo:
		g.vida(forca)
	else:
		g.tirar()


## O escudo acabou por dano: a armadura estoura em placas e fragmentos.
static func quebrar(dono: Node2D, visual: CharacterVisual, els: Array) -> void:
	if dono.has_meta("guardiao") and is_instance_valid(dono.get_meta("guardiao")):
		dono.get_meta("guardiao").tirar(false)
	var pai := dono.get_parent()
	if pai == null:
		return
	var pos := dono.global_position
	var alto := pos + Vector2(0, visual.position.y if visual != null else 0.0)
	var e1 := _elemento(str(els[0]) if els.size() > 0 else "natureza")
	var e2 := _elemento(str(els[1]) if els.size() > 1 else (str(els[0]) if els.size() > 0 else "natureza"))
	var c1: Color = e1[0]
	var c2: Color = e2[0]
	SpellArt.shake(pai, 11.0, 0.7)
	SpellFx.flash(pai, alto + Vector2(0, -40), c1.lerp(c2, 0.5).lightened(0.3), 3.0, 2.6, 0.5)
	Nat.faisca(pai, alto + Vector2(0, -40), c1.lightened(0.3), 1.8)
	# onda no chão: a do dano (2,5 quadrados)
	var r := 2.8 * Fx.TILE_RX
	var g := Fx._quadro(pai, pos, Nat.SOLO, Fx._quad(r * 1.3, r * 0.65), 1.3, {"cor_onda": Nat._v3(c1.lerp(c2, 0.5))}, -3)
	Nat._move(g, func(t: float):
		Nat._p(g, "u_onda", r / Fx.U * Nat._ease(t / 0.9))
		Nat._p(g, "u_of", 1.0 - Nat._seg(t, 0.45, 1.2))
		Nat._p(g, "luz_", Nat._v3(c1.lerp(c2, 0.5)) * 0.45 * (1.0 - Nat._seg(t, 0.0, 1.2))))
	# as placas
	var tex: Texture2D = Nat._tex("quebra")
	var q := Fx._quadro(pai, alto, VESTE, Rect2(-LADO * 0.5, -LADO * 0.76, LADO, LADO), 2.2,
		{"folha_": tex, "u_grade": Vector2(7, 4), "u": Nat.UC, "cor_a": Nat._v3(c1), "cor_b": Nat._v3(c2)}, 4)
	Nat._move(q, func(t: float):
		Nat._p(q, "u_n", floorf(minf(1.0, t / 1.35) * 27.0))
		Nat._p(q, "u_brilho", 0.10 + 0.75 * exp(-t * 2.6))
		Nat._p(q, "u_f", 1.0 - Nat._seg(t, 1.6, 2.2)))
	# fragmentos dos dois elementos, alternados, para todos os lados
	for i in 16:
		var e := Vector2.from_angle(i * TAU / 16.0 + 0.1) * Vector2(1, 0.55)
		var alc := randf_range(0.42, 0.62) * Fx.U
		var tipo: Array = e1 if i % 2 == 0 else e2
		var f := Fx._quadro(pai, alto + Vector2(0, -40), FRAGM, Fx._quad(66, 66), 1.2,
			{"cor_": Nat._v3(tipo[0]), "tipo_": tipo[1], "sem": float(i)}, 5)
		f.rotation = e.angle()
		Nat._move(f, func(t: float):
			f.position = pos.lerp(alto, 1.0 - Nat._seg(t, 0.0, 0.7)) + Vector2(0, -36.0 * (1.0 - Nat._seg(t, 0.0, 0.75)) - 6.0) + e * alc * Nat._ease(t / 0.75)
			Nat._p(f, "u_f", 1.0 - Nat._seg(t, 0.5, 1.2)))


class Guardiao:
	extends Node2D
	var dono: Node2D
	var visual: CharacterVisual
	var roupa: EquipmentItem
	var els: Array = []
	var k1: Vector3
	var k2: Vector3
	var t := 0.0
	var forca := 1.0
	var hit := 0.0
	var pulso := 0.0
	var pronto := false
	var saindo := false
	var acc_folha := 0.0
	var placas: Node2D
	var casco: Node2D
	var corte: ShaderMaterial

	func _ready() -> void:
		var pai := dono.get_parent()
		Fx.selo_chao(pai, dono.global_position, 62.0, 1.3, false, false, false, true)
		casco = Fx._quadro(self, Vector2.ZERO, CASCO, Rect2(-85, -165, 170, 210), 0.0, {"u": Nat.UC}, 1)
		casco.material.set_shader_parameter("cor_a", k1)
		casco.material.set_shader_parameter("cor_b", k2)
		if visual.material == null and visual.sentado < 0.0 and visual.na_mao == "":
			placas = Fx._quadro(self, Vector2.ZERO, VESTE, Rect2(-LADO * 0.5, -LADO * 0.76, LADO, LADO), 0.0, {"folha_": Nat._tex("veste"), "u": Nat.UC}, 0)
			corte = ShaderMaterial.new()
			corte.shader = CORTE
			Floresta._vestir_pedra(visual, corte)
		_passo()

	func _process(delta: float) -> void:
		t += delta
		hit = maxf(0.0, hit - delta * 3.2)
		pulso = maxf(0.0, pulso - delta * 2.4)
		_passo()
		if saindo and t > 0.7:
			queue_free()

	func _passo() -> void:
		position.y = visual.position.y
		if saindo:
			return
		var m := clampf(t / VESTIR, 0.0, 1.0)
		if not pronto:
			# quem sai andando não espera: as placas encaixam de uma vez
			var anda = dono.get("velocity")
			if m >= 1.0 or placas == null or (anda is Vector2 and anda.length() > 30.0 and t > 0.1):
				_vestido()
			else:
				var h := (2.0 * minf(1.0, m / 0.72) - 0.02) * METRO
				corte.set_shader_parameter("u_y", dono.global_position.y + visual.position.y - (minf(h, 1.44 * METRO) if m < 0.86 else 200.0))
				var d: int = maxi(0, DIRS.find(str(dono.get("facing"))))
				Nat._p(placas, "u_n", d * 14.0 + floorf(m * 13.0))
				Nat._p(placas, "u_linha", h / Nat.UC)
				Nat._p(placas, "u_lf", 1.0 - Nat._seg(m, 0.72, 0.86))
		else:
			acc_folha += get_process_delta_time()
			if acc_folha > 0.35:
				acc_folha = 0.0
				var o := Vector2(randf_range(-36, 36), -8.0)
				Nat._folha(self, o, 1.5, Nat.JADE, 0.009, func(k: float) -> Array: return [o + Vector2(5.0 * sin(k * 3.0), -62.0 * k), sin(PI * k / 1.5) * 0.7], 1)
		Nat._p(casco, "u_seiva", Nat._seg(t, 0.0, 0.25) * (1.0 - Nat._seg(t, VESTIR, VESTIR + 0.4)))
		Nat._p(casco, "u_pulso", pulso)
		Nat._p(casco, "u_hit", hit)
		Nat._p(casco, "u_racha", Nat._seg(0.3 - forca, 0.0, 0.3) if pronto else 0.0)

	func _descobrir() -> void:
		if corte != null:
			if visual.material == corte:
				Floresta._vestir_pedra(visual, null)
			corte = null
		if is_instance_valid(placas):
			placas.queue_free()
		placas = null

	## Última placa: troca o corpo pela armadura, com pulso e onda no chão.
	func _vestido() -> void:
		pronto = true
		_descobrir()
		visual.vestir(roupa)
		pulso = 1.0
		var pai := dono.get_parent()
		SpellArt.shake(pai, 4.0, 0.3)
		SpellFx.flash(pai, dono.global_position + Vector2(0, -40), Nat.JADE, 1.8, 1.4, 0.4)
		var g := Fx._quadro(pai, dono.global_position, Nat.SOLO, Fx._quad(280, 140), 2.0, {"cor_": Nat._v3(Nat.JADE), "sem": 2.0, "cor_onda": Nat._v3(Nat.JADE)}, -3)
		Nat._move(g, func(k: float):
			Nat._p(g, "raio_", 0.42 * Nat._seg(k, 0.0, 0.3))
			Nat._p(g, "u_ab", 1.0 - Nat._seg(k, 0.8, 2.0))
			Nat._p(g, "u_onda", 0.72 * Nat._ease(k / 0.8))
			Nat._p(g, "u_of", 1.0 - Nat._seg(k, 0.2, 0.9)))

	## Vida atual do escudo; quando cai, as placas de luz acendem onde o golpe bateu.
	func vida(f: float) -> void:
		if f < forca - 0.002 and hit < 0.5 and not saindo:
			hit = 1.0
			var lado := -1.0 if randf() < 0.5 else 1.0
			var bate := Vector2(0.075 * lado, randf_range(0.12, 0.22))
			Nat._p(casco, "u_bate", bate)
			Nat._p(casco, "sem", float(randi() % 30))
			Nat.faisca(self, Vector2(bate.x, -bate.y) * Nat.UC, Nat.JADE, 0.7)
		forca = f

	## Volta a mostrar o equipamento. Com `folhas`, a armadura se desfaz em folhas de luz (fim do tempo).
	func tirar(folhas := true) -> void:
		if saindo:
			return
		saindo = true
		t = 0.0
		_descobrir()
		if visual.armadura == roupa:
			visual.vestir(null)
		casco.queue_free()
		if dono.has_meta("guardiao"):
			dono.remove_meta("guardiao")
		if folhas and dono.is_inside_tree():
			for i in 14:
				var o := dono.global_position + Vector2(randf_range(-26, 26), position.y - randf_range(5, 85))
				Nat._folha(dono.get_parent(), o, 1.2, Nat.JADE, 0.012, func(k: float) -> Array: return [o + Vector2(8.0 * sin(k * 4.0 + i), -45.0 * k), 1.0 - k / 1.2])
