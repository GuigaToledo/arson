## Parte 5 de 7 de player.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/character/player_p4.gd"


## Lutando no automático ele decide três vezes mais rápido, para não perder tempo entre uma magia e outra.
func _em_luta_auto() -> bool:
	return bool(Settings.auto.ataque) and _alive_foe()


## Automação (menu → Automação): cada item liga e desliga sozinho, como na versão 3D.
func _auto_play(delta: float) -> void:
	_auto_t -= delta
	if _auto_t > 0.0 or dead:
		return
	_auto_t = 0.05 if _em_luta_auto() else 0.15
	var A := Settings.auto
	_sabio_tick()
	var hp_pct := hp * 100.0 / max_hp
	# cura: a magia de cura (Luz 1 ou 4) que estiver na barra
	var heal_id := melhor_cura() if A.cura and hp_pct <= float(A.cura_pct) else ""
	if heal_id == "" and A.cura and hp_pct <= float(A.cura_pct):      # nenhuma pronta: a primeira da barra diz quanta mana falta
		for id in bar:
			var hs := Spells.get_spell(str(id), classe)
			if not hs.is_empty() and hs.type == "heal" and spell_unlocked(str(id)):
				heal_id = str(id)
				break
	if A.pocao_vida and hp_pct <= float(A.pocao_vida_pct) and _pot_cd <= 0.0:
		use_pot("hp")
	if ret_t > 0.0:
		return  # a automação não interrompe o retorno
	# treino de magia: mana cheia -> lança a magia escolhida
	if A.get("treino", false) and _action_time <= 0.0 and mp >= max_mp - 0.5:
		var tid := str(A.get("treino_id", ""))
		if tid == "luz:1" and vocacao == "necromancer":
			tid = "necro:gole"
		var ts := Spells.get_spell(tid, classe)
		if not ts.is_empty() and spell_unlocked(tid) and recarga(tid) <= 0.0 and (not Spells.is_attack(ts) or _alive_foe()):
			if lancar_auto(tid):
				return
	# escudo na barra: ativa sozinho e de novo sempre que quebra ou acaba
	if A.get("escudo_auto", true) and (not shield_mana or armadura == "") and _action_time <= 0.0:
		for id in bar:
			var sh := magia_variada(str(id))
			if not sh.is_empty() and ((sh.type == "shield" and not shield_mana and mp > max_mp * 0.5) or (sh.type == "armadura" and armadura == "")) and spell_unlocked(str(id)) and recarga(str(id)) <= 0.0 and mp >= float(sh.mana):
				if lancar_auto(str(id)):
					return
	if A.cura and heal_id != "" and hp_pct <= float(A.cura_pct) and recarga(heal_id) <= 0.0 and _action_time <= 0.0:
		var hm := float(Spells.get_spell(heal_id, classe).mana)
		if mp < hm and A.pocao_mana and _pot_cd <= 0.0:
			use_pot("mp")
		if mp >= hm and lancar_auto(heal_id):
			return
	if A.pocao_mana and mp * 100.0 / max_mp <= float(A.pocao_mana_pct) and _pot_cd <= 0.0:
		use_pot("mp")
	# treinando num boneco e aparece um monstro de verdade no alcance: vira para ele e o mata; quando não
	# houver mais nenhum à vista, o ataque automático volta ao boneco (bloco logo abaixo)
	if (A.ataque or A.alvo) and _alive_foe() and _boneco(foe):
		var pular := {}
		for m in _monsters():
			if _boneco(m):
				pular[m] = true
		var real := _nearest_to(global_position, 12.0, pular)
		if real != null and not Rules.is_safe(real.global_position):
			foe = real
	# com o ataque automático ligado, um boneco de treino à vista vira alvo sozinho (se não há outro alvo)
	if A.ataque and not _alive_foe():
		var vr := view_world_rect().grow(-12.0)
		var melhor: Node2D = null
		var bd := 12.0
		for m in _monsters():
			if _boneco(m) and not m.dead and vr.has_point(m.global_position + Vector2(0, -24)):
				var dm := Rules.gdist(global_position, m.global_position)
				if dm < bd:
					bd = dm
					melhor = m
		if melhor != null:
			foe = melhor
	# na cidade a automação só treina no boneco que você escolheu
	var na_cidade := Rules.is_safe(global_position)
	if na_cidade and not (_alive_foe() and _boneco(foe)):
		return
	if A.alvo and not na_cidade:
		# sempre o inimigo mais próximo; só troca se o novo estiver claramente mais perto (evita ficar pulando)
		var near := _nearest_to(global_position, 12.0, {})
		# perseguindo o alvo que eu escolhi, um mais perto não toma o lugar dele
		if near and near != foe and not (bool(A.get("perseguir", false)) and _alive_foe() and foe == alvo_mao):
			if not _alive_foe() or Rules.gdist(global_position, near.global_position) + 0.6 < Rules.gdist(global_position, foe.global_position):
				foe = near
	if A.get("summon_auto", true) and not na_cidade:
		_auto_summon()
	# no ataque automático, as magias de Luz entram sozinhas (cura, bênçãos e proteções)
	if A.ataque and not na_cidade and _action_time <= 0.0 and _auto_luz():
		return
	if A.ataque and not na_cidade and _action_time <= 0.0 and _sabio_controle():
		return
	if A.ataque and not na_cidade and _alive_foe() and _action_time <= 0.0 and _auto_prim():
		return
	if not A.ataque or not _alive_foe() or _action_time > 0.0:
		return
	if invis and hp < max_hp * 0.5:
		return  # escondido para se recuperar: atacar quebraria a invisibilidade
	var dd := Rules.gdist(global_position, foe.global_position)
	var escolha := escolher_ataque(dd)
	# falta mana para a melhor magia pronta: bebe a poção (se a automação deixar)
	if A.pocao_mana and _pot_cd <= 0.0 and mp < mana_do_melhor(dd):
		use_pot("mp")
		escolha = escolher_ataque(dd)
	if escolha != "":
		lancar_auto(escolha)


