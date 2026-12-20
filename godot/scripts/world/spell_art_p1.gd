## Parte 1 de 6 de spell_art.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends RefCounted

## Visual de cada magia, condizente com o nome: Pedrada lança uma pedra em arco, Espinho lança
## espinhos, Raízes brotam do chão, Tornado gira, Tempestade de Raios cai do céu, etc.
## Tudo desenhado por código (sem imagens), com gravidade nas partículas.

const MagiaFx := preload("res://scripts/world/magia_fx.gd")
const RX := 90.5  # raio de 1 tile na tela (semieixo x da elipse isométrica)
## Melhorias da magia sendo lançada (0 a 5): mais partículas e efeitos extras.
static var boost := 0
## Celular/tablet: efeitos com menos partículas e redesenho mais espaçado.
static var MOBILE := Settings.is_mobile()
## Linhas suavizadas.
static var AA := true
## Intervalo normal entre redesenhos de um efeito.
static var PASSO_BASE := 1.0 / 20.5 if MOBILE else 1.0 / 30.5
## Intervalo entre redesenhos dos efeitos; o Perf aumenta quando o FPS cai (menos desenho, mais fôlego).
static var PASSO := PASSO_BASE
## Quantas explosões de partículas existem agora (acima do limite as novas ficam bem menores).
static var _emissores := 0
const MAX_EMISSORES := 18
const MAX_EMISSORES_CEL := 9
## Teto de verdade: acima disto o emissor nem é criado. Num combo em cima de um bando chegavam a
## quase mil ao mesmo tempo e o jogo caía para menos de 10 quadros por segundo.
const TETO_EMISSORES := 70
const TETO_EMISSORES_CEL := 20


## Tela já cheia de efeitos? Os enfeites da conjuração (círculo, clarão, coluna) são pulados;
## projéteis, golpes e áreas que ferem continuam aparecendo.
static func cheio() -> bool:
	if Settings.modo60():
		return _fx_vivos > 5
	return _fx_vivos > (18 if MOBILE else 60)


static func cabe_emissor() -> bool:
	if Settings.modo60():
		return _emissores < 6
	return _emissores < (TETO_EMISSORES_CEL if MOBILE else TETO_EMISSORES)


## Põe o emissor na conta enquanto ele existir.
static func contar_emissor(p: Node) -> void:
	_emissores += 1
	p.tree_exited.connect(func(): _emissores = maxi(0, _emissores - 1))
## Efeitos desenhados na tela agora; com muitos (combo de magias) cada um é redesenhado menos vezes.
static var _fx_vivos := 0
const FX_CHEIO := 22


# ------------------------------------------------------------ peças
## Nó que desenha com uma função por `life` segundos. f(n, k) com k = 0..1.
class DrawFx:
	extends Node2D
	var fn: Callable
	## Dono de `fn`: se ele sumir do jogo, o efeito acaba (chamar a função dele derruba o Godot).
	var fn_dono := 0
	var life := 1.0
	var t := 0.0
	var seed_v := 0
	## Intervalo mínimo entre redesenhos (0 = o normal). Efeitos parados no chão usam mais.
	var passo := 0.0
	var _espera := 0.0
	var _desenhado := false
	## Fase do efeito (0 a 1) em que o desenho não muda: o Godot guarda o último desenho e não
	## precisa refazer (poça de sangue parada no chão, por exemplo). Vazio = sempre refaz.
	var parado_de := 2.0
	var parado_ate := -1.0
	## Só no modo de medição: quem criou o efeito (mostra quais efeitos pesam mais).
	var origem := ""

	func _ready() -> void:
		seed_v = randi()
		SpellArt._fx_vivos += 1

	func _exit_tree() -> void:
		SpellArt._fx_vivos -= 1

	func _process(d: float) -> void:
		t += d
		if t >= life:
			queue_free()
			return
		# redesenhar custa: 30x por segundo bastam (20 no celular e no navegador), e menos ainda
		# para marcas e poças; o que está fora da tela espera entrar
		_espera -= d
		if _espera > 0.0:
			return
		var fase := t / life
		if _desenhado and fase > parado_de and fase < parado_ate:
			return
		var intervalo := maxf(passo, SpellArt.PASSO)
		if Settings.modo60():
			intervalo = maxf(intervalo, 1.0 / 12.0)
		if SpellArt._fx_vivos > SpellArt.FX_CHEIO:
			intervalo *= minf(3.0, float(SpellArt._fx_vivos) / SpellArt.FX_CHEIO + 0.5)
		_espera = intervalo + _espera if _espera > -0.02 else intervalo
		if _desenhado and position != Vector2.ZERO:
			var tela: Rect2 = CharacterVisual.view_rect
			if tela.size.x > 0.0 and not tela.grow(280.0).has_point(global_position):
				return
		queue_redraw()

	func _draw() -> void:
		var t0 := Prof.t()
		if not is_instance_id_valid(fn_dono):
			queue_free()
			return
		fn.call(self, t / life)
		_desenhado = true
		Prof.add("efeitos", t0)
		if Prof.on and origem != "":
			Prof.add("fx:" + origem, t0)


