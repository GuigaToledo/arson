## Parte 3 de 7 de player.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/character/player_p2.gd"


## Quantas invocações o Mago mantém ao mesmo tempo (quaisquer duas: dois elementos, ou uma fundida + uma separada).
const MAX_SUMMONS := 2


## Chave da invocação no dicionário: o elemento, ou "fus:<pilar>" para a fundida de cada pilar.
func _summon_key(id: String, s: Dictionary) -> String:
	if id.begins_with("fus:"):
		var pil := id.get_slice("@", 1) if id.contains("@") else str(classe)
		return "fus:" + pil
	return str(s.els[0])


## Invoca (ou cura, se já estiver viva). Até MAX_SUMMONS ao mesmo tempo, de quaisquer elementos: ao invocar
## a terceira, a mais antiga é dispensada.
func _summon(id: String, s: Dictionary) -> bool:
	var key := _summon_key(id, s)
	for k in summons.keys():
		var other = summons[k]
		if not is_instance_valid(other) or other.dead or k == key:
			if is_instance_valid(other):
				other.queue_free()
			summons.erase(k)
	while summons.size() >= MAX_SUMMONS:
		var velho = summons.keys()[0]
		if is_instance_valid(summons[velho]):
			summons[velho].queue_free()
		summons.erase(velho)
	var sm := Summon.make(self, s.els, id.begins_with("fus:"), str(s.nome))
	sm.position = global_position + Vector2(-50, 24)
	get_parent().add_child(sm)
	sm.set_meta("magia", id)
	summons[key] = sm
	summons_volta.erase(key)
	SpellArt.MagiaFx.area(get_parent(), sm.position, 84.0 if id.begins_with("fus:") else 66.0, s.els)
	_msg("%s invocado!" % sm.display_name, s.color)
	return true


## Outros jogadores vivos a até r quadrados.
func _allies(r: float) -> Array:
	return get_tree().get_nodes_in_group("remote_players").filter(func(rp): return not rp.dead and Rules.gdist(global_position, rp.global_position) <= r)


const LuzFx := preload("res://scripts/world/luz_fx.gd")
const NecroFx := preload("res://scripts/world/necro_fx.gd")


## Retorno da Luz: devolve o dano levado nos últimos segundos e tira veneno e atordoamento.
func _retorno_da_luz(col: Color) -> void:
	var envenenado := debuffs.has("veneno")
	var volta := dano_recente()
	debuffs.erase("veneno")
	debuffs.erase("atordoado")
	_dano_rec.clear()
	LuzFx.lotus(get_parent(), global_position, self, envenenado)
	if volta > 0:
		_heal(volta, Color(0.7, 1.0, 0.9))
	_msg("Retorno da Luz: o dano recente voltou", col)


## Manda uma magia de Luz para um amigo (pela rede) e mostra o brilho nele.
func _ally(rp: Node2D, e: Dictionary) -> void:
	if str(e.get("k", "")) == "heal":
		LuzFx.fio(get_parent(), global_position, rp.global_position)
		LuzFx.cura(get_parent(), rp.global_position, rp)
		Medidor.cura(int(e.get("n", 0)))
	else:
		SpellFx.heal(get_parent(), rp.global_position)
	if NetSync.inst:
		e["t"] = "ally"
		e["to"] = rp.uid
		e["de"] = display_name
		NetSync.inst.send(e)


func _monsters() -> Array:
	return get_tree().get_nodes_in_group("monsters").filter(func(m): return not m.dead)


func _nearest_to(p: Vector2, r_tiles: float, skip: Dictionary) -> Node2D:
	var best: Node2D = null
	var bd := r_tiles
	var vr := view_world_rect().grow(-12.0)
	for m in _monsters():
		if skip.has(m) or not vr.has_point(m.global_position + Vector2(0, -24)):
			continue
		var d := Rules.gdist(p, m.global_position)
		if d <= bd:
			bd = d
			best = m
	return best


