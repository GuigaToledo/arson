extends RefCounted
## Magias do Necromancer dos níveis 8 a 36, no visual aprovado (prompts/previa-necro-magias-isometrico.html): Escudo de Osso,
## Espinhos de Osso, Garras da Sombra, Sangria, Medo, Lança de Sangue, Explosão de Cadáver e Transfusão.
## Só desenho: as regras ficam em game/necro_golpes.gd, avisadas por `acertou`. Sem ele (magia de outro jogador) só se vê a cena.
## Ossos, espinhos, lança e rosto são 3D renderizado (ferramentas/sprites3d/necro_pecas.py). Medidas da prévia, como em rei_fx.gd.
## Sem class_name: use preload.

const Rei := preload("res://scripts/world/rei_fx.gd")
const Cova := preload("res://scripts/world/cova_fx.gd")
const Aju := Rei.Aju
const U := Rei.U
const TOPO := Rei.TOPO
const PISO := Rei.PISO
const FOLHAS := {
	"cranio": [preload("res://assets/vf/magia/necro_cranio.webp"), Vector2(160, 160), Vector2(80, 80)],
	"espinho": [preload("res://assets/vf/magia/necro_espinho.webp"), Vector2(176, 224), Vector2(88, 184)],
	"lanca": [preload("res://assets/vf/magia/necro_lanca_sangue.webp"), Vector2(160, 160), Vector2(80, 80)],
	# níveis 40 a 68 (necro_magias2_fx.gd)
	"corvo": [preload("res://assets/vf/magia/necro_corvo.webp"), Vector2(128, 112), Vector2(64, 60)],
	"praga": [preload("res://assets/vf/magia/necro_praga.webp"), Vector2(64, 64), Vector2(32, 32)],
	"casulo": [preload("res://assets/vf/magia/necro_casulo.webp"), Vector2(224, 288), Vector2(112, 234)],
	"caco": [preload("res://assets/vf/magia/necro_caco.webp"), Vector2(96, 96), Vector2(48, 48)],
	"elo": [preload("res://assets/vf/magia/necro_elo.webp"), Vector2(80, 64), Vector2(40, 32)],
	"costela": [preload("res://assets/vf/magia/necro_costela.webp"), Vector2(288, 272), Vector2(144, 220)],
	# níveis 72 a 96 (necro_magias3_fx.gd)
	"manto": [preload("res://assets/vf/magia/necro_manto.webp"), Vector2(288, 240), Vector2(144, 190)],
	"coracao": [preload("res://assets/vf/magia/necro_coracao.webp"), Vector2(192, 224), Vector2(96, 112)],
	"vertebra": [preload("res://assets/vf/magia/necro_vertebra.webp"), Vector2(144, 144), Vector2(72, 72)],
	"mare": [preload("res://assets/vf/magia/necro_mare.webp"), Vector2(224, 176), Vector2(112, 112)],
	"olho": [preload("res://assets/vf/magia/necro_olho.webp"), Vector2(384, 288), Vector2(192, 144)],
}
## Folhas grandes: só entram na memória quando alguém usa (ou quando o Necromancer abre a magia, por `aquece`).
const GRANDES := {
	"boca": ["boca", Vector2(288, 176), Vector2(144, 95)],
	"lapide": ["lapide", Vector2(144, 176), Vector2(72, 140)],
	"foice": ["foice", Vector2(512, 288), Vector2(256, 158)],
	"lua": ["lua", Vector2(512, 512), Vector2(256, 256)],
	"coracaog": ["coracaog", Vector2(416, 448), Vector2(208, 353)],
	"obsidiana": ["obsidiana", Vector2(160, 160), Vector2(80, 80)],
	"juiz": ["juiz", Vector2(512, 512), Vector2(256, 431)],
	"trono": ["trono", Vector2(320, 352), Vector2(160, 283)],
	"carruagem": ["carruagem", Vector2(360, 300), Vector2(180, 207)],
}
const ROSTO := preload("res://assets/vf/magia/necro_rosto.webp")
const OSSO := preload("res://shaders/necro_osso.gdshader")
const VULTO := preload("res://shaders/necro_vulto.gdshader")
const ROSTO_SH := preload("res://shaders/necro_rosto.gdshader")
const INCHA := preload("res://shaders/necro_incha.gdshader")
const FENDA := preload("res://shaders/necro_fenda.gdshader")
const LARGURA := 0.95              # quadrados para cada lado das magias em linha


class Folhas:
	static var _abertas := {}

	static func folha_de(nome: String) -> Array:
		if FOLHAS.has(nome):
			return FOLHAS[nome]
		if not _abertas.has(nome):
			var g: Array = GRANDES[nome]
			_abertas[nome] = [load("res://assets/vf/magia/necro_%s.webp" % g[0]), g[1], g[2]]
		return _abertas[nome]

	## Começa a ler as folhas grandes em segundo plano, para a primeira vez da magia não travar.
	static func aquece(nomes: Array) -> void:
		for n in nomes:
			if not _abertas.has(n):
				ResourceLoader.load_threaded_request("res://assets/vf/magia/necro_%s.webp" % GRANDES[n][0])


## Recortes de uma folha: [centro, meio tamanho, giro, cor, recorte].
class Folha:
	extends Rei.Camada
	var tex: Texture2D

	func _draw() -> void:
		for i in itens:
			draw_set_transform(i[0] - position, i[2])
			draw_texture_rect_region(tex, Rect2(-i[1], i[1] * 2.0), i[4], i[3])


