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
	bar = BarraMagias.arrumar(Spells.default_bar(classe, vocacao), vocacao)
	barra_vistas = {}
	barra_braco = true
	barra_antes = []


func elem_a() -> String:
	return Spellbook.elements_of(classe)[0]


## Cor da classe nos efeitos do corpo (retorno, subida de nível).
func cor_classe() -> Color:
	return Pilares.VOCACOES.necromancer.cor if vocacao == "necromancer" else Spellbook.ELEMENTS[elem_a()].cor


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
	HouseStore.carregar()  # antes de qualquer gravação: honra o recibo do baú, se ficou algum
	vocacao = str(Chars.info(Chars.slot).get("vocacao", ""))
	aparencia = Aparencia.valida(Chars.info(Chars.slot).get("aparencia", {}))
	if not Pilares.VOCACOES.has(vocacao):
		vocacao = ""
	_reset_skills()
	chefes_mortos = []
	pontos = {}
	prof = {}
	ferramentas = []
	fazenda = {}
	colheita = {}
	fazenda_tick = 0
	plantio = {}
	coleta_auto = ""
	cidade = {}
	Settings.do_personagem(Chars.path())
	var c := ConfigFile.new()
	var abriu := c.load(Chars.path())
	if FileAccess.file_exists(Chars.path()) and (abriu != OK or not c.has_section("jogador")):      # gravação cortada no meio: vale a cópia de antes
		abriu = c.load(Chars.path() + ".copia")
	if abriu == OK:
		chefes_mortos = Array(c.get_value("jogador", "chefes", []))
		ferramentas = Array(c.get_value("jogador", "ferramentas", []))
		armadura = str(c.get_value("jogador", "armadura", ""))
		if not Papeis.ARMADURAS.values().has(armadura):
			armadura = ""
		var pf = c.get_value("jogador", "profissoes", {})
		prof = pf if pf is Dictionary else {}
		var fz = c.get_value("jogador", "fazenda", {})
		fazenda = fz if fz is Dictionary else {}
		var al = c.get_value("jogador", "almas", {})
		colheita = al if al is Dictionary else {}
		var pt = c.get_value("jogador", "plantio", {})
		plantio = pt if pt is Dictionary else {}
		coleta_auto = str(c.get_value("jogador", "coleta_auto", ""))
		var cd = c.get_value("jogador", "cidade", {})
		cidade = cd if cd is Dictionary else {}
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
		visuais = {}
		var vz = c.get_value("jogador", "visuais", [])
		for v in vz if vz is Array else []:
			Transmog._por(visuais, str(v))
		transmog = Transmog.valida(c.get_value("jogador", "transmog", {}), visuais)
		var tk = c.get_value("jogador", "tarefa", {})
		task = tk if tk is Dictionary and tk.has("type") and Monster.TYPES.has(str(tk.type)) else {}
		quests_done = int(c.get_value("jogador", "missoes", 0))
		quests_ilhas = int(c.get_value("jogador", "missoes_ilhas", 0))
		mochila = clampi(int(c.get_value("jogador", "mochila", 0)), 0, Mochilas.QUANTAS)
		espaco_bolsa = clampi(int(c.get_value("jogador", "espaco_bolsa", 0)), 0, 110)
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
		cantil = clampi(int(c.get_value("jogador", "cantil", Cantil.USOS)), 0, Cantil.USOS)
		# a promoção passou do nível 60 para o 250: quem está abaixo volta a falar com o regente quando chegar lá
		mago_real = bool(c.get_value("jogador", "mago_real", false)) and Rules.level_for(xp) >= Pilares.NIVEL_REI
		var bb = c.get_value("jogador", "barra", [])
		# já foram 24 casas (até a v0.26.74), 36 (v0.26.75) e 48 (v0.26.78): com elas cheias, as magias que ficaram de fora entram nas novas
		var sem_espaco: bool = bb is Array and bb.size() in [24, 36, 48] and not bb.has("")
		if bb is Array and bb.size() in [8, 16, 24, 36, 48, 54, BARRA]:
			bar = bb.map(func(x): return "necro:magos" if str(x) == "necro:explosao" else str(x))      # trocada em 25/12/2026
			if bar.size() == 16:
				# barra antiga (8 + 8): a fileira de cima passa a começar na casa 13
				bar = bar.slice(0, 8) + ["", "", "", ""] + bar.slice(8, 16)
			while bar.size() < BARRA:
				bar.append("")  # casas novas começam vazias
			if vocacao == "necromancer":      # até a v0.26.52 o ataque e a cura dele eram os do Fogo e da Luz
				for par in [["fogo:1", "necro:osso"], ["luz:1", "necro:gole"]]:
					var onde: int = bar.find(par[0])
					if onde >= 0 and not bar.has(par[1]):
						bar[onde] = par[1]
				var esc: int = bar.find("necro:escudo")      # 26/12/2026: no nível 8 agora vem a armadura
				if esc >= 0 and level < Progressao.nivel("necro:escudo", vocacao) and not bar.has("necro:armadura"):
					bar[esc] = "necro:armadura"
			# magias da outra classe (e as invocações) saem da barra
			bar = bar.map(func(x): return x if x == "" or Pilares.permitida(x, vocacao) else "")
			if bar.all(func(x): return x == ""):
				var inicial := Spells.default_bar(classe, vocacao)
				for ib in inicial.size():
					bar[ib] = inicial[ib]
		barra_braco = bool(c.get_value("jogador", "barra_braco", false)) or not Pilares.VOCACOES.has(vocacao)
		barra_antes = Array(c.get_value("jogador", "barra_antes", []))
		if not barra_braco:      # 25/12/2026: cada fileira passou a ser de um braço da espiral; arruma uma vez, com volta em Ajustes, Teclas
			barra_braco = true
			barra_antes = bar.duplicate()
			bar = BarraMagias.arrumar(bar, vocacao)
		barra_vistas = {}
		for bv in ([] if sem_espaco else c.get_value("jogador", "barra_vistas", [])):
			barra_vistas[str(bv)] = true
		var sk = c.get_value("jogador", "habilidades", {})
		var mv := int(c.get_value("jogador", "magias_v", 1))
		if sk is Dictionary:
			if mv >= 3:
				for k in skills:
					if sk.get(k) is Array and sk[k].size() == 2:
						skills[k] = [maxi(1, int(sk[k][0])), float(sk[k][1])]
			else:
				_migrate_magia(sk, mv)
		# cada elemento treinava à parte: o nível mágico único começa no maior deles
		for el in niveis_el:
			if int(niveis_el[el][0]) > magia():
				skills.magia = [int(niveis_el[el][0]), 0.0]
	level = Rules.level_for(xp)
	call("renovar_itens")
	_aposentar_bau.call_deferred()      # depois de tudo lido: ele grava o personagem junto
	_apply_test_max()
	novas_na_barra()
	_recalc()
	hp = max_hp
	mp = max_mp


