extends Node
## Montaria do Druida: a coruja-das-neves gigante. Ocupa o lugar da nuvem de world/nuvem_voadora.gd (mesmo nome de nó e mesmas
## chamadas), como o dragão de world/dragao_voador.gd. Ela desce do alto numa curva, a pessoa salta na sela e as duas sobem juntas.
## Duas folhas: a de trás inteira e a da frente com o que passa por cima de quem monta (cabeça, peito e a asa do lado de cá).
## Folhas: ferramentas/sprites3d/druida_coruja.py (linha = direção, coluna = batida da asa). Sem class_name: use preload.

const Fx := preload("res://scripts/world/coruja_fx.gd")
const TRAS := "res://assets/vf/magia/druida_coruja.webp"
const FRENTE := "res://assets/vf/magia/druida_corujaf.webp"
const SELA := Vector2(168, 121)    # no quadro de 336 x 280
const K := 0.95
const ASSENTO := 6.0               # a sela fica isto abaixo da origem de quem está sentado (px)
const ASSENTO_MONTADO := -12.0     # o mesmo na pose de montar, com uma perna de cada lado
const ALTO := -88.0                # as garras ficam acima do chão
const CHEGA := 0.62                # quanto ela leva para descer até a pessoa
const SALTO := 0.40                # a pessoa sai do chão
const SENTA := 0.56

var dono: Actor
var ergue := false                 # jogador da rede: aqui não há prim_ctl para erguer o corpo
var SUBIDA := 0.0                  # prim_ctl leva o corpo até aqui; vira ALTO na hora do salto
var balanco := 0.0                 # o corpo sobe e desce ao contrário das asas (px); prim_ctl soma na altura
var _t := 0.0
var _y := 0.0                      # altura do corpo sem o balanço, quando é esta montaria que ergue
var _fase := 0.0
var _batidas := 0
var _dir := 0.0                    # em oitavos de volta, sentido horário a partir da direita
var _lado := 1.0                   # de que lado do céu ela vem
var _tras: Sprite2D
var _frente: Sprite2D
var _sombra: Sprite2D
var _cena: Node2D
var _antes := Vector2.ZERO
var _vel := Vector2.ZERO
var _incl := 0.0
var _virou := 0.0


func _ready() -> void:
	_antes = dono.global_position
	_dir = float(Iso.DIRS.find(dono.facing)) if Iso.DIRS.has(dono.facing) else 2.0
	_lado = -1.0 if Iso.dir_vector(dono.facing).x > 0.0 else 1.0      # chega pelas costas dele
	_tras = _folha(TRAS)
	_tras.show_behind_parent = true
	dono.visual.add_child(_tras)
	_frente = _folha(FRENTE)
	dono.visual.add_child(_frente)
	_sombra = _folha(TRAS)             # a silhueta no chão
	_sombra.modulate = Color(0, 0, 0, 0.0)
	_sombra.offset = -Vector2(168, 150)
	_sombra.z_index = -1
	dono.get_parent().add_child(_sombra)
	_cena = Fx.voo(dono.get_parent(), dono)
	_cena.chegada(_lado)
	_sem_sombra(true)


