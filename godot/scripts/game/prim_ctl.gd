## Parte 2 de 2 de prim_ctl.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/game/prim_ctl_p1.gd"


## Lança Solar: pulsos de 1 s no feixe; ao fim, o ponto de impacto fica em chamas por 5 s.
func _tick_solar(delta: float) -> void:
	if solar.is_empty():
		return
	var a := Iso.to_grid(pl.global_position)
	var b := Iso.to_grid(solar.fim)
	var pulso := float(solar.pw) / 5.0
	solar.t = float(solar.t) - delta
	solar.tick = float(solar.tick) - delta
	if float(solar.tick) <= 0.0:
		solar.tick = 1.0
		for m in _mons():
			if _dist_linha(Iso.to_grid(m.global_position), a, b) <= 1.0:
				_dano(m, pulso, ["fogo", "lava"])
	if float(solar.t) <= 0.0:
		_zona("lanca", solar.fim, 2.5, 5.0, pulso, solar.s)
		solar = {}


## O tempo é o da cena (CataFx): ondas a partir de T0, lanças quando batem e o golpe final em X. O total de dano
## é o de sempre; só mudou de lugar: as ondas ficaram mais fracas e a diferença virou o golpe final.
func _tick_cata(delta: float) -> void:
	if cata.is_empty():
		return
	if not is_instance_valid(cata.palco):      # mudou de mapa: a cena acabou
		cata = {}
		return
	cata.t = float(cata.t) + delta
	var t := float(cata.t)
	var pos: Vector2 = cata.pos
	var pw := float(cata.pw)
	while not cata.lancas.is_empty() and float(cata.lancas[0].imp) <= t:
		var l: Dictionary = cata.lancas.pop_front()
		var els: Array = cata.lados[l.lado]
		for m in _perto(l.pos, 2.4):
			_dano(m, pw * 1.28, els)
			for e in els:
				m.apply_effect(e, pw, pl, false, false, 0.4)
	if int(cata.ondas) < 4 and t >= CataFx.T0 + 1.5 * int(cata.ondas):
		cata.ondas = int(cata.ondas) + 1
		for m in _perto(pos, CATA_RAIO):
			_dano(m, pw * 0.15, cata.lados[0] + cata.lados[1])
	if t >= CataFx.X:
		var todos: Array = cata.lados[0] + cata.lados[1]
		cata = {}
		for m in _perto(pos, CATA_RAIO):
			_dano(m, pw * 0.8, todos)


## Golpe em quem está marcado: dano extra e a marca guarda o total (também dos summons).
static func ruina_golpe(m: Node, n: int) -> int:
	var d: Dictionary = m.get_meta("ruina")
	var novo := int(n * 1.3)
	d["acc"] = int(d.acc) + novo
	d["n"] = int(d.get("n", 0)) + 1
	d["hit"] = Time.get_ticks_msec()
	return novo


func _explodir_ruina(m: Node2D, d: Dictionary) -> void:
	var pos := m.global_position
	var dano := float(int(d.acc)) + float(d.pw) * 4.0
	if is_instance_valid(m) and m.has_meta("ruina"):
		m.remove_meta("ruina")
	var par := pl.get_parent()
	FogoFx.ruina_bum(par, pos, FogoFx._tam(m), 3.5)
	SpellArt.shake(par, 7.0, 0.5)
	pl._msg("RUÍNA! %d" % int(dano), Color(1, 0.5, 0.2))
	for t in _perto(pos, 3.5):
		_dano(t, dano * (1.0 if t == m else 0.5), ["fogo", "lava"])


# ------------------------------------------------------------ colapso
func colapso_ativo() -> bool:
	return not colapso.is_empty()


