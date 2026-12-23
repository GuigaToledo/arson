## Parte 2 de 7 de player.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/character/player_p1.gd"

const Livros := preload("res://scripts/game/livros.gd")


func _apply_test_max() -> void:
	if not Rules.TESTE_NIVEL_100:
		return
	if _real.is_empty():
		_real = {"xp": xp, "skills": skills.duplicate(true)}
	level = 100
	for k in skills:
		skills[k] = [100, 0.0]


## Os 3 elementos da classe (A, B e Luz) e a Defesa, todos no nível 1.
func _reset_skills() -> void:
	# um só nível mágico para tudo (elemento base, segundo elemento a partir do 31, Luz e misturas)
	skills = {"magia": [1, 0.0], "defesa": [1, 0.0]}
	bar = Spells.default_bar(classe, vocacao)


func elem_a() -> String:
	return Spellbook.elements_of(classe)[0]


func elem_b() -> String:
	return Spellbook.elements_of(classe)[1]


## Saves de antes do nível único: o nível mágico fica com o maior progresso que o personagem já tinha
## (cadeia elemento base -> segundo elemento, ou a Luz).
func _migrate_magia(sk: Dictionary, mv: int) -> void:
	var lv := 1
	var a := elem_a()
	var b := elem_b()
	if sk.has("magia") and sk.magia is Array and not sk.has(a):
		lv = int(sk.magia[0])
	var la := int(sk[a][0]) if sk.get(a) is Array else 1
	var lb := int(sk[b][0]) if sk.get(b) is Array else 0
	var ll := int(sk["luz"][0]) if sk.get("luz") is Array else 1
	lv = maxi(lv, maxi(30 + lb if lb > 0 else la, ll))
	skills.magia = [maxi(1, lv), 0.0]
	if sk.get("defesa") is Array:
		skills.defesa = [maxi(1, int(sk.defesa[0])), float(sk.defesa[1])]
	bar = Spells.default_bar(classe, vocacao) if mv < 2 else bar
	spells_migrated = true


