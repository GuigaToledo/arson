extends Node2D
## Cantil: mora na mochila, dá 10 goles e enche num poço, numa fonte ou na beira da água. Este nó é filho do jogador só enquanto
## ele enche: vai até a água, agacha, mergulha o cantil, as bolhas sobem e ele levanta com o cantil pingando.
## Andar para outro lado, lutar ou apanhar larga no meio. Sem class_name: quem usa faz preload.

const USOS := 10
const TEX := preload("res://assets/itens/mat/cantil_f.png")
const PERTO := 2.4         # tiles: daqui já dá para mandar encher
const ENCOSTA := 0.62      # tiles entre os pés e a água
const DURA := 2.7
const PRESO := 1.5
const MERGULHO := [0.75, 2.05]      # quando o cantil está dentro d'água

var pl: Node2D
var agua := Vector2.ZERO           # ponto da água (tela)
var _lugar := Vector2.ZERO          # onde ficar (tela)
var _meu = null
var _t := -1.0
var _vida := 0.0
var _parado := 0.0
var _antes := Vector2.ZERO
var _mao: Sprite2D
var _gotas: CPUParticles2D
var _onda: Sprite2D
var _dir := Vector2.ZERO


static func mapa(pl_) -> WorldMap:
	var ilha = pl_.get_parent()
	while ilha != null and not ("map" in ilha):
		ilha = ilha.get_parent()
	return ilha.map if ilha != null else null


static func texto(pl_) -> String:
	return "Cantil: %d de %d goles." % [pl_.cantil, USOS]


## O ponto de água mais perto de `g` (na grade do mapa) até `raio` tiles: {agua, lugar}, ou vazio.
static func agua_perto(pl_, g: Vector2, raio := PERTO) -> Dictionary:
	var melhor := {}
	var dist := raio
	for f in pl_.get_tree().get_nodes_in_group("agua_limpa"):
		var c: Vector2 = Iso.to_grid(f.global_position)
		var meia: float = f.gsize.x * 0.5
		var d := maxf(0.0, c.distance_to(g) - meia)
		if d < dist:
			dist = d
			var para := (g - c).normalized() if g.distance_to(c) > 0.05 else Vector2(0.7, 0.7)
			melhor = {"agua": c + para * meia * 0.55, "lugar": c + para * (meia + 0.42), "poco": true}
	var m: WorldMap = mapa(pl_)
	if m == null:
		return melhor
	var t := Vector2i(g.floor())
	var r := int(ceil(raio))
	for y in range(t.y - r, t.y + r + 1):
		for x in range(t.x - r, t.x + r + 1):
			if m.at(x, y) != "~" or x < 0 or y < 0 or x >= m.w or y >= m.h:
				continue
			var c := g.clamp(Vector2(x, y), Vector2(x + 1, y + 1))      # o ponto do quadrado d'água mais perto
			var d := c.distance_to(g)
			if d >= dist and d > 0.0:
				continue
			# a margem: o quadrado de chão encostado nele
			for v: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
				var chao := Vector2i(x, y) + v
				if not m.walkable_grid(Vector2(chao) + Vector2(0.5, 0.5)):
					continue
				var margem := Vector2(x + 0.5, y + 0.5) + Vector2(v) * 0.5
				if v.x == 0:
					margem.x = clampf(g.x, x + 0.1, x + 0.9)
				else:
					margem.y = clampf(g.y, y + 0.1, y + 0.9)
				dist = d
				melhor = {"agua": margem - Vector2(v) * 0.28, "lugar": margem + Vector2(v) * (ENCOSTA - 0.28), "poco": false}
				break
	return melhor


## Manda encher: devolve "" se já está indo, ou por que não dá.
static func encher(pl_, onde := Vector2.INF) -> String:
	if pl_.cantil >= USOS:
		return "O cantil já está cheio."
	if pl_.dead or de(pl_) != null:
		return "Agora não dá."
	if pl_.foe != null and is_instance_valid(pl_.foe) and not pl_.foe.dead:
		return "Termine a luta primeiro."
	var a := agua_perto(pl_, Iso.to_grid(pl_.global_position) if onde == Vector2.INF else Iso.to_grid(onde))
	if a.is_empty():
		return "Chegue perto de um poço, de uma fonte ou da beira da água para encher o cantil."
	pl_.MontariaDe.descer(pl_)
	var n = load("res://scripts/game/cantil.gd").new()
	n.name = "Cantil"
	n.pl = pl_
	n.agua = Iso.to_screen(a.agua)
	n._lugar = Iso.to_screen(a.lugar)
	pl_.add_child(n)
	return ""


static func de(pl_) -> Node:
	return pl_.get_node_or_null("Cantil")


