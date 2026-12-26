extends Node
## Andar sozinho até um ponto do mundo (missões, clique no minimapa ou no mapa grande). Quem acha a rota é
## game/rota.gd, fora da linha principal; aqui o personagem a segue ponto a ponto: estrada, portal que o
## jogador já ativou quando encurta, e o fim cortando reto pelo mapa. Olha alguns passos adiante com a
## física e refaz a rota quando algo novo barra a passagem ou quando empaca.
## Qualquer tecla de andar ou clique do jogador cancela. Filho do jogador. Sem class_name.

const Rota := preload("res://scripts/game/rota.gd")
const AVISO := Color(1.0, 0.7, 0.5)
const BOM := Color(0.75, 0.95, 0.85)
const PX_TILE := 90.5        # pixels de chão por tile (a velocidade do jogador é em pixels)
const CHEGA := 0.9           # distância (tiles) do destino que já vale como chegada
const DESISTE := 14          # vezes que empaca no mesmo lugar antes de parar

var pl: Node2D
var destino := Vector2.INF             # posição final no mundo (tela)
var motivo_fim := ""                   # por que o último caminho acabou
var via := ""                          # nome do portal da rota atual ("" = a pé)
var _caminho := PackedVector2Array()   # pontos (tiles) do trecho atual
var _trechos: Array = []               # os trechos depois dele
var _portal := Vector2.INF             # portal no fim deste trecho (tiles)
var _para := Vector2.INF               # aonde esse portal leva (tiles)
var _meu := Vector2.INF                # o alvo que eu pus no jogador
var _andando := false
var _pedindo := false
var _primeira := true
var _n := 0
var _alvos: Array = []                 # destinos aceitos (posições no mundo)
var _alvo := Vector2.INF               # o escolhido (tiles)
var _perto := 0.0                      # para a esta distância do alvo (monstros)
var _rever := Callable()               # devolve os destinos de agora (monstro anda e morre)
var _t_rever := 0.0
var _t_olhar := 0.0
var _t_portal := 0.0
var _voava := false
var _parado := 0.0
var _ultimo := Vector2.ZERO
var _tentativas := 0
var _onde_empacou := Vector2.INF
var _bloqueios := {}                   # pontos barrados nesta viagem (diagnóstico)
var _t_progresso := 0.0
var _falta_antes := INF
var _sem_avancar := 0


func ativo() -> bool:
	return _andando


func cancelar() -> void:
	if _andando and is_instance_valid(_buscador):
		_buscador.desistir()
		_buscador.soltar()
	_soltar_corpos(true)
	_andando = false
	_pedindo = false
	_n += 1
	_caminho = PackedVector2Array()
	_trechos = []
	_portal = Vector2.INF
	_para = Vector2.INF
	_meu = Vector2.INF
	destino = Vector2.INF
	via = ""
	_bloqueios = {}
	_tentativas = 0
	_onde_empacou = Vector2.INF


var _buscador: Node


func _busca() -> Node:
	if _buscador == null or not is_instance_valid(_buscador):
		_buscador = get_tree().get_first_node_in_group("rota")
		if _buscador == null:
			var isl = load("res://scripts/world/rocha.gd").ilha
			if isl == null or not is_instance_valid(isl):
				return null
			_buscador = Rota.new()
			_buscador.isl = isl
			isl.add_child(_buscador)
	return _buscador


## Começa a ir para a posição do mundo (tela). Opções: `alvos` (vários destinos: vai ao mais rápido),
## `perto` (tiles: para antes, com visão livre) e `rever` (Callable que devolve os alvos de agora).
## Devolve "" se começou; o motivo de não haver caminho chega depois, como aviso.
func ir(mundo: Vector2, op := {}) -> String:
	cancelar()
	if _busca() == null:
		return "Não dá para ir até lá"
	_alvos = op.get("alvos", [mundo])
	_perto = float(op.get("perto", 0.0))
	_rever = op.get("rever", Callable())
	motivo_fim = ""
	destino = mundo
	_andando = true
	_primeira = true
	_voava = _voa()
	_parado = 0.0
	_t_rever = 1.5
	_t_portal = 0.0
	_t_progresso = 0.0
	_falta_antes = INF
	_sem_avancar = 0
	_ultimo = pl.global_position
	pl.target = null              # o que ele estava fazendo antes não conta como "outro comando"
	_pedir()
	pl.marker.show_at(destino)
	return ""