## Projétil de alvo único num monstro.
## Dano de cone ou linha saindo de "de" na direção "gd" (grade).
func _dano_reto(s: Dictionary, de: Vector2, gd: Vector2, pw: float, els: Array, hard: bool) -> void:
	for m in _monsters():
		var v := Iso.to_grid(m.global_position) - Iso.to_grid(de)
		var hit := false
		if s.type == "cone":
			hit = v.length() <= float(s.range) + 0.3 and (v.length() < 0.7 or absf(v.angle_to(gd)) <= float(s.ang) + 0.15)
		else:
			var along := v.dot(gd)
			hit = along >= -0.3 and along <= float(s.range) + 0.3 and absf(v.cross(gd)) <= 0.9
		if hit:
			m.take_damage(Rules.roll(pw, float(m.info.def)), self, false, els)
			for e in els:
				m.apply_effect(e, pw, self, hard)


## Pedrada de Terra: o dano de um golpe, repartido pelas pedras que batem.
func _pedrada(tgt: Node2D, pw: float, els: Array, big: bool) -> void:
	var fx := preload("res://scripts/world/terra_fx.gd")
	fx.pedrada(get_parent(), tgt, global_position)
	var total := Rules.roll(pw, float(tgt.info.def))
	var tempos: Array = fx.GOLPES_PEDRADA
	var parte := maxi(1, total / tempos.size())
	for i in tempos.size():
		var dano := parte if i < tempos.size() - 1 else maxi(1, total - parte * (tempos.size() - 1))
		get_tree().create_timer(float(tempos[i])).timeout.connect(func():
			if not is_instance_valid(tgt) or tgt.dead:
				return
			tgt.take_damage(dano, self, false, els)
			if i == 0:
				for e in els:
					tgt.apply_effect(e, pw, self, big)
				ElemZone.atingir(tgt.get_parent(), tgt.global_position, 1.2 if big else 0.9, els, pw, self))


func _atirar(tgt: Node2D, pel: String, big: bool, els: Array, pw: float, origem = null, estagio: int = 1, corrente := 0.0) -> void:
	var de: Vector2 = staff_tip() if origem == null else origem
	SpellArt.projectile(get_parent(), de, tgt, pel, big, els, func():
		if is_instance_valid(tgt) and origem == null and conjunto("arcanista"):
			var vistos := {tgt: true}
			for i in 2:
				var prox := _nearest_to(tgt.global_position, 4.0, vistos)
				if prox == null:
					break
				vistos[prox] = true
				_atirar(prox, pel, false, els, pw * 0.5, tgt.global_position + Vector2(0, -34), estagio)
		if is_instance_valid(tgt) and not tgt.dead:
			tgt.take_damage(Rules.roll(pw, float(tgt.info.def)), self, false, els)
			for e in els:
				tgt.apply_effect(e, pw, self, big)
				SpellArt.impact(tgt.get_parent(), tgt.global_position, e, big)
			ElemZone.atingir(tgt.get_parent(), tgt.global_position, 1.2 if big else 0.9, els, pw, self)
			if corrente > 0.0:
				_cadeia(tgt, corrente, ["raio"], float(Spells.get_spell("raio:1", classe).range), true), 0.0, estagio)


## Lança da Tempestade: força da corrente que sai do alvo = a do Chain Lightning do jogador, com os
## mesmos bônus deste lançamento e nunca acima da própria lança. Outras magias: 0 (sem corrente).
func _forca_corrente(s: Dictionary, pw: float) -> float:
	if s.type != "single" or not s.get("big", false) or s.els.size() < 2 or str(s.els[0]) != "vento":
		return 0.0
	return minf(pw, spell_power(Spells.get_spell("raio:1", classe)) * pw / maxf(0.01, spell_power(s)))


