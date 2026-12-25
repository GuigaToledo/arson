extends Node2D
## Estado do monstro (queimando, gelado, congelado, encharcado, eletrizado, envenenado, atordoado, preso) desenhado na silhueta
## dele: uma cópia do sprite com estado_corpo.gdshader por cima do corpo e pinturas atrás e na frente (estado_volta.gdshader).
## Também desenha os efeitos ruins do jogador (class Jogador). Sem class_name: use preload.

const CORPO := preload("res://shaders/estado_corpo.gdshader")
const VOLTA := preload("res://shaders/estado_volta.gdshader")
const AREA := {0: Vector2(-0.70, 0.55), 1: Vector2(-0.45, 0.62), 2: Vector2(-1.45, -0.72), 3: Vector2(-1.30, 0.50), 4: Vector2(-1.62, 0.50),
	5: Vector2(-0.45, 0.55), 6: Vector2(-0.85, 0.55), 7: Vector2(-0.55, 0.40)}        # de onde até onde na altura, em corpos
const TOPO_CODIGO := {"slime": 26.0, "quadrupede": 38.0, "morcego": 62.0, "aranha": 28.0, "cobra": 24.0, "fantasma": 78.0}
const MAX_VOLTAS := 26                  # monstros com pinturas em volta ao mesmo tempo (o corpo continua mostrando o estado)
static var _voltas := 0


## Uma pintura atrás e outra na frente do corpo.
class Par:
	extends RefCounted
	var modo := -1
	var nos: Array = []
	var forca := 0.0
	var _posto := -1.0

	func montar(pai: Node, m: int, topo: float, larg: float, frente_de: Node = null) -> void:
		modo = m
		var y: Vector2 = AREA[m] * topo
		var l := larg * topo * 2.9
		var sem := randf_range(1.0, 20.0)
		for f in 2:
			var q := Node2D.new()
			var mt := ShaderMaterial.new()
			mt.shader = VOLTA
			mt.set_shader_parameter("modo", float(m))
			mt.set_shader_parameter("escala", topo)
			mt.set_shader_parameter("larg", larg)
			mt.set_shader_parameter("frente", float(f))
			mt.set_shader_parameter("sem", sem)
			q.material = mt
			q.draw.connect(func(): q.draw_rect(Rect2(-l, y.x, l * 2.0, y.y - y.x), Color.WHITE))
			pai.add_child(q)
			if f == 0:
				pai.move_child(q, 0)
			elif frente_de != null:
				pai.move_child(q, frente_de.get_index() + 1)
			nos.append(q)
		por(0.0)

	func cores(a: Color, b: Color) -> void:
		for q in nos:
			q.material.set_shader_parameter("cor1", Vector3(a.r, a.g, a.b))
			q.material.set_shader_parameter("cor2", Vector3(b.r, b.g, b.b))

	func por(f: float) -> void:
		forca = f
		if absf(f - _posto) < 0.004:
			return
		_posto = f
		for q in nos:
			q.visible = f > 0.01
			q.material.set_shader_parameter("forca", f)

	func soltar() -> void:
		for q in nos:
			if is_instance_valid(q):
				q.queue_free()
		nos.clear()


var m: Node
var _capa: AnimatedSprite2D             # cópia do corpo com o shader
var _molde: AnimatedSprite2D            # o corpo do monstro
var _modo := -1
var _forca := 0.0
var _par: Par
var _tonto: Par
var _topo := 80.0
var _larg := 0.3
var _solto := true


func _ready() -> void:
	tree_exiting.connect(_limpar)


func _limpar() -> void:
	for p in [_par, _tonto]:
		if p != null:
			p.soltar()
			_voltas -= 1
	_par = null
	_tonto = null


## O corpo em sprite do monstro (null nos desenhados por código).
func _corpo() -> AnimatedSprite2D:
	var v = m.get("visual")
	if v == null or not is_instance_valid(v) or not v.layers.has(-1):
		return null
	return v.layers[-1]._sprite


func _medir() -> void:
	var esc := float(m.info.get("scale", 1.0))
	_topo = float(TOPO_CODIGO.get(str(m.info.get("body", "")), 90.0)) * esc
	_larg = 0.30
	var sp := _corpo()
	if sp == null:
		return
	var it = m.visual.layers[-1].item
	if it != null and it.has_meta("topo"):
		var t0 := float(it.get_meta("topo"))
		_topo = t0 * esc
		_larg = clampf((it.get_meta("sombra", Vector2(24, 10)) as Vector2).x / maxf(t0, 1.0) * 0.86, 0.20, 0.72)
	if _molde == sp and is_instance_valid(_capa):
		return
	_molde = sp
	_capa = AnimatedSprite2D.new()
	_capa.sprite_frames = sp.sprite_frames
	_capa.centered = sp.centered
	_capa.offset = sp.offset
	_capa.scale = sp.scale
	var mt := ShaderMaterial.new()
	mt.shader = CORPO
	mt.set_shader_parameter("sem", randf_range(1.0, 20.0))
	mt.set_shader_parameter("alto", maxf(20.0, _topo / esc / maxf(sp.scale.y, 0.01)))
	_capa.material = mt
	sp.add_sibling(_capa)
	sp.frame_changed.connect(_igualar)
	sp.animation_changed.connect(_igualar)