func _voa() -> bool:
	return pl.voando or pl.collision_mask == 0


## Aonde o portal da cidade deve levar sem perguntar (world/viagem.gd); INF = abre a lista.
func portal_para() -> Vector2:
	return _para if _andando and _portal != Vector2.INF else Vector2.INF


## O que falta andar, em tiles: uma linha por trecho (o portal separa os trechos). Para o minimapa.
func restante() -> Array:
	if not _andando or _caminho.is_empty():
		return []
	var eu := PackedVector2Array([Iso.to_grid(pl.global_position)])
	eu.append_array(_caminho)
	var out: Array = [eu]
	for t: Dictionary in _trechos:
		out.append(t.pontos)
	return out


func _falta() -> float:
	var d := 0.0
	for l: PackedVector2Array in restante():
		d += Rota.medida(l)
	return d


func _pedir() -> void:
	_n += 1
	_pedindo = true
	var Viagem = load("res://scripts/world/viagem.gd")
	var Ilhas = load("res://scripts/world/ilhas.gd")
	var cidade: Vector2 = Ilhas.ponto("portal_cidade")
	var portais := {}
	for nome: String in pl.pontos:
		var p: Array = pl.pontos[nome]
		portais[nome] = Vector2(float(p[0]), float(p[1]))
	var ilhas: Array = []
	var lista: Array = Viagem.ilhas()
	for k in lista.size():
		var il: Dictionary = lista[k]
		ilhas.append({"nome": str(il.nome), "motivo": Viagem.por_que_fechada(k, pl),
			"chegada": Vector2(float(il.chegada[0]), float(il.chegada[1])), "volta": Vector2(float(il.volta[0]), float(il.volta[1]))})
	_busca().pedir({"n": _n, "de": Iso.to_grid(pl.global_position), "alvos": _alvos.map(func(a): return Iso.to_grid(a)),
		"vel": (pl.run_speed if pl.run_toggle else pl.walk_speed) / PX_TILE, "voa": _voa(),
		"portais": portais, "portal": cidade, "chegada_cidade": cidade + Vector2(3.0, 0.0), "ilhas": ilhas}, _resposta)


func _resposta(r: Dictionary) -> void:
	if not _andando or int(r.get("n", -1)) != _n:
		return
	_pedindo = false
	if str(r.motivo) != "":
		if not _bloqueios.is_empty() and _tentativas < DESISTE:
			# desviar de tudo que barrou fechou a passagem: solta os bloqueios e tenta de novo
			_tentativas += 1
			_bloqueios = {}
			_buscador.soltar()
			_pedir()
			return
		_fim(str(r.motivo), str(r.motivo))
		return
	_trechos = r.trechos
	_alvo = r.alvo
	via = str(r.via)
	var fim: PackedVector2Array = _trechos[-1].pontos
	destino = Iso.to_screen(fim[fim.size() - 1])
	if _primeira:
		_primeira = false
		pl.marker.show_at(destino)
		if via != "":
			pl._msg("Pelo portal: %s (%s)" % [via, _tempo(float(r.segundos))], BOM)
		elif float(r.segundos) > 25.0:
			pl._msg("%s: %s" % ["Voando" if _voa() else "Pela estrada", _tempo(float(r.segundos))], BOM)
	_falta_antes = INF
	_t_progresso = 0.0
	_proximo_trecho()


static func _tempo(seg: float) -> String:
	return "uns %d s" % (ceili(seg / 5.0) * 5) if seg < 55.0 else "uns %d min" % maxi(1, roundi(seg / 60.0))


func _proximo_trecho() -> void:
	var t: Dictionary = _trechos.pop_front()
	_caminho = t.pontos
	_portal = t.portal
	_para = t.para
	_t_portal = 0.0
	if _caminho.size() > 1:
		_caminho.remove_at(0)


func _fim(motivo: String, aviso := "") -> void:
	motivo_fim = motivo
	cancelar()
	pl.target = null
	if aviso != "":
		pl._msg(aviso, AVISO)


