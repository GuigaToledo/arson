extends Node2D
## A ação de minerar do jogador: andar até a rocha tocada, bater com a picareta (desenhada por
## código, sobre a pose de ataque) e receber minério e XP. Filho do jogador. Sem class_name.

const Profissoes := preload("res://scripts/game/profissoes.gd")
const FERRAMENTA := "picareta"
const PRECO := 100
const ALCANCE := 1.9  # tiles
const GOLPE := 0.9    # segundos entre batidas

var pl: Node2D
var rocha: Node2D           # a que está sendo minerada ou para onde vai
var trabalhando := false
var _falta := 0.0
var _golpe := 0.0
var _onde := Vector2.ZERO
var _vida := 0.0
var _faisca := 1.0


## Tocou numa rocha: vai até ela ou começa já.
func tocar(r: Node2D) -> void:
	parar()
	rocha = r
	if Rules.gdist(pl.global_position, r.global_position) <= ALCANCE:
		_comecar()
	else:
		pl.target = r.global_position + (pl.global_position - r.global_position).limit_length(46.0)
		pl.marker.show_at(pl.target)


func parar() -> void:
	trabalhando = false
	rocha = null
	queue_redraw()


func _comecar() -> void:
	var m: Dictionary = rocha.metal
	var recusa := ""
	if not pl.ferramentas.has(FERRAMENTA):
		recusa = "Você precisa de uma picareta (Borin vende na ferraria)"
	elif pl.nivel_de("mineracao") < int(m.nivel):
		recusa = "%s: mineração nível %d (você tem %d)" % [m.nome, int(m.nivel), pl.nivel_de("mineracao")]
	elif not rocha.cheia():
		recusa = "Essa rocha está esgotada"
	if recusa != "":
		pl._msg(recusa, Color(1.0, 0.6, 0.45))
		parar()
		return
	pl.target = null
	pl.foe = null
	trabalhando = true
	_falta = float(m.tempo)
	_golpe = 0.0
	_onde = pl.global_position
	_vida = pl.hp
	pl.facing = Iso.dir_from_vector(rocha.global_position - pl.global_position)


func _physics_process(delta: float) -> void:
	if rocha == null:
		return
	if not is_instance_valid(rocha) or pl.dead:
		parar()
		return
	if not trabalhando:
		# a caminho: começa ao chegar; outro toque no chão cancela
		if Rules.gdist(pl.global_position, rocha.global_position) <= ALCANCE:
			_comecar()
		elif pl.target == null or pl.target.distance_to(rocha.global_position) > 60.0:
			rocha = null
		return
	# andar, levar dano ou escolher outro alvo interrompe
	if pl.global_position.distance_to(_onde) > 24.0 or pl.target != null or pl.hp < _vida - pl.max_hp * 0.02 or not rocha.cheia():
		parar()
		return
	_vida = pl.hp
	_faisca += delta
	_golpe -= delta
	if _golpe <= 0.0:
		_golpe = GOLPE
		_faisca = -0.35  # a batida acontece no fim do movimento
		pl.facing = Iso.dir_from_vector(rocha.global_position - pl.global_position)
		pl.play_action("attack", 0.5)
	_falta -= delta
	if _falta <= 0.0:
		_colher()
	queue_redraw()


func _colher() -> void:
	var m: Dictionary = rocha.metal
	if not pl.add_loot("min_" + str(m.id)):
		parar()
		return
	pl.ganhar_profissao("mineracao", "Mineração", int(m.xp))
	rocha.tirar()
	pl.save()
	if not rocha.cheia():
		parar()
		return
	_falta = float(m.tempo)


func _draw() -> void:
	if not trabalhando or rocha == null:
		return
	var lado := 1.0 if rocha.global_position.x >= pl.global_position.x else -1.0
	var mao := Vector2(13.0 * lado, -52)
	# levanta devagar e desce de uma vez
	var f := fmod(GOLPE - _golpe, GOLPE) / GOLPE
	var ang := lerpf(-0.3, -2.3, f / 0.6) if f < 0.6 else lerpf(-2.3, 0.55, minf(1.0, (f - 0.6) / 0.16))
	var dir := Vector2(cos(ang) * lado, sin(ang))
	var ponta := mao + dir * 30.0
	draw_line(mao - dir * 5.0, ponta, Color(0.16, 0.09, 0.04), 5.0)
	draw_line(mao - dir * 5.0, ponta, Color(0.55, 0.37, 0.18), 3.0)
	# cabeça em 2,5D: duas faces
	var n := dir.orthogonal()
	var a := ponta + n * 15.0 - dir * 4.0
	var b := ponta - n * 15.0 - dir * 4.0
	draw_colored_polygon(PackedVector2Array([a, ponta + dir * 4.0, ponta - dir * 2.0]), Color(0.72, 0.75, 0.82))
	draw_colored_polygon(PackedVector2Array([ponta + dir * 4.0, b, ponta - dir * 2.0]), Color(0.45, 0.47, 0.55))
	draw_polyline(PackedVector2Array([a, ponta + dir * 4.0, b]), Color(0.1, 0.1, 0.12), 1.2)
	draw_circle(mao, 3.2, Color(0.75, 0.55, 0.4))
	if _faisca >= 0.0 and _faisca < 0.22:
		var alvo: Vector2 = rocha.global_position - pl.global_position + Vector2(-8.0 * lado, -22)
		var cor := Color.html(str(rocha.metal.cor))
		for i in 7:
			var v := Vector2.from_angle(-PI * 0.5 + (i - 3) * 0.45) * (10.0 + _faisca * 90.0)
			draw_line(alvo + v * 0.5, alvo + v, Color(cor.lightened(0.4), 1.0 - _faisca * 4.0), 1.8)
