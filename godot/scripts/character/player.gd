class_name Player
extends Actor
## Jogador: clique/toque para andar (segurar = seguir o dedo), botão direito ou 1 = bola de fogo,
## WASD/setas também andam, R liga e desliga a corrida, Shift dá um dash. Espaço mira o monstro mais próximo; clicar num
## monstro também o seleciona. O ataque básico sai sozinho quando o alvo está ao alcance.

var target = null
var run_toggle := false
## Esquiva: passo curto e rápido, sem levar dano no começo.
const ESQ_TEMPO := 0.22
const ESQ_IMUNE := 0.32
const ESQ_RECARGA := 1.2
const ESQ_VEL := 540.0
var esq_cd := 0.0
var _esq_t := 0.0
var _esq_imune := 0.0
var _esq_dir := Vector2.ZERO
var _esq_sombra := 0.0
## Caído (multijogador): fica no chão esperando um aliado reanimar; depois disso morre de vez.
const CAIDO_TEMPO := 30.0
const REVIVER_TEMPO := 3.0
const REVIVER_ALCANCE := 2.2  # tiles
var caido_t := 0.0
var _caido_por := ""
## Aliado caído ao alcance, e o quanto da reanimação já foi feito (o HUD mostra e segura o botão).
var rev_alvo: Node2D = null
var rev_prog := 0.0
var rev_segura := false
var _rev_espera := 0.0
## Retorno: canaliza 3 s parado e volta para o templo (ou para a casa onde mora).
const RET_TEMPO := 3.0
var ret_t := 0.0  # segundos que faltam (0 = não está retornando)
var _ret_anel: ReturnRing
var _ret_templo := false
## Variante escolhida de cada magia (id -> chave em Variantes.LISTA).
var variantes := {}
## Poder da explosão quando o escudo "explosivo" quebrar (0 = escudo comum).
var shield_boom := 0.0
## Combo preparado (ver Combos) e quanto tempo ainda vale.
var combo := {}
var combo_t := 0.0
## Poder da última magia lançada (usado pelos testes).
var ultimo_poder := 0.0
## Direção do joystick virtual (o HUD preenche).
var joy := Vector2.ZERO
var marker: TapMarker
var camera: Camera2D
var max_hp := 100.0
var hp := 100.0
var max_mp := 100.0
var mp := 100.0
const CAST_COST := 12.0
const ATTACK_RANGE := 6.5  # tiles

## Classe de mago (fogo, agua, vento, terra) — escolhida na tela inicial.
var classe := "fogo"
var level := 1
var xp := 0
var gold := 0
var dead := false
## Monstro selecionado como alvo.
var foe: Node2D = null
var spawn_pos := Vector2.ZERO
## Casa própria onde o personagem acorda ("" = no templo).
var casa := ""
var _atk_cd := 0.0
var _save_t := 10.0
## Tarefa da sacerdotisa: {type, need, count} (vazio = nenhuma).
var task := {}
## Missões da Elyra já entregues (define a próxima da cadeia).
var quests_done := 0
var quests_ilhas := 0  # quantas missões da fila das Ilhas do Fim já foram entregues
## Recompensas esperando escolha no balcão da Elyra (ids dos itens oferecidos).
var premios: Array = []
## Versão do mapa (o mapa mudou numa atualização = volta para o início da vila).
static var map_hash := 0
## Onde estava ao sair (grade) e em qual versão do mapa.
var saved_pos := Vector2(-1, -1)
var saved_map := 0
## NPC com quem vai conversar ao chegar perto.
var _talk: Node2D = null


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
	start_items = ["capa_lobo_infernal", "saia_lobo_infernal", "escudo_mimico", "cajado_brasa"]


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
	camera.zoom = Vector2.ONE * Settings.zoom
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


# ------------------------------------------------------------ progresso
const Series := preload("res://scripts/equipment/item_series.gd")
const Registro := preload("res://scripts/game/registro.gd")

## Game Master: multiplicadores de velocidade e de dano (1 = normal; só o GM mexe nisto).
var gm_vel := 1.0
var gm_dano := 1.0


func _recalc() -> void:
	var g := gear()
	max_hp = Ajustes.classe(classe, "vida_base") + Ajustes.classe(classe, "vida_nivel") * (level - 1) + float(g.get("vida", 0))
	max_mp = Ajustes.classe(classe, "mana_base") + Ajustes.classe(classe, "mana_nivel") * (level - 1) + float(g.get("mana", 0))
	var v := (1.0 + float(g.get("velocidade", 0)) / 100.0) * Ajustes.classe(classe, "velocidade") * gm_vel
	v *= 1.0 + 0.01 * float(level - 1)  # pedido: a velocidade total sobe 1% a cada nível
	walk_speed = 120.0 * v
	run_speed = 210.0 * v
	hp = minf(hp, max_hp)
	mp = minf(mp, max_mp)


## Atributos somados dos itens equipados.
func gear() -> Dictionary:
	if equipment == null:
		return {}
	var g := equipment.total_stats()
	for extra: Dictionary in [ItemSets.bonus(equipment), Series.bonus(equipment)]:
		for k in extra:
			g[k] = g.get(k, 0) + extra[k]
	return g


## Está com as quatro peças do conjunto?
func conjunto(chave: String) -> bool:
	return int(ItemSets.contar(equipment).get(chave, 0)) >= ItemSets.COMPLETO


## Itens que o jogador tem (a bolsa). Equipar só o que tem e com o nível pedido.
var bag: Array = []
const START_BAG := ["varinha_aprendiz", "livro_feiticos", "chapeu_aprendiz", "sandalias", "capa_lobo_infernal", "saia_lobo_infernal", "escudo_mimico"]


## Bolsa de saque: id do material -> quantidade (vende no Brann).
var loot: Dictionary = {}


# ------------------------------------------------------------ mochila (espaços da bolsa)
const Mochilas := preload("res://scripts/game/mochilas.gd")
## Ordem da mochila vestida: 0 é a de partida.
var mochila := 0
## Missão de mochila aceita na guilda: {"ordem": n, "feito": bool}.
var mochila_missao := {}
var _aviso_cheia := -100000


func espacos() -> int:
	return Mochilas.espacos(mochila)


## Espaços ocupados: equipamentos guardados, pilhas de poção e pilhas de saque.
func usados() -> int:
	return usados_de(bag, loot)


func usados_de(itens: Array, saque: Dictionary) -> int:
	var n := (1 if hp_pot > 0 else 0) + (1 if mp_pot > 0 else 0)
	var vestidos := equipment.to_ids().values() if equipment else []
	for id in itens:
		if not vestidos.has(str(id)):
			n += 1
	for k in saque:
		n += int(ceil(float(saque[k]) / Loot.STACK))
	return n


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
	save()
	return true


func _contar_chefe_mochila(tipo: String) -> void:
	if mochila_missao.is_empty() or bool(mochila_missao.feito):
		return
	if tipo == str(Mochilas.missao(int(mochila_missao.ordem)).get("chefe", "")):
		mochila_missao.feito = true
		CombatText.add(global_position + Vector2(0, -175), "Chefe derrotado! Busque sua mochila com Elyra", Color(1, 0.9, 0.5), true)
		save()


func add_loot(id: String, q := 1) -> bool:
	var tem := int(loot.get(id, 0))
	var novas := int(ceil(float(tem + q) / Loot.STACK)) - int(ceil(float(tem) / Loot.STACK))
	if novas > 0 and usados() + novas > espacos():
		avisar_cheia()
		return false
	loot[id] = tem + q
	Registro.add("saque", "Saque: +%d %s" % [q, Loot.nome(id)])
	CombatText.add(global_position + Vector2(0, -136), "+%d %s" % [q, Loot.nome(id)], Loot.cor(id).lightened(0.3))
	# missão de coleta da Elyra: conta os itens que caem depois de aceitar
	if not task.is_empty() and str(task.get("kind", "matar")) == "matar" and task.has("need_item") and str(task.get("item", "")) == id and int(task.get("count_item", 0)) < int(task.need_item):
		task.count_item = mini(int(task.need_item), int(task.get("count_item", 0)) + q)
		if Quests.completa(task):
			CombatText.add(global_position + Vector2(0, -156), "Missão concluída! Volte até Elyra", Color(1, 0.9, 0.5), true)
	if not task.is_empty() and str(task.get("kind", "matar")) == "coletar" and str(task.get("item", "")) == id and int(task.count) < int(task.need):
		task.count = mini(int(task.need), int(task.count) + q)
		if int(task.count) >= int(task.need):
			CombatText.add(global_position + Vector2(0, -156), "Coleta concluída! Volte até Elyra", Color(1, 0.9, 0.5), true)
	return true


func owns(id: String) -> bool:
	return bag.has(id)


const Ranking := preload("res://scripts/equipment/ranking.gd")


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


## Item feito para outra classe: conjunto por nível dela, ou só com bônus de elementos alheios.
func de_outro_elemento(it: EquipmentItem) -> bool:
	return Ranking.alheio(it, classe)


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
		if it == null or vestidos.has(str(id)):
			continue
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
func give_item(id: String, forcar := false) -> bool:
	if bag.has(id) or ItemDB.get_item(id) == null:
		return false
	if not forcar and cheia():
		avisar_cheia()
		return false
	bag.append(id)
	var it := ItemDB.get_item(id)
	CombatText.add(global_position + Vector2(0, -150), "Novo item: %s" % it.display_name, Color(1, 0.85, 0.35), true)
	Registro.add("item", "Item: %s (nível %d)" % [it.display_name, it.level_req])
	save()
	return true


func try_equip(it: EquipmentItem) -> bool:
	if it == null:
		return false
	if level < it.level_req:
		_msg("%s: nível %d" % [it.display_name, it.level_req])
		return false
	equipment.equip(it)
	return true


func _load() -> void:
	_real = {}
	_reset_skills()
	var c := ConfigFile.new()
	if c.load(Chars.path()) == OK:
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


## MODO TESTE (Rules.TESTE_NIVEL_100): todos os personagens no nível 100 e todos os elementos
## (magias) no nível 100. Não é salvo: o arquivo continua com o progresso real, então ao
## desligar o modo teste cada personagem volta exatamente como estava.
var _real := {}


func _apply_test_max() -> void:
	if not Rules.TESTE_NIVEL_100:
		return
	if _real.is_empty():
		_real = {"xp": xp, "skills": skills.duplicate(true)}
	level = 100
	for k in skills:
		skills[k] = [100, 0.0]