## Chain Lightning: raio que salta de alvo em alvo (cada salto até 2/3 do alcance do primeiro tiro,
## nunca no mesmo monstro duas vezes) até não achar mais nenhum. Cada monstro leva o dano cheio.
## `do_alvo`: o primeiro já foi atingido por outra magia; a corrente só parte dele.
func _cadeia(primeiro: Node2D, pw: float, els: Array, alcance: float, do_alvo := false) -> void:
	var salto := alcance * 2.0 / 3.0
	var vistos := {}
	var atual: Node2D = primeiro
	var de := staff_tip()
	var n := 0
	if do_alvo:
		vistos[primeiro] = true
		de = primeiro.global_position + Vector2(0, -30)
		n = 1
		await get_tree().create_timer(0.1).timeout
		atual = _nearest_to(de + Vector2(0, 30), salto, vistos)
	while atual != null and is_instance_valid(atual) and n < 30:
		vistos[atual] = true
		var para := atual.global_position + Vector2(0, -30)
		var origem := de
		if n == 0:
			preload("res://scripts/world/fogo_fx.gd").selo_em_pe(get_parent(), origem, (para - origem).normalized(), 46.0, 0.45, false, false, false, true)
		preload("res://scripts/world/raio_fx.gd").elo(get_parent(), origem, para)
		if not atual.dead:
			atual.take_damage(Rules.roll(pw, float(atual.info.def)), self, false, els)
			for e in els:
				atual.apply_effect(e, pw, self, false)
				SpellArt.impact(atual.get_parent(), atual.global_position, e, false)
		de = para
		n += 1
		await get_tree().create_timer(0.1).timeout
		if not is_instance_valid(atual):
			break
		atual = _nearest_to(atual.global_position, salto, vistos)


## Onda em volta do personagem: dano e controle (conjuntos e escudo explosivo).
## `mudo`: o desenho já foi feito por quem chamou (Escudo Primordial).
func _onda(els: Array, pw: float, raio: float, mudo := false) -> void:
	if els.is_empty():
		return
	if vocacao == "necromancer" and not mudo:
		els = ["morte"]
		mudo = true
		NecroFx.onda(get_parent(), global_position, raio)
	if not mudo:
		for e in els:
			SpellArt.cc(get_parent(), global_position, raio, e)
	if NetSync.inst and not mudo:
		NetSync.inst.send({"t": "sp", "id": "%s:2" % els[0], "c": classe, "up": 0, "f": facing,
			"ax": snappedf(global_position.x, 0.1), "ay": snappedf(global_position.y, 0.1), "rm": raio / 2.0})
	for m in _monsters():
		if Rules.gdist(global_position, m.global_position) <= raio + 0.3:
			m.take_damage(Rules.roll(pw, float(m.info.def)), self, false, els)
			for e in els:
				m.apply_effect(e, pw, self, true)


## Segunda explosão de uma magia em área (conjunto Cataclismo).
func _eco(onde: Vector2, tela: Vector2, rad: float, els: Array, pw: float, msg: Dictionary, estagio: int = 1) -> void:
	if dead or not is_inside_tree():
		return
	var boom := func():
		for m in _monsters():
			if Iso.to_grid(m.global_position).distance_to(onde) <= rad + 0.3:
				m.take_damage(Rules.roll(pw, float(m.info.def)), self, false, els)
	SpellArt.area(get_parent(), tela, rad, els[0], boom, els, estagio)
	if NetSync.inst:
		NetSync.inst.send(msg)


func _desligar_escudo() -> void:
	shield_mana = false
	shield_hp = 0.0
	shield_t = 0.0
	shield_boom = 0.0


## Monta (ou vira o tigre) e, montado, desce. Voando, pousa antes; dentro de casa não dá.
func _montar(id: String) -> void:
	if MontariaDe.de(self) != null:
		MontariaDe.descer(self)
		return
	if has_meta("dentro_de_casa") and is_instance_valid(get_meta("dentro_de_casa")):
		_msg("Aqui dentro não cabe", Color(1.0, 0.8, 0.55))
		return
	if float(nbuf.get("trono", 0.0)) > 0.0:
		return
	if voando:
		_prim().pousar()
	var oficio = get("mineracao")
	if oficio != null and is_instance_valid(oficio):
		oficio.parar()
	MontariaDe.chamar(self, id.get_slice(":", 1))


