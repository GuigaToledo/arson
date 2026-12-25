## Parte 4 de 7 de player.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/character/player_p3.gd"


func beber() -> void:
	if sede >= 99.0 or _come_cd > 0.0:
		return
	if cantil <= 0:
		if _avisou_cantil <= 0.0:
			_avisou_cantil = 45.0
			CombatText.add(global_position + Vector2(0, -136), "Cantil vazio!", Color(1.0, 0.72, 0.45), true)
			Registro.add("aviso", "O cantil está vazio. Clique num poço, numa fonte ou na beira da água para encher.")
		return
	cantil -= 1
	sede = 100.0
	_come_cd = ComerFx.DURACAO
	ComerFx.tocar(self, "bebida")
	CombatText.add(global_position + Vector2(0, -136), "Hidratado!", Color(0.5, 0.8, 1.0), true)
	Registro.add("aviso", "Você bebeu do cantil e matou a sede. " + ("Restam %d goles." % cantil if cantil > 1 else "Resta 1 gole." if cantil == 1 else "Foi o último gole: encha num poço, numa fonte ou na beira da água."))
	save()


## Come um alimento do saque. Devolve falso se não tem ou não é comida.
func comer(id: String) -> bool:
	var s := Comida.segundos(id)
	if s <= 0 or not Posses.gastar(self, id, 1):
		return false
	saciedade = minf(Comida.MAXIMO, saciedade + s)
	_come_cd = ComerFx.DURACAO
	ComerFx.tocar(self, "comida")
	Vila.evento(self, "comer")
	CombatText.add(global_position + Vector2(0, -136), "Alimentado!", Color(1, 0.85, 0.5), true)
	Registro.add("aviso", "Você comeu: %s. Recupera vida e mana em dobro por %d min." % [Loot.nome(id), int(ceil(saciedade / 60.0))])
	save()
	return true


## Aos 10% de fome ou de sede o personagem cuida disso sozinho (parado ou não).
func _tick_fome(delta: float) -> void:
	_come_cd = maxf(0.0, _come_cd - delta)
	_avisou_cantil = maxf(0.0, _avisou_cantil - delta)
	sede = maxf(0.0, sede - delta * 100.0 / SEDE_SEG)
	if _come_cd > 0.0 or dead:
		return
	if sede <= 10.0 and (cantil > 0 or _avisou_cantil <= 0.0):
		beber()
	elif saciedade <= Comida.MAXIMO * 0.10:
		var id := melhor_comida()
		if id != "":
			comer(id)


# ------------------------------------------------------------ caído e reanimação
## Há outro jogador de pé no mundo para socorrer?
func _tem_socorro() -> bool:
	if "--teste-socorro" in OS.get_cmdline_user_args():
		return true
	var n := NetSync.inst
	if n == null or not n.enabled:
		return false
	for r in n.remotes.values():
		if is_instance_valid(r) and not r.dead:
			return true
	return false


## Onde acordar depois de morrer: na casa escolhida, senão no ponto inicial.
func ponto_de_volta(so_templo := false) -> Vector2:
	if not so_templo and casa != "" and HouseStore.tem(casa):
		for h in get_tree().get_nodes_in_group("casas"):
			if h.id == casa:
				return h.acordar
	return spawn_pos


func _respawn() -> void:
	anim = "idle"
	global_position = ponto_de_volta()
	reset_physics_interpolation()
	hp = max_hp
	mp = max_mp
	dead = false
	visual.modulate = Color.WHITE
	save()


func _morrer(src: String) -> void:
	MontariaDe.descer(self, false)
	dead = true
	hp = 0.0
	foe = null
	target = null
	var lost := 0 if _sem_perda else int(xp * Ajustes.geral("perda_morte"))      # para outro jogador não se perde nada
	_sem_perda = false
	xp -= lost
	level = Rules.level_for(xp)
	_apply_test_max()
	_recalc()
	CombatText.add(global_position + Vector2(0, -100), ("Morto por %s (-%d xp)" % [src, lost]) if lost > 0 else "Derrotado por %s" % src, Color(1, 0.3, 0.25), true)
	var tw := create_tween()
	tw.tween_property(visual, "modulate", Color(0.2, 0.2, 0.2, 0.0), 1.0)
	tw.tween_interval(1.6)
	tw.tween_callback(_respawn)