## Grande Sábio: painel (criado na primeira fala) e fala com etiqueta (Aviso, Análise, Resposta).
var sabio_ui = null
var _sabio_foe_id := 0
var _sabio_missao := false


func sabio_fala(etiqueta: String, texto: String, chave := "", espera := 0.0) -> void:
	if not bool(Settings.auto.get("sabio", true)):
		return
	if sabio_ui == null or not is_instance_valid(sabio_ui):
		sabio_ui = (load("res://scripts/ui/sabio_painel.gd") as GDScript).new()
		add_child(sabio_ui)
	sabio_ui.nivel = level
	sabio_ui.falar(etiqueta, texto, chave, espera)


## Resposta do guia (0 = o que faço agora, 1 = como fico mais forte, 2 = onde acho o monstro).
func sabio_pergunta(i: int) -> void:
	sabio_fala("Resposta", Sabio.guia(self, i))


func _sabio_tick() -> void:
	if not bool(Settings.auto.get("sabio", true)):
		return
	if hp * 100.0 / max_hp <= 25.0:
		sabio_fala("Aviso", "Sua vida está baixa. Recue ou use uma cura.", "vida", 12.0)
	if mp * 100.0 / max_mp <= 15.0:
		sabio_fala("Aviso", "Sua mana está acabando.", "mana", 15.0)
	var feita := not task.is_empty() and Quests.completa(task, self)
	if feita and not _sabio_missao:
		sabio_fala("Aviso", "Missão cumprida! Volte até Elyra.", "quest", 5.0)
	_sabio_missao = feita
	if _alive_foe() and not _boneco(foe) and not sabio_mortos.has(str(foe.mtype)) and foe.get_instance_id() != _sabio_foe_id:
		_sabio_foe_id = foe.get_instance_id()
		sabio_fala("Análise", Sabio.analise(foe, level), "analise", 4.0)


