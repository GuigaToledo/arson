extends RefCounted
## Misturas de Terra + Natureza no visual aprovado (prompts/previa-terra-mistura-isometrico.html):
## Estaca de Espinhos e Floresta Petrificada. Só desenho: não mexe em dano nem prende ninguém.
## Sem class_name: use preload. As peças 3D saem de ferramentas/sprites3d/floresta_pecas.py.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const Terra := preload("res://scripts/world/terra_fx.gd")
const Natureza := preload("res://scripts/world/natureza_fx.gd")
const ESTACA := preload("res://shaders/floresta_estaca.gdshader")
const PRENDE := preload("res://shaders/floresta_prende.gdshader")
const ARVORE := preload("res://shaders/floresta_arvore.gdshader")
const SOLO := preload("res://shaders/floresta_solo.gdshader")
const CORRE := preload("res://shaders/floresta_corre.gdshader")
const COVA := preload("res://shaders/floresta_cova.gdshader")
const PO := preload("res://shaders/floresta_po.gdshader")
const FLORES := preload("res://shaders/floresta_flores.gdshader")
const FARPAS := preload("res://shaders/floresta_farpas.gdshader")
const ESTATUA := preload("res://shaders/floresta_estatua.gdshader")
const TEX_RAIZ := preload("res://assets/vf/magia/floresta_raiz.png")
const TEX_ARVORES := [preload("res://assets/vf/magia/floresta_arvore0.png"), preload("res://assets/vf/magia/floresta_arvore1.png")]
const TEX_ROCHAS := preload("res://assets/vf/magia/floresta_rochas.png")
const LUZ := Color(0.5, 1.0, 0.4)

const BATE := 0.8       # Estaca: do lançamento até atravessar o alvo
const SALTO := 0.66     # Estaca: rompe o chão atrás do alvo
const PEDRA := 0.85     # Floresta: a onda de pedra começa
const RACHA := 1.25     # Floresta: rachaduras verdes
const BUM := 1.6        # Floresta: tudo se parte (é quando vem o dano)
const DUR := 4.6
# lugar (em raios), tamanho, árvore, espelho
const LUGARES := [[Vector2(0.0, -0.274), 0.86, 1, 1.0], [Vector2(0.49, -0.23), 0.80, 0, 1.0], [Vector2(-0.39, -0.146), 0.74, 1, -1.0],
	[Vector2(0.73, -0.012), 0.72, 0, -1.0], [Vector2(-0.61, 0.036), 0.58, 0, 1.0], [Vector2(-0.33, 0.35), 0.42, 1, 1.0], [Vector2(0.61, 0.28), 0.50, 1, -1.0]]

static var _florestas: Array = []   # [quando (ms), onde]


static func _daqui(pai: Node, s: float, fn: Callable) -> void:
	pai.get_tree().create_timer(s).timeout.connect(func():
		if is_instance_valid(pai):
			fn.call())


static func _un(v: Vector2) -> Vector2:   # pixels (y para baixo) -> unidades do shader (y para cima)
	return Vector2(v.x, -v.y) / Fx.U


static func po(pai: Node, pos: Vector2, forte: float, nuvem := 0.16, cinza := 0.35, pedras := 12, z := 5) -> void:
	var r := 330.0 * maxf(0.45, maxf(forte * 0.85, nuvem * 2.0))
	Fx._quadro(pai, pos, PO, Rect2(-r, -r, r * 2.0, r * 1.7), 1.3,
		{"rochas": TEX_ROCHAS, "u_forte": forte, "u_nuvem": nuvem, "u_cinza": cinza, "u_pedras": pedras, "u_sem": float(randi() % 60)}, z)


static func cova(pai: Node, pos: Vector2, raio: float, trinca: float, dur: float) -> void:
	var r := 330.0 * maxf(raio * 3.0, trinca * 1.7)
	Fx._quadro(pai, pos, COVA, Fx._quad(r, r * 0.65), dur, {"rochas": TEX_ROCHAS, "u_raio": raio, "u_trinca": trinca, "u_fim": dur, "u_sem": float(randi() % 40)}, -2)


static func flores(pai: Node, pos: Vector2, raio: float, dur: float, pontas := 0.0) -> void:
	var area := Fx._quad(330.0 * raio * 1.4, 330.0 * raio * 0.85) if pontas <= 0.0 else Rect2(-95, -95, 190, 130)
	Natureza.quadro(pai, pos, FLORES, area, dur, {"u_raio": raio, "u_fim": dur, "u_pontas": pontas, "u_sem": float(randi() % 40)}, -2 if pontas <= 0.0 else 0)