class Cena:
	extends Rei.Cena
	static var _mats := {}
	var _esc := Vector2.ONE        # escala do corpo copiado por vulto()
	var dono: Node2D
	var acertou := Callable()

	func rel(p: Vector2) -> Vector2:
		var d := (p - global_position) / U
		return Vector2(d.x, -d.y)

	func treme(q: float, seg: float) -> void:
		# as batidas vêm depois de NetSync._show_spell: aqui também só treme o que está à vista
		var vr := CharacterVisual.view_rect
		if forca >= 1.0 and (vr.size.x <= 0.0 or vr.has_point(global_position)):
			SpellArt.shake(get_parent(), q, seg)

	## Recorte da folha com o ponto de apoio em (x, y). k = unidades por pixel da folha.
	func folha(nome: String, col: int, lin: int, z: float, x: float, y: float, k: float, a := 1.0, b := 0.0, s := 0.0, luz_ := 0.0, giro := 0.0) -> void:
		a *= forca
		if a <= 0.004:
			return
		var F: Array = Folhas.folha_de(nome)
		var faixa := roundi(-z * U / FAIXA) if z > -8.0 else 9999
		var ch := "%s%d" % [nome, faixa]
		if not _camadas.has(ch):
			if not _mats.has(nome):
				var m := ShaderMaterial.new()
				m.shader = OSSO
				m.set_shader_parameter("quadro", F[1])
				m.set_shader_parameter("espinho", 1.0 if nome == "espinho" else 0.0)
				_mats[nome] = m
			var c := Folha.new()
			c.tex = F[0]
			c.material = _mats[nome]
			if faixa == 9999:
				c.z_index = 5
			else:
				c.position.y = faixa * FAIXA
			add_child(c)
			_camadas[ch] = c
		var q: Vector2 = F[1]
		var meio := (q * 0.5 - (F[2] as Vector2)) * k
		_camadas[ch].itens.append([Vector2(x + meio.x, -y + meio.y) * U, q * 0.5 * k * U, -giro, Color(a, clampf(b, 0.0, 1.0), fposmod(s, 32.0) / 32.0, clampf(luz_ * 0.25 + 0.5, 0.0, 1.0)), Rect2(Vector2(col, lin) * q, q)])

	func osso(lin: int, g: float, x: float, y: float, z: float, k: float, a := 1.0, b := 0.0, s := 0.0, luz_ := 0.0, giro := 0.0) -> void:
		folha("cranio", posmod(roundi(g), 16), lin, z, x, y, k, a, b, s, luz_, giro)

	func mancha(x: float, y: float, r: float, a: float, s: float) -> void:
		if r > 0.0:
			poe(26, PISO, x, y, r * 1.7, r * 0.85, a, s)

	func estouro(x: float, y: float, u: float, r: float, d: float, s: float, z: float, alto := -1.0) -> void:
		if u >= 0.0 and u < d:
			poe(23, z, x, y, r, r if alto < 0.0 else alto, 1.0, s, u / d)

	func garra(x: float, y: float, z: float, w: float, h_: float, giro: float, b: float, a: float, s: float, sangue := false) -> void:
		poe(25, z, x, y, w, h_, a, s, b, 1.0 if sangue else -1.0, giro)

	## Gotas arremessadas. dirx empurra todas para um lado (unidades por segundo).
	func respingo(x: float, y: float, alt: float, u: float, n: int, f: float, s: float, dirx := Vector2.ZERO) -> void:
		if u < 0.0 or u > 1.0:
			return
		for i in n:
			var an := Aju.h(i, s) * TAU
			var v := (0.15 + 0.55 * Aju.h(i, s + 1.0)) * f
			var z := alt + (0.25 + 0.85 * Aju.h(i, s + 2.0)) * f * u - 1.35 * u * u
			if z < 0.0:
				continue
			var e := 0.3 + 0.7 * Aju.h(i, s + 6.0)
			var Y := y + (sin(an) * v * 0.5 + dirx.y * e) * u
			var q := 0.008 + 0.017 * Aju.h(i, s + 3.0)
			poe(18, Y - 0.01, x + (cos(an) * v + dirx.x * e) * u, Y + z, q, q * 1.25, 1.0 - Aju.lim(u, 0.7, 1.0), i * 2.1 + s)

	## Ossos arremessados que quicam, param e se desfazem.
	func ossada(x: float, y: float, alt: float, u: float, n: int, f: float, s: float, k := 0.00095, cranio := true) -> void:
		if u < 0.0 or u > 1.9:
			return
		const G := 2.6
		for i in n:
			var an := Aju.h(i, s) * TAU
			var v := (0.20 + 0.42 * Aju.h(i, s + 1.0)) * f
			var al := (0.55 + 0.75 * Aju.h(i, s + 2.0)) * f
			var t0 := (al + sqrt(al * al + 2.0 * G * alt)) / G
			var z := 0.0
			var d := 0.0
			var vg := 10.0 + 14.0 * Aju.h(i, s + 4.0)
			if u < t0:
				z = alt + al * u - 0.5 * G * u * u
				d = v * u
			else:
				var w := u - t0
				var a2 := al * 0.34
				var t1 := 2.0 * a2 / G
				z = a2 * w - 0.5 * G * w * w if w < t1 else 0.0
				d = v * t0 + v * 0.4 * minf(w, t1)
			var gi := u * vg if u < t0 else t0 * vg + minf(u - t0, 0.2) * 8.0
			var lin := 0 if i == 0 and cranio else (2 if i % 3 == 1 else 1)
			var Y := y + sin(an) * d * 0.5
			osso(lin, i * 5 + gi, x + cos(an) * d, Y + z + 0.010, Y, k * (0.75 + 0.55 * Aju.h(i, s + 5.0)), 1.0, Aju.lim(u, 1.25, 1.9), i, 0.0, gi * 0.12 if lin > 0 else 0.0)

	func poeira(x: float, y: float, u: float, n: int, r: float, s: float, a := 0.6) -> void:
		if u < 0.0 or u > 0.9:
			return
		for i in n:
			var g := Aju.h(i, s) * TAU
			var q := r * (0.3 + 0.8 * Aju.h(i, s + 1.0)) * (1.0 - exp(-u * 5.0))
			var Y := y + sin(g) * q * 0.5
			poe(3, Y - 0.004, x + cos(g) * q, Y + 0.015 + 0.07 * u, 0.040 + 0.07 * u, 0.030 + 0.055 * u, a * (1.0 - u / 0.9), i * 2 + s, u * 0.7)

	func terra(x: float, y: float, u: float, n: int, f: float, s: float) -> void:
		if u < 0.0 or u > 1.3:
			return
		for i in n:
			var an := Aju.h(i, s) * TAU
			var v := (0.16 + 0.30 * Aju.h(i, s + 1.0)) * f
			var z := (0.45 + 0.60 * Aju.h(i, s + 2.0)) * f * u - 1.5 * u * u
			if z >= 0.0:
				var Y := y + sin(an) * v * 0.5 * u
				var tm := 0.006 + 0.013 * Aju.h(i, s + 3.0)
				poe(4, Y, x + cos(an) * v * u, Y + z, tm, tm, 1.0, i * 3.7, 0.0, 0.0, i + u * 6.0 * (Aju.h(i, s + 4.0) - 0.5))

	## Poça de escuridão (placa do Rei do Abismo): cada uso devolve a mesma placa.
	func poca(pl: Cova.Chao, x: float, y: float, r: float, f: float) -> void:
		pl.position = Vector2(x, -y) * U
		pl.material.set_shader_parameter("raio", r)
		pl.material.set_shader_parameter("forca", f * forca)

	func ponta() -> Vector2:
		if is_instance_valid(dono) and dono.has_method("staff_tip"):
			# staff_tip é de onde saem os tiros, na altura da cintura; a cabeça do cajado fica mais alta e mais perto do corpo
			var d: Vector2 = dono.staff_tip() - dono.global_position + Vector2(0, 26)
			var k := 0.85 if float(dono.get("_action_time")) > 0.0 else 0.35
			return rel(dono.global_position + d * k + Vector2(0, -60))
		return Vector2(0, 0.24)

	func peito() -> Vector2:
		return (rel(dono.global_position) if is_instance_valid(dono) else Vector2.ZERO) + Vector2(0, 0.23)

	## Magia juntando na ponta do cajado.
	func orbe(k: float, sangue := false) -> void:
		if k <= 0.0:
			return
		var o := ponta()
		clarao(o.x, o.y, 0.085 * k, 0.75 * k, TOPO, 2.0, not sangue)
		for i in 3:
			if sangue:
				var g := t * 5.0 + i * 2.1
				poe(18, TOPO, o.x + cos(g) * 0.035, o.y + sin(g) * 0.018, 0.012, 0.013, k, i * 3)
			else:
				poe(16, TOPO, o.x + (i - 1) * 0.012, o.y + 0.022, 0.030, 0.050, 0.8 * k, i * 5 + 2)

	## Cópia do corpo de alguém vestida de sombra; `mostra` põe no lugar. null se ele não usa folha de quadros.
	func vulto(quem, sem: float) -> AnimatedSprite2D:
		var de := Aux.corpo_de(quem) if is_instance_valid(quem) else null
		if de == null:
			return null
		var s := AnimatedSprite2D.new()
		s.sprite_frames = de.sprite_frames
		s.offset = de.offset
		s.centered = de.centered
		_esc = (de.global_scale / quem.global_scale).abs()
		var m := ShaderMaterial.new()
		m.shader = VULTO
		m.set_shader_parameter("sem", sem)
		s.material = m
		add_child(s)
		s.visible = false
		return s

	func mostra(s: AnimatedSprite2D, p: Vector2, an: String, f: float, dir: String, k: float, desfaz: float, rastro: float, a: float) -> void:
		if s == null:
			return
		var nome := "%s_%s" % [an, dir]
		if not s.sprite_frames.has_animation(nome):
			nome = "idle_" + dir
			if not s.sprite_frames.has_animation(nome):
				return
		s.visible = true
		s.animation = nome
		var n := s.sprite_frames.get_frame_count(nome)
		s.frame = clampi(int(f), 0, n - 1) if an == "cast" else posmod(int(f), n)
		s.position = Vector2(p.x, -p.y) * U
		s.scale = _esc * k
		s.modulate.a = a * forca
		s.material.set_shader_parameter("desfaz", desfaz)
		s.material.set_shader_parameter("rastro", rastro)
		Cova.Aj.recorte(s)

	func vivos() -> Array:
		return get_tree().get_nodes_in_group("monsters").filter(func(m): return not m.dead and m.visible)

	func avisa(m, vez := 0) -> void:
		if acertou.is_valid() and is_instance_valid(m):
			acertou.call(m, vez)