## Lança uma magia pelo id. Mira: no alvo se houver; senão na posição indicada; senão à frente.
func cast_spell(id: String, world_pos = null) -> void:
	if dead or id == "":
		return
	var s := Spells.get_spell(id, classe)
	if s.is_empty():
		return
	if not spell_unlocked(id):
		_msg("%s: requer %s" % [s.nome, spell_req(id)])
		return
	if s.type == "montaria":
		_montar(id)
		return
	if s.type == "necro":
		load("res://scripts/game/necromante.gd").lancar(self, id, s)
		return
	if id in ["prim:voar", "prim:dragao", "prim:coruja"] and voando:
		_prim().pousar()
		return
	if id == "prim:colapso" and prim != null and is_instance_valid(prim) and prim.colapso_ativo():
		prim.colapso_solta()
		return
	var vk := variante_de(id)
	s = Variantes.aplicar(s, vk)
	# invocação já viva: o mesmo botão a desfaz
	if s.type == "summon":
		var key := _summon_key(id, s)
		var cur = summons.get(key)
		if cur != null and is_instance_valid(cur) and not cur.dead:
			SpellFx.burst(get_parent(), cur.global_position + Vector2(0, -40), 30, 90.0, 0.6, 0.08, (s.color as Color).lightened(0.4), s.color)
			cur.queue_free()
			summons.erase(key)
			_msg("%s dispensado" % cur.display_name, s.color)
			return
	if not corvos.is_empty():
		return
	if recarga(id) > 0.0 and not _eco_replay:
		if not auto_cast and recarga(id) <= Recargas.FILA:
			_fila = id            # apertou um pouco antes: sai sozinha quando abrir
			_fila_t = Recargas.FILA + 0.5
		return
	if mp < float(s.mana):
		_msg("Mana insuficiente", Color(0.5, 0.7, 1))
		return
	var attack := Spells.is_attack(s)
	var aim: Vector2 = global_position + Iso.dir_vector(facing) * 120.0
	if _alive_foe():
		aim = foe.global_position
	elif world_pos != null:
		aim = world_pos
	var col: Color = s.color
	var els: Array = s.els
	var pw := spell_power(s)
	pw *= Variantes.dano(vk) * _eco_x
	var usou := {}
	var raio_mult := 1.0
	if combo_vale(id):
		usou = combo
		pw *= float(usou.dano)
		raio_mult = float(usou.raio)
		if raio_mult != 1.0 and s.has("radius"):
			s = s.duplicate()
			s.radius = float(s.radius) * raio_mult
	ultimo_poder = pw
	SpellArt.boost = maxi(0, spell_up(id) - 1)
	var hard := int(s.tier) >= 2
	var ok := true
	# visual da magia para os outros jogadores (só o desenho; o dano é calculado no anfitrião)
	var fxd := {"t": "sp", "id": id, "c": classe, "up": SpellArt.boost, "f": facing, "rm": raio_mult, "v": vk}
	match s.type:
		_ when NecroGolpes.COM_GOLPE.has(id):
			ok = NecroGolpes.lancar(self, id, s, aim, pw, fxd)
		"single" when id == "natureza:1":
			# Espinho: uma planta nasce à frente e cospe espinhos sozinha; a anterior seca
			preload("res://scripts/world/natureza_fx.gd").invocar_planta(self, pw, float(s.range), true)
		"single":
			var tgt: Node2D = foe if _alive_foe() and Rules.gdist(global_position, foe.global_position) <= float(s.range) + 0.5 else _nearest_to(aim, 3.0, {})
			if tgt == null or Rules.gdist(global_position, tgt.global_position) > float(s.range) + 0.5:
				tgt = _nearest_to(global_position, float(s.range), {})
			if tgt == null:
				_msg("Nenhum alvo ao alcance")
				ok = false
			else:
				if not _alive_foe():
					foe = tgt
				aim = tgt.global_position
				fxd["ax"] = snappedf(aim.x, 0.1)
				fxd["ay"] = snappedf(aim.y, 0.1)
				fxd["ti"] = int(tgt.get("idx")) if tgt.get("idx") != null else -1
				var big: bool = s.get("big", false)
				if id == "terra:1":
					# Pedrada: as pedras saem da terra em volta do alvo; o dano vem dividido nas batidas
					_pedrada(tgt, pw, els, big)
					if conjunto("arcanista"):
						var vistos := {tgt: true}
						for i in 2:
							var prox := _nearest_to(tgt.global_position, 4.0, vistos)
							if prox == null:
								break
							vistos[prox] = true
							_pedrada(prox, pw * 0.5, els, false)
					if vk == "dupla":
						var segundo := _nearest_to(tgt.global_position, 5.0, {tgt: true})
						if segundo != null and Rules.gdist(global_position, segundo.global_position) <= float(s.range) + 1.5:
							_pedrada(segundo, pw, els, big)
							if NetSync.inst:
								var f3 := fxd.duplicate()
								f3["ax"] = snappedf(segundo.global_position.x, 0.1)
								f3["ay"] = snappedf(segundo.global_position.y, 0.1)
								f3["ti"] = int(segundo.get("idx")) if segundo.get("idx") != null else -1
								NetSync.inst.send(f3)
				# visual do nome: Pedrada = pedra em arco, Espinho = espinhos, Faísca = raio...
				var pel: String = els[els.size() - 1] if big else els[0]
				facing = Iso.dir_from_vector(tgt.global_position - global_position)
				var estagio_proj := EstagioFx.estagio(elem_level(pel))
				if id != "terra:1":
					_atirar(tgt, pel, big, els, pw, null, estagio_proj, _forca_corrente(s, pw))
				if vk == "dupla" and id != "terra:1":
					var outro := _nearest_to(tgt.global_position, 5.0, {tgt: true})
					if outro != null and Rules.gdist(global_position, outro.global_position) <= float(s.range) + 1.5:
						_atirar(outro, pel, big, els, pw, null, estagio_proj, _forca_corrente(s, pw))
						if NetSync.inst:
							var f2 := fxd.duplicate()
							f2["ax"] = snappedf(outro.global_position.x, 0.1)
							f2["ay"] = snappedf(outro.global_position.y, 0.1)
							f2["ti"] = int(outro.get("idx")) if outro.get("idx") != null else -1
							NetSync.inst.send(f2)
		"chain":
			# Chain Lightning: o primeiro tiro vai até o alcance máximo de magia; depois salta de
			# monstro em monstro (2/3 desse alcance), sem repetir, até não haver mais ninguém
			var tgt_c: Node2D = foe if _alive_foe() and Rules.gdist(global_position, foe.global_position) <= float(s.range) + 0.5 else _nearest_to(aim, 3.0, {})
			if tgt_c == null or Rules.gdist(global_position, tgt_c.global_position) > float(s.range) + 0.5:
				tgt_c = _nearest_to(global_position, float(s.range), {})
			if tgt_c == null:
				_msg("Nenhum alvo ao alcance")
				ok = false
			else:
				if not _alive_foe():
					foe = tgt_c
				aim = tgt_c.global_position
				fxd["ax"] = snappedf(aim.x, 0.1)
				fxd["ay"] = snappedf(aim.y, 0.1)
				fxd["ti"] = int(tgt_c.get("idx")) if tgt_c.get("idx") != null else -1
				facing = Iso.dir_from_vector(tgt_c.global_position - global_position)
				_cadeia(tgt_c, pw, els, float(s.range))
		"cc":
			var c2 := Iso.to_grid(aim)
			var gp := Iso.to_grid(global_position)
			if c2.distance_to(gp) > float(s.range):
				c2 = gp + (c2 - gp).normalized() * float(s.range)
			var center := Iso.to_screen(c2)
			fxd["ax"] = snappedf(center.x, 0.1)
			fxd["ay"] = snappedf(center.y, 0.1)
			if id == "terra:2":
				# Caixão de Areia: brota em volta de cada alvo na área
				preload("res://scripts/world/terra_fx.gd").caixao(get_parent(), global_position, center, float(s.radius))
			elif id == "fogo:2":
				# Marca Ardente no visual novo: símbolo no peito de cada alvo na área
				var presos := _monsters().filter(func(m3): return Iso.to_grid(m3.global_position).distance_to(c2) <= float(s.radius) + 0.3)
				preload("res://scripts/world/fogo_fx.gd").marca(get_parent(), global_position, center, presos)
			else:
				for e in els:
					SpellArt.cc(get_parent(), center, float(s.radius), e)
			ElemZone.atingir(get_parent(), center, float(s.radius), els, pw, self)
			for m in _monsters():
				if Iso.to_grid(m.global_position).distance_to(c2) <= float(s.radius) + 0.3:
					m.take_damage(Rules.roll(pw, float(m.info.def)), self, false, els)
					for e in els:
						m.apply_effect(e, pw, self, true)
		"cone", "line":
			var gd := Iso.to_grid(aim) - Iso.to_grid(global_position)
			if gd.length() < 0.01:
				gd = Iso.to_grid(global_position + Iso.dir_vector(facing)) - Iso.to_grid(global_position)
			gd = gd.normalized()
			var screen_dir := (Iso.to_screen(Iso.to_grid(global_position) + gd) - global_position).normalized()
			fxd["dx"] = snappedf(screen_dir.x, 0.001)
			fxd["dy"] = snappedf(screen_dir.y, 0.001)
			fxd["gx"] = snappedf(gd.x, 0.001)
			fxd["gy"] = snappedf(gd.y, 0.001)
			if s.type == "cone":
				SpellArt.cone(get_parent(), global_position, screen_dir, float(s.range) * 64.0, float(s.ang), els[0])
			else:
				var end := Iso.to_screen(Iso.to_grid(global_position) + gd * float(s.range))
				SpellArt.line(get_parent(), global_position, end, els[0])
			for frac in ([0.55] if s.type == "cone" else [0.35, 0.8]):
				ElemZone.atingir(get_parent(), Iso.to_screen(Iso.to_grid(global_position) + gd * float(s.range) * frac), 1.4 if s.type == "cone" else 1.0, els, pw, self)
			# Gládio de Rocha: o dano espera a espada cortar o chão
			if id == "terra:4":
				var de := global_position
				get_tree().create_timer(preload("res://scripts/world/terra_fx.gd").GOLPE_GLADIO).timeout.connect(func():
					if is_inside_tree():
						_dano_reto(s, de, gd, pw, els, hard))
			else:
				_dano_reto(s, global_position, gd, pw, els, hard)
		"area":
			var cg := Iso.to_grid(global_position)
			var tg := Iso.to_grid(aim) - cg
			if tg.length() > float(s.range):
				tg = tg.normalized() * float(s.range)
			cg += tg
			var center2 := Iso.to_screen(cg)
			fxd["ax"] = snappedf(center2.x, 0.1)
			fxd["ay"] = snappedf(center2.y, 0.1)
			var rad := float(s.radius)
			var centros := [cg]
			if vk == "tripla":
				var lado := (cg - Iso.to_grid(global_position)).orthogonal().normalized()
				if lado == Vector2.ZERO:
					lado = Vector2(1, -1).normalized()
				centros = [cg, cg + lado * rad * 1.25, cg - lado * rad * 1.25]
			var estagio_area := EstagioFx.estagio(elem_level(els[0]))
			for k in centros.size():
				var onde: Vector2 = centros[k]
				var tela := Iso.to_screen(onde)
				var boom := func():
					for m2 in _monsters():
						if Iso.to_grid(m2.global_position).distance_to(onde) <= rad + 0.3:
							m2.take_damage(Rules.roll(pw, float(m2.info.def)), self, false, els)
							for e in els:
								m2.apply_effect(e, pw, self, true)
					ElemZone.atingir(get_parent(), tela, rad * 0.85, els, pw, self)
				SpellArt.area(get_parent(), tela, rad, els[0], boom, els, estagio_area)
				if conjunto("cataclismo"):
					var msg := fxd.duplicate()
					msg["ax"] = snappedf(tela.x, 0.1)
					msg["ay"] = snappedf(tela.y, 0.1)
					get_tree().create_timer(1.2).timeout.connect(func(): _eco(onde, tela, rad, els, pw * 0.5, msg, estagio_area))
				# a primeira explosão vai na mensagem principal; as outras, em mensagens próprias
				if k > 0 and NetSync.inst:
					var f3 := fxd.duplicate()
					f3["ax"] = snappedf(tela.x, 0.1)
					f3["ay"] = snappedf(tela.y, 0.1)
					NetSync.inst.send(f3)
		"summon":
			ok = _summon(id, s)
		"prim":
			ok = _prim().lancar(id, s, aim, pw)
		"shield":
			if shield_mana:
				_desligar_escudo()
				mp += float(s.mana)
				_msg("Escudo de mana desligado", col)
			else:
				# segura todo o dano, 1 de mana por ponto; "reforçado" e as páginas do livro barateiam
				shield_mana = true
				shield_preco = (1.0 / 1.2 if vk == "reforcado" else 1.0) / Livros.forca_tipo(self, "escudo")
				shield_hp = mp
				shield_max = max_mp
				shield_boom = pw if vk == "explosivo" else 0.0
				shield_t = 2.0
				shield_prim = false
				shield_col = col
				shield_els = ["vento", "raio"] if els == ["vento"] else els.duplicate()
				_msg("%s: o dano vai para a mana" % s.nome, col)
			if shield_mana and conjunto("guardiao"):
				_onda(els, pw * 0.6, 3.0)
		"armadura":
			var qual := str(Papeis.ARMADURAS.get(id, ""))
			if armadura == qual:
				qual = ""
				mp += float(s.mana)
			Papeis.vestir(self, qual)
			_msg("%s: vida dobrada" % s.nome if qual != "" else "%s guardada" % s.nome, col)
		"apoio":
			ok = Papeis.lancar(self, id, s, aim, pw, fxd)
		"heal":
			_heal(Rules.roll(pw))
			if s.get("grupo", false):
				var ferido := Papeis.mais_ferido(self)
				if ferido != null:
					_ally(ferido, {"k": "heal", "n": int(Rules.roll(pw))})
			for sm in summons.values():
				if is_instance_valid(sm):
					sm.heal(pw)
			if els.has("sangue"):
				NecroFx.gole(get_parent(), self, _nearest_to(global_position, 7.0, {}))
			elif not s.has("ring"):
				LuzFx.cura(get_parent(), global_position, self)
			else:
				LuzFx.circulo(get_parent(), global_position, float(s.ring))
				for rp in _allies(float(s.ring)):
					_ally(rp, {"k": "heal", "n": int(Rules.roll(pw))})
		"chainheal":
			var pts := [global_position + Vector2(0, -40)]
			_heal(Rules.roll(pw))
			# pula de aliado em aliado, do mais ferido ao menos ferido
			var al := _allies(8.0)
			al.sort_custom(func(a, b): return a.hp_pct < b.hp_pct)
			for rp in al:
				pts.append(rp.global_position + Vector2(0, -40))
				_ally(rp, {"k": "heal", "n": int(Rules.roll(pw))})
			for sm in summons.values():
				if is_instance_valid(sm):
					sm.heal(pw * 0.8)
					pts.append(sm.global_position + Vector2(0, -40))
			pts.append(global_position + Vector2(0, -40))
			LuzFx.corrente(get_parent(), pts)
			get_tree().create_timer(0.5).timeout.connect(func(): if not dead: _heal(Rules.roll(pw * 0.8)))
		"hot":
			hot_t = float(s.dur)
			for rp in _allies(8.0):
				_ally(rp, {"k": "hot", "d": float(s.dur)})
			_msg("Bênção: cura contínua por 1 minuto", col)
		"spirit":
			spirit_t = float(s.dur)
			_msg("Espírito de Luz por 5 minutos", col)
		"buff":
			buff_t = float(s.dur)
			LuzFx.aura(get_parent(), global_position, self)
			for rp in _allies(8.0):
				LuzFx.aura(get_parent(), rp.global_position, rp)
				_ally(rp, {"k": "buff", "d": float(s.dur)})
			_msg("Aura de Bravura: +25% ataque e defesa", col)
		"retorno":
			_retorno_da_luz(col)
		"immortal":
			immortal_t = float(s.dur)
			_msg("ASCENSÃO! Imortal por 30 s", col)
			LuzFx.ascensao(get_parent(), global_position, self)
	var up := spell_up(id) - 1
	SpellArt.boost = 0
	if not ok:
		return
	cancelar_retorno("Retorno cancelado: você lançou uma magia")
	if not usou.is_empty():
		combo = {}
		combo_t = 0.0
	if s.type != "armadura" or armadura != "":      # guardar a armadura não prepara nada
		preparar_combo(str(s.type))
	if NetSync.inst and s.type != "summon" and (s.type != "prim" or s.has("ef") or NecroGolpes.COM_GOLPE.has(id)):
		NetSync.inst.send(fxd)
	if up > 0:
		SpellArt.upgrade_fx(get_parent(), aim if attack else global_position, col, up)
	if attack and invis:
		invis = false
	mp -= float(s.mana)
	cds[id] = float(s.cd)
	Vila.evento(self, "magias")
	if not _eco_replay:
		cds[Recargas.chave(id, s)] = Recargas.TEMPO[Recargas.grupo(id, s)]
	if id == "prim:colapso":
		cds[id] = 0.4  # a recarga de verdade começa quando a onda é lançada
	if prim != null and is_instance_valid(prim) and not _eco_replay:
		prim.ao_lancar(s, pw)
	if (eco_t > 0.0 or NecroEstados.repete(self, id, s)) and not _eco_replay and s.type != "prim" and s.type != "summon":
		var id_e := id
		var aim_e := aim
		get_tree().create_timer(0.7).timeout.connect(func(): _eco_magia(id_e, aim_e))
	# só sobe o elemento usado (as fusões sobem os dois, metade cada)
	for e in els:
		skill_gain(e, float(s.mana) / els.size())
	if attack:
		facing = Iso.dir_from_vector(aim - global_position) if (aim - global_position).length() > 4.0 else facing
	conjurar_fx(get_parent(), global_position, id, int(s.tier), els)
	if not (_eco_replay and AguaFx.eco_vivo(self)):   # na repetição, quem faz o gesto é o reflexo
		play_action("cast", 0.45 / ((5.0 if acel_t > 0.0 else 1.0) * NecroEstados.ritmo(self)))


