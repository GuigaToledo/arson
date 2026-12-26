extends RefCounted
## Magias de Luz no visual aprovado (prompts/previa-luz-isometrico.html). Só desenho: a cura e as
## regras ficam em quem chama. Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const Tex := preload("res://scripts/world/luz_tex.gd")
const CURA := preload("res://shaders/luz_cura.gdshader")
const FIO := preload("res://shaders/luz_fio.gdshader")
const BENCAO := preload("res://shaders/luz_bencao.gdshader")
const CIRCULO := preload("res://shaders/luz_circulo.gdshader")
const AURA := preload("res://shaders/luz_aura.gdshader")
const LOTUS := preload("res://shaders/luz_lotus.gdshader")
const ASCENSAO := preload("res://shaders/luz_ascensao.gdshader")
const PASTA := "res://assets/vf/magia/luz/"

const U := 267.0            # pixels por unidade: a mesma escala do corpo na prévia


static func _q(pai: Node, pos: Vector2, sombreador: Shader, area: Rect2, dur: float, params := {}, z := 4) -> Node2D:
	params["u"] = U
	return Fx._quadro(pai, pos, sombreador, area, dur, params, z)


## Faz o efeito acompanhar o alvo (pés).
static func _segue(q: Node2D, alvo: Node2D) -> void:
	if alvo != null:
		var seguido := [alvo]      # numa lista: o alvo pode morrer antes do desenho
		q.mover = func(_t: float):
			if is_instance_valid(seguido[0]):
				q.global_position = seguido[0].global_position


static func _par(pai: Node, alvo: Node2D, pos: Vector2, sombreador: Shader, area: Rect2, dur: float, params := {}) -> void:
	for f in [false, true]:
		var p: Dictionary = params.duplicate()
		p["camada_frente"] = f
		_segue(_q(pai, pos, sombreador, area, dur, p, 4 if f else -3), alvo)


## Cura Maior (e a cura recebida): chama de luz envolvendo o alvo.
static func cura(pai: Node, pos: Vector2, alvo: Node2D = null) -> void:
	_par(pai, alvo, pos, CURA, Rect2(-120, -175, 240, 225), 2.2, {"vel": 1.6, "ini_t": 0.8})


## Fio de luz de quem cura até o aliado.
static func fio(pai: Node, de: Vector2, ate: Vector2) -> void:
	var d := ate - de
	var area := Rect2(Vector2(minf(0.0, d.x), minf(0.0, d.y)), d.abs()).grow(120.0)
	_q(pai, de, FIO, area, 0.8, {"fim_": Vector2(d.x, -d.y) / U}, 5)


## Bênção: anel de runas nos pés que apaga conforme o tempo acaba.
static func bencao_estado(dono: Node2D, ativo: bool, resta: float) -> void:
	var atual: Array = dono.get_meta("luz_bencao") if dono.has_meta("luz_bencao") else []
	if ativo:
		if atual.is_empty() or not is_instance_valid(atual[0]):
			atual = []
			for f in [false, true]:
				var q := _q(null, Vector2.ZERO, BENCAO, Rect2(-90, -140, 180, 180), 0.0,
					{"camada_frente": f, "tex_runas": Tex.tex("runas")}, 4 if f else -3)
				dono.add_child(q)
				atual.append(q)
			dono.set_meta("luz_bencao", atual)
		for q in atual:
			(q.material as ShaderMaterial).set_shader_parameter("resta", clampf(resta, 0.0, 1.0))
	elif not atual.is_empty():
		for q in atual:
			if is_instance_valid(q):
				q.queue_free()
		dono.remove_meta("luz_bencao")


## Círculo Sagrado: vitral no chão recebendo fachos coloridos.
static func circulo(pai: Node, pos: Vector2, raio_tiles: float) -> void:
	var e := clampf(raio_tiles * Fx.TILE_RX / (0.4 * U), 1.0, 3.0)
	_par(pai, null, pos, CIRCULO, Rect2(-135 * e, -230 * e, 270 * e, 300 * e), 4.6,
		{"u_escala": e, "tex_vitral": Tex.tex("vitral"), "ini_t": 0.4})


## Aura de Bravura sobre um herói.
static func aura(pai: Node, pos: Vector2, alvo: Node2D = null) -> void:
	_par(pai, alvo, pos, AURA, Rect2(-90, -175, 180, 220), 4.5, {"semente": randf()})


