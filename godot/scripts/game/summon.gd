## Parte 2 de 2 de summon.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name Summon
extends "res://scripts/game/summon_p1.gd"


## Empurra para longe de outras invocações do mesmo dono (colisão suave).
const Desvio := preload("res://scripts/game/desvio.gd")
static var antigo := false        # teste: anda como antes (reto), para comparar
var _rota := {}                  # caminho em volta do obstáculo: {pts, chega, fim, alvo, ate}
var _direto := true
var _direto_t := 0.0
var _seguindo_rota := false      # neste quadro ela quis andar até um lugar
var _onde_estava := Vector2.ZERO
var _preso := 0.0                # segundos querendo andar sem sair do lugar
var _solta := 0.0                # segundos que ainda anda sem ser barrada, para sair de onde encalhou
var _perdida := 0.0              # segundos sem ter como chegar ao dono
var _sem_rota := {}              # monstro que não dá para alcançar -> até quando (ms)
var _larga := false              # o dono foi embora: larga a luta e vai atrás


## Para onde dar o passo agora, para chegar em `alvo` (na tela) dando a volta no que estiver na frente.
func _rumo(alvo: Vector2, delta: float) -> Vector2:
	if antigo or not walkable.is_valid():
		return alvo - global_position
	_seguindo_rota = true
	var g := Iso.to_grid(global_position)
	if not walkable.call(global_position):
		# caiu dentro de uma pedra ou na água (empurrão, árvore que cresceu): sai pelo lado mais perto
		_solta = 0.25
		_rota = {}
		var s := Desvio.livre_perto(g)
		return (Iso.to_screen(s) - global_position) if s != Vector2.INF else alvo - global_position
	var b := Iso.to_grid(alvo)
	_direto_t -= delta
	if _direto_t <= 0.0:
		_direto_t = 0.12
		_direto = Desvio.reta(g, b)
	if _direto and _preso < 0.3:
		_rota = {}
		return alvo - global_position
	var agora := Time.get_ticks_msec()
	if (_rota.is_empty() or agora > int(_rota.ate) or (b.distance_to(_rota.alvo) > 1.5 and agora > int(_rota.ate) - 2100)) and Desvio.vez():
		_rota = Desvio.achar(g, b)
		_rota["alvo"] = b
		_rota["ate"] = agora + 2500
	if _rota.is_empty():
		return alvo - global_position      # espera a vez de buscar
	var pts: PackedVector2Array = _rota.pts
	while not pts.is_empty() and g.distance_to(pts[0]) < 0.3:
		pts.remove_at(0)
	_rota.pts = pts
	if pts.is_empty():
		if not _rota.chega:
			return Vector2.ZERO
		_rota = {}
		return alvo - global_position
	return Iso.to_screen(pts[0]) - global_position


## Quanto falta para dar o lugar por inalcançável: o caminho acaba longe demais do alvo.
func _sem_caminho(alvo: Vector2, serve: float) -> bool:
	return not _rota.is_empty() and not _rota.chega and (_rota.fim as Vector2).distance_to(Iso.to_grid(alvo)) > serve


## Quis andar e não saiu do lugar? Depois de um instante ela se solta e atravessa a quina.
func _conferir_passo(delta: float) -> void:
	var andou := global_position.distance_to(_onde_estava)
	_onde_estava = global_position
	if _seguindo_rota and andou < run_speed * delta * 0.2:
		_preso += delta
		if _preso > 0.5:
			_preso = 0.0
			_solta = 0.45
			_rota = {}
	else:
		_preso = maxf(0.0, _preso - delta * 0.5)
	_seguindo_rota = false
	_solta = maxf(0.0, _solta - delta)


## Reaparece ao lado do dono (longe demais, ou sem caminho até ele).
func _para_o_dono(centro: Node2D) -> void:
	var c: Vector2 = centro.global_position
	global_position = c
	for v: Vector2 in [Vector2(-60, 20), Vector2(60, 20), Vector2(0, 45), Vector2(-50, -30), Vector2(50, -30)]:
		if not walkable.is_valid() or walkable.call(c + v):
			global_position = c + v
			break
	foe = null
	_rota = {}
	_perdida = 0.0
	_preso = 0.0
	_onde_estava = global_position


func _separacao() -> Vector2:
	var push := Vector2.ZERO
	for o in _turma():
		if o == self or not is_instance_valid(o) or o.dead:
			continue
		var df: Vector2 = global_position - o.global_position
		var dl := df.length()
		if dl < 70.0:
			push += (df.normalized() if dl > 0.5 else Vector2(1, 0)) * (70.0 - dl) * 6.0
	return push