class Aux:
	static func altura(m) -> float:
		return clampf(float(m.info.get("scale", 1.0)) if m is Monster else 1.0, 0.7, 2.2)

	## Corpo de um personagem ou monstro como AnimatedSprite2D solto (null se ele não usa folha de quadros).
	static func corpo_de(a: Node2D) -> AnimatedSprite2D:
		var v = a.get("visual")
		if v == null or not v.layers.has(-1):
			return null
		return v.layers[-1]._sprite

	static func nasce(pai: Node, c: Cena, onde: Vector2, dono: Node2D, acertou := Callable()) -> Cena:
		c.dono = dono
		c.acertou = acertou
		c.position = onde
		pai.add_child(c)
		return c

	## O golpe levanta o corpo na ponta do espinho e ele cai de volta.
	static func erguer(m: Node2D) -> void:
		if m.get("boss") or m.info.get("dummy", false) or m.has_meta("erguido") or absf(m.visual.position.y) > 1.0:      # já está no ar
			return
		m.set_meta("erguido", true)
		var v: Node2D = m.visual
		var tw := m.create_tween()
		tw.tween_property(v, "position:y", -0.13 * U, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_interval(0.55)
		tw.tween_property(v, "position:y", 0.0, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func(): m.remove_meta("erguido"))

	static func assombrar(m: Node2D, seg: float) -> void:
		var c := Assombro.new()
		c.quem = m
		c.dur = seg
		nasce(m.get_parent(), c, m.global_position, null)


# ------------------------------------------------------------ 8 · Escudo de Osso
## Seis crânios saltam da terra e giram com ossos e costelas; `golpe` quebra um deles.
class Escudo:
	extends Cena
	const N := 6
	var quebra := {}               # crânio -> [instante, lugar]
	var fim_t := -1.0
	var fr := 1.0

	func montar() -> void:
		dur = 0.0

	func lugar(i: int, tt: float) -> Array:
		var g := i / float(N) * TAU + tt * 1.75
		return [cos(g) * 0.235, sin(g) * 0.118, 0.20 + 0.055 * sin(tt * 2.1 + i * 2.1), g]

	func inteiros() -> Array:
		return range(N).filter(func(i): return not quebra.has(i))

	## Quebra o crânio mais perto de quem bateu até sobrarem `ficam`.
	func golpe(ficam: int) -> void:
		var de := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * U * 0.3
		var bd := 4.0
		for m in vivos():
			var d := Rules.gdist(m.global_position, global_position)
			if d < bd:
				bd = d
				de = m.global_position - global_position
		de = Vector2(de.x, -de.y) / U
		while inteiros().size() > maxi(0, ficam):
			var melhor := -1
			var md := 1.0e9
			for i in inteiros():
				var p := lugar(i, t)
				var dd := Vector2(p[0] - de.x, 2.0 * (p[1] - de.y)).length()
				if dd < md:
					md = dd
					melhor = i
			quebra[melhor] = [t, lugar(melhor, t)]
			treme(1.2, 0.2)

	func acabar() -> void:
		if fim_t < 0.0:
			golpe(0)
			fim_t = t
			dur = t + 2.0

	func quadro() -> void:
		if is_instance_valid(dono):
			global_position = dono.global_position
		else:
			acabar()      # o dono saiu do jogo: a cena é filha do mundo e ficaria girando para sempre
		for i in N:
			var w0 := t - i * 0.07
			if w0 < 0.0:
				continue
			var nas := Aju.lim(w0, 0.0, 0.55)
			var e := Aju.sv(nas)
			var p := lugar(i, t)
			var ax := cos(p[3]) * 0.33
			var ay := sin(p[3]) * 0.165
			if w0 < 0.8:
				terra(ax, ay, w0, 5, 0.55, i * 3)
				poeira(ax, ay, w0, 4, 0.07, i)
			if not quebra.has(i):
				var X := lerpf(ax, p[0], e)
				var Y := lerpf(ay, p[1], e)
				var alt := lerpf(-0.02, p[2], e) + 0.16 * sin(nas * PI)
				osso(0, (p[3] + PI / 2.0 + 0.5) / TAU * 16.0, X, Y + alt, Y, 0.00118, 1.0, 0.0, 0.0, 0.8)
				for j in 3:
					var q := lugar(i, t - 0.05 * (j + 1))
					var k := (1.0 - j * 0.22) * e
					poe(16, q[1] + 0.004, q[0] * lerpf(1.4, 1.0, e), q[1] + alt + 0.005, 0.050 * k, 0.066 * k, 0.62 * e * (1.0 - j * 0.18), i * 7 + j * 3)
			else:
				var w: float = t - quebra[i][0]
				var q: Array = quebra[i][1]
				if w > 1.9:
					continue
				ossada(q[0], q[1], q[2], w, 7, 0.72, i * 5 + 2, 0.00066, false)
				if w < 0.25:
					clarao(q[0], q[1] + q[2], 0.19 * (1.0 + w), 1.0 - w / 0.25, q[1] - 0.05, i, true)
				if w < 0.7:
					for j in 4:
						poe(16, q[1] - 0.02, q[0] + (Aju.h(j, i) - 0.5) * 0.12 * (1.0 + w * 2.0), q[1] + q[2] + (Aju.h(j, i + 3) - 0.5) * 0.10 + w * 0.10, 0.065, 0.085, 1.0 - w / 0.7, j * 3 + i)
					luz(q[0], q[1], -0.5, 0.8 * (1.0 - Aju.lim(w, 0.0, 0.5)))
		# anel de ossos longos e costelas, girando ao contrário por dentro
		var so := Aju.lim(t, 0.35, 1.0)
		var fim := Aju.lim(t, fim_t, fim_t + 0.25) if fim_t >= 0.0 else 0.0
		if fim < 1.0 and so > 0.0:
			for i in 9:
				var g := i / 9.0 * TAU - t * 2.4
				var r := 0.165 + 0.02 * sin(t * 3.0 + i)
				var Y := sin(g) * r * 0.5
				osso(2 if i % 3 == 2 else 1, t * 7.0 + i * 3, cos(g) * r, Y + (0.10 + 0.23 * Aju.h(i, 3.0) + 0.02 * sin(t * 4.0 + i * 2)) * Aju.sv(so), Y, 0.00078, 1.0, fim * 0.9, i, 0.0, sin(t * 2.0 + i) * 0.6)
			fumo(0, 0, 4, 0.20, 3.0, 0.30 * so * (1.0 - fim), 0.0)
			luz(0, 0, -0.75, 0.45 * so * (1.0 - fim))
		if fim_t >= 0.0:
			ossada(0, 0, 0.2, t - fim_t, 12, 0.95, 77.0, 0.00074, false)
			onda(0, 0, t - fim_t, 0.62, -1.0, 0.7)


## Chamado a cada quadro com o estado do escudo de quem o carrega (fr = quanto resta, 0 a 1).
static func escudo_estado(dono: Node2D, ativo: bool, fr: float) -> void:
	var e = dono.get_meta("escudo_osso") if dono.has_meta("escudo_osso") else null
	if not is_instance_valid(e):
		e = null
	if e != null and (not ativo or fr > e.fr + 0.02):      # acabou, ou foi lançado de novo
		if ativo:
			e.queue_free()
		else:
			e.acabar()
		dono.remove_meta("escudo_osso")
		e = null
	if not ativo:
		return
	if e == null:
		e = Escudo.new()
		e.fr = fr
		dono.set_meta("escudo_osso", e)
		Aux.nasce(dono.get_parent(), e, dono.global_position, dono)
	elif fr < e.fr - 0.0005:
		e.golpe(clampi(mini(e.inteiros().size() - 1, ceili(fr * Escudo.N)), 1, Escudo.N))
		e.fr = fr


# ------------------------------------------------------------ 12 · Espinhos de Osso
## A fenda corre pelo chão e os espinhos rompem atrás dela, cada vez maiores.
class Espinhos:
	extends Cena
	const SAI := 0.16
	var gd := Vector2.RIGHT        # direção na grade
	var alc := 7.0                 # quadrados
	var _fim := Vector2.ONE        # em unidades
	var _corre := 0.6
	var _n := 12
	var _dir := 0
	var _chao: Cova.Chao
	var _pegos := {}               # monstro -> [instante, lugar]

	func montar() -> void:
		_fim = rel(global_position + Iso.to_screen(gd * alc))
		var L := _fim.length()
		_corre = clampf(0.50 * L, 0.35, 0.75)
		_n = clampi(roundi(11.0 * Vector2(_fim.x, _fim.y * 1.6).length()), 8, 20)
		_dir = Iso.DIRS.find(Iso.dir_from_vector(Vector2(_fim.x, -_fim.y)))
		dur = 4.6
		_chao = Cova.Chao.new()
		_chao.area = Rect2(-(absf(_fim.x) + 0.2) * U, -(absf(_fim.y) + 0.15) * U, (absf(_fim.x) + 0.2) * 2.0 * U, (absf(_fim.y) + 0.15) * 2.0 * U)
		var m := ShaderMaterial.new()
		m.shader = FENDA
		m.set_shader_parameter("un", U)
		m.set_shader_parameter("alvo", Vector2(_fim.x, _fim.y * 2.0))
		_chao.material = m
		_chao.z_index = -3
		add_child(_chao)
		treme(1.4, _corre + SAI)

	func quadro() -> void:
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 0.5, 0.9)))
		var v := t - SAI
		var an := Aju.lim(v, 0.0, _corre)
		var some := Aju.lim(v, 2.6, 3.5)
		_chao.material.set_shader_parameter("avanco", minf(1.0, an * 1.10 + 0.02))
		_chao.material.set_shader_parameter("forca", (1.0 - Aju.lim(v, 3.0, 4.0)) * forca if v > 0.0 else 0.0)
		var lado := Vector2(-_fim.y * 2.0, _fim.x * 0.5).normalized()      # de través, no plano do chão
		for i in _n:
			var q := (i + 0.9) / _n
			var w := v - q * _corre
			if w < 0.0 or some >= 1.0:
				continue
			var ult := i >= _n - 3
			var p := _fim * q + lado * (0.032 if i % 2 == 1 else -0.032) * (0.6 if ult else 1.0) + Vector2(Aju.h(i, 2.0) - 0.5, 0) * 0.045
			var tm := (0.00215 if ult else lerpf(0.00095, 0.00165, q)) * (0.9 + 0.25 * Aju.h(i, 5.0))
			var so := 1.0 - pow(1.0 - w / 0.09, 2.0) if w < 0.09 else 1.0 + 0.10 * exp(-(w - 0.09) * 14.0) * cos((w - 0.09) * 46.0)
			var e := so - Aju.sv(Aju.lim(v, 2.7 + 0.04 * i, 3.3 + 0.04 * i))
			if e > 0.01:
				folha("espinho", posmod(_dir + (-1 if Aju.h(i, 8.0) > 0.7 else 0), 8), i % 3, p.y - 0.002 * (i % 2), p.x, p.y - 170.0 * tm * (1.0 - e), tm, 1.0, e / 1.25, i, 2.0 * (1.0 - Aju.lim(w, 0.3, 1.4)))
			terra(p.x, p.y, w, 7 if ult else 4, 0.85 if ult else 0.62, i * 7)
			poeira(p.x, p.y, w, 4, 0.13 if ult else 0.085, i * 3, 0.75)
			if w < 0.22:
				clarao(p.x, p.y + 0.05, 0.11, 0.5 * (1.0 - w / 0.22), p.y - 0.02, i, true)
			luz(p.x, p.y, -0.42, 0.55 * (1.0 - Aju.lim(w, 0.1, 0.8)))
		if v > 0.0 and v < _corre + 0.1:
			var og := Iso.to_grid(global_position)
			for m in vivos():
				if _pegos.has(m):
					continue
				var d := Iso.to_grid(m.global_position) - og
				var x := d.dot(gd)
				if x > 0.0 and x <= (alc + 0.3) * minf(1.0, v / _corre) and absf(d.cross(gd)) <= LARGURA:
					_pegos[m] = [t, rel(m.global_position)]
					Aux.erguer(m)
					avisa(m)
		for m in _pegos:
			var i := fposmod(_pegos[m][1].x * 7.0, 9.0)
			var w: float = t - _pegos[m][0]
			var p: Vector2 = _pegos[m][1]
			respingo(p.x, p.y, 0.20, w, 9, 0.75, i * 9.0 + 1.0)
			estouro(p.x, p.y + 0.20, w, 0.17, 0.5, i * 3.0 + 1.0, p.y - 0.03)
			mancha(p.x, p.y - 0.01, 0.13 * Aju.lim(w, 0.1, 0.9), 1.0 - Aju.lim(t, 3.6, 4.5), i)