func _aposentar_bau() -> void:
	var ganho := HouseStore.aposentar_itens(self)
	if ganho > 0:
		Registro.add("item", "Peças antigas repetidas do baú viraram %d de ouro." % ganho)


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
	if segura_save > 0:
		return
	compactar_bolsa()
	var c := ConfigFile.new()
	c.set_value("jogador", "mundo", Chars.MUNDO)
	c.set_value("jogador", "chefes", chefes_mortos)
	c.set_value("jogador", "profissoes", prof)
	c.set_value("jogador", "ferramentas", ferramentas)
	c.set_value("jogador", "fazenda", fazenda)
	c.set_value("jogador", "almas", colheita)
	c.set_value("jogador", "plantio", plantio)
	c.set_value("jogador", "coleta_auto", coleta_auto)
	c.set_value("jogador", "cidade", cidade)
	c.set_value("jogador", "pontos", pontos)
	c.set_value("jogador", "portais_v", 1)
	c.set_value("jogador", "classe", classe)
	if vocacao != "":
		c.set_value("jogador", "vocacao", vocacao)
	c.set_value("jogador", "nome", Chars.nome)
	c.set_value("jogador", "aparencia", aparencia)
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
	c.set_value("jogador", "armadura", armadura)
	c.set_value("jogador", "barra", bar)
	c.set_value("jogador", "barra_braco", barra_braco)
	c.set_value("jogador", "barra_antes", barra_antes)
	c.set_value("jogador", "barra_vistas", barra_vistas.keys())
	c.set_value("jogador", "tarefa", task)
	c.set_value("jogador", "missoes", quests_done)
	c.set_value("jogador", "missoes_ilhas", quests_ilhas)
	c.set_value("jogador", "mochila", mochila)
	c.set_value("jogador", "mochila_missao", mochila_missao)
	c.set_value("jogador", "espaco_bolsa", espaco_bolsa)
	c.set_value("jogador", "premios", premios)
	c.set_value("jogador", "saciedade", saciedade)
	c.set_value("jogador", "sede", sede)
	c.set_value("jogador", "cantil", cantil)
	c.set_value("jogador", "mago_real", _real.get("mago_real", mago_real))
	c.set_value("jogador", "magias_nivel", spell_pts)
	c.set_value("jogador", "variantes", variantes)
	c.set_value("jogador", "bolsa", bag)
	c.set_value("jogador", "saque", loot)
	c.set_value("jogador", "equip", equipment.to_ids())
	Transmog.anotar(self)
	c.set_value("jogador", "visuais", visuais.keys())
	c.set_value("jogador", "transmog", transmog)
	if not bau_recibo.is_empty():
		c.set_value("jogador", "bau_recibo", bau_recibo)
	if not dead:
		c.set_value("jogador", "posicao", Iso.to_grid(global_position))
		c.set_value("jogador", "mapa", map_hash)
	Settings.gravar(c, Chars.path())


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
	Aparencia.aplicar(visual, aparencia)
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
		_bolsa_inicial()
	# os desenhos dos conjuntos que tem (e do próximo) vêm do servidor antes de precisar
	for id in bag:
		if str(id).begins_with("classe."):
			ItemDB.Classe.Arte.adiantar(ItemDB.Classe.conjunto(str(id)))
	if ItemDB.Classe.nivel_para(level, vocacao) > 0:
		ItemDB.Classe.Arte.adiantar("%s_%d" % [vocacao, ItemDB.Classe.nivel_para(level, vocacao)])
	equipment.equipment_changed.connect(func(_s, _i): _recalc())
	Transmog.reunir(self)
	Transmog.ligar(self)
	_recalc()
	_aura = StatusAura.new()
	add_child(_aura)
	var dfx: Node2D = preload("res://scripts/world/estado_fx.gd").Jogador.new()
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


