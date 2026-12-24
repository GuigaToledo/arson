extends RefCounted
## Primordiais do Necromancer: Lua de Sangue, Exército Infinito, Avatar da Morte, Coração do Abismo e Eclipse. Só desenho, com as
## medidas e os avisos de necro_magias_fx.gd; as regras ficam em game/necro_prim.gd. Lua, coração e lanças são 3D renderizado
## (ferramentas/sprites3d/necro_pecas2.py). Sem class_name: use preload.

const Fx4 := preload("res://scripts/world/necro_magias4_fx.gd")
const Base := Fx4.Base
const Aju := Base.Aju
const Aux := Base.Aux
const Cova := Base.Cova
const U := Base.U
const TOPO := Base.TOPO
const PISO := Base.PISO
const Q := Fx4.Q
const CEU_PRIM := preload("res://shaders/necro_ceu.gdshader")
const VULTO := preload("res://shaders/necro_vulto.gdshader")


class Cena:
	extends Fx4.Cena
	var _ceu: CanvasLayer
	var _mat: ShaderMaterial

	## Tela inteira por cima do mundo e abaixo dos botões. astro 0 = Lua de Sangue, 1 = Eclipse.
	func abre_ceu(astro: float) -> void:
		_ceu = CanvasLayer.new()
		_ceu.layer = 1
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = CEU_PRIM
		_mat.set_shader_parameter("astro", astro)
		if astro < 0.5:
			_mat.set_shader_parameter("lua", load("res://assets/vf/magia/necro_lua.webp"))
		r.material = _mat
		_ceu.add_child(r)
		add_child(_ceu)
		por_cima(_ceu)

	func ceu(on: float, chega: float, pulso := 0.0) -> void:
		var vr := CharacterVisual.view_rect
		_ceu.visible = vr.size.x <= 0.0 or vr.has_point(global_position)
		var tela := get_viewport_rect().size
		_mat.set_shader_parameter("prop", tela.x / maxf(1.0, tela.y))
		_mat.set_shader_parameter("ligado", on * forca)
		_mat.set_shader_parameter("chega", chega)
		_mat.set_shader_parameter("pulso", pulso)

	func some_sem_dono() -> bool:
		if not tem_dono() or dono.get("dead") == true:
			queue_free()
			return true
		return false


# ------------------------------------------------------------ 277 · Lua de Sangue
## A lua com rosto de caveira desce sobre a tela e sangra. acertou(m, 0) uma vez, na onda da chegada.
class Lua:
	extends Cena
	const CAI := 1.15
	var dura := 20.0
	var quem := Callable()
	var _l: Array = []
	var _ver := 0.0

	func montar() -> void:
		dur = dura + 1.4
		abre_ceu(0.0)

	func quadro() -> void:
		if some_sem_dono():
			return
		global_position = dono.global_position
		var on := Aju.lim(t, 0.0, 0.7) * (1.0 - Aju.lim(t, dura, dura + 1.2))
		var bate := pow(0.5 + 0.5 * sin(t * 3.2), 4.0)
		ceu(on, Aju.lim(t, 0.0, CAI), bate)
		if t < CAI:                    # o sangue de tudo em volta sobe para a lua
			var w := t / CAI
			poe(33, PISO, 0, 0, 2.6 * sqrt(w), 1.3 * sqrt(w), 1.0 - Aju.lim(w, 0.7, 1.0), 5.0, 0.0, 1.0)
			for i in 22:
				var g := Aju.h(i, 2.0) * TAU
				var r := 0.4 + 2.4 * Aju.h(i, 3.0)
				var v := Aju.lim(w, 0.3 * Aju.h(i, 4.0), 0.55 + 0.45 * Aju.h(i, 5.0))
				if v > 0.0 and v < 1.0:
					poe(18, TOPO, cos(g) * r, sin(g) * r * 0.5 + 2.4 * v * v, 0.016, 0.034, sin(v * PI), i * 3)
		elif not _marcos.has("cai"):
			_marcos.cai = true
			treme(5.0, 0.8)
			for m in vivos():
				if rel(m.global_position).length() < 3.4:
					avisa(m)
		if t >= CAI:
			var u := t - CAI
			onda(0, 0, u, 3.6, 1.0, 1.1)
			onda(0, 0, u - 0.15, 2.6, 1.0, 0.9)
			if u < 0.9:
				luz(0, 0, 3.0, 0.6 * (1.0 - u / 0.9))
		for i in 26:                   # chuva de sangue, cada gota abre uma poça
			var k := t * (0.9 + 0.5 * Aju.h(i, 7.0)) + Aju.h(i, 8.0)
			var c := floorf(k)
			var w := k - c
			var x := (Aju.h(i, c) - 0.5) * 8.0
			var y := (Aju.h(i, c + 40.0) - 0.5) * 4.6
			if w < 0.35:
				poe(18, y - 0.01, x + 0.10 * (0.35 - w), y + 3.0 * (0.35 - w), 0.009, 0.060, on, i)
			else:
				mancha(x, y, 0.035 + 0.05 * Aju.lim(w, 0.35, 0.5), 0.8 * on * (1.0 - Aju.lim(w, 0.7, 1.0)), i)
				if w < 0.6:
					respingo(x, y, 0.0, (w - 0.35) * 1.2, 3, 0.35, i + c)
		_ver -= get_process_delta_time()
		if _ver <= 0.0:
			_ver = 0.4
			_l = quem.call() if quem.is_valid() else []
		var n := 0
		for a in [dono] + _l:          # o grupo inteiro ferve
			if not is_instance_valid(a) or a.dead:
				continue
			n += 1
			var p := rel(a.global_position)
			if n > 12 or p.length() > 4.0:
				continue
			var tm := 0.32 if n == 1 else 0.24
			poe(33, PISO, p.x, p.y, tm, tm * 0.5, (0.70 + 0.30 * bate) * on, n * 3, 0.0, 1.0)
			luz(p.x, p.y, 0.55, (0.35 + 0.45 * bate) * on)
			brasas(p.x, p.y, 5, 0.12, n, 0.9 * on, 0.45)
			gotas(p.x, p.y + 0.12, 3, 0.10, n, 0.8 * on)