## Recarrega o progresso do arquivo (depois de importar um código).
func reload() -> void:
	_load()
	foe = null


func save() -> void:
	var c := ConfigFile.new()
	c.set_value("jogador", "classe", classe)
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


## Saque ao matar: materiais da criatura (mais no elite) e chance de equipamento.
## Chefes deixam o troféu e podem deixar o equipamento único deles.
## Magias primordiais (game/prim_ctl.gd): voo, aceleração, eco e a carga do Colapso no modo automático.
var acel_t := 0.0
var eco_t := 0.0
var auto_cast := false
var prim: Node2D
var _eco_replay := false
var _eco_x := 1.0


func _prim() -> Node2D:
	if prim == null or not is_instance_valid(prim):
		prim = (load("res://scripts/game/prim_ctl.gd") as GDScript).new()
		prim.pl = self
		add_child(prim)
	return prim


## Repete uma magia (Eco da Eternidade): sem custo e com metade do dano.
func _eco_magia(id: String, aim: Vector2) -> void:
	if dead or eco_t <= 0.0 or float(cds.get("eco_ocupado", 0.0)) > 0.0:
		return
	var mp0 := mp
	var cd0 := float(cds.get(id, 0.0))
	mp = max_mp
	cds[id] = 0.0
	_eco_replay = true
	_eco_x = 0.5
	cast_spell(id, aim)
	_eco_replay = false
	_eco_x = 1.0
	mp = mp0
	cds[id] = cd0


## Grupo (party): id do grupo ("" = sem grupo). Ver game/grupo.gd e ui/grupo_panel.gd.
var grupo := ""


## Mago Primordial: a promoção com o rei (nível 60) dobra a regeneração e abre as magias primordiais.
var mago_real := false
const Primordiais := preload("res://scripts/game/primordiais.gd")
## Fome: segundos de barriga cheia que restam (veja game/comida.gd).
var saciedade := 0.0
## Sede: de 0 a 100 (%). O cantil é infinito por enquanto: aos 10% o personagem bebe e volta a 100.
var sede := 100.0
const SEDE_SEG := 1800.0
const Comida := preload("res://scripts/game/comida.gd")
const Aneis := preload("res://scripts/equipment/aneis.gd")
const Amuletos := preload("res://scripts/equipment/amuletos.gd")
const ComerFx := preload("res://scripts/game/comer_fx.gd")
var _come_cd := 0.0


## O alimento da mochila que dá menos barriga ("" = nenhum): é o primeiro a ser comido.
func melhor_comida() -> String:
	var melhor := ""
	for id in loot:
		if Comida.eh(str(id)) and (melhor == "" or Comida.segundos(str(id)) < Comida.segundos(melhor)):
			melhor = str(id)
	return melhor


func beber() -> void:
	if sede >= 99.0 or _come_cd > 0.0:
		return
	sede = 100.0
	_come_cd = ComerFx.DURACAO
	ComerFx.tocar(self, "bebida")
	CombatText.add(global_position + Vector2(0, -136), "Hidratado!", Color(0.5, 0.8, 1.0), true)
	Registro.add("aviso", "Você bebeu do cantil e matou a sede.")


## Aos 10% de fome ou de sede o personagem cuida disso sozinho (parado ou não).
func _tick_fome(delta: float) -> void:
	_come_cd = maxf(0.0, _come_cd - delta)
	sede = maxf(0.0, sede - delta * 100.0 / SEDE_SEG)
	if _come_cd > 0.0 or dead:
		return
	if sede <= 10.0:
		beber()
	elif saciedade <= Comida.MAXIMO * 0.10:
		var id := melhor_comida()
		if id != "":
			comer(id)


func alimentado() -> bool:
	return saciedade > 0.0


## Come um alimento do saque. Devolve falso se não tem ou não é comida.
func comer(id: String) -> bool:
	var s := Comida.segundos(id)
	if s <= 0 or int(loot.get(id, 0)) <= 0:
		return false
	loot[id] = int(loot[id]) - 1
	if int(loot[id]) <= 0:
		loot.erase(id)
	saciedade = minf(Comida.MAXIMO, saciedade + s)
	_come_cd = ComerFx.DURACAO
	ComerFx.tocar(self, "comida")
	CombatText.add(global_position + Vector2(0, -136), "Alimentado!", Color(1, 0.85, 0.5), true)
	Registro.add("aviso", "Você comeu: %s. Recupera vida e mana em dobro por %d min." % [Loot.nome(id), int(ceil(saciedade / 60.0))])
	save()
	return true


func _roll_drop(src: String) -> void:
	var lk := Monster.lookup(src)
	if lk.is_empty() or lk.t == "boneco":
		return
	var mt: Dictionary = Monster.TYPES[lk.t]
	var el: bool = lk.elite
	var comida: Array = Comida.queda(str(lk.t), str(mt.get("body", "humano")), el) if not mt.get("chefe", false) else []
	if not comida.is_empty() and randf() < float(comida[1]):
		add_loot(str(comida[0]))
	for pair in mt.get("saque", []):
		if randf() < float(pair[1]) * (1.6 if el else 1.0):
			add_loot(str(pair[0]), 2 if el and randf() < 0.4 else 1)
	# itens extras definidos no editor: [id, chance]
	for par in mt.get("itens_caem", []):
		if randf() < float(par[1]) and ItemDB.get_item(str(par[0])) != null:
			give_item(ItemVariants.sortear(str(par[0])))
	# no continente o mesmo bicho tem o nível da área
	var nm := maxi(int(mt.get("nivel", 1)), int(Rules.nivel_local.call(global_position)) if Rules.nivel_local.is_valid() else 0)
	var ordem := Series.ordem_para(nm, level)
	if mt.get("chefe", false):
		_cair_serie(ordem, 1.0, true)  # chefe sempre deixa uma peça do conjunto do nível dele
		_cair_anel(ordem, 0.5)
		_cair_amuleto(ordem, 0.5)
	else:
		_cair_serie(ordem, 0.16 if el else 0.022)
		_cair_anel(ordem, 0.08 if el else 0.012)
		_cair_amuleto(ordem, 0.06 if el else 0.01)
	if mt.get("chefe", false) and str(mt.get("drop", "")) != "":
		_cair_conjunto(Ajustes.geral("conjunto_chefe"), true)
		if randf() < float(mt.get("drop_chance", 0.3)):
			var did := str(mt.drop)
			if bag.has(did):
				gold += 150
				_msg("Já tem %s: +150 ouro" % ItemDB.get_item(did).display_name)
			else:
				give_item(did, true)
				CombatText.add(global_position + Vector2(0, -170), "ITEM DE CHEFE!", Color(1, 0.4, 0.25), true)
		return
	if el:
		_cair_conjunto(Ajustes.geral("conjunto_elite"))
	var base_golem := 0.35 if lk.t == "golem" else 0.0
	if randf() > (Ajustes.geral("drop_equip_elite") if el else maxf(base_golem, Ajustes.geral("drop_equip_comum"))):
		return
	var pool := []
	for id in ItemDB.items:
		var it: EquipmentItem = ItemDB.items[id]
		if it.level_req > 1 and it.level_req <= level + 5 and not bag.has(String(id)) and not String(id).begins_with("chefe_") and not String(id).begins_with("serie.") and not String(id).contains("#"):
			pool.append(String(id))
	if not pool.is_empty():
		give_item(ItemVariants.sortear(pool[randi() % pool.size()]))


## Fica com uma das recompensas oferecidas (uma só vez).
func escolher_premio(id: String) -> bool:
	if not premios.has(id) or ItemDB.get_item(id) == null:
		return false
	premios = []
	give_item(id, true)
	save()
	return true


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
	var id := Series.sortear(bag, ordem, classe)
	if id != "" and give_item(ItemVariants.sortear(id), forcar):
		CombatText.add(global_position + Vector2(0, -205), "PEÇA DE NÍVEL %d!" % Series.nivel(ordem), Series.CLASSE[classe].cor, true)


## Chance de cair uma peça de conjunto que ainda falta.
func _cair_conjunto(chance: float, forcar := false) -> void:
	if randf() >= chance:
		return
	var id := ItemSets.sortear(self)
	if id != "" and give_item(id, forcar):
		CombatText.add(global_position + Vector2(0, -190), "PEÇA DE CONJUNTO!", Color(0.45, 1.0, 0.55), true)


func gain_xp(n: int, g: int, _src: String, dividido := 1, rolar := true) -> void:
	if rolar:
		_roll_drop(_src)  # no grupo o saque é sorteado: só um membro rola as quedas
	_contar_chefe_mochila(str(Monster.lookup(_src).get("t", "")))
	# conta a morte para a tarefa da sacerdotisa
	if not task.is_empty() and str(task.get("kind", "matar")) == "matar" and int(task.count) < int(task.need) and Monster.lookup(_src).get("t", "") == str(task.type):
		task.count = int(task.count) + 1
		if Quests.completa(task):
			CombatText.add(global_position + Vector2(0, -140), "Missão concluída! Volte até Elyra", Color(1, 0.9, 0.5), true)
	xp += n
	gold += g
	if n > 0:
		Registro.add("xp", "%s: +%d xp%s%s" % [_src, n, ", +%d ouro" % g if g > 0 else "", " (XP dividido entre %d jogadores)" % dividido if dividido > 1 else ""])
		CombatText.add(global_position + Vector2(0, -96), "+%d xp" % n, Color(1, 1, 1))
	elif g > 0:
		Registro.add("xp", "%s: +%d ouro (sem experiência)" % [_src, g])
	if g > 0:
		CombatText.add(global_position + Vector2(0, -110), "+%d ouro" % g, Color(1, 0.85, 0.3))
	var nl := Rules.level_for(xp)
	if nl > level and not Rules.TESTE_NIVEL_100:
		level = nl
		_recalc()
		hp = max_hp
		mp = max_mp
		CombatText.add(global_position + Vector2(0, -126), "NÍVEL %d!" % level, Color(1, 0.82, 0.25), true)
		Registro.add("aviso", "Você chegou ao nível %d!" % level)
		SpellFx.level_up(get_parent(), global_position, Color(1, 0.78, 0.25))
		save()