## Retorno da Luz: lótus que se fecha em volta do mago, cura e tira o veneno.
static func lotus(pai: Node, pos: Vector2, alvo: Node2D = null, envenenado := true) -> void:
	_par(pai, alvo, pos, LOTUS, Rect2(-150, -200, 300, 260), 5.0,
		{"vel": 1.25, "ini_t": 0.7, "veneno": 1.0 if envenenado else 0.0})
	for f in [false, true]:
		var l := Lotus.new()
		l.alvo = alvo
		l.frente = f
		l.position = pos
		l.z_index = 3 if f else -2
		pai.add_child(l)


## Abertura da Ascensão: runas, onda e fachos (as asas são desenhadas por asas.gd).
static func ascensao(pai: Node, pos: Vector2, alvo: Node2D = null) -> void:
	_par(pai, alvo, pos, ASCENSAO, Rect2(-260, -280, 520, 420), 3.2, {"tex_runas": Tex.tex("runas"), "ini_t": 0.3})


## Corrente de Luz: a fênix voa de aliado em aliado soltando penas.
static func corrente(pai: Node, pontos: Array) -> void:
	if pontos.size() < 2:
		return
	var f := Fenix.new()
	f.pontos = pontos
	f.z_index = 6
	pai.add_child(f)


## Espírito de Luz: a fadinha voando ao lado da cabeça, um instante atrás.
static func espirito_estado(dono: Node2D, ativo: bool) -> void:
	var atual = dono.get_meta("luz_fada") if dono.has_meta("luz_fada") else null
	if ativo:
		if atual == null or not is_instance_valid(atual):
			var f := Fada.new()
			f.dono = dono
			f.z_index = 4
			dono.add_child(f)
			dono.set_meta("luz_fada", f)
	elif atual != null and is_instance_valid(atual):
		atual.queue_free()
		dono.remove_meta("luz_fada")