static func lua(pai: Node, dono: Node2D, dura: float, quem: Callable, acertou := Callable()) -> Cena:
	Base.Folhas.aquece(["lua"])
	var c := Lua.new()
	c.dura = dura
	c.quem = quem
	return Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 291 · Exército Infinito
## Cada invocação se parte em duas: a cópia de sombra ataca o mesmo monstro pelo outro lado. `bate(m, n)` guarda o golpe que ela repete
## um instante depois: acertou(m, 0, n).
class Exercito:
	extends Cena
	const MAX := 14
	const ATRASO := 0.28
	var dura := 20.0
	var quem := Callable()
	var _c := {}                   # invocação -> [sprite, lugar no mundo, instante em que nasceu]
	var _golpes := {}              # monstro -> [dano, instante]
	var _cai: Array = []           # [lugar, instante]
	var _ver := 0.0

	func montar() -> void:
		dur = dura + 0.9

	func bate(m, n: int) -> void:
		if t > dura:
			return
		var g: Array = _golpes.get_or_add(m, [0, t])
		g[0] += n

	func _exit_tree() -> void:
		for a in _c:
			if is_instance_valid(_c[a][0]):
				_c[a][0].queue_free()
		_c.clear()

	func _nova(a) -> void:
		var de := Aux.corpo_de(a)
		if de == null:
			return
		var s := AnimatedSprite2D.new()
		var m := ShaderMaterial.new()
		m.shader = VULTO
		m.set_shader_parameter("sem", _c.size() * 3.0 + 1.0)
		m.set_shader_parameter("rastro", 0.0)
		s.material = m
		s.global_position = a.global_position
		get_parent().add_child(s)      # irmã dos bonecos: entra na mesma ordem de profundidade
		_c[a] = [s, a.global_position, t]

	func quadro() -> void:
		if some_sem_dono():
			return
		global_position = dono.global_position
		var d := get_process_delta_time()
		var fim := Aju.lim(t, dura, dura + 0.7)
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 0.5, 0.8)))
		if t < 1.0:
			poe(33, PISO, 0, 0, 1.9 * sqrt(t), 0.95 * sqrt(t), 1.0 - t * t, 9.0, 0.0, -1.0)
			onda(0, 0, t - 0.15, 1.8, -1.0, 0.8)
		if not _marcos.has("abre"):
			_marcos.abre = true
			treme(2.4, 0.5)
		_ver -= d
		if _ver <= 0.0 and t < dura:
			_ver = 0.3
			for a in (quem.call() if quem.is_valid() else []):
				if _c.size() < MAX and is_instance_valid(a) and not a.dead and not _c.has(a) and rel(a.global_position).length() < 4.5:
					_nova(a)
		for a in _c.keys():
			var c: Array = _c[a]
			if not is_instance_valid(a) or a.dead or not a.is_inside_tree():
				if is_instance_valid(c[0]):
					var q := rel(c[1])
					_cai.append([q, t])
					c[0].queue_free()
				_c.erase(a)
				continue
			_copia(a, c, d, fim)
		for m in _golpes.keys():
			var g: Array = _golpes[m]
			if t - g[1] < ATRASO:
				continue
			_golpes.erase(m)
			if not is_instance_valid(m) or m.dead:
				continue
			var p := rel(m.global_position)
			if _cai.size() < 12 and p.length() < 4.0:
				_cai.append([p + Vector2(0, 0.2), t])
			if acertou.is_valid():
				acertou.call(m, 0, g[0])
		for c in _cai.duplicate():
			var w: float = t - c[1]
			if w > 0.45:
				_cai.erase(c)
				continue
			garra(c[0].x, c[0].y, TOPO, 0.20, 0.13, 0.5 + 3.0 * c[1], minf(1.0, w * 7.0), 1.0 - Aju.lim(w, 0.15, 0.45), c[1] * 5.0)

	func _copia(a, c: Array, d: float, fim: float) -> void:
		var s: AnimatedSprite2D = c[0]
		var de := Aux.corpo_de(a)
		if de == null or not is_instance_valid(s):
			return
		var foe = a.get("foe")
		var luta: bool = is_instance_valid(foe) and not foe.dead and Rules.gdist(a.global_position, foe.global_position) < 3.5
		var quer: Vector2
		var dir: String = str(a.facing)
		if luta:                       # do outro lado do monstro, de frente para ele
			quer = foe.global_position * 2.0 - a.global_position
			dir = Iso.dir_from_vector(foe.global_position - c[1])
		else:
			var v := Iso.dir_vector(dir)
			quer = a.global_position + Vector2(-v.y * 2.0, v.x * 0.5) * 62.0
		c[1] = (c[1] as Vector2).lerp(quer, 1.0 - exp(-d * (9.0 if (c[1] as Vector2).distance_to(quer) < 500.0 else 60.0)))
		if s.sprite_frames != de.sprite_frames:
			s.sprite_frames = de.sprite_frames
			s.offset = de.offset
			s.centered = de.centered
		var an := str(de.animation)
		var corte := an.rfind("_")
		var nome := an.substr(0, corte + 1) + dir if corte > 0 else an
		if not s.sprite_frames.has_animation(nome):
			nome = an
		s.animation = nome
		s.frame = mini(de.frame, s.sprite_frames.get_frame_count(nome) - 1)
		var na: float = Aju.lim(t, c[2], c[2] + 0.5)
		s.global_position = c[1] + Vector2(0, a.visual.position.y)
		s.scale = (de.global_scale / a.global_scale).abs() * 1.04
		s.modulate.a = 0.92 * na * (1.0 - fim) * forca
		s.visible = a.is_visible_in_tree() and a.visual.visible
		s.material.set_shader_parameter("desfaz", 0.12 + 0.88 * maxf(1.0 - na, fim))
		s.material.set_shader_parameter("rastro", clampf((quer.x - c[1].x) / 60.0, -1.0, 1.0))
		Cova.Aj.recorte(s)
		var p := rel(c[1])
		if p.length() < 4.0:
			poe(33, PISO, p.x, p.y, 0.20, 0.10, 0.75 * na * (1.0 - fim), c[2] * 9.0, 0.0, -1.0)
			luz(p.x, p.y, -0.32, 0.35 * na * (1.0 - fim))
			if na < 1.0:
				var o := rel(a.global_position)
				fio(o + Vector2(0, 0.2), p + Vector2(0, 0.2), 0.05, 0.05, 1.0, c[2], na * 2.0, 1.0 - na)