# ------------------------------------------------------------ TEMPORÁRIO: comando de teste
## TODO remover depois dos testes (junto com a chamada em hud.gd): +50 de nível e +50 de nível mágico.
func explosao_de_ki() -> void:
	var novo := level + 50
	xp = maxi(xp, Rules.xp_to_reach(novo))
	level = Rules.level_for(xp)
	skills.magia = [magia() + 50, 0.0]
	_recalc()
	hp = max_hp
	mp = max_mp
	CombatText.add(global_position + Vector2(0, -126), "EXPLOSÃO DE KI! Nível %d · Mágico %d" % [level, magia()], Color(1, 0.82, 0.25), true)
	Registro.add("aviso", "Explosão de ki: nível %d, nível mágico %d" % [level, magia()])
	SpellFx.level_up(get_parent(), global_position, Color(1, 0.78, 0.25))
	save()


# ------------------------------------------------------------ efeitos dos monstros no jogador
## tipo -> [tempo restante, força]. veneno (dano por segundo), lento, preso, atordoado.
var debuffs := {}
var _poison_acc := 0.0
var _tinted := false
const DEBUFF_TXT := {"veneno": ["envenenado", Color(0.5, 0.95, 0.3)], "lento": ["lento", Color(0.6, 0.8, 1.0)],
	"preso": ["preso", Color(0.85, 0.85, 0.8)], "atordoado": ["atordoado", Color(1, 0.9, 0.4)]}


## Esquivando, imortal ou na cidade ninguém é empurrado.
func empurrar(v: Vector2, t := 0.3) -> void:
	if dead or _esq_imune > 0.0 or immortal_t > 0.0 or Rules.is_safe(global_position):
		return
	cancelar_retorno("Retorno interrompido pelo golpe")
	super.empurrar(v, t)
	_msg("empurrado", Color(1.0, 0.8, 0.55))


func apply_debuff(tipo: String, dur: float, power: float, src: String) -> void:
	if dead or Rules.is_safe(global_position) or immortal_t > 0.0:
		return
	var cur: Array = debuffs.get(tipo, [0.0, 0.0])
	debuffs[tipo] = [maxf(cur[0], dur), maxf(cur[1], power), src]
	var t: Array = DEBUFF_TXT.get(tipo, [tipo, Color.WHITE])
	CombatText.add(global_position + Vector2(0, -104), t[0], t[1])


func _tick_debuffs(delta: float) -> void:
	for k in debuffs.keys():
		debuffs[k][0] -= delta
		if debuffs[k][0] <= 0.0:
			debuffs.erase(k)
	if debuffs.has("veneno"):
		_poison_acc += delta
		if _poison_acc >= 1.0:
			_poison_acc = 0.0
			var n := maxi(1, int(debuffs.veneno[1]))
			hp -= n
			CombatText.add(global_position + Vector2(0, -88), str(n), Color(0.5, 0.95, 0.3))
			if hp <= 0.0:
				_die(str(debuffs.veneno[2]))
	var tint := Color.WHITE
	if debuffs.has("veneno"):
		tint = Color(0.88, 1.0, 0.84)
	elif debuffs.has("lento"):
		tint = Color(0.9, 0.94, 1.0)
	if dead:
		return
	if tint != Color.WHITE:
		visual.modulate = tint
	elif _tinted:
		visual.modulate = Color.WHITE
	_tinted = tint != Color.WHITE


func take_damage(n: int, src: String, nv_atk: int = -1) -> void:
	if dead or Rules.is_safe(global_position):
		return
	if _esq_imune > 0.0:
		CombatText.add(global_position + Vector2(0, -88), "esquivou!", Color(0.75, 0.9, 1.0))
		return
	if immortal_t > 0.0:
		CombatText.add(global_position + Vector2(0, -88), "imune", Color(1, 0.95, 0.6))
		return
	if src != "Boneco de Treino":
		var nv_mon := nv_atk if nv_atk > 0 else level
		n = Rules.mitigar(float(n), nv_mon, float(gear().get("defesa", 0)), int(skills.defesa[0]), buff_t > 0.0, Ajustes.classe(classe, "defesa"))
	cancelar_retorno("Retorno interrompido pelo golpe")
	if shield_hp > 0.0:
		# o escudo segura o golpe inteiro até acabar a proteção dele
		var ab := minf(shield_hp, float(n))
		shield_hp -= ab
		n -= int(round(ab))
		CombatText.add(global_position + Vector2(0, -78), "escudo -%d" % int(ab), shield_col)
		if shield_hp <= 0.5:
			_break_shield()
		if n <= 0:
			return
	hp -= n
	SpellArt.blood(get_parent(), global_position, float(n) / max_hp)
	skill_gain("defesa", 1.0)
	CombatText.add(global_position + Vector2(0, -88), str(n), Color(1, 0.15, 0.1))
	visual.modulate = Color(1, 0.5, 0.45)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.25)
	if hp <= 0.0:
		_die(src)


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


func _cair(src: String) -> void:
	dead = true
	hp = 0.0
	foe = null
	target = null
	velocity = Vector2.ZERO
	_esq_t = 0.0
	rev_alvo = null
	rev_prog = 0.0
	caido_t = CAIDO_TEMPO
	_caido_por = src
	anim = "death"
	visual.modulate = Color(0.85, 0.7, 0.7)
	CombatText.add(global_position + Vector2(0, -100), "Você caiu! Um aliado pode te reanimar", Color(1, 0.45, 0.35), true)


func _levantar(de: String) -> void:
	caido_t = 0.0
	dead = false
	hp = max_hp * 0.35
	anim = "idle"
	_action_time = 0.0
	_esq_imune = 2.0
	visual.modulate = Color.WHITE
	SpellFx.heal(get_parent(), global_position)
	CombatText.add(global_position + Vector2(0, -100), "Reanimado por %s" % de, Color(0.6, 1.0, 0.6), true)


## Desiste de esperar (ou o tempo acabou): morte normal.
func desistir() -> void:
	if caido_t <= 0.0:
		return
	caido_t = 0.0
	_morrer(_caido_por)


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
	var segurando := rev_segura or (Input.is_physical_key_pressed(KEY_F) and get_viewport().gui_get_focus_owner() == null)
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


# ------------------------------------------------------------ esquiva
## Passo rápido na direção em que está andando (ou para onde olha), sem levar dano no começo.
func esquivar() -> void:
	if dead or esq_cd > 0.0 or debuffs.has("preso") or debuffs.has("atordoado"):
		return
	cancelar_retorno("Retorno cancelado")
	var d := _direcao_entrada()
	if d.length() < 0.2:
		d = velocity if velocity.length() > 1.0 else Iso.dir_vector(facing)
	_esq_dir = d.normalized()
	facing = Iso.dir_from_vector(_esq_dir)
	esq_cd = ESQ_RECARGA * (0.5 if conjunto("andarilho") else 1.0)
	if conjunto("andarilho"):
		var magia1 := Spells.get_spell("%s:1" % elem_a(), classe)
		_onda([elem_a()], spell_power(magia1) * 0.9, 2.2)
	_esq_t = ESQ_TEMPO
	_esq_imune = ESQ_IMUNE
	_esq_sombra = 0.0
	preparar_combo("esquiva")
	target = null
	_talk = null
	_action_time = 0.0


func _direcao_entrada() -> Vector2:
	var d := Vector2.ZERO
	if get_viewport().gui_get_focus_owner() == null:
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): d.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): d.x += 1
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): d.y -= 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): d.y += 1
	if joy.length() > 0.15:
		d = joy
	return d


func _mover_esquiva(delta: float) -> void:
	_esq_t -= delta
	velocity = Iso.ground_velocity(_esq_dir, ESQ_VEL)
	if walkable.is_valid() and not walkable.call(global_position + velocity * delta * 2.0):
		if walkable.call(global_position + Vector2(velocity.x, 0) * delta * 2.0):
			velocity.y = 0.0
		elif walkable.call(global_position + Vector2(0, velocity.y) * delta * 2.0):
			velocity.x = 0.0
		else:
			velocity = Vector2.ZERO
	move_and_slide()
	anim = "run"
	visual.tick(delta, facing, anim, velocity.length())
	# rastro: vultos que somem
	_esq_sombra -= delta
	if _esq_sombra <= 0.0:
		_esq_sombra = 0.06
		SpellArt.dash_ghost(get_parent(), self)


func _die(src: String) -> void:
	cancelar_retorno()
	combo_t = 0.0
	if _tem_socorro():
		_cair(src)
	else:
		_morrer(src)


func _morrer(src: String) -> void:
	dead = true
	hp = 0.0
	foe = null
	target = null
	var lost := int(xp * Ajustes.geral("perda_morte"))
	xp -= lost
	level = Rules.level_for(xp)
	_apply_test_max()
	_recalc()
	CombatText.add(global_position + Vector2(0, -100), "Morto por %s (-%d xp)" % [src, lost], Color(1, 0.3, 0.25), true)
	var tw := create_tween()
	tw.tween_property(visual, "modulate", Color(0.2, 0.2, 0.2, 0.0), 1.0)
	tw.tween_interval(1.6)
	tw.tween_callback(_respawn)


func _respawn() -> void:
	anim = "idle"
	global_position = ponto_de_volta()
	reset_physics_interpolation()
	hp = max_hp
	mp = max_mp
	dead = false
	visual.modulate = Color.WHITE
	save()


# ------------------------------------------------------------ alvo e ataques
## É um boneco de treino?
func _boneco(m: Node2D) -> bool:
	return m is Monster and bool(m.info.get("dummy", false))


func _alive_foe() -> bool:
	return foe != null and is_instance_valid(foe) and not foe.dead and on_screen(foe)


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


func target_nearest() -> void:
	var list := []
	for m in get_tree().get_nodes_in_group("monsters"):
		if not m.dead and on_screen(m):
			var d := Rules.gdist(global_position, m.global_position)
			if d < 10.0:
				list.append([d, m])
	if list.is_empty():
		foe = null
		return
	list.sort_custom(func(a, b): return a[0] < b[0])
	foe = list[1][1] if list[0][1] == foe and list.size() > 1 else list[0][1]


# ------------------------------------------------------------ variantes
## A variante em uso ("" = normal). Só vale a partir da melhoria 3 da magia.
func variante_de(id: String) -> String:
	var v := str(variantes.get(id, ""))
	return v if v != "" and spell_up(id) >= Variantes.MELHORIA else ""