class Lotus:
	extends Node2D
	var alvo: Node2D
	var frente := false
	var _t := 0.0
	const ESC := 0.47
	const PE := Vector2(192, 312.5)

	func _process(d: float) -> void:
		_t += d * 1.25
		if _t + 0.7 >= 6.4:
			queue_free()
			return
		if alvo != null and is_instance_valid(alvo):
			global_position = alvo.global_position
		queue_redraw()

	func _draw() -> void:
		var tm := _t + 0.7
		var nasce := 1.0 - pow(1.0 - clampf((tm - 0.7) / 0.7, 0.0, 1.0), 3.0)
		var fecha := smoothstep(1.4, 3.0, tm) * (1.0 - smoothstep(4.4, 4.95, tm))
		var alfa := smoothstep(0.7, 1.0, tm) * (1.0 - clampf((tm - 5.4) / 0.9, 0.0, 1.0))
		var q := int(floor(fecha * 23.0 + 0.5))
		var tam := ESC * lerpf(0.25, 1.0, nasce)
		var a := alfa * (1.0 - 0.5 * fecha if frente else 1.0)     # fechado, a frente é seda translúcida
		var tex: Texture2D = Tex.tex("lotus_frente" if frente else "lotus_tras")
		draw_texture_rect_region(tex, Rect2(-PE * tam, Vector2(384, 384) * tam),
			Rect2((q % 6) * 384, int(q / 6.0) * 384, 384, 384), Color(1, 1, 1, a))
		if not frente:
			return
		var pet: Texture2D = Tex.tex("petala")
		for i in 20:
			var h1 := fposmod(sin(i * 12.9 + 7.0) * 43758.5, 1.0)
			var h2 := fposmod(sin(i * 78.2 + 19.0) * 43758.5, 1.0)
			var k := tm - 4.5 - h2 * 0.5
			if k < 0.0 or k > 2.4:
				continue
			var a0 := i * 2.4 + h1
			var r := (0.12 + 0.34 * h1) * (1.0 - pow(1.0 - clampf(k * 0.8, 0.0, 1.0), 3.0))
			var sobe := (0.16 + 0.22 * h2) * (1.0 - pow(1.0 - clampf(k * 2.0, 0.0, 1.0), 3.0)) - 0.14 * k * k * 0.55
			var pos := Vector2(cos(a0) * r + sin(k * 3.0 + i) * 0.025, -(sin(a0) * r * 0.5 + sobe)) * U
			var tam_p := Vector2((0.022 + 0.012 * h1) * maxf(0.18, absf(cos(k * 4.0 + i))), 0.055 + 0.02 * h1) * U
			var fa := smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(1.7, 2.4, k))
			draw_set_transform(pos, k * (2.0 + h1 * 3.0) * (1.0 if i % 2 == 1 else -1.0) + a0, Vector2.ONE)
			draw_texture_rect(pet, Rect2(-tam_p * 0.5, tam_p), false, Color(1, 1, 1, fa * 0.9))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class Fenix:
	extends Node2D
	var pontos: Array = []
	var _t := 0.0
	var _onde := Vector2.ZERO
	var _linha := 0
	var _penas: Array = []      # [posição, nascimento, semente]
	var _pena_t := 0.0
	const VEL := 430.0          # px por segundo
	const LADO := 128.0

	func _ready() -> void:
		_onde = pontos[0]

	func _voo() -> float:
		var total := 0.0
		for i in range(pontos.size() - 1):
			total += maxf((pontos[i] as Vector2).distance_to(pontos[i + 1]), 1.0)
		return total

	func _process(d: float) -> void:
		_t += d
		var resta := _t * VEL
		var chegou := true
		for i in range(pontos.size() - 1):
			var a: Vector2 = pontos[i]
			var b: Vector2 = pontos[i + 1]
			var comp := maxf(a.distance_to(b), 1.0)
			if resta < comp:
				var k := resta / comp
				var novo := a.lerp(b, k) + Vector2(0, -sin(k * PI) * minf(60.0, comp * 0.3))
				var v := novo - _onde
				if v.length() > 0.5:
					_linha = posmod(roundi(atan2(v.y, v.x) / (PI / 4.0)), 8)
				_onde = novo
				chegou = false
				break
			resta -= comp
		if not chegou:
			_pena_t += d
			if _pena_t > 0.06:
				_pena_t = 0.0
				_penas.append([_onde + Vector2(randf_range(-16, 16), randf_range(-8, 8)), _t, randf()])
		_penas = _penas.filter(func(p): return _t - float(p[1]) < 1.1)
		if chegou and _penas.is_empty():
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var pet: Texture2D = Tex.tex("petala")
		for p in _penas:
			var k: float = _t - float(p[1])
			var s: float = p[2]
			draw_set_transform((p[0] as Vector2) + Vector2(sin(k * 4.0 + s * 9.0) * 8.0, k * 34.0), sin(k * 3.0 + s * 9.0) + s * 3.0, Vector2.ONE)
			draw_texture_rect(pet, Rect2(-3.0, -9.0, 6.0, 18.0), false, Color(1, 1, 1, clampf(1.0 - k / 1.1, 0.0, 1.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var sobra := _voo() / VEL - _t
		var a := clampf(minf(_t * 6.0, sobra * 5.0), 0.0, 1.0)
		if a <= 0.0:
			return
		var tex: Texture2D = Tex.tex("fenix")
		var quadro := int(_t * 12.0) % 6
		draw_texture_rect_region(tex, Rect2(_onde - Vector2(LADO, LADO) * 0.5, Vector2(LADO, LADO)),
			Rect2(quadro * 256, _linha * 256, 256, 256), Color(1, 1, 1, a))


class Fada:
	extends Node2D
	var dono: Node2D
	var _t := 0.0
	var _dir := "S"
	var _espera := 0.0
	var _onde := Vector2(-37, -75)
	const LADO := 58.0
	# lugar dela em relação aos pés e coluna/espelho da folha, por direção do dono
	const POSTO := {"E": Vector2(-37, -75), "SE": Vector2(-37, -75), "S": Vector2(-37, -75), "SW": Vector2(37, -75),
		"W": Vector2(37, -75), "NW": Vector2(37, -67), "N": Vector2(37, -67), "NE": Vector2(-37, -67)}
	const VISTA := {"E": [2, -1.0], "SE": [1, 1.0], "S": [0, 1.0], "SW": [1, -1.0], "W": [2, 1.0], "NW": [3, -1.0], "N": [4, 1.0], "NE": [3, 1.0]}

	func _process(d: float) -> void:
		_t += d
		var f: String = str(dono.get("facing"))
		if f != _dir and POSTO.has(f):
			_espera += d
			if _espera > 0.25:
				_dir = f
				_espera = 0.0
		else:
			_espera = 0.0
		_onde = _onde.lerp(POSTO[_dir], minf(1.0, d * 8.0))
		visible = not bool(dono.get("dead"))
		queue_redraw()

	func _draw() -> void:
		var tex: Texture2D = Tex.tex("fada")
		var v: Array = VISTA[_dir]
		var linha := 1 if sin(_t * 9.0) >= 0.0 else 0
		var nasce := clampf(_t / 0.6, 0.0, 1.0)
		var c := _onde + Vector2(sin(_t * 1.7) * 2.0, -sin(_t * 2.6) * 3.0)
		draw_set_transform(c, 0.0, Vector2(float(v[1]), 1.0) * nasce)
		draw_texture_rect_region(tex, Rect2(-LADO * 0.5, -LADO * 0.5, LADO, LADO), Rect2(int(v[0]) * 256, linha * 256, 256, 256))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