static func exercito(pai: Node, dono: Node2D, dura: float, quem: Callable, acertou := Callable()) -> Cena:
	var c := Exercito.new()
	c.dura = dura
	c.quem = quem
	return Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 305 · Avatar da Morte
## O corpo do jogador some dentro de um ceifador gigante, que segue os passos dele e ceifa sozinho. acertou(m, 0) em cada ceifada.
class Avatar:
	extends Cena
	const Ceif := preload("res://scripts/game/ceifador.gd")
	const Efx := preload("res://scripts/world/ceifador_fx.gd")
	const VIRA := 0.75
	const GOLPE := 0.62
	const K := 1.85                # tamanho em relação ao Ceifador
	static var _pontos := {}
	var dura := 15.0
	var raio := 3.4
	var cada := 0.9
	var _s: AnimatedSprite2D
	var _corte: Node2D
	var _an := "idle"
	var _anda := 0.0
	var _golpe := -1.0
	var _falta := 0.0
	var _dir := "S"
	var _cai: Array = []
	var _pe := Vector2(240.0, 346.0)

	func montar() -> void:
		dur = dura + 0.9
		var it: EquipmentItem = Actor.sprite_body(Ceif.CORPO)
		if it == null:
			return
		if _pontos.is_empty():
			_pontos = JSON.parse_string(FileAccess.get_file_as_string(Ceif.PONTOS))
		_s = AnimatedSprite2D.new()
		_s.sprite_frames = it.sprite_frames
		_s.offset = it.anchor
		_s.scale = Vector2.ONE * it.sprite_scale * K
		_s.material = Efx._mat(Efx.CORPO)
		_s.visible = false
		dono.add_child(_s)             # filho de quem virou: fica na mesma profundidade
		_corte = Efx.Faixa.new()
		_corte.material = Efx._mat(Efx.RASTRO)
		_corte.scale = Vector2.ONE * K
		dono.add_child(_corte)

	func _exit_tree() -> void:
		for n in [_s, _corte]:
			if is_instance_valid(n):
				n.queue_free()
		if is_instance_valid(dono) and is_instance_valid(dono.get("visual")):
			dono.visual.modulate.a = 1.0

	func _alvos() -> Array:
		return vivos().filter(func(m): return Rules.gdist(m.global_position, dono.global_position) <= raio + maxf(0.0, float(m.info.get("scale", 1.0)) - 1.0) * 0.35)

	func quadro() -> void:
		if some_sem_dono() or _s == null:
			return
		global_position = dono.global_position
		var d := get_process_delta_time()
		var vira := Aju.lim(t, 0.0, VIRA)
		var fim := Aju.lim(t, dura, dura + 0.6)
		var on := Aju.lim(t, VIRA * 0.45, VIRA) * (1.0 - fim)
		dono.visual.modulate.a = 1.0 - Aju.lim(t, VIRA * 0.40, VIRA * 0.65) * (1.0 - Aju.lim(fim, 0.4, 0.9))
		_mover(d, on)
		if t < VIRA + 1.4:
			_nasce_do_chao(vira)
		mancha(0, 0, 0.42 * on, 0.8 * on, 6.0)
		poe(33, PISO, 0, 0, 0.62, 0.31, 0.95 * on, 4.0, 0.0, 1.0 if sin(t * 2.0) > 0.0 else -1.0)
		luz(0, 0, -1.3, 0.55 * on)
		luz(0, 0, 0.7, 0.30 * on * (0.6 + 0.4 * sin(t * 5.0)))
		negras(0, 0.0, 2.6, 0.42 * on, 2.0, 5)
		fumo(0, 0, 9, 0.5, 5.0, 0.75 * on, 0.0)
		brasas(0, 0, 14, 0.35, 3.0, on, 1.1)
		for i in 5:                    # crânios dos ceifados girando em volta
			var g := t * 1.7 + i * TAU / 5.0
			var p := Vector2(cos(g) * 0.46, sin(g) * 0.23)
			var h := 0.42 + 0.05 * sin(t * 2.5 + i * 2.0)
			osso(0, g * 16.0 / TAU + 4.0, p.x, p.y + h, p.y, 0.00105, on, 1.0 - on, i, -0.8)
			poe(16, p.y + 0.01, p.x, p.y + h + 0.05, 0.055, 0.10, 0.75 * on, i * 4)
		for c in _cai.duplicate():
			var w: float = t - c[1]
			if w > 0.9:
				_cai.erase(c)
				continue
			garra(c[0].x, c[0].y + 0.22, TOPO, 0.30, 0.16, c[1] * 7.0, minf(1.0, w * 6.0), 1.0 - Aju.lim(w, 0.2, 0.5), c[1] * 5.0, true)
			respingo(c[0].x, c[0].y, 0.22, w, 9, 1.1, c[1] * 9.0)
			estouro(c[0].x, c[0].y + 0.2, w, 0.22, 0.4, c[1] * 7.0, c[0].y - 0.05)
		if fim > 0.0:
			var u := t - dura
			ossada(0, 0, 0.5, u, 14, 0.9, 7.0)
			estouro(0, 0.35, u, 0.7, 0.55, 8.0, -0.2)
			onda(0, 0, u, 1.4, -1.0, 0.7)

	func _nasce_do_chao(w: float) -> void:
		var u := t - VIRA * 0.5
		if w < 1.0:
			for i in 12:               # a treva em volta corre para dentro dele
				var a := i * TAU / 12.0 + w * 2.6
				var r := 1.1 * (1.0 - w)
				negras(cos(a) * r, sin(a) * r * 0.5, 1.4, sin(w * PI), i, 3)
			clarao(0, 0.35, 0.50, 0.7 * sin(w * PI), -0.05, 4.0, true)
		if u >= 0.0:
			if not _marcos.has("vira"):
				_marcos.vira = true
				treme(5.0, 0.7)
			onda(0, 0, u, 2.0, 1.0, 0.9)
			onda(0, 0, u - 0.12, 1.5, -1.0, 0.8)
			terra(0, 0, u, 26, 1.7, 3.0)
			poeira(0, 0, u, 14, 0.8, 2.0)
			respingo(0, 0, 0.1, u, 22, 1.7, 5.0)

	func _mover(d: float, on: float) -> void:
		_anda += d
		_falta -= d
		if _golpe >= 0.0:
			_golpe += d
			if _golpe >= GOLPE:
				_golpe = -1.0
			elif _golpe >= GOLPE * 0.5 and not _marcos.has("corta"):
				_marcos.corta = true
				treme(2.2, 0.2)
				for m in _alvos():
					if _cai.size() < 12:
						_cai.append([rel(m.global_position), t])
					avisa(m)
		if _golpe < 0.0:
			if Iso.DIRS.has(dono.facing):
				_dir = dono.facing
			if _falta <= 0.0 and t > VIRA and t < dura - 0.3:
				var l := _alvos()
				if l.is_empty():
					_falta = 0.15
				else:
					_falta = cada
					_golpe = 0.0
					_marcos.erase("corta")
					l.sort_custom(func(a, b): return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
					_dir = Iso.dir_from_vector(l[0].global_position - global_position)
		var an := "ceifa" if _golpe >= 0.0 else ("walk" if str(dono.anim) in ["walk", "run"] else "idle")
		if an != _an:
			_an = an
			_anda = 0.0
		var nome := "%s_%s" % [an, _dir]
		if not _s.sprite_frames.has_animation(nome):
			return
		_s.animation = nome
		var n := _s.sprite_frames.get_frame_count(nome)
		_s.frame = clampi(int(_golpe / GOLPE * n), 0, n - 1) if an == "ceifa" else int(_anda * (11.0 if an == "walk" else 5.0)) % n
		_s.visible = on > 0.01 and dono.visual.visible
		_s.position = Vector2(0, dono.visual.position.y)
		_s.modulate = Color(1.16, 0.80, 0.84, on * forca)
		Cova.Aj.recorte(_s)
		var at := _s.sprite_frames.get_frame_texture(nome, _s.frame) as AtlasTexture
		if at != null:
			var pt: Array = _pontos[an if _pontos.has(an) else "idle"][Actor.SPRITE_DIRS.find(_dir)]
			pt = pt[clampi(_s.frame, 0, pt.size() - 1)]
			var pe := _pe - at.margin.position
			_s.material.set_shader_parameter("pe", pe.y)
			_s.material.set_shader_parameter("lanterna", pe + Vector2(pt[0], pt[1]) / (_s.scale.x / K))
			_s.material.set_shader_parameter("luz", 1.3)
		_desenha_corte()

	func _desenha_corte() -> void:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		if _golpe >= 0.0:
			var u := _golpe / GOLPE
			var di := Actor.SPRITE_DIRS.find(_dir)
			_corte.show_behind_parent = false
			_corte.z_index = 0 if di < 5 else -1
			_corte.modulate = Color(1.5, 0.75, 0.75)
			_corte.material.set_shader_parameter("forca", smoothstep(0.27, 0.36, u) * (1.0 - smoothstep(0.67, 0.92, u)) * forca)
			var l: Array = _pontos.ceifa[di]
			var agora := minf(6.6, u * 9.0)
			agora = minf(agora, floorf(agora) + 0.15)
			for i in 37:
				var idade := i / 36.0
				var f := agora - idade * 2.6
				var pta: Vector2 = Ceif._curva_da_lamina(l, 2, f)
				var fora := (Ceif._curva_da_lamina(l, 4, f) as Vector2).lerp(pta, 0.92)
				var x := idade if f >= 2.4 else 1.0
				pts.append(pta.lerp(Vector2(0, -53), 0.5))
				pts.append(fora)
				uvs.append(Vector2(x, 0))
				uvs.append(Vector2(x, 1))
		_corte.refazer(pts, uvs)


static func avatar(pai: Node, dono: Node2D, dura: float, raio: float, cada: float, acertou := Callable()) -> Cena:
	var c := Avatar.new()
	c.dura = dura
	c.raio = raio
	c.cada = cada
	return Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 318 · Coração do Abismo
## O coração sobe de uma cratera e bate: acertou(m, batida) em todos no raio e `bateu()` para o grupo beber a força.
class Coracao:
	extends Cena
	const SOBE := 0.8
	const CADA := 1.0
	const VEIAS := 11
	var dura := 12.0
	var raio := 6.0
	var quem := Callable()
	var bateu := Callable()
	var _prox := SOBE + 0.25
	var _ult := -9.0
	var _n := 0
	var _l: Array = []
	var _feridos: Array = []       # [lugar, instante]

	func montar() -> void:
		dur = dura + 1.8

	func quadro() -> void:
		var R := raio * Q
		var so := Aju.sv(Aju.lim(t, 0.15, SOBE))
		var fim := Aju.lim(t, dura, dura + 0.35)
		if t >= _prox and t < dura:
			_prox += CADA
			_ult = t
			_n += 1
			_bater(R)
		var b := t - _ult                          # desde a última batida
		var aperta := exp(-b * 5.0)
		var cre := 1.0 + 0.035 * _n               # incha a cada batida
		var h := 0.24 * so
		mancha(0, 0, 0.62 * so * cre, 1.0 - Aju.lim(t, dura + 1.0, dura + 1.7), 5.0)
		poe(37, PISO, 0, 0, 0.55 * so * cre, 0.275 * so * cre, 1.0 - fim, 3.0, 0.0, 1.0)
		luz(0, 0, 1.6 * cre, (0.16 + 0.40 * aperta) * so * (1.0 - fim))
		if t < 1.2:
			terra(0, 0, t - 0.1, 24, 1.6, 2.0)
			poeira(0, 0, t - 0.1, 12, 0.7, 3.0)
			respingo(0, 0, 0.1, t - 0.25, 16, 1.4, 4.0)
			if not _marcos.has("abre"):
				_marcos.abre = true
				treme(3.0, 0.8)
		for i in VEIAS:                # veias que racham o chão; o sangue corre nelas a cada batida
			var g := i * TAU / VEIAS + 0.3 * Aju.h(i, 2.0)
			var comp := R * (0.65 + 0.35 * Aju.h(i, 3.0)) * Aju.sv(Aju.lim(t, 0.3 + 0.3 * Aju.h(i, 4.0), 1.3))
			var a := Vector2(cos(g) * 0.12, sin(g) * 0.06)
			var m := a
			for j in 4:                # quatro trechos, cada um torto para um lado
				var g2 := g + (Aju.h(i * 7 + j, 5.0) - 0.5) * 0.55
				var c := a + Vector2(cos(g2), sin(g2) * 0.5) * comp * (j + 1) / 4.0
				var meio := (m + c) * 0.5
				var v := c - m
				var larg := 0.045 * (1.0 - 0.18 * j)
				poe(38, PISO, meio.x, meio.y, v.length() * 0.56, larg, (0.55 + 0.45 * aperta) * (1.0 - fim) * so, i * 3 + j, 0.0, 1.0, v.angle())
				m = c
			if b < 0.55 and fim <= 0.0:
				var w := b / 0.55
				var q := a + Vector2(cos(g), sin(g) * 0.5) * comp * w
				luz(q.x, q.y, 0.30, 1.0 * (1.0 - w))
				clarao(q.x, q.y + 0.02, 0.07, 0.8 * (1.0 - w), TOPO, i)
		onda(0, 0, b, R / 0.92, 1.0, 0.75)
		onda(0, 0, b - 0.10, R * 0.7, 1.0, 0.6)
		if fim < 1.0:
			var q := 0 if b > 0.8 else clampi(int(b / 0.8 * 8.0), 0, 7)
			var k := 0.00270 * cre * (1.0 - 0.10 * aperta + 0.05 * sin(minf(b, 0.8) * 8.0)) * (0.3 + 0.7 * so)
			folha("coracaog", q, 0, 0.0, 0, h - 0.30 * (1.0 - so), k, so, fim, 3.0, 0.9 * aperta)
			clarao(0, h + 0.42 * cre, 0.62 * cre, (0.18 + 0.55 * aperta) * so * (1.0 - fim), 0.01, 3.0)
			gotas(0, h + 0.05, 6, 0.22, 4.0, so * (1.0 - fim))
			fumo(0, 0, 7, 0.45, 3.0, 0.6 * so * (1.0 - fim), 0.8)
			brasas(0, 0.05, 10, 0.32, 6.0, so * (1.0 - fim), 0.8)
		for c in _feridos.duplicate():
			var w: float = t - c[1]
			if w > 0.7:
				_feridos.erase(c)
				continue
			respingo(c[0].x, c[0].y, 0.2, w, 7, 0.8, c[1] * 9.0 + c[0].x)
			if w < 0.45:
				gotas_ate(c[0] + Vector2(0, 0.2), Vector2(0, h + 0.3), w / 0.45, 4, c[1] + c[0].y)
		var n := 0
		for a in _l:                   # e devolve ao grupo em fios de sangue
			if n >= 12 or not is_instance_valid(a) or a.dead or fim > 0.0 or b > 0.6:
				continue
			n += 1
			var p := rel(a.global_position) + Vector2(0, 0.2)
			if p.length() < 4.5:
				fio(Vector2(0, h + 0.45), p, 0.22, 0.030, 0.0, n * 2.0, Aju.lim(b, 0.0, 0.25) * 1.02 + Aju.lim(b, 0.3, 0.6), 0.9)
				luz(p.x, p.y - 0.2, 0.40, 0.8 * Aju.lim(b, 0.2, 0.3) * (1.0 - Aju.lim(b, 0.35, 0.6)))
		if fim > 0.0:                  # a última batida o rasga
			if not _marcos.has("rasga"):
				_marcos.rasga = true
				treme(6.0, 0.7)
				_bater(R)
			var u := t - dura
			estouro(0, h + 0.4, u, 1.10, 0.65, 3.0, -0.2)
			estouro(0.2, h + 0.15, u - 0.08, 0.6, 0.5, 8.0, -0.2)
			respingo(0, 0, 0.35, u, 34, 2.0, 7.0)
			onda(0, 0, u, R * 1.15, 1.0, 0.9)
			luz(0, 0, 2.6, 0.7 * (1.0 - Aju.lim(u, 0.0, 0.8)))
			for i in 7:
				var g := i * TAU / 7.0 + 0.4
				mancha(cos(g) * R * 0.45, sin(g) * R * 0.22, 0.20 * Aju.lim(u, 0.2, 0.4), 1.0 - Aju.lim(u, 1.0, 1.7), i * 3.0)

	func _bater(R: float) -> void:
		treme(2.4 + 0.15 * _n, 0.25)
		_l = quem.call() if quem.is_valid() else []
		if tem_dono():
			_l = [dono] + _l
		for m in vivos():
			var p := rel(m.global_position)
			if Vector2(p.x, p.y * 2.0).length() <= R * 1.04:
				if _feridos.size() < 14:
					_feridos.append([p, t])
				avisa(m, _n)
		if bateu.is_valid():
			bateu.call()


static func coracao(pai: Node, dono: Node2D, onde: Vector2, raio: float, dura: float, quem: Callable, acertou := Callable(), bateu := Callable()) -> Cena:
	Base.Folhas.aquece(["coracaog"])
	var c := Coracao.new()
	c.raio = raio
	c.dura = dura
	c.quem = quem
	c.bateu = bateu
	return Aux.nasce(pai, c, onde, dono, acertou)


# ------------------------------------------------------------ 332 · Eclipse
## O sol morre e lanças de obsidiana caem sem parar em quem estiver perto do dono. acertou(m, 0) no alvo e (m, 1) em quem está colado.
class Eclipse:
	extends Cena
	const CAI := 1.0
	const CADA := 0.085
	const VOO := 0.24
	const FICA := 0.55
	var dura := 12.0
	var raio := 9.0
	var _prox := CAI
	var _i := 0
	var _lan: Array = []           # [alvo, lugar no mundo, instante, de onde vem (unidades), semente, já bateu]

	func montar() -> void:
		dur = dura + 1.3
		abre_ceu(1.0)

	func _solta() -> void:
		var l := vivos().filter(func(m): return Rules.gdist(m.global_position, dono.global_position) <= raio)
		if l.is_empty():
			return
		_i += 1
		var m = l[_i % l.size()] if _i % 3 > 0 else l[randi() % l.size()]
		var tm := clampf(float(m.info.get("scale", 1.0)), 0.8, 2.6)
		var j := Vector2(randf_range(-0.09, 0.09), randf_range(-0.045, 0.045)) * tm * U
		_lan.append([m, j, t, Vector2(randf_range(0.25, 0.95) * (1.0 if _i % 2 == 0 else -1.0), 2.1), float(_i), false, m.global_position + j])

	func quadro() -> void:
		if some_sem_dono():
			return
		global_position = dono.global_position
		var on := Aju.lim(t, 0.0, 0.8) * (1.0 - Aju.lim(t, dura, dura + 1.1))
		ceu(on, Aju.lim(t, 0.0, CAI), 0.5 + 0.5 * sin(t * 2.2))
		if t < CAI:
			var w := t / CAI
			poe(33, PISO, 0, 0, 2.2 * sqrt(w), 1.1 * sqrt(w), 1.0 - Aju.lim(w, 0.6, 1.0), 7.0, 0.0, -1.0)
			for i in 12:
				var a := i * TAU / 12.0 + w * 2.2
				var r := 1.6 * (1.0 - w)
				negras(cos(a) * r, sin(a) * r * 0.5, 1.2, sin(w * PI), i, 3)
		elif not _marcos.has("cai"):
			_marcos.cai = true
			treme(4.0, 0.7)
		onda(0, 0, t - CAI, 3.2, -1.0, 1.0)
		luz(0, 0, -1.0, 0.35 * on)
		negras(0, 0.0, 1.2, 0.5 * on, 2.0, 4)
		while t >= _prox and t < dura:
			_prox += CADA
			_solta()
		for c in _lan.duplicate():
			_lanca(c)

	func _lanca(c: Array) -> void:
		var u: float = t - c[2]
		if u > VOO + FICA + 0.3:
			_lan.erase(c)
			return
		if u < VOO and is_instance_valid(c[0]):
			c[6] = c[0].global_position + c[1]
		var p := rel(c[6])
		var v: Vector2 = c[3]
		var w := Aju.lim(u, 0.0, VOO)
		var g := (-v).angle()
		var col := posmod(roundi(g / (TAU / 16.0)), 16)
		var giro := wrapf(g - col * TAU / 16.0, -PI, PI)
		var s: float = c[4]
		if w < 1.0:
			var q := p + v * (1.0 - w * w)
			var meio := q + v.normalized() * 0.16
			for j in 5:                # rastro de treva
				var r := q + v.normalized() * (0.18 + 0.13 * j)
				poe(16, TOPO + 0.02, r.x, r.y, 0.05 - 0.005 * j, 0.10, 0.8 - 0.14 * j, s * 3.0 + j)
			clarao(q.x, q.y, 0.10, 0.7, TOPO + 0.01, s, true)
			folha("obsidiana", col, 0, TOPO, meio.x, meio.y, 0.0030, Aju.lim(w, 0.0, 0.15), 0.0, s, -0.3, giro)
			return
		if not c[5]:
			c[5] = true
			if _i % 4 == 0:
				treme(1.6, 0.12)
			if is_instance_valid(c[0]) and not c[0].dead:
				avisa(c[0], 0)
			for m in vivos():
				if m != c[0] and rel(m.global_position).distance_to(p) < 0.42:
					avisa(m, 1)
		var x := u - VOO
		var so := Aju.lim(x, FICA, FICA + 0.3)
		var meio := p + v.normalized() * (0.13 + 0.004 * sin(x * 60.0) * exp(-x * 9.0))
		folha("obsidiana", col, 0, p.y - 0.03, meio.x, meio.y, 0.0030, 1.0 - Aju.lim(so, 0.7, 1.0), so, s, -0.3 * (1.0 - so), giro)
		mancha(p.x, p.y, 0.07, 0.8 * (1.0 - so), s)
		luz(p.x, p.y, -0.45, 1.1 * exp(-x * 5.0))
		if x < 0.3:
			clarao(p.x, p.y + 0.05, 0.20, 0.9 * (1.0 - x / 0.3), p.y - 0.05, s, true)
		onda(p.x, p.y, x, 0.42, -1.0, 0.4)
		terra(p.x, p.y, x, 5, 0.8, s)
		respingo(p.x, p.y, 0.12, x, 4, 0.7, s + 3.0)


static func eclipse(pai: Node, dono: Node2D, dura: float, raio: float, acertou := Callable()) -> Cena:
	Base.Folhas.aquece(["obsidiana"])
	var c := Eclipse.new()
	c.dura = dura
	c.raio = raio
	return Aux.nasce(pai, c, dono.global_position, dono, acertou)