func colapso_solta() -> void:
	if colapso.is_empty():
		return
	var t := clampf(float(colapso.t), 0.5, 10.0)
	var pw := float(colapso.pw)
	var s: Dictionary = colapso.s
	var carregou := float(colapso.t)
	colapso["solto"] = true       # o desenho da carga guarda este mesmo dicionário
	colapso = {}
	var raio := 3.0 + 0.9 * t
	var pos := pl.global_position
	VentoFx.colapso_solta(pl.get_parent(), pos, carregou, raio)
	pl.cds["prim:colapso"] = float(s.cd)
	pl.play_action("cast", 0.4)
	# o dano vem quando o dragão bate no chão
	get_tree().create_timer(VentoFx.MERGULHO).timeout.connect(func():
		if is_instance_valid(pl) and not pl.dead:
			_colapso_bate(pos, raio, t, pw, s.color))


func _colapso_bate(pos: Vector2, raio: float, t: float, pw: float, c: Color) -> void:
	pl._msg("COLAPSO! raio %.1f" % raio, c)
	var dano := pw * (1.0 + 0.7 * t)
	var par := pl.get_parent()
	var vistos := 0
	for m in _perto(pos, raio):
		if vistos < 10:      # em multidão, só os primeiros ganham folhas e salto
			VentoFx.bafo(par, m)
			vistos += 1
		_dano(m, dano, Array(Spellbook.elements_of(pl.classe)))
		m.cc_stun(1.0 + t * 0.15)


# ------------------------------------------------------------ hooks
## Mundo Parado: a magia lançada contra quem está dentro de um silêncio para no ar e não chega.
static func silenciado(pai: Node, de: Vector2, alvo: Node2D, cor: Color) -> bool:
	if not is_instance_valid(alvo) or not pai.is_inside_tree():
		return false
	for c in pai.get_tree().get_nodes_in_group("prim_morte"):
		for z in c.zonas:
			if str(z.tipo) == "silencio" and Rules.gdist(alvo.global_position, z.pos) <= float(z.raio):
				LuzFx.barrada(pai, de, alvo.global_position, z.pos, float(z.raio), cor)
				return true
	return false


## Chamado depois de cada magia que o jogador lança, seja qual for: enquanto os cristais durarem, cada uma
## solta junto uma leva de 12 projéteis (as levas se sobrepõem).
func ao_lancar(s: Dictionary, pw: float) -> void:
	if _abre_prismas:
		_abre_prismas = false
		return
	if prismas_t <= 0.0:
		return
	var perto: Array = _perto(pl.global_position, 10.0)
	if perto.is_empty():
		return
	var els: Array = s.els
	if pw <= 0.0:
		# magias sem número próprio (bênção, invocação...): vale a força de uma magia básica
		var basica := s.duplicate()
		basica["base"] = 45.0
		basica["perL"] = 6.0
		pw = pl.spell_power(basica)
	var alvos := []
	for i in 12:
		alvos.append(perto[(i * 5 + randi()) % perto.size()])
	var agora := Time.get_ticks_msec()
	levas = levas.filter(func(h): return agora - int(h) < 1500)
	levas.append(agora)
	LuzFx.leva(pl.get_parent(), pl, self, alvos, Spellbook.ELEMENTS[els[0]].cor, func(i: int):
		if is_instance_valid(alvos[i]):
			_dano(alvos[i], pw * 0.25, els))


func monstro_morreu(m: Node2D) -> void:
	if dominio_t > 0.0 and is_instance_valid(pl) and _g(pl.global_position, m.global_position) < 16.0:
		var es := {"pos": m.global_position + Vector2(0, -10), "t": 0.0}
		essencias.append(es)
		LuzFx.morte_po(pl.get_parent(), m)
		LuzFx.essencia(pl.get_parent(), pl, es)


func _tem_visual() -> bool:
	return not marcas.is_empty()


func _tick_essencias(delta: float) -> void:
	for e in essencias.duplicate():
		e.t = float(e.t) + delta
		if float(e.t) >= 2.0:
			var to: Vector2 = pl.global_position + Vector2(0, -30) - e.pos
			if to.length() < 14.0:
				pl.mp = minf(pl.max_mp, pl.mp + pl.max_mp * 0.04)
				CombatText.add(pl.global_position + Vector2(0, -120), "+mana", Color(0.6, 0.7, 1.0))
				e["fim"] = true
				essencias.erase(e)
			else:
				e.pos = e.pos + to.normalized() * 380.0 * delta