func _process(delta: float) -> void:
	# área visível do mundo (com margem) para não desenhar o que está fora da tela
	var vp := get_viewport()
	var inv := vp.get_canvas_transform().affine_inverse()
	CharacterVisual.view_rect = (inv * Rect2(Vector2.ZERO, vp.get_visible_rect().size)).grow(160.0)
	esq_cd = maxf(0.0, esq_cd - delta)
	_esq_imune = maxf(0.0, _esq_imune - delta)
	if dead:
		rev_alvo = null
		rev_prog = 0.0
		if caido_t > 0.0:
			caido_t -= delta
			anim = "death"
			visual.tick(delta, facing, anim, 0.0)
			if caido_t <= 0.0 or not _tem_socorro():
				caido_t = 0.0
				_morrer(_caido_por)
		return
	_tick_reanimar(delta)
	var fome_x := (Comida.REGEN if saciedade > 0.0 else 1.0) * (2.0 if mago_real else 1.0) * (0.5 if sede <= 0.0 else 1.0)
	saciedade = maxf(0.0, saciedade - delta)
	_tick_fome(delta)
	mp = minf(max_mp, mp + delta * Ajustes.classe(classe, "mana_seg") * fome_x)
	hp = minf(max_hp, hp + delta * Ajustes.classe(classe, "vida_seg") * (3.0 if Rules.in_city(global_position) else 1.0) * fome_x)
	for k in cds:
		cds[k] = maxf(0.0, float(cds[k]) - delta * NecroEstados.ritmo(self))
	_pot_cd -= delta
	if _fila != "":
		_fila_t -= delta
		if _fila_t <= 0.0:
			_fila = ""
		elif recarga(_fila) <= 0.0 and _action_time <= 0.0:
			var vez := _fila
			_fila = ""
			cast_spell(vez)
	_tick_retorno(delta)
	combo_t = maxf(0.0, combo_t - delta)
	_auto_attack(delta)
	_auto_play(delta)
	_tick_states(delta)
	_save_t -= delta
	if _save_t <= 0.0:
		_save_t = 10.0
		save()


func _init() -> void:
	body_colors = {
		"skin": Color(0.09, 0.085, 0.09),
		"under": Color(0.11, 0.1, 0.1),
		"hair": Color(0.07, 0.065, 0.07),
		"eyes": Color(1.0, 0.62, 0.15),
		"glow_eyes": true,
		"core": true,
	}
	body_path = "res://assets/personagens/mago/corpo.tres"
	start_items = ItemDB.Classe.kit(1, "arcanista")


func espacos() -> int:
	var costas: EquipmentItem = equipment.get_item(EquipSlot.Slot.BACKPACK) if equipment else null
	return Mochilas.espacos(mochila) + espaco_bolsa + (int(costas.stats.get("espacos", 0)) if costas != null else 0)


func usados_de(itens: Array, saque: Dictionary) -> int:
	var n := (1 if hp_pot > 0 else 0) + (1 if mp_pot > 0 else 0)
	var vestidos := equipment.to_ids().values() if equipment else []
	for id in itens:
		if not vestidos.has(str(id)):
			n += 1
	for k in saque:
		n += int(ceil(float(saque[k]) / Loot.STACK))
	return n


## Espaços ocupados: equipamentos guardados, pilhas de poção e pilhas de saque.
func usados() -> int:
	return usados_de(bag, loot)


func cheia() -> bool:
	return usados() >= espacos()


func avisar_cheia() -> void:
	if Time.get_ticks_msec() - _aviso_cheia < 6000:
		return
	_aviso_cheia = Time.get_ticks_msec()
	Registro.add("aviso", "Mochila cheia!")
	_msg("Mochila cheia! Venda no Brann ou faça a missão de Chefe na guilda.")


## Pede à guilda a missão da próxima mochila. "" = aceita; senão o motivo.
func aceitar_mochila() -> String:
	if mochila >= Mochilas.QUANTAS:
		return "Você já tem a maior mochila que existe."
	if not mochila_missao.is_empty():
		return "Você já está com essa missão."
	var m := Mochilas.missao(mochila + 1)
	if level < int(m.nivel):
		return "A próxima mochila é para o nível %d (você está no %d)." % [int(m.nivel), level]
	mochila_missao = {"ordem": mochila + 1, "feito": false}
	save()
	return ""


func entregar_mochila() -> bool:
	if not bool(mochila_missao.get("feito", false)):
		return false
	mochila = int(mochila_missao.ordem)
	mochila_missao = {}
	vestir_mochila()
	save()
	return true