## O corpo vai em linha reta de `a` até `b` (tiles) sem bater em nada parado? Devolve o ponto do toque (INF = livre).
func _toque(a: Vector2, b: Vector2) -> Vector2:
	if _voa():
		return Vector2.INF
	var espaco: PhysicsDirectSpaceState2D = pl.get_world_2d().direct_space_state
	var q := Rota._consulta(9.5)
	var pa := Iso.to_screen(a)
	var pb := Iso.to_screen(b)
	var fora: Array[RID] = [pl.get_rid()]
	for volta in 5:
		q.exclude = fora
		q.transform = Transform2D(0.0, pa)
		q.motion = pb - pa
		var r: PackedFloat32Array = espaco.cast_motion(q)
		if r.size() < 2 or r[0] >= 1.0:
			return Vector2.INF
		# em que bateu? gente, monstros e portões não contam
		q.transform = Transform2D(0.0, pa + (pb - pa) * minf(1.0, r[1] + 0.002))
		q.motion = Vector2.ZERO
		var pula := false
		for h: Dictionary in espaco.intersect_shape(q, 6):
			if Rota.passa_por(h.collider):
				fora.append(h.rid)
				pula = true
		if pula:
			continue
		var info: Dictionary = espaco.get_rest_info(q)
		if info.is_empty():
			return Iso.to_grid(pa + (pb - pa) * r[1] + (pb - pa).normalized() * 8.0)
		return Iso.to_grid(info.point - (info.normal as Vector2) * 3.0)
	return Vector2.INF


## Confere os próximos passos com a física; se algo barra, a rota desvia antes de encostar.
func _olhar(g: Vector2) -> void:
	var a := g
	var resta := 7.0
	for i in mini(_caminho.size(), 4):
		var b := _caminho[i]
		var d := a.distance_to(b)
		if d > resta:
			b = a + (b - a) * (resta / d)
		if d > 0.05:
			var bateu := _toque(a, b)
			if bateu != Vector2.INF:
				if i == _caminho.size() - 1 and _portal == Vector2.INF and bateu.distance_to(_caminho[i]) < CHEGA:
					return   # é o próprio destino (baú, móvel)
				_barrado(bateu, a, b)
				return
		resta -= d
		if resta <= 0.0:
			return
		a = b


func _barrado(ponto: Vector2, a: Vector2, b: Vector2) -> void:
	var novo: bool = _buscador.bloquear(ponto)
	if not novo:
		var d := maxf(0.01, a.distance_to(b))
		var k := clampf((ponto - a).dot((b - a) / d), 0.0, d)
		ponto = a + (b - a) * (k / d)
		novo = _buscador.bloquear(ponto)
	if novo:
		_bloqueios[ponto.snapped(Vector2(0.1, 0.1))] = true
		_pedir()


var _atraso := 0.0
var _corpos := {}   # monstro ou pessoa que barrava -> instante (ms) em que volta a barrar


## Monstro colado na frente não segura a viagem: encostou e quase parou, passa por ele por uns instantes.
func _abrir_passagem(delta: float) -> void:
	_soltar_corpos(false)
	var quem: Array = []
	for k in pl.get_slide_collision_count():
		var c = pl.get_slide_collision(k).get_collider()
		if c is CharacterBody2D and not quem.has(c):
			quem.append(c)
	if quem.is_empty() or pl.get_real_velocity().length() > pl.velocity.length() * 0.5:
		_atraso = maxf(0.0, _atraso - delta)
		return
	_atraso += delta
	if _atraso < 0.3:
		return
	for c in quem:
		if not _corpos.has(c):
			pl.add_collision_exception_with(c)
		_corpos[c] = Time.get_ticks_msec() + 1500


func _soltar_corpos(todos: bool) -> void:
	for c in _corpos.keys():
		if not is_instance_valid(c):
			_corpos.erase(c)
		elif todos or (Time.get_ticks_msec() > int(_corpos[c]) and pl.global_position.distance_to(c.global_position) > 40.0):
			pl.remove_collision_exception_with(c)
			_corpos.erase(c)


func _preso() -> bool:
	return pl.debuffs.has("preso") or pl.debuffs.has("atordoado") or pl.casulo_t > 0.0


var us_pior := 0                       # maior tempo gasto num passo (testes)
var us_soma := 0
var passos := 0
var passos_lentos := 0                 # passaram de 4 ms


func _physics_process(delta: float) -> void:
	if not _andando:
		return
	var t0 := Time.get_ticks_usec()
	_passo(delta)
	t0 = Time.get_ticks_usec() - t0
	us_pior = maxi(us_pior, t0)
	us_soma += t0
	passos += 1
	passos_lentos += 1 if t0 > 4000 else 0


