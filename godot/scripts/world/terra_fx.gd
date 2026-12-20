extends RefCounted
## Magias de Terra no visual aprovado (prompts/previa-terra-isometrico.html). Só desenho: o dano fica
## em quem chama (os tempos dos golpes estão nas constantes abaixo). Usa o quadro do fogo_fx.gd.
## Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const SELO := preload("res://shaders/terra_selo.gdshader")
const PEDRADA := preload("res://shaders/terra_pedrada.gdshader")
const CAIXAO := preload("res://shaders/terra_caixao.gdshader")
const ESCUDO := preload("res://shaders/terra_escudo.gdshader")
const QUEBRA := preload("res://shaders/terra_quebra.gdshader")
const GLADIO := preload("res://shaders/terra_gladio.gdshader")
const PALMAS := preload("res://shaders/terra_palmas.gdshader")
const ROCHAS := preload("res://assets/vf/magia/terra_rochas.png")
const MAOS := preload("res://assets/vf/magia/terra_maos.png")
const SELO_TEX := preload("res://assets/vf/magia/selo_terra.png")

const GOLPES_PEDRADA := [0.47, 0.71, 0.95, 1.19, 1.43]   # quando as pedras batem
const GOLPE_GLADIO := 0.79                                # a espada corta o chão
const GOLPE_PALMAS := 1.07                                # as mãos batem
# pixel (0..1) em que o cabo da espada se apoia no chão, por direção (0=E, 1=SE ... 7=NE)
const PIVOS := [Vector2(0.2909, 0.6338), Vector2(0.4065, 0.5403), Vector2(0.5, 0.5293), Vector2(0.5935, 0.5403),
	Vector2(0.7091, 0.6338), Vector2(0.5935, 0.7273), Vector2(0.5, 0.7384), Vector2(0.4065, 0.7273)]


static func _q(pai: Node, pos: Vector2, sombreador: Shader, area: Rect2, dur: float, params := {}, z := 4) -> Node2D:
	params["rochas"] = ROCHAS
	params["selo_tex"] = SELO_TEX
	return Fx._quadro(pai, pos, sombreador, area, dur, params, z)


## círculo de areia de pé, na frente de quem lança
static func selo(pai: Node, mago: Vector2, alvo: Vector2) -> void:
	var d := (alvo - mago).normalized()
	_q(pai, mago + d * 34.0 + Vector2(0, -52), SELO, Fx._quad(90, 90), 1.0, {"u_mira": Vector2(d.x, -d.y)}, 7)


## Pedrada: pedras saem da terra em volta do alvo e batem uma atrás da outra.
static func pedrada(pai: Node, alvo: Node2D, mago: Vector2) -> void:
	var pos := alvo.global_position
	selo(pai, mago, pos)
	for f in [false, true]:
		var q := _q(pai, pos, PEDRADA, Rect2(-330, -320, 660, 490), 2.9,
			{"camada_frente": f, "vel": 1.6, "ini_t": 0.55, "virada": 3.0}, 4 if f else -3)
		if f:
			q.mover = func(_t: float):
				if is_instance_valid(alvo):
					q.global_position = alvo.global_position


## Caixão de Areia: a areia brota em volta de cada alvo preso, envolve, aperta e explode.
static func caixao(pai: Node, mago: Vector2, centro: Vector2, raio_tiles: float) -> void:
	selo(pai, mago, centro)
	var alvos := []
	for m in pai.get_tree().get_nodes_in_group("monsters"):
		if not m.dead and ((m.global_position - centro) * Vector2(1, 2)).length() < raio_tiles * Fx.TILE_RX * 1.15:
			alvos.append(m)
	var lista := alvos.slice(0, 4)
	if lista.is_empty():
		_caixao_um(pai, centro, null)
	for m in lista:
		_caixao_um(pai, m.global_position, m)


static func _caixao_um(pai: Node, pos: Vector2, alvo: Node2D) -> void:
	var e := 1.0
	if alvo != null:
		e = clampf(float(alvo.info.get("scale", 1.0)), 0.8, 2.0)
	for f in [false, true]:
		var q := _q(pai, pos, CAIXAO, Rect2(-240 * e, -290 * e, 480 * e, 390 * e), 3.6,
			{"camada_frente": f, "u_escala": e, "vel": 1.6, "ini_t": 0.6, "virada": 4.0}, 4 if f else -3)
		if alvo != null:
			q.mover = func(_t: float):
				if is_instance_valid(alvo):
					q.global_position = alvo.global_position


