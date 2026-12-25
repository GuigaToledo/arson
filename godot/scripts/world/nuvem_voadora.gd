extends Node
## Nuvem dourada da magia Voar: filha de quem voa (jogador ou jogador da rede). Ela chega voando, a pessoa
## senta de pernas cruzadas, e as duas viram um corpo só: mesma direção (16), mesma inclinação e mesmo centro.
## A pose "sit" sai de ferramentas/sprites3d/sentado.py. Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const VentoFx := preload("res://scripts/world/primordial_vento_fx.gd")
const NUVEM := preload("res://shaders/primvento_nuvem.gdshader")
const RASTRO := preload("res://shaders/primvento_rastro.gdshader")
const SOMBRA := preload("res://shaders/primvento_sombra.gdshader")
const GOMOS := preload("res://shaders/primvento_gomos.gdshader")
const UC := VentoFx.UC
const CENTRO := 11.6         # centro da nuvem abaixo da origem do desenho de quem está sentado (px)
const CHEGA := 0.42          # a nuvem leva isto para chegar
const SENTA := 0.34
const PASSO := 0.0475        # a cauda tem 21 pontos do caminho, um a cada tanto
const SUBIDA := -44.0

var dono: Actor
## Jogador da rede: aqui não há prim_ctl para erguer o corpo, quem ergue é a nuvem.
var ergue := false
var _t := 0.0
var _nuvem: Node2D
var _cauda: Node2D
var _sombra: Node2D
var _dir := 0.0               # direção em 16 avos de volta, no sentido horário a partir da direita
var _antes := Vector2.ZERO
var _vel := Vector2.ZERO
var _incl := 0.0
var _hist: Array = []         # [tempo, lugar] do mais novo ao mais velho
var _senta_t := -1.0
var _lado := 1.0


static func de(quem: Actor) -> Node:
	return quem.get_node_or_null("NuvemVoadora")


## Montaria de quem não voa na nuvem: "dragao" (Necromancer), "coruja" (Druida) ou "".
static func montaria(quem: Actor) -> String:
	var voc := str(quem.get("vocacao"))
	if voc == "necromancer" or quem.get("montaria") == true:
		return "dragao"
	return "coruja" if voc == "druida" or quem.get("coruja") == true else ""


## O que os outros jogadores recebem como animação de quem voa ("" = não está voando).
static func na_rede(quem: Actor) -> String:
	return "" if de(quem) == null else ("monta" if montaria(quem) == "dragao" else "sit")


## A coruja viaja num campo à parte ("mt"): quem tem uma versão antiga não o conhece e continua vendo a nuvem.
static func montaria_na_rede(quem: Actor) -> String:
	return "coruja" if de(quem) != null and montaria(quem) == "coruja" else ""


static func chamar(quem: Actor, erguer := false) -> void:
	if de(quem) != null:
		return
	var n: Node = load("res://scripts/world/%s.gd" % {"dragao": "dragao_voador", "coruja": "coruja_voadora"}.get(montaria(quem), "nuvem_voadora")).new()
	n.name = "NuvemVoadora"
	n.dono = quem
	n.ergue = erguer
	quem.add_child(n)


func _ready() -> void:
	_antes = dono.global_position
	_dir = Iso.DIRS.find(dono.facing) * 2.0 if Iso.DIRS.has(dono.facing) else 4.0
	_lado = -1.0 if Iso.dir_vector(dono.facing).x > 0.0 else 1.0       # chega pelas costas dele
	# filha do desenho do corpo e atrás das camadas: gira, sobe e some junto com ele
	_nuvem = Fx._quadro(null, Vector2(0, CENTRO), NUVEM, VentoFx._area(-0.27, -0.21, 0.54, 0.42, UC), 0.0, {"u": UC, "folha_": VentoFx._tex("nuvem")}, 0)
	_nuvem.show_behind_parent = true
	dono.visual.add_child(_nuvem)
	_sombra = Fx._quadro(dono.get_parent(), dono.global_position, SOMBRA, Fx._quad(0.36 * UC, 0.19 * UC), 0.0, {"u": UC, "u_f": 0.0}, -1)
	_cauda = Fx._quadro(dono.get_parent(), dono.global_position, RASTRO, Rect2(0, 0, 1, 1), 0.0, {"u_f": 0.0}, 0)
	_corpo_sem_sombra(true)


func _corpo_sem_sombra(liga: bool) -> void:
	dono.body_colors["sem_sombra"] = liga
	if dono.visual.layers.has(-1):
		dono.visual.layers[-1].body_colors["sem_sombra"] = liga
		dono.visual.layers[-1].queue_redraw()


## De onde a nuvem vem, enquanto não chegou (0 = já está embaixo dele).
func _falta() -> Vector2:
	var k := pow(1.0 - clampf(_t / CHEGA, 0.0, 1.0), 2.0)
	return Vector2(330.0 * _lado * k, -150.0 * k * k)