## Elementos que o golpe aplica no alvo (o morto-vivo não aplica nenhum).
func efeitos() -> Array:
	return els


## Golpes em sequência, como um monge: soco, chute, cabeçada (empurra), chute giratório (área),
## agarrar e morder (prende). Sempre com o efeito do elemento; de tempos em tempos fortalece o dono.
func _strike() -> void:
	_atk_cd = 0.7 if LOOK[els[0]].get("fast", false) else 0.9
	_combo += 1
	var pw := power()
	var tgt := foe
	var kind: String = ["Soco", "Chute", "Cabeçada", "Chute giratório", "Agarrar e morder"][_combo % 5]
	var afasta := _afasta_ok(tgt)
	if kind == "Cabeçada" and not afasta:
		kind = "Soco"  # no limite do alcance do dono não empurra
	# animação do golpe (mão, pé, cabeça) e o dano no instante do impacto
	play_action({"Soco": "punch", "Chute": "kick", "Cabeçada": "headbutt", "Chute giratório": "spin", "Agarrar e morder": "grab"}[kind], 0.5)
	await get_tree().create_timer(0.2).timeout
	if dead or not is_instance_valid(tgt) or tgt.dead:
		return
	match kind:
		"Chute giratório":
			SpellFx.ring(get_parent(), global_position, 1.6, color, 0.4)
			for m in _monsters():
				if Rules.gdist(global_position, m.global_position) <= 1.8:
					m.take_damage(Rules.roll(pw * 1.1, float(m.info.def)), self, false, els)
					for e in efeitos():
						if e != "vento" or afasta:
							m.apply_effect(e, pw, owner_p if e == "vento" else self, false, false, EMPURRAO)
		"Cabeçada":
			tgt.take_damage(Rules.roll(pw * 1.2, float(tgt.info.def)), self, false, els)
			tgt.apply_effect("vento", pw, self, false, false, EMPURRAO)  # empurrão
		"Agarrar e morder":
			tgt.take_damage(Rules.roll(pw * 1.3, float(tgt.info.def)), self, false, els)
			tgt.apply_effect("terra", pw, owner_p, true)  # preso nas garras: atordoado
		_:
			tgt.take_damage(Rules.roll(pw, float(tgt.info.def)), self, false, els)
			for e in efeitos():
				if e != "vento" or afasta:
					tgt.apply_effect(e, pw, owner_p if e == "vento" else self, false, false, EMPURRAO)
	if _combo % 5 >= 2:
		CombatText.add(global_position + Vector2(0, -105), kind, color.lightened(0.3))
	SpellFx.burst(get_parent(), tgt.global_position + Vector2(0, -36), 14, 80.0, 0.35, 0.06, color.lightened(0.5), color)
	# buff no dono: escudo pequeno do elemento
	if _buff_cd <= 0.0 and is_instance_valid(owner_p) and owner_p.get("shield_hp") != null:
		_buff_cd = 15.0
		# proteção pequena: nunca passa de 30% da vida do dono (antes crescia sem limite)
		owner_p.shield_hp = maxf(float(owner_p.shield_hp), minf(pw * 2.0, float(owner_p.max_hp) * 0.3))
		owner_p.shield_max = maxf(float(owner_p.shield_max), float(owner_p.shield_hp))
		owner_p.shield_t = maxf(float(owner_p.shield_t), 8.0)
		owner_p.shield_col = color
		CombatText.add(owner_p.global_position + Vector2(0, -110), "Proteção de %s" % display_name, color)


## Os monstros que as invocações deste dono podem atacar agora: na tela, ou bem perto dele quando não há tela.
## Conferir o mapa inteiro pesa (quase mil monstros): a lista vale por 0,2 s para todas elas.
static var _presas: Array = []
static var _presas_ate := 0
static var _presas_dono: Node2D


func _candidatos() -> Array:
	var agora := Time.get_ticks_msec()
	if agora >= _presas_ate or _presas_dono != owner_p:
		_presas_ate = agora + 200
		_presas_dono = owner_p
		_presas = _monsters().filter(func(m): return _ok(m) and _alcanca(m))
	return _presas.filter(func(m): return _ok(m))


func _alcanca(m: Node2D) -> bool:
	var vr := CharacterVisual.view_rect
	if int(_sem_rota.get(m, 0)) > Time.get_ticks_msec():
		return false
	return (vr.size.x > 0.0 and vr.has_point(m.global_position)) or Rules.gdist(owner_p.global_position, m.global_position) < 9.0


## Com menos monstros que invocações, todas batem juntas no mais perto (as almas do Ceifador se repartem por igual).
func _reparte_sempre() -> bool:
	return false