func _load() -> void:
	_real = {}
	Chars.ajustar_mundo(Chars.slot)  # vale também para um código antigo importado
	vocacao = str(Chars.info(Chars.slot).get("vocacao", ""))
	if not Pilares.VOCACOES.has(vocacao):
		vocacao = ""
	_reset_skills()
	chefes_mortos = []
	pontos = {}
	prof = {}
	ferramentas = []
	fazenda = {}
	fazenda_tick = 0
	plantio = {}
	coleta_auto = ""
	var c := ConfigFile.new()
	if c.load(Chars.path()) == OK:
		chefes_mortos = Array(c.get_value("jogador", "chefes", []))
		ferramentas = Array(c.get_value("jogador", "ferramentas", []))
		var pf = c.get_value("jogador", "profissoes", {})
		prof = pf if pf is Dictionary else {}
		var fz = c.get_value("jogador", "fazenda", {})
		fazenda = fz if fz is Dictionary else {}
		var pt = c.get_value("jogador", "plantio", {})
		plantio = pt if pt is Dictionary else {}
		coleta_auto = str(c.get_value("jogador", "coleta_auto", ""))
		var pv = c.get_value("jogador", "pontos", {})
		pontos = pv if pv is Dictionary else {}
		if int(c.get_value("jogador", "portais_v", 0)) < 1:
			pontos = {}  # só vale portal ativado: os pontos de antes (liberados andando) saem
		xp = int(c.get_value("jogador", "xp", 0))
		if int(c.get_value("jogador", "xp_v", 1)) < 2:
			xp = Rules.convert_xp_v1(xp)  # curva nova: mantém o nível de quem já jogava
		gold = int(c.get_value("jogador", "ouro", 0))
		hp_pot = int(c.get_value("jogador", "pocao_vida", 5))
		mp_pot = int(c.get_value("jogador", "pocao_mana", 5))
		saved_pos = c.get_value("jogador", "posicao", Vector2(-1, -1))
		saved_map = int(c.get_value("jogador", "mapa", 0))
		var vr = c.get_value("jogador", "variantes", {})
		variantes = vr if vr is Dictionary else {}
		var spn = c.get_value("jogador", "magias_nivel", {})
		if spn is Dictionary:
			spell_pts = spn
		casa = str(c.get_value("jogador", "casa", ""))
		var bg = c.get_value("jogador", "bolsa", [])
		if bg is Array and not bg.is_empty():
			bag = bg.map(func(x): return str(x))
			compactar_bolsa()  # cópias do mesmo id incham o arquivo e travam o ferreiro e a bolsa
			for bid in bag:
				ItemDB.get_item(bid)  # registra os itens únicos para os menus
		var lt = c.get_value("jogador", "saque", {})
		loot = lt if lt is Dictionary else {}
		var eq = c.get_value("jogador", "equip", {})
		if eq is Dictionary and not eq.is_empty():
			equipment.load_ids(eq)
		var tk = c.get_value("jogador", "tarefa", {})
		task = tk if tk is Dictionary and tk.has("type") and Monster.TYPES.has(str(tk.type)) else {}
		quests_done = int(c.get_value("jogador", "missoes", 0))
		quests_ilhas = int(c.get_value("jogador", "missoes_ilhas", 0))
		mochila = clampi(int(c.get_value("jogador", "mochila", 0)), 0, Mochilas.QUANTAS)
		var mm = c.get_value("jogador", "mochila_missao", {})
		mochila_missao = mm if mm is Dictionary and int(mm.get("ordem", 0)) == mochila + 1 else {}
		premios = Array(c.get_value("jogador", "premios", [])).map(func(x): return str(x))
		var ne = c.get_value("jogador", "niveis_el", {})
		niveis_el = {}
		sabio_mortos = {}
		for mt in Array(c.get_value("jogador", "sabio_mortos", [])):
			sabio_mortos[str(mt)] = true
		if ne is Dictionary:
			for ek in ne:
				if Spellbook.ELEMENTS.has(str(ek)) and ne[ek] is Array and ne[ek].size() == 2:
					niveis_el[str(ek)] = [maxi(1, int(ne[ek][0])), float(ne[ek][1])]
		var pa = c.get_value("jogador", "pilares_ativos", {})
		pilares_ativos = {}
		if pa is Dictionary:
			for pk in pa:
				if Pilares.PILARES.has(str(pk)) and bool(pa[pk]):
					pilares_ativos[str(pk)] = true
		pilares_ativos["luz"] = true
		var pid_classe := str(classe)
		if pid_classe == "terra":
			pid_classe = "natureza"
		if pid_classe != "" and not pilares_ativos.has(pid_classe) and Pilares.PILARES.has(pid_classe):
			pilares_ativos[pid_classe] = true
		saciedade = clampf(float(c.get_value("jogador", "saciedade", 0.0)), 0.0, Comida.MAXIMO)
		sede = clampf(float(c.get_value("jogador", "sede", 100.0)), 0.0, 100.0)
		mago_real = bool(c.get_value("jogador", "mago_real", false))
		var bb = c.get_value("jogador", "barra", [])
		if bb is Array and (bb.size() == 8 or bb.size() == 16 or bb.size() == BARRA):
			bar = bb.map(func(x): return str(x))
			if bar.size() == 16:
				# barra antiga (8 + 8): a fileira de cima passa a começar na casa 13
				bar = bar.slice(0, 8) + ["", "", "", ""] + bar.slice(8, 16)
			while bar.size() < BARRA:
				bar.append("")  # casas novas começam vazias
			# magias da outra classe (e as invocações) saem da barra
			bar = bar.map(func(x): return x if x == "" or Pilares.permitida(x, vocacao) else "")
			if bar.all(func(x): return x == ""):
				var inicial := Spells.default_bar(classe, vocacao)
				for ib in inicial.size():
					bar[ib] = inicial[ib]
		var sk = c.get_value("jogador", "habilidades", {})
		var mv := int(c.get_value("jogador", "magias_v", 1))
		if sk is Dictionary:
			if mv >= 3:
				for k in skills:
					if sk.get(k) is Array and sk[k].size() == 2:
						skills[k] = [maxi(1, int(sk[k][0])), float(sk[k][1])]
			else:
				_migrate_magia(sk, mv)
	level = Rules.level_for(xp)
	_apply_test_max()
	_recalc()
	hp = max_hp
	mp = max_mp


## Tira ids repetidos da mochila (cada item fabricado já é único; a mesma string várias vezes
## é cópia). Devolve quantos saíram. Sem isso, a bolsa e o ferreiro criam um controle por cópia.
func compactar_bolsa() -> int:
	var vistos := {}
	for id in bag:
		var s := str(id)
		if vistos.has(s):
			var limpa: Array = []
			vistos.clear()
			for id2 in bag:
				var s2 := str(id2)
				if vistos.has(s2):
					continue
				vistos[s2] = true
				limpa.append(s2)
			var tirou := bag.size() - limpa.size()
			bag = limpa
			if tirou > 0 and is_inside_tree():
				Registro.add("aviso", "A mochila tinha %d cópias do mesmo item. Cada item ficou uma vez." % tirou)
			return tirou
		vistos[s] = true
	return 0