## Parado, o jogador olha para o alvo e vira junto se ele andar. Andando, olha para onde anda (character/actor.gd).
func _encara() -> Node2D:
	return foe if _alive_foe() else null


func _alive_foe() -> bool:
	return foe != null and is_instance_valid(foe) and not foe.dead and on_screen(foe)


## Nível mágico, um só para todas as magias: sobe com o uso e aumenta o dano e a cura. Não libera magia nenhuma
## (quem libera é o nível do personagem: scripts/game/progressao.gd).
func magia() -> int:
	return int(skills.magia[0]) if skills.has("magia") else 1


## Nível que vale para um elemento (o mágico, se a classe usa o elemento) ou para a Defesa.
func elem_level(el: String) -> int:
	if Spellbook.ELEMENTS.has(el):
		return magia() if vocacao == "necromancer" or pilar_ativo(Pilares.do_elemento(el)) else 0
	return int(skills[el][0]) if skills.has(el) else 0


## Nível do personagem que abre a magia (ou a leva ao nível `n`).
func magic_req(id: String, n := 1) -> int:
	return Progressao.nivel(id, vocacao, classe, n)


## A magia (id) está liberada para este personagem?
func spell_unlocked(id: String) -> bool:
	return spell_up(id) > 0


## Nível da magia (1 a 5; 0 = fechada), pelo nível do personagem. As primordiais pedem também a promoção.
func spell_up(id: String) -> int:
	if id == "fus:3" or Spells.get_spell(id, classe).is_empty() or not Pilares.permitida(id, vocacao):
		return 0  # fus:3 = escudo fundido, removido
	if id.begins_with("prim:") and not mago_real:
		return 0
	return Progressao.grau(id, vocacao, classe, level)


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
	if is_instance_valid(_ret_portal):
		_ret_portal.fechar()
		_ret_portal = null
	if motivo != "":
		_msg(motivo, Color(1.0, 0.7, 0.55))


## Texto de requisito de uma magia bloqueada.
func spell_req(id: String) -> String:
	if Spells.get_spell(id, classe).is_empty():
		return ""
	var nv := magic_req(id)
	if not Pilares.permitida(id, vocacao) or nv >= Progressao.NUNCA:
		return "outra classe"
	if id.begins_with("prim:") and not mago_real:
		return "nível %d e o título de %s (regente, nível %d)" % [nv, titulo_primordial(), Pilares.NIVEL_REI]
	return "nível %d" % nv