## Regra do dono do jogo (2026-12-23): cada uma pega o monstro mais perto DELA que nenhuma irmã pegou; se há menos
## monstros que invocações, não há distinção e todas vão no mais perto. Com um alvo bom ela não fica trocando.
func _escolher_alvo() -> Node2D:
	var presas := _candidatos()
	var luta := _presas_do_pvp(presas)
	if not luta.is_empty():
		presas = luta
	if presas.is_empty():
		return null
	var turma := _turma()
	var conta := {}
	if _reparte_sempre() or presas.size() >= turma.size():
		for o in turma:
			if o != self and _ok(o.foe):
				conta[o.foe] = int(conta.get(o.foe, 0)) + 1
	var melhor: Node2D = null
	var nota := 1e9
	for m in presas:
		var n := Rules.gdist(global_position, m.global_position) + 1000.0 * int(conta.get(m, 0)) - (1.5 if m == foe else 0.0)
		if n < nota:
			nota = n
			melhor = m
	return melhor


const LEMBRA := 4000      # ms em que a criatura que bateu no dono ainda conta como agressora


## Regra do dono do jogo (2026-12-25): com o PvP ligado, todas vão no jogador inimigo; só largam dele pela criatura que bater no dono.
## Devolve só os alvos permitidos agora, ou vazio quando não há adversário por perto.
func _presas_do_pvp(presas: Array) -> Array:
	var p := owner_p as Player
	if p == null or not p.pvp:
		return []
	var rivais := presas.filter(func(m): return m.is_in_group("alvos_pvp"))
	if rivais.is_empty():
		return []
	var agora := Time.get_ticks_msec()
	var bravas := []
	for nome: String in p.feriu_t.keys():
		if agora - int(p.feriu_t[nome]) > LEMBRA:
			p.feriu_t.erase(nome)
			continue
		var delas := presas.filter(func(m): return not m.is_in_group("alvos_pvp") and (str(m.display_name) == nome or str(m.info.get("name", "")) == nome))
		var no_dono := delas.filter(func(m): return m.foe == p)
		if no_dono.is_empty() and not delas.is_empty():      # no jogo do convidado a criatura não diz quem persegue: vale a mais perto do dono
			delas.sort_custom(func(a, b): return a.global_position.distance_squared_to(p.global_position) < b.global_position.distance_squared_to(p.global_position))
			no_dono = [delas[0]]
		bravas.append_array(no_dono)
	if not bravas.is_empty():
		return bravas
	return [p.foe] if rivais.has(p.foe) else rivais      # o adversário que o dono escolheu, se escolheu um


## Para onde correr de quem encostou (só o Mago Esqueleto foge). Zero = fica e luta.
func _foge() -> Vector2:
	return Vector2.ZERO


## Parada, fica de frente para o alvo; no meio de um golpe marcial, a direção é a do golpe.
func _encara() -> Node2D:
	return foe if golpe.is_empty() and _ok(foe) else null


## Mesma velocidade do dono agora (correndo ou andando, com bônus e lentidão). Parado e à toa, passeia mais devagar.
func _igualar_velocidade() -> void:
	var p := owner_p as Player
	if p == null:
		return
	run_speed = (p.run_speed if p.run_toggle else p.walk_speed) * (0.55 if p.debuffs.has("lento") else 1.0)
	if foe == null and not antigo and Rules.gdist(global_position, _centro().global_position) > 5.0:
		run_speed *= 1.35      # ficou para trás: aperta o passo até alcançar
	walk_speed = minf(run_speed, 120.0)


