## Parte 2 de 3 de gm_panel.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/gm/gm_panel_p1.gd"


func _aba_lab() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(_txt("Diagnóstico", 13, OURO))
	_interruptor(v, "Mostrar FPS, nós e criaturas", gm.diag_fps, func(b):
		gm.diag_fps = b
		gm.definir_diag())
	_interruptor(v, "Mostrar coordenadas e região", gm.diag_coords, func(b):
		gm.diag_coords = b
		gm.definir_diag())
	_interruptor(v, "Mostrar hitboxes (criaturas e jogador)", gm.diag_hitboxes, func(b): gm.diag_hitboxes = b)
	_interruptor(v, "Mostrar alcance das criaturas (amarelo: percebe · vermelho: ataca)", gm.diag_alcance, func(b): gm.diag_alcance = b)
	_interruptor(v, "Mostrar a IA das criaturas (alvo, caminho de volta e vida)", gm.diag_ia, func(b): gm.diag_ia = b)
	_interruptor(v, "Mostrar os caminhos dos NPCs (azul: ronda · amarelo: indo agora)", gm.diag_rotas, func(b): gm.diag_rotas = b)
	var hu := HBoxContainer.new()
	var volta_vila := Button.new()
	volta_vila.text = "Voltar à vila inicial"
	volta_vila.pressed.connect(func(): gm.teleportar(GameMaster.LOCAIS[0][1]))
	hu.add_child(volta_vila)
	var reluta := Button.new()
	reluta.text = "Reiniciar o combate ao redor"
	reluta.tooltip_text = "Cura, devolve ao lugar e acalma as criaturas num raio de 20 tiles"
	reluta.pressed.connect(func(): gm.reiniciar_regiao(20.0))
	hu.add_child(reluta)
	var ver_erros := Button.new()
	ver_erros.text = "Ver erros do jogo"
	hu.add_child(ver_erros)
	v.add_child(hu)
	var erros := _txt("", 11, Color(1.0, 0.72, 0.6))
	erros.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	erros.custom_minimum_size = Vector2(560, 0)
	erros.visible = false
	v.add_child(erros)
	ver_erros.pressed.connect(func():
		var l: Array = gm.erros_recentes()
		erros.text = "\n".join(l) if not l.is_empty() else "Nenhum erro no registro deste jogo."
		erros.visible = true)
	v.add_child(_txt("Magias (ignoram mana e recarga; a magia sai na direção do mouse)", 13, OURO))
	var h := HBoxContainer.new()
	var op := OptionButton.new()
	var ids: Array = gm.ids_magias()
	for id in ids:
		op.add_item("%s — %s" % [str(id), str(Spells.get_spell(str(id), gm.p.classe).get("nome", id))])
	h.add_child(op)
	var bm := Button.new()
	bm.text = "Executar"
	bm.pressed.connect(func():
		if op.selected >= 0 and op.selected < ids.size():
			_fechar_e(func(): gm.executar_magia(str(ids[op.selected]))))
	h.add_child(bm)
	v.add_child(h)
	v.add_child(_txt("Medidor de DPS", 13, OURO))
	var msg := _txt("Cria um boneco de treino e mede o dano por 10 s.", 12, Color(0.6, 1, 0.7))
	var hd := HBoxContainer.new()
	var bd := Button.new()
	bd.text = "Criar boneco e medir 10 s"
	bd.pressed.connect(func():
		msg.text = "Medindo... ataque o boneco" if gm.iniciar_dps() else "Não foi possível criar o boneco")
	hd.add_child(bd)
	v.add_child(hd)
	v.add_child(msg)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func():
		if not gm.dps.is_empty() and float(gm.dps.resultado) >= 0.0:
			msg.text = "DPS medido: %d por segundo" % int(gm.dps.resultado))
	v.add_child(timer)
	return sc