## A cópia mostra sempre o mesmo quadro do corpo, e o shader sabe em que pedaço da folha ele está.
func _igualar() -> void:
	if not is_instance_valid(_capa) or not _capa.visible or not is_instance_valid(_molde):
		return
	if _molde.sprite_frames == null or not _molde.sprite_frames.has_animation(_molde.animation):
		return
	_capa.sprite_frames = _molde.sprite_frames
	_capa.animation = _molde.animation
	_capa.frame = _molde.frame
	_capa.flip_h = _molde.flip_h
	_capa.offset = _molde.offset
	var at := _molde.sprite_frames.get_frame_texture(_molde.animation, _molde.frame) as AtlasTexture
	if at == null or at.atlas == null:
		return
	var mt := _capa.material as ShaderMaterial
	var tam := at.atlas.get_size()
	mt.set_shader_parameter("reg", Vector4(at.region.position.x / tam.x, at.region.position.y / tam.y, at.region.size.x / tam.x, at.region.size.y / tam.y))
	mt.set_shader_parameter("quadro", at.region.size)
	# a folha pode vir recortada: a margem do quadro inteiro entra na conta do pé
	var inteiro := at.get_size()
	mt.set_shader_parameter("pe", inteiro * 0.5 - _molde.offset - at.margin.position)


## Modo do corpo e da volta para o que o monstro tem agora: [corpo, volta].
func _estado() -> Array:
	var el := str(m._st_el)
	if m._stun_t > 0.0 and el == "gelo":
		return [3, 1]
	if m._slow_t > 0.0 and el == "gelo":
		return [2, 1]
	if m._dot_t > 0.0 and el == "fogo":
		return [0, 4]
	if m._dot_t > 0.0 and el == "lava":
		return [1, 4]
	if el == "raio" and (m._dot_t > 0.0 or m._stun_t > 0.0):
		return [5, 5]
	if el == "agua" and m._st_t > 0.0:
		return [4, 0]
	if el == "natureza" and m._dot_t > 0.0:
		return [6, -1]
	if el == "terra" and m._stun_t > 0.0:
		return [7, 7]
	return [-1, -1]


func _process(d: float) -> void:
	var e := _estado()
	if m.dead:
		e = [-1, -1]
	var quer: int = e[0]
	# troca de estado: o antigo some depressa e o novo entra
	if quer != _modo:
		_forca = move_toward(_forca, 0.0, d * 7.0)
		if _forca <= 0.0:
			_trocar(quer, e[1])
	elif quer >= 0:
		_forca = move_toward(_forca, 1.0, d * 3.2)
	if is_instance_valid(_capa):
		var ve := _forca > 0.01 and _modo >= 0
		if _capa.visible != ve:
			_capa.visible = ve
			_igualar()
		if ve:
			(_capa.material as ShaderMaterial).set_shader_parameter("forca", _forca)
			_capa.modulate.a = _molde.modulate.a if is_instance_valid(_molde) else 1.0
	if _par != null:
		_par.por(_forca)
	_tontear(d)
	_enraizar()
	if quer < 0 and _forca <= 0.0 and _tonto == null and m._root_t <= 0.0:
		set_process(false)      # volta quando o monstro recebe outro efeito


func _trocar(novo: int, volta: int) -> void:
	_modo = novo
	if _par != null:
		_par.soltar()
		_par = null
		_voltas -= 1
	if novo < 0:
		return
	_medir()
	if is_instance_valid(_capa):
		(_capa.material as ShaderMaterial).set_shader_parameter("modo", float(novo))
	if volta >= 0 and _voltas < MAX_VOLTAS and Settings.level_now >= 1:
		_voltas += 1
		_par = Par.new()
		_par.montar(m, volta, _topo, _larg, m.visual)


## Cometas em volta da cabeça enquanto está atordoado (menos no gelo, que já é um bloco).
func _tontear(d: float) -> void:
	var sim: bool = m._stun_t > 0.0 and str(m._st_el) != "gelo" and not m.dead
	if sim and _tonto == null and _voltas < MAX_VOLTAS:
		_medir()
		_voltas += 1
		_tonto = Par.new()
		_tonto.montar(m, 2, _topo, clampf(_larg, 0.2, 0.42), m.visual)
		match str(m._st_el):
			"raio":
				_tonto.cores(Color(0.48, 0.34, 1.0), Color(0.92, 0.92, 1.0))
			"agua":
				_tonto.cores(Color(0.10, 0.50, 1.0), Color(0.80, 0.97, 1.0))
	if _tonto != null:
		_tonto.por(move_toward(_tonto.forca, 1.0 if sim else 0.0, d * 5.0))
		if not sim and _tonto.forca <= 0.0:
			_tonto.soltar()
			_tonto = null
			_voltas -= 1


## Raízes da Natureza em quem está preso, se a magia que prendeu ainda não as desenhou.
func _enraizar() -> void:
	if m._root_t <= 0.2 or m.preso_por_maos or m.dead or DisplayServer.get_name() == "headless":
		return
	if Time.get_ticks_msec() < int(m.get_meta("raizes_ate", 0)):
		return
	load("res://scripts/world/natureza_fx.gd")._prender(m.get_parent(), m.global_position, m, float(m._root_t) + 0.5, randf_range(1.0, 30.0))


## Efeitos ruins no jogador: veneno, lento, preso e atordoado, cada um com o seu par de pinturas.
class Jogador:
	extends Node2D
	const MODOS := {"veneno": 3, "lento": 1, "preso": 6, "atordoado": 2}
	const TOPO := 88.0
	var pl: Node
	var _pares := {}

	func _process(d: float) -> void:
		for tipo: String in MODOS:
			var sim: bool = pl.debuffs.has(tipo) and not pl.dead
			var p: Par = _pares.get(tipo)
			if p == null:
				if not sim:
					continue
				p = Par.new()
				p.montar(pl, int(MODOS[tipo]), TOPO, 0.27, pl.visual)
				_pares[tipo] = p
			p.por(move_toward(p.forca, 1.0 if sim else 0.0, d * 4.0))
			if not sim and p.forca <= 0.0:
				p.soltar()
				_pares.erase(tipo)