static func farpas(pai: Node, pos: Vector2, forte: float) -> void:
	Natureza.quadro(pai, pos, FARPAS, Fx._quad(215.0, 215.0), 1.0, {"u_forte": forte, "u_sem": float(randi() % 60)}, 6)


static func _comprimento(a: Vector2, c: Vector2, b: Vector2) -> float:
	var total := 0.0
	var ant := a
	for i in range(1, 27):
		var k := i / 26.0
		var q := a.lerp(c, k).lerp(c.lerp(b, k), k)
		total += ant.distance_to(q)
		ant = q
	return total


## Um salto da raiz: a, c, b em pixels a partir de `pos`.
static func _arco(pai: Node, pos: Vector2, a: Vector2, c: Vector2, b: Vector2, dur: float, de := 0.0, ate := 1.0, z := 0) -> Node2D:
	var area := Rect2(a, Vector2.ZERO).expand(b).expand((a + b) * 0.25 + c * 0.5).grow(48.0)
	return Fx._quadro(pai, pos, ESTACA, area, dur, {"atlas_raiz": TEX_RAIZ, "u_a": _un(a), "u_c": _un(c), "u_b": _un(b), "u_de": de, "u_ate": ate}, z)


## Estaca de Espinhos (alvo único): a raiz mergulha na frente do mago, corre por baixo da terra,
## salta por trás do alvo, atravessa e mergulha de novo.
static func estaca(pai: Node, de: Vector2, alvo: Node2D, ao_bater: Callable) -> void:
	var ultimo := [alvo.global_position]
	var id := alvo.get_instance_id()   # o alvo pode morrer com a raiz no caminho
	var onde := func() -> Vector2:
		if is_instance_id_valid(id):
			ultimo[0] = (instance_from_id(id) as Node2D).global_position
		return ultimo[0]
	var v: Vector2 = ultimo[0] - de
	var dir := v.normalized() if v.length() > 1.0 else Vector2.RIGHT
	var esc := 0.135
	Terra.selo(pai, de, ultimo[0])
	# primeiro mergulho
	var a0 := de + dir * 44.0
	var a1 := de + dir * clampf(v.length() * 0.42, 95.0, 190.0)
	var topo := (a0 + a1) * 0.5 + Vector2(6.0 if absf(dir.x) < 0.2 else 0.0, -235.0)
	var l1 := _comprimento(a0, topo, a1) / Fx.U
	var q1 := _arco(pai, a0, Vector2.ZERO, topo - a0, a1 - a0, 0.85, 0.0, 1.0, 0)
	q1.mover = func(t: float):
		(q1.material as ShaderMaterial).set_shader_parameter("u_cab", minf(t / 0.32, 1.0) * l1 + maxf(0.0, t - 0.32) * 2.6)
	cova(pai, a0, 0.085, 0.0, 2.6)
	po(pai, a0, 0.6, 0.12, 0.35, 9)
	# corre por baixo da terra até sair atrás do alvo
	_daqui(pai, 0.3, func():
		var fim: Vector2 = onde.call()
		var ate := fim + dir * 40.0 - a1
		cova(pai, a1, 0.085, 0.0, 2.6)
		po(pai, a1, 0.7, 0.13)
		var area := Rect2(Vector2.ZERO, Vector2.ZERO).expand(ate).grow(70.0)
		area = area.grow_individual(area.size.x * 0.08, area.size.y * 0.08, area.size.x * 0.08, area.size.y * 0.08)
		Fx._quadro(pai, a1, CORRE, area, 3.0, {"rochas": TEX_ROCHAS, "u_ate": _un(ate), "u_corre": SALTO - 0.3, "u_fim": 3.0}, -2)
		_daqui(pai, 0.16, func(): po(pai, a1 + ate * 0.5, 0.45, 0.1, 0.35, 7)))
	_daqui(pai, SALTO, func():
		var pos: Vector2 = onde.call()
		var b := dir * Vector2(74.0, 82.0)
		if absf(b.x) < 34.0:                       # indo reto para cima ou para baixo: abre o arco de lado
			b.x = 34.0 if b.x >= 0.0 else -34.0
		var f := b * -1.15
		var peito := Vector2(0, -52)
		var c := peito * 2.0 - (b + f) * 0.5
		var l2 := _comprimento(b, c, f) / Fx.U
		cova(pai, pos + b, 0.1, 0.24, 2.4)
		po(pai, pos + b, 1.0, 0.17, 0.35, 16, 0)
		var chega := BATE - SALTO
		for metade: int in [0, 1]:
			# cada metade do corpo fica atrás ou na frente do alvo, conforme o lado de onde vem
			var lado: Vector2 = b if metade == 0 else f
			var frente: bool = lado.y > 1.0 or (absf(lado.y) <= 1.0 and metade == 1)
			var dy := Vector2(0, 1.0 if frente else -1.0)
			var q := _arco(pai, pos + dy, b, c, f, 1.12, 0.0 if metade == 0 else 0.48, 0.5 if metade == 0 else 1.0, 0)
			q.mover = func(t: float):
				q.global_position = (onde.call() as Vector2) + dy
				var h := t / chega * l2 * 0.5
				if h > l2 * 1.08:                  # atravessado: gira devagar e depois recolhe
					var passou := t - chega * 2.16
					h = l2 * 1.08 + minf(passou, 0.35) * 0.3 + maxf(0.0, passou - 0.35) * 3.2
				var m := q.material as ShaderMaterial
				m.set_shader_parameter("u_cab", h)
				if frente:
					m.set_shader_parameter("u_furo", clampf((t - chega) / 0.04, 0.0, 1.0) * clampf((1.05 - t) / 0.25, 0.0, 1.0))
		_daqui(pai, chega * 2.0, func():
			var p: Vector2 = ultimo[0]
			cova(pai, p + f, 0.1, 0.24, 2.6)
			po(pai, p + f, 1.0, 0.17, 0.35, 16)
			_daqui(pai, 0.75, func():
				flores(pai, p + f, 0.1, 1.7, 1.0)
				flores(pai, p, 0.28, 1.9))))
	_daqui(pai, BATE, func():
		var corpo: Vector2 = (onde.call() as Vector2) + Vector2(0, -52)
		ao_bater.call()
		SpellFx.flash(pai, corpo, LUZ, 0.7, 0.9, 0.18)
		farpas(pai, corpo, 1.1)
		po(pai, corpo, 0.7, 0.13, 0.35, 9)
		for i in 2:
			_daqui(pai, 0.18 + i * 0.18, func(): farpas(pai, (onde.call() as Vector2) + Vector2(0, -52), 0.55)))