func _process(d: float) -> void:
	if d <= 0.0 or not is_instance_valid(dono) or not is_instance_valid(_cauda):
		return
	_t += d
	var vis := dono.visual
	var andou := dono.global_position - _antes
	_antes = dono.global_position
	if andou.length() > 160.0:      # teleporte: a cauda não risca o mapa
		_hist.clear()
		andou = Vector2.ZERO
	var vel_antes := _vel
	_vel = _vel.lerp(andou / d, 1.0 - exp(-d * 12.0))
	if ergue:
		vis.position.y = lerpf(vis.position.y, SUBIDA, minf(1.0, d * 8.0))
	# a direção segue o caminho; parada, segue para onde ele olha (e para onde lança a magia)
	var quer := _dir
	if _vel.length() > 25.0 and dono.anim != "cast":
		quer = _vel.angle() / TAU * 16.0
	elif Iso.DIRS.has(dono.facing):
		quer = Iso.DIRS.find(dono.facing) * 2.0
	var falta := fposmod(quer - _dir + 8.0, 16.0) - 8.0
	_dir = fposmod(_dir + falta * (1.0 - exp(-d * 11.0)), 16.0)
	var senta := _t >= SENTA
	if senta and _senta_t < 0.0:
		_senta_t = 0.0
	if _senta_t >= 0.0:
		_senta_t += d
	vis.sentado = _dir if senta else -1.0
	# inclina com a aceleração, como quem equilibra o corpo; balança de leve parada no ar
	var ac := (_vel.x - vel_antes.x) / d / Fx.U
	_incl = lerpf(_incl, clampf(ac * 0.075, -0.20, 0.20), 1.0 - exp(-d * 7.0))
	vis.rotation = -_incl if senta else 0.0
	var amassa := 0.0
	if _senta_t >= 0.0:
		amassa = sin(PI * clampf(_senta_t / 0.32, 0.0, 1.0)) - 0.45 * sin(PI * clampf((_senta_t - 0.28) / 0.28, 0.0, 1.0))
	var fora := _falta()
	_nuvem.position = Vector2(0, CENTRO) + fora
	VentoFx._p(_nuvem, "u_dir", float(int(roundf(_dir)) % 16) if senta else (8.0 if _lado > 0.0 else 0.0))
	VentoFx._p(_nuvem, "u_senta", 1.0 if senta else 0.0)
	VentoFx._p(_nuvem, "u_amassa", amassa)
	# cauda
	var centro := dono.global_position + Vector2(0, vis.position.y) + _nuvem.position
	_hist.push_front([_t, centro])
	while _hist.size() > 2 and _t - float(_hist[_hist.size() - 2][0]) > PASSO * 21.0:
		_hist.pop_back()
	_rastrear(centro)
	var rapidez := (_vel * Vector2(1.0, 1.6)).length() / Fx.U
	VentoFx._p(_cauda, "u_f", smoothstep(0.10, 0.45, rapidez) if fora.length() < 4.0 else 1.0)
	_cauda.z_index = dono.z_index
	_cauda.visible = vis.visible
	# sombra no chão
	_sombra.position = dono.global_position
	_sombra.visible = vis.visible
	VentoFx._p(_sombra, "u_z", -vis.position.y / UC)
	VentoFx._p(_sombra, "u_f", clampf(_t / CHEGA, 0.0, 1.0) * (0.0 if dono.no_alto else 1.0))


func _rastrear(centro: Vector2) -> void:
	var base := dono.global_position + Vector2(0, -1)
	var pts := PackedVector2Array()
	var caixa := Rect2(centro - base, Vector2.ZERO)
	var j := 0
	for i in 21:
		var quando := _t - i * PASSO
		while j < _hist.size() - 2 and float(_hist[j + 1][0]) > quando:
			j += 1
		var p: Vector2 = _hist[j][1]
		if j + 1 < _hist.size():
			var a := float(_hist[j][0])
			var b := float(_hist[j + 1][0])
			p = p.lerp(_hist[j + 1][1], clampf((a - quando) / maxf(a - b, 0.0001), 0.0, 1.0))
		p -= base
		caixa = caixa.expand(p)
		pts.append(Vector2(p.x, -p.y) / Fx.U)
	_cauda.position = base
	_cauda.area = caixa.grow(34.0)
	_cauda.queue_redraw()
	VentoFx._p(_cauda, "pts", pts)


## Desfaz a nuvem em gominhos e devolve o corpo ao chão.
func dispensar() -> void:
	if is_queued_for_deletion():
		return
	var pai := dono.get_parent()
	if pai != null and dono.is_inside_tree():
		Fx._quadro(pai, dono.global_position + Vector2(0, dono.visual.position.y + CENTRO), GOMOS, VentoFx._area(-0.36, -0.36, 0.72, 0.50, UC), 1.45, {"u": UC}, maxi(1, dono.z_index))
	if ergue:
		dono.visual.create_tween().tween_property(dono.visual, "position:y", 0.0, 0.25)
	name = "NuvemIndo"
	queue_free()


func _exit_tree() -> void:
	for n in [_nuvem, _cauda, _sombra]:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(dono) and is_instance_valid(dono.visual):
		dono.visual.sentado = -1.0
		dono.visual.rotation = 0.0
		_corpo_sem_sombra(false)
	queue_free()      # trocou de mapa: o prim_ctl chama outra nuvem no lugar novo