## Perto de um aliado caído: segurar F (ou o botão) por 3 segundos reanima.
func _tick_reanimar(delta: float) -> void:
	_rev_espera -= delta
	var alvo: Node2D = null
	var perto := REVIVER_ALCANCE
	if NetSync.inst and NetSync.inst.enabled and _rev_espera <= 0.0:
		for r in NetSync.inst.remotes.values():
			if is_instance_valid(r) and r.caido > 0:
				var d := Rules.gdist(global_position, r.global_position)
				if d <= perto:
					perto = d
					alvo = r
	if alvo != rev_alvo:
		rev_prog = 0.0
	rev_alvo = alvo
	var segurando := rev_segura or (not Foco.prende() and Teclas.segura("amigo") and get_viewport().gui_get_focus_owner() == null)
	if rev_alvo == null or not segurando:
		rev_prog = 0.0
		return
	rev_prog += delta
	if rev_prog >= REVIVER_TEMPO:
		NetSync.inst.send({"t": "ally", "k": "rev", "to": rev_alvo.uid, "de": display_name})
		CombatText.add(rev_alvo.global_position + Vector2(0, -100), "Reanimado!", Color(0.6, 1.0, 0.6), true)
		rev_prog = 0.0
		rev_alvo = null
		_rev_espera = 2.0


func _direcao_entrada() -> Vector2:
	var d := Vector2.ZERO
	if Foco.prende():
		return d
	if get_viewport().gui_get_focus_owner() == null:
		var setas := not Foco.ativo()      # com uma janela aberta as setas movem o foco dela
		if Teclas.segura("esquerda") or (setas and Input.is_physical_key_pressed(KEY_LEFT)): d.x -= 1
		if Teclas.segura("direita") or (setas and Input.is_physical_key_pressed(KEY_RIGHT)): d.x += 1
		if Teclas.segura("cima") or (setas and Input.is_physical_key_pressed(KEY_UP)): d.y -= 1
		if Teclas.segura("baixo") or (setas and Input.is_physical_key_pressed(KEY_DOWN)): d.y += 1
	if joy.length() > 0.15:
		d = joy
	return d


# ------------------------------------------------------------ alvo e ataques
## É um boneco de treino?
func _boneco(m: Node2D) -> bool:
	return m is Monster and bool(m.info.get("dummy", false))


## A magia já com a variante escolhida (mana, recarga, alcance e área).
func magia_variada(id: String) -> Dictionary:
	return Variantes.aplicar(Spells.get_spell(id, classe), variante_de(id))


func _tick_retorno(delta: float) -> void:
	if ret_t <= 0.0:
		return
	if velocity.length() > 1.0 or target != null or _direcao_entrada() != Vector2.ZERO:
		cancelar_retorno("Retorno cancelado: você andou")
		return
	ret_t -= delta
	if is_instance_valid(_ret_anel):
		_ret_anel.progresso = 1.0 - ret_t / RET_TEMPO
	if ret_t > 0.0:
		return
	ret_t = 0.0
	if is_instance_valid(_ret_anel):
		_ret_anel.queue_free()
	var col: Color = cor_classe()
	SpellFx.level_up(get_parent(), global_position, col)
	foe = null
	global_position = ponto_de_volta(_ret_templo)
	reset_physics_interpolation()
	if camera:
		camera.reset_smoothing()
	# as invocações vêm junto
	var i := 0
	for sm in summons.values():
		if is_instance_valid(sm) and not sm.dead:
			sm.global_position = global_position + Vector2(-40 + 80 * (i % 2), 14 + 14 * i)
			i += 1
	SpellFx.level_up(get_parent(), global_position, col)
	save()


## Invocação automática: se a invocação está na barra e não está viva (ou morreu), invoca de novo.
## Mantém até MAX_SUMMONS vivas (nunca troca uma viva por outra da barra).
func _auto_summon() -> void:
	if vocacao == "necromancer":
		load("res://scripts/game/necromante.gd").automatico(self)
		return
	var ids := []
	for id in bar:
		var s := Spells.get_spell(str(id), classe)
		if not s.is_empty() and s.type == "summon" and spell_unlocked(str(id)):
			ids.append(str(id))
	var vivas := 0
	for sm in summons.values():
		if is_instance_valid(sm) and not sm.dead:
			vivas += 1
	if vivas >= MAX_SUMMONS:
		return
	for id in ids:
		var s2 := Spells.get_spell(id, classe)
		var key := _summon_key(id, s2)
		var cur = summons.get(key)
		if cur != null and is_instance_valid(cur) and not cur.dead:
			continue
		if recarga(id) > 0.0 or mp < float(s2.mana):
			continue
		cast_spell(id)
		return


