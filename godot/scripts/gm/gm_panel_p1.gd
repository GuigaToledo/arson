## Parte 1 de 3 de gm_panel.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends CanvasLayer

## Painel do Game Master (F2). Etapa 1: cabeçalho, aba Jogadores (dados reais dos jogadores online que
## este jogo conhece) e aba Sistema (desativar). As outras abas chegam nas próximas etapas, sem botões vazios.

var gm: GameMaster
var _paginas: Array = []


var _botoes: Array = []
var _caixa: PanelContainer
var _lista: VBoxContainer
var _busca: LineEdit
var _t := 0.0
const ROXO := Color(0.62, 0.4, 1.0)
const OURO := UiKit.TITULO

const Registro := preload("res://scripts/game/registro.gd")


func _mostrar(i: int) -> void:
	for k in _paginas.size():
		(_paginas[k] as Control).visible = k == i
		if k < _botoes.size():
			(_botoes[k] as Button).set_pressed_no_signal(k == i)


func abas_total() -> int:
	return _paginas.size()


func _txt(t: String, fs: int, c: Color, centro := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", maxi(8, int(round(fs * 0.75))))  # letra 25% menor
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if t.length() > 70 else TextServer.AUTOWRAP_OFF  # texto curto nunca quebra
	if not centro and t.length() > 70:
		l.custom_minimum_size = Vector2(540, 0)  # textos longos: sem isto ficavam numa coluna estreita
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _atualizar() -> void:
	if _lista == null or gm == null or not is_instance_valid(gm):
		return
	for c in _lista.get_children():
		c.queue_free()
	var filtro := _busca.text.strip_edges().to_lower() if _busca != null else ""
	var linhas: Array = []
	var p: Player = gm.p
	linhas.append("[você] GM · Nv %d · vida 100%% · mana 100%% · posição (%d, %d)" % [GameMaster.NIVEL, int(Iso.to_grid(p.global_position).x), int(Iso.to_grid(p.global_position).y)])
	for r in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(r):
			continue
		var gp := Iso.to_grid(r.global_position)
		linhas.append("%s · Nv %d · vida %d%% · mana %d%% · posição (%d, %d) · id %s%s" % [str(r.display_name).get_slice(" · caído", 0), int(r.level),
			int(r.hp_pct), int(r.mp_pct), int(gp.x), int(gp.y), str(r.uid), " · caído" if int(r.caido) > 0 else ""])
	for l in linhas:
		if filtro != "" and not str(l).to_lower().contains(filtro):
			continue
		_lista.add_child(_txt(str(l), 12, Color(0.92, 0.9, 1.0)))
	if _lista.get_child_count() == 0:
		_lista.add_child(_txt("Nenhum jogador encontrado.", 12, Color(0.7, 0.65, 0.8)))


func _menu_do_jogo() -> GameMenu:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n is GameMenu:
			return n
	return null


func _aba_jogadores() -> Control:
	var v := VBoxContainer.new()
	_busca = LineEdit.new()
	_busca.placeholder_text = "Pesquisar personagem..."
	_busca.text_changed.connect(func(_t): _atualizar())
	v.add_child(_busca)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(0, 200)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_lista)
	v.add_child(sc)
	var h := HBoxContainer.new()
	var quem := OptionButton.new()
	quem.custom_minimum_size = Vector2(220, 0)
	var outros: Array = []
	var listar := func() -> void:
		quem.clear()
		outros.clear()
		for r in get_tree().get_nodes_in_group("remote_players"):
			if is_instance_valid(r):
				outros.append(r)
				quem.add_item(str(r.display_name).get_slice(" · caído", 0))
		if outros.is_empty():
			quem.add_item("(ninguém online)")
	listar.call()
	quem.pressed.connect(func(): listar.call())
	h.add_child(quem)
	var ir := Button.new()
	ir.text = "Ir até o jogador"
	ir.pressed.connect(func():
		var i := quem.selected
		if i >= 0 and i < outros.size() and is_instance_valid(outros[i]):
			gm.teleportar(Iso.to_grid(outros[i].global_position) + Vector2(1, 1)))
	h.add_child(ir)
	v.add_child(h)
	var h2 := HBoxContainer.new()
	var copiar := Button.new()
	copiar.text = "Copiar código do progresso"
	copiar.pressed.connect(func():
		var m := _menu_do_jogo()
		if m != null:
			DisplayServer.clipboard_set(m._export_code()))
	h2.add_child(copiar)
	var colar := Button.new()
	colar.text = "Importar código copiado"
	colar.tooltip_text = "Troca o progresso deste personagem pelo do código que está na área de transferência."
	colar.pressed.connect(func():
		var m := _menu_do_jogo()
		if m != null:
			m.import_code(DisplayServer.clipboard_get()))
	h2.add_child(colar)
	v.add_child(h2)
	v.add_child(_txt("Mudar nível, curar, reviver e trazer um jogador até você: aba Moderação (pede o token de administrador).", 11, Color(0.7, 0.62, 0.8)))
	return v