## "Arcanista Primordial", "Druida Primordial"...
func titulo_primordial() -> String:
	return "%s Primordial" % (str(Pilares.VOCACOES[vocacao].nome) if Pilares.VOCACOES.has(vocacao) else "Mago")


## Nível que entra na conta de dano e cura: o mágico; as misturas somam os dois elementos.
func magic_level(s: Dictionary) -> float:
	var ml := float(magia())
	return maxf(ml, ml * 2.0 - 30.0) if str(s.get("id", "")).begins_with("fus:") else ml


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


## Elemento das magias do Necromancer -> o atributo das runas e joias dele que as fortalece.
const SOMBRIO := {"morte": "osso", "escuridao": "sombra", "sangue": "sangue"}


## Runas e joias de sangue: cada golpe do Necromancer devolve um pouco de vida. No máximo 5% da vida por segundo.
func roubar_vida(n: int) -> void:
	var s := float(sombrio.sangue)
	if s <= 0.0 or dead or hp >= max_hp:
		return
	var agora := Time.get_ticks_msec() / 1000.0
	var por_s := max_hp * minf(0.05, s * 0.0005)
	_roubo = maxf(_roubo, agora - 1.0)          # conta de gotejamento: até 1 segundo guardado
	var cabe := (agora - _roubo) * por_s
	var cura := minf(cabe, float(n) * s / 1000.0)
	if cura >= 1.0:
		_roubo += cura / por_s
		hp = minf(max_hp, hp + cura)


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
	var cura := str(s.get("type", "")) == "heal"
	for e in s.els:
		bonus += float(g.get(SOMBRIO.get(e, e), 0))
	if vocacao == "necromancer":
		bonus += float(g.get("sombra", 0)) / 3.0
	p *= 1.0 + bonus / 100.0
	# multiplicadores do editor: dano ou cura da classe e força do elemento
	var el := str(s.els[0]) if not s.els.is_empty() else ""
	p *= Ajustes.classe(classe, "cura" if el == "luz" or (el == "sangue" and cura) else "dano")
	p *= float(Ajustes.secao("elementos").get(el, {}).get("forca", 1.0))
	if str(s.get("type", "")) != "summon" and Recargas.grupo(sid, s) == "ataque":
		p *= Recargas.forca(vocacao, level)
	p *= Livros.forca_tipo(self, Livros.tipo_de(s))  # páginas escritas no livro
	return p * (1.25 if buff_t > 0.0 else 1.0) * gm_dano


## Arruma a barra de novo, uma fileira por braço da espiral, com todas as magias já abertas. A de antes fica guardada.
func arrumar_barra() -> void:
	var todas: Array = Progressao.da_classe(vocacao).filter(spell_unlocked)
	var tem := bar.map(func(x): return Progressao._chave(str(x), classe))
	barra_antes = bar.duplicate()
	bar = BarraMagias.arrumar(bar + todas.filter(func(x): return not tem.has(x)), vocacao)
	call("save")


func desarrumar_barra() -> void:
	if barra_antes.is_empty():
		return
	var agora := bar.duplicate()
	bar = barra_antes.duplicate()
	while bar.size() < BARRA:
		bar.append("")
	barra_antes = agora
	call("save")


## Toda magia que abre entra sozinha em um espaço vazio da fileira do elemento dela, uma vez só; com a barra cheia, fica no Grimório.
## Com o Game Master ligado (nível emprestado) nada muda.
func novas_na_barra(avisar := false) -> void:
	if not _real.is_empty():
		return
	while bar.size() < BARRA:
		bar.append("")
	var tem := bar.map(func(x): return Progressao._chave(str(x), classe))
	for id: String in Progressao.da_classe(vocacao):
		if barra_vistas.has(id) or not spell_unlocked(id):
			continue
		barra_vistas[id] = true
		if tem.has(id):
			continue
		var casa_livre := BarraMagias.casa_para(bar, id, vocacao)
		var nome_m := str(Spells.get_spell(id, classe).get("nome", id))
		if casa_livre >= 0:
			bar[casa_livre] = id
		if avisar:
			Registro.add("aviso", ("%s entrou na casa %d da barra." % [nome_m, casa_livre + 1]) if casa_livre >= 0 else "%s: a barra está cheia, arraste do Grimório." % nome_m)