## Estados da Luz e do escudo (contagem e efeitos por segundo).
func _tick_states(delta: float) -> void:
	if shield_t > 0.0:
		shield_t -= delta
		if shield_t <= 0.0:
			shield_hp = 0.0
			shield_boom = 0.0
			shield_prim = false
	if hot_t > 0.0:
		hot_t -= delta
		var ganho := minf(maxf(0.0, max_hp - hp), max_hp * 0.05 * delta)
		if ganho > 0.0:
			hp += ganho
			Medidor.cura_continua(ganho)
	if spirit_t > 0.0:
		spirit_t -= delta
		_spirit_acc += delta
		if _spirit_acc >= 2.0:
			_spirit_acc = 0.0
			# cura leve em quem tiver menos vida (você ou uma invocação)
			var low: Node2D = self
			var lf := hp / max_hp
			for sm in summons.values():
				if is_instance_valid(sm) and not sm.dead and sm.hp / sm.max_hp < lf:
					low = sm
					lf = sm.hp / sm.max_hp
			var low_rp: Node2D = null
			for rp in _allies(8.0):
				if rp.hp_pct / 100.0 < lf:
					low_rp = rp
					lf = rp.hp_pct / 100.0
			if low_rp != null:
				_ally(low_rp, {"k": "heal", "n": int(max_hp * 0.04 + 4)})
			elif low == self and hp < max_hp:
				_heal(max_hp * 0.04 + 4, Color(1, 0.95, 0.6))
			elif low != self:
				low.heal(low.max_hp * 0.05 + 4)
	if buff_t > 0.0:
		buff_t -= delta
	if immortal_t > 0.0:
		immortal_t -= delta
	pacto_t = maxf(0.0, pacto_t - delta)
	casulo_t = maxf(0.0, casulo_t - delta)
	if not nbuf.is_empty():
		NecroEstados.passa(self, delta)
	if vocacao == "necromancer":
		_noite_ver -= delta
		if _noite_ver <= 0.0:
			_noite_ver = 1.0
			load("res://scripts/game/necro_golpes4.gd").anoitece(self)
	if _aura:
		_aura.shield = shield_hp > 0.0 and not (shield_els.has("morte") and not shield_prim)
		_aura.force = shield_hp / maxf(1.0, shield_max)
		_aura.shield_col = shield_col
		_aura.shield_els = shield_els
		_aura.spirit = spirit_t > 0.0
		preload("res://scripts/world/luz_fx.gd").espirito_estado(self, spirit_t > 0.0 and not dead)
		preload("res://scripts/world/luz_fx.gd").bencao_estado(self, hot_t > 0.0 and not dead, hot_t / 60.0)
		# Escudo Primordial: a armadura do Guardião fica no lugar das cúpulas dos elementos
		preload("res://scripts/world/guardiao_fx.gd").estado(self, visual, shield_prim and shield_hp > 0.0 and not dead, shield_hp / maxf(1.0, shield_max), shield_els)
		var comum := shield_hp > 0.0 and not shield_prim
		preload("res://scripts/world/necro_magias_fx.gd").escudo_estado(self, comum and shield_els.has("morte") and not dead, shield_hp / maxf(1.0, shield_max))
		# Escudo de Chamas: cúpula enquanto durar, explosão quando acaba
		preload("res://scripts/world/fogo_fx.gd").escudo_estado(self, comum and shield_els.has("fogo") and not dead)
		preload("res://scripts/world/lava_fx.gd").escudo_estado(self, comum and shield_els.has("lava") and not shield_els.has("fogo") and not dead)
		preload("res://scripts/world/agua_fx.gd").escudo_estado(self, comum and shield_els.has("agua") and not dead)
		preload("res://scripts/world/gelo_fx.gd").escudo_estado(self, comum and shield_els.has("gelo") and not shield_els.has("agua") and not dead)
		preload("res://scripts/world/vento_fx.gd").escudo_estado(self, comum and shield_els.has("vento") and not dead)
		preload("res://scripts/world/raio_fx.gd").escudo_estado(self, comum and shield_els.has("raio") and not shield_els.has("vento") and not dead)
		preload("res://scripts/world/terra_fx.gd").escudo_estado(self, comum and shield_els.has("terra") and not shield_els.has("natureza") and not dead, shield_hp)
		preload("res://scripts/world/casca_fx.gd").escudo_estado(self, visual, comum and shield_els.has("natureza") and not dead)
		_aura.immortal = immortal_t > 0.0 and not photo_mode
		_aura.wing_cols = [Spellbook.ELEMENTS[elem_a()].cor, Spellbook.ELEMENTS[elem_b()].cor]
		_aura.hot = hot_t > 0.0
	visual.modulate.a = 0.35 if invis else 1.0


