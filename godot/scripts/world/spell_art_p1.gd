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
	var _light: PointLight2D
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
		_bola = preload("res://scripts/world/golpes_fx.gd").tiro(self, el, (_last - _from).normalized(), (1.7 if big else 1.0) * (1.0 + 0.10 * clampi(estagio - 1, 0, 4)))
		_bola.position = Vector2(0, -44)
		_light = LightKit.make(SpellArt.cor(el), 0.8 if not big else 1.4, 0.7, false, 0.2)
		_light.visible = Spellbook.ELEMENTS.has(el) and not SpellArt.MOBILE
		add_child(_light)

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
			queue_free()
			return
		global_position = p
		_light.position = Vector2(0, -44)
		_bola.scale = Vector2.ONE * minf(1.0, 0.45 + _t * 5.0)
		match el:
			"lava":
				if els == ["lava"]:
					preload("res://scripts/world/lava_fx.gd").cauda(_bola, p.distance_to(_from), _raio_px)
			"vento":
				if els == ["vento"]:
					preload("res://scripts/world/vento_fx.gd").cauda(_bola, p.distance_to(_from))
			"gelo":
				if els == ["gelo"]:
					preload("res://scripts/world/gelo_fx.gd").cauda(_bola, p.distance_to(_from))
			"terra":      # a pedra vai em arco
				_bola.position.y = -44.0 - sin(k * PI) * minf(120.0, to.length() * 0.35)
		if k >= 1.0:
			if on_hit.is_valid() and is_instance_valid(target):
				on_hit.call()
			queue_free()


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