func _physics_process(delta: float) -> void:
	delta *= ritmo_x * NecroEstados.ritmo(self)
	if puppet:
		_t += delta
		if puppet_target != Vector2.ZERO:
			var to := puppet_target - global_position
			global_position = puppet_target if to.length() > 300.0 else global_position + to * minf(1.0, delta * 10.0)
		if LOOK[els[0]].float:
			visual.position.y = -10.0 + sin(_t * 2.5) * 4.0
		var spd := walk_speed * 2.0 if anim == "run" else (walk_speed if anim == "walk" else 0.0)
		visual.tick(delta, facing, anim, spd)
		return
	if dead or not is_instance_valid(owner_p):
		return
	_igualar_velocidade()
	if not golpe.is_empty():
		# no meio de um golpe: termina o movimento antes de pensar em outra coisa
		_t += delta
		_buff_cd -= delta
		_tick_empurrao(delta)
		_tick_golpe(delta)
		if mostrar_area:
			queue_redraw()
		move(Vector2.ZERO, false, delta)
		return
	_pausa -= delta
	_contra -= delta
	_tick_empurrao(delta)
	_t += delta
	_atk_cd -= delta
	_buff_cd -= delta
	if fmod(_t, 1.0) < delta:
		_recalc()
	if _hurt > 0.0:
		_hurt -= delta
		visual.modulate = Color(1, 0.5, 0.45).lerp(Color.WHITE, 1.0 - _hurt / 0.25)
	if LOOK[els[0]].float:
		visual.position.y = -10.0 + sin(_t * 2.5) * 4.0
	var centro := _centro()
	var od := Rules.gdist(global_position, centro.global_position)
	_conferir_passo(delta)
	if od > 20.0 or bool(owner_p.get("dead")) or _perdida > 1.5:
		_para_o_dono(centro)
	# o dono saiu andando e a luta ficou para trás: larga e vai atrás dele
	if od > 9.0 and _dono_anda > 0.0 and not antigo:
		_larga = true
	elif od < 5.0:
		_larga = false
	if _larga:
		foe = null
		_scan_t = 0.2
	_ver_dono()
	if not _ok(foe) or not (_alcanca(foe) or Rules.gdist(owner_p.global_position, foe.global_position) <= LEASH):
		foe = null
		_scan_t = minf(_scan_t, 0.1)
	if _ocupada > 0.0:
		_ocupada -= delta
		move(Vector2.ZERO, false, delta)
		return
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = randf_range(0.25, 0.35)
		if Settings.auto.get("summon_agressivo", true) or not _presas_do_pvp(_candidatos()).is_empty():
			foe = _escolher_alvo()
		elif foe == null:
			# passiva: só o que o dono está atacando ou quem bateu nela
			var of = owner_p.get("foe")
			foe = of if _ok(of) else (last_attacker if _ok(last_attacker) else null)
	var d := _foge()
	var running := d != Vector2.ZERO
	if running:
		pass      # quem luta de longe não deixa ninguém encostar
	elif foe != null:
		var dist := Rules.gdist(global_position, foe.global_position)
		var salta := estilo != "" and _fila.is_empty() and _pausa <= 0.0 and dist > 1.8 and dist < 3.4 and Rules.has_sight(global_position, foe.global_position)
		if dist > perto and not salta:
			d = _rumo(foe.global_position, delta)
			running = true
			if _sem_caminho(foe.global_position, perto + 0.7):
				if _sem_rota.size() > 30:
					_sem_rota.clear()
				_sem_rota[foe] = Time.get_ticks_msec() + 4000      # do outro lado da água, em cima da pedra: procura outro
				foe = null
				_rota = {}
				_scan_t = 0.0
				d = Vector2.ZERO
		elif estilo != "":
			facing = Iso.dir_from_vector(foe.global_position - global_position)
			if _pausa <= 0.0:
				if _fila.is_empty():
					_nova_sequencia(dist)
				dar_golpe(str(_fila.pop_front()), foe)
				if _fila.is_empty():
					_pausa = float(golpe.g.dur) + 0.3
		else:
			facing = Iso.dir_from_vector(foe.global_position - global_position)
			if _atk_cd <= 0.0:
				_strike()
				if _ocupada > 0.0:
					# o golpe acabou de começar: nada de passo agora, senão ele vira para o lado do passo e bate de costas
					move(Vector2.ZERO, false, delta)
					return
	else:
		var alvo := _posto_escolta(delta)
		if not antigo and walkable.is_valid() and not walkable.call(alvo):
			alvo = centro.global_position
		var to := alvo - global_position
		if to.length() > 14.0:
			d = _rumo(alvo, delta)
			if _sem_caminho(centro.global_position, 3.0) and od > 3.5:
				_perdida += delta
			else:
				_perdida = 0.0
			running = to.length() > 330.0 or _dono_anda > 0.0
	# luta puxando o inimigo para perto do alcance das magias do dono (sem colar nele)
	if foe != null and d == Vector2.ZERO and (_pausa > 0.0 or _atk_cd > 0.0):
		d = _isca()
	var sep := _separacao()
	if antigo:
		d += sep
	else:
		if d != Vector2.ZERO:
			d = d.normalized() * clampf(d.length(), 150.0, 400.0)
			sep = sep.limit_length(60.0 if not _rota.is_empty() else d.length() * 0.6)
		if sep != Vector2.ZERO and (not walkable.is_valid() or walkable.call(global_position + sep.normalized() * 22.0)):
			d += sep      # a irmã não empurra ninguém para dentro da pedra
	passinho = foe != null and not running
	voando = _solta > 0.0
	move(d, running, delta)
	voando = false
	passinho = false