func use_pot(kind: String) -> void:
	if dead or _pot_cd > 0.0:
		return
	if kind == "hp":
		if hp_pot <= 0 and not Settings.auto.infinitas:
			_msg("Sem poções de vida")
			return
		if not Settings.auto.infinitas:
			hp_pot -= 1
		Vila.evento(self, "pocao")
		var v := 90 + 3 * level
		hp = minf(max_hp, hp + v)
		CombatText.add(global_position + Vector2(0, -92), "+%d" % v, Color(0.4, 1, 0.5))
		Medidor.cura(v)
		SpellFx.heal(get_parent(), global_position)
	else:
		if mp_pot <= 0 and not Settings.auto.infinitas:
			_msg("Sem poções de mana")
			return
		if not Settings.auto.infinitas:
			mp_pot -= 1
		Vila.evento(self, "pocao")
		var v2 := 60 + 3 * level
		mp = minf(max_mp, mp + v2)
		CombatText.add(global_position + Vector2(0, -92), "+%d mana" % v2, Color(0.45, 0.65, 1))
	_pot_cd = 1.0


func _auto_attack(delta: float) -> void:
	_atk_cd -= delta
	if not _alive_foe():
		foe = null
		return
	var dist := Rules.gdist(global_position, foe.global_position)
	if dist > (40.0 if bool(Settings.auto.get("perseguir", false)) else 12.0):
		foe = null
		return
	if Settings.auto.ataque and not _ataques(dist).is_empty():
		return                         # há magia pronta: o golpe simples só atrasaria ela
	if _atk_cd > 0.0 or _action_time > 0.0 or ret_t > 0.0 or (Rules.is_safe(global_position) and not _boneco(foe)) or dist > ATTACK_RANGE:
		return
	_atk_cd = 1.2
	facing = Iso.dir_from_vector(foe.global_position - global_position)
	play_action("cast", 0.35)
	var tgt := foe
	if _boneco(foe):
		Vila.evento(self, "boneco")
	# ataque básico com a cara do elemento (bola de fogo pequena, espinho, jato...), sem bola de luz
	var ea := elem_a()
	var de := global_position
	if vocacao == "necromancer":      # lasca de osso
		ea = "lasca"
		de = staff_tip()
	var estagio_proj := EstagioFx.estagio(elem_level(ea))
	SpellArt.projectile(get_parent(), de, tgt, ea, false, [ea], func():
		if is_instance_valid(tgt) and not tgt.dead:
			var ml := float(elem_level(elem_a()))
			tgt.take_damage(Rules.roll((9.0 + 1.3 * ml + float(gear().get("ataque", 0))) * Ajustes.classe(classe, "dano") * (1.0 + 0.02 * ml) * (1.25 if buff_t > 0.0 else 1.0), float(tgt.info.def)), self, false, [ea]), 0.0, estagio_proj)