func _tick_marcas(delta: float) -> void:
	for m in marcas.duplicate():
		if not is_instance_valid(m) or not m.has_meta("ruina"):
			marcas.erase(m)
			continue
		var d: Dictionary = m.get_meta("ruina")
		d.t = float(d.t) - delta
		if float(d.t) <= 0.0 or m.dead:
			marcas.erase(m)
			_explodir_ruina(m, d)


func _tick_elos(delta: float) -> void:
	for e in elos.duplicate():
		var m: Node2D = e.m
		if not is_instance_valid(m):
			elos.erase(e)
			continue
		if pl.dead or _g(pl.global_position, m.global_position) > 18.0:
			e.fim = 3            # vínculo perdido: o coração se parte e a vida não volta
			elos.erase(e)
			continue
		if m.dead or float(e.t) >= float(e.dur):
			elos.erase(e)
			_explodir_coracao(m, e)
			continue
		e.t = float(e.t) + delta
		e.tick = float(e.tick) + delta
		if float(e.tick) >= 0.5:
			e.tick = 0.0
			var dreno := int(float(m.max_hp) / m.vida_mult * 0.025)
			m.take_damage(maxi(1, dreno), pl, false, ["gelo"])
			e.acc = float(e.acc) + float(dreno)
			if m.dead:
				continue


## O coração do Dízimo explode: a vida roubada volta para o mago; o alvo vivo congela e fica lento (chefe só
## fica lento, para não gastar a imunidade a controles dele) e o morto se parte em pedaços.
func _explodir_coracao(m: Node2D, e: Dictionary) -> void:
	var par := pl.get_parent()
	e.fim = 2 if m.dead else 1
	AguaFx.dizimo_fim(par, pl, m, e)
	if m.dead:
		# o corpo já virou pedaços; quem está nocauteado continua visível, para o Laço de Captura
		if m.nocaute_t <= 0.0:
			m.visual.modulate.a = 0.0
	elif m.fantoche():
		m.apply_effect("gelo", 0.0, pl, not m.boss)   # quem calcula é o anfitrião
	elif str(m.info.get("el", "")) != "gelo":
		m._slow_t = maxf(m._slow_t, 5.0)
		var congelou: bool = not m.boss and m.cc_stun(AguaFx.CONGELADO, "congelar")
		CombatText.add(m.global_position + Vector2(0, -100 * float(m.info.scale)), "Congelado" if congelou else "Lento", Color(0.7, 0.92, 1.0))
	var cura := float(e.acc)
	if cura <= 0.0:
		return
	get_tree().create_timer(AguaFx.CHEGA).timeout.connect(func():
		if is_instance_valid(pl) and not pl.dead:
			pl._heal(cura, e.cor)
			pl._msg("Dízimo: +%d vida" % int(cura), e.cor))


func _tick_ascensoes(delta: float) -> void:
	for a in ascensoes.duplicate():
		var sm: Node2D = a.sm
		if not is_instance_valid(sm) or sm.dead:
			ascensoes.erase(a)
			continue
		a.t = float(a.t) - delta
		a.cd = float(a.cd) - delta
		if float(a.cd) <= 0.0:
			a.cd = 1.2
			var alvos := _perto(sm.global_position, 9.0)
			if not alvos.is_empty():
				alvos.sort_custom(func(x, y): return _g(sm.global_position, x.global_position) < _g(sm.global_position, y.global_position))
				var m: Node2D = alvos[0]
				var golpe := Rules.roll(sm.power() * 2.4, float(m.info.def))
				var els: Array = sm.els
				FogoFx.arremesso(pl.get_parent(), sm, m, func():
					if is_instance_valid(m) and not m.dead and is_instance_valid(pl):
						m.take_damage(golpe, pl, false, els))
		if float(a.t) <= 0.0:
			sm.asc = false
			sm.visual.scale = a.esc
			ascensoes.erase(a)