## Aba Itens: cria qualquer item do catálogo (ItemDB) e materiais (Loot) na mochila do GM, no catálogo real.
func _aba_itens() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var topo := HBoxContainer.new()
	var busca := LineEdit.new()
	busca.placeholder_text = "Pesquisar item ou material..."
	busca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(busca)
	var raro := OptionButton.new()
	for r in ["Normal", "Comum", "Raro", "Épico"]:
		raro.add_item(r)
	topo.add_child(raro)
	var qtd := SpinBox.new()
	qtd.min_value = 1
	qtd.max_value = 9999
	qtd.value = 10
	qtd.tooltip_text = "Quantidade (materiais)"
	topo.add_child(qtd)
	var equipar := CheckBox.new()
	equipar.text = "Equipar"
	topo.add_child(equipar)
	v.add_child(topo)
	var ho := HBoxContainer.new()
	var so_chefe := CheckBox.new()
	so_chefe.text = "Só itens únicos de chefe"
	ho.add_child(so_chefe)
	var no_chao := CheckBox.new()
	no_chao.text = "Largar no chão (em vez de ir para a mochila)"
	ho.add_child(no_chao)
	v.add_child(ho)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 150)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lista)
	v.add_child(sc)
	v.add_child(msg)
	var ouro := HBoxContainer.new()
	var sg := SpinBox.new()
	sg.min_value = 1
	sg.max_value = 100000000
	sg.value = 10000
	ouro.add_child(_txt("Ouro: ", 13, OURO))
	ouro.add_child(sg)
	var bg := Button.new()
	bg.text = "Dar ouro a mim"
	bg.pressed.connect(func():
		gm.p.gold += int(sg.value)
		msg.text = "+%d ouro" % int(sg.value))
	ouro.add_child(bg)
	var bl := Button.new()
	bl.text = "Esvaziar a mochila"
	bl.pressed.connect(func():
		gm.p.bag.clear()
		gm.p.loot.clear()
		msg.text = "Mochila esvaziada")
	ouro.add_child(bl)
	v.add_child(ouro)
	# remover um item específico da mochila
	var hm := HBoxContainer.new()
	hm.add_child(_txt("Da mochila: ", 13, OURO))
	var minha := OptionButton.new()
	minha.custom_minimum_size = Vector2(300, 0)
	minha.clip_text = true
	var chaves: Array = []  # [id, é material]
	var listar_minha := func() -> void:
		minha.clear()
		chaves.clear()
		for id in gm.p.bag:
			var it := ItemDB.get_item(String(id))
			minha.add_item(it.display_name if it != null else String(id))
			chaves.append([String(id), false])
		for mid in gm.p.loot:
			minha.add_item("[material] %s x%d" % [Loot.nome(String(mid)), int(gm.p.loot[mid])])
			chaves.append([String(mid), true])
	listar_minha.call()
	minha.pressed.connect(func(): listar_minha.call())
	hm.add_child(minha)
	var rm := Button.new()
	rm.text = "Remover"
	rm.pressed.connect(func():
		var i := minha.selected
		if i >= 0 and i < chaves.size() and gm.remover_item(chaves[i][0], chaves[i][1]):
			msg.text = "Removido: %s" % minha.get_item_text(i)
			listar_minha.call())
	hm.add_child(rm)
	v.add_child(hm)
	var atualizar := func() -> void:
		for c in lista.get_children():
			c.queue_free()
		var f := busca.text.strip_edges().to_lower()
		var achados: Array = []
		for id in ItemDB.items:
			var s := String(id)
			if s.contains("#") or (so_chefe.button_pressed and not s.begins_with("chefe_")):
				continue
			var it: EquipmentItem = ItemDB.items[id]
			if f == "" or it.display_name.to_lower().contains(f) or s.to_lower().contains(f):
				achados.append(it)
		achados.sort_custom(func(a, b): return a.level_req < b.level_req)
		var n := 0
		for it in achados:
			if n >= 40:
				break
			n += 1
			var b := Button.new()
			b.text = "%s  (nv %d)" % [it.display_name, it.level_req]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var iid := String(it.id)
			b.pressed.connect(func():
				var id2 := iid if raro.selected == 0 else "%s#r.%d.%d" % [iid, raro.selected, randi() % 900 + 100]
				if no_chao.button_pressed:
					msg.text = "No chão: %s" % ItemDB.get_item(id2).display_name if gm.largar_item(id2) else "Não foi possível largar"
				elif gm.criar_item(id2, equipar.button_pressed):
					msg.text = "Criado: %s" % ItemDB.get_item(id2).display_name
				else:
					msg.text = "Não foi possível criar (já existe na mochila?)")
			lista.add_child(b)
		n = 0
		for mid in Loot.DATA:
			if n >= 15:
				break
			if f != "" and not Loot.nome(String(mid)).to_lower().contains(f) and not String(mid).contains(f):
				continue
			n += 1
			var bm := Button.new()
			bm.text = "[material] %s" % Loot.nome(String(mid))
			bm.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var m2 := String(mid)
			bm.pressed.connect(func():
				if no_chao.button_pressed:
					gm.largar_item(m2, int(qtd.value), true)
					msg.text = "No chão: %d %s" % [int(qtd.value), Loot.nome(m2)]
					return
				gm.p.add_loot(m2, int(qtd.value))
				msg.text = "+%d %s" % [int(qtd.value), Loot.nome(m2)])
			lista.add_child(bm)
	busca.text_changed.connect(func(_t): atualizar.call())
	so_chefe.toggled.connect(func(_b): atualizar.call())
	atualizar.call()
	return v