func _contar_chefe_mochila(tipo: String) -> void:
	if mochila_missao.is_empty() or bool(mochila_missao.feito):
		return
	if tipo == "" or tipo != str(Mochilas.missao(int(mochila_missao.ordem)).get("chefe", "")):
		return
	var perto: Node2D = null      # quem morreu foi o desse tipo que está mais perto daqui
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.mtype == tipo and not m.reserva and (perto == null or global_position.distance_squared_to(m.global_position) < global_position.distance_squared_to(perto.global_position)):
			perto = m
	if perto == null or Mochilas.vale(int(mochila_missao.ordem), tipo, int(perto.level)):
		mochila_missao.feito = true
		CombatText.add(global_position + Vector2(0, -175), "Chefe derrotado! Busque sua mochila com Elyra", Color(1, 0.9, 0.5), true)
		save()


func add_loot(id: String, q := 1) -> bool:
	if has_meta("empregado"):      # colhido por gente contratada: vai na carga dela
		load("res://scripts/game/empregados.gd").carregar(self, str(get_meta("empregado")), id, q)
		return true
	if not _por_loot(id, q):
		return false
	Vila.material(self, id, q)
	return true


func _por_loot(id: String, q: int) -> bool:
	var tem := int(loot.get(id, 0))
	var novas := int(ceil(float(tem + q) / Loot.STACK)) - int(ceil(float(tem) / Loot.STACK))
	if novas > 0 and usados() + novas > espacos():
		# sem espaço: com casa comprada o material vai sozinho para o baú
		if HouseStore.transbordar_saque(id, q):
			Registro.add("saque", "Saque: +%d %s (foi para o baú)" % [q, Loot.nome(id)])
			CombatText.add(global_position + Vector2(0, -136), "+%d %s (baú)" % [q, Loot.nome(id)], Loot.cor(id).lightened(0.3))
			_conta_na_missao(id, q)
			return true
		avisar_cheia()
		return false
	loot[id] = tem + q
	Registro.add("saque", "Saque: +%d %s" % [q, Loot.nome(id)])
	CombatText.add(global_position + Vector2(0, -136), "+%d %s" % [q, Loot.nome(id)], Loot.cor(id).lightened(0.3))
	_conta_na_missao(id, q)
	return true


## Missão de coleta da Elyra: conta os itens que caem depois de aceitar (na mochila ou direto para o baú).
func _conta_na_missao(id: String, q: int) -> void:
	if not task.is_empty() and str(task.get("kind", "matar")) == "matar" and task.has("need_item") and str(task.get("item", "")) == id and int(task.get("count_item", 0)) < int(task.need_item):
		task.count_item = mini(int(task.need_item), int(task.get("count_item", 0)) + q)
		if Quests.completa(task, self):
			CombatText.add(global_position + Vector2(0, -156), "Missão concluída! Volte até Elyra", Color(1, 0.9, 0.5), true)
	if not task.is_empty() and str(task.get("kind", "matar")) == "coletar" and str(task.get("item", "")) == id and int(task.count) < int(task.need):
		task.count = mini(int(task.need), int(task.count) + q)
		if int(task.count) >= int(task.need):
			CombatText.add(global_position + Vector2(0, -156), "Coleta concluída! Volte até Elyra", Color(1, 0.9, 0.5), true)


## Tira `q` unidades de um material da mochila.
func _tirar_loot(id: String, q: int) -> void:
	var resta := int(loot.get(id, 0)) - q
	if resta > 0:
		loot[id] = resta
	else:
		loot.erase(id)


func owns(id: String) -> bool:
	return bag.has(id)


## Item feito para outra classe: conjunto por nível dela, ou só com bônus de elementos alheios.
func de_outro_elemento(it: EquipmentItem) -> bool:
	var da: Array = ItemDB.Classe.partes(String(it.id))
	if not da.is_empty():
		return da[1] != vocacao
	return conjuntos_da_classe().all(func(k): return Ranking.alheio(it, k))


## Conjuntos de equipamento que servem à classe (o Mago antigo usa o do próprio kit).
func conjuntos_da_classe() -> Array:
	return Pilares.VOCACOES[vocacao].saque if Pilares.VOCACOES.has(vocacao) else [classe]