func _tick_zonas(delta: float) -> void:
	for z in zonas.duplicate():
		z.t = float(z.t) + delta
		z.tick = float(z.tick) - delta
		var pos: Vector2 = z.pos
		var raio := float(z.raio)
		var pw := float(z.pw)
		match str(z.tipo):
			"silencio":
				for m in _perto(pos, raio):
					if float(z.t) < LuzFx.silencio_chega(_g(pos, m.global_position), raio):
						continue      # a onda ainda não chegou nele
					if m.silencio_t <= 0.0:
						LuzFx.calado(pl.get_parent(), m, func() -> bool: return m.silencio_t > 0.0, m._busy > 0.0)
					m.silencio_t = 0.4
					m._busy = 0.0
					m._buff_t = 0.0
			"ruptura":
				for m in _perto(pos, raio):
					m.lento_x = 0.06
					m.lento_t = 0.4
					if not z.passos.has(m.get_instance_id()):
						var quem: Node2D = m
						FogoFx.aquecer(pl.get_parent(), m, func() -> bool:
							return is_instance_valid(quem) and float(z.t) < float(z.dur) and _g(quem.global_position, pos) <= raio)
					var info: Dictionary = z.passos.get(m.get_instance_id(), {"p": m.global_position, "n": 0})
					if m.global_position.distance_to(info.p) >= 14.0:
						info.n = mini(int(info.n) + 1, 14)
						info.p = m.global_position
						FogoFx.passo(pl.get_parent(), m.global_position, info.n)
					z.passos[m.get_instance_id()] = info
				if float(z.tick) <= 0.0:
					z.tick = 0.5
					for m in _perto(pos, raio):
						var n: int = int(z.passos.get(m.get_instance_id(), {"n": 0}).n)
						m.take_damage(int(50.0 * pow(2.0, float(n))), pl, false, ["fogo", "lava"])
			"caos":
				if float(z.tick) <= 0.0:
					z.tick = 0.5
					for m in _perto(pos, raio):
						if m.caos_t > 0.0:
							continue      # cada estado dura até o fim antes do próximo sorteio
						var modo := randi() % 3      # 0 sem magia, 1 anda sem rumo, 2 direção invertida
						if modo == 0:
							m.silencio_t = 1.5
							m._busy = 0.0
						m.caos_modo = modo
						m.caos_t = 1.5
						VentoFx.caos_alvo(pl.get_parent(), m)
					# explosões medianas espalhadas pela área
					var onde := pos + Vector2.from_angle(randf() * TAU) * randf() * raio * 56.0
					VentoFx.caos_golpe(pl.get_parent(), pos, onde, z)
					for m in _perto(onde, 1.5):
						_dano(m, pw * 0.5, Array(Spellbook.elements_of(pl.classe)))
			"sing":
				for m in _perto(pos, raio):
					var to: Vector2 = pos - m.global_position
					if to.length() > 8.0:
						var np: Vector2 = m.global_position + to.normalized() * 120.0 * delta
						if not Actor.walkable.is_valid() or Actor.walkable.call(np):
							m.global_position = np
					m._root_t = 0.3  # a Singularidade prende sempre: é o princípio da magia
					# raízes seguram quem já chegou perto do núcleo
					if not z.passos.has(m.get_instance_id()) and (to.length() < 110.0 or float(z.t) > 3.2):
						z.passos[m.get_instance_id()] = true
						NaturezaFx.enlaca(pl.get_parent(), m, func() -> bool: return float(z.t) < float(z.dur))
			"lanca":
				if float(z.tick) <= 0.0:
					z.tick = 0.5
					for m in _perto(pos, raio):
						_dano(m, pw * 0.5, ["fogo", "lava"])
			"genese":
				if float(z.tick) <= 0.0:
					z.tick = 1.0
					var total := 0.0
					for m in _perto(pos, raio):
						if not m.boss:      # o chefe não fica preso: anda com as raízes agarradas, perdendo vida
							m.cc_root(1.4)
						if not z.passos.has(m.get_instance_id()):
							z.passos[m.get_instance_id()] = true
							var quem: Node2D = m
							NaturezaFx.genese_alvo(pl.get_parent(), pos, m, func() -> bool:
								return is_instance_valid(quem) and float(z.t) < float(z.dur) and _g(quem.global_position, pos) <= raio + 0.5)
						var dreno := int(float(m.max_hp) / m.vida_mult * 0.10)
						m.take_damage(maxi(1, dreno), pl, false, ["natureza"])
						total += float(dreno)
					if total > 0.0:
						var cura := minf(total * 0.5, pl.max_hp * 0.25)
						pl._heal(cura, Color(0.5, 1, 0.4))
						z.amigos = [pl]
						for rp in pl._allies(10.0):
							z.amigos.append(rp)
							pl._ally(rp, {"k": "heal", "n": int(cura)})
						for sm in pl.summons.values():
							if is_instance_valid(sm):
								sm.heal(cura)
								z.amigos.append(sm)
						for quem2 in z.amigos:
							NaturezaFx.curado(quem2, maxf(1.2, float(z.dur) - float(z.t)))
					else:
						z.amigos = []
		if float(z.t) >= float(z.dur):
			if str(z.tipo) == "sing":
				pl._msg("IMPLOSÃO!", z.cor)
				for m in _perto(pos, 3.6):
					_dano(m, pw * 6.0, ["terra", "natureza"])
			zonas.erase(z)