func save() -> void:
	compactar_bolsa()
	var c := ConfigFile.new()
	c.set_value("jogador", "mundo", Chars.MUNDO)
	c.set_value("jogador", "chefes", chefes_mortos)
	c.set_value("jogador", "profissoes", prof)
	c.set_value("jogador", "ferramentas", ferramentas)
	c.set_value("jogador", "fazenda", fazenda)
	c.set_value("jogador", "plantio", plantio)
	c.set_value("jogador", "coleta_auto", coleta_auto)
	c.set_value("jogador", "pontos", pontos)
	c.set_value("jogador", "portais_v", 1)
	c.set_value("jogador", "classe", classe)
	if vocacao != "":
		c.set_value("jogador", "vocacao", vocacao)
	c.set_value("jogador", "nome", Chars.nome)
	c.set_value("jogador", "casa", casa)
	c.set_value("jogador", "xp", _real.get("xp", xp))
	c.set_value("jogador", "xp_v", 2)
	c.set_value("jogador", "magias_v", 3)
	c.set_value("jogador", "ouro", gold)
	c.set_value("jogador", "nivel", Rules.level_for(int(_real.xp)) if not _real.is_empty() else level)
	c.set_value("jogador", "pocao_vida", hp_pot)
	c.set_value("jogador", "pocao_mana", mp_pot)
	c.set_value("jogador", "habilidades", _real.get("skills", skills))
	c.set_value("jogador", "niveis_el", niveis_el)
	c.set_value("jogador", "pilares_ativos", pilares_ativos)
	c.set_value("jogador", "sabio_mortos", sabio_mortos.keys())
	c.set_value("jogador", "barra", bar)
	c.set_value("jogador", "tarefa", task)
	c.set_value("jogador", "missoes", quests_done)
	c.set_value("jogador", "missoes_ilhas", quests_ilhas)
	c.set_value("jogador", "mochila", mochila)
	c.set_value("jogador", "mochila_missao", mochila_missao)
	c.set_value("jogador", "premios", premios)
	c.set_value("jogador", "saciedade", saciedade)
	c.set_value("jogador", "sede", sede)
	c.set_value("jogador", "mago_real", mago_real)
	c.set_value("jogador", "magias_nivel", spell_pts)
	c.set_value("jogador", "variantes", variantes)
	c.set_value("jogador", "bolsa", bag)
	c.set_value("jogador", "saque", loot)
	c.set_value("jogador", "equip", equipment.to_ids())
	if not dead:
		c.set_value("jogador", "posicao", Iso.to_grid(global_position))
		c.set_value("jogador", "mapa", map_hash)
	c.save(Chars.path())


## Asas da Ascensão: uma camada atrás e outra na frente do corpo (ver scripts/world/asas.gd).
func _criar_asas() -> void:
	for na_frente in [false, true]:
		var asas = preload("res://scripts/world/asas.gd").new()
		asas.pl = self
		asas.frente = na_frente
		add_child(asas)


func _ready() -> void:
	get_tree().create_timer(2.5).timeout.connect(func():
		if spells_migrated:
			spells_migrated = false
			CombatText.add(global_position + Vector2(0, -160), "Nível mágico único: %d" % int(skills.magia[0]), Color(1, 0.85, 0.45), true)
			save())
	super()
	visual.is_main = true
	add_to_group("player")
	_criar_asas.call_deferred()
	spawn_pos = position
	_load()
	camera = Camera2D.new()
	Settings.load_all()
	camera.zoom = Vector2.ONE * Settings.zoom_camera()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.offset = Vector2(0, -30)
	add_child(camera)
	camera.make_current()
	save()
	# raio de luz do herói (como no Diablo 2): o mundo é escuro, a luz acompanha o personagem
	var aura := LightKit.make(Color(1.0, 0.9, 0.78), 0.95, 3.6, false, 0.0)
	aura.range_item_cull_mask = 3  # ilumina chão (1) e personagens (2)
	aura.position = Vector2(0, -30)
	aura.height = 60.0
	aura.add_to_group("qualidade_aura")
	add_child(aura)
	if bag.is_empty():
		bag = START_BAG.duplicate()
		for id in start_items:
			if not bag.has(str(id)):
				bag.append(str(id))
	equipment.equipment_changed.connect(func(_s, _i): _recalc())
	_recalc()
	_aura = StatusAura.new()
	add_child(_aura)
	var dfx := DebuffFx.new()
	dfx.pl = self
	add_child(dfx)
	var ca := ClassAura.new()
	add_child(ca)
	ca.setup(classe)
	marker = TapMarker.new()
	marker.top_level = true
	marker.z_index = -5
	add_child(marker)