func _aba_sandbox() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(_txt("Pontos de restauração guardam posição, mochila, saque, ouro, equipamento e hora do dia. Restaurar também remove as criaturas do GM. Limites: não desfaz criaturas mortas (elas renascem sozinhas), NPCs removidos (voltam ao reabrir o jogo) nem nada que dependa do servidor. O personagem real nunca é alterado pelo GM.", 12, Color(0.85, 0.7, 0.55)))
	var h := HBoxContainer.new()
	var nome := LineEdit.new()
	nome.placeholder_text = "Nome do ponto"
	nome.custom_minimum_size = Vector2(200, 0)
	h.add_child(nome)
	var criar := Button.new()
	criar.text = "Criar ponto de restauração"
	h.add_child(criar)
	v.add_child(h)
	var pts := VBoxContainer.new()
	v.add_child(pts)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	v.add_child(msg)
	var montar := func() -> void:
		for c in pts.get_children():
			c.queue_free()
		for k in gm.pontos:
			var b := Button.new()
			b.text = "Restaurar: %s" % str(k)
			var kk: String = str(k)
			b.pressed.connect(func(): msg.text = "Restaurado: %s" % kk if gm.restaurar_ponto(kk) else "Ponto não existe")
			pts.add_child(b)
	criar.pressed.connect(func():
		gm.criar_ponto(nome.text.strip_edges() if nome.text.strip_edges() != "" else "Ponto %d" % (gm.pontos.size() + 1))
		nome.text = ""
		montar.call())
	montar.call()
	var lim := Button.new()
	lim.text = "Limpar entidades criadas pelo GM"
	lim.pressed.connect(func(): msg.text = "%d criatura(s) removida(s)" % gm.remover_criaturas(true))
	v.add_child(lim)
	v.add_child(_txt("Registro das alterações do GM", 13, OURO))
	var reg := _txt("", 11, Color(0.9, 0.88, 1.0))
	v.add_child(reg)
	var timer := Timer.new()
	timer.wait_time = 0.7
	timer.autostart = true
	timer.timeout.connect(func():
		var ult: Array = gm.historico.slice(maxi(0, gm.historico.size() - 25))
		ult.reverse()
		reg.text = "\n".join(ult) if not ult.is_empty() else "(nada registrado ainda)")
	v.add_child(timer)
	return sc