# ------------------------------------------------------------ tempo
func _physics_process(delta: float) -> void:
	if not is_instance_valid(pl):
		return
	_t += delta
	_tick_cata(delta)
	_tick_solar(delta)
	# voo: gasta mana e para quando acaba
	if pl.voando:
		pl.mp = maxf(0.0, pl.mp - 10.0 * delta)
		if pl.mp <= 0.0 or pl.dead:
			pousar()
		elif Nuvem.de(pl) == null:
			Nuvem.chamar(pl)      # mudou de mapa
	var alto := 0.0
	if pl.voando:
		alto = _telhado.passo(pl)
	var m := Nuvem.de(pl)
	if pl.voando and m != null:
		_base_y = m.SUBIDA
	_voo_y = lerpf(_voo_y, _base_y - alto if pl.voando else 0.0, minf(1.0, delta * 8.0))
	_telhado.camada(pl, _voo_y - _base_y - 44.0)      # voo_telhado conta com a altura da nuvem
	if pl.visual != null:
		pl.visual.position.y = float(pl.get_meta("assento")) if pl.has_meta("assento") else _voo_y      # assento: o Trono do Rei Morto
	if prismas_t > 0.0:
		prismas_t -= delta
		if prismas_t > 1.0 and not pl.dead and not LuzFx.cristais_vivos(self):
			LuzFx.cristais(pl.get_parent(), pl, self)      # mudou de mapa: os cristais nascem de novo
	if dominio_t > 0.0:
		dominio_t -= delta
	_tick_essencias(delta)
	_tick_marcas(delta)
	_tick_elos(delta)
	_tick_ascensoes(delta)
	_tick_zonas(delta)
	if not colapso.is_empty():
		colapso.t = float(colapso.t) + delta
		colapso.raio = 3.0 + 0.9 * clampf(float(colapso.t), 0.5, 10.0)
		if float(colapso.t) >= (5.0 if colapso.auto else 10.0):
			colapso_solta()
	# aceleração ancestral: recarga x5 e summons x10
	var acel: bool = pl.acel_t > 0.0
	if acel:
		pl.acel_t -= delta
		if pl.acel_t > 1.0 and not pl.dead and not VentoFx.acel_viva(pl):
			VentoFx.aceleracao(pl.get_parent(), pl, false)      # mudou de mapa: o vento nasce de novo
		for k in pl.cds:
			pl.cds[k] = maxf(0.0, float(pl.cds[k]) - 4.0 * delta)
	for sm in pl.summons.values():
		if is_instance_valid(sm):
			sm.ritmo_x = 10.0 if acel else 1.0
	if pl.eco_t > 0.0:
		pl.eco_t -= delta
		if pl.eco_t > 1.0 and not pl.dead and not AguaFx.eco_vivo(pl):
			AguaFx.eco(pl.get_parent(), pl)      # mudou de mapa: o reflexo nasce de novo
	_redesenho -= delta
	if _redesenho <= 0.0 and _tem_visual():
		_redesenho = 1.0 / 30.0
		queue_redraw()