const NecroGolpes := preload("res://scripts/game/necro_golpes.gd")
const AguaFx := preload("res://scripts/world/primordial_agua_fx.gd")


## Repete uma magia (Eco da Eternidade): sem custo e com metade do dano.
func _eco_magia(id: String, aim: Vector2) -> void:
	if dead or (eco_t <= 0.0 and not NecroEstados.noite(self)) or float(cds.get("eco_ocupado", 0.0)) > 0.0:
		return
	var mp0 := mp
	var cd0 := float(cds.get(id, 0.0))
	mp = max_mp
	cds[id] = 0.0
	# a repetição sai do reflexo; se ele estiver longe demais do alvo, sai do mago
	var aqui := global_position
	var olhava := facing
	var alcance := float(Spells.get_spell(id, classe).get("range", 0.0))
	var mira: Vector2 = foe.global_position if _alive_foe() else aim
	var de_la := AguaFx.eco_lugar(self)
	if de_la != Vector2.INF and Rules.gdist(de_la, mira) <= maxf(Rules.gdist(aqui, mira), alcance):
		global_position = de_la
	_eco_replay = true
	_eco_x = 0.5
	if eco_t <= 0.0 and str(Spells.get_spell(id, classe).get("type", "")) == "area":      # Noite Eterna: a segunda cai ao lado
		aim += Vector2(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5)) * 120.0
	cast_spell(id, aim)
	global_position = aqui
	if de_la != Vector2.INF:
		facing = olhava
		AguaFx.eco_gesto(self, mira)
	_eco_replay = false
	_eco_x = 1.0
	mp = mp0
	cds[id] = cd0


## O alimento da mochila que dá menos barriga ("" = nenhum): é o primeiro a ser comido.
func melhor_comida() -> String:
	var melhor := ""
	for id in loot:
		if Comida.eh(str(id)) and (melhor == "" or Comida.segundos(str(id)) < Comida.segundos(melhor)):
			melhor = str(id)
	return melhor