func _aba_moderacao() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	if GameMaster.token == "":
		v.add_child(_txt("Banimentos e doações são decididos pelo servidor e exigem o token de administrador (ele não fica gravado no jogo). Cole o token abaixo ou digite no chat: /gm token <valor>. Depois feche e reabra este painel.", 12, Color(0.9, 0.85, 1.0)))
		var le := LineEdit.new()
		le.secret = true
		le.placeholder_text = "Token de administrador"
		v.add_child(le)
		var bt := Button.new()
		bt.text = "Usar token nesta sessão"
		bt.pressed.connect(func():
			GameMaster.token = le.text.strip_edges()
			le.text = ""
			Registro.add("aviso", "Token guardado. Reabra o painel (F2)."))
		v.add_child(bt)
		return sc
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var sel := _txt("Jogador: (nenhum)", 13, OURO)
	var escolhido := [{}]
	v.add_child(sel)
	var lista := VBoxContainer.new()
	v.add_child(lista)
	var atualizar := func() -> void:
		gm.api("/admin/jogadores", HTTPClient.METHOD_GET, {}, func(codigo: int, j):
			for c in lista.get_children():
				c.queue_free()
			if codigo != 200 or not j is Array:
				msg.text = "Não foi possível listar (código %d)" % codigo
				return
			for jg in j:
				var b := Button.new()
				b.text = "%s · instalação %s · IP %s" % [str(jg.get("nome", "?")), str(jg.get("inst", "")).substr(0, 8), str(jg.get("ip", "?"))]
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				var ref: Dictionary = jg
				b.pressed.connect(func():
					escolhido[0] = ref
					sel.text = "Jogador: %s (instalação %s, IP %s)" % [str(ref.get("nome", "?")), str(ref.get("inst", "")), str(ref.get("ip", "?"))])
				lista.add_child(b))
	var ha := Button.new()
	ha.text = "Atualizar lista de jogadores online"
	ha.pressed.connect(func(): atualizar.call())
	v.add_child(ha)
	var cks := HBoxContainer.new()
	var c1 := CheckBox.new()
	c1.text = "Personagem"
	c1.button_pressed = true
	var c2 := CheckBox.new()
	c2.text = "Instalação/dispositivo"
	var c3 := CheckBox.new()
	c3.text = "IP"
	cks.add_child(c1)
	cks.add_child(c2)
	cks.add_child(c3)
	v.add_child(cks)
	var dur := OptionButton.new()
	for d in ["5 minutos", "15 minutos", "30 minutos", "60 minutos", "Permanente"]:
		dur.add_item(d)
	v.add_child(dur)
	var motivo := LineEdit.new()
	motivo.placeholder_text = "Motivo (opcional)"
	v.add_child(motivo)
	var hb := HBoxContainer.new()
	var banir := Button.new()
	banir.text = "BANIR"
	var desb := Button.new()
	desb.text = "DESBANIR"
	hb.add_child(banir)
	hb.add_child(desb)
	v.add_child(hb)
	var conf := ConfirmationDialog.new()
	add_child(conf)
	var pendente := [null]
	conf.confirmed.connect(func():
		var d: Dictionary = pendente[0]
		gm.banir(str(d.nome), d.tipos, int(d.minutos), str(d.motivo), func(codigo: int, j):
			msg.text = "Banimento aplicado" if codigo == 200 else "Falhou (%d): %s" % [codigo, str(j.get("erro", "")) if j is Dictionary else ""]))
	banir.pressed.connect(func():
		var jg: Dictionary = escolhido[0]
		if jg.is_empty():
			msg.text = "Escolha um jogador na lista."
			return
		var tipos: Array = []
		if c1.button_pressed:
			tipos.append("personagem")
		if c2.button_pressed:
			tipos.append("instalacao")
		if c3.button_pressed:
			tipos.append("ip")
		if tipos.is_empty():
			msg.text = "Marque pelo menos um tipo de banimento."
			return
		var minutos: int = [5, 15, 30, 60, 0][dur.selected]
		pendente[0] = {"nome": str(jg.get("nome", "")), "tipos": tipos, "minutos": minutos, "motivo": motivo.text.strip_edges()}
		conf.dialog_text = "Banir %s\nTipo: %s\nDuração: %s\nMotivo: %s\nIdentificadores afetados: %s" % [str(jg.get("nome", "")), ", ".join(tipos), dur.get_item_text(dur.selected),
			motivo.text.strip_edges() if motivo.text.strip_edges() != "" else "(sem motivo)", ", ".join(tipos.map(func(t): return {"personagem": "nome do personagem", "instalacao": "instalação " + str(jg.get("inst", "")).substr(0, 8), "ip": "IP"}[t]))]
		conf.popup_centered())
	desb.pressed.connect(func():
		var jg: Dictionary = escolhido[0]
		if jg.is_empty():
			msg.text = "Escolha um jogador na lista (ou use /gm unban <nome>)."
			return
		gm.desbanir(str(jg.get("nome", "")), func(codigo: int, _j): msg.text = "Banimento removido" if codigo == 200 else "Falhou (%d)" % codigo))
	v.add_child(msg)
	v.add_child(_txt("Doação (entregue quando o jogador estiver online; o servidor guarda o pedido)", 13, OURO))
	var hd := HBoxContainer.new()
	var sg := SpinBox.new()
	sg.min_value = 1
	sg.max_value = 100000000
	sg.value = 10000
	hd.add_child(sg)
	var bo := Button.new()
	bo.text = "Doar ouro"
	bo.pressed.connect(func():
		var jg: Dictionary = escolhido[0]
		if jg.is_empty():
			msg.text = "Escolha um jogador na lista."
			return
		gm.api("/admin/doar", HTTPClient.METHOD_POST, {"inst": str(jg.get("inst", "")), "tipo": "ouro", "valor": int(sg.value), "admin": "GM"}, func(codigo: int, _j): msg.text = "Ouro enviado" if codigo == 200 else "Falhou (%d)" % codigo))
	hd.add_child(bo)
	var li := LineEdit.new()
	li.placeholder_text = "id do item"
	li.custom_minimum_size = Vector2(170, 0)
	hd.add_child(li)
	var bi := Button.new()
	bi.text = "Doar item"
	bi.pressed.connect(func():
		var jg: Dictionary = escolhido[0]
		if jg.is_empty() or li.text.strip_edges() == "":
			msg.text = "Escolha um jogador e digite o id do item."
			return
		gm.api("/admin/doar", HTTPClient.METHOD_POST, {"inst": str(jg.get("inst", "")), "tipo": "item", "item": li.text.strip_edges(), "admin": "GM"}, func(codigo: int, _j): msg.text = "Item enviado" if codigo == 200 else "Falhou (%d)" % codigo))
	hd.add_child(bi)
	v.add_child(hd)
	v.add_child(_txt("Ações no jogador escolhido (chegam em até 15 segundos)", 13, OURO))
	var manda := func(tipo: String, extra: Dictionary, nome: String) -> void:
		var jg: Dictionary = escolhido[0]
		if jg.is_empty():
			msg.text = "Escolha um jogador na lista."
			return
		var corpo := {"inst": str(jg.get("inst", "")), "tipo": tipo, "admin": "GM"}
		corpo.merge(extra)
		gm.api("/admin/acao", HTTPClient.METHOD_POST, corpo, func(codigo: int, j):
			msg.text = "%s: enviado para %s" % [nome, str(jg.get("nome", "?"))] if codigo == 200 else "Falhou (%d): %s" % [codigo, str(j.get("erro", "")) if j is Dictionary else ""])
	var hn := HBoxContainer.new()
	var num := SpinBox.new()
	num.min_value = 1
	num.max_value = 1000000000
	num.value = 100
	hn.add_child(num)
	for par in [["Definir nível", "nivel"], ["Definir nível mágico", "magia"], ["Dar experiência", "xp"]]:
		var b := Button.new()
		b.text = par[0]
		var tipo: String = par[1]
		b.pressed.connect(func(): manda.call(tipo, {"valor": int(num.value)}, b.text))
		hn.add_child(b)
	v.add_child(hn)
	var hs := HBoxContainer.new()
	for par in [["Restaurar vida e mana", "curar"], ["Reviver caído", "reviver"]]:
		var b := Button.new()
		b.text = par[0]
		var tipo: String = par[1]
		b.pressed.connect(func(): manda.call(tipo, {}, b.text))
		hs.add_child(b)
	var traz := Button.new()
	traz.text = "Trazer até mim"
	traz.pressed.connect(func():
		var g := Iso.to_grid(gm.p.global_position)
		manda.call("teleportar", {"x": snappedf(g.x, 0.1), "y": snappedf(g.y, 0.1)}, traz.text))
	hs.add_child(traz)
	v.add_child(hs)
	v.add_child(_txt("Histórico de moderação", 13, OURO))
	var hh := HBoxContainer.new()
	var ftipo := OptionButton.new()
	for t in ["todos", "ban", "unban", "doacao", "gm"]:
		ftipo.add_item(t)
	var fest := OptionButton.new()
	for t in ["todos", "permanente", "temporário", "removido", "pendente"]:
		fest.add_item(t)
	var bh := Button.new()
	bh.text = "Carregar"
	hh.add_child(ftipo)
	hh.add_child(fest)
	hh.add_child(bh)
	v.add_child(hh)
	var hist := _txt("", 11, Color(0.92, 0.9, 1.0))
	v.add_child(hist)
	bh.pressed.connect(func():
		gm.api("/admin/historico", HTTPClient.METHOD_GET, {}, func(codigo: int, j):
			if codigo != 200 or not j is Array:
				hist.text = "Falhou (%d)" % codigo
				return
			var linhas: Array = []
			for e in j:
				if ftipo.selected > 0 and str(e.get("acao", "")) != ftipo.get_item_text(ftipo.selected):
					continue
				if fest.selected > 0 and str(e.get("estado", "")) != fest.get_item_text(fest.selected):
					continue
				linhas.append("%s · %s · %s · %s · motivo: %s · por %s" % [Time.get_datetime_string_from_unix_time(int(float(e.get("t", 0)) / 1000.0)), str(e.get("acao", "")),
					str(e.get("nome", e.get("inst", ""))), str(e.get("estado", "")), str(e.get("motivo", "")), str(e.get("admin", ""))])
			hist.text = "\n".join(linhas) if not linhas.is_empty() else "(nada)"))
	atualizar.call()
	return sc