## Arruma a mochila (a ordem fica salva): equipamentos do melhor para o pior (os da sua classe
## antes; nível maior primeiro e o rank desempata) e o saque do mais valioso para o menos.
## As poções ficam sempre na frente.
func organizar_mochila() -> void:
	var chaves := {}
	for id in bag:
		var it := ItemDB.get_item(str(id))
		if it != null:
			chaves[id] = {"meu": not de_outro_elemento(it), "nivel": it.level_req, "nota": Ranking.notas(it.stats, classe)}
		else:
			chaves[id] = {"meu": false, "nivel": -1, "nota": [0.0, 0.0, 0.0, 0.0, 0.0]}
	bag.sort_custom(func(a, b):
		var x: Dictionary = chaves[a]
		var y: Dictionary = chaves[b]
		if x.meu != y.meu:
			return x.meu
		if x.nivel != y.nivel:
			return x.nivel > y.nivel
		var c: int = Ranking.comparar(x.nota, y.nota)
		return c > 0 if c != 0 else str(a) < str(b))
	var saques := loot.keys()
	saques.sort_custom(func(a, b):
		var pa := Loot.preco(str(a))
		var pb := Loot.preco(str(b))
		return pa > pb if pa != pb else Loot.nome(str(a)) < Loot.nome(str(b)))
	var novo := {}
	for k in saques:
		novo[k] = loot[k]
	loot = novo
	save()


## O que o "Equipar melhores" vestiria agora: {espaço: item}.
func melhores_equipamentos() -> Dictionary:
	# sempre o item de MAIOR NÍVEL que a mochila tem para cada espaço (e que você pode vestir);
	# no empate, o melhor pelo rank de atributos. O que já está vestido também concorre.
	var cand: Array = []
	for id in bag:
		var it := ItemDB.get_item(str(id))
		if it != null and level >= it.level_req and not de_outro_elemento(it):
			cand.append(it)
	for it: EquipmentItem in equipment.all().values():
		if not cand.has(it):
			cand.append(it)
	cand.sort_custom(func(a: EquipmentItem, b: EquipmentItem) -> bool:
		if a.level_req != b.level_req:
			return a.level_req > b.level_req
		return Ranking.melhor(a, b, classe))
	var res := {}
	for it: EquipmentItem in cand:
		var s: int = it.slot
		if s == EquipSlot.Slot.RING_1 or s == EquipSlot.Slot.RING_2:
			if not res.has(EquipSlot.Slot.RING_1):
				res[EquipSlot.Slot.RING_1] = it
			elif not res.has(EquipSlot.Slot.RING_2):
				res[EquipSlot.Slot.RING_2] = it
		elif not res.has(s):
			res[s] = it
	return res


## Equipamentos que o vendedor leva no "vender tudo": nunca o que está vestido; os de outro
## elemento vão em qualquer nível; os demais só quando são mais fracos que o vestido no mesmo
## espaço e não pedem um nível maior que o dele. Espaço vazio: guarda.
func equipamentos_para_vender() -> Array:
	var vestidos := {}
	for it: EquipmentItem in equipment.all().values():
		vestidos[String(it.id)] = true
	var res := []
	for id in bag:
		var it := ItemDB.get_item(str(id))
		if it == null or vestidos.has(str(id)) or str(id).contains("~") or str(id).contains("#j."):
			continue  # itens de confecção (feitos, com runas ou joias) só se vendem um a um, à mão
		if de_outro_elemento(it):
			res.append(str(id))
			continue
		var meu: EquipmentItem = equipment.get_item(it.slot)
		if it.slot == EquipSlot.Slot.RING_1:
			# anel: só vende o que perde para os dois que estão nos dedos
			var outro: EquipmentItem = equipment.get_item(EquipSlot.Slot.RING_2)
			if outro == null:
				continue
			if meu != null and Ranking.melhor(meu, outro, classe):
				meu = outro
		if meu != null and it.level_req <= meu.level_req and Ranking.melhor(meu, it, classe):
			res.append(str(id))
	return res


## Quanto o vendedor paga por um equipamento (bem menos do que cobra).
static func preco_de_venda(it: EquipmentItem) -> int:
	var soma := 0
	for k in it.stats:
		soma += int(it.stats[k])
	return maxi(5, int(round((5.0 + it.level_req * it.level_req * 0.3 + soma) / 5.0)) * 5)


## Tem o item, ou uma versão única dele?
func owns_base(id: String) -> bool:
	return bag.any(func(x): return ItemVariants.base_id(str(x)) == id)


## "forcar": prêmios garantidos (chefe, baú, missão) entram mesmo com a mochila cheia.
## true enquanto o saque de um monstro está sendo sorteado.
var _caindo := false