## Está com as quatro peças do conjunto?
func conjunto(chave: String) -> bool:
	return int(ItemSets.contar(equipment).get(chave, 0)) >= ItemSets.COMPLETO


func _msg(t: String, c := Color(1, 0.8, 0.5)) -> void:
	CombatText.add(global_position + Vector2(0, -100), t, c)


func _prim() -> Node2D:
	if prim == null or not is_instance_valid(prim):
		prim = (load("res://scripts/game/prim_ctl.gd") as GDScript).new()
		prim.pl = self
		add_child(prim)
	return prim


## Retângulo do mundo que aparece na tela (as magias só miram e atiram em quem está aparecendo).
func view_world_rect() -> Rect2:
	var ct := get_viewport().get_canvas_transform()
	var vr := get_viewport().get_visible_rect()
	var sc := ct.get_scale()
	# "aparecendo na tela" vale a maior distância possível (como se estivesse no menor zoom): dar zoom
	# para ver itens ou ganhar fps não muda quem pode ser alvo
	var atual := Rect2(ct.affine_inverse() * vr.position, vr.size / sc)
	var max_size := vr.size / maxf(0.01, Settings.ZOOM_MIN * (sc.x / maxf(0.01, Settings.zoom)))
	return Rect2(atual.get_center() - max_size * 0.5, max_size)


func on_screen(n: Node2D) -> bool:
	# na tela e sem parede no meio (magia não atravessa parede)
	return view_world_rect().grow(-12.0).has_point(n.global_position + Vector2(0, -24)) and Rules.has_sight(global_position, n.global_position)


func _alive_foe() -> bool:
	return foe != null and is_instance_valid(foe) and not foe.dead and on_screen(foe)


## Nível mágico único: libera as magias do elemento base e da Luz pelo próprio nível; o segundo
## elemento começa no nível mágico 31 (nível dele = nível mágico - 30).
func magia() -> int:
	return int(skills.magia[0]) if skills.has("magia") else 1


## Nível efetivo de um elemento (fogo, lava, ..., luz) ou da Defesa. Cada elemento tem o próprio nível
## (Grimório dos Cinco Pilares); a Defesa continua em skills.
func elem_level(el: String) -> int:
	if Spellbook.ELEMENTS.has(el):
		return nivel_el(el)
	return _elem_level_antigo(el)


## Regra antiga (nível mágico único): base e Luz = magia(); segundo elemento = magia() - 30.
## Ainda vale como ponto de partida de personagens antigos e nos modos de teste (GM, nível 100).
func _elem_level_antigo(el: String) -> int:
	if el == elem_a() or el == "luz":
		return magia()
	if el == elem_b():
		return maxi(0, magia() - 30)
	return int(skills[el][0]) if skills.has(el) else 0


static func tier_req(t: int) -> int:
	return 1 + STEP * (t - 1)


## Nível mágico que libera uma magia.
func magic_req(id: String) -> int:
	var s := Spells.get_spell(id, classe)
	if s.is_empty():
		return 999
	var t := int(s.tier)
	if id.begins_with("fus:"):
		return int(FUS_REQ.get(t, 30))  # nível do segundo elemento
	return tier_req(t)  # nível do próprio elemento


## Grimório dos Cinco Pilares: posição de uma primordial no pilar ({pilar, idx}; idx 3 = central).
func _prim_pos(id: String) -> Dictionary:
	for pid in Pilares.PILARES:
		var p: Dictionary = Pilares.PILARES[pid]
		var i: int = (p.prim as Array).find(id)
		if i >= 0:
			return {"pilar": pid, "idx": i}
		if str(p.central) == id:
			return {"pilar": pid, "idx": 3}
	return {}