func _aba_poderes() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(_txt("Imortalidade, vida e mana infinitas já estão sempre ligadas no modo GM. Cada poder abaixo liga e desliga; ao desativar o GM todos são desfeitos.", 12, Color(0.8, 0.75, 0.95)))
	_interruptor(v, "Invisibilidade (criaturas não te veem)", gm.invisivel, func(b): gm.definir_invisivel(b))
	_interruptor(v, "Voo", gm.voo, func(b): gm.definir_voo(b))
	_interruptor(v, "No Clip (atravessar paredes; as colisões do mapa não mudam)", gm.noclip, func(b): gm.definir_noclip(b))
	_interruptor(v, "Dano infinito (suas magias e ataques matam tudo)", gm.dano_infinito, func(b): gm.definir_dano_infinito(b))
	_interruptor(v, "Visão de GM (marca criaturas e NPCs num raio de 40 tiles)", gm.visao, func(b): gm.visao = b)
	_interruptor(v, "Paralisar criaturas", gm.paralisar_criaturas, func(b): gm.definir_paralisar(b, gm.paralisar_npcs))
	_interruptor(v, "Paralisar NPCs", gm.paralisar_npcs, func(b): gm.definir_paralisar(gm.paralisar_criaturas, b))
	var h := HBoxContainer.new()
	h.add_child(_txt("Velocidade: ", 13, Color(0.9, 0.88, 1.0)))
	var sl := HSlider.new()
	sl.min_value = 1.0
	sl.max_value = 10.0
	sl.step = 0.5
	sl.value = gm.vel_mult
	sl.custom_minimum_size = Vector2(220, 20)
	var rot := _txt("x%.1f" % gm.vel_mult, 13, OURO)
	sl.value_changed.connect(func(x):
		gm.definir_velocidade(x)
		rot.text = "x%.1f" % x)
	h.add_child(sl)
	h.add_child(rot)
	v.add_child(h)
	var ht := HBoxContainer.new()
	ht.add_child(_txt("Hora do mundo: ", 13, Color(0.9, 0.88, 1.0)))
	for par in [["Dia", "dia"], ["Noite", "noite"], ["Relógio normal", "normal"]]:
		var b := Button.new()
		b.text = par[0]
		var modo: String = par[1]
		b.pressed.connect(func(): gm.tempo(modo))
		ht.add_child(b)
	v.add_child(ht)
	v.add_child(_txt("APOCALIPSE", 15, Color(1.0, 0.45, 0.2)))
	v.add_child(_txt("Uma onda de destruição se abre a partir de você e fere cada criatura que alcançar.", 12, Color(0.8, 0.75, 0.95)))
	var ha := HBoxContainer.new()
	ha.add_child(_txt("Raio (tiles): ", 13, Color(0.9, 0.88, 1.0)))
	var raio := SpinBox.new()
	raio.min_value = 3
	raio.max_value = 80
	raio.value = 25
	ha.add_child(raio)
	ha.add_child(_txt("  Dano: ", 13, Color(0.9, 0.88, 1.0)))
	var dano := SpinBox.new()
	dano.min_value = 1
	dano.max_value = 999999999
	dano.value = 100000
	ha.add_child(dano)
	v.add_child(ha)
	var hb := HBoxContainer.new()
	var solta := Button.new()
	solta.text = "LANÇAR APOCALIPSE"
	# fecha o painel para dar para ver a onda
	solta.pressed.connect(func():
		var r := float(raio.value)
		var d := int(dano.value)
		var g := gm
		_fechar_e(func(): g.apocalipse(r, d)))
	hb.add_child(solta)
	var para := Button.new()
	para.text = "Cancelar a onda"
	para.pressed.connect(func(): gm.cancelar_apocalipse())
	hb.add_child(para)
	v.add_child(hb)
	return sc