## Ao subir de nível: avisa as magias novas e as que melhoraram.
func _anunciar_magias(de: int, ate: int) -> void:
	if vocacao == "necromancer":
		load("res://scripts/game/necromante.gd").atualizar(self)
	novas_na_barra(true)
	var y := -170.0
	for nv in Progressao.novidades(vocacao, de, ate):
		var id := str(nv.id)
		var sp := Spells.get_spell(id, classe)
		if sp.is_empty() or id.begins_with("prim:") and not mago_real:
			continue
		var txt := "NOVA MAGIA: %s!" % sp.nome if int(nv.grau) == 1 or id.begins_with("prim:") else "%s: nível %d" % [sp.nome, int(nv.grau)]
		Registro.add("aviso", txt)
		if y > -260.0:      # num salto grande de nível, só as primeiras aparecem na tela
			CombatText.add(global_position + Vector2(0, y), txt, (sp.color as Color).lightened(0.3), true)
			y -= 20.0
	if de < Pilares.NIVEL_REI and ate >= Pilares.NIVEL_REI and not mago_real:
		var aviso := "Fale com o regente: você já pode virar %s!" % titulo_primordial()
		Registro.add("aviso", aviso)
		CombatText.add(global_position + Vector2(0, -210), aviso, Color(0.85, 0.65, 1.0), true)


## Níveis que cada elemento tinha até a v0.26.45 (elemento -> [nível, xp]). Sem uso: ficam guardados no arquivo.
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


func skill_gain(k: String, amt: float) -> void:
	# qualquer magia (dos dois elementos e da Luz) sobe o mesmo nível mágico
	if Spellbook.ELEMENTS.has(k) or ["morte", "sangue", "escuridao"].has(k):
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
		var col: Color = cor_classe() if k == "magia" else Color(1, 0.78, 0.25)
		CombatText.add(global_position + Vector2(0, -118), "%s %d!" % [Rules.skill_name(k), sk[0]], col.lightened(0.2), true)
		SpellFx.level_up(get_parent(), global_position, col)


func _heal(v: float, col := Color(0.4, 1, 0.5), contar := true) -> void:
	if pvp_t > 0.0:      # em luta com outro jogador a cura vale menos, senão ninguém cai
		v *= 0.4
	var n := int(round(v))
	hp = minf(max_hp, hp + n)
	CombatText.add(global_position + Vector2(0, -92), "+%d" % n, col)
	if contar and n > 0:
		Medidor.cura(n)


## Energia que se junta em quem conjura: maior quanto mais alta a magia.
static func conjurar_fx(pai: Node, pos: Vector2, id: String, tier: int, els: Array) -> void:
	var fundida := id.begins_with("fus:")
	if (tier < 2 and not fundida) or id.begins_with("necro:") or Pilares.DO_NECROMANCER.has(id) or id == Pilares.CORUJA or id in ["fogo:2", "fogo:3", "fogo:4", "fogo:6", "lava:2", "lava:3", "lava:4", "lava:6", "agua:2", "agua:3", "agua:4", "agua:6", "gelo:2", "gelo:3", "gelo:4", "gelo:6", "vento:2", "vento:3", "vento:4", "vento:6", "raio:1", "raio:2", "raio:3", "raio:4", "raio:6", "natureza:1", "natureza:2", "natureza:3", "natureza:4", "natureza:6", "terra:1", "terra:2", "terra:3", "terra:4", "terra:6"]:   # estas têm o círculo novo (fogo_fx.gd)
		return
	SpellArt.MagiaFx.conjurar(pai, pos, 52.0 + tier * 5.0 + (22.0 if fundida else 0.0), els)
	if tier >= 6 or fundida:
		SpellArt.MagiaFx.carga(pai, pos + Vector2(0, -40), els, 2.2)


## Personagem novo: o que já vem na bolsa e no corpo.
func _bolsa_inicial() -> void:
	bag = START_BAG.duplicate()
	if Pilares.VOCACOES.has(vocacao):      # começa vestido com o conjunto de nível 1 da classe
		var kit: Array = ItemDB.Classe.kit(1, vocacao)
		if Vila.ativa(self):      # no treinamento a roupa é simples e a arma vem na bolsa: vestir é um dos passos
			bag.assign(kit.filter(func(i): return str(i).get_slice(".", 3) == "arma"))
			equipment.load_ids({})
			return
		bag.assign(kit)
		equipment.load_ids({})
		for id in kit:
			equipment.equip(ItemDB.get_item(id))
		call("vestir_mochila")
	else:
		for id in start_items:
			if not bag.has(str(id)):
				bag.append(str(id))