## Verdadeiro enquanto se mostra uma magia de outro jogador que está fora da sua tela: não treme.
static var sem_tremor := false


# ------------------------------------------------------------ projéteis (magia 1 e fusão 7)
## Projétil voando: corpo alongado com cauda afinando e pedacinhos do elemento soltando pelo
## caminho (gotas, folhas, brasas, lascas de gelo, pedrinhas, fiapos de vento). Sem bolinhas.
class Proj:
	extends Node2D
	var el := "fogo"
	var els: Array = []
	var estagio := 1
	var target: Node2D
	var speed := 560.0
	var big := false
	var on_hit: Callable
	var _from := Vector2.ZERO
	var _last := Vector2.ZERO
	var _t := 0.0
	var _dist := 1.0
	var _trail := []
	var _light: PointLight2D
	var _halo: Node2D
	## pedacinhos soltos: [pos global, vel, vida, vida_max, rot, giro]
	var _bits := []
	var _spawn := 0.0
	## Bola de Fogo no visual novo (world/fogo_fx.gd): esfera em shader saindo de um círculo
	var _bola: Node2D
	var _raio_px := 30.0

	func _ready() -> void:
		material = null  # sólido; o brilho vai no _halo (aditivo)
		z_index = 5
		_from = global_position
		_last = target.global_position
		_dist = maxf(1.0, _from.distance_to(_last))
		if el == "agua" and els == ["agua"]:
			speed *= 1.35
			preload("res://scripts/world/agua_fx.gd").jato(get_parent(), _from, target, maxf(0.08, _dist / speed))
			_bola = Node2D.new()   # o desenho é o jato; este nó só acompanha a chegada
			add_child(_bola)
			_light = LightKit.make(SpellArt.cor(el), 1.4 if big else 1.0, 0.9, false, 0.2)
			add_child(_light)
			return
		if el == "raio" and els == ["raio"]:
			preload("res://scripts/world/raio_fx.gd").elo(get_parent(), _from + Vector2(0, -44), _last + Vector2(0, -36))
			speed *= 3.0
			_bola = Node2D.new()   # o desenho é o próprio raio; este nó só acompanha a chegada
			add_child(_bola)
			_light = LightKit.make(SpellArt.cor(el), 1.4 if big else 1.0, 0.9, false, 0.2)
			add_child(_light)
			return
		if el == "vento" and els == ["vento"]:
			var vento := preload("res://scripts/world/vento_fx.gd")
			speed *= 1.35
			var rumo_v := (_last - _from).normalized()
			_bola = vento.lamina(self, rumo_v, big)
			_bola.position = Vector2(0, -44)
			preload("res://scripts/world/fogo_fx.gd").selo_em_pe(get_parent(), _from + Vector2(0, -44) + rumo_v * 10.0, rumo_v, 46.0, 0.45, false, false, true)
			_light = LightKit.make(SpellArt.cor(el), 1.4 if big else 1.0, 0.9, false, 0.2)
			add_child(_light)
			return
		if el == "gelo" and els == ["gelo"]:
			var gelo := preload("res://scripts/world/gelo_fx.gd")
			speed *= 1.35
			var para := (_last - _from).normalized()
			_bola = gelo.cometa(self, para, big)
			_bola.position = Vector2(0, -44)
			preload("res://scripts/world/fogo_fx.gd").selo_em_pe(get_parent(), _from + Vector2(0, -44) + para * 10.0, para, 46.0, 0.45, true, true)
			_light = LightKit.make(SpellArt.cor(el), 1.4 if big else 1.0, 0.9, false, 0.2)
			add_child(_light)
			return
		if el == "lava" and els == ["lava"]:
			var lava := preload("res://scripts/world/lava_fx.gd")
			speed *= 1.35
			_raio_px = (22.0 + 3.0 * clampi(estagio - 1, 0, 4)) * (1.45 if big else 1.0)
			var rumo := (_last - _from).normalized()
			_bola = lava.bola(self, _raio_px, rumo)
			_bola.position = Vector2(0, -44)
			_bola.scale = Vector2.ONE * 0.45
			preload("res://scripts/world/fogo_fx.gd").selo_em_pe(get_parent(), _from + Vector2(0, -44) + rumo * 10.0, rumo, _raio_px * 1.9, 0.45)
			_light = LightKit.make(SpellArt.cor(el), 1.4 if big else 1.0, 0.9, false, 0.2)
			add_child(_light)
			return
		if el == "fogo" and els == ["fogo"]:
			var fx := preload("res://scripts/world/fogo_fx.gd")
			speed *= 1.35   # pedido do dono: ataque à distância mais rápido
			_raio_px = (30.0 + 4.0 * clampi(estagio - 1, 0, 4)) * (1.45 if big else 1.0)
			var dir := (_last - _from).normalized()
			_bola = fx.esfera(self, _raio_px, dir)
			_bola.position = Vector2(0, -44)
			_bola.scale = Vector2.ONE * 0.45
			fx.selo_em_pe(get_parent(), _from + Vector2(0, -44) + dir * 10.0, dir, _raio_px * 1.5, 0.45)
			_light = LightKit.make(SpellArt.cor(el), 1.4 if big else 1.0, 0.9, false, 0.2)
			add_child(_light)
			return
		_light = LightKit.make(SpellArt.cor(el), 0.8 if not big else 1.4, 0.7, false, 0.2)
		_light.visible = el == "fogo" or el == "lava" or (Spellbook.ELEMENTS.has(el) and not SpellArt.MOBILE)
		add_child(_light)
		if Spellbook.ELEMENTS.has(el):
			_halo = Node2D.new()
			_halo.material = SpellFx._add_mat()
			_halo.draw.connect(_desenhar_halo)
			add_child(_halo)

	## Halo em volta do projétil, rastro de luz e, nas magias fundidas, o segundo elemento em órbita.
	func _desenhar_halo() -> void:
		var s := 1.8 if big else 1.0
		var cabeca: Vector2 = _trail[0] - global_position if _trail.size() > 0 else Vector2(0, -44)
		# brilho anime do elemento (world/anime_art.gd), maior conforme o estágio
		AnimeArt.projetil(_halo, cabeca, (_last - _from).normalized(), s * float(AnimeArt.ESCALA[clampi(estagio, 1, 5)]), _t, el, true)
		if els.size() > 1:
			AnimeArt.helice(_halo, cabeca, (_last - _from).normalized(), s * 0.8, _t, el, str(els[1] if str(els[0]) == el else els[0]))

	func _process(delta: float) -> void:
		_t += delta
		if is_instance_valid(target):
			_last = target.global_position
		var to := _last - _from
		var k := clampf(_t * speed / maxf(1.0, to.length()), 0.0, 1.0)
		var p := _from.lerp(_last, k)
		# bateu numa parede no caminho: explode ali, sem acertar
		if k < 1.0 and not Rules.has_sight(global_position, p):
			SpellArt.impact(get_parent(), global_position, el, big)
			_detach_bits()
			queue_free()
			return
		if _bola != null:
			global_position = p
			_light.position = Vector2(0, -44)
			_bola.scale = Vector2.ONE * minf(1.0, 0.45 + _t * 5.0)
			if el == "lava":
				preload("res://scripts/world/lava_fx.gd").cauda(_bola, p.distance_to(_from), _raio_px)
			elif el == "vento":
				preload("res://scripts/world/vento_fx.gd").cauda(_bola, p.distance_to(_from))
			elif el == "gelo":
				preload("res://scripts/world/gelo_fx.gd").cauda(_bola, p.distance_to(_from))
			if k >= 1.0:
				if on_hit.is_valid() and is_instance_valid(target):
					on_hit.call()
				queue_free()
			return
		var h := 44.0
		if el == "terra":
			h = 44.0 + sin(k * PI) * minf(120.0, to.length() * 0.35)
		global_position = p
		_light.position = Vector2(0, -h)
		_trail.push_front(Vector2(0, -h) + global_position)
		if _trail.size() > 4:
			_trail.pop_back()
		# solta pedacinhos do elemento
		_spawn -= delta
		if _spawn <= 0.0 and k < 1.0:
			_spawn = 0.035
			var dir := to.normalized()
			var side := Vector2(-dir.y, dir.x)
			var v := -dir * randf_range(20, 70) + side * randf_range(-50, 50)
			match el:
				"agua", "lava": v += Vector2(0, -randf_range(10, 60))
				"natureza": v += Vector2(0, -randf_range(0, 30))
				"fogo": v += Vector2(0, -randf_range(30, 70))
			var life := randf_range(0.35, 0.7)
			_bits.append([global_position + Vector2(0, -h) + side * randf_range(-5, 5), v, life, life, randf() * TAU, randf_range(-8, 8)])
		for bt in _bits:
			bt[2] -= delta
			var g := 0.0
			match el:
				"agua", "lava", "terra", "gelo": g = 380.0
				"natureza": g = 60.0
				"fogo": g = -40.0
			bt[1] += Vector2(0, g * delta)
			if el == "natureza":
				var vv: Vector2 = bt[1]
				vv.x += sin(_t * 9.0 + float(bt[4])) * 40.0 * delta
				bt[1] = vv
			bt[0] += bt[1] * delta
			bt[4] += float(bt[5]) * delta
		_bits = _bits.filter(func(bt): return bt[2] > 0.0)
		queue_redraw()
		if _halo != null:
			_halo.queue_redraw()
		if k >= 1.0:
			if on_hit.is_valid() and is_instance_valid(target):
				on_hit.call()
			_detach_bits()
			queue_free()

	## os pedacinhos que ainda estão no ar continuam caindo depois do impacto
	func _detach_bits() -> void:
		if _bits.is_empty() or not is_instance_valid(get_parent()):
			return
		var bits := _bits.duplicate(true)
		var e := el
		SpellArt.fxn(get_parent(), Vector2.ZERO, 0.7, func(n: DrawFx, k: float):
			for bt in bits:
				var q: Vector2 = bt[0] + bt[1] * k * 0.7 + Vector2(0, 190.0 * k * k * 0.5)
				SpellArt.bit(n, e, q, float(bt[4]) + k * float(bt[5]), (1.0 - k) * float(bt[2]) / float(bt[3])))

	## cauda afinando a partir da cabeça (faixas de quadriláteros: sem bolinhas)
	func _tail(w0: float, col: Color, col2: Color) -> void:
		var n := _trail.size()
		if n < 3:
			return
		var L := []
		var R := []
		for i in n:
			var q: Vector2 = _trail[i] - global_position
			var dv: Vector2 = _trail[maxi(0, i - 1)] - _trail[mini(n - 1, i + 1)]
			var nx := Vector2(-dv.y, dv.x).normalized() if dv.length() > 0.01 else Vector2.UP
			var w := w0 * (1.0 - float(i) / n)
			L.append([q + nx * w, q + nx * w * 0.45])
			R.append([q - nx * w, q - nx * w * 0.45])
		for i in n - 1:
			var f := 1.0 - float(i) / n
			# triângulos direto (sem triangulação: não falha quando a cauda faz curva)
			for k2 in 2:
				var cc: Color = Color(col, col.a * f) if k2 == 0 else Color(col2, col2.a * f)
				var cs := PackedColorArray([cc, cc, cc])
				var a0: Vector2 = L[i][k2]
				var a1: Vector2 = L[i + 1][k2]
				var b0: Vector2 = R[i][k2]
				var b1: Vector2 = R[i + 1][k2]
				draw_primitive(PackedVector2Array([a0, a1, b1]), cs, PackedVector2Array())
				draw_primitive(PackedVector2Array([a0, b1, b0]), cs, PackedVector2Array())

	func _draw() -> void:
		if _bola != null:
			return
		var c: Vector2 = _trail[0] - global_position if _trail.size() > 0 else Vector2(0, -44)
		var dir := (_last - _from).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var s := 1.8 if big else 1.0
		for bt in _bits:
			SpellArt.bit(self, el, bt[0] - global_position, float(bt[4]), float(bt[2]) / float(bt[3]))
		if AnimeArt.tem(el):
			AnimeArt.projetil(self, c, dir, s * float(AnimeArt.ESCALA[clampi(estagio, 1, 5)]), _t, el, false)
			return
		match el:
			"fogo":
				# bola de fogo redonda com chamas curtinhas para trás
				_tail(5.0 * s, Color(0.95, 0.25, 0.03, 0.5), Color(1, 0.7, 0.2, 0.6))
				draw_set_transform(c, (-dir).angle() + PI * 0.5, Vector2.ONE * s)
				for j in 3:
					SpellArt.flame(self, Vector2((j - 1) * 4.0, 2.0), 16.0 - absf(j - 1) * 5.0, 6.0, _t, j * 2.3)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				ElemArt.circle(self, c, 9.5 * s, Color(0.95, 0.3, 0.04))
				ElemArt.circle(self, c + dir * 1.5 * s, 6.5 * s, Color(1, 0.62, 0.15))
				ElemArt.circle(self, c + dir * 2.5 * s, 3.5 * s, Color(1, 0.95, 0.7))
			"lava":
				_tail(4.5 * s, Color(0.35, 0.08, 0.03, 0.9), Color(1, 0.42, 0.06, 0.95))
				SpellArt.lava(self, c, 9.0 * s, _t * 2.0, 7, 1.0, 0.8)
			"agua":
				_tail(4.5 * s, Color(0.2, 0.5, 1.0, 0.55), Color(0.75, 0.92, 1.0, 0.8))
				SpellArt.poly(self, PackedVector2Array([c + dir * 10 * s, c + nrm * 5 * s, c - dir * 6 * s, c - nrm * 5 * s]), Color(0.6, 0.85, 1.0, 0.95))
			"gelo":
				_tail(4.0 * s, Color(0.7, 0.9, 1.0, 0.3), Color(1, 1, 1, 0.35))
				var tip := c + dir * 16 * s
				SpellArt.poly(self, PackedVector2Array([tip, c + nrm * 5 * s, c - dir * 12 * s, c - nrm * 5 * s]), Color(0.75, 0.92, 1, 0.95))
				draw_line(c - dir * 11 * s, tip, Color(1, 1, 1), 1.5, SpellArt.AA)
			"vento":
				for i in 4:
					var off := nrm * (i - 1.5) * 6.0 * s
					var pts := PackedVector2Array()
					for j in 8:
						var f := j / 7.0
						pts.append(c + off - dir * f * 22.0 * s + nrm * sin(_t * 18.0 + f * 5.0 + i) * 4.0)
					ElemArt.polyline(self, pts, Color(0.85, 1, 0.95, 0.7 - absf(i - 1.5) * 0.15), 2.0, SpellArt.AA)
				var a0 := dir.angle() - 1.2
				ElemArt.arc(self, c, 12 * s, a0, a0 + 2.4, 16, Color(0.9, 1, 0.97, 0.9), 3.0, SpellArt.AA)
			"terra":
				SpellArt.rock(self, c, 9 * s, Color(0.45, 0.38, 0.3), 3, _t * 9.0)
			"natureza":
				for i in 3:
					var b: Vector2 = c + nrm * (i - 1) * 7 - dir * absf(i - 1) * 8
					SpellArt.thorn(self, b - dir * 14, b + dir * 9, 2.5, Color(0.25, 0.55, 0.15))
			"faca", "flecha", "lanca":
				var L: float = {"faca": 14.0, "flecha": 26.0, "lanca": 34.0}[el] * s
				var spin := _t * 22.0 if el == "faca" else 0.0
				var dd := dir.rotated(spin)
				var qq := Vector2(-dd.y, dd.x)
				if el != "faca":
					ElemArt.ribbon(self, PackedVector2Array([c - dd * L, c + dd * L * 0.5]), 1.4, 1.4, Color(0.45, 0.32, 0.18))
					SpellArt.poly(self, PackedVector2Array([c + dd * L * 0.85, c + dd * L * 0.5 + qq * 4.0, c + dd * L * 0.5 - qq * 4.0]), Color(0.72, 0.74, 0.78))
					SpellArt.poly(self, PackedVector2Array([c - dd * L, c - dd * L * 0.75 + qq * 4.0, c - dd * L * 0.8]), Color(0.85, 0.82, 0.75))
					SpellArt.poly(self, PackedVector2Array([c - dd * L, c - dd * L * 0.75 - qq * 4.0, c - dd * L * 0.8]), Color(0.85, 0.82, 0.75))
				else:
					SpellArt.poly(self, PackedVector2Array([c + dd * L * 0.6, c + qq * 2.5, c - dd * L * 0.1, c - qq * 2.5]), Color(0.8, 0.82, 0.86))
					ElemArt.ribbon(self, PackedVector2Array([c - dd * L * 0.1, c - dd * L * 0.5]), 2.2, 2.2, Color(0.3, 0.2, 0.12))
			"teia":
				for i in 6:
					var a := TAU * i / 6.0 + _t * 3.0
					draw_line(c, c + Vector2.from_angle(a) * 10.0 * s, Color(0.95, 0.95, 0.9, 0.85), 1.2)
				for r in [4.0, 7.5]:
					ElemArt.arc(self, c, r * s, 0, TAU, 12, Color(0.95, 0.95, 0.9, 0.7), 1.0)
			"trevas":
				for i in 4:
					var off := Vector2(sin(_t * 9.0 + i * 1.7), cos(_t * 7.0 + i)) * 4.0
					ElemArt.puff(self, c + off - dir * i * 5.0, (8.0 - i * 1.4) * s, Color(0.28, 0.08, 0.36, 0.55 - i * 0.1))
				ElemArt.circle(self, c, 3.5 * s, Color(0.75, 0.45, 1.0, 0.9))
			"gosma":
				ElemArt.drop(self, c, dir * 300.0, 6.0 * s, Color(0.45, 0.9, 0.35, 0.92))
			"lasca":
				var sp := _t * 16.0
				SpellArt.poly(self, PackedVector2Array([c + Vector2.from_angle(sp) * 8.0, c + Vector2.from_angle(sp + 2.2) * 3.0, c + Vector2.from_angle(sp + 3.6) * 6.0]), Color(0.85, 0.72, 0.4))
			_:
				SpellArt.poly(self, PackedVector2Array([c + dir * 9 * s, c + nrm * 5 * s, c - dir * 9 * s, c - nrm * 5 * s]), SpellArt.cor(el))