## A árvore do pilar está completa? (Luz: as 8 magias; os outros: summon fundido.)
func pilar_completo(pid: String) -> bool:
	var p: Dictionary = Pilares.PILARES[pid]
	if pid == "luz":
		return elem_level("luz") >= tier_req(8)
	return elem_level(str(p.evolucao)) >= int(FUS_REQ.get(5, Pilares.NIVEL_SUMMON_FUNDIDO))


## Primordial, central ou Cataclismo liberado: rei (Mago Primordial) + árvore do pilar completa + nível do
## elemento base no marco; a central abre com as 3 primordiais do pilar; o Cataclismo, com as 5 centrais.
func prim_liberada(id: String) -> bool:
	if id == Pilares.CATACLISMO:
		for pid in Pilares.ordem(vocacao):
			if not prim_liberada(str(Pilares.PILARES[pid].central)):
				return false
		return true
	var pos := _prim_pos(id)
	if pos.is_empty():
		return false
	var p: Dictionary = Pilares.PILARES[pos.pilar]
	if int(pos.idx) == 3:
		for k in Pilares.prims(str(pos.pilar), vocacao):
			if not prim_liberada(str(k)):
				return false
		return true
	return mago_real and pilar_completo(str(pos.pilar)) and elem_level(str(p.base)) >= int(p.marcos[int(pos.idx)])


## Nível do elemento base que abre a primordial (marco); a central usa o último marco.
func prim_marco(id: String) -> int:
	var pos := _prim_pos(id)
	if pos.is_empty():
		return 0
	return int(Pilares.PILARES[pos.pilar].marcos[mini(int(pos.idx), 2)])


## A magia (id) está liberada para este personagem?
func spell_unlocked(id: String) -> bool:
	var s := Spells.get_spell(id, classe)
	if s.is_empty() or not Pilares.permitida(id, vocacao):
		return false
	if id.begins_with("prim:"):
		return prim_liberada(id)
	if id == "fus:3":
		return false  # escudo fundido removido (Grimório dos Cinco Pilares)
	if id.begins_with("fus:"):
		return elem_level(str(s.els[1])) >= magic_req(id)
	return elem_level(str(s.els[0])) >= magic_req(id)


## Melhorias da magia (1 a 5): a magia nasce na melhoria 1 e ganha +1 a cada nível do elemento,
## até a 5ª; no nível seguinte libera a próxima magia (por isso elas vêm de 5 em 5).
func spell_up(id: String) -> int:
	var s := Spells.get_spell(id, classe)
	if s.is_empty() or not spell_unlocked(id):
		return 0
	if id.begins_with("prim:"):
		return clampi(elem_level(str(Pilares.PILARES[str(_prim_pos(id).get("pilar", "fogo"))].base)) - prim_marco(id) + 1, 1, 5) if id != Pilares.CATACLISMO else 5
	var t := int(s.tier)
	var lv: int
	var req: int
	if id.begins_with("fus:"):
		lv = elem_level(str(s.els[1]))
		req = int(FUS_REQ.get(t, 30))
	else:
		lv = elem_level(str(s.els[0]))
		req = tier_req(t)
	return clampi(lv - req + 1, 1, 5)


# ------------------------------------------------------------ variantes
## A variante em uso ("" = normal). Só vale a partir da melhoria 3 da magia.
func variante_de(id: String) -> String:
	var v := str(variantes.get(id, ""))
	return v if v != "" and spell_up(id) >= Variantes.MELHORIA else ""


# ------------------------------------------------------------ combos
func preparar_combo(origem: String) -> void:
	if not Combos.LISTA.has(origem):
		return
	var novo: Dictionary = Combos.dados(origem)
	# a esquiva não troca um combo melhor que já estava pronto
	if combo_t > 0.0 and combo.alvo == novo.alvo and float(combo.dano) > float(novo.dano):
		return
	combo = novo
	combo_t = Combos.JANELA  # sem aviso na tela: o botão que ganha o bônus pisca em dourado


## Esta magia (id) ganharia o bônus do combo se fosse lançada agora?
func combo_vale(id: String) -> bool:
	if combo_t <= 0.0:
		return false
	var s := Spells.get_spell(id, classe)
	return not s.is_empty() and combo.alvo.has(s.type)


func cancelar_retorno(motivo := "") -> void:
	if ret_t <= 0.0:
		return
	ret_t = 0.0
	if is_instance_valid(_ret_anel):
		_ret_anel.queue_free()
	if motivo != "":
		_msg(motivo, Color(1.0, 0.7, 0.55))


