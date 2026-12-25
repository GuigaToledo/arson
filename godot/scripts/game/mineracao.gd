extends Node2D
## Coleta (minerar rochas, cortar árvores e pescar) no molde do RuneScape: a cada tentativa há uma chance de sair uma unidade
## (game/coleta.gd), com a ferramenta na mão no lugar da arma (ver CharacterVisual). Cada rocha, árvore ou cardume dá de 1 a 10
## (os cardumes, até 14) e se esgota; das rochas, às vezes sai uma gema. Com "sem parar" ligado, o personagem procura a próxima, desvia de água e paredes e
## continua sozinho. Filho do jogador.

const Profissoes := preload("res://scripts/game/profissoes.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const Coleta := preload("res://scripts/game/coleta.gd")
const FERRAMENTA := "picareta"
const PRECO := 100
const ALCANCE := 1.35  # tiles (perto o bastante para a ferramenta encostar)
const ENCOSTA := 30.0   # pixels do centro da rocha ou árvore onde o personagem para
const GOLPE := 0.9     # segundos entre batidas (um ciclo da animação)
const BATIDA := 0.62   # quando, dentro do ciclo, a ferramenta acerta
const MAX_MINERIOS := 10
const CHANCE_GEMA := 0.12
const BUSCA := 70      # tiles em volta onde procurar a próxima rocha
## Segundos de trabalho numa cova; nas outras, a escala do tempo de cada tentativa (30 = normal; os testes encurtam).
static var ciclo := 30.0

## Onde termina a vara na mão, por direção: [ponto, para onde aponta] (medido em assets/equip/vara/mine.png, quadro 0).
const PONTAS := {"E": [Vector2(55.6, -76.1), Vector2(0.61, -0.79)], "SE": [Vector2(17.8, -52.7), Vector2(0.48, -0.88)], "S": [Vector2(-7.8, -51.5), Vector2(-0.33, -0.95)],
	"SW": [Vector2(-31.9, -56.6), Vector2(-0.61, -0.80)], "W": [Vector2(-56.1, -84.0), Vector2(-0.55, -0.84)], "NW": [Vector2(-16.0, -91.0), Vector2(-0.23, -0.97)],
	"N": [Vector2(5.8, -91.0), Vector2(0.13, -0.99)], "NE": [Vector2(27.8, -91.0), Vector2(0.41, -0.91)]}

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
var _chance := 1.0           # de cada tentativa dar certo
var _cada := 2.7             # segundos de cada tentativa
var _prox := 0.0
var _fisga := 0.0            # a boia afunda quando o peixe morde
var _botao: Button
var _camada: CanvasLayer


func _ready() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 20
	add_child(_camada)
	_botao = UiKit.button("", alternar_auto, 10, true)
	_botao.custom_minimum_size = Vector2(140, 22)  # metade do tamanho de antes
	for estado in ["normal", "hover", "pressed"]:
		var base := UiKit.REALCE if estado != "pressed" else UiKit.APERTO
		_botao.add_theme_stylebox_override(estado, UiKit.inner(base.lightened(0.12 if estado == "hover" else 0.0), UiKit.ARCANO_LUZ, 5, 3))
	_botao.visible = false
	_camada.add_child(_botao)


## Tocou numa rocha: vai até ela ou começa já.
func tocar(r: Node2D) -> void:
	pl.MontariaDe.descer(pl)      # as mãos ficam livres para a ferramenta
	_soltar()
	rocha = r
	_prof = str(r.metal.get("prof", "mineracao"))
	if _perto(r):
		_comecar()
	else:
		pl.target = _onde_parar(r)
		pl.marker.show_at(pl.target)


## Já dá para trabalhar daqui?
func _perto(r: Node2D) -> bool:
	if "margem" in r:
		return Rules.gdist(pl.global_position, r.margem) <= 0.45
	return Rules.gdist(pl.global_position, r.global_position) <= ALCANCE


## Onde ficar para trabalhar: encostado na rocha, ou na margem em frente ao cardume.
func _onde_parar(r: Node2D) -> Vector2:
	if "margem" in r:
		return r.margem
	return r.global_position + (pl.global_position - r.global_position).limit_length(ENCOSTA)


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
	if _perto(rocha):
		_comecar()
	else:
		pl.target = _onde_parar(rocha)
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
	if r.has_method("recusa"):      # cova do cemitério e cardume
		return r.recusa(pl)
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
		pl._msg(recusa, UiKit.AVISO)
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
	_chance = Coleta.chance(pl.nivel_de(_prof), int(rocha.metal.nivel))
	_cada = Coleta.segundos(pl, str(rocha.metal.get("ferramenta", FERRAMENTA))) * ciclo / 30.0
	_prox = _cada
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
		elif _perto(rocha):
			_comecar()
		elif pl.target == null or pl.target.distance_to(_onde_parar(rocha)) > 60.0:
			rocha = null


func _trabalhar(delta: float) -> void:
	if not is_instance_valid(rocha) or not rocha.cheia():
		_soltar()
		return
	# levar dano pausa (e volta sozinho depois da luta); andar ou escolher outro alvo cancela
	var ferido: bool = pl.hp < _vida - pl.max_hp * 0.02
	if ferido:
		_pausar()
		pl._msg("Trabalho pausado: você está sendo atacado", UiKit.AVISO)
		return
	if pl.global_position.distance_to(_onde) > 24.0 or pl.target != null:
		_soltar()
		return
	_vida = pl.hp
	var antes := _faisca
	_faisca += delta
	if antes < 0.0 and _faisca >= 0.0:
		_acertou()
	_golpe -= delta
	if _golpe <= 0.0:
		_golpe += GOLPE
		_faisca = -BATIDA if _prof != "pesca" else 1.0
		pl.facing = Iso.dir_from_vector(rocha.global_position - pl.global_position)
		pl.play_action(str({"corte": "chop", "cova": "hoe", "pesca": "fish"}.get(_prof, "mine")), GOLPE + 0.2)
	if _prof != "cova":
		_tentar(delta)
		return
	_falta -= delta
	var t: Dictionary = rocha.trab
	t.prog = clampf(1.0 - _falta / _ciclo, 0.0, 1.0)
	if _falta <= 0.0:
		rocha.esgotar()
		pl.save()
		_soltar()
	queue_redraw()


## Uma tentativa a cada _cada segundos: deu certo, sai uma unidade; saiu a última, esgota.
func _tentar(delta: float) -> void:
	var t: Dictionary = rocha.trab
	_fisga = maxf(0.0, _fisga - delta)
	_prox -= delta
	while _prox <= 0.0 and int(t.ent) < int(t.qtd):
		_prox += _cada
		if randf() >= _chance:
			continue
		if not _entregar(false):
			return
		t.prog = float(t.ent) / float(t.qtd)
		if float(t.gema) >= 0.0 and float(t.prog) >= float(t.gema):
			t.gema = -1.0
			_entregar(true)
	if int(t.ent) >= int(t.qtd):
		rocha.esgotar()
		pl.save()
		_soltar()
	queue_redraw()


## Entrega uma unidade (ou a gema). Devolve false se parou por falta de espaço.
func _entregar(gema: bool) -> bool:
	var m: Dictionary = rocha.metal
	if _prof == "pesca":      # cada mordida pode ser de um peixe diferente
		m = m.duplicate()
		m.merge(rocha.oque(pl), true)
		_fisga = 0.5
		pl.visual._anim_t = 0.0      # recolhe e lança de novo
	if gema:
		# achar uma gema na rocha já rende experiência de joalheria (as de chefe não rendem)
		var g := "gema_" + str(Joalheria.gema_para(int(m.nivel)))
		pl.add_loot(g)
		_saltar(g)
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
	_saltar(str(m.get("item", "min_")) + str(m.id))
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
	if _perto(rocha):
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
		var fim := Vector2i(Iso.to_grid(r.margem if "margem" in r else r.global_position).floor())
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
	var txt := str({"corte": "Cortar", "pesca": "Pescar", "cova": "Cavar"}.get(_prof, "Minerar")) + " sem parar: " + ("LIGADO" if auto else "desligado")
	if _botao.text != txt:
		_botao.text = txt
	var vp := get_viewport().get_visible_rect().size
	_botao.size = _botao.get_combined_minimum_size()
	_botao.position = Vector2(vp.x * 0.5 - _botao.size.x * 0.5, vp.y - 165.0)


## A ferramenta encostou: lascas do material, poeira e a rocha ou árvore treme.
func _acertou() -> void:
	var madeira := _prof == "corte"
	var lado := 1.0 if rocha.global_position.x >= pl.global_position.x else -1.0
	var onde: Vector2 = rocha.global_position + Vector2(-9.0 * lado, -20.0)
	var cor := Color.html(str(rocha.metal.cor))
	for poeira in [true, false]:
		var p := CPUParticles2D.new()
		p.texture = LightKit.radial() if poeira else load("res://assets/itens/mat/frag.png")
		p.one_shot = true
		p.emitting = true
		p.explosiveness = 0.95
		p.amount = 5 if poeira else 8
		p.lifetime = 0.8 if poeira else 0.6
		p.direction = Vector2(-lado * 0.6, -1)
		p.spread = 50.0
		p.gravity = Vector2(0, -8) if poeira else Vector2(0, 260)
		p.initial_velocity_min = 6.0 if poeira else 40.0
		p.initial_velocity_max = 18.0 if poeira else 105.0
		p.angle_max = 360.0
		p.angular_velocity_min = -300.0
		p.angular_velocity_max = 300.0
		p.scale_amount_min = 0.05 if poeira else 0.045
		p.scale_amount_max = 0.13 if poeira else 0.09
		p.color = Color(0.5, 0.43, 0.36, 0.4) if poeira else (Color(0.66, 0.47, 0.29).lerp(cor, 0.15) if madeira else cor.lightened(0.15))
		p.position = onde
		p.z_index = 2
		rocha.get_parent().add_child(p)
		p.finished.connect(p.queue_free)
	var no: Node2D = rocha.prop if rocha.prop != null and is_instance_valid(rocha.prop) else rocha._pivo
	if no == null:      # sem isto o jogo instalado fecha na hora (chamar função de peça que não existe)
		return
	var tw := no.create_tween()
	tw.tween_property(no, "rotation", (0.012 if madeira else 0.02) * lado, 0.04)
	tw.tween_property(no, "rotation", -0.008 * lado, 0.07)
	tw.tween_property(no, "rotation", 0.0, 0.09)


## O que saiu pula da rocha e entra na mochila.
func _saltar(id: String) -> void:
	var s := ItemSlot.new()
	s.loot_id = id
	s.so_icone = true
	s.modulate = Color(0.78, 0.76, 0.74)
	s.size = Vector2(26, 26)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.z_index = 5
	add_child(s)
	var de: Vector2 = rocha.global_position - pl.global_position + Vector2(-13, -44)
	var ate := Vector2(-13, -58)
	s.position = de
	var tw := s.create_tween()
	tw.tween_method(func(k: float): s.position = de.lerp(ate, k) + Vector2(0, -34.0 * sin(k * PI)), 0.0, 1.0, 0.6)
	tw.parallel().tween_property(s, "scale", Vector2(0.55, 0.55), 0.6)
	tw.tween_callback(s.queue_free)


func _draw() -> void:
	if not trabalhando or rocha == null:
		return
	# quanto falta da rocha ou da árvore, com a figura do que ela dá
	var feito := 1.0 - _falta / _ciclo
	var cor := Color.html(str(rocha.metal.cor))
	if _prof != "cova":
		var t: Dictionary = rocha.trab
		feito = clampf((float(t.ent) + _chance * (1.0 - _prox / _cada) * 0.9) / float(t.qtd), 0.0, 1.0)
		var dica := ("%d%% de chance a cada %.1f s" % [int(round(_chance * 100.0)), _cada]).replace(".", ",")
		var fonte := ThemeDB.fallback_font
		var larg := fonte.get_string_size(dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string_outline(fonte, Vector2(-larg * 0.5, -134), dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color(0, 0, 0, 0.85))
		draw_string(fonte, Vector2(-larg * 0.5, -134), dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.9, 0.88, 0.8))
	if _prof == "pesca":
		_desenhar_linha()
	draw_style_box(UiKit.inner(Color(UiKit.POCO, 0.92), UiKit.FIO, 3, 0), Rect2(-29, -124, 64, 10))
	if feito > 0.03:
		draw_style_box(UiKit.inner(cor.lightened(0.1), cor.lightened(0.45), 2, 0), Rect2(-27, -122, 60.0 * feito, 6))
	var par := ItemSlot.mat_tex(str({"corte": "tora", "pesca": "vara"}.get(_prof, "minerio")))
	for i in 2:
		if par[i] != null:
			draw_texture_rect(par[i], Rect2(-49, -130, 22, 22), false, cor.lightened(0.2) if i == 0 else Color.WHITE)


## A linha sai da ponta da vara e desce até a boia, que balança na água e afunda quando o peixe morde.
func _desenhar_linha() -> void:
	var seg: float = pl.visual._anim_t
	if seg < 0.75:
		return      # ainda está lançando
	var d := (rocha.global_position - pl.global_position)
	# a ponta fina, que não coube no quadro do desenho da vara: segue de onde ela termina e verga para a frente
	var v: Array = PONTAS.get(pl.facing, PONTAS.SW)
	var solta: Vector2 = v[0]
	var ponta := solta
	var f := Iso.dir_vector(pl.facing)
	for i in 6:
		var q := solta + (v[1] as Vector2) * 5.0 * (i + 1) + f * 0.32 * (i + 1) * (i + 1) * (1.6 if _fisga > 0.0 else 1.0)
		draw_line(ponta, q, Color(0.72, 0.52, 0.28), 1.25 - i * 0.12, true)
		ponta = q
	var boia := d + Vector2(0, 2.0 + 1.6 * sin(seg * 2.4) + (7.0 if _fisga > 0.0 else 0.0))
	var k := clampf((seg - 0.75) / 0.35, 0.0, 1.0)      # a boia voa até a água
	boia = ponta.lerp(boia, k) + Vector2(0, -26.0 * sin(k * PI))
	var pts := PackedVector2Array()
	for i in 13:
		var q := i / 12.0
		pts.append(ponta.lerp(boia, q) + Vector2(0, 13.0 * sin(q * PI) * k))
	draw_polyline(pts, Color(0.92, 0.94, 1.0, 0.55), 1.0, true)
	if _fisga <= 0.0:
		draw_circle(boia, 2.6, Color(0.95, 0.95, 0.9), true, -1.0, true)
		draw_circle(boia + Vector2(0, -1.2), 2.2, Color(0.85, 0.12, 0.08), true, -1.0, true)
	else:
		for r in 3:
			draw_arc(d + Vector2(0, 3), 5.0 + r * 5.0 + (0.5 - _fisga) * 18.0, 0, TAU, 20, Color(0.9, 0.97, 1.0, _fisga * (0.9 - r * 0.25)), 1.2, true)