# ------------------------------------------------------------ sangue
## Sangue ao levar dano: gotas com gravidade e uma mancha no chão que some devagar.
## kind: "sangue", "osso" (esqueleto: lascas), "pedra" (golem), "palha" (boneco) ou um elemento (invocação).
static var _pocas := 0
## No máximo tantas poças de sangue ao mesmo tempo (para não pesar em lutas grandes).
const MAX_POCAS := 14
const MAX_POCAS_CEL := 6


class DashGhost:
	extends Node2D
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t > 0.28:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var a := 0.34 * (1.0 - _t / 0.28)
		PlaceholderPainter.ellipse(self, Vector2(0, -34), 11.0, 30.0, Color(0.6, 0.8, 1.0, a))
		PlaceholderPainter.ellipse(self, Vector2(0, -70), 7.0, 8.0, Color(0.7, 0.85, 1.0, a))


## Ação para chamar mais tarde (impacto de magia). Se quem a criou já saiu do jogo, não faz nada:
## perguntar `is_valid()` à função de um objeto apagado fecha o Godot (signal 11, 4.4.1 e 4.7.2).
static func seguro(cb: Callable) -> Callable:
	var id := cb.get_object_id()
	return func():
		if is_instance_id_valid(id) and cb.is_valid():
			cb.call()