func escolher_variante(id: String, v: String) -> void:
	if v == "":
		variantes.erase(id)
	else:
		variantes[id] = v
	save()


## A magia já com a variante escolhida (mana, recarga, alcance e área).
func magia_variada(id: String) -> Dictionary:
	return Variantes.aplicar(Spells.get_spell(id, classe), variante_de(id))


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


# ------------------------------------------------------------ retorno
## Começa (ou cancela, se já estiver canalizando) a volta para o templo ou para casa.
func retornar(so_templo := false) -> void:
	if dead:
		return
	if ret_t > 0.0:
		cancelar_retorno("Retorno cancelado")
		return
	_ret_templo = so_templo
	if Rules.gdist(global_position, ponto_de_volta(so_templo)) < 4.0:
		_msg("Você já está no ponto de retorno")
		return
	ret_t = RET_TEMPO
	target = null
	_talk = null
	velocity = Vector2.ZERO
	_ret_anel = ReturnRing.new()
	_ret_anel.cor = Spellbook.ELEMENTS[elem_a()].cor
	add_child(_ret_anel)
	_msg("Voltando %s... fique parado" % ("para casa" if not so_templo and casa != "" and HouseStore.tem(casa) else "ao templo"), Color(0.75, 0.9, 1.0))


func cancelar_retorno(motivo := "") -> void:
	if ret_t <= 0.0:
		return
	ret_t = 0.0
	if is_instance_valid(_ret_anel):
		_ret_anel.queue_free()
	if motivo != "":
		_msg(motivo, Color(1.0, 0.7, 0.55))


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
	var col: Color = Spellbook.ELEMENTS[elem_a()].cor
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


## Onde acordar depois de morrer: na casa escolhida, senão no ponto inicial.
func ponto_de_volta(so_templo := false) -> Vector2:
	if not so_templo and casa != "" and HouseStore.tem(casa):
		for h in get_tree().get_nodes_in_group("casas"):
			if h.id == casa:
				return h.acordar
	return spawn_pos


func npc_at(p: Vector2) -> Node2D:
	# baú de casa: só dá para tocar estando dentro dela
	for h in get_tree().get_nodes_in_group("casas"):
		var hq: Vector2 = h.global_position
		if h.jogador_dentro() and absf(p.x - hq.x) < 34.0 and p.y < hq.y + 18.0 and p.y > hq.y - 56.0:
			return h
	for n in get_tree().get_nodes_in_group("npcs"):
		var q: Vector2 = n.global_position
		if absf(p.x - q.x) < 22.0 and p.y < q.y + 12.0 and p.y > q.y - 90.0:
			return n
	return null


func _open_npc(n: Node2D) -> void:
	_talk = null
	target = null
	facing = Iso.dir_from_vector(n.global_position - global_position)
	if n is HouseChest:
		n.abrir(self)
		return
	if NpcDialog.inst:
		NpcDialog.inst.open(n, self)


func monster_at(p: Vector2) -> Node2D:
	var best: Node2D = null
	var bd := 1e9
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.dead:
			continue
		var s := float(m.info.scale)
		var mp2: Vector2 = m.global_position
		if absf(p.x - mp2.x) < 22.0 * s and p.y < mp2.y + 12.0 and p.y > mp2.y - 88.0 * s:
			var d := p.distance_to(mp2 + Vector2(0, -40 * s))
			if d < bd:
				bd = d
				best = m
	return best


## Barra de magias: 8 casas com ids do catálogo (Spells). Personalizável no menu → Magias.
var bar: Array = []
var cds := {}
## Uso de cada magia (id -> vezes usada). O nível da magia sobe sem parar; 5 melhorias.
var spell_pts := {}
const UPGRADES := [3, 6, 10, 16, 25]


func spell_lvl(id: String) -> int:
	return spell_up(id)


## Melhorias da magia (1 a 5): a magia nasce na melhoria 1 e ganha +1 a cada nível do elemento,
## até a 5ª; no nível seguinte libera a próxima magia (por isso elas vêm de 5 em 5).
func spell_up(id: String) -> int:
	var s := Spells.get_spell(id, classe)
	if s.is_empty() or not spell_unlocked(id):
		return 0
	if id.begins_with("prim:"):
		return clampi(magia() - Primordiais.nivel(id, classe) + 1, 1, 5)
	var t := int(s.tier)
	var lv: int
	var req: int
	if id.begins_with("fus:"):
		lv = elem_level(elem_b())
		req = int(FUS_REQ.get(t, 30))
	else:
		lv = elem_level(str(s.els[0]))
		req = tier_req(t)
	return clampi(lv - req + 1, 1, 5)
## Habilidades: nome -> [nível, pontos]. Sobem com o uso e sem limite.
var skills := {}
## Escudo mágico (absorve dano), bênçãos e estados da Luz.
var shield_hp := 0.0
var shield_max := 1.0
var shield_t := 0.0
var shield_col := Color.WHITE
## Elemento(s) do escudo atual (desenho: chamas, rocha com lava, bolha d'água, gelo, vento, raios, pedra, casca).
var shield_els: Array = []
var hot_t := 0.0
var spirit_t := 0.0
var _spirit_acc := 0.0
var buff_t := 0.0
var invis := false
var immortal_t := 0.0
## Fotos da inspeção visual: imortal sem desenhar as asas.
var photo_mode := false
var _aura: StatusAura
## Invocações vivas: elemento (ou "fus") -> Summon.
var summons := {}


## Os 3 elementos da classe (A, B e Luz) e a Defesa, todos no nível 1.
func _reset_skills() -> void:
	# um só nível mágico para tudo (elemento base, segundo elemento a partir do 31, Luz e misturas)
	skills = {"magia": [1, 0.0], "defesa": [1, 0.0]}
	bar = Spells.default_bar(classe)


## Saves de antes do esquema novo: soma todos os pontos de magia já ganhos nos dois elementos
## e redistribui na ordem certa (primeiro elemento até o 31, o resto no segundo).
## A barra volta para a padrão e as melhorias passam a vir do nível.
var spells_migrated := false


func elem_a() -> String:
	return Spellbook.elements_of(classe)[0]


func elem_b() -> String:
	return Spellbook.elements_of(classe)[1]


## Nível mágico único: libera as magias do elemento base e da Luz pelo próprio nível; o segundo
## elemento começa no nível mágico 31 (nível dele = nível mágico - 30).
func magia() -> int:
	return int(skills.magia[0]) if skills.has("magia") else 1


## Nível efetivo de um elemento (fogo, lava, ..., luz) ou da Defesa.
func elem_level(el: String) -> int:
	if el == elem_a() or el == "luz":
		return magia()
	if el == elem_b():
		return maxi(0, magia() - 30)
	return int(skills[el][0]) if skills.has(el) else 0


## Nível mágico que libera uma magia.
func magic_req(id: String) -> int:
	var s := Spells.get_spell(id, classe)
	if s.is_empty():
		return 999
	var t := int(s.tier)
	if id.begins_with("fus:"):
		return 30 + int(FUS_REQ.get(t, 30))
	return tier_req(t) + (30 if str(s.els[0]) == elem_b() else 0)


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
	bar = Spells.default_bar(classe) if mv < 2 else bar
	spells_migrated = true


## Progressão das magias: cada elemento tem o próprio nível de magia (sobe com o uso).
## A magia 1 vem no nível 1; cada próxima pede mais 5 níveis (6, 11, 16, 21, 26): no 30 o lado
## está completo. No 31 do primeiro elemento começa o segundo, do nível 1, com magias mais fortes.
## As misturas dos dois (ultimates) vêm conforme o segundo elemento sobe.
const STEP := 5
const FUS_REQ := {3: 11, 5: 21, 7: 26, 8: 30}


static func tier_req(t: int) -> int:
	return 1 + STEP * (t - 1)


## A magia (id) está liberada para este personagem?
func spell_unlocked(id: String) -> bool:
	var s := Spells.get_spell(id, classe)
	if s.is_empty():
		return false
	if id.begins_with("prim:"):
		return mago_real and magia() >= Primordiais.nivel(id, classe)
	return magia() >= magic_req(id)


## Texto de requisito de uma magia bloqueada.
func spell_req(id: String) -> String:
	var s := Spells.get_spell(id, classe)
	if s.is_empty():
		return ""
	if id.begins_with("prim:"):
		return "nível mágico %d (Mago Primordial)" % Primordiais.nivel(id, classe) if mago_real else "ser promovido a Mago Primordial (rei, nível 60)"
	var nb: String = Spellbook.ELEMENTS[elem_b()].nome
	if id.begins_with("fus:"):
		return "nível mágico %d (magia suprema)" % magic_req(id)
	if str(s.els[0]) == elem_b():
		return "nível mágico %d (%s desperta no 31)" % [magic_req(id), nb]
	return "nível mágico %d" % magic_req(id)


## Nível de magia que vale para o dano/cura: o segundo elemento vem depois do primeiro (mais forte);
## as misturas somam os dois.
func magic_level(s: Dictionary) -> float:
	var id := str(s.get("id", ""))
	if id.begins_with("fus:"):
		return float(elem_level(elem_a()) + elem_level(elem_b()))
	var el := str(s.els[0])
	if el == elem_b() and el != "luz":
		return float(elem_level(el)) + 25.0
	return float(elem_level(el))


func magic_mult(s: Dictionary) -> float:
	var id := str(s.get("id", ""))
	if id.begins_with("fus:"):
		return 2.0 if int(s.tier) >= 7 else 1.3
	return 1.35 if str(s.els[0]) == elem_b() and str(s.els[0]) != "luz" else 1.0


func bar_spell(i: int) -> Dictionary:
	if i < 0 or i >= bar.size():
		return {}
	return magia_variada(str(bar[i]))


## Casas da barra de magias: 12 na fileira de baixo (teclas 1 a 9 e 0; as casas 11 e 12 só com o mouse ou toque)
## e 12 na de cima (Alt + as mesmas teclas): 24 no total.
const BARRA := 24
const POR_FILEIRA := 12


## Casa (0 a 9) da tecla de número apertada, ou -1.
static func casa_da_tecla(kc: int) -> int:
	if kc >= KEY_1 and kc <= KEY_9:
		return kc - KEY_1
	return 9 if kc == KEY_0 else -1


