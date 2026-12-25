extends Node
## Teste (--teste-foco): percorre as telas de entrada e todas as abas do menu só com teclado e controle simulado, cria um
## personagem, joga, troca de personagem e volta à tela inicial. Em cada tela confere que as setas alcançam todos os
## botões. Fica na raiz para sobreviver à troca de cena. Imprime FOCO ok ou FOCO FALHOU [...]. Sem class_name.

const NOME := "Focado"
var falhas: Array = []
var telas := 0
var pontos := 0
var fim := 0           # partes terminadas: um erro de script no meio não pode passar por "ok"


static func ligar(arv: SceneTree) -> void:
	if arv.root.get_node_or_null("TesteFoco") == null:
		var t: Node = load("res://scripts/world/teste_foco.gd").new()
		t.name = "TesteFoco"
		arv.root.add_child.call_deferred(t)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rodar()


# ------------------------------------------------------------ peças
func _ok(o_que: String, certo: bool, detalhe = "") -> void:
	if not certo:
		falhas.append(o_que)
		print("FOCO FALHA ", o_que, " ", detalhe)


func _quadros(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _tecla(kc: int, unicode := 0) -> void:
	for ap in [true, false]:
		var e := InputEventKey.new()
		e.keycode = kc
		e.physical_keycode = kc
		e.unicode = unicode
		e.pressed = ap
		Input.parse_input_event(e)
	await _quadros()


func _botao(b: int) -> void:
	for ap in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = ap
		Input.parse_input_event(e)
	await _quadros()


func _onde() -> String:
	var c := Foco.atual()
	if c == null:
		return ""
	return str(c.get("text")) if c.get("text") != null else str(c.get_class())


func _titulo() -> TitleScreen:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n is TitleScreen and not n.is_queued_for_deletion():
			return n
	return null


func _hud() -> Hud:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n is Hud and not n.is_queued_for_deletion():
			return n
	return null


func _esperar(cond: Callable, seg := 60.0) -> bool:
	var ate := Time.get_ticks_msec() + int(seg * 1000.0)
	while Time.get_ticks_msec() < ate:
		if cond.call():
			return true
		await get_tree().process_frame
	return false


## Existe na página um texto destes?
func _tem(raiz: Node, texto: String) -> bool:
	for n in raiz.find_children("*", "Control", true, false):
		if (n is Label or n is Button) and n.is_visible_in_tree() and str(n.text).contains(texto):
			return true
	return false


## Leva o foco até um botão andando com Tab; falso se ele não existe na tela.
func _ate(texto: String, controle := false) -> bool:
	for i in 90:
		if _onde().contains(texto):
			return true
		if controle:
			await _botao(JOY_BUTTON_DPAD_DOWN)
		else:
			await _tecla(KEY_TAB)
	return false


## Todos os botões da tela são alcançados só com as quatro direções, saindo do foco inicial?
func _alcance(nome: String, controle := false) -> void:
	telas += 1
	await _quadros(4)
	var f := Foco.inst
	var j: Dictionary = Foco._escolher()
	if j.is_empty():
		_ok(nome + ": sem janela no foco", false)
		return
	var chave := func(a) -> String: return "%d/%s" % [a.c.get_instance_id(), str(a.id)]
	var todos := {}
	for a in f._alvos(j):
		todos[chave.call(a)] = a
	if todos.is_empty():
		return
	if j.alvo == null:
		await _tecla(KEY_TAB)
	_ok(nome + ": anel do foco escondido", f._anel.visible, _onde())
	var visto := {}
	var fila: Array = []
	var i0: int = f._indice(j, f._alvos(j))
	if i0 < 0:
		_ok(nome + ": sem foco inicial", false)
		return
	fila.append(f._alvos(j)[i0])
	visto[chave.call(fila[0])] = true
	while not fila.is_empty() and visto.size() < 140:
		var a: Dictionary = fila.pop_front()
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			if not is_instance_valid(a.c):
				break
			# controle deslizante e lista de opções usam os lados para mudar o valor: não mexe no ajuste do jogador
			if d.x != 0.0 and (a.c is Range or a.c is OptionButton):
				continue
			f._pousar(j, a)
			if controle:
				await _botao({Vector2.UP: JOY_BUTTON_DPAD_UP, Vector2.DOWN: JOY_BUTTON_DPAD_DOWN, Vector2.LEFT: JOY_BUTTON_DPAD_LEFT, Vector2.RIGHT: JOY_BUTTON_DPAD_RIGHT}[d])
			else:
				f._mover(j, d)
			var l: Array = f._alvos(j)
			var i: int = f._indice(j, l)
			if i >= 0 and not visto.has(chave.call(l[i])):
				visto[chave.call(l[i])] = true
				fila.append(l[i])
	var perdidos := []
	for k in todos:
		if not visto.has(k) and is_instance_valid(todos[k].c):
			perdidos.append(str(todos[k].c.get("text")) + str(todos[k].id if todos[k].id != null else ""))
	pontos += visto.size()
	_ok(nome + ": setas não chegam em %d de %d" % [perdidos.size(), todos.size()], perdidos.is_empty() or visto.size() >= 140, perdidos.slice(0, 8))
	print("FOCO tela ", nome, " botoes=", todos.size(), " alcancados=", visto.size())


# ------------------------------------------------------------ o percurso
func _rodar() -> void:
	await _esperar(func(): return _titulo() != null and _titulo()._page != null)
	await _quadros(10)
	Foco.modo = "teclado"
	for n in range(1, Chars.MAX + 1):
		if Chars.info(n).existe and str(Chars.info(n).nome) == NOME:
			Chars.delete(n)
	await _entrada()
	await _criar()
	if falhas.is_empty() or _hud() != null:
		await _no_jogo()
	_ok("as três partes chegaram ao fim", fim == 3, fim)
	print("FOCO telas=", telas, " botoes=", pontos)
	print("FOCO ok" if falhas.is_empty() else "FOCO FALHOU " + str(falhas))
	get_tree().quit()


func _entrada() -> void:
	var ts := _titulo()
	await _tecla(KEY_DOWN)
	await _tecla(KEY_UP)
	_ok("tela inicial começa em JOGAR", _onde() == "JOGAR", _onde())
	await _alcance("inicial")
	for i in 12:
		await _tecla(KEY_DOWN)
	_ok("último botão é Sair do jogo", _onde() == "Sair do jogo", _onde())
	await _tecla(KEY_ESCAPE)
	_ok("Esc na tela inicial não sai dela", _tem(ts._page, "JOGAR"))
	for p in [["Atualizações", "Atualizações"], ["Top Rank", "Nível de magia"]]:
		_ok("botão " + p[0], await _ate(p[0]))
		await _tecla(KEY_ENTER)
		await _quadros(6)
		_ok("abriu " + p[0], _tem(ts, p[1]))
		await _alcance(p[0])
		await _tecla(KEY_ESCAPE)
		await _quadros(6)
		_ok("Esc fecha " + p[0], Foco._escolher().raiz == ts._page and _tem(ts._page, "JOGAR"), _onde())
	# conta: entrar, criar, esqueci, com volta em cada uma
	await _ate("Conta")
	await _tecla(KEY_ENTER)
	_ok("conta: entrar", _tem(ts._page, "Usuário") and _tem(ts._page, "Esqueci a senha"))
	await _alcance("conta entrar")
	_ok("erro embaixo do campo", await _ate("Entrar"))
	ts._conta_entrar()
	await _quadros()
	_ok("erro de usuário vazio", ts._erros[ts._conta_u].visible)
	get_viewport().gui_release_focus()
	await _botao(JOY_BUTTON_RIGHT_SHOULDER)
	_ok("RB vai para Criar conta", ts._conta_s2 != null and _tem(ts._page, "Senha de novo"))
	await _alcance("conta criar")
	await _botao(JOY_BUTTON_LEFT_SHOULDER)
	await _ate("Esqueci a senha")
	await _botao(JOY_BUTTON_A)
	_ok("esqueci a senha", _tem(ts._page, "Código"))
	await _alcance("esqueci a senha")
	await _botao(JOY_BUTTON_B)
	_ok("B volta para entrar", _tem(ts._page, "Esqueci a senha"))
	ts._show_codigo("ABCD-EFGH-JKLM-NPQR")
	await _alcance("código")
	ts._show_importar()
	await _alcance("levar personagens")
	ts._show_menu()
	await _quadros(4)
	fim += 1


func _criar() -> void:
	var ts := _titulo()
	TitleScreen.sem_conta = false
	await _tecla(KEY_DOWN)
	await _tecla(KEY_UP)
	await _tecla(KEY_ENTER)
	_ok("JOGAR sem conta passa pela conta", _tem(ts._page, "Jogar sem conta"))
	await _ate("Jogar sem conta")
	await _tecla(KEY_ENTER)
	await _quadros(6)
	_ok("escolha de personagem", _tem(ts._page, "Escolha o seu personagem"))
	await _alcance("personagens", true)
	var vaga := 0
	for n in range(1, Chars.MAX + 1):
		if vaga == 0 and not Chars.info(n).existe:
			vaga = n
	if vaga == 0:
		_ok("vaga livre para o teste", false)
		return
	Foco.focar(ts._vagas[vaga])
	await _quadros()
	_ok("passar o foco escolhe a vaga", ts._vaga == vaga)
	await _botao(JOY_BUTTON_A)
	_ok("etapa raça", ts._etapa == "raca")
	await _alcance("raça", true)
	Foco.focar(ts._cards["elfo"] if ts._cards.has("elfo") else ts._cards.values()[1])
	await _quadros()
	var raca: String = ts._novo.aparencia.raca
	await _botao(JOY_BUTTON_A)
	_ok("etapa classe", ts._etapa == "classe")
	await _alcance("classe", true)
	Foco.focar(ts._cards["druida"])
	await _quadros()
	await _tecla(KEY_ENTER)
	_ok("etapa aparência", ts._etapa == "aparencia")
	await _alcance("aparência")
	await _ate("»")
	var lado: int = ts._bo.lado
	await _botao(JOY_BUTTON_A)
	_ok("girar o personagem", ts._bo.lado != lado)
	var ruivo := ""
	for o in Aparencia.opcoes("cabelo"):
		ruivo = str(o.nome)
	await _ate(ruivo)
	await _tecla(KEY_ENTER)
	var cabelo: String = ts._novo.aparencia.cabelo
	# volta até a raça e avança de novo: tudo continua escolhido
	await _tecla(KEY_ESCAPE)
	await _botao(JOY_BUTTON_B)
	_ok("voltou à raça com a escolha guardada", ts._etapa == "raca" and ts._novo.aparencia.raca == raca)
	await _botao(JOY_BUTTON_RIGHT_SHOULDER)
	await _botao(JOY_BUTTON_RIGHT_SHOULDER)
	_ok("escolhas guardadas", ts._etapa == "aparencia" and ts.selected == "druida" and ts._novo.aparencia.cabelo == cabelo)
	await _ate("Avançar")
	await _tecla(KEY_ENTER)
	_ok("etapa nome", ts._etapa == "nome")
	await _alcance("nome")
	Foco.focar(ts._name)
	ts._create()
	await _quadros()
	_ok("nome vazio não passa", is_instance_valid(ts) and ts._etapa == "nome" and ts._livre_l.text.contains("Escreva"), ts._livre_l.text)
	ts._name.grab_focus()
	for c in NOME:
		await _tecla(OS.find_keycode_from_string(c.to_upper()), c.unicode_at(0))
	_ok("nome digitado", ts._name.text == NOME, ts._name.text)
	await get_tree().create_timer(1.2).timeout
	print("FOCO aviso do nome: ", ts._livre_l.text)
	await _tecla(KEY_ENTER)
	var entrou := await _esperar(func(): return _hud() != null and _hud().game_menu != null and _hud().game_menu.hud != null, 90.0)
	_ok("entrou no mundo", entrou)
	var inf := Chars.info(Chars.slot)
	_ok("personagem criado com as escolhas", inf.existe and inf.nome == NOME and inf.vocacao == "druida" and inf.aparencia.raca == raca and inf.aparencia.cabelo == cabelo, inf)
	fim += 1


func _no_jogo() -> void:
	var hud := _hud()
	if hud == null:
		return
	var pl: Player = hud.player
	await get_tree().create_timer(1.5).timeout
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			Settings.auto[k] = false
	pl.immortal_t = 9999.0
	await _tecla(KEY_ESCAPE)
	var gm: GameMenu = hud.game_menu
	_ok("Esc abre o menu", gm.visible and Foco.prende())
	await _botao(JOY_BUTTON_START)
	_ok("Start fecha o menu", not gm.visible)
	await _quadros(4)
	await _botao(JOY_BUTTON_START)
	_ok("Start abre o menu", gm.visible)
	# nada do jogo reage com o menu aberto
	pl.hp = pl.max_hp * 0.5
	var mana := pl.mp
	var antes := pl.global_position
	var recargas := str(pl.cds)
	var pocoes := "%d %d" % [pl.hp_pot, pl.mp_pot]
	gm.abrir("missoes")
	for kc in [KEY_1, KEY_2, KEY_F1, KEY_C, KEY_SHIFT, KEY_W, KEY_A, KEY_S, KEY_D, KEY_T, KEY_SPACE]:
		if kc != KEY_SPACE:
			await _tecla(kc)
	await _tecla(KEY_Q)
	await _tecla(KEY_E)
	_ok("menu aberto: sem magia, poção, esquiva nem passo", pl.global_position.distance_to(antes) < 2.0 and str(pl.cds) == recargas and "%d %d" % [pl.hp_pot, pl.mp_pot] == pocoes and pl.mp >= mana - 0.01, [pl.global_position - antes, pl.cds, pl.hp_pot, pl.mp_pot])
	_ok("Q e E voltaram à mesma aba", gm.aba == "missoes", gm.aba)
	preload("res://scripts/ui/menu_rank.gd").de_mentira = preload("res://scripts/world/fotos_menu.gd").lista
	gm.abrir("mapa")
	for i in GameMenu.ABAS.size():
		var a := str(GameMenu.ABAS[i][0])
		_ok("RB chega na aba " + a, gm.aba == a, gm.aba)
		await _alcance("aba " + a)
		if i % 2 == 0:
			await _botao(JOY_BUTTON_RIGHT_SHOULDER)
		else:
			await _tecla(KEY_E)
	_ok("depois da última aba volta à primeira", gm.aba == "mapa", gm.aba)
	for par in [[KEY_I, "inventario"], [KEY_P, "personagem"], [KEY_J, "grupo"], [KEY_M, "mapa"]]:
		await _tecla(par[0])
		_ok("tecla pula para " + par[1], gm.aba == par[1], gm.aba)
	for s in ["graficos", "teclas", "conta"]:
		gm.abrir("ajustes")
		gm._secao(gm._ajustes, s)
		await _alcance("ajustes " + s)
	gm.abrir("sistema")
	gm._secao(gm._sistema, "diag")
	await _alcance("sistema diagnóstico")
	gm.abrir("mapa")
	await _botao(JOY_BUTTON_B)
	_ok("B fecha o menu", not gm.visible and hud.visible)
	# a bolsa rápida continua valendo
	await _tecla(KEY_I)
	_ok("I abre a bolsa", hud.panel.panel.visible)
	await _alcance("bolsa")
	await _tecla(KEY_ESCAPE)
	_ok("Esc fecha a bolsa sem abrir o menu", not hud.panel.panel.visible and not gm.visible)
	# Sistema: trocar de personagem
	await _sistema(gm, "Trocar de personagem", "Trocar")
	var volto := await _esperar(func(): return _titulo() != null and _titulo()._page != null and _titulo() != null and _tem(_titulo()._page, "Escolha o seu personagem"), 90.0)
	_ok("trocar abre a escolha de personagem", volto)
	if not volto:
		return
	await _quadros(6)
	_ok("a vaga do personagem está escolhida", str(Chars.info(_titulo()._vaga).nome) == NOME)
	await _botao(JOY_BUTTON_B)
	_ok("B volta à tela inicial", _tem(_titulo()._page, "JOGAR"))
	await _ate("JOGAR")
	await _botao(JOY_BUTTON_A)
	await _quadros(6)
	await _botao(JOY_BUTTON_A)
	_ok("entrou de novo pelo controle", await _esperar(func(): return _hud() != null and _hud() != hud and _hud().game_menu != null and _hud().game_menu.hud != null, 90.0))
	if _hud() == null:
		return
	await get_tree().create_timer(1.0).timeout
	await _botao(JOY_BUTTON_START)
	await _sistema(_hud().game_menu, "Tela inicial", "Ir para a tela inicial")
	_ok("Sistema leva à tela inicial", await _esperar(func(): return _titulo() != null and _titulo()._page != null and _tem(_titulo()._page, "JOGAR"), 90.0))
	await _quadros(6)
	_ok("chegou à tela inicial com Sair do jogo", _titulo() != null and _tem(_titulo()._page, "Sair do jogo"))
	fim += 1


## Abre Sistema com LB, desce até a opção, confere que Esc volta um nível e confirma.
func _sistema(gm: GameMenu, opcao: String, sim: String) -> void:
	if not gm.visible:
		await _botao(JOY_BUTTON_START)
	gm.abrir("mapa")
	await _botao(JOY_BUTTON_LEFT_SHOULDER)
	_ok("LB vai para Sistema", gm.aba == "sistema", gm.aba)
	_ok("Sistema tem as saídas", _tem(gm._raiz, "Voltar ao jogo") and _tem(gm._raiz, "Trocar de personagem") and _tem(gm._raiz, "Tela inicial") and _tem(gm._raiz, "Sair do jogo"))
	await _ate(opcao)
	await _tecla(KEY_ENTER)
	_ok(opcao + " pergunta antes", _onde() == sim, _onde())
	await _tecla(KEY_ESCAPE)
	_ok("Esc volta um nível em Sistema", gm.visible and _onde() == opcao, _onde())
	await _botao(JOY_BUTTON_A)
	await _botao(JOY_BUTTON_A)