static func espinhos(pai: Node, dono: Node2D, gd: Vector2, alcance: float, acertou := Callable()) -> void:
	var c := Espinhos.new()
	c.gd = gd
	c.alc = alcance
	Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 16 · Garras da Sombra
## A sombra do jogador se solta, corre até o alvo, cresce atrás dele, rasga três vezes e volta.
class Garras:
	extends Cena
	const RITMO := 1.35
	const G := [2.55, 2.95, 3.40]
	const CHE := 2.15
	const VOLTA := 5.0
	var alvo: Node2D
	var _e := Vector2.ZERO
	var _gr := 1.0
	var _vulto: AnimatedSprite2D
	var _rastros: Array = []
	var _pl: Cova.Chao
	var _b := Vector2.ZERO
	var _a0 := Vector2.ZERO

	func montar() -> void:
		dur = (VOLTA - 0.6) / RITMO + 0.4
		_pl = Aju.placa(self, 1.0, 0.42)
		_gr = Aux.altura(alvo) if is_instance_valid(alvo) else 1.0
		_vulto = vulto(dono, 1.0)
		if _vulto != null:
			_rastros = [vulto(dono, 2.0), vulto(dono, 3.0)]

	func _caminho(q: float) -> Vector2:
		return _a0.lerp(_b, q) + Vector2(0, 0.17 * sin(q * PI) * minf(1.0, _b.length()))

	func quadro() -> void:
		var T := t * RITMO + 0.6
		if is_instance_valid(alvo) and not alvo.dead:
			_e = rel(alvo.global_position)
		if is_instance_valid(dono):
			_a0 = rel(dono.global_position)
		var d := Vector2(_e.x - _a0.x, (_e.y - _a0.y) * 2.0).normalized()
		if d == Vector2.ZERO:
			d = Vector2.RIGHT
		_b = _e + Vector2(d.x, d.y * 0.5) * 0.21 * maxf(1.0, _gr)
		orbe(Aju.lim(T, 0.6, 0.8) * (1.0 - Aju.lim(T, 1.5, 2.0)))
		if _vulto != null:
			_vulto.visible = false
		for s in _rastros:
			s.visible = false
		var xr := -signf(_b.x - _a0.x)
		var po := Aju.sv(Aju.lim(T, 0.65, 1.0)) * (1.0 - Aju.lim(T, 1.2, 1.7))
		if T < 0.95:
			poca(_pl, _a0.x, _a0.y, 0.24 * po, po)
		elif T < CHE:
			var q := Aju.sv(Aju.lim(T, 0.95, CHE))
			var er := Aju.lim(T, 0.95, 1.3)
			var p := _caminho(q)
			var v := _caminho(minf(1.0, q + 0.04)) - _caminho(q - 0.02)
			var dir := Iso.dir_from_vector(Vector2(v.x, -v.y))
			for j in _rastros.size():
				var w := q - 0.09 * (j + 1)
				if w > 0.0:
					mostra(_rastros[j], _caminho(w), "run", T * 14.0 - (j + 1) * 2, dir, 1.08, 0.47 + 0.12 * j, xr, 0.36 - 0.12 * j)
			mostra(_vulto, p, "run", T * 14.0, dir, 1.08, 0.55 * (1.0 - er) + 0.12, 0.7 * xr, 1.0)
			negras(p.x, p.y, 1.0, 0.8, 3.0, 4)
			poca(_pl, p.x, p.y, 0.17, 1.0)
			luz(p.x, p.y, -0.45, 0.5)
		elif T < VOLTA:
			var rec := Aju.sv(Aju.lim(T, 3.95, VOLTA))
			if rec <= 0.0:
				var an := "idle"
				var f := T * 5.0
				var av := 0.0
				for g: float in G:
					var u := T - g + 0.20
					if u > 0.0 and u < 0.42:
						an = "cast"
						f = u / 0.07
						av = 0.055 * sin(u / 0.42 * PI)
				var k := 1.08 + 0.30 * Aju.sv(Aju.lim(T - CHE, 0.0, 0.35))
				mostra(_vulto, _b - Vector2(d.x, d.y * 0.5) * av, an, f, Iso.dir_from_vector(Vector2(-d.x, d.y * 0.5)), k * minf(1.25, maxf(1.0, _gr)), 0.06, 0.0, 1.0)
				negras(_b.x, _b.y - 0.004, 1.3, 0.95, 5.0, 6)
				poca(_pl, _b.x, _b.y, 0.25, 1.0)
			else:
				var p := _b.lerp(_a0, rec)
				for j in 5:
					var q := _b.lerp(_a0, maxf(0.0, rec - 0.05 * j))
					negras(q.x, q.y - 0.02, 0.9 - 0.12 * j, 0.85 * (1.0 - Aju.lim(rec, 0.88, 1.0)), j, 3)
				poca(_pl, p.x, p.y, 0.20 * (1.0 - Aju.lim(rec, 0.85, 1.0)), 1.0)
			luz(_b.x, _b.y, -0.6, 0.6 * (1.0 - rec))
		else:
			poca(_pl, 0, 0, 0.0, 0.0)
		var giros := [0.55, -2.55, 0.15]
		var tams := [1.0, 1.05, 1.45]
		for i in 3:
			var w: float = T - G[i]
			if w < 0.0 or w > 0.55:
				continue
			var k: float = tams[i] * lerpf(1.0, _gr, 0.6)
			var y := _e.y + 0.24 * _gr
			garra(_e.x, y, _e.y - 0.07, 0.27 * k, 0.21 * k, giros[i], Aju.lim(w, 0.0, 0.16) * 0.62 + Aju.lim(w, 0.16, 0.55) * 0.38, 1.0 - Aju.lim(w, 0.32, 0.55), i * 3)
			clarao(_e.x, y, 0.17 * k, 0.42 * (1.0 - Aju.lim(w, 0.0, 0.18)), _e.y - 0.06, i, true)
			respingo(_e.x, _e.y, 0.24 * _gr, w, 9, 0.7, i * 5, Vector2(-d.x, -d.y * 0.5) * 0.25)
			luz(_e.x, _e.y, -0.7, 0.7 * (1.0 - Aju.lim(w, 0.0, 0.4)))
		for i in 3:
			if T >= G[i] and not _marcos.has("g%d" % i):
				_marcos["g%d" % i] = true
				treme(1.2 * tams[i], 0.2)
				avisa(alvo, i)
		if T > G[2]:
			mancha(_e.x, _e.y, 0.15 * Aju.lim(T, G[2] + 0.2, G[2] + 1.0), 1.0 - Aju.lim(t, dur - 0.6, dur), 5.0)


