class_name NpcDialog
extends CanvasLayer
## Conversa com os NPCs da vila: lojas (scripts/game/lojas.gd), Lira (cura) e Elyra (missões).

const Lojas := preload("res://scripts/game/lojas.gd")
const Registro := preload("res://scripts/game/registro.gd")
const Aneis := preload("res://scripts/equipment/aneis.gd")
const Comida := preload("res://scripts/game/comida.gd")
const Amuletos := preload("res://scripts/equipment/amuletos.gd")
const GOLD := Color(0.92, 0.82, 0.6)
const DIM := Color(0.72, 0.66, 0.58)
static func preco_pocao() -> int:
	return int(Ajustes.geral("preco_pocao"))

## Preço fixo de alguns itens das lojas: [id, preço]. O resto sai de item_price().
const SHOP := [["varinha_aprendiz", 30], ["livro_feiticos", 40], ["chapeu_aprendiz", 40], ["sandalias", 20], ["manto_estudioso", 60], ["saia_linho", 30], ["colar_protecao", 150], ["turbante_mistico", 300], ["botas_ligeiras", 350], ["amuleto_mana", 400]]


static var inst: NpcDialog
var player: Player
var npc: Npc
var _box: PanelContainer
var _col: VBoxContainer


func _enter_tree() -> void:
	inst = self
	layer = 3


func _exit_tree() -> void:
	if inst == self:
		inst = null


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	return UiKit.inner(bg, border, 8, 10)


func _lbl(t: String, size := 16, col := GOLD) -> Label:
	var l := UiKit.label(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(minf(480.0, _w() - 40.0), 0)
	return l


func _btn(t: String, cb: Callable) -> Button:
	var b := UiKit.button(t, cb, 14)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _w() -> float:
	return UiKit.center_rect(get_viewport().get_visible_rect().size, Vector2(600, 440)).size.x


var _tab := "pocoes"
var _scroll: ScrollContainer


## Falas da Elyra, recepcionista da Guilda dos Aventureiros (na cidade murada).
const FALAS_ELFA := [
	"Vim das florestas do leste. A cidade é barulhenta, mas o balcão da guilda tem a melhor vista da praça.",
	"Essa adaga na perna? Presente da minha mãe. Nunca saio sem ela, nem pra tomar sorvete.",
	"Dizem que tem um dragão vermelho lá no norte, depois da caverna. Eu é que não vou lá sozinha.",
	"Os guardas dos portões falam muito, mas lutam bem. Já vi um derrubar um lobo com um soco.",
	"Elfos vivem muito tempo. Mesmo assim, eu acho que a vida é curta demais pra recusar um gelado.",
]
const SOBRE_GUILDA := "A Guilda dos Aventureiros reúne quem caça fora das muralhas: aqui você se registra, pega pedidos do quadro e recebe pelo que trouxe. Peça uma missão a mim e volte quando terminar."
const SERVICO_ELFA := "As missões da guilda vêm em pares: primeiro eu peço uma caçada, depois uma coleta dos itens que esses monstros soltam. Quanto mais forte você fica, mais perigosas elas ficam."
var _fala_elfa := -1


var _fala_morador := {}


func _conversar_morador() -> void:
	if npc.falas.is_empty():
		_render("Bom dia.")
		return
	var i: int = (int(_fala_morador.get(npc.display_name, -1)) + 1) % npc.falas.size()
	_fala_morador[npc.display_name] = i
	_render(str(npc.falas[i]))


func _conversar_elfa() -> void:
	_fala_elfa = (_fala_elfa + 1) % FALAS_ELFA.size()
	_render(FALAS_ELFA[_fala_elfa])


## Há conversa aberta? (o HUD não usa os toques enquanto isso)
static var talking := false


func _esquecer_venda() -> void:
	_confirmando = false


func open(n: Npc, p: Player) -> void:
	_esquecer_venda()
	talking = true
	npc = n
	player = p
	if _box:
		_box.queue_free()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", UiKit.box())
	center.add_child(_box)
	_box.tree_exited.connect(center.queue_free)
	var r := UiKit.center_rect(get_viewport().get_visible_rect().size, Vector2(600, 440))
	_box.custom_minimum_size = Vector2(r.size.x, 0)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(r.size.x - 28, minf(r.size.y, get_viewport().get_visible_rect().size.y - 40.0))
	_box.add_child(_scroll)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 8)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_col)
	_tab = "pocoes" if _loja() == "mercador" else "itens"
	_confirmar_item = ""
	_render("")