static func _folha(caminho: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(caminho)
	s.material = Fx.material_corpo()
	s.hframes = 8
	s.vframes = 8
	s.centered = false
	s.offset = -SELA
	s.scale = Vector2.ONE * K
	s.modulate.a = 0.0
	return s


func _sem_sombra(liga: bool) -> void:
	dono.body_colors["sem_sombra"] = liga
	if dono.visual.layers.has(-1):
		dono.visual.layers[-1].body_colors["sem_sombra"] = liga
		dono.visual.layers[-1].queue_redraw()


func _process(d: float) -> void:
	if d <= 0.0 or not is_instance_valid(dono) or not is_instance_valid(_sombra):
		return
	_t += d
	var vis := dono.visual
	var andou := dono.global_position - _antes
	_antes = dono.global_position
	if andou.length() > 160.0:
		andou = Vector2.ZERO
	var vel_antes := _vel
	_vel = _vel.lerp(andou / d, 1.0 - exp(-d * 12.0))
	SUBIDA = ALTO if _t >= SALTO else 0.0
	var montado := _t >= SENTA
	var rapido := _vel.length() > 40.0
	# direção: segue o caminho; parada, segue para onde ele olha
	var quer := _dir
	if _vel.length() > 25.0 and dono.anim != "cast":
		quer = _vel.angle() / TAU * 8.0
	elif Iso.DIRS.has(dono.facing):
		quer = float(Iso.DIRS.find(dono.facing))
	var falta := fposmod(quer - _dir + 4.0, 8.0) - 4.0
	_dir = fposmod(_dir + falta * (1.0 - exp(-d * 11.0)), 8.0)
	_virou = maxf(0.0, _virou - d)
	if absf(falta) > 1.2 and _virou <= 0.0 and montado:      # curva fechada: a asa solta penas
		_virou = 0.8
		_cena.soltar(3, -vis.position.y, 46.0)
	var lado := roundi(_dir) % 8
	vis.montado = true
	vis.sentado = lado * 2.0 if montado else -1.0
	var ac := (_vel.x - vel_antes.x) / d / 234.0
	_incl = lerpf(_incl, clampf(ac * 0.07, -0.16, 0.16), 1.0 - exp(-d * 5.0))
	vis.rotation = -_incl if montado else 0.0
	# batida larga e macia: desce com força, sobe devagar; no embalo, de tempos em tempos ela plana de asas abertas
	var q := _fase - 8.0 * floorf(_fase / 8.0)
	var ritmo := 9.0 if rapido else 7.2
	if _t < 1.3:
		ritmo = 13.0
	elif rapido and _batidas % 4 == 3 and q > 1.6 and q < 3.0:
		ritmo = 1.6
	ritmo *= 1.22 if q < 4.0 else 0.86
	var antes_f := _fase
	_fase += d * ritmo
	balanco = 4.0 * cos((q - 0.6) * TAU / 8.0) * clampf((_t - SENTA) / 0.5, 0.0, 1.0)
	if ergue:
		_y = lerpf(_y, SUBIDA, minf(1.0, d * 8.0))
		vis.position.y = _y + balanco
	# descida: curva larga de cima para baixo, até a pessoa saltar para a sela
	var k := pow(1.0 - clampf(_t / CHEGA, 0.0, 1.0), 1.7)
	var na := clampf(_t / 0.22, 0.0, 1.0)
	var no_ar := Vector2(_lado * 250.0 * sin(k * PI * 0.62), ALTO - 400.0 * k)       # onde a sela está, a partir dos pés dele
	var solta := 1.0 - clampf((_t - SALTO) / 0.30, 0.0, 1.0)                         # 1 = ela voa sozinha, 0 = presa ao corpo
	var onde := Vector2(no_ar.x, no_ar.y - vis.position.y) * solta
	var quadro := lado * 8 + int(_fase) % 8
	for s: Sprite2D in [_tras, _frente]:
		s.frame = quadro
		s.position = Vector2(0, ASSENTO_MONTADO if vis.cavalga() else ASSENTO) + onde
		s.scale = Vector2.ONE * K
		s.modulate = Color(lerpf(0.45, 1.0, 1.0 - k), lerpf(0.52, 1.0, 1.0 - k), lerpf(0.72, 1.0, 1.0 - k), na)      # sai do escuro
	if _frente.get_index() != vis.get_child_count() - 1:
		vis.move_child(_frente, -1)
	_sombra.frame = quadro
	_sombra.position = dono.global_position + Vector2(no_ar.x * solta, 0)
	_sombra.scale = Vector2(K, K * 0.55) * (1.0 - 0.45 * k)
	_sombra.visible = vis.visible and dono.visible and not dono.no_alto
	_sombra.modulate.a = 0.42 * na * (1.0 - k)
	if is_instance_valid(_cena):
		_cena.visible = vis.visible and dono.visible
		if int(antes_f / 8.0) != int(_fase / 8.0):
			_batidas += 1
			if montado and vis.visible:
				_cena.bateu(-vis.position.y, not dono.no_alto and -vis.position.y < 140.0)


## Ela sobe batendo forte e some no escuro, deixando penas no ar, e devolve o corpo ao chão.
func dispensar() -> void:
	if is_queued_for_deletion():
		return
	if dono.get_parent() != null and dono.is_inside_tree():
		Fx.partida(dono.get_parent(), dono, _tras, -dono.visual.position.y, _lado)
	if ergue:
		dono.visual.create_tween().tween_property(dono.visual, "position:y", 0.0, 0.25)
	name = "NuvemIndo"
	queue_free()


func _exit_tree() -> void:
	for n in [_tras, _frente, _sombra]:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(_cena):
		_cena.acabar()
	if is_instance_valid(dono) and is_instance_valid(dono.visual):
		dono.visual.sentado = -1.0
		dono.visual.montado = false
		dono.visual.rotation = 0.0
		_sem_sombra(false)
	queue_free()