## Põe (ou tira) o material de pedra no desenho do monstro.
static func _vestir_pedra(visual: Node2D, m: ShaderMaterial) -> void:
	if m != null:
		if visual.material != null or visual.has_meta("estatua"):
			return
		var filhos := []
		var fila: Array = visual.get_children()   # o sprite do corpo é neto: a camada fica no meio do caminho
		while not fila.is_empty():
			var f = fila.pop_back()
			if f is CanvasItem and not (f is Light2D) and f.material == null and not f.use_parent_material:
				f.use_parent_material = true
				filhos.append(f.get_instance_id())
				fila.append_array(f.get_children())
		visual.material = m
		visual.set_meta("estatua", filhos)
	elif visual.has_meta("estatua"):
		for f in visual.get_meta("estatua"):
			if is_instance_id_valid(f):
				(instance_from_id(f) as CanvasItem).use_parent_material = false
		visual.material = null
		visual.remove_meta("estatua")


## Os galhos agarram um monstro, ele vira estátua, racha e a casca de pedra estoura.
static func _prender(pai: Node, alvo: Node2D, atraso: float) -> void:
	var id := alvo.get_instance_id()
	var e := clampf(float(alvo.info.get("scale", 1.0)), 0.7, 2.2)
	var ini := 0.5
	_daqui(pai, ini, func():
		if not is_instance_id_valid(id):
			return
		var preso := instance_from_id(id) as Node2D
		var q := Fx._quadro(pai, preso.global_position + Vector2(0, 1), PRENDE, Rect2(-60 * e, -115 * e, 120 * e, 125 * e), BUM - ini,
			{"atlas_raiz": TEX_RAIZ, "u_tam": e, "u_pedra0": PEDRA + atraso - ini, "u_racha0": RACHA - ini, "u_sem": float(randi() % 8)})
		var m := ShaderMaterial.new()
		m.shader = ESTATUA
		m.set_shader_parameter("u_alt", 105.0 * e)
		var visual = preso.get("visual")
		if visual is Node2D:
			_vestir_pedra(visual, m)
		q.mover = func(t: float):
			if not is_instance_id_valid(id):
				return
			var pes := (instance_from_id(id) as Node2D).global_position
			q.global_position = pes + Vector2(0, 1)
			m.set_shader_parameter("u_pes", pes)
			m.set_shader_parameter("u_ped", clampf((t + ini - PEDRA - atraso) / 0.3, 0.0, 1.0))
			m.set_shader_parameter("u_ra", (0.5 + 0.5 * float(randf() > 0.4)) if t + ini > RACHA else 0.0)
		# quem sai de cena leva o material junto; quem fica volta ao normal na explosão
		q.tree_exiting.connect(func():
			if is_instance_id_valid(id):
				var vis = instance_from_id(id).get("visual")
				if vis is Node2D and vis.material == m:
					_vestir_pedra(vis, null)))
	_daqui(pai, BUM, func():
		if is_instance_id_valid(id):
			var peito := (instance_from_id(id) as Node2D).global_position + Vector2(0, -50 * e)
			po(pai, peito, 0.95 * e, 0.17 * e, 1.0, 16))