func _ready() -> void:
	z_index = 3
	_vida = pl.hp
	_antes = pl.global_position
	pl.foe = null
	if pl.global_position.distance_to(_lugar) < 12.0:
		_mergulhar()
	else:
		_meu = _lugar
		pl.target = _lugar


func _mergulhar() -> void:
	_meu = null
	pl.target = null
	_t = 0.0
	_dir = agua - pl.global_position
	pl.facing = Iso.dir_from_vector(_dir)
	pl.play_action("fill", DURA)
	_mao = Sprite2D.new()
	_mao.texture = TEX
	_mao.scale = Vector2.ONE * 0.17
	_mao.modulate.a = 0.0
	add_child(_mao)
	_gotas = CPUParticles2D.new()
	_gotas.texture = LightKit.radial()
	_gotas.emitting = false
	_gotas.amount = 14
	_gotas.lifetime = 0.55
	_gotas.direction = Vector2(0, -1)
	_gotas.spread = 40.0
	_gotas.gravity = Vector2(0, 150)
	_gotas.initial_velocity_min = 14.0
	_gotas.initial_velocity_max = 38.0
	_gotas.scale_amount_min = 0.010
	_gotas.scale_amount_max = 0.022
	_gotas.color = Color(0.75, 0.90, 1.0, 0.85)
	add_child(_gotas)
	_onda = Sprite2D.new()      # a água mexe em volta do gargalo
	_onda.texture = LightKit.radial()
	_onda.modulate = Color(0.70, 0.88, 1.0, 0.0)
	_onda.z_index = -1
	add_child(_onda)


func _physics_process(delta: float) -> void:
	if pl == null or not is_instance_valid(pl) or pl.dead or pl._direcao_entrada() != Vector2.ZERO or pl.hp < _vida - pl.max_hp * 0.02 or pl.foe != null:
		_largar()
		return
	_vida = pl.hp
	if _t < 0.0:
		if pl.target != null and pl.target != _meu:      # escolheu outro destino
			_meu = null
			_largar()
			return
		if pl.global_position.distance_to(_lugar) < 14.0:
			_mergulhar()
			return
		pl.target = _meu
		_parado += delta
		if pl.global_position.distance_to(_antes) > 8.0:
			_antes = pl.global_position
			_parado = 0.0
		elif _parado > PRESO:      # a margem não deixa chegar mais: enche daqui se a água estiver ao alcance
			if pl.global_position.distance_to(agua) < 95.0:
				_mergulhar()
			else:
				pl._msg("Não dá para chegar na água por aqui", UiKit.AVISO)
				_largar()
		return
	if pl.target != null:
		_largar()
		return
	_t += delta
	_desenho()
	if _t >= DURA:
		pl.cantil = USOS
		pl.save()
		pl._msg("Cantil cheio: %d goles" % USOS, Color(0.55, 0.85, 1.0))
		_largar()


## Da cintura até a água, um tempo lá dentro e de volta.
func _desenho() -> void:
	var desce := smoothstep(0.35, MERGULHO[0], _t)
	var sobe := smoothstep(MERGULHO[1], MERGULHO[1] + 0.4, _t)
	var k := desce * (1.0 - sobe)
	var longe: Vector2 = (agua - pl.global_position).limit_length(46.0)
	var mao := longe.normalized() * 15.0 + Vector2(0, -44)
	_mao.position = mao.lerp(longe + Vector2(0, -6), k) + Vector2(0, sin(_t * 9.0) * 1.2 * k)
	_mao.rotation = signf(longe.x if longe.x != 0.0 else 1.0) * 1.25 * k
	_mao.modulate = Color(1, 1, 1, smoothstep(0.1, 0.35, _t) * (1.0 - smoothstep(DURA - 0.3, DURA, _t))).lerp(Color(0.62, 0.80, 0.95, 1.0), 0.45 * k)
	_mao.z_index = -1 if longe.y < -4.0 else 0
	var dentro: bool = _t > MERGULHO[0] and _t < MERGULHO[1]
	_gotas.position = longe + Vector2(0, -4) if dentro else _mao.position + Vector2(0, 6)
	_gotas.emitting = _t > MERGULHO[0] and _t < MERGULHO[1] + 0.45
	_onda.position = longe
	var o := fmod(maxf(0.0, _t - MERGULHO[0]) * 1.6, 1.0)
	_onda.scale = Vector2(0.30, 0.15) * (0.4 + o)
	_onda.modulate.a = 0.30 * (1.0 - o) if dentro else 0.0


func _largar() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(pl):
		if _meu != null and pl.target == _meu:
			pl.target = null
		if pl.anim == "fill":
			pl.play_action("idle", 0.0)
	name = "CantilFim"
	queue_free()