func _aba_teleporte() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var h := HBoxContainer.new()
	h.add_child(_txt("X: ", 13, Color(0.9, 0.88, 1.0)))
	var sx := SpinBox.new()
	sx.min_value = 0
	sx.max_value = 400
	sx.value = int(Iso.to_grid(gm.p.global_position).x)
	h.add_child(sx)
	h.add_child(_txt("  Y: ", 13, Color(0.9, 0.88, 1.0)))
	var sy := SpinBox.new()
	sy.min_value = 0
	sy.max_value = 400
	sy.value = int(Iso.to_grid(gm.p.global_position).y)
	h.add_child(sy)
	var go := Button.new()
	go.text = "Teleportar"
	go.pressed.connect(func(): gm.teleportar(Vector2(sx.value, sy.value)))
	h.add_child(go)
	var volta := Button.new()
	volta.text = "Voltar à posição anterior"
	volta.pressed.connect(func(): gm.voltar_posicao())
	h.add_child(volta)
	v.add_child(h)
	v.add_child(_txt("Mapa: clique para ir até o lugar", 13, OURO))
	var mapa := _mapa_clicavel()
	if mapa != null:
		v.add_child(mapa)
	v.add_child(_txt("Lugares do mapa", 13, OURO))
	var gr := GridContainer.new()
	gr.columns = 3
	for l in GameMaster.LOCAIS:
		var b := Button.new()
		b.text = str(l[0])
		var tile: Vector2 = l[1]
		b.pressed.connect(func(): gm.teleportar(tile))
		gr.add_child(b)
	v.add_child(gr)
	v.add_child(_txt("NPCs e criaturas", 13, OURO))
	var ho := HBoxContainer.new()
	var on := OptionButton.new()
	var alvos: Array = []
	for n in get_tree().get_nodes_in_group("npc_corpos"):
		if is_instance_valid(n) and str(n.display_name) != "":
			alvos.append(n)
	alvos.sort_custom(func(a, b): return str(a.display_name) < str(b.display_name))
	for n in alvos:
		on.add_item(str(n.display_name))
	ho.add_child(on)
	var bn := Button.new()
	bn.text = "Ir até o NPC"
	bn.pressed.connect(func():
		if on.selected >= 0 and on.selected < alvos.size() and is_instance_valid(alvos[on.selected]):
			gm.teleportar(Iso.to_grid(alvos[on.selected].global_position) + Vector2(1, 1)))
	ho.add_child(bn)
	v.add_child(ho)
	var hc := HBoxContainer.new()
	var oc := OptionButton.new()
	var mons: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return is_instance_valid(m) and not m.dead and not m.info.get("dummy", false))
	mons.sort_custom(func(a, b): return Rules.gdist(gm.p.global_position, a.global_position) < Rules.gdist(gm.p.global_position, b.global_position))
	mons = mons.slice(0, 15)
	for m in mons:
		oc.add_item("%s Nv%d" % [str(m.display_name), int(m.level)])
	hc.add_child(oc)
	var bc := Button.new()
	bc.text = "Ir até a criatura"
	bc.pressed.connect(func():
		if oc.selected >= 0 and oc.selected < mons.size() and is_instance_valid(mons[oc.selected]):
			gm.teleportar(Iso.to_grid(mons[oc.selected].global_position) + Vector2(1, 1)))
	hc.add_child(bc)
	v.add_child(hc)
	v.add_child(_txt("Posições favoritas", 13, OURO))
	var hf := HBoxContainer.new()
	var nome := LineEdit.new()
	nome.placeholder_text = "Nome do ponto"
	nome.custom_minimum_size = Vector2(200, 0)
	hf.add_child(nome)
	var salvar := Button.new()
	salvar.text = "Salvar aqui"
	var lista_fav := VBoxContainer.new()
	var montar := func() -> void:
		for c in lista_fav.get_children():
			c.queue_free()
		for f in gm.favoritos():
			var b := Button.new()
			b.text = "%s (%d, %d)" % [str(f.get("nome", "?")), int(f.get("x", 0)), int(f.get("y", 0))]
			var t := Vector2(float(f.get("x", 0)), float(f.get("y", 0)))
			b.pressed.connect(func(): gm.teleportar(t))
			lista_fav.add_child(b)
	salvar.pressed.connect(func():
		gm.salvar_favorito(nome.text.strip_edges())
		nome.text = ""
		montar.call())
	hf.add_child(salvar)
	v.add_child(hf)
	v.add_child(lista_fav)
	montar.call()
	return sc