## No ataque automático, as magias primordiais da barra entram quando há inimigo por perto.
func _auto_prim() -> bool:
	var dd := Rules.gdist(global_position, foe.global_position)
	var lista := bar.filter(func(q): return str(q).begins_with("prim:"))
	var peso := {}
	for q in lista:                    # primeiro o que fortalece, depois a que mais fere este monstro
		var i := Sabio.FORTALECE.find(str(q))
		peso[q] = 1.0e30 - i if i >= 0 else _valor_magia(str(q), Spells.get_spell(str(q), classe), _sabio_vizinhos())
	lista.sort_custom(func(a, b): return peso[a] > peso[b])
	var acaba: bool = not foe.boss and _sabio_vizinhos() == 1 and _acaba_facil(dd)
	for casa in lista:
		var id := str(casa)
		if acaba and not recarga(id) > 0.0:
			return false               # uma magia comum já derruba este: guarda as grandes
		if not id.begins_with("prim:") or ["prim:fenda", "prim:voar", "prim:dragao", "prim:coruja", "prim:transposicao"].has(id) or not spell_unlocked(id):
			continue
		var s := Spells.get_spell(id, classe)
		if recarga(id) > 0.0 or mp < float(s.mana) or dd > 9.0:
			continue
		if id == "prim:colapso" and prim != null and is_instance_valid(prim) and prim.colapso_ativo():
			continue
		if id == "prim:escudo" and shield_hp > 0.0:
			continue
		if id == "prim:ascensao" and summons.is_empty():
			continue
		if NecroGolpes.PRIMS.has(id) and not load("res://scripts/game/necro_prim.gd").vale(self, id):
			continue
		auto_cast = true
		var foi := lancar_auto(id)
		auto_cast = false
		if foi:
			return true
	return false


## Magias que a automação tentou e não saíram: ficam de fora por uns segundos.
var _falhou := {}


## Lança pela automação e diz se a magia saiu mesmo. Antes, uma magia que não saía (sem alvo,
## condição não atendida) era tentada de novo para sempre e travava todas as outras.
func lancar_auto(id: String) -> bool:
	if Time.get_ticks_msec() < int(_falhou.get(id, 0)):
		return false
	if recarga(id) > 0.0:
		return false              # só esperando a vez: não conta como falha
	var antes := float(cds.get(id, 0.0))
	cast_spell(id)
	if float(cds.get(id, 0.0)) > antes:
		_sabio_ultimo[id] = [foe.get_instance_id() if _alive_foe() else 0, Time.get_ticks_msec()]
		return true
	_falhou[id] = Time.get_ticks_msec() + 3000
	return false


## Grande Sábio: quantos inimigos vivos estão juntos do alvo (1 a 5), para pesar magias de área, cone e linha.
func _sabio_vizinhos() -> int:
	if not _alive_foe():
		return 1
	var n := 0
	for m in _monsters():
		if not m.dead and Rules.gdist(foe.global_position, m.global_position) <= 3.0:
			n += 1
	return clampi(n, 1, 5)


var _sabio_cc := {}


## Grande Sábio: um controle (prender, congelar, atordoar, enraizar) no alvo mais perigoso por perto.
## Respeita mana, recarga e alcance; pula o controle que o elemento do monstro ignora (docs/magias.md).
func _sabio_controle() -> bool:
	var alvo = null
	var mx := 0.0
	for m in _monsters():
		if m.dead or _boneco(m) or Rules.is_safe(m.global_position) or not on_screen(m):
			continue
		if Rules.gdist(global_position, m.global_position) > 7.5:
			continue
		var a := Sabio.ameaca(m)
		if a > mx:
			mx = a
			alvo = m
	if alvo == null:
		return false
	var agora := Time.get_ticks_msec()
	if agora < int(_sabio_cc.get(alvo.get_instance_id(), 0)):
		return false
	var el := str(alvo.info.get("el", ""))
	var dd := Rules.gdist(global_position, alvo.global_position)
	for casa in bar:
		var id := str(casa)
		var s := magia_variada(id)
		if s.is_empty() or str(s.type) != "cc" or not spell_unlocked(id):
			continue
		if recarga(id) > 0.0 or mp < float(s.mana) or dd > float(s.get("range", 7.0)) + 0.3:
			continue
		if el != "" and (s.get("els", []) as Array).has(el) and ["fogo", "agua", "gelo", "raio"].has(el):
			continue
		var antes = foe
		foe = alvo
		if lancar_auto(id):
			_sabio_cc[alvo.get_instance_id()] = agora + 9000
			return true
		foe = antes
	return false