## Floresta Petrificada (área): árvores rompem o chão, galhos agarram, uma onda transforma tudo em
## pedra, racha em verde e estilhaça em BUM segundos, junto com o dano. Do entulho nascem flores.
static func floresta(pai: Node, centro: Vector2, raio_tiles: float, tremer: Callable) -> void:
	var rx := raio_tiles * Fx.TILE_RX
	var raio := rx / Fx.U
	var k := clampf(rx / 271.0, 0.6, 1.3)
	var agora := Time.get_ticks_msec()
	_florestas = _florestas.filter(func(f): return agora - int(f[0]) < int(DUR * 1000.0))
	# repetição de conjunto no mesmo lugar ou mais de duas em pé: versão leve, com menos árvores
	var completa := _florestas.size() < 2 and not _florestas.any(func(f): return (f[1] as Vector2).distance_to(centro) < 200.0)
	if completa:
		_florestas.append([agora, centro])
	Terra._q(pai, centro, SOLO, Fx._quad(rx * 1.95, rx * 1.05), DUR, {"u_raio": raio, "u_onda": PEDRA, "u_racha0": RACHA, "u_bum": BUM, "u_fim": DUR}, -3)
	tremer.call(3.0, 0.7)
	for i in LUGARES.size():
		if not completa and i not in [0, 4, 6]:
			continue
		var l: Array = LUGARES[i]
		var pe: Vector2 = centro + (l[0] as Vector2) * rx
		var t0 := 0.12 + i * 0.05
		var atraso := ((l[0] as Vector2) * Vector2(1, 2)).length() * 0.18
		_daqui(pai, t0, func():
			var tam: float = float(l[1]) * k
			var px := tam * Fx.U
			cova(pai, pe, tam * 0.16, 0.0, DUR - t0 - 0.3)
			po(pai, pe, 0.7 * k, tam * 0.24, 0.35, 8, 0)
			Fx._quadro(pai, pe, ARVORE, Rect2(-px * 0.5, -px * 0.996, px, px * 1.2), DUR - t0 - 0.4,
				{"atlas_arv": TEX_ARVORES[int(l[2])], "u_tam": tam, "u_lado": l[3], "u_cresce": 0.5, "u_pedra0": PEDRA + atraso - t0,
				"u_racha0": RACHA - t0, "u_bum": BUM - t0 + randf() * 0.05, "u_some": BUM - t0 + 1.25 + randf() * 0.3, "u_sem": float(i) * 7.0}, 0))
	if completa:
		for m in Natureza._perto(pai, centro, rx * 1.05, 6):
			_prender(pai, m, ((m.global_position - centro) * Vector2(1, 2)).length() / rx * 0.12)
	_daqui(pai, BUM, func():
		tremer.call(10.0, 0.7)
		SpellFx.flash(pai, centro + Vector2(0, -50), LUZ, 3.4, 2.2, 0.35)
		for i in (8 if completa else 4):
			var an := i * TAU / 8.0 + 0.2
			po(pai, centro + Vector2(cos(an), sin(an) * 0.5) * rx * randf_range(0.35, 0.8), 0.8, 0.2 * k, 0.8, 8)
		_daqui(pai, 0.45, func(): flores(pai, centro, raio * 1.1, DUR - BUM - 0.45)))