## O mundo inteiro, na mesma inclinação da tela; clicar teleporta.
func _mapa_clicavel() -> Control:
	var ilha: Node = gm.p
	while ilha != null and not ("map" in ilha and ilha.map is WorldMap):
		ilha = ilha.get_parent()
	if ilha == null:
		return null
	var map: WorldMap = ilha.map
	var cores = preload("res://scripts/ui/minimap.gd").new()
	var img := Image.create(map.w, map.h, false, Image.FORMAT_RGBA8)
	for y in map.h:
		for x in map.w:
			img.set_pixel(x, y, cores._cor(map.at(x, y)))
	cores.free()
	var tex := ImageTexture.create_from_image(img)
	var esc := 580.0 / float(map.w + map.h)
	var origem := Vector2(map.h * esc, 0)
	var c := Control.new()
	c.custom_minimum_size = Vector2(580, (map.w + map.h) * 0.5 * esc)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.mouse_default_cursor_shape = Control.CURSOR_CROSS
	var na_tela := func(t: Vector2) -> Vector2:
		return origem + Vector2(t.x - t.y, (t.x + t.y) * 0.5) * esc
	c.draw.connect(func():
		c.draw_set_transform_matrix(Transform2D(Vector2(esc, esc * 0.5), Vector2(-esc, esc * 0.5), origem))
		c.draw_texture(tex, Vector2.ZERO)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		var fonte := ThemeDB.fallback_font
		var usados: Array = []  # nomes já escritos: o próximo desce para não ficar por cima
		for l in GameMaster.LOCAIS:
			if str(l[0]).contains("(dentro)") or str(l[0]).begins_with("Casas"):
				continue
			var q: Vector2 = na_tela.call(l[1])
			c.draw_circle(q, 2.5, OURO)
			var r := Rect2(q + Vector2(4, -5), fonte.get_string_size(str(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9))
			for tentativa in 6:
				if not usados.any(func(o: Rect2): return o.intersects(r)):
					break
				r.position.y += r.size.y - 2.0
			usados.append(r)
			var escrito := r.position + Vector2(0, 8)
			c.draw_string_outline(fonte, escrito, str(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 3, Color.BLACK)
			c.draw_string(fonte, escrito, str(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, OURO)
		var eu: Vector2 = na_tela.call(Iso.to_grid(gm.p.global_position))
		c.draw_circle(eu, 5.0, Color.BLACK)
		c.draw_circle(eu, 3.5, Color(0.8, 0.55, 1.0)))
	c.gui_input.connect(func(ev: InputEvent):
		var m := ev as InputEventMouseButton
		if m == null or not m.pressed or m.button_index != MOUSE_BUTTON_LEFT:
			return
		var q := (m.position - origem) / esc
		var tile := Vector2(q.y + q.x * 0.5, q.y - q.x * 0.5)
		if tile.x < 0.0 or tile.y < 0.0 or tile.x >= map.w or tile.y >= map.h:
			return
		gm.teleportar(tile)
		c.queue_redraw())
	return c


func _aba_sistema() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.add_child(_txt("Poderes ativos: vida e mana infinitas, imunidade a dano, morte e efeitos negativos, nível e nível mágico 1000. Nada disso é salvo no personagem.", 13, Color(0.9, 0.88, 1.0)))
	var b := Button.new()
	b.text = "Desativar Game Master e restaurar o personagem"
	b.pressed.connect(func():
		if gm != null and is_instance_valid(gm):
			gm.desativar())
	v.add_child(b)
	v.add_child(_txt("Limite conhecido: o jogo ainda não tem contas nem servidor com autoridade, então o acesso ao GM é apenas o comando secreto neste aparelho. Permissões e banimentos de verdade dependem do servidor.", 12, Color(0.85, 0.7, 0.55)))
	return v