## Com o filtro de saque marcado na bolsa, equipamento que cai de monstro e é abaixo do seu nível
## ou de outra classe fica para trás. Itens únicos de chefe vêm sempre.
func ignora_saque(id: String) -> bool:
	if not Settings.auto.get("so_meu_nivel", false) or id.begins_with("chefe_"):
		return false
	var it := ItemDB.get_item(id)
	return it != null and (it.level_req < level or de_outro_elemento(it))


func give_item(id: String, forcar := false) -> bool:
	id = ItemDB.Classe.renovar(id, vocacao, level)      # as peças antigas saíram do jogo
	if ItemDB.Classe.espacos_antigos(id) > 0:
		return false      # bolsa: só nas missões de chefe
	if bag.has(id) or ItemDB.get_item(id) == null:
		return false
	if _caindo and ignora_saque(id):
		return false
	if not forcar and cheia():
		if HouseStore.transbordar_item(id):
			var ib := ItemDB.get_item(id)
			CombatText.add(global_position + Vector2(0, -150), "%s (foi para o baú)" % ib.display_name, Color(1, 0.85, 0.35), true)
			Registro.add("item", "Item: %s (nível %d) foi para o baú" % [ib.display_name, ib.level_req])
			save()
			return true
		avisar_cheia()
		return false
	bag.append(id)
	var it := ItemDB.get_item(id)
	CombatText.add(global_position + Vector2(0, -150), "Novo item: %s" % it.display_name, Color(1, 0.85, 0.35), true)
	Registro.add("item", "Item: %s (nível %d)" % [it.display_name, it.level_req])
	save()
	return true


## A bolsa das costas: a da última missão de chefe. Não ocupa lugar nem se vende.
func vestir_mochila() -> void:
	var C = ItemDB.Classe
	if not C.ESTILOS.has(vocacao):
		return
	for id in bag.duplicate():
		if C.espacos_antigos(str(id)) > 0:
			espaco_bolsa = maxi(espaco_bolsa, C.espacos_antigos(str(id)))
			bag.erase(id)
	var nova: String = C.id_de(C.nivel_da_bolsa(mochila, vocacao), vocacao, "mochila")
	var atual: EquipmentItem = equipment.get_item(EquipSlot.Slot.BACKPACK)
	if atual == null or String(atual.id) != nova:
		equipment.equip(ItemDB.get_item(nova))


## Troca o que é antigo pela mesma peça do conjunto de nível 1 da classe. A repetida vira ouro. Devolve quantas trocou.
func renovar_itens() -> int:
	var C = ItemDB.Classe
	if not C.ESTILOS.has(vocacao):
		return 0
	ItemDB.vocacao = vocacao
	# bolsa de antes: guarda os espaços que ela dava
	var costas: EquipmentItem = equipment.get_item(EquipSlot.Slot.BACKPACK)
	if costas != null and bag.has(String(costas.id)):
		espaco_bolsa = maxi(espaco_bolsa, C.espacos_antigos(String(costas.id)))
	var vestidos := equipment.to_ids()
	var ids: Array = vestidos.values()
	for id in bag:
		if not ids.has(str(id)):
			ids.append(str(id))
	if not ids.any(func(i): return C.antigo(str(i))):
		vestir_mochila()
		return 0
	# cópia do personagem como estava, uma vez só
	var arq := Chars.path()
	if FileAccess.file_exists(arq) and not FileAccess.file_exists(arq + ".antes_dos_conjuntos"):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(arq), ProjectSettings.globalize_path(arq + ".antes_dos_conjuntos"))
	var tem := {}
	for id: String in ids:
		if not C.antigo(id):
			tem[id] = true
	var troca := {}
	var ouro := 0
	for id: String in ids:
		if not C.antigo(id):
			continue
		var velho := ItemDB.get_item(id)
		var novo: String = C.aposentar(id, vocacao)
		if velho == null or C.antigo(novo) or C.espacos_antigos(novo) > 0:
			troca[id] = ""
			continue
		if tem.has(novo) or (not novo.contains("~") and tem.keys().any(func(t): return ItemVariants.base_id(t) == novo)):
			troca[id] = ""
			ouro += preco_de_venda(velho)
			continue
		tem[novo] = true
		troca[id] = novo
	bag = bag.map(func(i): return troca.get(str(i), str(i))).filter(func(i): return i != "")
	for s in vestidos:
		var era := str(vestidos[s])
		if not troca.has(era):
			continue
		equipment.unequip(int(s))
		var it := ItemDB.get_item(troca[era]) if troca[era] != "" else null
		if it != null and level >= it.level_req:
			equipment.equip_to(int(s), it)
	gold += ouro
	vestir_mochila()
	var n := troca.size()
	Registro.add("item", "Suas %d peças antigas viraram peças dos conjuntos novos%s." % [n, " (as repetidas renderam %d de ouro)" % ouro if ouro > 0 else ""])
	return n