static func garras(pai: Node, dono: Node2D, alvo: Node2D, acertou := Callable()) -> void:
	var c := Garras.new()
	c.alvo = alvo
	Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 20 · Sangria
## O corte abre, o inimigo pinga sangue por onde anda e a cada pulso o sangue volta. acertou(m, 0) = corte, 1 a 6 = pulsos.
class Sangria:
	extends Cena
	const HIT := 0.30
	const PULSO := 0.7
	const N := 6
	const VOLTA := 0.62
	var alvo: Node2D
	var _e := Vector2.ZERO
	var _gr := 1.0
	var _de := {}                  # pulso -> de onde saiu
	var _pingos: Array = []        # [lugar, instante, raio]
	var _prox := HIT
	var _morreu := -1.0
	var _lado := Vector2.RIGHT

	func montar() -> void:
		dur = HIT + PULSO * (N + 1) + 1.6
		if is_instance_valid(alvo):
			_gr = Aux.altura(alvo)

	func quadro() -> void:
		var vivo: bool = is_instance_valid(alvo) and not alvo.dead
		if vivo:
			_e = rel(alvo.global_position)
		elif _morreu < 0.0:
			_morreu = t
			dur = minf(dur, t + 2.6)
		var pe := peito()
		_lado = Vector2(signf(_e.x - pe.x), 0)
		orbe(Aju.lim(t, 0.0, 0.12) * (1.0 - Aju.lim(t, 0.7, 1.0)), true)
		var x := _e.x
		var y := _e.y
		var w := t - HIT
		if t >= HIT and not _marcos.has("corte"):
			_marcos.corte = true
			treme(1.6, 0.22)
			avisa(alvo, 0)
		if w > -0.12 and w < 0.6:
			garra(x, y + 0.21 * _gr, y - 0.06, 0.34 * _gr, 0.24 * _gr, -0.62, Aju.lim(w, -0.12, 0.10) * 0.6 + Aju.lim(w, 0.10, 0.6) * 0.4, 1.0 - Aju.lim(w, 0.35, 0.6), 2.0, true)
		if w > 0.0:
			respingo(x, y, 0.22 * _gr, w, 18, 0.95, 3.0, _lado * 0.35)
			estouro(x + 0.03, y + 0.22 * _gr, w, 0.24, 0.55, 2.0, y - 0.05)
			if w < 0.25:
				clarao(x, y + 0.21 * _gr, 0.24, 1.0 - w / 0.25, y - 0.04)
		if w > 0.0 and vivo and w < PULSO * N + 0.2:
			gotas(x - 0.01, y + 0.19 * _gr, 7, 0.055, 4.0, 1.0, 0.21 * _gr)
			garra(x - 0.005, y + 0.215 * _gr, y - 0.05, 0.085, 0.050, -0.62, 0.44, 0.95, 2.0, true)
			if t >= _prox:
				_prox = t + 0.36
				var i := _pingos.size()
				_pingos.append([Vector2(x + (Aju.h(i, 1.0) - 0.5) * 0.05, y + (Aju.h(i, 2.0) - 0.5) * 0.03 - 0.005), t, (0.035 + 0.045 * Aju.h(i, 3.0)) * (1.7 if i == 0 else 1.0)])
		var some := 1.0 - Aju.lim(t, dur - 0.9, dur)
		for i in _pingos.size():
			var p: Array = _pingos[i]
			mancha(p[0].x, p[0].y, p[2] * Aju.lim(t, p[1], p[1] + 0.25), some, i * 1.7)
		if _morreu > 0.0:
			mancha(x, y, 0.14 * Aju.lim(t, _morreu + 0.2, _morreu + 1.2), some, 9.0)
		for k in N:
			var g := HIT + PULSO * (k + 1)
			var u := t - g
			if u >= 0.0 and not _de.has(k) and vivo:
				_de[k] = Vector2(x, y + 0.21 * _gr)
				avisa(alvo, k + 1)
			if not _de.has(k) or u > 1.1:
				continue
			var a: Vector2 = _de[k]
			fio(a, pe, 0.16 if k % 2 == 1 else -0.10, 0.026, 0.0, k * 2.3, Aju.lim(u, 0.0, VOLTA) * 1.02 + 1.05 * Aju.lim(u, 0.40, 1.0), 0.95)
			for j in 7:
				var q := Aju.lim(u - j * 0.045, 0.0, VOLTA)
				if q > 0.0 and q < 1.0:
					var e := Aju.sv(q)
					var m := a.lerp(pe, e) + Vector2(0, (0.10 + 0.15 * Aju.h(j, k)) * sin(e * PI) * (1.0 if Aju.h(j, k + 2) > 0.3 else -0.5))
					var z := 0.015 + 0.012 * Aju.h(j, k + 5)
					poe(18, TOPO, m.x, m.y, z, z * 1.1, 1.0, j * 3 + k)
			var pul := exp(-(u - VOLTA) * 6.0) if u > VOLTA else 0.0
			if pul > 0.05:
				clarao(pe.x, pe.y, 0.17, 0.55 * pul, TOPO)
				luz(pe.x, pe.y - 0.23, 0.6, 0.7 * pul)