func _aba_criaturas() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var busca := LineEdit.new()
	busca.placeholder_text = "Pesquisar criatura..."
	v.add_child(busca)
	var sel := _txt("Selecionada: (nenhuma)", 13, OURO)
	v.add_child(sel)
	var escolhida := [""]
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 90)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lista)
	v.add_child(sc)
	var gr := GridContainer.new()
	gr.columns = 4
	var campos := {}
	for par in [["Quantidade", 1.0, 1.0, 50.0], ["Nível (0 = padrão)", 0.0, 0.0, 250.0], ["Vida (0 = padrão)", 0.0, 0.0, 99999999.0], ["Dano x", 1.0, 0.0, 1000.0], ["Velocidade x", 1.0, 0.1, 5.0], ["Distância (tiles)", 4.0, 1.5, 30.0]]:
		gr.add_child(_txt(str(par[0]), 11, Color(0.85, 0.82, 0.95)))
		var sb := SpinBox.new()
		sb.min_value = float(par[2])
		sb.max_value = float(par[3])
		sb.value = float(par[1])
		sb.step = 0.1 if float(par[3]) <= 1000.0 and float(par[2]) < 1.0 else 1.0
		gr.add_child(sb)
		campos[str(par[0])] = sb
	v.add_child(gr)
	var comp := OptionButton.new()
	for c in ["Agressiva", "Neutra (só reage se atacada)", "Passiva (nunca ataca)"]:
		comp.add_item(c)
	v.add_child(comp)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var h := HBoxContainer.new()
	var bi := Button.new()
	bi.text = "Invocar"
	bi.pressed.connect(func():
		if escolhida[0] == "":
			msg.text = "Escolha uma criatura na lista."
			return
		var modo: String = ["agressiva", "neutra", "passiva"][comp.selected]
		if gm.no_servidor({"op": "criar", "tipo": escolhida[0], "n": int(campos["Quantidade"].value), "nivel": int(campos["Nível (0 = padrão)"].value), "vida": float(campos["Vida (0 = padrão)"].value),
				"dano": float(campos["Dano x"].value), "comp": modo, "dist": float(campos["Distância (tiles)"].value)}):
			msg.text = "Pedido ao servidor: aparece para todos."
			return
		var feitas: Array = gm.invocar(escolhida[0], int(campos["Quantidade"].value), int(campos["Nível (0 = padrão)"].value), float(campos["Vida (0 = padrão)"].value),
			float(campos["Dano x"].value), float(campos["Velocidade x"].value), modo, float(campos["Distância (tiles)"].value))
		msg.text = "%d invocada(s): %s" % [feitas.size(), Monster.TYPES[escolhida[0]].name])
	h.add_child(bi)
	var br := Button.new()
	br.text = "Remover a mais próxima"
	br.pressed.connect(func(): msg.text = "%d removida(s)" % gm.remover_criaturas(false))
	h.add_child(br)
	var bt := Button.new()
	bt.text = "Remover todas do GM"
	bt.pressed.connect(func(): msg.text = "Pedido ao servidor." if gm.no_servidor({"op": "limpar"}) else "%d removida(s)" % gm.remover_criaturas(true))
	h.add_child(bt)
	v.add_child(h)
	var ha := HBoxContainer.new()
	var ba := Button.new()
	ba.text = "Invocar como aliada"
	ba.pressed.connect(func():
		if escolhida[0] == "":
			msg.text = "Escolha uma criatura na lista."
			return
		var n: int = gm.invocar_aliada(escolhida[0], int(campos["Quantidade"].value))
		msg.text = "%d aliada(s) ao seu lado" % n if n > 0 else "Não veio (limite de %d, ou criatura sem desenho)" % GameMaster.MAX_ALIADAS)
	ha.add_child(ba)
	var bl := Button.new()
	bl.text = "Levantar os mortos"
	bl.tooltip_text = "Magia do Necromancer em teste: levanta os mortos por perto (ou a criatura escolhida) como sombras"
	bl.pressed.connect(func():
		var n: int = gm.levantar_mortos(escolhida[0], int(campos["Quantidade"].value))
		msg.text = "%d morto(s) subindo da cova" % n if n > 0 else "Nenhum morto por perto: mate um monstro ou escolha uma criatura na lista (limite de %d)." % GameMaster.MAX_ALIADAS)
	ha.add_child(bl)
	var nc := SpinBox.new()
	nc.min_value = 1
	nc.max_value = 12
	nc.prefix = "Magia nv."
	nc.tooltip_text = "Nível da magia: as almas voltam com 50% da força do monstro no 1 e 100% no 12"
	var bc := Button.new()
	bc.text = "Ceifador"
	bc.tooltip_text = "Invocação do Necromancer em teste: a cada 10 almas que ele ceifa, a lanterna solta 10 aliados"
	bc.pressed.connect(func():
		gm.invocar_ceifador(int(nc.value))
		msg.text = "Ceifador ao seu lado (magia nível %d). As almas de quem ele matar enchem a lanterna." % int(nc.value))
	ha.add_child(bc)
	var bre := Button.new()
	bre.text = "Rei do Abismo"
	bre.tooltip_text = "Invocação do Necromancer em teste: corte de fogo, rugido, magia negra, sangue que cura e a posse de um chefe derrotado"
	bre.pressed.connect(func():
		gm.invocar_rei(int(nc.value))
		msg.text = "Rei do Abismo chegando (magia nível %d). Derrote um chefe perto dele para ele possuir o corpo." % int(nc.value))
	ha.add_child(bre)
	ha.add_child(nc)
	var bd := Button.new()
	bd.text = "Dispensar aliadas"
	bd.pressed.connect(func(): msg.text = "%d dispensada(s)" % gm.remover_aliadas())
	ha.add_child(bd)
	v.add_child(ha)
	v.add_child(msg)
	v.add_child(_txt("Criaturas e aliadas do GM existem só neste jogo (os monstros do mundo pertencem a quem hospeda).", 11, UiKit.TEXTO))
	var atualizar := func() -> void:
		for c in lista.get_children():
			c.queue_free()
		var f := busca.text.strip_edges().to_lower()
		var n := 0
		var ids: Array = Monster.TYPES.keys()
		ids.sort_custom(func(a, b): return int(Monster.TYPES[a].get("nivel", 1)) < int(Monster.TYPES[b].get("nivel", 1)))
		for id in ids:
			var t: Dictionary = Monster.TYPES[id]
			if t.get("dummy", false) and f == "":
				continue
			if f != "" and not str(t.name).to_lower().contains(f) and not str(id).contains(f):
				continue
			if n >= 60:
				break
			n += 1
			var b := Button.new()
			b.text = "%s%s  (nv %d)" % [str(t.name), " [CHEFE]" if t.get("chefe", false) else "", int(t.get("nivel", 1))]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var tid := str(id)
			b.pressed.connect(func():
				escolhida[0] = tid
				sel.text = "Selecionada: %s" % str(Monster.TYPES[tid].name))
			lista.add_child(b)
	busca.text_changed.connect(func(_t): atualizar.call())
	atualizar.call()
	return v