static func fx(parent: Node, pos: Vector2, life: float, f: Callable, add := true, z := 4) -> DrawFx:
	var n := DrawFx.new()
	n.fn = f
	n.fn_dono = f.get_object_id()
	n.life = life
	n.position = pos
	n.z_index = z
	if Prof.on:
		var pilha := get_stack()
		for k in range(1, pilha.size()):
			if not ["fx", "fxn", "fxg"].has(str(pilha[k].function)):
				n.origem = str(pilha[k].function) + ":" + str(pilha[k].line)
				break
	if add:
		n.material = SpellFx._add_mat()
	parent.add_child(n)
	return n


## No chão, atrás dos personagens (poça, rachadura, rio de lava).
static func fxg(parent: Node, pos: Vector2, life: float, f: Callable) -> DrawFx:
	var n := fx(parent, pos, life, f, false, -1)
	n.passo = 1.0 / 15.5  # desenho no chão: muda devagar
	return n


## Partículas com gravidade (g > 0 cai).
static func parts(parent: Node, pos: Vector2, amount: int, speed: float, life: float, size: float, a: Color, b: Color, g := 0.0, spread := 180.0, dir := Vector2.UP, add := true) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	if not cabe_emissor():
		p.queue_free()  # tela já cheia de faíscas: este não aparece
		return p
	p.amount = maxi(1, int(amount * (1.0 + 0.25 * boost) * (0.6 if MOBILE else 1.0)))
	if _emissores >= (MAX_EMISSORES_CEL if MOBILE else MAX_EMISSORES):
		p.amount = maxi(2, p.amount / 4)  # luta enorme: as novas explosões são pequenas
	if Settings.modo60():
		p.amount = maxi(1, p.amount / 2)
	contar_emissor(p)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.9
	p.texture = LightKit.radial()
	if add:
		p.material = SpellFx._add_mat()
	p.direction = dir
	p.spread = spread
	p.gravity = Vector2(0, g)
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	p.color_ramp = SpellFx._ramp(a, b)
	p.position = pos
	p.z_index = 5
	parent.add_child(p)
	p.emitting = true
	if p.is_inside_tree():
		p.get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)
	else:
		p.queue_free()  # o lugar onde ia aparecer está saindo de cena
	return p