func set_bar(i: int, id: String) -> void:
	if i < 0 or i >= BARRA:
		return
	while bar.size() < BARRA:
		bar.append("")
	# a mesma magia não fica em duas casas: troca de lugar
	var j := bar.find(id)
	if j >= 0 and j != i:
		bar[j] = bar[i]
	bar[i] = id
	save()


var hp_pot := 5
var mp_pot := 5
var _pot_cd := 0.0
var _auto_t := 0.0


func _msg(t: String, c := Color(1, 0.8, 0.5)) -> void:
	CombatText.add(global_position + Vector2(0, -100), t, c)


## Primeira casa da barra (botão grande do celular, botão direito).
func cast_at(world_pos = null) -> void:
	cast_slot(0, world_pos)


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
	return p * (1.25 if buff_t > 0.0 else 1.0) * gm_dano


func skill_gain(k: String, amt: float) -> void:
	# qualquer magia (dos dois elementos e da Luz) sobe o mesmo nível mágico
	if Spellbook.ELEMENTS.has(k):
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
		if k == "magia":
			for e3 in [elem_a(), elem_b(), "luz"]:
				_announce_spells(e3)
		# nível mágico 31: desperta o segundo elemento
		if k == "magia" and int(sk[0]) == 31:
			var c2: Color = Spellbook.ELEMENTS[elem_b()].cor
			CombatText.add(global_position + Vector2(0, -150), "NOVO ELEMENTO: %s!" % Spellbook.ELEMENTS[elem_b()].nome, c2, true)
			SpellFx.level_up(get_parent(), global_position, c2)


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
		if sp.is_empty():
			continue
		if lv == tier_req(t):
			CombatText.add(global_position + Vector2(0, -170), "NOVA MAGIA: %s!" % sp.nome, col.lightened(0.3), true)
		elif lv > tier_req(t) and lv <= tier_req(t) + 4:
			CombatText.add(global_position + Vector2(0, -170), "%s: melhoria %d/5" % [sp.nome, spell_up(id)], col.lightened(0.3), true)
	if k == elem_b():
		for t in FUS_REQ:
			if lv == int(FUS_REQ[t]):
				var fs := Spells.get_spell("fus:%d" % t, classe)
				if not fs.is_empty():
					CombatText.add(global_position + Vector2(0, -190), "MAGIA SUPREMA: %s!" % fs.nome, Color(1, 0.85, 0.4), true)


func cast_slot(i: int, world_pos = null) -> void:
	if i >= 0 and i < bar.size():
		cast_spell(str(bar[i]), world_pos)


func _heal(v: float, col := Color(0.4, 1, 0.5), contar := true) -> void:
	var n := int(round(v))
	hp = minf(max_hp, hp + n)
	CombatText.add(global_position + Vector2(0, -92), "+%d" % n, col)
	if contar and n > 0:
		Medidor.cura(n)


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
	if id == "prim:voar" and voando:
		_prim().pousar()
		return
	if id == "prim:colapso" and prim != null and is_instance_valid(prim) and prim.colapso_ativo():
		prim.colapso_solta()
		return
	var vk := variante_de(id)
	s = Variantes.aplicar(s, vk)
	# invocação já viva: o mesmo botão a desfaz
	if s.type == "summon":
		var key := "fus" if id.begins_with("fus:") else str(s.els[0])
		var cur = summons.get(key)
		if cur != null and is_instance_valid(cur) and not cur.dead:
			SpellFx.burst(get_parent(), cur.global_position + Vector2(0, -40), 30, 90.0, 0.6, 0.08, (s.color as Color).lightened(0.4), s.color)
			cur.queue_free()
			summons.erase(key)
			_msg("%s dispensado" % cur.display_name, s.color)
			return
	if float(cds.get(id, 0.0)) > 0.0:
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
				# visual do nome: Pedrada = pedra em arco, Espinho = espinhos, Faísca = raio...
				var pel: String = els[els.size() - 1] if big else els[0]
				facing = Iso.dir_from_vector(tgt.global_position - global_position)
				_atirar(tgt, pel, big, els, pw)
				if vk == "dupla":
					var outro := _nearest_to(tgt.global_position, 5.0, {tgt: true})
					if outro != null and Rules.gdist(global_position, outro.global_position) <= float(s.range) + 1.5:
						_atirar(outro, pel, big, els, pw)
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
			for m in _monsters():
				var v := Iso.to_grid(m.global_position) - Iso.to_grid(global_position)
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
				SpellArt.area(get_parent(), tela, rad, els[0], boom, els)
				if conjunto("cataclismo"):
					var msg := fxd.duplicate()
					msg["ax"] = snappedf(tela.x, 0.1)
					msg["ay"] = snappedf(tela.y, 0.1)
					get_tree().create_timer(1.2).timeout.connect(func(): _eco(onde, tela, rad, els, pw * 0.5, msg))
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
			if els.size() == 1 and els[0] != "luz" and spell_unlocked("fus:3"):
				# os dois elementos no mesmo nível: os escudos se fundem e ficam mais fortes
				els = [elem_a(), elem_b()]
				pw = spell_power(Spells.get_spell("fus:3", classe))
				col = (Spellbook.ELEMENTS[elem_a()].cor as Color).lerp(Spellbook.ELEMENTS[elem_b()].cor, 0.5)
				_msg("Escudos fundidos: %s" % Spellbook.FUSOES[classe][0], col)
			# protege o equivalente a 30% da vida (1º elemento), 60% (2º) ou 100% (fundido)
			shield_hp = max_hp * fracao_escudo(els) * (1.2 if vk == "reforcado" else 1.0)
			shield_max = shield_hp
			shield_boom = pw if vk == "explosivo" else 0.0
			shield_t = float(s.dur)
			shield_col = col
			shield_els = els.duplicate()
			_msg("%s (%d)" % [s.nome, int(shield_hp)], col)
			if conjunto("guardiao"):
				_onda(els, pw * 0.6, 3.0)
		"heal":
			_heal(Rules.roll(pw))
			for sm in summons.values():
				if is_instance_valid(sm):
					sm.heal(pw)
			SpellArt.light(get_parent(), "heal", global_position)
			if s.has("ring"):
				SpellArt.light(get_parent(), "ring", global_position)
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
			SpellFx.lightning(get_parent(), pts, Color(1, 0.95, 0.6))
			get_tree().create_timer(0.5).timeout.connect(func(): if not dead: _heal(Rules.roll(pw * 0.8)))
		"hot":
			hot_t = float(s.dur)
			SpellArt.light(get_parent(), "bless", global_position)
			for rp in _allies(8.0):
				_ally(rp, {"k": "hot", "d": float(s.dur)})
			_msg("Bênção: cura contínua por 1 minuto", col)
		"spirit":
			spirit_t = float(s.dur)
			_msg("Espírito de Luz por 5 minutos", col)
		"buff":
			buff_t = float(s.dur)
			SpellArt.light(get_parent(), "brave", global_position)
			for rp in _allies(8.0):
				_ally(rp, {"k": "buff", "d": float(s.dur)})
			_msg("Aura de Bravura: +25% ataque e defesa", col)
		"invis":
			invis = true
			SpellArt.light(get_parent(), "veil", global_position)
			_msg("Invisível até atacar", col)
		"immortal":
			immortal_t = float(s.dur)
			_msg("ASCENSÃO! Imortal por 30 s", col)
			SpellFx.level_up(get_parent(), global_position, col)
	var up := spell_up(id) - 1
	SpellArt.boost = 0
	if not ok:
		return
	cancelar_retorno("Retorno cancelado: você lançou uma magia")
	if not usou.is_empty():
		combo = {}
		combo_t = 0.0
	preparar_combo(str(s.type))
	if NetSync.inst and s.type != "summon" and s.type != "prim":
		NetSync.inst.send(fxd)
	if up > 0:
		SpellArt.upgrade_fx(get_parent(), aim if attack else global_position, col, up)
	if attack and invis:
		invis = false
	mp -= float(s.mana)
	cds[id] = float(s.cd)
	if id == "prim:colapso":
		cds[id] = 0.4  # a recarga de verdade começa quando a onda é lançada
	if prim != null and is_instance_valid(prim) and not _eco_replay:
		prim.ao_lancar(s, pw)
	if eco_t > 0.0 and not _eco_replay and s.type != "prim" and s.type != "summon":
		var id_e := id
		var aim_e := aim
		get_tree().create_timer(0.7).timeout.connect(func(): _eco_magia(id_e, aim_e))
	# só sobe o elemento usado (as fusões sobem os dois, metade cada)
	for e in els:
		skill_gain(e, float(s.mana) / els.size())
	if attack:
		facing = Iso.dir_from_vector(aim - global_position) if (aim - global_position).length() > 4.0 else facing
	conjurar_fx(get_parent(), global_position, id, int(s.tier), els)
	play_action("cast", 0.45 / (5.0 if acel_t > 0.0 else 1.0))


## Círculo no chão em volta de quem conjura: maior quanto mais alta a magia.
static func conjurar_fx(pai: Node, pos: Vector2, id: String, tier: int, els: Array) -> void:
	var fundida := id.begins_with("fus:")
	if tier < 2 and not fundida:
		return
	SpellArt.MagiaFx.circulo(pai, pos, 40.0 + tier * 5.0 + (22.0 if fundida else 0.0), els, 0.9, 0.9)
	if tier >= 6 or fundida:
		SpellArt.MagiaFx.carga(pai, pos + Vector2(0, -40), els, 2.2)


## Invoca (ou cura, se já estiver viva). A fundida desfaz as separadas e vice-versa.
func _summon(id: String, s: Dictionary) -> bool:
	var key := "fus" if id.begins_with("fus:") else str(s.els[0])
	for k in summons.keys():
		var other = summons[k]
		if (key == "fus") != (k == "fus") and is_instance_valid(other):
			other.queue_free()
			summons.erase(k)
	var sm := Summon.make(self, s.els, key == "fus", str(s.nome))
	sm.position = global_position + Vector2(-50, 24)
	get_parent().add_child(sm)
	summons[key] = sm
	_msg("%s invocado!" % sm.display_name, s.color)
	return true


## Outros jogadores vivos a até r quadrados.
func _allies(r: float) -> Array:
	return get_tree().get_nodes_in_group("remote_players").filter(func(rp): return not rp.dead and Rules.gdist(global_position, rp.global_position) <= r)