func _aba_npcs() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(_txt("Todo NPC que vê o GM (raio de 11 tiles; um aviso por NPC a cada 45 s) para, se curva e fala; outros NPCs são chamados para ver; criaturas hostis fogem.", 12, Color(0.85, 0.82, 0.95)))
	var busca := LineEdit.new()
	busca.placeholder_text = "Pesquisar NPC..."
	v.add_child(busca)
	var sel := _txt("Selecionado: (nenhum)", 13, OURO)
	v.add_child(sel)
	var escolhido := [null]
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 100)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lista)
	v.add_child(sc)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var h := HBoxContainer.new()
	var acoes := [["Ir até", func(n): gm.teleportar(Iso.to_grid(n.global_position) + Vector2(1, 1))], ["Trazer", func(n): gm.npc_trazer(n)],
		["Congelar", func(n): gm.npc_congelar(n, true)], ["Descongelar", func(n): gm.npc_congelar(n, false)],
		["Forçar fala", func(n): gm.npc_falar(n, GameMaster.FALAS[randi() % GameMaster.FALAS.size()])], ["Remover", func(n): n.queue_free()]]
	for a in acoes:
		var b := Button.new()
		b.text = str(a[0])
		var fn: Callable = a[1]
		b.pressed.connect(func():
			var n = escolhido[0]
			if n == null or not is_instance_valid(n):
				msg.text = "Escolha um NPC na lista."
				return
			fn.call(n)
			msg.text = "%s: %s" % [str(b.text), str(n.display_name)])
		h.add_child(b)
	v.add_child(h)
	var h2 := HBoxContainer.new()
	var modos := [["Seguir-me", func(n): gm.npc_modo(n, "seguir")], ["Ficar parado", func(n): gm.npc_modo(n, "parado")],
		["Voltar à rotina", func(n): gm.npc_modo(n, "rotina")], ["Reiniciar falas", func(n): gm.npc_reiniciar_falas(n)]]
	for a in modos:
		var b := Button.new()
		b.text = str(a[0])
		var fn: Callable = a[1]
		b.pressed.connect(func():
			var n = escolhido[0]
			if n == null or not is_instance_valid(n):
				msg.text = "Escolha um NPC na lista."
				return
			fn.call(n)
			msg.text = "%s: %s" % [str(b.text), str(n.display_name)])
		h2.add_child(b)
	v.add_child(h2)
	v.add_child(msg)
	var atualizar := func() -> void:
		for c in lista.get_children():
			c.queue_free()
		var f := busca.text.strip_edges().to_lower()
		var alvos: Array = []
		for n in get_tree().get_nodes_in_group("npc_corpos"):
			if is_instance_valid(n) and str(n.display_name) != "" and (f == "" or str(n.display_name).to_lower().contains(f)):
				alvos.append(n)
		alvos.sort_custom(func(a, b): return str(a.display_name) < str(b.display_name))
		for n in alvos.slice(0, 60):
			var b := Button.new()
			b.text = str(n.display_name)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var ref = n
			b.pressed.connect(func():
				escolhido[0] = ref
				sel.text = "Selecionado: %s" % str(ref.display_name))
			lista.add_child(b)
	busca.text_changed.connect(func(_t): atualizar.call())
	atualizar.call()
	return v