## Texto de requisito de uma magia bloqueada.
func spell_req(id: String) -> String:
	var s := Spells.get_spell(id, classe)
	if s.is_empty():
		return ""
	if not Pilares.permitida(id, vocacao):
		return "outra classe"
	if id.begins_with("prim:"):
		if not mago_real:
			return "ser promovido a Mago Primordial (rei, nível 60)"
		var pos := _prim_pos(id)
		if id == Pilares.CATACLISMO:
			return "as %d magias centrais liberadas" % Pilares.ordem(vocacao).size()
		if pos.is_empty():
			return "pilar ainda não disponível"
		var pp: Dictionary = Pilares.PILARES[pos.pilar]
		if int(pos.idx) == 3:
			return "as %d primordiais de %s" % [Pilares.prims(str(pos.pilar), vocacao).size(), pp.nome]
		return "árvore de %s completa e %s nível %d" % [pp.nome, Spellbook.ELEMENTS[str(pp.base)].nome, prim_marco(id)]
	if id.begins_with("fus:"):
		var el_fus := str(s.els[1]) if s.els.size() > 1 else elem_b()
		var nb: String = str(Spellbook.ELEMENTS[el_fus].nome) if Spellbook.ELEMENTS.has(el_fus) else el_fus
		return "%s nível %d (magia suprema)" % [nb, magic_req(id)]
	var el := str(s.els[0])
	var en: String = str(Spellbook.ELEMENTS[el].nome) if Spellbook.ELEMENTS.has(el) else el
	if _is_evo_el(el):
		var pid := Pilares.do_elemento(el)
		var base := str(Pilares.PILARES[pid].base) if pid != "" else elem_a()
		var bn: String = str(Spellbook.ELEMENTS[base].nome) if Spellbook.ELEMENTS.has(base) else base
		return "%s nível %d (%s desperta quando %s chega ao %d)" % [en, magic_req(id), en, bn, Pilares.DESPERTA_EVOLUCAO]
	return "%s nível %d" % [en, magic_req(id)]


## Nível de magia que vale para o dano/cura: evolução é mais forte; misturas somam os dois.
func magic_level(s: Dictionary) -> float:
	var id := str(s.get("id", ""))
	if id.begins_with("fus:"):
		return float(elem_level(str(s.els[0])) + elem_level(str(s.els[1])))
	var el := str(s.els[0])
	if _is_evo_el(el) and el != "luz":
		return float(elem_level(el)) + 25.0
	return float(elem_level(el))


func _is_evo_el(el: String) -> bool:
	var pid := Pilares.do_elemento(el)
	if pid == "":
		return false
	return str(Pilares.PILARES[pid].get("evolucao", "")) == el


func magic_mult(s: Dictionary) -> float:
	var id := str(s.get("id", ""))
	if id.begins_with("fus:"):
		return 2.0 if int(s.tier) >= 7 else 1.3
	var el := str(s.els[0]) if not s.els.is_empty() else ""
	return 1.35 if _is_evo_el(el) and el != "luz" else 1.0


## Poder (dano e cura): vem do nível de MAGIA do elemento, não do nível do personagem
## (o nível do personagem dá vida e mana). Segundo elemento mais forte; misturas = dano supremo.
func spell_power(s: Dictionary) -> float:
	var ml := magic_level(s)
	var p := (float(s.get("base", 0.0)) + float(s.get("perL", 0.0)) * ml) * (1.0 + 0.02 * ml) * magic_mult(s)
	# nível da própria magia (+2% por nível) e melhorias (+8% cada)
	var sid := str(s.get("id", ""))
	p *= 1.0 + 0.12 * (spell_up(sid) - 1)  # melhorias 1 a 5: até +48%
	var g := gear()
	var bonus := float(g.get("magia", 0))
	for e in s.els:
		bonus += float(g.get(e, 0))
	p *= 1.0 + bonus / 100.0
	# multiplicadores do editor: dano ou cura da classe e força do elemento
	var el := str(s.els[0])
	p *= Ajustes.classe(classe, "cura" if el == "luz" else "dano")
	p *= float(Ajustes.secao("elementos").get(el, {}).get("forca", 1.0))
	p *= Livros.forca_tipo(self, Livros.tipo_de(s))  # páginas escritas no livro
	return p * (1.25 if buff_t > 0.0 else 1.0) * gm_dano