static func sangria(pai: Node, dono: Node2D, alvo: Node2D, acertou := Callable()) -> void:
	var c := Sangria.new()
	c.alvo = alvo
	Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 24 · Medo
## O rosto se ergue atrás do Necromancer, abre a boca e grita: quem está em volta foge.
class Medo:
	extends Cena
	const GRITA := 0.85
	var raio := 4.5                # quadrados
	var dura := 3.0
	var _rosto: Sprite2D
	var _pl: Cova.Chao
	var _pegos := {}

	func montar() -> void:
		dur = 3.6
		_pl = Aju.placa(self, 1.0, 0.95)
		_rosto = Sprite2D.new()
		_rosto.texture = ROSTO
		_rosto.region_enabled = true
		var m := ShaderMaterial.new()
		m.shader = ROSTO_SH
		m.set_shader_parameter("quadro", Vector2(320, 384))
		_rosto.material = m
		add_child(_rosto)

	func quadro() -> void:
		if is_instance_valid(dono):
			global_position = dono.global_position
		var so := Aju.sv(Aju.lim(t, 0.10, GRITA - 0.08))
		var som := 1.0 - Aju.lim(t, 2.6, 3.4)
		var ab := Aju.lim(t, GRITA - 0.12, GRITA + 0.16) * (1.0 - 0.55 * Aju.lim(t, 2.2, 2.9))
		var gr := Aju.lim(t, GRITA, GRITA + 0.1) * (1.0 - Aju.lim(t, 2.1, 2.5))
		var k := 0.00215 * (0.80 + 0.20 * so + 0.08 * ab)
		var fy := 0.34 + 0.32 * so
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 1.6, 2.0)))
		var X := sin(t * 61.0) * gr * 0.006
		var Y := fy + sin(t * 53.0) * gr * 0.006
		var q := mini(7, roundi(ab * 7.0))
		var a := so * som * forca
		_rosto.visible = a > 0.01
		_rosto.region_rect = Rect2(q * 320, 0, 320, 384)
		_rosto.material.set_shader_parameter("reg", Vector4(q / 8.0, 0.0, 1.0 / 8.0, 1.0))
		_rosto.material.set_shader_parameter("boca", ab)
		_rosto.position = Vector2(0, -0.07 * U)                      # logo atrás do jogador
		_rosto.scale = Vector2(1.55, 1.0) * k * U
		_rosto.offset = Vector2(X, -Y + 0.07) * U / _rosto.scale
		_rosto.modulate.a = a
		if a > 0.0:
			for i in 7:
				var g := (i / 6.0 - 0.5) * 4.0
				poe(16, 0.13, X + sin(g) * 0.205, Y + 0.115 + cos(g) * 0.185, 0.135, 0.20 * (0.8 + 0.5 * Aju.h(i, 6.0)), 0.95 * so * som, i * 5 + 2, 0.0, 0.0, -g * 0.35)
			for i in 5:
				var v := i / 4.0
				poe(16, 0.13, (1.0 if i % 2 == 1 else -1.0) * (0.05 + 0.10 * sin(v * PI + 0.6) * Aju.h(i, 9.0)), 0.16 + (fy - 0.22) * v, 0.20, 0.26, 0.95 * so * som, i * 7 + 1)
			for i in 6:
				var g := (i / 5.0 - 0.5) * 2.5
				poe(16, 0.13, g * 0.24, 0.09 + 0.16 * (1.0 - absf(g) / 1.4) * so, 0.19, 0.26 * (0.7 + 0.6 * Aju.h(i, 4.0)), 0.92 * so * som, i * 3)
			fumo(0, 0.13, 5, 0.34, 5.0, 0.55 * so * som, 0.0)
		poca(_pl, 0, 0, 0.50 * so * som, so * som)
		luz(0, -0.05, -1.4, 0.55 * so * som + 0.75 * gr)
		if gr > 0.0:
			poe(22, TOPO, 0, fy - 0.07, 0.95, 0.74, 0.62 * gr, 4.0, fposmod((t - GRITA) * 0.95, 1.0))
		for d in [0.0, 0.42, 0.84]:
			onda(0, 0, t - GRITA - d, 1.35, -1.0, 1.0)
		if t >= GRITA and not _marcos.has("grito"):
			_marcos.grito = true
			treme(2.6, 1.3)
		if t > GRITA and t < GRITA + 0.8:
			for m in vivos():
				var d := Rules.gdist(global_position, m.global_position)
				if not _pegos.has(m) and d <= raio + 0.3 and d <= (t - GRITA) * 14.0 + 0.8:
					_pegos[m] = true
					avisa(m)
					if _pegos.size() <= 16:
						Aux.assombrar(m, dura)


## Fiapos de sombra na cabeça de quem está com medo.
class Assombro:
	extends Cena
	var quem: Node2D
	var alto := 0.32

	func montar() -> void:
		alto = 0.30 * Aux.altura(quem)

	func quadro() -> void:
		if not is_instance_valid(quem) or quem.dead:
			queue_free()
			return
		global_position = quem.global_position
		var m := Aju.lim(t, 0.0, 0.2) * (1.0 - Aju.lim(t, dur - 0.5, dur))
		for j in 3:
			var w := fposmod(t * 1.1 + j / 3.0, 1.0)
			poe(16, -0.02, (Aju.h(j, 2.0) - 0.5) * 0.10, alto + 0.06 * w, 0.040, 0.062, 0.85 * m * sin(w * PI), j * 3.0)


static func medo(pai: Node, dono: Node2D, raio: float, dura: float, acertou := Callable()) -> void:
	var c := Medo.new()
	c.raio = raio
	c.dura = dura
	Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 28 · Lança de Sangue
