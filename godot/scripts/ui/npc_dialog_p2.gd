## Parte 2 de 3 de npc_dialog.gd: o que cada loja mostra na vitrine e as fichas de missão e de serviço.
extends "res://scripts/ui/npc_dialog_p1.gd"

const Vitrine := preload("res://scripts/ui/vitrine.gd")
const Retrato := preload("res://scripts/ui/retrato_vivo.gd")
const TINTA := UiKit.TEXTO
const TINTA2 := UiKit.DIM
const TINTA_BOA := UiKit.BOM

## a coluna da direita (abas e conteúdo) e a da esquerda (retrato e botões de conversa)
var _col: VBoxContainer
var _lado: VBoxContainer
var _memoria := {}  # o que está escolhido em cada aba
var _oferta := {}


func _texto(t: String, tam := 14, cor := GOLD) -> Label:
	var l := UiKit.label(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 120
	return l


func _vitrine(lista: Array, vazio := "Nada por aqui.") -> void:
	if not _memoria.has(_tab):
		_memoria[_tab] = {}
	var v := Vitrine.new()
	v.vazio = vazio
	_col.add_child(v)
	v.montar(lista, player, _memoria[_tab])


# ------------------------------------------------------------ comprar
func _pocoes() -> Array:
	var out := []
	for k in [["hp", "Poção de vida", "Devolve vida na hora.", player.hp_pot], ["mp", "Poção de mana", "Devolve mana na hora.", player.mp_pot]]:
		var tipo: String = k[0]
		var acoes := [["Comprar 5", func(): call("_buy", tipo, 5), true, _ouro() >= preco_pocao() * 5]]
		for q in [1, 20, 100]:
			acoes.append(["%d" % q, func(): call("_buy", tipo, q), false, _ouro() >= preco_pocao() * q])
		out.append({"id": tipo, "nome": k[1], "pot": tipo, "q": int(k[3]), "preco": preco_pocao(), "cada": true, "texto": "%s\nVocê tem %d." % [k[2], int(k[3])], "acoes": acoes})
	return out


func _a_venda_equip() -> Array:
	var itens: Array[EquipmentItem] = []
	for it in ItemDB.items.values():
		if player.vocacao == "" and it is EquipmentItem and not String(it.id).contains("#") and not String(it.id).begins_with("serie."):
			itens.append(it)
	# conjuntos por nível da classe: o que o jogador já alcança e o próximo
	var atual := clampi(player.level / 10, 1, LIMITE_LOJA)  # as lojas vendem até o nível 250
	var ordens := [atual]
	if atual < LIMITE_LOJA:
		ordens.append(atual + 1)
	if _loja() == "druida":
		ordens = range(1, Lojas.NIVEL_DRUIDA / 10 + 1)  # varinhas até o nível 50
	for ordem in ordens:
		for peca in (player.Series.PECAS if player.vocacao == "" else []):
			itens.append(ItemDB.get_item(player.Series.id_de(ordem, player.classe, peca)))
		itens.append(ItemDB.get_item(Aneis.id_de(ordem)))
		itens.append(ItemDB.get_item(Amuletos.id_de(ordem)))
	var loja := _loja()
	itens.assign(itens.filter(func(x): return not String(x.id).begins_with("classe.")))
	for nv: int in ItemDB.Classe.niveis(player.vocacao):
		if nv <= player.level + 25:
			for idc in ItemDB.Classe.kit(nv, player.vocacao):
				itens.append(ItemDB.get_item(idc))
	itens.assign(itens.filter(func(x): return Lojas.vende(loja, x)))
	itens.sort_custom(func(a, b):
		if a.slot != b.slot:
			return a.slot < b.slot
		if a.level_req != b.level_req:
			return a.level_req < b.level_req
		return String(a.display_name) < String(b.display_name))
	var out := []
	var guardados := {}
	for g in Posses.itens_bau():
		guardados[ItemVariants.base_id(str(g))] = true
	for it in itens:
		var id := String(it.id)
		var preco := item_price(id)
		var tem := player.owns_base(id) and not Aneis.eh(id)  # anel: pode ter vários
		out.append({"id": id, "nome": it.display_name, "item": it, "grupo": EquipSlot.slot_name(it.slot), "preco": preco, "feito": tem,
			"aviso": "Você já tem um no baú." if guardados.has(id) and not tem else "" if player.level >= it.level_req else "Você está no nível %d: dá para comprar e guardar." % player.level,
			"acoes": [["Você já tem" if tem else "Comprar", _buy_item.bind(id, preco), true, not tem and _ouro() >= preco]]})
	return out


## Ferramenta de ofício: fica com o personagem, não ocupa espaço.
func _ferramenta(id: String, nome: String, preco: int, texto: String, comprar: Callable, tem := false) -> Dictionary:
	tem = tem or player.ferramentas.has(id)
	return {"id": id, "nome": nome, "loot": "*" + id, "grupo": "Ferramentas", "preco": -1 if tem else preco, "rotulo": "sua", "feito": tem, "texto": texto,
		"acoes": [] if tem else [["Comprar", comprar, true, _ouro() >= preco]], "aviso": "Você já tem." if tem else ""}


func _ferramentas() -> Array:
	var out := [
		_ferramenta(Mineracao.FERRAMENTA, "Picareta", Mineracao.PRECO, "Para tirar minério das rochas. Toque numa rocha para minerar.", _comprar_picareta),
		_ferramenta(Ferraria.FERRAMENTA, "Martelo", Ferraria.PRECO, "Para fundir lingotes na forja e fazer armaduras na bigorna, aqui na ferraria.", _comprar_martelo),
		_ferramenta(Joalheria.FERRAMENTA, "Kit de joalheiro", Joalheria.PRECO_KIT, "Para fazer anéis, amuletos e a pedra da varinha na bancada de joalheiro.", _comprar_kit),
		_ferramenta(Livros.PILAO, "Pilão", Livros.PRECO_PILAO, "Para moer e prensar o papiro até virar papel.", func(): _comprar_ferramenta(Livros.PILAO, Livros.PRECO_PILAO, "O pilão", "Bom pilão. Ele serve para moer e prensar o papiro.")),
		_ferramenta(Livros.PENA, "Pena e tinta", Livros.PRECO_PENA, "Para escrever as páginas dos livros de magia.", func(): _comprar_ferramenta(Livros.PENA, Livros.PRECO_PENA, "A pena e a tinta", "Boa pena. Escreva as páginas nos seus livros, na biblioteca.")),
		_ferramenta(Aranhas.TESOURA, "Tesoura de corte", Aranhas.PRECO_TESOURA, "Para cortar o tecido na mesa da tecelagem.", _comprar_tesoura)]
	if player.ferramentas.has(Mineracao.FERRAMENTA):
		out.append(_melhoria(Mineracao.FERRAMENTA))
	HouseStore.carregar()
	if not HouseStore.donas.is_empty():
		out.append(_ferramenta("bancada", "Bancada de joalheiro", Joalheria.PRECO_BANCADA, "Vai para a sua casa: você faz joias sem vir até a ferraria.", _comprar_bancada, HouseStore.bancada))
	return out


func _material(id: String, grupo: String) -> Dictionary:
	var preco: int = Loot.preco(id) * Lojas.MARGEM
	return {"id": id, "nome": Loot.nome(id), "loot": id, "grupo": grupo, "preco": preco, "cada": true, "texto": "Você tem %s." % Posses.texto(player, id),
		"acoes": [["Comprar 10", func(): _comprar_material(id, 10), true, _ouro() >= preco * 10], ["1", func(): _comprar_material(id, 1), false, _ouro() >= preco], ["50", func(): _comprar_material(id, 50), false, _ouro() >= preco * 50]]}


## Iara: vara de pesca e o forno da peixaria, que assa o que o jogador pescar.
func _peixaria() -> Array:
	var out := [_ferramenta("vara", "Vara de pesca", Coleta.PRECO_VARA, "Para pescar nos cardumes: vultos e anéis na beira dos lagos, dos rios e do porto.", func(): _comprar_ferramenta("vara", Coleta.PRECO_VARA, "A vara", "Boa vara! Procure os vultos na água, do lado do píer."))]
	if player.ferramentas.has("vara"):
		out.append(_melhoria("vara"))
	for p in load("res://scripts/world/cardume.gd").especies():
		var id := "peixe_" + str(p.id)
		var q := Posses.quantos(player, id)
		if q <= 0:
			continue
		var pode: bool = player.nivel_de("culinaria") >= int(p.nivel)
		var assar := func(n: int): call("_render", Coleta.assar(player, p, n))
		out.append({"id": id, "nome": Loot.nome("assado_" + str(p.id)), "loot": "assado_" + str(p.id), "grupo": "Assar no forno", "q": q, "preco": -1, "rotulo": "%d cru" % q, "apagado": not pode, "aviso": "" if pode else "Falta: culinária nível %d" % int(p.nivel),
			"texto": "Você tem %s.\nChance de queimar: %d%%. Cai com o nível de culinária.\nAssado, enche a barriga por %d minutos." % [Posses.texto(player, id), int(round(Coleta.queima(player, p) * 100.0)), int(p.comer) / 60],
			"acoes": [["Assar tudo", assar.bind(q), true, pode], ["1", assar.bind(1), false, pode]]})
	return out


## Aprimorar a ferramenta (game/coleta.gd): cada grau encurta a tentativa.
func _melhoria(f: String) -> Dictionary:
	var g := Coleta.grau(player, f)
	var p := Coleta.proximo(player, f)
	var nome := str(Coleta.NOME[f]) + (" +%d" % g if g > 0 else "")
	var agora := "Hoje cada tentativa leva %.1f s." % Coleta.segundos(player, f)
	if p.is_empty():
		return {"id": f + "+", "nome": nome, "loot": "*" + f, "grupo": "Aprimorar", "preco": -1, "rotulo": "a melhor", "feito": true, "texto": agora, "acoes": []}
	var falta := Coleta.falta(player, f)
	return {"id": f + "+", "nome": "%s +%d" % [Coleta.NOME[f], p.grau], "loot": "*" + f, "grupo": "Aprimorar", "preco": p.ouro, "precisa": [[p.mat, p.q]], "aviso": falta,
		"texto": agora + " Com +%d: %.1f s." % [p.grau, Coleta.TENTATIVA * (1.0 - Coleta.POR_GRAU * p.grau)], "acoes": [["Aprimorar", func(): call("_render", Coleta.melhorar(player, f)), true, falta == ""]]}


## Tobias: machado e a madeira que o jogador já sabe cortar.
func _lenhador() -> Array:
	var out := [_ferramenta("machado", "Machado", 100, "Para cortar as árvores raras do mapa. Traga as toras para a serraria.", _comprar_machado)]
	if player.ferramentas.has("machado"):
		out.append(_melhoria("machado"))
	var Rc = load("res://scripts/world/rocha.gd")
	for id: String in Rc.madeiras():
		if player.nivel_de("corte") >= int(Rc.madeiras()[id].nivel) and Loot.DATA.has("tora_" + id):
			out.append(_material("tora_" + id, "Madeira"))
	return out


## Zaira: sementes e papel dos papiros que o jogador já sabe cultivar.
func _papelaria() -> Array:
	var out := []
	for faixa: int in Aranhas.FAIXAS:
		if Livros.cultivo(player) < faixa:
			continue
		var preco := 2 + faixa / 4
		out.append({"id": "semente_%d" % faixa, "nome": "Semente de %s" % Livros.nome(faixa), "loot": "semente_%d" % faixa, "grupo": "Sementes", "preco": preco, "cada": true,
			"texto": "Plante na plantação, nas fazendas, fora do portão sul da cidade.\nVocê tem %s." % Posses.texto(player, "semente_%d" % faixa),
			"acoes": [["Comprar 5", func(): _comprar_semente(faixa, 5), true, _ouro() >= preco * 5], ["1", func(): _comprar_semente(faixa, 1), false, _ouro() >= preco], ["20", func(): _comprar_semente(faixa, 20), false, _ouro() >= preco * 20]]})
	for id: String in ["adubo", "adubo_forte", "cura_planta"]:
		var m := _material(id, "Cuidados da plantação")
		m.texto = str({"adubo": "Um por canteiro. A planta adoece menos e rende mais.", "adubo_forte": "Com cinza do vulcão. Quase não adoece, e rende ainda mais.", "cura_planta": "Um frasco trata até %d plantas doentes." % Livros.CURA_VALE}[id]) + "\n" + m.texto
		out.append(m)
	for faixa: int in Aranhas.FAIXAS:
		if Livros.cultivo(player) >= faixa and Loot.DATA.has("folha_%d" % faixa):
			out.append(_material("folha_%d" % faixa, "Papel"))
	return out


func _padaria() -> Array:
	var out := []
	for par in Comida.PADARIA:
		var id := str(par[0])
		var preco := int(par[1])
		out.append({"id": id, "nome": Loot.nome(id), "loot": id, "q": Posses.quantos(player, id), "preco": preco, "texto": "%d minutos de barriga cheia: vida e mana voltam em dobro.\n\nAgora você está %s." % [Comida.segundos(id) / 60,
			"alimentado, restam %d min" % int(ceil(player.saciedade / 60.0)) if player.alimentado() else "com fome"],
			"acoes": [["Comer agora", func(): _comer_aqui(id, preco), true, _ouro() >= preco], ["Levar", func(): _comprar_comida(id, preco), false, _ouro() >= preco]]})
	return out


func _premios() -> Array:
	var out := []
	for x in player.premios:
		var id := str(x)
		var it := ItemDB.get_item(id)
		if it != null:
			var r := ItemRewards.raridade(id)
			out.append({"id": id, "nome": it.display_name, "item": it, "rotulo": str(ItemRewards.RARIDADES[r][0]) if r > 0 else "Conjunto", "texto": "Você só pode ficar com uma.",
				"acoes": [["Ficar com este", func():
					if player.escolher_premio(id):
						call("_render", "É seu. Equipe no painel de equipamento."), true]]})
	return out


# ------------------------------------------------------------ vender
func _aceita_saque(id: String) -> bool:
	match _loja():
		"mercador": return not Comida.eh(id)
		"padaria": return Comida.eh(id)
	return Lojas.aceita_material(_loja(), id)


func _venda_material(id: String, q: int, bau: bool) -> Dictionary:
	var vender := func(n: int):
		if bau:
			_sell_bau(id, n)
		else:
			_sell(id, n)
	return {"id": ("bau:" if bau else "") + id, "nome": Loot.nome(id), "loot": id, "q": q, "preco": Loot.preco(id), "cada": true, "venda": true,
		"grupo": "No baú" if bau else ("Ofícios" if Loot.eh_confeccao(id) else "Saque"), "texto": "%s %d%s. O lote todo vale %s de ouro." % ["No baú da sua casa:" if bau else "Na mochila:", q, "" if bau or Posses.no_bau(id) == 0 else " (mais %d no baú)" % Posses.no_bau(id), Vitrine.milhar(q * Loot.preco(id))],
		"aviso": "Material de ofício: não entra na venda em lote." if Loot.eh_confeccao(id) and not bau else "",
		"acoes": [["Tudo do baú" if bau else "Vender tudo", func(): vender.call(q), true], ["1", func(): vender.call(1)], ["10", func(): vender.call(10), false, q >= 10]]}


func _venda_equip(id: String, bau: bool) -> Dictionary:
	var it := ItemDB.get_item(id)
	var chave := ("bau:" if bau else "") + id
	var conf := _confirmar_item == chave
	return {"id": chave, "nome": it.display_name, "item": it, "preco": player.preco_de_venda(it), "venda": true, "grupo": "No baú" if bau else "Equipamentos",
		"aviso": "Toque de novo para confirmar: a venda não tem volta." if conf else ("Você não usa: é de outro elemento." if player.de_outro_elemento(it) else ""),
		"acoes": [["Confirmar a venda" if conf else "Vender", (_sell_item_bau if bau else _sell_item).bind(id), conf]]}


func _a_vender() -> Array:
	player.compactar_bolsa()
	var out := []
	var ids: Array = player.loot.keys().filter(func(k): return _aceita_saque(str(k)))
	ids.sort_custom(func(a, b): return Loot.preco(str(a)) * int(player.loot[a]) > Loot.preco(str(b)) * int(player.loot[b]))
	for k in ids:
		out.append(_venda_material(str(k), int(player.loot[k]), false))
	var vestidos := player.equipment.to_ids().values()
	for id in player.bag:
		var it := ItemDB.get_item(str(id))
		if it != null and not vestidos.has(str(id)) and Lojas.compra(_loja(), it):
			out.append(_venda_equip(str(id), false))
	if Posses.tem_bau():
		for k in HouseStore.saque:
			if Loot.DATA.has(str(k)) and _aceita_saque(str(k)):
				out.append(_venda_material(str(k), int(HouseStore.saque[k]), true))
		for i in HouseStore.itens:
			var it2 := ItemDB.get_item(str(i))
			if it2 != null and Lojas.compra(_loja(), it2):
				out.append(_venda_equip(str(i), true))
	return out


func _quantos(n: int) -> String:
	return "1 equipamento" if n == 1 else "%d equipamentos" % n


## Faixa da venda em lote: soma do saque e dos equipamentos fracos, com a lista antes de confirmar.
func _venda_em_lote() -> void:
	var saque := []
	if _loja() == "mercador":
		saque = player.loot.keys().filter(func(k): return not Comida.eh(str(k)) and not Loot.eh_confeccao(str(k)))
	var equips := _equips_do_lote()
	if saque.is_empty() and equips.is_empty():
		_confirmando = false
		return
	var total := 0
	for k in saque:
		total += int(player.loot[k]) * Loot.preco(str(k))
	for id in equips:
		total += player.preco_de_venda(ItemDB.get_item(id))
	if _confirmando and not equips.is_empty():
		# venda de equipamento não tem volta: mostra a lista antes
		var folha := _folha()
		folha.add_child(_texto("Junto com o saque, você vende %s:" % _quantos(equips.size()), 15, TINTA))
		var rol := ScrollContainer.new()
		rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rol.add_child(v)
		folha.add_child(rol)
		for id in equips:
			var it := ItemDB.get_item(id)
			v.add_child(_texto("%s  (nível %d, %s)  +%s" % [it.display_name, it.level_req, "outro elemento" if player.de_outro_elemento(it) else "mais fraco que o seu", Vitrine.milhar(player.preco_de_venda(it))], 13, TINTA2))
		folha.add_child(_linha([UiKit.botao("Vender por %s de ouro" % Vitrine.milhar(total), Callable(self, "_sell_all"), 14, true), UiKit.botao("Não, voltar", func():
			_confirmando = false
			call("_render", ""), 14)]))
		return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(_texto("Venda rápida: %s." % " e ".join(PackedStringArray((["todo o saque"] if not saque.is_empty() else []) + ([_quantos(equips.size()) + " que você não usa"] if not equips.is_empty() else []))), 13, DIM))
	var b := UiKit.botao("Vender por %s" % Vitrine.milhar(total), func():
		if equips.is_empty():
			call("_sell_all")
		else:
			_confirmando = true
			call("_render", ""), 14, true)
	b.custom_minimum_size.x = 190
	h.add_child(b)
	_col.add_child(h)


# ------------------------------------------------------------ fichas
func _linha(btns: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for b: Control in btns:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	return h


## Folha de pergaminho que ocupa o espaço livre; devolve a coluna de dentro.
func _folha(cresce := true) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.pergaminho())
	if cresce:
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	return v


## Um objetivo da missão: ícone, texto e a barra do quanto já foi.
func _objetivo(onde: Control, icone: Control, texto: String, tem: int, precisa: int) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	if icone != null:
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(icone)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var feito := tem >= precisa
	v.add_child(_texto("%s   %d / %d%s" % [texto, mini(tem, precisa), precisa, "   feito" if feito else ""], 14, TINTA_BOA if feito else TINTA))
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = maxi(1, precisa)
	b.value = tem
	b.custom_minimum_size = Vector2(0, 9)
	b.add_theme_stylebox_override("background", UiKit.inner(UiKit.POCO, UiKit.FIO, 4, 0))
	b.add_theme_stylebox_override("fill", UiKit.inner(UiKit.BOM.darkened(0.3) if feito else UiKit.ARCANO, UiKit.FIO, 4, 0))
	v.add_child(b)
	h.add_child(v)
	onde.add_child(h)


func _bicho(tipo: String, lado: Vector2) -> Control:
	var info: Dictionary = Monster.TYPES.get(tipo, {})
	var cor := Color.WHITE
	var tn = info.get("colors", {}).get("tinta")
	if tn is Array:
		cor = Color(tn[0], tn[1], tn[2])
	elif tn is Color:
		cor = tn
	var r: Control = Retrato.new().preparar(str(info.get("sprite", "")), false, cor)
	r.custom_minimum_size = lado
	r.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return r


func _paga(onde: Control, xp: int, ouro: int) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.add_child(UiKit.label("Recompensa", 14, TINTA2))
	h.add_child(UiKit.label("  %s de experiência" % Vitrine.milhar(xp), 15, TINTA))
	var m := Vitrine.espaco({"arte": load("res://assets/itens/mat/moeda_f.png")}, 26)
	h.add_child(m)
	h.add_child(UiKit.label("%s de ouro" % Vitrine.milhar(ouro), 15, TINTA))
	onde.add_child(h)


## Serviço, aula ou pedido especial: ícone, explicação e um botão.
func _servico(arte: String, titulo: String, texto: String, rotulo: String, cb: Callable, feito := false) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.quadro(14.0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	if arte != "":
		var ic := Vitrine.espaco({"loot": "*" + arte}, 56)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.title(titulo, 16))
	v.add_child(_texto(texto, 13, UiKit.TEXTO))
	h.add_child(v)
	if rotulo != "":
		var b := UiKit.botao(rotulo, cb, 14, not feito)
		b.disabled = feito
		b.custom_minimum_size = Vector2(150, 40)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	_col.add_child(p)


## Aula grátis de um ofício: guarda a marca em player.ferramentas.
func _aula(flag: String, arte: String, titulo: String, texto: String, resposta: String) -> void:
	if player.ferramentas.has(flag):
		_servico(arte, titulo, texto, "Aprendida", Callable(), true)
	elif not load("res://scripts/game/tutorial.gd").aula_liberada(player):
		_servico(arte, titulo, "As aulas vêm depois das ferramentas: veja a missão no canto da tela.", "Ainda não", Callable(), true)
	else:
		_servico(arte, titulo, texto, "Aprender (grátis)", func():
			player.ferramentas.append(flag)
			player.save()
			call("_render", resposta))


## Corvin ensina a Rede de Captura.
func _licao_do_laco() -> void:
	var t := "Atordoe, congele ou prenda a aranha e aperte %s: ela vai com você para o criadouro." % Player.Teclas.da("rede")
	if player.ferramentas.has(Aranhas.LACO):
		_servico("laco", "Rede de Captura", t, "Aprendido", Callable(), true)
	elif player.level < Aranhas.NIVEL_LACO:
		_servico("laco", "Rede de Captura", t, "No nível %d" % Aranhas.NIVEL_LACO, Callable(), true)
	else:
		_servico("laco", "Rede de Captura", t, "Aprender (grátis)", _aprender_laco)


## Aulas e pedidos de cada dono de loja.
func _oficio() -> void:
	match _loja():
		"ferreiro":
			var Tut = load("res://scripts/game/tutorial.gd")
			if Tut.passo(player) == 1:
				_servico("kit_joalheiro", "Pedido do templo", "O templo pediu que eu lhe entregue o necessário para todos os ofícios, sem custo.", "Receber tudo", func():
					Tut.dar_ferramentas(player)
					call("_render", "Picareta, martelo, kit de joalheiro, machado, pilão, pena e tinta, tesoura e a rede. Agora as aulas: Zaira (papel e livros), Corvin (escrita) e Aveline (junção). Depois faça o conjunto nível 1 a 10."))
			_vitrine(_ferramentas())
		"joalheiro":
			_vitrine(_ferramentas().filter(func(f): return ["kit_joalheiro", "bancada", Joalheria.FERRAMENTA].has(str(f.id))))
		"biblioteca":
			_licao_do_laco()
			_aula("aula_escrita", "pena_tinta", "Escrever e encantar livros", "Escreva as páginas com folhas de papel (a Zaira faz). Cada página dá força a um tipo de magia.", "Escreva as páginas com folhas de papel (Zaira faz). Cada página dá força a um tipo de magia. A escrivaninha fica aqui, na biblioteca.")
		"druida":
			_aula("aula_uniao", "varinha", "Juntar e encantar varinhas", "O corpo vem da serraria do Tobias ou da bigorna do Borin; a pedra, da joalheria. A junção se faz na minha casa.", "Traga o corpo da varinha (serraria do Tobias ou bigorna do Borin) e a pedra. A junção e o encantamento se fazem na minha casa.")
		"papelaria":
			_aula("aula_papel", "pilao", "Fazer papel e livros", "O papiro vira fibra no pilão, a fibra vira folha na prensa e as folhas viram livro.", "Muito bem. O pilão e a prensa ficam aqui na minha casa; a plantação, nas fazendas, fora do portão sul da cidade.")