## Dano que o Grande Sábio espera da magia neste monstro: a força dela, o quanto ela rende, a fraqueza ou resistência do alvo e
## quantos inimigos estão juntos. A que continua queimando o mesmo alvo vale menos até o fogo dela acabar.
func _valor_magia(id: String, s: Dictionary, vizinhos: int) -> float:
	var v := spell_power(s) * Variantes.dano(variante_de(id)) * Sabio.rende(id, ["area", "cone", "line"].has(str(s.type)), vizinhos)
	if _alive_foe():
		v *= Rules.elem_mult(foe.info, s.get("els", []))
		var u: Array = _sabio_ultimo.get(id, [])
		var fica := Sabio.fica(id)
		if fica > 3.0 and not u.is_empty() and u[0] == foe.get_instance_id():
			v *= clampf((Time.get_ticks_msec() - int(u[1])) / 1000.0 / fica, 0.35, 1.0)
	return v


var _sabio_ultimo := {}            # magia -> [monstro, quando]


## Alguma magia comum pronta já derruba o alvo?
func _acaba_facil(dd: float) -> bool:
	var vida := float(foe.hp)
	return _ataques(dd).any(func(x): return mp >= x.mana and x.forca * 0.75 > vida)


## Magias de ataque da barra prontas e ao alcance: [{id, tipo, forca, mana, recarga}].
## "folga" aceita as que ficam prontas dentro desse tempo.
func _ataques(dd: float, folga := 0.0) -> Array:
	var res := []
	var vizinhos := _sabio_vizinhos()
	for casa in bar:
		var id := str(casa)
		var s := magia_variada(id)
		if s.is_empty() or not Spells.is_attack(s) or not spell_unlocked(id):
			continue
		if id.begins_with("necro:") and not (load("res://scripts/game/necro_golpes2.gd").vale_atacar(self, id, s) and load("res://scripts/game/necro_golpes3.gd").vale_atacar(self, id, s) and load("res://scripts/game/necro_golpes4.gd").vale_atacar(self, id, s)):
			continue
		var falta := float(cds.get(id, 0.0)) if folga > 0.0 else recarga(id)
		if falta > folga or dd > float(s.get("range", 7.0)) + 0.3 or Time.get_ticks_msec() < int(_falhou.get(id, 0)):
			continue
		res.append({"id": id, "tipo": str(s.type), "mana": float(s.mana), "recarga": falta,
			"forca": _valor_magia(id, s, vizinhos), "cd": float(s.cd)})
	return res


## Mana da magia pronta mais forte (0 se não há nenhuma).
func mana_do_melhor(dd: float) -> float:
	var melhor := {}
	for x in _ataques(dd):
		var valor: float = x.forca * (float(combo.dano) if combo_vale(x.id) else 1.0)
		if melhor.is_empty() or valor > melhor.valor:
			melhor = {"valor": valor, "mana": x.mana}
	return float(melhor.get("mana", 0.0))


## O que o ataque automático lança agora ("" = nada). Primeiro fecha um combo; senão prepara o
## melhor combo que a mana paga inteiro; senão, a magia mais forte que a mana permitir.
func escolher_ataque(dd: float) -> String:
	var pagas := _ataques(dd).filter(func(x): return mp >= x.mana)
	if pagas.is_empty():
		return ""
	var melhor := ""
	var valor := 0.0
	# 1) combo pronto: a magia que aproveita o bônus
	for x in pagas:
		if combo_vale(x.id) and x.forca * float(combo.dano) > valor:
			valor = x.forca * float(combo.dano)
			melhor = x.id
	if melhor != "":
		return melhor
	# o alvo cai com qualquer uma destas: usa a que volta mais rápido e guarda as fortes para o próximo
	if _alive_foe() and _sabio_vizinhos() == 1:
		var bastam := pagas.filter(func(x): return x.forca * 0.75 > float(foe.hp))
		if bastam.size() > 1:
			bastam.sort_custom(func(a, b): return a.cd < b.cd)
			return bastam[0].id
	# 2) começar um combo: quem prepara + quem aproveita (pronta já ou logo em seguida); só se render mais que as duas melhores soltas
	var duas := pagas.map(func(x): return x.forca)
	duas.sort()
	valor = duas[-1] + (duas[-2] if duas.size() > 1 else 0.0)
	if combo_t <= 0.0:
		var depois := _ataques(dd, 2.0)
		for p in pagas:
			if not Combos.LISTA.has(p.tipo):
				continue
			var c: Dictionary = Combos.dados(p.tipo)
			for q in depois:
				if q.id == p.id or not (c.alvo as Array).has(q.tipo) or mp < p.mana + q.mana:
					continue
				var soma: float = p.forca + q.forca * float(c.dano)
				if soma > valor:
					valor = soma
					melhor = p.id
		if melhor != "":
			return melhor
	valor = 0.0
	# 3) o maior dano que a mana paga; com um combo esperando, evita trocá-lo por outro
	var sem_trocar := pagas.filter(func(x): return combo_t <= 0.0 or not Combos.LISTA.has(x.tipo))
	for x in (sem_trocar if not sem_trocar.is_empty() else pagas):
		if x.forca > valor:
			valor = x.forca
			melhor = x.id
	return melhor