## Manda uma magia de Luz para um amigo (pela rede) e mostra o brilho nele.
func _ally(rp: Node2D, e: Dictionary) -> void:
	SpellFx.heal(get_parent(), rp.global_position)
	if str(e.get("k", "")) == "heal":
		Medidor.cura(int(e.get("n", 0)))
	if NetSync.inst:
		e["t"] = "ally"
		e["to"] = rp.uid
		e["de"] = display_name
		NetSync.inst.send(e)


## Recebe a magia de Luz de um amigo.
func receive_ally(e: Dictionary) -> void:
	var de := str(e.get("de", "amigo"))
	if str(e.get("k", "")) == "rev":
		if caido_t > 0.0:
			_levantar(de)
		return
	if dead:
		return
	match str(e.get("k", "")):
		"heal":
			_heal(clampf(float(e.get("n", 0)), 0, 99999), Color(0.4, 1, 0.5), false)
			SpellFx.heal(get_parent(), global_position)
		"hot":
			hot_t = maxf(hot_t, clampf(float(e.get("d", 0)), 0, 60))
			_msg("Bênção de %s" % de, Color(1, 0.95, 0.6))
		"buff":
			buff_t = maxf(buff_t, clampf(float(e.get("d", 0)), 0, 300))
			_msg("Aura de Bravura de %s" % de, Color(1, 0.95, 0.6))


## Invocação automática: se a invocação está na barra e não está viva (ou morreu), invoca de novo.
## Se a fundida está na barra e liberada, só ela (para não ficar trocando com as separadas).
func _auto_summon() -> void:
	var ids := []
	for id in bar:
		var s := Spells.get_spell(str(id), classe)
		if not s.is_empty() and s.type == "summon" and spell_unlocked(str(id)):
			ids.append(str(id))
	if ids.has("fus:5"):
		ids = ["fus:5"]
	for id in ids:
		var s2 := Spells.get_spell(id, classe)
		var key := "fus" if id.begins_with("fus:") else str(s2.els[0])
		var cur = summons.get(key)
		if cur != null and is_instance_valid(cur) and not cur.dead:
			continue
		if float(cds.get(id, 0.0)) > 0.0 or mp < float(s2.mana):
			continue
		cast_spell(id)
		return


func summon_died(sm: Summon) -> void:
	for k in summons.keys():
		if summons[k] == sm:
			summons.erase(k)


## Estado das invocações para a rede: [x, y, elemento, fundida, direção, animação].
func summons_state() -> Array:
	var out := []
	for sm in summons.values():
		if is_instance_valid(sm) and not sm.dead:
			out.append([int(sm.global_position.x), int(sm.global_position.y), str(sm.els[0]), 1 if sm.fused else 0, sm.facing, sm.anim])
	return out


## Projétil de alvo único num monstro.
func _atirar(tgt: Node2D, pel: String, big: bool, els: Array, pw: float, origem = null) -> void:
	var de: Vector2 = staff_tip() if origem == null else origem
	SpellArt.projectile(get_parent(), de, tgt, pel, big, els, func():
		if is_instance_valid(tgt) and origem == null and conjunto("arcanista"):
			var vistos := {tgt: true}
			for i in 2:
				var prox := _nearest_to(tgt.global_position, 4.0, vistos)
				if prox == null:
					break
				vistos[prox] = true
				_atirar(prox, pel, false, els, pw * 0.5, tgt.global_position + Vector2(0, -34))
		if is_instance_valid(tgt) and not tgt.dead:
			tgt.take_damage(Rules.roll(pw, float(tgt.info.def)), self, false, els)
			for e in els:
				tgt.apply_effect(e, pw, self, big)
				SpellArt.impact(tgt.get_parent(), tgt.global_position, e, big)
			ElemZone.atingir(tgt.get_parent(), tgt.global_position, 1.2 if big else 0.9, els, pw, self))


## Chain Lightning: raio que salta de alvo em alvo (cada salto até 2/3 do alcance do primeiro tiro,
## nunca no mesmo monstro duas vezes) até não achar mais nenhum. Cada monstro leva o dano cheio.
func _cadeia(primeiro: Node2D, pw: float, els: Array, alcance: float) -> void:
	var salto := alcance * 2.0 / 3.0
	var vistos := {}
	var atual: Node2D = primeiro
	var de := staff_tip()
	var n := 0
	while atual != null and is_instance_valid(atual) and n < 30:
		vistos[atual] = true
		var para := atual.global_position + Vector2(0, -30)
		var origem := de
		SpellArt.fx(get_parent(), origem, 0.28, func(nd, k: float):
			var f := 1.0 - k
			SpellArt.jag(nd, Vector2.ZERO, para - origem, Color(0.7, 0.8, 1.0, f), 2.4, 8, 10.0))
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
func _onda(els: Array, pw: float, raio: float) -> void:
	if els.is_empty():
		return
	for e in els:
		SpellArt.cc(get_parent(), global_position, raio, e)
	if NetSync.inst:
		NetSync.inst.send({"t": "sp", "id": "%s:2" % els[0], "c": classe, "up": 0, "f": facing,
			"ax": snappedf(global_position.x, 0.1), "ay": snappedf(global_position.y, 0.1), "rm": raio / 2.0})
	for m in _monsters():
		if Rules.gdist(global_position, m.global_position) <= raio + 0.3:
			m.take_damage(Rules.roll(pw, float(m.info.def)), self, false, els)
			for e in els:
				m.apply_effect(e, pw, self, true)


## Segunda explosão de uma magia em área (conjunto Cataclismo).
func _eco(onde: Vector2, tela: Vector2, rad: float, els: Array, pw: float, msg: Dictionary) -> void:
	if dead or not is_inside_tree():
		return
	var boom := func():
		for m in _monsters():
			if Iso.to_grid(m.global_position).distance_to(onde) <= rad + 0.3:
				m.take_damage(Rules.roll(pw, float(m.info.def)), self, false, els)
	SpellArt.area(get_parent(), tela, rad, els[0], boom, els)
	if NetSync.inst:
		NetSync.inst.send(msg)


## Escudo explosivo: fere quem estiver a até 2,5 quadrados.
func _explodir_escudo() -> void:
	var pw := shield_boom * 1.2
	shield_boom = 0.0
	_onda(shield_els.duplicate(), pw, 2.5)


## Quanto da vida máxima o escudo segura.
func fracao_escudo(els: Array) -> float:
	if els.size() > 1:
		return 1.0
	return 0.6 if str(els[0]) == elem_b() else 0.3


## Escudo zerado: quebra em cacos com a cor do elemento.
func _break_shield() -> void:
	shield_hp = 0.0
	shield_t = 0.0
	CombatText.add(global_position + Vector2(0, -110), "Escudo quebrou!", shield_col.lightened(0.3), true)
	SpellArt.shield_break(get_parent(), global_position, shield_col, shield_els)
	if shield_boom > 0.0:
		_explodir_escudo()


## Estados da Luz e do escudo (contagem e efeitos por segundo).
func _tick_states(delta: float) -> void:
	if shield_t > 0.0:
		shield_t -= delta
		if shield_t <= 0.0:
			shield_hp = 0.0
			shield_boom = 0.0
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
	if _aura:
		_aura.shield = shield_hp > 0.0
		_aura.force = shield_hp / maxf(1.0, shield_max)
		_aura.shield_col = shield_col
		_aura.shield_els = shield_els
		_aura.spirit = spirit_t > 0.0
		_aura.immortal = immortal_t > 0.0 and not photo_mode
		_aura.wing_cols = [Spellbook.ELEMENTS[elem_a()].cor, Spellbook.ELEMENTS[elem_b()].cor]
		_aura.hot = hot_t > 0.0
	visual.modulate.a = 0.35 if invis else 1.0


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


func use_pot(kind: String) -> void:
	if dead or _pot_cd > 0.0:
		return
	if kind == "hp":
		if hp_pot <= 0 and not Settings.auto.infinitas:
			_msg("Sem poções de vida")
			return
		if not Settings.auto.infinitas:
			hp_pot -= 1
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
	if dist > 12.0:
		foe = null
		return
	if _atk_cd > 0.0 or _action_time > 0.0 or ret_t > 0.0 or (Rules.is_safe(global_position) and not _boneco(foe)) or dist > ATTACK_RANGE:
		return
	_atk_cd = 1.2
	facing = Iso.dir_from_vector(foe.global_position - global_position)
	play_action("cast", 0.35)
	var tgt := foe
	# ataque básico com a cara do elemento (bola de fogo pequena, espinho, jato...), sem bola de luz
	var ea := elem_a()
	SpellArt.projectile(get_parent(), global_position, tgt, ea, false, [ea], func():
		if is_instance_valid(tgt) and not tgt.dead:
			var ml := float(elem_level(elem_a()))
			tgt.take_damage(Rules.roll((9.0 + 1.3 * ml + float(gear().get("ataque", 0))) * Ajustes.classe(classe, "dano") * (1.0 + 0.02 * ml) * (1.25 if buff_t > 0.0 else 1.0), float(tgt.info.def)), self, false, [ea]))


## Zoom da câmera (menu → Gráficos, roda do mouse, + e -).
func set_zoom(z: float) -> void:
	Settings.zoom = clampf(z, Settings.ZOOM_MIN, Settings.ZOOM_MAX)
	if camera:
		camera.zoom = Vector2.ONE * Settings.zoom


## Automação (menu → Automação): cada item liga e desliga sozinho, como na versão 3D.
func _auto_play(delta: float) -> void:
	_auto_t -= delta
	if _auto_t > 0.0 or dead:
		return
	_auto_t = 0.15
	var A := Settings.auto
	var hp_pct := hp * 100.0 / max_hp
	# cura: a magia de cura (Luz 1 ou 4) que estiver na barra
	var heal_id := ""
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
		var ts := Spells.get_spell(tid, classe)
		if not ts.is_empty() and spell_unlocked(tid) and float(cds.get(tid, 0.0)) <= 0.0 and (not Spells.is_attack(ts) or _alive_foe()):
			cast_spell(tid)
			return
	# escudo na barra: ativa sozinho e de novo sempre que quebra ou acaba
	if A.get("escudo_auto", true) and shield_hp <= 0.0 and _action_time <= 0.0:
		for id in bar:
			var sh := magia_variada(str(id))
			if not sh.is_empty() and sh.type == "shield" and spell_unlocked(str(id)) and float(cds.get(str(id), 0.0)) <= 0.0 and mp >= float(sh.mana):
				cast_spell(str(id))
				return
	if A.cura and heal_id != "" and hp_pct <= float(A.cura_pct) and float(cds.get(heal_id, 0.0)) <= 0.0 and _action_time <= 0.0:
		var hm := float(Spells.get_spell(heal_id, classe).mana)
		if mp < hm and A.pocao_mana and _pot_cd <= 0.0:
			use_pot("mp")
		if mp >= hm:
			cast_spell(heal_id)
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
		if near and near != foe:
			if not _alive_foe() or Rules.gdist(global_position, near.global_position) + 0.6 < Rules.gdist(global_position, foe.global_position):
				foe = near
	if A.get("summon_auto", true) and not na_cidade:
		_auto_summon()
	# no ataque automático, as magias de Luz entram sozinhas (cura, bênçãos e proteções)
	if A.ataque and not na_cidade and _action_time <= 0.0 and _auto_luz():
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
		cast_spell(escolha)