## O que a oficina entrega para esta peça da faixa `ordem`.
func peca_da_oficina(ordem: int, peca: String) -> String:
	return ItemDB.Classe.da_oficina(ordem, vocacao, peca) if ItemDB.Classe.ESTILOS.has(vocacao) else Series.id_de(ordem, classe, peca)


## Peça de conjunto por classe: só a classe dela veste.
func serve_na_classe(it: EquipmentItem) -> bool:
	var da: Array = ItemDB.Classe.partes(String(it.id))
	return da.is_empty() or da[1] == vocacao


func try_equip(it: EquipmentItem) -> bool:
	if it == null:
		return false
	if level < it.level_req:
		_msg("%s: nível %d" % [it.display_name, it.level_req])
		return false
	if not serve_na_classe(it):
		_msg("%s: só %s veste" % [it.display_name, ItemDB.Classe.NOMES[ItemDB.Classe.partes(String(it.id))[1]]])
		return false
	equipment.equip(it)
	return true


## Recarrega o progresso do arquivo (depois de importar um código).
func reload() -> void:
	_load()
	Transmog.reunir(self)
	Transmog.ligar(self)
	Aparencia.aplicar(visual, aparencia)
	foe = null


func alimentado() -> bool:
	return saciedade > 0.0


## Chance de cair uma peça do conjunto por nível (da própria classe) que ainda falta.
## Anel do nível do monstro (pode cair repetido: dá para usar dois iguais).
func _cair_anel(ordem: int, chance: float) -> void:
	if ordem < 1 or randf() >= chance:
		return
	var o := mini(ordem, Aneis.QUANTOS)
	if give_item(Aneis.copia(o)):
		CombatText.add(global_position + Vector2(0, -225), "ANEL DE NÍVEL %d!" % (o * 10), Color(1, 0.85, 0.4), true)


## Amuleto do nível do monstro.
func _cair_amuleto(ordem: int, chance: float) -> void:
	if ordem < 1 or randf() >= chance:
		return
	var id := Amuletos.id_de(mini(ordem, Amuletos.QUANTOS))
	if not bag.has(id) and give_item(id):
		CombatText.add(global_position + Vector2(0, -245), "AMULETO DE NÍVEL %d!" % (mini(ordem, Amuletos.QUANTOS) * 10), Color(0.8, 0.9, 1.0), true)


func _cair_serie(ordem: int, chance: float, forcar := false) -> void:
	if randf() >= chance:
		return
	if ItemDB.Classe.ESTILOS.has(vocacao):
		var da_classe: String = ItemDB.Classe.sortear(bag, mini(maxi(1, ordem) * 10 + 4, level + 5), vocacao)
		if da_classe != "" and give_item(da_classe, forcar):
			CombatText.add(global_position + Vector2(0, -205), "PEÇA DE CONJUNTO!", Color(1, 0.7, 0.3), true)
		return
	var conj: String = conjuntos_da_classe().pick_random()
	var id := Series.sortear(bag, ordem, conj)
	if id != "" and give_item(ItemVariants.sortear(id), forcar):
		CombatText.add(global_position + Vector2(0, -205), "PEÇA DE NÍVEL %d!" % Series.nivel(ordem), Series.CLASSE[conj].cor, true)


## Chance de cair uma peça de conjunto que ainda falta.
func _cair_conjunto(chance: float, forcar := false) -> void:
	if randf() >= chance or ItemDB.Classe.ESTILOS.has(vocacao):
		return
	var id := ItemSets.sortear(self)
	if id != "" and give_item(id, forcar):
		CombatText.add(global_position + Vector2(0, -190), "PEÇA DE CONJUNTO!", Color(0.45, 1.0, 0.55), true)