## A cura pronta que deixa a vida mais perto de cheia; se mais de uma enche, a que gasta menos mana. "" = nenhuma.
## livro: procura em todas as liberadas; senão, só nas da barra.
func melhor_cura(livro := false) -> String:
	var falta := max_hp - hp
	var ids := bar.duplicate()
	if livro:
		ids.append_array(["necro:gole"] if vocacao == "necromancer" else ["luz:1", "luz:3", "luz:4"])
	var melhor := ""
	var sobra := INF
	var custo := INF
	for casa in ids:
		var id := str(casa)
		var s := magia_variada(id)
		if s.is_empty() or not ["heal", "chainheal"].has(str(s.type)) or not spell_unlocked(id) or recarga(id) > 0.0 or mp < float(s.mana):
			continue
		var v := spell_power(s) * (1.55 if s.type == "chainheal" else 0.87)      # a corrente volta e cura de novo
		var fica := maxf(0.0, falta - v)
		if fica < sobra - 0.5 or (absf(fica - sobra) <= 0.5 and float(s.mana) < custo):
			sobra = fica
			custo = float(s.mana)
			melhor = id
	return melhor


## Ataque automático: usa todas as magias de Luz liberadas (estejam ou não na barra).
## Bênção, espírito e aura são renovados quando acabam; as curas entram quando alguém está
## ferido; o Retorno da Luz devolve o dano e limpa o veneno; a Ascensão vai quando há luta. Devolve true se lançou.
func _auto_luz() -> bool:
	var A := Settings.auto
	var vida := hp * 100.0 / max_hp
	var limite := float(A.get("cura_pct", 60))
	var lutando := _alive_foe()
	var ferido_perto := false
	for sm in summons.values():
		if is_instance_valid(sm) and not sm.dead and sm.hp < sm.max_hp * 0.7:
			ferido_perto = true
	for rp in _allies(8.0):
		if rp.hp_pct < 70:
			ferido_perto = true
	var querer: Array = []
	if debuffs.has("veneno") or debuffs.has("atordoado") or dano_recente() > max_hp * 0.3:
		querer.append(7)  # Retorno da Luz
	if vida <= 25.0:
		querer.append_array([8, 7])  # aperto: imortalidade ou devolver o dano
	if vida <= limite:
		var cura := melhor_cura(true)
		if cura != "" and lancar_auto(cura):
			return true
	elif ferido_perto:
		querer.append(3)
	# renovar o que acabou
	if hot_t <= 0.5:
		querer.append(2)
	if buff_t <= 0.5:
		querer.append(6)
	if spirit_t <= 0.5:
		querer.append(5)
	if lutando and immortal_t <= 0.0:
		querer.append(8)
	if vocacao == "necromancer":      # as bênçãos dele são de game/necromante.gd
		return false
	for n in querer:
		var id := "luz:%d" % n
		var s := magia_variada(id)
		if s.is_empty() or not spell_unlocked(id) or recarga(id) > 0.0:
			continue
		if n == 7 and immortal_t > 0.0:
			continue
		if mp < float(s.mana):
			if A.pocao_mana and _pot_cd <= 0.0:
				use_pot("mp")
			if mp < float(s.mana):
				continue
		var antes := float(cds.get(id, 0.0))
		cast_spell(id)
		if float(cds.get(id, 0.0)) > antes:
			return true
	return false