## Fios de sangue viram uma lança que atravessa todos em linha reta; de cada um o sangue volta ao peito.
class Lanca:
	extends Cena
	const SOLTA := 0.42
	const VEL := 2.4               # unidades por segundo
	const ALT := 0.17
	const DEVOLVE := 0.85          # do acerto até o sangue chegar
	var gd := Vector2.RIGHT
	var alc := 7.0
	var _fim := Vector2.ONE
	var _dir := Vector2.RIGHT
	var _lin := 0
	var _giro := 0.0
	var _voo := 0.6
	var _pegos: Array = []         # [instante, lugar, tamanho]
	var _vistos := {}

	func montar() -> void:
		_fim = rel(global_position + Iso.to_screen(gd * alc))
		_dir = _fim.normalized()
		_voo = _fim.length() / VEL
		var a := atan2(_fim.y * 2.0, _fim.x)
		_lin = posmod(roundi(a / TAU * 16.0), 16)
		var b := _lin / 16.0 * TAU
		_giro = wrapf(_dir.angle() - atan2(sin(b) * 0.5, cos(b)), -PI, PI)
		dur = SOLTA + _voo + 2.6

	func quadro() -> void:
		var pe := peito()
		var p0 := _dir * 0.17 + Vector2(0, ALT)
		orbe(Aju.lim(t, 0.0, 0.08) * (1.0 - Aju.lim(t, SOLTA, SOLTA + 0.15)), true)
		if t < SOLTA:
			var f := Aju.lim(t, 0.0, SOLTA - 0.05)
			for j in 8:
				var g := j * 0.785 + t * 5.0
				var r := 0.26 * (1.0 - 0.35 * f)
				fio(p0 + Vector2(cos(g) * r, sin(g) * r * 0.75), p0, 0.05 if j % 2 == 1 else -0.05, 0.024, 0.0, j * 1.7, Aju.lim(t, j * 0.015, 0.18 + j * 0.015) + 1.02 * Aju.lim(t, 0.20 + j * 0.01, SOLTA), 1.0)
			clarao(p0.x, p0.y, 0.10 + 0.13 * f, 0.55 * f, TOPO)
			folha("lanca", int(t * 16.0) % 4, _lin, TOPO, p0.x, p0.y, 0.0031 * Aju.sv(f), Aju.lim(f, 0.05, 0.3), 0.0, 0.0, 0.0, _giro)
			luz(0, 0, 0.6, 0.5 * f)
		var u := t - SOLTA
		if u >= 0.0 and u < _voo + 0.12:
			if not _marcos.has("solta"):
				_marcos.solta = true
				treme(1.2, 0.18)
			var al := 1.0 - Aju.lim(u, _voo, _voo + 0.12)
			var c := p0 + _dir * VEL * u
			var zz := c.y - ALT - 0.02
			folha("lanca", int(t * 30.0) % 4, _lin, zz, c.x, c.y, 0.0034, al, 0.0, 1.0, 0.0, _giro)
			var cauda := minf(0.60, (c - p0).length() + 0.02)
			for j in 4:
				fio(c - _dir * cauda, c - _dir * 0.05, (j - 1.5) * 0.05, 0.046 - 0.006 * j, 0.0, j * 2 + 1, 1.02, 0.95 * al, false)
			for j in 12:
				var w := Aju.h(j, 2.0) * 0.5
				var p := p0 + _dir * VEL * maxf(0.0, u - w * 0.5) + Vector2(0, (Aju.h(j, 4.0) - 0.5) * 0.10 - 0.7 * w * w)
				poe(18, zz + 0.02, p.x, p.y, 0.007 + 0.010 * Aju.h(j, 5.0), 0.010, (1.0 - w) * al, j)
			clarao(c.x + _dir.x * 0.12, c.y + _dir.y * 0.12, 0.17, 0.6 * al, zz - 0.01)
			luz(c.x, c.y - ALT, 0.7, 0.95 * al)
			if u < 0.16:
				clarao(p0.x, p0.y, 0.26, 1.0 - u / 0.16, TOPO)
			var og := Iso.to_grid(global_position)
			var chega := alc * minf(1.0, (0.17 + 0.12 + VEL * u) / _fim.length())
			for m in vivos():
				if _vistos.has(m):
					continue
				var d := Iso.to_grid(m.global_position) - og
				var x := d.dot(gd)
				if x > -0.2 and x <= chega + 0.2 and absf(d.cross(gd)) <= LARGURA:
					_vistos[m] = true
					_pegos.append([t, rel(m.global_position), Aux.altura(m)])
					treme(1.4, 0.18)
					avisa(m)
		onda(0, 0, u, 0.4, 1.0, 0.5)
		var some := 1.0 - Aju.lim(t, dur - 0.7, dur)
		for i in _pegos.size():
			var w: float = t - _pegos[i][0]
			var p: Vector2 = _pegos[i][1]
			var h: float = 0.20 * _pegos[i][2]
			respingo(p.x, p.y, h, w, 14, 1.0, i * 7 + 3, _dir * 0.65)
			estouro(p.x + _dir.x * 0.07, p.y + h, w, 0.25, 0.60, i * 5 + 1, p.y - 0.04)
			if w < 0.2:
				clarao(p.x, p.y + h, 0.22, 1.0 - w / 0.2, p.y - 0.05)
			mancha(p.x + _dir.x * 0.10, p.y + _dir.y * 0.10, 0.15 * Aju.lim(w, 0.1, 0.8), some, i * 2.3)
			mancha(p.x + _dir.x * 0.25, p.y + _dir.y * 0.25, 0.07 * Aju.lim(w, 0.2, 0.6), some, i * 2.3 + 5.0)
			if i < 10:
				var v := w - 0.12
				for j in 2:
					fio(p + Vector2(0, h - 0.04 + 0.05 * j), pe, (-0.09 if j == 1 else 0.13) - 0.02 * (i % 4), 0.034 - 0.008 * j, 0.0, i * 3 + j * 2, Aju.lim(v, 0.0, 0.5) * 1.02 + 1.05 * Aju.lim(v, 0.40, 1.0), 1.0)
			var pul := exp(-(w - DEVOLVE) * 4.0) if w > DEVOLVE else 0.0
			if pul > 0.05:
				clarao(pe.x, pe.y, 0.18, 0.55 * pul, TOPO)
				luz(pe.x, pe.y - 0.23, 0.6, 0.7 * pul)


static func lanca(pai: Node, dono: Node2D, gd: Vector2, alcance: float, acertou := Callable()) -> void:
	var c := Lanca.new()
	c.gd = gd
	c.alc = alcance
	Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 32 · Explosão de Cadáver