func _aba_mundo() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(_txt("Hora, velocidade do tempo e clima mudam só neste jogo e voltam ao normal quando o GM é desligado. Mudar a dificuldade global exige o servidor.", 12, UiKit.TEXTO))
	v.add_child(_txt("Clima", 13, OURO))
	var hc := HFlowContainer.new()
	for par in [["Céu limpo", Weather.E.CEU_LIMPO], ["Nublado", Weather.E.NUBLADO], ["Chuva", Weather.E.CHUVA], ["Tempestade", Weather.E.TEMPESTADE],
		["Neve", Weather.E.NEVE_FORTE], ["Neblina", Weather.E.NEBLINA], ["Ventania", Weather.E.VENTANIA], ["Clima natural", -1]]:
		var bc := Button.new()
		bc.text = str(par[0])
		var est: int = par[1]
		bc.pressed.connect(func(): gm.clima(est))
		hc.add_child(bc)
	v.add_child(hc)
	var hv := HBoxContainer.new()
	hv.add_child(_txt("Velocidade do tempo: ", 13, Color(0.9, 0.88, 1.0)))
	for par in [["Parado", 0.0], ["Normal", 1.0], ["x10", 10.0], ["x60", 60.0], ["x200", 200.0]]:
		var bv := Button.new()
		bv.text = str(par[0])
		var vt: float = par[1]
		bv.pressed.connect(func(): gm.definir_vel_tempo(vt))
		hv.add_child(bv)
	v.add_child(hv)
	var h := HBoxContainer.new()
	h.add_child(_txt("Hora do dia (0 = nascer do sol): ", 13, Color(0.9, 0.88, 1.0)))
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 0.99
	sl.step = 0.01
	sl.value = DayNight.now_phase()
	sl.custom_minimum_size = Vector2(240, 20)
	var rot := _txt(DayNight.clock_text(), 13, OURO)
	sl.value_changed.connect(func(x):
		gm.hora_fase(x)
		rot.text = DayNight.clock_text())
	h.add_child(sl)
	h.add_child(rot)
	v.add_child(h)
	var ht := HBoxContainer.new()
	for par in [["Dia", "dia"], ["Noite", "noite"], ["Relógio normal", "normal"]]:
		var b := Button.new()
		b.text = par[0]
		var modo: String = par[1]
		b.pressed.connect(func():
			gm.tempo(modo)
			sl.value = DayNight.now_phase()
			rot.text = DayNight.clock_text())
		ht.add_child(b)
	v.add_child(ht)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var raio := SpinBox.new()
	raio.min_value = 3
	raio.max_value = 60
	raio.value = 15
	var hr := HBoxContainer.new()
	hr.add_child(_txt("Raio (tiles): ", 13, Color(0.9, 0.88, 1.0)))
	hr.add_child(raio)
	v.add_child(hr)
	var h2 := HBoxContainer.new()
	var acoes := [["Forçar respawn (todas as mortas)", func(): return gm.forcar_respawn()], ["Limpar criaturas da região", func(): return gm.limpar_raio(float(raio.value))],
		["Reiniciar região", func(): return gm.reiniciar_regiao(float(raio.value))]]
	for a in acoes:
		var b := Button.new()
		b.text = str(a[0])
		var fn: Callable = a[1]
		b.pressed.connect(func(): msg.text = "%d criatura(s) afetada(s)" % int(fn.call()))
		h2.add_child(b)
	v.add_child(h2)
	var h3 := HBoxContainer.new()
	var cg := Button.new()
	cg.text = "Congelar o mundo (criaturas e NPCs)"
	cg.pressed.connect(func():
		gm.definir_paralisar(true, true)
		msg.text = "Mundo congelado")
	h3.add_child(cg)
	var dg := Button.new()
	dg.text = "Descongelar"
	dg.pressed.connect(func():
		gm.definir_paralisar(false, false)
		msg.text = "Mundo descongelado")
	h3.add_child(dg)
	v.add_child(h3)
	v.add_child(msg)
	return v


func _interruptor(v: VBoxContainer, nome: String, inicial: bool, ao_mudar: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = nome
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # o interruptor fica colado ao texto
	c.button_pressed = inicial
	c.toggled.connect(ao_mudar)
	v.add_child(c)
	return c


func _fechar_e(acao: Callable) -> void:
	# a magia precisa do mouse sobre o mundo: fecha o painel, executa e deixa F2 para reabrir
	var gm_ref := gm
	queue_free()
	gm_ref._painel = null
	acao.call()