func _passo(delta: float) -> void:
	if pl.travessia != null:
		return                    # no meio de um portal
	if pl.dead or pl._direcao_entrada() != Vector2.ZERO or (pl.target != null and (_meu == Vector2.INF or pl.target.distance_to(_meu) > 2.0)):
		motivo_fim = "outro comando"
		cancelar()  # o jogador mandou outra coisa
		return
	if _voa() != _voava:          # pousou ou levantou voo: a rota muda
		_voava = _voa()
		_pedir()
	if _caminho.is_empty():
		return                    # esperando a rota
	var g := Iso.to_grid(pl.global_position)
	if _portal != Vector2.INF and g.distance_to(_para) < 3.0:
		_proximo_trecho()         # o portal já levou
		_ultimo = pl.global_position
		_parado = 0.0
		return
	while _caminho.size() > 1 and g.distance_to(_caminho[0]) < 0.35:
		_caminho.remove_at(0)
	if _portal != Vector2.INF:
		if _caminho.size() == 1 and g.distance_to(_caminho[0]) < 0.4:
			_em_cima_do_portal(delta)
			return
	elif _chegou(g):
		_fim("chegou")
		return
	_meu = Iso.to_screen(_caminho[0])
	pl.target = _meu
	if _preso():
		_parado = 0.0
		return
	_t_olhar -= delta
	if _t_olhar <= 0.0 and not _pedindo:
		_t_olhar = 0.2
		_olhar(g)
	_abrir_passagem(delta)
	_t_rever -= delta
	if _t_rever <= 0.0:
		_t_rever = 1.5
		_conferir_alvo(g)
	if _andando:
		_vigiar(g, delta)


func _chegou(g: Vector2) -> bool:
	if _caminho.size() == 1 and g.distance_to(_caminho[0]) < CHEGA:
		return true
	return _perto > 0.0 and g.distance_to(_alvo) <= _perto and _toque(g, _alvo) == Vector2.INF


## Parado em cima do portal, ele leva na hora. Se já estava em cima (o portal só dispara para quem
## chega de fora), a viagem é pedida direto.
func _em_cima_do_portal(delta: float) -> void:
	pl.target = null
	_meu = Vector2.INF
	_parado = 0.0
	_ultimo = pl.global_position
	_t_portal += delta
	if _t_portal < 0.8:
		return
	for p in get_tree().get_nodes_in_group("portais"):
		if p.origem.distance_to(_portal) < 0.5:
			p.atravessar(pl, _para)
			return
	_fim("sem portal", "O portal não respondeu")


## O monstro da missão anda, morre e renasce: perto da área, confere se ainda há um ali.
func _conferir_alvo(g: Vector2) -> void:
	if not _rever.is_valid() or _pedindo or not _trechos.is_empty() or _portal != Vector2.INF or g.distance_to(_alvo) > 24.0:
		return
	var agora: Array = _rever.call()
	if agora.is_empty():
		return
	var melhor := INF
	for a: Vector2 in agora:
		var t := Iso.to_grid(a)
		melhor = minf(melhor, t.distance_to(_alvo))
		if t.distance_to(g) <= _perto and _toque(g, t) == Vector2.INF:
			_fim("chegou")
			return
	if melhor > 3.0:
		_alvos = agora
		_pedir()


## Empacou, ou anda sem sair do lugar: barra o ponto da frente e faz outra rota; insistiu demais, avisa e para.
func _vigiar(g: Vector2, delta: float) -> void:
	_parado += delta
	if _parado >= 0.8:
		if pl.global_position.distance_to(_ultimo) < 8.0:
			if _onde_empacou == Vector2.INF or _onde_empacou.distance_to(g) > 5.0:
				_tentativas = 0
			_onde_empacou = g
			_tentativas += 1
			if _tentativas > DESISTE:
				_fim("empacou", "Parou: algo bloqueou o caminho")
				return
			var dir := (_caminho[0] - g).normalized()
			var frente := g + dir * (0.45 if _tentativas % 2 == 1 else 0.9)
			if _buscador.bloquear(frente):
				_bloqueios[frente.snapped(Vector2(0.1, 0.1))] = true
			_pedir()
		_parado = 0.0
		_ultimo = pl.global_position
	_t_progresso += delta
	if _t_progresso >= 6.0:
		_t_progresso = 0.0
		var f := _falta()
		if f > _falta_antes - 1.5:
			_sem_avancar += 1
			if _sem_avancar >= 4:
				_fim("não avançou", "Parou: não achei passagem por aqui")
				return
			_bloqueios = {}
			_buscador.soltar()
			_pedir()
		else:
			_sem_avancar = 0
		_falta_antes = f