## Fios de sangue correm até os corpos, que incham e estouram um depois do outro. explode(i, lugar) vem em cada estouro.
class Explosao:
	extends Cena
	const COMECA := 0.95
	const ECO := 1.2
	var corpos: Array = []         # [lugar no mundo, folha .json, direção, tamanho]
	var explode := Callable()
	var eco := false               # conjunto Cataclismo: cada corpo estoura de novo, com metade do dano
	var _c: Array = []             # [centro, desenho, instante, raio]

	static func quando(i: int, n: int) -> float:
		return COMECA + minf(0.26, 2.4 / maxf(1.0, n)) * i

	func montar() -> void:
		for i in corpos.size():
			var c: Array = corpos[i]
			var item: EquipmentItem = Actor.sprite_body(str(c[1])) if str(c[1]) != "" else null
			var s: AnimatedSprite2D = null
			var pe := rel(c[0])
			var meio := pe
			if item != null and item.sprite_frames.has_animation("death_" + str(c[2])):
				var info := Cova.Aj.corpo_caido(str(c[1]), str(c[2]))
				var esc: float = item.sprite_scale * float(c[3])
				s = AnimatedSprite2D.new()
				s.sprite_frames = item.sprite_frames
				s.offset = item.anchor
				s.scale = Vector2.ONE * esc
				s.animation = "death_" + str(c[2])
				s.frame = s.sprite_frames.get_frame_count(s.animation) - 1
				var m := ShaderMaterial.new()
				m.shader = INCHA
				m.set_shader_parameter("meio", Vector2(info[0], info[1]))
				m.set_shader_parameter("corpo", clampf(float(info[2]) / 155.0, 0.6, 2.5))
				m.set_shader_parameter("sem", i * 2.0)
				s.material = m
				add_child(s)
				s.position = c[0] - global_position
				Cova.Aj.recorte(s)
				meio = pe + Vector2(info[0], -info[1]) * esc / U
			_c.append([meio, s, quando(i, corpos.size()), clampf(float(c[3]), 0.8, 1.8)])
		dur = quando(maxi(0, corpos.size() - 1), corpos.size()) + 2.6 + (ECO if eco else 0.0)

	func quadro() -> void:
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, dur - 2.6, dur - 2.2)), true)
		var p0 := ponta()
		var cheio := _c.size() <= 6     # muitos corpos: menos peças em cada um
		for i in _c.size():
			var x: float = _c[i][0].x
			var y: float = _c[i][0].y
			var te: float = _c[i][2]
			var gr: float = _c[i][3]
			var u := t - te
			var pr := pow(Aju.lim(t, te - 0.70, te), 1.4)
			var s: AnimatedSprite2D = _c[i][1]
			if u < 0.0:
				if s != null:
					s.material.set_shader_parameter("pressao", pr)
					s.position = corpos[i][0] - global_position + Vector2(sin(t * 63.0 + i), sin(t * 51.0)) * pr * 1.2
					s.modulate.a = forca
				if pr > 0.0:
					luz(x, y, 0.45, 0.75 * pr)
				mancha(x, y - 0.005, 0.13 * gr * Aju.lim(t, 0.0, 0.4), 1.0, i * 1.9)
				fio(p0, Vector2(x, y + 0.05), 0.08 if i % 2 == 1 else -0.08, 0.020, 0.0, i * 2, Aju.lim(t, 0.05 + 0.02 * i, 0.40 + 0.02 * i) + 1.03 * Aju.lim(t, 0.55 + 0.02 * i, 0.95 + 0.02 * i), 0.85)
				continue
			if s != null and s.visible:
				s.visible = false
				treme(2.4, 0.26)
				if explode.is_valid():
					explode.call(i, global_position + Vector2(x, -y) * U, 1.0)
			elif s == null and not _marcos.has(i):
				_marcos[i] = true
				treme(2.4, 0.26)
				if explode.is_valid():
					explode.call(i, global_position + Vector2(x, -y) * U, 1.0)
			if eco and u >= ECO:
				estouro(x, y + 0.10, u - ECO, 0.36 * gr, 0.6, i * 7 + 5, y - 0.05)
				onda(x, y, u - ECO, 0.5 * gr, 1.0, 0.6)
				if u < ECO + 0.2:
					clarao(x, y + 0.08, 0.24 * gr, 1.0 - (u - ECO) / 0.2, y - 0.06, i)
				if not _marcos.has("eco%d" % i):
					_marcos["eco%d" % i] = true
					treme(1.4, 0.2)
					if explode.is_valid():
						explode.call(i, global_position + Vector2(x, -y) * U, 0.5)
			estouro(x, y + 0.12, u, 0.46 * gr, 0.72, i * 3 + 1, y - 0.05)
			if cheio:
				estouro(x, y + 0.09, u, 0.33 * gr, 0.45, i * 5 + 9, y - 0.04, 0.27 * gr)
			ossada(x, y, 0.07, u, 10 if cheio else 6, 1.12, i * 11 + 4, 0.00098)
			respingo(x, y, 0.08, u, 16 if cheio else 9, 1.25, i * 9)
			onda(x, y, u, 0.62 * gr, 1.0, 0.65)
			poeira(x, y, u, 5 if cheio else 3, 0.24, i * 3, 0.65)
			if u < 0.26:
				clarao(x, y + 0.09, 0.34 * gr * (1.0 + u * 1.5), 1.0 - u / 0.26, y - 0.06, i)
			if u < 0.6:
				luz(x, y, 1.1 * gr, 1.35 * (1.0 - u / 0.6))
			mancha(x, y - 0.005, (0.13 + 0.16 * Aju.lim(u, 0.0, 0.18)) * gr, 1.0 - Aju.lim(t, dur - 0.8, dur), i * 1.9)


static func explosao(pai: Node, dono: Node2D, corpos: Array, explode := Callable(), eco := false) -> void:
	var c := Explosao.new()
	c.eco = eco
	c.corpos = corpos
	c.explode = explode
	Aux.nasce(pai, c, dono.global_position, dono)


# ------------------------------------------------------------ 36 · Transfusão
## Veias saem do peito até cada invocação: a vida de um enche a dos outros.
class Transfusao:
	extends Cena
	const INI := 0.25
	const FIM := 2.55
	var alvos: Array = []

	func montar() -> void:
		dur = 4.0

	func quadro() -> void:
		if is_instance_valid(dono):
			global_position = dono.global_position
		alvos = alvos.filter(func(a): return is_instance_valid(a) and not a.dead)
		var n := alvos.size()
		var al := Aju.lim(t, INI, INI + 0.3) * (1.0 - Aju.lim(t, FIM, FIM + 0.4))
		var ba := pow(maxf(0.0, sin((t - INI) * 6.4)), 6.0) * al
		var p := peito()
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, FIM, FIM + 0.4)), true)
		if al > 0.0:
			poe(18, TOPO, p.x, p.y, 0.040 + 0.016 * ba, 0.042 + 0.016 * ba, al, 1.0)
			clarao(p.x, p.y, 0.17 + 0.12 * ba, (0.55 + 0.5 * ba) * al, TOPO)
			luz(0, 0, 0.8, (0.55 + 0.5 * ba) * al)
			gotas(0, 0.20, 6, 0.07, 2.0, al, 0.16)
			onda(0, 0, fposmod(t - INI, 0.98), 0.55, 1.0, 0.9)
		var veias := clampi(18 / maxi(1, n), 1, 4)
		var giram := clampi(48 / maxi(1, n), 3, 10)
		for i in n:
			var e := rel(alvos[i].global_position)
			var ch := INI + 0.50 + 0.06 * (i % 10)
			var px := e + Vector2(0, 0.27)
			for j in veias:
				fio(p, px + Vector2((j - (veias - 1) * 0.5) * 0.03, (Aju.h(j, i) - 0.5) * 0.12), (1.0 if j % 2 == 1 else -1.0) * (0.05 + 0.05 * j), 0.044 - 0.006 * j, 0.0, i * 3 + j * 1.9, Aju.lim(t, INI + 0.05 * j, ch + 0.05 * j) * 1.02 + 1.05 * Aju.lim(t, FIM - 0.2, FIM + 0.45), 1.0, minf(e.y, 0.0) <= 0.0)
			var lz := Aju.lim(t, ch, ch + 0.2) * (1.0 - Aju.lim(t, FIM + 0.4, FIM + 1.1))
			if lz > 0.0:
				for j in giram:
					var w := fposmod(j / float(giram) + t * 0.55, 1.0)
					var g := j * 2.4 + t * 4.2
					var r := 0.17 * (1.0 - 0.45 * w)
					var q := 0.008 + 0.009 * Aju.h(j, i)
					poe(18, e.y + sin(g) * 0.05, e.x + cos(g) * r, e.y + 0.02 + 0.46 * w + sin(g) * r * 0.4, q, q * 1.5, lz * sin(w * PI), j * 2 + i)
				luz(e.x, e.y, 0.55, 0.65 * lz)
				clarao(px.x, px.y, 0.20, 0.30 * lz, e.y - 0.06, i)
			var fe := t - FIM - 0.40
			if fe > 0.0 and fe < 0.35:
				clarao(px.x, px.y, 0.24, 0.5 * (1.0 - fe / 0.35), e.y - 0.06, i)
			onda(e.x, e.y, fe, 0.42, 1.0, 0.7)


static func transfusao(pai: Node, dono: Node2D, alvos: Array) -> void:
	var c := Transfusao.new()
	c.alvos = alvos
	Aux.nasce(pai, c, dono.global_position, dono)