## No ataque automático, as magias primordiais da barra entram quando há inimigo por perto.
func _auto_prim() -> bool:
	var dd := Rules.gdist(global_position, foe.global_position)
	for casa in bar:
		var id := str(casa)
		if not id.begins_with("prim:") or ["prim:fenda", "prim:voar", "prim:transposicao"].has(id) or not spell_unlocked(id):
			continue
		var s := Spells.get_spell(id, classe)
		if float(cds.get(id, 0.0)) > 0.0 or mp < float(s.mana) or dd > 9.0:
			continue
		if id == "prim:colapso" and prim != null and is_instance_valid(prim) and prim.colapso_ativo():
			continue
		if id == "prim:escudo" and shield_hp > 0.0:
			continue
		if id == "prim:ascensao" and summons.is_empty():
			continue
		auto_cast = true
		cast_spell(id)
		auto_cast = false
		return true
	return false


## Magias de ataque da barra prontas e ao alcance: [{id, tipo, forca, mana, recarga}].
## "folga" aceita as que ficam prontas dentro desse tempo.
func _ataques(dd: float, folga := 0.0) -> Array:
	var res := []
	for casa in bar:
		var id := str(casa)
		var s := magia_variada(id)
		if s.is_empty() or not Spells.is_attack(s) or not spell_unlocked(id):
			continue
		var recarga := float(cds.get(id, 0.0))
		if recarga > folga or dd > float(s.get("range", 7.0)) + 0.3:
			continue
		res.append({"id": id, "tipo": str(s.type), "mana": float(s.mana), "recarga": recarga,
			"forca": spell_power(s) * Variantes.dano(variante_de(id))})
	return res


## O maior alcance entre as magias de ataque da barra (os summons puxam a luta até aqui).
func alcance_de_ataque() -> float:
	var r := 0.0
	for casa in bar:
		var s := magia_variada(str(casa))
		if s.is_empty() or not Spells.is_attack(s) or not spell_unlocked(str(casa)):
			continue
		r = maxf(r, float(s.get("range", 7.0)))
	return r if r > 0.0 else ATTACK_RANGE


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
	# 2) começar um combo: quem prepara + quem aproveita (pronta já ou logo em seguida)
	if combo_t <= 0.0:
		var depois := _ataques(dd, 1.2)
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
	# 3) o maior dano que a mana paga; com um combo esperando, evita trocá-lo por outro
	var sem_trocar := pagas.filter(func(x): return combo_t <= 0.0 or not Combos.LISTA.has(x.tipo))
	for x in (sem_trocar if not sem_trocar.is_empty() else pagas):
		if x.forca > valor:
			valor = x.forca
			melhor = x.id
	return melhor


## Ataque automático: usa todas as magias de Luz liberadas (estejam ou não na barra).
## Bênção, espírito e aura são renovados quando acabam; as curas entram quando alguém está
## ferido; o véu esconde na hora do aperto; a Ascensão vai quando há luta. Devolve true se lançou.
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
	if vida <= 25.0:
		querer.append_array([8, 7])  # aperto: imortalidade ou esconder
	if vida <= limite:
		querer.append_array([4, 1, 3])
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
	for n in querer:
		var id := "luz:%d" % n
		var s := magia_variada(id)
		if s.is_empty() or not spell_unlocked(id) or float(cds.get(id, 0.0)) > 0.0:
			continue
		if n == 7 and (invis or immortal_t > 0.0):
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
	var fome_x := (Comida.REGEN if saciedade > 0.0 else 1.0) * (2.0 if mago_real else 1.0)
	saciedade = maxf(0.0, saciedade - delta)
	_tick_fome(delta)
	mp = minf(max_mp, mp + delta * Ajustes.classe(classe, "mana_seg") * fome_x)
	hp = minf(max_hp, hp + delta * Ajustes.classe(classe, "vida_seg") * (3.0 if Rules.is_safe(global_position) else 1.0) * fome_x)
	for k in cds:
		cds[k] = maxf(0.0, float(cds[k]) - delta)
	_pot_cd -= delta
	_tick_retorno(delta)
	combo_t = maxf(0.0, combo_t - delta)
	_auto_attack(delta)
	_auto_play(delta)
	_tick_states(delta)
	_save_t -= delta
	if _save_t <= 0.0:
		_save_t = 10.0
		save()


## Asas da Ascensão: uma camada atrás e outra na frente do corpo (ver scripts/world/asas.gd).
func _criar_asas() -> void:
	for na_frente in [false, true]:
		var asas = preload("res://scripts/world/asas.gd").new()
		asas.pl = self
		asas.frente = na_frente
		add_child(asas)


func _unhandled_input(ev: InputEvent) -> void:
	if dead:
		return
	var mb := ev as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var np := npc_at(get_global_mouse_position())
		if np != null:
			if Rules.gdist(global_position, np.global_position) <= (3.2 if np is HouseChest else 2.5):
				_open_npc(np)
			else:
				_talk = np
				target = np.global_position
				marker.show_at(target)
			return
		var m := monster_at(get_global_mouse_position())
		if m != null:
			foe = m
			return
		target = get_global_mouse_position()
		marker.show_at(target)
	if mb and mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		set_zoom(Settings.zoom * (1.08 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.08))
		Settings.save()
		return
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		cast_at(get_global_mouse_position())
	var mm := ev as InputEventMouseMotion
	if mm and mm.button_mask & MOUSE_BUTTON_MASK_LEFT and target != null:
		target = get_global_mouse_position()
	var k := ev as InputEventKey
	if get_viewport().gui_get_focus_owner() == null and k and k.pressed and not k.echo:
		var kc := k.physical_keycode
		if casa_da_tecla(kc) >= 0:
			cast_slot(casa_da_tecla(kc) + (POR_FILEIRA if k.alt_pressed else 0), get_global_mouse_position())
		elif kc >= KEY_KP_1 and kc <= KEY_KP_8:
			cast_slot(kc - KEY_KP_1 + (8 if k.alt_pressed else 0), get_global_mouse_position())
		elif kc == KEY_EQUAL or kc == KEY_KP_ADD or kc == KEY_MINUS or kc == KEY_KP_SUBTRACT:
			set_zoom(Settings.zoom * (1.1 if kc == KEY_EQUAL or kc == KEY_KP_ADD else 1.0 / 1.1))
			Settings.save()
		elif kc == KEY_C:
			esquivar()
		elif kc == KEY_T:
			retornar(true)  # teleporta para o templo
		elif kc == KEY_SHIFT:
			esquivar()  # dash
		elif kc == KEY_R and caido_t <= 0.0:
			run_toggle = not run_toggle
			_msg("Corrida automática %s" % ("ligada" if run_toggle else "desligada"), Color(0.8, 0.95, 0.8))
		elif kc == KEY_Q:
			use_pot("hp")
		elif kc == KEY_E:
			use_pot("mp")
		elif kc == KEY_SPACE:
			target_nearest()
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector2.ZERO
		return
	_tick_empurrao(delta)
	if _talk != null and is_instance_valid(_talk) and Rules.gdist(global_position, _talk.global_position) <= 2.2:
		_open_npc(_talk)
	if _esq_t > 0.0:
		_mover_esquiva(delta)
		return
	var d := _direcao_entrada()
	if d != Vector2.ZERO:
		target = null
	elif target != null:
		var to: Vector2 = target - global_position
		if to.length() < 5.0:
			target = null
		else:
			d = to
			if get_slide_collision_count() > 0 and get_real_velocity().length() < 5.0:
				target = null
	_tick_debuffs(delta)
	if debuffs.has("preso") or debuffs.has("atordoado"):
		d = Vector2.ZERO
	var ws := walk_speed
	var rs := run_speed
	if debuffs.has("lento"):
		walk_speed *= 0.55
		run_speed *= 0.55
	move(d, run_toggle, delta)
	walk_speed = ws
	run_speed = rs
	if target != null and velocity == Vector2.ZERO:
		target = null


## Círculo no chão que se fecha enquanto o retorno é canalizado.
class ReturnRing:
	extends Node2D
	var cor := Color.WHITE
	var progresso := 0.0
	var _t := 0.0

	func _ready() -> void:
		z_index = -4

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		var c := cor.lightened(0.35)
		ElemArt.circle(self, Vector2.ZERO, 46.0, Color(c, 0.12 + 0.18 * progresso))
		ElemArt.arc(self, Vector2.ZERO, 46.0, 0, TAU, 40, Color(c, 0.35), 2.0)
		ElemArt.arc(self, Vector2.ZERO, 46.0, -PI / 2, -PI / 2 + TAU * progresso, 40, Color(c, 0.95), 5.0)
		for i in 6:
			var a := _t * 2.4 + TAU * i / 6.0
			ElemArt.circle(self, Vector2(cos(a), sin(a)) * lerpf(52.0, 16.0, progresso), 3.5, Color(1, 1, 0.9, 0.9))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Marcador no chão onde você tocou para andar.