## Ao subir o nível de um elemento: avisa a melhoria da magia atual ou a magia nova liberada.
func _announce_spells(k: String) -> void:
	if not Spellbook.ELEMENTS.has(k):
		return
	var lv := elem_level(k)
	var n: int = Spellbook.ELEMENTS[k].magias.size()
	var col: Color = Spellbook.ELEMENTS[k].cor
	for t in range(1, n + 1):
		var id := "%s:%d" % [k, t]
		var sp := Spells.get_spell(id, classe)
		if sp.is_empty() or not Pilares.permitida(id, vocacao):
			continue
		if lv == tier_req(t):
			CombatText.add(global_position + Vector2(0, -170), "NOVA MAGIA: %s!" % sp.nome, col.lightened(0.3), true)
		elif lv > tier_req(t) and lv <= tier_req(t) + 4:
			CombatText.add(global_position + Vector2(0, -170), "%s: melhoria %d/5" % [sp.nome, spell_up(id)], col.lightened(0.3), true)
	var pid := Pilares.do_elemento(k)
	if pid == "":
		return
	var p: Dictionary = Pilares.PILARES.get(pid, {})
	var base := str(p.get("base", ""))
	var evo := str(p.get("evolucao", ""))
	if k == base and lv == Pilares.DESPERTA_EVOLUCAO and evo != "" and Spellbook.ELEMENTS.has(evo):
		var c2: Color = Spellbook.ELEMENTS[evo].cor
		CombatText.add(global_position + Vector2(0, -150), "NOVO ELEMENTO: %s!" % Spellbook.ELEMENTS[evo].nome, c2, true)
		SpellFx.level_up(get_parent(), global_position, c2)
	if k == evo and evo != "":
		for t in FUS_REQ:
			if lv == int(FUS_REQ[t]):
				var fs := Spells.get_spell("fus:%d@%s" % [t, Pilares.do_elemento(k)], classe)
				if not fs.is_empty() and Pilares.permitida("fus:%d@%s" % [t, pid], vocacao):
					CombatText.add(global_position + Vector2(0, -190), "MAGIA SUPREMA: %s!" % fs.nome, Color(1, 0.85, 0.4), true)


## Grimório dos Cinco Pilares (etapa 4, modo sombra): nível PRÓPRIO de cada elemento, que só sobe usando magia
## dele. Por enquanto só é registrado e lido pelo HUD; quem libera magia continua sendo o nível mágico único
## (`magia()`). Elemento -> [nível, xp]. Quando ainda não há registro, vale a regra antiga (elem_level).
var niveis_el := {}
## Pilares ativos (etapa 6a): pilar -> true. Luz e o pilar da classe atual começam ativos.
var pilares_ativos := {}
## Tipos de monstro que o jogador já matou (o Grande Sábio só analisa cada tipo até a primeira morte).
var sabio_mortos := {}


func _pilar_classe() -> String:
	var pid := str(classe)
	if pid == "terra":
		pid = "natureza"
	return pid if Pilares.PILARES.has(pid) else ""


func pilar_ativo(pid: String) -> bool:
	# todos os pilares da classe estão sempre disponíveis (qualquer magia deles pode ir para a barra e treina o seu elemento)
	return Pilares.PILARES.has(str(pid)) and Pilares.ordem(vocacao).has(str(pid))


func ativar_pilar(pid: String) -> bool:
	pid = str(pid)
	if not Pilares.PILARES.has(pid) or pilar_ativo(pid):
		return false
	if pilares_ativos.is_empty():
		# materializa o padrão antigo antes de adicionar um novo pilar
		pilares_ativos["luz"] = true
		var pc := _pilar_classe()
		if pc != "":
			pilares_ativos[pc] = true
	pilares_ativos[pid] = true
	return true


## Elementos que o jogador pode usar na árvore/barra: primeiro os pilares ativos (base e evolução),
## depois Luz. Serve para qualquer pilar, sem apagar o parâmetro `classe`.
func elementos_ativos() -> Array:
	var out: Array = []
	for pid in Pilares.ORDEM:
		if str(pid) == "luz" or not pilar_ativo(str(pid)):
			continue
		for el in Pilares.elementos(str(pid)):
			if not out.has(str(el)):
				out.append(str(el))
	if not out.has("luz") and pilar_ativo("luz"):
		out.append("luz")
	if out.is_empty() and elem_a() != "":
		out.append(elem_a())
	return out


