extends RefCounted
## Teste (--teste-teclas): teclas trocadas pelo jogador (game/teclas.gd, ui/menu_teclas.gd) e a barra por braço da espiral (game/barra_magias.gd).

const T := preload("res://scripts/game/teclas.gd")
const B := preload("res://scripts/game/barra_magias.gd")
const Progressao := preload("res://scripts/game/progressao.gd")


static func _aperta(ilha, kc: int, alt := false) -> void:
	for ap in [true, false]:
		var k := InputEventKey.new()
		k.physical_keycode = kc as Key
		k.keycode = kc as Key
		k.pressed = ap
		k.alt_pressed = alt
		Input.parse_input_event(k)
		await ilha.get_tree().process_frame
		await ilha.get_tree().process_frame


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var gm = await load("res://scripts/world/teste_ceifador.gd").preparar(ilha)
	if gm == null:
		return
	var p: Player = ilha.player
	var f := []
	var ve := func(ok: bool, o_que: String):
		print("TC %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	T.restaurar()
	# ---- o de sempre
	ve.call(T.casa(T.codigo(KEY_1)) == 0 and T.casa(T.codigo(KEY_1, true)) == 12 and T.casa(T.codigo(KEY_0, false, true)) == 33 and T.casa(KEY_F10) == 45 and T.casa(KEY_KP_3) == 2, "teclas de fábrica")
	ve.call(T.casa(T.codigo(KEY_2, false, false, true)) == 1 and T.casa(T.codigo(KEY_F4, true)) == -1, "Shift segurado não atrapalha; Alt + F4 é do Windows")
	ve.call(T.fileira(0) == range(0, 12) + [54, 55] and T.fileira(3) == range(36, 48) + [52, 53] and SpellBar.lugar(T.fileira(2)[13]) == Vector2i(2, 13), "as 14 casas de cada fileira")
	# ---- trocar
	T.por_casa(0, KEY_V)
	ve.call(T.casa(KEY_V) == 0 and T.casa(KEY_1) == -1, "casa 1 com V")
	T.por_casa(1, KEY_V)
	ve.call(T.casa(KEY_V) == 1 and T.da_casa(0) == KEY_2, "V de uma casa para outra: as duas trocam")
	var a: String = T.por_casa(5, KEY_M)
	ve.call(T.casa(KEY_M) == 5 and T.da_acao("mapa") == 0 and a.contains("Mapa"), "tecla do mapa dada a uma magia avisa: " + a)
	T.por_acao("mapa", KEY_N)
	var kn := InputEventKey.new()
	kn.physical_keycode = KEY_N
	var km := InputEventKey.new()
	km.physical_keycode = KEY_M
	ve.call(T.canon(kn) == KEY_M and T.canon(km) == KEY_NONE, "N abre o mapa e M não abre mais")
	ve.call(T.recusa(KEY_ESCAPE, true) != "" and T.recusa(KEY_SHIFT, true) != "" and T.recusa(KEY_SHIFT, false) == "" and T.recusa(KEY_F4 | KEY_MASK_ALT, true) != "", "teclas que não podem")
	# ---- guardar e abrir de novo
	T._pronto = false
	T.casas = {}
	T.acoes = {}
	ve.call(T.casa(KEY_V) == 1 and T.da_acao("mapa") == KEY_N, "guardado no arquivo")
	T.restaurar()
	# ---- fileira inteira
	T.por_fileira(0, 3)
	ve.call(T.jogo_da_fileira(0) == 3 and T.jogo_da_fileira(3) == 0 and T.casa(KEY_F1) == 0 and T.casa(KEY_1) == 36, "a fileira de baixo com F1 a F10; a de cima ficou com os números")
	T.por_fileira(1, 4)
	ve.call(T.casa(T.codigo(KEY_1, false, false, true)) == 12 and T.casa(KEY_1) == 36, "Shift + número é outra casa")
	T.restaurar()
	# ---- a barra por elemento
	for voc: String in B.LINHAS:
		var l := B.arrumar(Progressao.da_classe(voc), voc)
		var falta: Array = Progressao.da_classe(voc).filter(func(x): return not l.has(x))
		for fi in 4:
			print("TC %s fileira %d: %s" % [voc, fi, T.fileira(fi).map(func(c): return l[c]).filter(func(x): return x != "")])
		var fora := []
		for fi in 3:
			for c in T.fileira(fi):
				if l[c] != "" and B.linha(l[c], voc) != fi:
					fora.append(l[c])
		ve.call(falta.is_empty() and fora.is_empty() and l.size() == Player.BARRA, "%s: todas couberam, cada braço na sua fileira (faltam %s, fora do lugar %s)" % [voc, falta, fora])
	ve.call(B.arrumar(Progressao.da_classe("arcanista"), "arcanista")[0] == "fogo:1", "a primeira casa é o ataque principal")
	# ---- no personagem: arrumar, voltar, magia nova na fileira dela
	p.vocacao = "arcanista"
	p.classe = "fogo"
	p.level = 60
	p.bar = ["luz:1", "vento:1", "fogo:1"]
	while p.bar.size() < Player.BARRA:
		p.bar.append("")
	var era: Array = p.bar.duplicate()
	p.arrumar_barra()
	ve.call(p.bar[0] == "fogo:1" and p.bar[12] == "vento:1" and p.bar[24] == "luz:1", "arrumar: %s" % [p.bar.filter(func(x): return x != "").size()])
	p.desarrumar_barra()
	ve.call(p.bar == era, "voltar à ordem de antes")
	# ---- personagem de antes desta versão: arruma uma vez ao entrar e guarda a ordem antiga
	p.save()
	var c := ConfigFile.new()
	c.load(Chars.path())
	c.set_value("jogador", "barra", ["luz:1", "vento:1", "fogo:1"] + range(53).map(func(_i): return ""))
	c.set_value("jogador", "vocacao", "arcanista")
	c.set_value("jogador", "barra_braco", null)
	c.save(Chars.path())
	p.reload()
	ve.call(p.bar[0] == "fogo:1" and p.bar[12] == "vento:1" and p.bar[24] == "luz:1" and p.barra_antes.slice(0, 3) == ["luz:1", "vento:1", "fogo:1"], "save antigo arrumado ao entrar: %s" % [p.bar.slice(0, 3)])
	p.set_bar(0, "luz:1")
	p.save()
	p.reload()
	ve.call(p.bar[0] == "luz:1" and p.bar[24] == "fogo:1", "o que o jogador mudou depois fica")
	# ---- o menu, de verdade
	var hud = ilha.find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	var menu = hud.game_menu
	menu.toggle()
	menu.abrir("ajustes")
	menu._secao(menu._ajustes, "teclas")
	await tree.process_frame
	await tree.process_frame
	var pag = menu.find_children("*", "VBoxContainer", true, false).filter(func(n): return n.get_script() == load("res://scripts/ui/menu_teclas.gd"))[0]
	ve.call(pag._casas.size() == 56 and pag._acoes.size() == T.ACOES.size(), "a página tem as 56 casas e %d ações" % pag._acoes.size())
	pag._casas[3].pressed.emit()
	await _aperta(ilha, KEY_Z)
	ve.call(T.casa(KEY_Z) == 3 and not T.esperando, "clicar na casa 4 e apertar Z")
	pag._acoes["mapa"].pressed.emit()
	await _aperta(ilha, KEY_ESCAPE)
	ve.call(T.da_acao("mapa") == KEY_M and menu.visible and not T.esperando, "Esc desiste sem fechar o menu")
	pag._acoes["mapa"].pressed.emit()
	await _aperta(ilha, KEY_N)
	ve.call(T.da_acao("mapa") == KEY_N, "ação trocada pelo menu")
	menu.toggle()
	await tree.process_frame
	await tree.process_frame
	await _aperta(ilha, KEY_M)
	var com_m: bool = hud._mapa_g != null
	await _aperta(ilha, KEY_N)
	ve.call(not com_m and hud._mapa_g != null, "no jogo, só N abre o mapa")
	await _aperta(ilha, KEY_N)
	# ---- a tecla nova lança a magia
	p.bar[3] = "luz:1"
	p.hp = p.max_hp * 0.5
	p.mp = p.max_mp
	p.cds.clear()
	p._action_time = 0.0
	await _aperta(ilha, KEY_Z)
	ve.call(float(p.cds.get("luz:1", 0.0)) > 0.0, "Z lançou a magia da casa 4")
	T.restaurar()
	print("TECLAS OK" if f.is_empty() else "TECLAS FALHOU: %s" % [f])
	tree.quit()