## Loja de quem está conversando ("" = não vende nada).
func _loja() -> String:
	if npc == null:
		return ""
	return str(npc.get_meta("loja", "mercador" if npc.role == "mercador" else ""))


func close() -> void:
	talking = false
	if _box:
		_box.queue_free()
		_box = null
	npc = null


func is_open() -> bool:
	return _box != null


func _row(btns: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for b in btns:
		h.add_child(b)
	return h


func _render(say: String) -> void:
	for c in _col.get_children():
		c.queue_free()
	_col.add_child(UiKit.title(npc.display_name, 22))
	var nm := player.display_name if player.display_name != "" else Chars.nome
	var loja := _loja()
	if loja != "":
		_col.add_child(_lbl(str(Lojas.SAUDACAO[loja]) % nm, 15))
		var tabs := []
		var abas := [["pocoes", "Poções"], ["itens", "Itens de chefe"], ["vender", "Vender"]] if loja == "mercador" else [["itens", "Comprar"], ["vender", "Vender"]]
		if loja == "padaria":
			abas = [["itens", "Comprar"], ["vender", "Vender comida"]]
		for tb in abas:
			var key: String = tb[0]
			var bt := UiKit.button(tb[1], func():
				_tab = key
				_render(""), 14, _tab == key)
			bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tabs.append(bt)
		_col.add_child(_row(tabs))
		_col.add_child(_lbl("Seu ouro: %d" % player.gold, 14, Color(1, 0.85, 0.35)))
		match _tab:
			"pocoes":
				_col.add_child(_lbl("%d de ouro cada  ·  você tem %d de vida e %d de mana" % [preco_pocao(), player.hp_pot, player.mp_pot], 13, DIM))
				_col.add_child(_row([_btn("Vida ×1", func(): _buy("hp", 1)), _btn("Vida ×5", func(): _buy("hp", 5)), _btn("Vida ×20", func(): _buy("hp", 20))]))
				_col.add_child(_row([_btn("Mana ×1", func(): _buy("mp", 1)), _btn("Mana ×5", func(): _buy("mp", 5)), _btn("Mana ×20", func(): _buy("mp", 20))]))
			"itens":
				if loja == "padaria":
					_padaria()
				else:
					_equip_shop()
			"vender":
				_sell_page()
		if not npc.falas.is_empty():
			_col.add_child(_row([_btn("Conversar", _conversar_morador)]))
	elif npc.role == "rei":
		_rei_page(nm)
	elif npc.role == "morador":
		_col.add_child(_lbl("Olá, %s." % nm, 15))
		_col.add_child(_row([_btn("Conversar", _conversar_morador)]))
	elif npc.role == "elfa":
		_col.add_child(_lbl("Bem-vindo à Guilda dos Aventureiros, %s! Eu sou a Elyra, cuido do balcão." % nm, 15))
		_col.add_child(_row([_btn("Conversar", _conversar_elfa), _btn("Sobre a guilda", func(): _render(SOBRE_GUILDA)), _btn(_rotulo_tarefa("Pedir missão"), _task)]))
		if player.mochila < player.Mochilas.QUANTAS:
			var rot := "Missão de Chefe" if player.mochila_missao.is_empty() else ("Receber mochila" if bool(player.mochila_missao.feito) else "Ver missão de Chefe")
			_col.add_child(_row([_btn(rot, _missao_mochila)]))
		if not player.premios.is_empty():
			_premios_page()
		else:
			var falta := ItemRewards.A_CADA - player.quests_done % ItemRewards.A_CADA
			_col.add_child(_lbl("Recompensa à escolha em %d missão(ões)." % falta, 13, DIM))
	else:
		_col.add_child(_lbl("Que a luz te guarde, %s. As missões de caça ficam com a Elyra, na Guilda." % nm))
		_col.add_child(_row([_btn("Curar", _cure)]))
	if say != "":
		_col.add_child(_lbl("“%s”" % say, 15, Color(1, 0.92, 0.75)))
	_col.add_child(UiKit.sep())
	_col.add_child(UiKit.button("Fechar", close, 15, true))


## Preço de um equipamento: o da tabela SHOP, ou nível e atributos. Chefe custa o triplo.
static func item_price(id: String) -> int:
	var o = Ajustes.secao("itens").get(id.get_slice("#", 0), {})
	if o.has("preco"):
		return int(o.preco)
	for linha in SHOP:
		if String(linha[0]) == id:
			return int(linha[1])
	var it := ItemDB.get_item(id)
	if it == null:
		return 0
	if id.begins_with("chefe_"):
		return Lojas.preco_chefe(it)
	var soma := 0
	for k in it.stats:
		soma += int(it.stats[k])
	return int(round(float(40 + it.level_req * it.level_req * 6 + soma * 10) / 5.0)) * 5


func _stats_short(d: Dictionary) -> String:
	var nomes := {"vida": "vida", "mana": "mana", "defesa": "defesa", "magia": "magias", "ataque": "ataque", "velocidade": "velocidade"}
	var partes := PackedStringArray()
	for k in d:
		var chave := str(k)
		var nm: String = nomes.get(chave, Rules.skill_name(chave).to_lower())
		partes.append("+%d %s" % [int(d[k]), nm])
	return ", ".join(partes)


## O regente: promoção a Mago Primordial (nível 60), que dobra a regeneração e abre as magias primordiais.
func _rei_page(nm: String) -> void:
	if player.mago_real:
		_col.add_child(_lbl("Mago Primordial %s, as magias primordiais respondem a você. Use-as com sabedoria." % nm, 15))
	elif player.level >= 60:
		_col.add_child(_lbl("%s, a Corte reconhece o seu poder. Aceita o título de Mago Primordial?" % nm, 15))
		_col.add_child(_btn("Aceitar a promoção a Mago Primordial", func():
			player.mago_real = true
			player.save()
			SpellFx.level_up(player.get_parent(), player.global_position, Color(0.8, 0.6, 1.0))
			Registro.add("aviso", "Você é agora Mago Primordial: regeneração em dobro e magias primordiais.")
			_render("Levante-se, Mago Primordial. A regeneração de vida e de mana dobra, e as magias primordiais se abrem: uma nova a cada 15 níveis.")))
	else:
		_col.add_child(_lbl("Volte quando for nível 60, %s: então a Corte pode lhe dar o título de Mago Primordial. (Você está no nível %d.)" % [nm, player.level], 15))
	if not npc.falas.is_empty():
		_col.add_child(_row([_btn("Conversar", _conversar_morador)]))


## Padaria: comida que enche a barriga (ver game/comida.gd).
func _padaria() -> void:
	var Co = player.Comida
	_col.add_child(_lbl("Você está %s%s." % ["alimentado, restam %d min" % int(ceil(player.saciedade / 60.0)) if player.alimentado() else "com fome", "" if player.alimentado() else " (sem o bônus de vida e mana)"], 13, DIM))
	for par in Co.PADARIA:
		var id := str(par[0])
		var preco := int(par[1])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemSlot.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.set_loot(id, int(player.loot.get(id, 0)))
		ic.disabled = true
		h.add_child(ic)
		var l := UiKit.label("%s\n%d min de barriga cheia  ·  %d ouro" % [Loot.nome(id), Co.segundos(id) / 60, preco], 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b1 := UiKit.button("Comer", func(): _comer_aqui(id, preco), 13)
		b1.custom_minimum_size = Vector2(84, 36)
		h.add_child(b1)
		var b2 := UiKit.button("Levar", func(): _comprar_comida(id, preco), 13)
		b2.custom_minimum_size = Vector2(84, 36)
		h.add_child(b2)
		_col.add_child(h)


func _comprar_comida(id: String, preco: int) -> bool:
	if player.gold < preco:
		_render("Isso custa %d de ouro, e você só tem %d." % [preco, player.gold])
		return false
	if not player.add_loot(id):
		_render("Sua mochila está cheia. Venda alguma coisa antes.")
		return false
	player.gold -= preco
	player.save()
	_render("Aqui está: %s. Para comer, toque no item na mochila." % Loot.nome(id))
	return true


func _comer_aqui(id: String, preco: int) -> void:
	if _comprar_comida(id, preco):
		player.comer(id)
		_render("Que delícia! Barriga cheia por %d min: vida e mana em dobro." % int(ceil(player.saciedade / 60.0)))


func _equip_shop() -> void:
	var lista := ScrollContainer.new()
	lista.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lista.custom_minimum_size = Vector2(0, 260)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.add_child(lista)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lista.add_child(box)
	var itens: Array[EquipmentItem] = []
	for it in ItemDB.items.values():
		if it is EquipmentItem and not String(it.id).contains("#") and not String(it.id).begins_with("serie."):
			itens.append(it)
	# conjuntos por nível da classe: o que o jogador já alcança e o próximo
	var atual := clampi(player.level / 10, 1, player.Series.QUANTOS)
	var ordens := [atual]
	if atual < player.Series.QUANTOS:
		ordens.append(atual + 1)
	for ordem in ordens:
		for peca in player.Series.PECAS:
			itens.append(ItemDB.get_item(player.Series.id_de(ordem, player.classe, peca)))
		itens.append(ItemDB.get_item(Aneis.id_de(ordem)))
		itens.append(ItemDB.get_item(Amuletos.id_de(ordem)))
	var loja := _loja()
	itens.assign(itens.filter(func(x): return Lojas.vende(loja, x)))
	if itens.is_empty():
		var vazio := UiKit.label("Não há equipamentos à venda.", 14, DIM)
		vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vazio.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(vazio)
		return
	itens.sort_custom(func(a, b):
		if a.slot != b.slot:
			return a.slot < b.slot
		if a.level_req != b.level_req:
			return a.level_req < b.level_req
		return String(a.display_name) < String(b.display_name)
	)
	var ultimo := -1
	for it in itens:
		if it.slot != ultimo:
			if ultimo != -1:
				var espaco := Control.new()
				espaco.custom_minimum_size = Vector2(0, 6)
				espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
				box.add_child(espaco)
			ultimo = it.slot
			var hdr := UiKit.label(EquipSlot.slot_name(it.slot), 12, Color(1, 0.82, 0.4))
			hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(hdr)
		box.add_child(_equip_row(it))


func _equip_row(item: EquipmentItem) -> HBoxContainer:
	var id := String(item.id)
	var preco := item_price(id)
	var ja_tem := player.owns_base(id) and not Aneis.eh(id)  # anel: pode ter vários
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size.y = 36
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := ItemSlot.new()
	s.custom_minimum_size = Vector2(32, 32)
	s.set_item(item, item.slot)
	s.disabled = true
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nome := UiKit.label(item.display_name, 14, GOLD)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(nome)
	var nv := UiKit.label("nv %d" % item.level_req, 12, Color(1, 0.35, 0.3) if player.level < item.level_req else DIM)
	nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(nv)
	var st := _stats_short(item.stats)
	if st != "":
		var sl := UiKit.label(st, 12, DIM)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid.add_child(sl)
	row.add_child(mid)
	var direita := VBoxContainer.new()
	direita.add_theme_constant_override("separation", 2)
	direita.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	direita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ouro := UiKit.label("%d ouro" % preco, 12, Color(1, 0.85, 0.35))
	ouro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ouro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ouro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direita.add_child(ouro)
	var comprar := UiKit.button("Já tem" if ja_tem else "Comprar", _buy_item.bind(id, preco), 13)
	comprar.disabled = ja_tem
	comprar.custom_minimum_size = Vector2(84, 36)
	comprar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ja_tem:
		comprar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direita.add_child(comprar)
	row.add_child(direita)
	return row


## As três recompensas à escolha, com raridade e atributos.
func _premios_page() -> void:
	_col.add_child(_lbl("Escolha UMA recompensa:", 15, Color(1, 0.82, 0.4)))
	for x in player.premios:
		var id := str(x)
		var it := ItemDB.get_item(id)
		if it == null:
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemSlot.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.set_item(it, it.slot)
		ic.disabled = true
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
		var r := ItemRewards.raridade(id)
		var cor: Color = ItemRewards.RARIDADES[r][2] if r > 0 else Color(0.35, 0.95, 0.45)
		var l := UiKit.label("%s  (nv %d)\n%s\n%s" % [it.display_name, it.level_req, _stats_short(it.stats), EquipSlot.slot_name(it.slot) if r > 0 else it.detalhes + " · " + EquipSlot.slot_name(it.slot)], 13, cor)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := UiKit.button("Escolher", func():
			if player.escolher_premio(id):
				_render("É seu. Equipe no painel de equipamento."), 13)
		b.custom_minimum_size = Vector2(90, 38)
		h.add_child(b)
		_col.add_child(h)


## Esperando o "sim" para vender os equipamentos junto com o saque.
var _confirmando := false
## Item da venda avulsa esperando o segundo toque.
var _confirmar_item := ""


## Padaria: compra só comida.
func _vender_comida() -> void:
	var achou := false
	for k in player.loot.keys():
		var id := str(k)
		if not Comida.eh(id):
			continue
		achou = true
		var q := int(player.loot[k])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemSlot.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.set_loot(id, q)
		ic.disabled = true
		h.add_child(ic)
		var l := UiKit.label("%s ×%d
%d ouro cada" % [Loot.nome(id), q, Loot.preco(id)], 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b1 := UiKit.button("Vender 1", func(): _sell(id, 1), 13)
		b1.custom_minimum_size = Vector2(86, 36)
		h.add_child(b1)
		var b2 := UiKit.button("Todos", func(): _sell(id, int(player.loot.get(id, 0))), 13)
		b2.custom_minimum_size = Vector2(70, 36)
		h.add_child(b2)
		_col.add_child(h)
	if not achou:
		_col.add_child(_lbl("Você não tem comida para vender.", 14, DIM))


## O que esta loja leva no "vender tudo": só o mercador leva o saque.
func _equips_do_lote() -> Array:
	var loja := _loja()
	return player.equipamentos_para_vender().filter(func(id): return Lojas.compra(loja, ItemDB.get_item(id)))


## Equipamentos guardados que a loja aceita, um por um (com confirmação no segundo toque).
func _venda_avulsa() -> void:
	var loja := _loja()
	var vestidos := player.equipment.to_ids().values()
	var lista := []
	for id in player.bag:
		var it := ItemDB.get_item(str(id))
		if it != null and not vestidos.has(str(id)) and Lojas.compra(loja, it):
			lista.append(str(id))
	if lista.is_empty():
		return
	_col.add_child(_lbl("Equipamentos guardados:", 14, Color(1, 0.82, 0.4)))
	for id in lista:
		var it := ItemDB.get_item(id)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemSlot.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.set_item(it, it.slot)
		ic.disabled = true
		h.add_child(ic)
		var l := UiKit.label("%s  (nv %d)\n%d ouro" % [it.display_name, it.level_req, player.preco_de_venda(it)], 13)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := UiKit.button("Confirmar?" if _confirmar_item == id else "Vender", _sell_item.bind(id), 13, _confirmar_item == id)
		b.custom_minimum_size = Vector2(96, 36)
		h.add_child(b)
		_col.add_child(h)


func _sell_item(id: String) -> void:
	if _confirmar_item != id:
		_confirmar_item = id
		_render("")
		return
	_confirmar_item = ""
	var it := ItemDB.get_item(id)
	if it == null or not player.bag.has(id) or player.equipment.to_ids().values().has(id) or not Lojas.compra(_loja(), it):
		return
	var g: int = player.preco_de_venda(it)
	player.bag.erase(id)
	player.gold += g
	player.save()
	_render("Fico com %s por %d de ouro." % [it.display_name, g])


func _sell_page() -> void:
	var mercador := _loja() == "mercador"
	if _loja() == "padaria":
		_vender_comida()
		return
	# comida só se compra e se vende na padaria (Dona Berta)
	var keys := player.loot.keys().filter(func(k): return not Comida.eh(str(k))) if mercador else []
	var equips := _equips_do_lote()
	if keys.is_empty() and equips.is_empty():
		_col.add_child(_lbl("Não há nada para vender em lote. Cace criaturas: elas deixam peles, ossos, gosmas e mais." if mercador else "Nada fraco ou de outro elemento para vender em lote.", 14, DIM))
		_venda_avulsa()
		return
	keys.sort_custom(func(a, b): return Loot.preco(str(a)) > Loot.preco(str(b)))
	var total := 0
	for k in keys:
		total += int(player.loot[k]) * Loot.preco(str(k))
	var dos_equips := 0
	for id in equips:
		dos_equips += player.preco_de_venda(ItemDB.get_item(id))
	if _confirmando and not equips.is_empty():
		# venda de equipamento não tem volta: mostra a lista antes
		_col.add_child(_lbl("Estes %d equipamentos também serão vendidos (+%d ouro):" % [equips.size(), dos_equips], 14, Color(1, 0.82, 0.4)))
		for id in equips:
			var it := ItemDB.get_item(id)
			var motivo := "outro elemento" if player.de_outro_elemento(it) else "mais fraco"
			_col.add_child(_lbl("• %s (nv %d, %s) +%d" % [it.display_name, it.level_req, motivo, player.preco_de_venda(it)], 13, DIM))
		_col.add_child(_row([
			_btn("Confirmar venda  (+%d ouro)" % (total + dos_equips), _sell_all),
			_btn("Cancelar", func():
				_confirmando = false
				_render(""))]))
		return
	var texto := "Vender todo o saque  (+%d ouro)" % (total + dos_equips)
	if not equips.is_empty():
		texto = ("Vender saque e %d equipamentos  (+%d ouro)" if mercador else "Vender %d equipamentos fracos  (+%d ouro)") % [equips.size(), total + dos_equips]
	var pedir := func():
		if equips.is_empty():
			_sell_all()
		else:
			_confirmando = true
			_render("")
	_col.add_child(UiKit.button(texto, pedir, 15, true))
	for k in keys:
		var id := str(k)
		var q := int(player.loot[k])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := ItemSlot.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.set_loot(id, q)
		ic.disabled = true
		h.add_child(ic)
		var l := UiKit.label("%s ×%d\n%d ouro cada" % [Loot.nome(id), q, Loot.preco(id)], 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b1 := UiKit.button("Vender 1", func(): _sell(id, 1), 13)
		b1.custom_minimum_size = Vector2(86, 36)
		h.add_child(b1)
		var b2 := UiKit.button("Todos", func(): _sell(id, int(player.loot.get(id, 0))), 13)
		b2.custom_minimum_size = Vector2(70, 36)
		h.add_child(b2)
		_col.add_child(h)
	_venda_avulsa()


func _sell(id: String, q: int) -> void:
	q = mini(q, int(player.loot.get(id, 0)))
	if q <= 0:
		return
	var g := q * Loot.preco(id)
	player.loot[id] = int(player.loot[id]) - q
	if int(player.loot[id]) <= 0:
		player.loot.erase(id)
	player.gold += g
	player.save()
	_render("Negócio fechado: %d %s por %d de ouro." % [q, Loot.nome(id), g])


func _sell_all() -> void:
	var g := 0
	if _loja() == "mercador":
		# a comida fica na mochila: só a padaria compra
		for k in player.loot.keys():
			if Comida.eh(str(k)):
				continue
			g += int(player.loot[k]) * Loot.preco(str(k))
			player.loot.erase(k)
	var quantos := 0
	if _confirmando:
		for id in _equips_do_lote():
			g += player.preco_de_venda(ItemDB.get_item(id))
			player.bag.erase(id)
			quantos += 1
	_confirmando = false
	player.gold += g
	player.save()
	_render("Levo tudo%s! Aqui estão %d de ouro." % ["" if quantos == 0 else " e mais %d equipamentos" % quantos, g])


func _buy(kind: String, q: int) -> void:
	var cost := q * preco_pocao()
	if player.gold < cost:
		_render("Isso custa %d de ouro, e você só tem %d." % [cost, player.gold])
		return
	player.gold -= cost
	if kind == "hp":
		player.hp_pot += q
	else:
		player.mp_pot += q
	player.save()
	_render("Aqui estão %d poção(ões) de %s. Boa caçada!" % [q, "vida" if kind == "hp" else "mana"])


func _buy_item(id: String, price: int) -> void:
	if player.gold < price:
		_render("Isso custa %d de ouro, e você só tem %d." % [price, player.gold])
		return
	if player.cheia():
		_render("Sua mochila está cheia. Venda alguma coisa antes.")
		return
	player.gold -= price
	player.give_item(Aneis.copia(Aneis.ordem(id)) if Aneis.eh(id) else ItemVariants.sortear(id))
	_render("Bom uso! Equipe no painel de equipamento (tecla I ou Menu → Equipamento).")


## Texto do botão de tarefa conforme o estado da tarefa do jogador.
func _rotulo_tarefa(pedir: String) -> String:
	var tk: Dictionary = player.task
	if tk.is_empty():
		return pedir
	return "Receber recompensa" if int(tk.count) >= int(tk.need) else "Ver missão"


func _cure() -> void:
	player.hp = player.max_hp
	player.mp = player.max_mp
	SpellFx.heal(player.get_parent(), player.global_position)
	_render("Suas feridas se fecham e sua mente clareia.")


## Missão de Chefe: separada das de caça, uma por vez, na ordem.
func _missao_mochila() -> void:
	var Mo = player.Mochilas
	if player.entregar_mochila():
		_render("Merecida! %s: agora você carrega %d espaços." % [Mo.nome(player.mochila), player.espacos()])
		return
	if player.mochila_missao.is_empty():
		var motivo: String = player.aceitar_mochila()
		if motivo != "":
			_render(motivo)
			return
	var o: int = player.mochila_missao.ordem
	var m: Dictionary = Mo.missao(o)
	_render("Para ganhar a %s (%d espaços), derrote %s em %s e volte aqui." % [Mo.nome(o), Mo.espacos(o), Mo.nome_chefe(o), str(m.onde)])


func _task() -> void:
	var tk: Dictionary = player.task
	if tk.is_empty() and not player.premios.is_empty():
		_render("Antes de um novo pedido, escolha a sua recompensa.")
		return
	if tk.is_empty():
		var q := Quests.proxima(player.quests_done, player.quests_ilhas, player.level)
		if q.is_empty():
			_render("Não tenho missões por enquanto.")
			return
		if player.level < int(q.min):
			_render("Ainda não tenho nada seguro para você. Volte com nível %d (você está no %d)." % [int(q.min), player.level])
			return
		player.task = Quests.tarefa_de(q)
		player.save()
		_render("%s\n%s" % [str(q.titulo), Quests.briefing(player.task)])
	elif Quests.completa(tk):
		var xp: int
		var g: int
		if tk.has("xp"):
			xp = int(tk.xp)
			g = int(tk.ouro)
		else:  # tarefa antiga, de antes das missões da guilda
			var mt: Dictionary = Monster.TYPES[tk.type]
			xp = int(round(float(mt.xp) * int(tk.need) * 1.5))
			g = int(tk.need) * int(mt.gold[1])
		# missões de monstros que no continente aparecem em níveis altos acompanham quem entrega
		var ref := mini(player.level, int(Monster.TYPES.get(str(tk.type), {}).get("nivel", 1)) * 3)
		xp = maxi(xp, int(Rules.mon_xp(ref) * int(tk.need) * 0.6))
		g = maxi(g, ref * int(tk.need))
		if str(tk.get("kind", "matar")) == "coletar":
			var id := str(tk.item)
			var resto := int(player.loot.get(id, 0)) - int(tk.need)
			if resto > 0:
				player.loot[id] = resto
			else:
				player.loot.erase(id)
		if Quests.mista(tk):
			var id2 := str(tk.item)
			var resto2 := int(player.loot.get(id2, 0)) - int(tk.need_item)
			if resto2 > 0:
				player.loot[id2] = resto2
			else:
				player.loot.erase(id2)
		player.task = {}
		player.quests_done += 2 if Quests.mista(tk) else 1
		if bool(tk.get("fila_ilhas", false)):
			player.quests_ilhas += 1
		player.gain_xp(xp, g, "Elyra")
		var premio := player.quests_done % ItemRewards.A_CADA == 0
		if premio:
			player.premios = ItemRewards.ofertas(player)
		player.save()
		_render("Muito bem! Tome %d de experiência e %d de ouro.%s" % [xp, g, " E escolha uma recompensa especial." if premio else ""])
	else:
		_render("Progresso: %s\n%s" % [Quests.hud(tk), Quests.briefing(tk)])


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if is_open() and k and k.pressed and k.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