## Sem marcas no chão nem bolas de luz: só o elemento aparece.
static func _no(_a = null, _b = null, _c = null, _d = null, _e = null, _f = null) -> void:
	pass


## Sem brilho somado (pedra, raiz, espinho).
static func fxn(parent: Node, pos: Vector2, life: float, f: Callable) -> DrawFx:
	return fx(parent, pos, life, f, false)


## Convexo? (teste barato: o sinal da curva não muda) — aí não precisa triangular para conferir.
static func _convex(pts: PackedVector2Array) -> bool:
	var sgn := 0
	var n := pts.size()
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var c: Vector2 = pts[(i + 2) % n]
		var cr := (b - a).cross(c - b)
		if absf(cr) < 0.0001:
			continue
		var sg := 1 if cr > 0.0 else -1
		if sgn == 0:
			sgn = sg
		elif sg != sgn:
			return false
	return true


static func thorn(n: CanvasItem, base: Vector2, tip: Vector2, w: float, col: Color) -> void:
	var d := (tip - base).normalized()
	var s := Vector2(-d.y, d.x) * w
	SpellArt.poly(n, PackedVector2Array([base + s, tip, base - s]), col)
	n.draw_line(base, tip, col.lightened(0.3), 1.0, SpellArt.AA)


static func shake(node: Node, amount: float, dur: float) -> void:
	if sem_tremor:
		return
	var cam := node.get_viewport().get_camera_2d()
	if cam == null:
		return
	var tw := cam.create_tween()
	for i in int(dur / 0.05):
		tw.tween_property(cam, "offset", Vector2(randf_range(-amount, amount), -30 + randf_range(-amount, amount)), 0.05)
	tw.tween_property(cam, "offset", Vector2(0, -30), 0.05)