## Escudo de Areia: esfera girando que fica até ser quebrada. vida = escudo que resta (para reagir a golpes).
static func escudo_estado(dono: Node2D, ativo: bool, vida := 0.0) -> void:
	var atual: Array = dono.get_meta("terra_cupula") if dono.has_meta("terra_cupula") else []
	if ativo:
		if not atual.is_empty() and is_instance_valid(atual[0]):
			if vida < float(dono.get_meta("terra_vida", vida)) - 0.5:       # levou um golpe
				var lado := Vector2(1, 0).rotated(randf_range(-0.3, 1.2))
				var foe = dono.get("foe")
				if foe != null and is_instance_valid(foe):
					var v: Vector2 = foe.global_position - dono.global_position
					lado = Vector2(v.x, -v.y).normalized()
				for q in atual:
					(q.material as ShaderMaterial).set_shader_parameter("toque_t", q.t)
					(q.material as ShaderMaterial).set_shader_parameter("toque_dir", lado)
			dono.set_meta("terra_vida", vida)
			return
		var tras := _q(null, Vector2.ZERO, ESCUDO, Rect2(-140, -200, 280, 270), 0.0, {"camada_frente": false, "vel": 2.0, "ini_t": 0.4, "virada": 100000.0}, -1)
		var frente := _q(null, Vector2.ZERO, ESCUDO, Rect2(-140, -200, 280, 270), 0.0, {"camada_frente": true, "vel": 2.0, "ini_t": 0.4, "virada": 100000.0}, 4)
		for q in [tras, frente]:
			dono.add_child(q)
		dono.set_meta("terra_cupula", [tras, frente])
		dono.set_meta("terra_vida", vida)
	elif dono.has_meta("terra_cupula"):
		dono.remove_meta("terra_cupula")
		for q in atual:
			if is_instance_valid(q):
				q.queue_free()
		var pai := dono.get_parent()
		if pai == null:
			return
		for f in [false, true]:
			_q(pai, dono.global_position + Vector2(0, 1.0 if f else -1.0), QUEBRA, Rect2(-260, -220, 520, 330), 2.3, {"camada_frente": f}, 0 if f else -1)


## Gládio de Rocha: uma espada gigante sai da terra e desaba na linha de a até b, cortando o chão.
static func gladio(pai: Node, a: Vector2, b: Vector2) -> void:
	selo(pai, a, b)
	var v := b - a
	var comp := maxf(v.length(), 120.0)
	var dir := v.normalized()
	var indice := posmod(roundi(atan2(dir.y, dir.x) / (PI / 4.0)), 8)
	# a espada tem 8 direções: o corte segue a direção desenhada, para casar com a lâmina
	var reta := Vector2.from_angle(indice * PI / 4.0)
	var fim := reta * comp
	var chao := Vector2(fim.x, fim.y * 2.0).length() / Fx.U          # comprimento no chão, em unidades
	var tam := chao / 6.7 * 11.0
	var folha: Texture2D = load("res://assets/vf/magia/terra_espada%d.png" % indice)
	var alto := tam * Fx.U
	var area := Rect2(Vector2(minf(0.0, fim.x), minf(0.0, fim.y)), fim.abs()).grow(200.0)
	area = area.expand(Vector2(0, -alto * 0.62))
	var params := {"fim_": Vector2(fim.x, -fim.y) / Fx.U, "u_piv": PIVOS[indice], "u_tam": tam, "pecas": folha,
		"grade": Vector2(4, 3), "vel": 2.4, "ini_t": 0.4, "virada": GOLPE_GLADIO}
	var tras := params.duplicate()
	tras["camada_frente"] = false
	_q(pai, a, GLADIO, area, 3.9, tras, -3)
	params["camada_frente"] = true
	# indo para o fundo da tela, a espada fica atrás de quem lançou
	_q(pai, a + Vector2(0, -1.0 if reta.y < -0.1 else 1.0), GLADIO, area, 3.9, params, 0 if reta.y < -0.1 else 4)


## Palmas da Terra: duas mãos de pedra saem do chão e batem na área.
static func palmas(pai: Node, centro: Vector2, raio_tiles: float) -> void:
	var e := clampf(raio_tiles / 2.3, 0.7, 1.8)
	for f in [false, true]:
		_q(pai, centro, PALMAS, Rect2(-420 * e, -520 * e, 840 * e, 700 * e), 4.3,
			{"camada_frente": f, "u_escala": e, "pecas": MAOS, "grade": Vector2(4, 2), "vel": 2.2, "ini_t": 0.7, "virada": GOLPE_PALMAS}, 4 if f else -3)