func nivel_el(el: String) -> int:
	# modos de teste (GM, nível 100) trocam as habilidades: lá vale a regra antiga
	if not _real.is_empty():
		return _elem_level_antigo(el)
	if niveis_el.has(el):
		return int(niveis_el[el][0])
	var pid := Pilares.do_elemento(el)
	var ativo := pilar_ativo(pid) if pid != "" else (el == elem_a() or el == elem_b() or el == "luz")
	if not ativo:
		return 0
	if pid == "":
		return _elem_level_antigo(el)
	var p: Dictionary = Pilares.PILARES.get(pid, {})
	var base := str(p.get("base", ""))
	var evo := str(p.get("evolucao", ""))
	if el == evo:
		if nivel_el(base) >= Pilares.DESPERTA_EVOLUCAO:
			return maxi(_elem_level_antigo(el), 1)
		return 0
	# base/luz de pilar ativo, sem registro: preserva regra antiga e começa em 1
	return maxi(_elem_level_antigo(el), 1)


func _ganho_el(el: String, amt: float) -> void:
	if not _real.is_empty():
		return
	if not niveis_el.has(el):
		var ini := nivel_el(el)
		if ini <= 0:
			return  # elemento/pilar ainda não ativo (ou evolução antes do base chegar ao 31)
		niveis_el[el] = [ini, 0.0]
	var sk: Array = niveis_el[el]
	sk[1] = float(sk[1]) + amt
	var subiu := false
	while float(sk[1]) >= Rules.skill_need("magia", int(sk[0])):
		sk[1] = float(sk[1]) - Rules.skill_need("magia", int(sk[0]))
		sk[0] = int(sk[0]) + 1
		subiu = true
	if subiu:
		var col: Color = Spellbook.ELEMENTS[el].cor
		CombatText.add(global_position + Vector2(0, -118), "%s %d!" % [Spellbook.ELEMENTS[el].nome, int(sk[0])], col.lightened(0.2), true)
		_announce_spells(el)


func skill_gain(k: String, amt: float) -> void:
	# qualquer magia (dos dois elementos e da Luz) sobe o mesmo nível mágico
	if Spellbook.ELEMENTS.has(k):
		_ganho_el(k, amt)
		k = "magia"
	if not skills.has(k) or int(skills[k][0]) <= 0:
		return
	var sk: Array = skills[k]
	sk[1] = float(sk[1]) + amt
	var up := false
	while float(sk[1]) >= Rules.skill_need(k, int(sk[0])):
		sk[1] = float(sk[1]) - Rules.skill_need(k, int(sk[0]))
		sk[0] = int(sk[0]) + 1
		up = true
	if up:
		# magia: cor do elemento; Defesa (não é magia): dourado
		var col: Color = Spellbook.ELEMENTS[elem_a()].cor if k == "magia" else Color(1, 0.78, 0.25)
		CombatText.add(global_position + Vector2(0, -118), "%s %d!" % [Rules.skill_name(k), sk[0]], col.lightened(0.2), true)
		SpellFx.level_up(get_parent(), global_position, col)
		# os avisos de magia nova e o despertar do segundo elemento vêm do nível de cada elemento (_ganho_el)


func _heal(v: float, col := Color(0.4, 1, 0.5), contar := true) -> void:
	var n := int(round(v))
	hp = minf(max_hp, hp + n)
	CombatText.add(global_position + Vector2(0, -92), "+%d" % n, col)
	if contar and n > 0:
		Medidor.cura(n)


## Círculo no chão em volta de quem conjura: maior quanto mais alta a magia.
static func conjurar_fx(pai: Node, pos: Vector2, id: String, tier: int, els: Array) -> void:
	var fundida := id.begins_with("fus:")
	if (tier < 2 and not fundida) or id in ["fogo:2", "fogo:3", "fogo:4", "fogo:6", "lava:2", "lava:3", "lava:4", "lava:6", "agua:2", "agua:3", "agua:4", "agua:6", "gelo:2", "gelo:3", "gelo:4", "gelo:6", "vento:2", "vento:3", "vento:4", "vento:6", "raio:1", "raio:2", "raio:3", "raio:4", "raio:6", "natureza:1", "natureza:2", "natureza:3", "natureza:4", "natureza:6", "terra:1", "terra:2", "terra:3", "terra:4", "terra:6"]:   # estas têm o círculo novo (fogo_fx.gd)
		return
	SpellArt.MagiaFx.circulo(pai, pos, 40.0 + tier * 5.0 + (22.0 if fundida else 0.0), els, 0.9, 0.9)
	if tier >= 6 or fundida:
		SpellArt.MagiaFx.carga(pai, pos + Vector2(0, -40), els, 2.2)