static func ellipse(n: CanvasItem, c: Vector2, rx: float, col: Color, filled := true, w := 2.0) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * rx * 0.5))
	if filled:
		SpellArt.poly(n, pts, col)
	else:
		ElemArt.polyline(n, pts, col, w, SpellArt.AA)


static func jag(n: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float, segs := 7, amp := 9.0) -> void:
	var pts := PackedVector2Array([a])
	for k in range(1, segs):
		pts.append(a.lerp(b, float(k) / segs) + Vector2(randf_range(-amp, amp), randf_range(-amp, amp)))
	pts.append(b)
	ElemArt.polyline(n, pts, Color(col, col.a * 0.35), w * 3.0, SpellArt.AA)
	ElemArt.polyline(n, pts, col, w, SpellArt.AA)
	ElemArt.polyline(n, pts, Color(1, 1, 1, col.a), maxf(1.0, w * 0.4), SpellArt.AA)


# ------------------------------------------------------------ estágio visual (B3)
## Overlay de estágio para projéteis e areas: 1=sem efeito, 2=dois anéis (nív. >=100), 3=faíscas (nív. >=200), 4=runa (nív. >=300), 5=onda de choque (nív. >=400)
static func estagio_overlay(parent: Node, pos: Vector2, el: String, estagio: int) -> void:
	if estagio <= 1:
		return
	var c := MagiaFx.cor(el)
	match estagio:
		2:
			# Dois anéis concêntricos
			SpellFx.ring(parent, pos, 14.0, c.lightened(0.3), 0.4)
			SpellFx.ring(parent, pos, 26.0, c, 0.6)
		3:
			# Faíscas subindo
			parts(parent, pos + Vector2(0, -40), 35, 120.0, 0.7, 0.06, c.lightened(0.5), c, -90.0, 180.0)
			SpellFx.ring(parent, pos, 16.0, c.lightened(0.4), 0.5)
		4:
			# Runa no chão
			fxg(parent, pos, 1.2, func(n: DrawFx, k: float):
				var a := 1.0 - k
				_no(n, Vector2.ZERO, RX * 1.2, Color(c, 0.6 * a), false, 2.0)
				for i in 6:
					var t := TAU * i / 6.0 + k * 2.0
					n.draw_line(Vector2(cos(t), sin(t) * 0.5) * RX * 1.2, Vector2(cos(t + 2.1), sin(t + 2.1) * 0.5) * RX * 1.2, Color(c.lightened(0.3), a * 0.8), 1.5, SpellArt.AA))
			# Anel de fundo
			SpellFx.ring(parent, pos, 34.0, c, 0.5)
		5:
			# Onda de choque e clarão
			fx(parent, pos, 0.6, func(n: DrawFx, k: float):
				_no(n, Vector2.ZERO, RX * (0.5 + k * 2.5), Color(1, 1, 1, (1.0 - k) * 0.7), false, 4.0 * (1.0 - k)))
			_no(parent, pos + Vector2(0, -30), c, 3.0, 2.0, 0.5)
			SpellFx.ring(parent, pos, 44.0, c, 0.6)
			# Clarão extra
			MagiaFx.clarao(parent, pos, el, 0.45, 45.0)
