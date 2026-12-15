extends Node2D
## Coleta (minerar rochas e cortar árvores raras): cada uma é um trabalho de 30 segundos, com a
## ferramenta desenhada sobre a pose de ataque, que rende de 1 a 10 unidades (das rochas, às vezes
## uma gema). Com "sem parar" ligado, o personagem procura a próxima, desvia de água e paredes e
## continua sozinho. Filho do jogador.

const Profissoes := preload("res://scripts/game/profissoes.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const FERRAMENTA := "picareta"
const PRECO := 100
const ALCANCE := 1.9   # tiles
const GOLPE := 0.9     # segundos entre batidas
const MAX_MINERIOS := 10
const CHANCE_GEMA := 0.12
const BUSCA := 70      # tiles em volta onde procurar a próxima rocha
## Segundos de trabalho numa rocha (os testes encurtam).
static var ciclo := 30.0

var pl: Node2D
var rocha: Node2D            # a que está sendo minerada ou para onde vai
var trabalhando := false
var auto := false
var _prof := "mineracao"    # o que está coletando: o automático só procura o mesmo
var _falta := 0.0
var _golpe := 0.0
var _onde := Vector2.ZERO
var _vida := 0.0
var _faisca := 1.0
var _caminho: PackedVector2Array = PackedVector2Array()  # pontos (tiles) até a rocha
var _espera := 0.0           # pausa antes de procurar de novo
var _parado := 0.0
var _ultimo := Vector2.ZERO
var _ignorar := {}           # rochas sem caminho: id -> volta a tentar em (ms)
var _botao: Button
var _camada: CanvasLayer


func _ready() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 20
	add_child(_camada)
	_botao = UiKit.button("", alternar_auto, 15, true)
	_botao.custom_minimum_size = Vector2(280, 44)
	_botao.visible = false
	_camada.add_child(_botao)


## Tocou numa rocha: vai até ela ou começa já.
func tocar(r: Node2D) -> void:
	_soltar()
	rocha = r
	_prof = str(r.metal.get("prof", "mineracao"))
	if Rules.gdist(pl.global_position, r.global_position) <= ALCANCE:
		_comecar()
	else:
		pl.target = r.global_position + (pl.global_position - r.global_position).limit_length(46.0)
		pl.marker.show_at(pl.target)


## O jogador fez outra coisa: larga a picareta e desliga o automático.
func parar() -> void:
	auto = false
	_soltar()


func _soltar() -> void:
	trabalhando = false
	rocha = null
	_caminho = PackedVector2Array()
	queue_redraw()


func alternar_auto() -> void:
	auto = not auto
	_espera = 0.0
	if not auto and not trabalhando:
		_soltar()
		pl.target = null
	pl._msg("Coleta automática %s" % ("ligada" if auto else "desligada"), Color(0.8, 0.95, 0.8))


## Por que não dá para minerar esta rocha ("" = dá).
func _recusa(r: Node2D) -> String:
	var m: Dictionary = r.metal
	var ferramenta := str(m.get("ferramenta", FERRAMENTA))
	var prof := str(m.get("prof", "mineracao"))
	if not pl.ferramentas.has(ferramenta):
		return "Você precisa de %s (Borin vende na ferraria)" % ("um machado" if ferramenta == "machado" else "uma picareta")
	if pl.nivel_de(prof) < int(m.nivel):
		return "%s: %s nível %d (você tem %d)" % [m.nome, str(m.get("prof_nome", "Mineração")).to_lower(), int(m.nivel), pl.nivel_de(prof)]
	if not r.cheia():
		return "Essa está esgotada"
	return ""


func _comecar() -> void:
	var recusa := _recusa(rocha)
	if recusa != "":
		pl._msg(recusa, Color(1.0, 0.6, 0.45))
		parar()
		return
	pl.target = null
	pl.foe = null
	_caminho = PackedVector2Array()
	trabalhando = true
	_falta = ciclo
	_golpe = 0.0
	_onde = pl.global_position
	_vida = pl.hp
	pl.facing = Iso.dir_from_vector(rocha.global_position - pl.global_position)


func _physics_process(delta: float) -> void:
	_atualizar_botao()
	if pl.dead:
		if auto or rocha != null:
			parar()
		return
	if auto and pl._direcao_entrada() != Vector2.ZERO:
		parar()
		return
	if trabalhando:
		_trabalhar(delta)
	elif auto:
		_automatico(delta)
	elif rocha != null:
		# a caminho (toque): começa ao chegar; outro toque no chão cancela
		if not is_instance_valid(rocha):
			_soltar()
		elif Rules.gdist(pl.global_position, rocha.global_position) <= ALCANCE:
			_comecar()
		elif pl.target == null or pl.target.distance_to(rocha.global_position) > 60.0:
			rocha = null


func _trabalhar(delta: float) -> void:
	if not is_instance_valid(rocha) or not rocha.cheia():
		_soltar()
		return
	# andar, levar dano ou escolher outro alvo interrompe (no automático ele volta depois)
	var ferido: bool = pl.hp < _vida - pl.max_hp * 0.02
	if pl.global_position.distance_to(_onde) > 24.0 or pl.target != null or ferido:
		_soltar()
		if ferido:
			_espera = 4.0
			pl._msg("Trabalho interrompido: você está sendo atacado", Color(1.0, 0.6, 0.45))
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
	var quantos := randi_range(1, MAX_MINERIOS)
	var item := str(m.get("item", "min_")) + str(m.id)
	while quantos > 0 and not pl.add_loot(item, quantos):
		quantos -= 1  # mochila quase cheia: leva o que couber
	if quantos == 0:
		parar()
		return
	if randf() < float(m.get("gema", CHANCE_GEMA)):
		pl.add_loot("gema_" + Joalheria.gema_para(int(m.nivel)))
	pl.ganhar_profissao(str(m.get("prof", "mineracao")), str(m.get("prof_nome", "Mineração")), int(m.xp) * quantos)
	rocha.esgotar()
	pl.save()
	_soltar()


## Procura a próxima rocha, anda até ela desviando dos obstáculos e começa.
func _automatico(delta: float) -> void:
	# em combate: deixa lutar e volta quando acabar
	if pl.hp < _vida - pl.max_hp * 0.02:
		_espera = 4.0
	_vida = pl.hp
	if pl.foe != null and is_instance_valid(pl.foe) and not pl.foe.dead and Rules.gdist(pl.global_position, pl.foe.global_position) < 6.0:
		_espera = 2.0
	if _espera > 0.0:
		_espera -= delta
		return
	if rocha == null or not is_instance_valid(rocha) or not rocha.cheia():
		if not _proxima():
			_espera = 5.0
			pl._msg("Esperando voltar alguma por perto...", Color(0.75, 0.8, 0.9))
		return
	if Rules.gdist(pl.global_position, rocha.global_position) <= ALCANCE:
		_comecar()
		return
	# segue o caminho ponto a ponto
	var g := Iso.to_grid(pl.global_position)
	while _caminho.size() > 1 and g.distance_to(_caminho[0]) < 0.8:
		_caminho.remove_at(0)
	if _caminho.is_empty():
		rocha = null
		return
	pl.target = Iso.to_screen(_caminho[0])
	# preso num tronco ou pedra: desiste desta por um tempo
	_parado += delta
	if _parado >= 2.0:
		if pl.global_position.distance_to(_ultimo) < 24.0:
			_ignorar[rocha.get_instance_id()] = Time.get_ticks_msec() + 60000
			rocha = null
			pl.target = null
		_parado = 0.0
		_ultimo = pl.global_position


## Escolhe a rocha disponível mais perto que tenha caminho.
func _proxima() -> bool:
	var agora := Time.get_ticks_msec()
	var eu := Iso.to_grid(pl.global_position)
	var lista: Array = get_tree().get_nodes_in_group("rochas").filter(func(r):
		return str(r.metal.get("prof", "mineracao")) == _prof and r.cheia() and _recusa(r) == "" and int(_ignorar.get(r.get_instance_id(), 0)) < agora and Iso.to_grid(r.global_position).distance_to(eu) < BUSCA)
	lista.sort_custom(func(a, b): return Iso.to_grid(a.global_position).distance_squared_to(eu) < Iso.to_grid(b.global_position).distance_squared_to(eu))
	if lista.is_empty():
		return false
	var meu := Vector2i(eu.floor())
	var grade := _grade(meu)
	for r: Node2D in lista.slice(0, 6):
		var fim := Vector2i(Iso.to_grid(r.global_position).floor())
		if not grade.is_in_boundsv(fim):
			continue
		var caminho := grade.get_id_path(meu, fim, true)
		# vale o caminho que chega ao lado da rocha
		if caminho.is_empty() or Vector2(caminho[caminho.size() - 1]).distance_to(Vector2(fim)) > 1.5:
			_ignorar[r.get_instance_id()] = agora + 60000
			continue
		rocha = r
		_caminho = PackedVector2Array()
		for i in range(1, caminho.size()):
			_caminho.append(Vector2(caminho[i]) + Vector2(0.5, 0.5))
		if _caminho.is_empty():
			_caminho.append(eu)
		_parado = 0.0
		_ultimo = pl.global_position
		return true
	return false


## Grade de caminho em volta do personagem (só o que o mapa deixa andar).
func _grade(centro: Vector2i) -> AStarGrid2D:
	var a := AStarGrid2D.new()
	a.region = Rect2i(centro - Vector2i(BUSCA, BUSCA), Vector2i(BUSCA, BUSCA) * 2)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for y in range(a.region.position.y, a.region.end.y):
		for x in range(a.region.position.x, a.region.end.x):
			if not Actor.walkable.call(Iso.to_screen(Vector2(x + 0.5, y + 0.5))):
				a.set_point_solid(Vector2i(x, y), true)
	a.set_point_solid(centro, false)
	return a


func _atualizar_botao() -> void:
	var ver: bool = (trabalhando or auto) and not pl.dead
	if _botao.visible != ver:
		_botao.visible = ver
	if not ver:
		return
	var txt := ("Cortar" if _prof == "corte" else "Minerar") + " sem parar: " + ("LIGADO" if auto else "desligado")
	if _botao.text != txt:
		_botao.text = txt
	var vp := get_viewport().get_visible_rect().size
	_botao.position = Vector2(vp.x * 0.5 - _botao.size.x * 0.5, vp.y - 165.0)


func _draw() -> void:
	if not trabalhando or rocha == null:
		return
	# quanto falta da rocha
	var feito := 1.0 - _falta / ciclo
	draw_rect(Rect2(-27, -122, 54, 7), Color(0, 0, 0, 0.75))
	draw_rect(Rect2(-25, -120, 50.0 * feito, 3), Color.html(str(rocha.metal.cor)).lightened(0.2))
	var lado := 1.0 if rocha.global_position.x >= pl.global_position.x else -1.0
	var mao := Vector2(13.0 * lado, -52)
	# levanta devagar e desce de uma vez
	var f := fmod(GOLPE - _golpe, GOLPE) / GOLPE
	var ang := lerpf(-0.3, -2.3, f / 0.6) if f < 0.6 else lerpf(-2.3, 0.55, minf(1.0, (f - 0.6) / 0.16))
	var dir := Vector2(cos(ang) * lado, sin(ang))
	var ponta := mao + dir * 30.0
	draw_line(mao - dir * 5.0, ponta, Color(0.16, 0.09, 0.04), 5.0)
	draw_line(mao - dir * 5.0, ponta, Color(0.55, 0.37, 0.18), 3.0)
	var n := dir.orthogonal()
	if str(rocha.metal.get("ferramenta", FERRAMENTA)) == "machado":
		var fio := n * lado  # a lâmina aponta para onde o golpe desce
		draw_colored_polygon(PackedVector2Array([ponta - dir * 7, ponta + dir * 2, ponta + fio * 13 + dir * 7, ponta + fio * 16 - dir * 3, ponta + fio * 11 - dir * 11]), Color(0.66, 0.69, 0.76))
		draw_polyline(PackedVector2Array([ponta + fio * 13 + dir * 7, ponta + fio * 16 - dir * 3, ponta + fio * 11 - dir * 11]), Color(0.95, 0.97, 1.0), 1.6)
		draw_colored_polygon(PackedVector2Array([ponta - dir * 6, ponta + dir * 3, ponta - fio * 6 + dir * 3, ponta - fio * 6 - dir * 6]), Color(0.4, 0.42, 0.5))
		draw_circle(mao, 3.2, Color(0.75, 0.55, 0.4))
		return
	# cabeça em 2,5D: duas faces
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