class TapMarker:
	extends Node2D
	var _t := 1.0

	func show_at(p: Vector2) -> void:
		global_position = p
		_t = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if _t < 1.0:
			_t += delta * 1.8
			queue_redraw()

	func _draw() -> void:
		if _t >= 1.0:
			return
		var a := 1.0 - _t
		var r := 10.0 + _t * 10.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
		ElemArt.arc(self, Vector2.ZERO, r, 0, TAU, 24, Color(1, 0.75, 0.35, a), 2.0)
		ElemArt.arc(self, Vector2.ZERO, r * 0.5, 0, TAU, 16, Color(1, 0.75, 0.35, a * 0.6), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Brilhos dos estados: escudo (elipse na cor do elemento), espírito de luz no ombro,
## bênção (cura contínua) e asas de luz na imortalidade.
class StatusAura:
	extends Node2D
	var shield := false
	var shield_col := Color.WHITE
	var shield_els: Array = []
	## Fração do escudo que resta (a aura enfraquece quando está quase quebrando).
	var force := 1.0
	## Tamanho da aura do escudo: altura e alargamento horizontal (deixa a forma quase redonda).
	const AURA_ALT := 94.0
	const AURA_LARG := 1.45
	var spirit := false
	var immortal := false
	## Asas da Ascensão: uma de cada elemento que o mago domina.
	var wing_cols := [Color(1, 0.95, 0.7), Color(1, 0.95, 0.7)]
	var hot := false
	var _t := 0.0

	func _ready() -> void:
		material = SpellFx._add_mat()
		z_index = 3

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	## Escudo com a cara do elemento.
	func _draw_shield(el: String) -> void:
		var c := Vector2(0, -36)
		match el:
			"fogo":  # Escudo de Chamas: línguas de fogo em volta
				for i in 14:
					var a := TAU * i / 14.0 + _t * 1.5
					var p := c + Vector2(cos(a) * 26, sin(a) * 30)
					var h := 10 + sin(_t * 9 + i) * 5
					SpellArt.poly(self, PackedVector2Array([p + Vector2(-4, 0), p + Vector2(0, -h), p + Vector2(4, 0)]), Color(1, 0.5 + 0.2 * sin(i), 0.1, 0.55))
			"lava":  # placas de rocha com veios de lava girando
				for i in 5:
					var a := TAU * i / 5.0 + _t * 0.8
					var p := c + Vector2(cos(a) * 28, sin(a) * 16)
					SpellArt.rock(self, p, 7, Color(0.2, 0.08, 0.05), i, a)
					draw_line(p + Vector2(-3, 0), p + Vector2(3, 1), Color(1, 0.5, 0.1), 1.5)
			"agua":  # bolha d'água com ondulação
				draw_set_transform(c, 0.0, Vector2(1.0, 1.25))
				ElemArt.circle(self, Vector2.ZERO, 30, Color(0.3, 0.6, 1, 0.12))
				for i in 2:
					ElemArt.arc(self, Vector2.ZERO, 30 - i * 3 + sin(_t * 4 + i) * 1.5, 0, TAU, 40, Color(0.6, 0.85, 1, 0.45), 2.0, SpellArt.AA)
				ElemArt.arc(self, Vector2(-10, -12), 8, PI, PI * 1.5, 10, Color(1, 1, 1, 0.6), 2.0, SpellArt.AA)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"gelo":  # Armadura de Gelo: cristais em volta
				for i in 9:
					var a := TAU * i / 9.0
					var p := c + Vector2(cos(a) * 22, sin(a) * 28)
					var tip := p + Vector2(cos(a), sin(a)) * 10
					SpellArt.poly(self, PackedVector2Array([p + Vector2(-3, 0), tip, p + Vector2(3, 0)]), Color(0.8, 0.95, 1, 0.75))
			"vento":  # vento girando
				for i in 3:
					var a0 := _t * 5.0 + i * 2.1
					draw_set_transform(c, 0.0, Vector2(1.0, 1.25))
					ElemArt.arc(self, Vector2.ZERO, 26 + i * 3, a0, a0 + 2.0, 16, Color(0.85, 1, 0.95, 0.55), 2.0, SpellArt.AA)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"raio":  # arcos elétricos
				for i in 3:
					var a := randf() * TAU
					var p1 := c + Vector2(cos(a) * 26, sin(a) * 32)
					var p2 := c + Vector2(cos(a + 0.8) * 26, sin(a + 0.8) * 32)
					SpellArt.jag(self, p1, p2, Color(0.8, 0.8, 1, 0.9), 1.3, 4, 5.0)
			"terra":  # Pele de Pedra: placas de pedra no corpo
				for i in 6:
					var p := c + Vector2((i % 2) * 12 - 6, -18 + i * 9)
					SpellArt.rock(self, p, 6, Color(0.45, 0.4, 0.35, 0.8), i + 11)
			"natureza":  # Casca de Árvore: vinhas e casca em volta
				for i in 4:
					var a := TAU * i / 4.0 + _t * 0.4
					SpellArt.root(self, Vector2(cos(a) * 16, 4 + sin(a) * 6), 60, 10, 1.0, Color(0.35, 0.28, 0.15, 0.8), 2.5)
			_:
				draw_set_transform(c, 0.0, Vector2(1.0, 1.25))
				ElemArt.arc(self, Vector2.ZERO, 30, 0, TAU, 40, Color(shield_col, 0.4), 3.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw() -> void:
		if shield:
			# escudo mágico: aura de ki envolvendo o corpo todo, nas cores do(s) elemento(s) do escudo
			var c1: Color = shield_col
			var c2: Color = shield_col.lightened(0.5)
			if shield_els.size() >= 1 and Spellbook.ELEMENTS.has(str(shield_els[0])):
				c1 = Spellbook.ELEMENTS[str(shield_els[0])].cor
				c2 = c1.lightened(0.25)
			if shield_els.size() >= 2 and Spellbook.ELEMENTS.has(str(shield_els[1])):
				c2 = (Spellbook.ELEMENTS[str(shield_els[1])].cor as Color).lightened(0.3)
			# arredondada e larga: cobre todo o sprite (correndo, lançando magia, em qualquer direção)
			draw_set_transform(Vector2(0, -46), 0.0, Vector2(AURA_LARG, 1.0))
			SpellArt.ki_aura(self, Vector2.ZERO, AURA_ALT, c1, c2, _t, force, str(shield_els[0]) if shield_els.size() > 0 else "")
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# e por cima, a cara de cada elemento (chamas, rocha com lava, bolha, cristais, vento, raios, pedra, vinhas)
			for e in shield_els:
				_draw_shield(str(e))
		if hot:
			for i in 3:
				var k := fmod(_t * 0.6 + i / 3.0, 1.0)
				ElemArt.circle(self, Vector2(sin(_t * 2 + i * 2.1) * 14, -10 - k * 60), 2.0, Color(1, 0.95, 0.6, 1.0 - k))
		if spirit:
			var p := Vector2(16 + sin(_t * 2.0) * 4, -78 + cos(_t * 3.0) * 4)
			ElemArt.circle(self, p, 9, Color(1, 0.95, 0.65, 0.25))
			ElemArt.circle(self, p, 4, Color(1, 0.98, 0.85))


## Efeitos ruins no corpo do jogador: veneno (bolhas verdes estourando e pingando de partes
## do corpo), lento (gosma/geada escorrendo nas pernas), preso (fios de teia e raízes
## enrolando as pernas), atordoado (estrelas girando na cabeça).
class DebuffFx:
	extends Node2D
	var pl: Node
	var _t := 0.0
	const PTS := [Vector2(0, -80), Vector2(-11, -64), Vector2(11, -64), Vector2(-16, -46), Vector2(16, -46), Vector2(0, -52), Vector2(-6, -30), Vector2(6, -30), Vector2(-6, -12), Vector2(6, -12)]

	func _ready() -> void:
		z_index = 2

	func _process(d: float) -> void:
		_t += d
		visible = not pl.debuffs.is_empty() and not pl.dead
		if visible:
			queue_redraw()

	func _draw() -> void:
		var db: Dictionary = pl.debuffs
		if db.has("veneno"):
			for i in PTS.size():
				var p: Vector2 = PTS[i]
				var f := fmod(_t * (0.7 + (i % 3) * 0.2) + i * 0.29, 1.0)
				if f < 0.7:
					var r := 1.5 + f * 4.0
					ElemArt.circle(self, p + Vector2(0, -f * 6.0), r, Color(0.45, 0.95, 0.3, 0.6))
					ElemArt.arc(self, p + Vector2(-1, -f * 6.0 - 1), r * 0.6, PI * 1.1, PI * 1.6, 6, Color(0.9, 1, 0.8, 0.8), 1.0)
				else:
					var q := (f - 0.7) / 0.3
					ElemArt.drop(self, p + Vector2(0, q * 26.0), Vector2(0, 300), 2.0, Color(0.4, 0.85, 0.25, 0.8 * (1.0 - q)))
			for i in 3:
				var f2 := fmod(_t * 0.5 + i * 0.33, 1.0)
				ElemArt.puff(self, Vector2(sin(_t + i * 2.0) * 10.0, -50 - f2 * 40.0), 6.0 + f2 * 8.0, Color(0.4, 0.8, 0.25, 0.18 * (1.0 - f2)))
		if db.has("lento"):
			for i in 5:
				var x := (i - 2) * 5.0
				var f := fmod(_t * 0.6 + i * 0.21, 1.0)
				ElemArt.ribbon(self, PackedVector2Array([Vector2(x, -26), Vector2(x + sin(i) * 2.0, -26 + 10.0 + f * 14.0)]), 2.5, 1.0, Color(0.7, 0.85, 1.0, 0.55))
				ElemArt.drop(self, Vector2(x, -26 + 10.0 + f * 14.0), Vector2(0, 250), 1.8, Color(0.75, 0.9, 1.0, 0.7 * (1.0 - f)))
		if db.has("preso"):
			for i in 5:
				var a := TAU * i / 5.0 + _t * 0.3
				var b := Vector2(cos(a) * 14.0, sin(a) * 6.0)
				var lp := PackedVector2Array()
				for j in 8:
					var f := j / 7.0
					lp.append(b.lerp(Vector2(sin(a + f * 3.0) * 7.0, -8 - f * 26.0), f))
				ElemArt.polyline(self, lp, Color(0.95, 0.95, 0.9, 0.75), 1.2)
				ElemArt.vine(self, lp, 1.0, 2.2, i * 17, 0.8, false)
		if db.has("atordoado"):
			for i in 3:
				var a := _t * 5.0 + TAU * i / 3.0
				ElemArt.star(self, Vector2(cos(a) * 13.0, -96 + sin(a) * 4.0), 4.5, Color(1, 0.9, 0.4), _t * 3.0)
