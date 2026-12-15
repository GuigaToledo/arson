extends Node2D
## Coleta (minerar rochas e cortar árvores raras): cada uma é um trabalho de 30 segundos, com a
## ferramenta na mão no lugar da arma (ver CharacterVisual), que rende de 1 a 10 unidades (das rochas, às vezes
## uma gema). Com "sem parar" ligado, o personagem procura a próxima, desvia de água e paredes e
## continua sozinho. Filho do jogador.

const Profissoes := preload("res://scripts/game/profissoes.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const FERRAMENTA := "picareta"
const PRECO := 100
const ALCANCE := 1.35  # tiles (perto o bastante para a ferramenta encostar)
const ENCOSTA := 30.0   # pixels do centro da rocha ou árvore onde o personagem para
const GOLPE := 0.9     # segundos entre batidas (um ciclo da animação)
const BATIDA := 0.62   # quando, dentro do ciclo, a ferramenta acerta
const MAX_MINERIOS := 10
const CHANCE_GEMA := 0.12
const BUSCA := 70      # tiles em volta onde procurar a próxima rocha
## Segundos de trabalho numa rocha (os testes encurtam).
static var ciclo := 30.0

var pl: Node2D
var rocha: Node2D            # a que está sendo minerada ou para onde vai
var trabalhando := false
var pausado := false         # atacado: espera os monstros acabarem e volta ao trabalho
var _calma := 0.0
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
var _ciclo := 30.0           # segundos do trabalho em andamento
var _botao: Button
var _camada: CanvasLayer


func _ready() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 20
	add_child(_camada)
	_botao = UiKit.button("", alternar_auto, 10, true)
	_botao.custom_minimum_size = Vector2(140, 22)  # metade do tamanho de antes
	for estado in ["normal", "hover", "pressed"]:
		var base := Color(0.36, 0.13, 0.04) if estado != "pressed" else Color(0.42, 0.16, 0.05)
		_botao.add_theme_stylebox_override(estado, UiKit.inner(base.lightened(0.12 if estado == "hover" else 0.0), Color(1, 0.6, 0.25), 5, 3))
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
		pl.target = r.global_position + (pl.global_position - r.global_position).limit_length(ENCOSTA)
		pl.marker.show_at(pl.target)


## O jogador fez outra coisa: larga a picareta e desliga o automático.
func parar() -> void:
	auto = false
	pl.coleta_auto = ""
	_soltar()


## Volta a coletar sozinho depois de recarregar o jogo (o "sem parar" fica salvo).
func retomar(prof: String) -> void:
	_prof = prof
	auto = true
	_espera = 3.0


## Atacado: larga o trabalho, deixa a rocha como está e volta quando a luta acabar.
func _pausar() -> void:
	trabalhando = false
	pausado = true
	_calma = 0.0
	if pl != null and CharacterVisual.FERRAMENTAS.has(pl.anim):
		pl.play_action("idle", 0.0)
	queue_redraw()
	pl.save()


## Algum monstro vivo ainda está atrás do jogador?
func _em_luta() -> bool:
	if pl.foe != null and is_instance_valid(pl.foe) and not pl.foe.dead and Rules.gdist(pl.global_position, pl.foe.global_position) < 8.0:
		return true
	for m in get_tree().get_nodes_in_group("monsters"):
		if not m.dead and m.foe == pl and Rules.gdist(pl.global_position, m.global_position) < 10.0:
			return true
	return false


func _aguardar(delta: float) -> void:
	if not is_instance_valid(rocha) or not rocha.cheia() or pl._direcao_entrada() != Vector2.ZERO:
		pausado = false
		_soltar()
		return
	var ferido: bool = pl.hp < _vida - pl.max_hp * 0.005
	_vida = pl.hp
	if ferido or _em_luta():
		_calma = 0.0
		return
	_calma += delta
	if _calma < 1.5:
		return
	pausado = false
	if Rules.gdist(pl.global_position, rocha.global_position) <= ALCANCE:
		_comecar()
	else:
		pl.target = rocha.global_position + (pl.global_position - rocha.global_position).limit_length(ENCOSTA)
		pl.marker.show_at(pl.target)


func _soltar() -> void:
	pausado = false
	if pl != null and CharacterVisual.FERRAMENTAS.has(pl.anim):
		pl.play_action("idle", 0.0)  # guarda a ferramenta na hora
	trabalhando = false
	rocha = null
	_caminho = PackedVector2Array()
	queue_redraw()


func alternar_auto() -> void:
	auto = not auto
	pl.coleta_auto = _prof if auto else ""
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
	if rocha.trab.is_empty():
		# sorteia o que esta rocha dá: de 1 a 10 unidades, que saem aos poucos, e talvez uma gema
		rocha.trab = {"qtd": randi_range(1, int(rocha.metal.get("qtd_max", MAX_MINERIOS))), "ent": 0, "prog": 0.0,
			"gema": -1.0 if randf() >= float(rocha.metal.get("gema", CHANCE_GEMA)) else randf_range(0.3, 1.0)}
	_ciclo = ciclo * float(rocha.metal.get("frac", 1.0))
	_falta = _ciclo * (1.0 - float(rocha.trab.prog))
	_golpe = 0.0
	_onde = pl.global_position
	_vida = pl.hp
	pl.facing = Iso.dir_from_vector(rocha.global_position - pl.global_position)


func _physics_process(delta: float) -> void:
	_atualizar_botao()
	if pl.dead:
		# morreu: larga o trabalho, mas o "sem parar" continua ligado para quando voltar
		if trabalhando or pausado or rocha != null:
			_soltar()
		return
	if auto and pl._direcao_entrada() != Vector2.ZERO:
		parar()
		return
	if pausado:
		_aguardar(delta)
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
	# levar dano pausa (e volta sozinho depois da luta); andar ou escolher outro alvo cancela
	var ferido: bool = pl.hp < _vida - pl.max_hp * 0.02
	if ferido:
		_pausar()
		pl._msg("Trabalho pausado: você está sendo atacado", Color(1.0, 0.6, 0.45))
		return
	if pl.global_position.distance_to(_onde) > 24.0 or pl.target != null:
		_soltar()
		return
	_vida = pl.hp
	_faisca += delta
	_golpe -= delta
	if _golpe <= 0.0:
		_golpe += GOLPE
		_faisca = -BATIDA
		pl.facing = Iso.dir_from_vector(rocha.global_position - pl.global_position)
		pl.play_action("chop" if _prof == "corte" else "mine", GOLPE + 0.2)
	_falta -= delta
	var t: Dictionary = rocha.trab
	t.prog = clampf(1.0 - _falta / _ciclo, 0.0, 1.0)
	# o que já deu tempo de sair: as unidades se espalham pela barra
	while int(t.ent) < int(t.qtd) and float(t.prog) >= float(int(t.ent) + 1) / float(t.qtd):
		if not _entregar(false):
			return
	if float(t.gema) >= 0.0 and float(t.prog) >= float(t.gema):
		t.gema = -1.0
		_entregar(true)
	if _falta <= 0.0:
		rocha.esgotar()
		pl.save()
		_soltar()
	queue_redraw()


## Entrega uma unidade (ou a gema). Devolve false se parou por falta de espaço.
func _entregar(gema: bool) -> bool:
	var m: Dictionary = rocha.metal
	if gema:
		# achar uma gema na rocha já rende experiência de joalheria (as de chefe não rendem)
		pl.add_loot("gema_" + Joalheria.gema_para(int(m.nivel)))
		pl.ganhar_profissao("joalheria", "Joalheria", (8 + int(m.nivel)) * 3)
		return true
	if not pl.add_loot(str(m.get("item", "min_")) + str(m.id)):
		# mochila cheia: sem parar espera abrir espaço; senão, para
		if auto:
			_soltar()
			_espera = 15.0
		else:
			parar()
		return false
	rocha.trab.ent = int(rocha.trab.ent) + 1
	pl.ganhar_profissao(str(m.get("prof", "mineracao")), str(m.get("prof_nome", "Mineração")), int(m.xp))
	if str(m.get("prof", "")) == "corte":
		pl.ganhar_profissao("marcenaria", "Marcenaria", maxi(1, int(m.xp) / 3))  # cortar também ensina marcenaria
	return true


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
	_arvores_comuns_perto()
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


## Cortando: as árvores comuns mais perto também entram na busca (ganham o controle de corte).
func _arvores_comuns_perto() -> void:
	if _prof != "corte":
		return
	var Rc = load("res://scripts/world/rocha.gd")
	var cand: Array = Prop.arvores_perto(pl.global_position, 22.0).filter(func(p): return p.visible)
	cand.sort_custom(func(a, b): return Rules.gdist(pl.global_position, a.global_position) < Rules.gdist(pl.global_position, b.global_position))
	for pr in cand.slice(0, 10):
		Rc.controle_da_peca(pr)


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
	var ver: bool = (trabalhando or auto or pausado) and not pl.dead
	if _botao.visible != ver:
		_botao.visible = ver
	if not ver:
		return
	var txt := ("Cortar" if _prof == "corte" else "Minerar") + " sem parar: " + ("LIGADO" if auto else "desligado")
	if _botao.text != txt:
		_botao.text = txt
	var vp := get_viewport().get_visible_rect().size
	_botao.size = _botao.get_combined_minimum_size()
	_botao.position = Vector2(vp.x * 0.5 - _botao.size.x * 0.5, vp.y - 165.0)


func _draw() -> void:
	if not trabalhando or rocha == null:
		return
	# quanto falta da rocha
	var feito := 1.0 - _falta / _ciclo
	draw_rect(Rect2(-27, -122, 54, 7), Color(0, 0, 0, 0.75))
	draw_rect(Rect2(-25, -120, 50.0 * feito, 3), Color.html(str(rocha.metal.cor)).lightened(0.2))
	if _faisca >= 0.0 and _faisca < 0.22:
		var lado := 1.0 if rocha.global_position.x >= pl.global_position.x else -1.0
		var alvo: Vector2 = rocha.global_position - pl.global_position + Vector2(-8.0 * lado, -22)
		var cor := Color.html(str(rocha.metal.cor))
		for i in 7:
			var v := Vector2.from_angle(-PI * 0.5 + (i - 3) * 0.45) * (10.0 + _faisca * 90.0)
			draw_line(alvo + v * 0.5, alvo + v, Color(cor.lightened(0.4), 1.0 - _faisca * 4.0), 1.8)
