## Parte 5 de 5 de title_screen.gd: a tela inicial e o começo de tudo (title_screen_p1, title_conta, title_personagens e title_criar vêm antes).
class_name TitleScreen
extends "res://scripts/ui/title_criar.gd"

const Mostra := preload("res://scripts/ui/mostra.gd")


## Menu principal: botões embaixo do nome, à esquerda; à direita, a vitrine do que existe no jogo.
func _show_menu() -> void:
	_conta_volta = Callable()
	var tela := get_viewport().get_visible_rect().size
	var raiz := _limpar()
	if _abertura:
		_abertura.pagina(false)
	var larg := minf(tela.x * 0.36, 430.0)
	var topo := 40.0 + larg * 0.47
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	col.position = Vector2(34.0 + larg * 0.5 - 150.0, topo)
	col.custom_minimum_size = Vector2(300, 0)
	raiz.add_child(col)
	var itens := [["Conta" if not Conta.logado() else "Conta: %s" % Conta.usuario(), _show_conta], ["Top Rank", _show_rank], ["Atualizações", _show_updates], ["Wiki do jogo", _wiki]]
	if _abertura:
		itens.append(["Rever a abertura", _rever])
	itens.append(["Sair do jogo", func(): Conta.fechar_jogo()])
	# um embaixo do outro; em tela baixa os botões encolhem para o "Sair do jogo" caber
	var livre := tela.y - 38.0 - topo
	var alto := clampf(livre / (itens.size() + 1.5) - 6.0, 26.0, 42.0)
	col.add_theme_constant_override("separation", 6)
	var jogar := UiKit.botao("JOGAR", _abrir_personagens, 25 if alto > 38.0 else 21, true)
	jogar.custom_minimum_size = Vector2(300, alto * 1.48)
	col.add_child(jogar)
	for l in itens:
		var b := UiKit.botao(l[0], l[1], 16 if alto > 38.0 else 14)
		b.custom_minimum_size = Vector2(300, alto)
		b.clip_text = true
		col.add_child(b)
	var log := _log()
	if not log.is_empty():
		var v := _lbl("Versão %s · %s" % [log[0].get("versao", ""), log[0].get("titulo", "")], 13, UiKit.TITULO, false)
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_theme_constant_override("outline_size", 7)
		v.position = Vector2(20, tela.y - 30)
		raiz.add_child(v)
	var mo := Mostra.new()
	raiz.add_child(mo)
	mo.montar(Rect2(tela, Vector2.ZERO).grow_individual(tela.x * 0.27 + 22.0, 292.0, -22.0, -22.0))
	jogar.set_meta("foco_primeiro", true)
	Foco.janela(raiz, Callable(), {"prende": true})
	raiz.modulate.a = 0.0
	raiz.create_tween().tween_property(raiz, "modulate:a", 1.0, 0.5)


func _show_rank() -> void:
	var rank = preload("res://scripts/ui/top_rank.gd").new()
	rank.nome = Chars.nome
	if rank.nome != "":
		rank.vocacao = str(Chars.info(Chars.slot).get("vocacao", ""))
	add_child(rank)


func _rever() -> void:
	if _page:
		_page.queue_free()
		_page = null
	_abertura.rever()


func setup() -> void:
	layer = 10
	Settings.load_all()      # antes de tudo: gravar que a abertura passou, sem ter lido, apagava todas as opções
	Chars.migrate()
	if DisplayServer.get_name() == "headless":      # sem tela não há o que pintar
		_primeira()
		return
	_abertura = Abertura.new()
	add_child(_abertura)
	_abertura.montar(Settings.abertura_vista or abrir_em != "")
	if abrir_em != "":
		_primeira()
	_abertura.pronto.connect(func():
		if not Settings.abertura_vista:
			Settings.abertura_vista = true
			Settings.save()
		if _page == null:
			_show_menu())


## Primeira página: a tela inicial, ou direto onde o menu do jogo pediu.
func _primeira() -> void:
	var onde := abrir_em
	abrir_em = ""
	if onde == "personagens":
		sem_conta = sem_conta or not Conta.logado()
		_vaga = Chars.slot
		_abrir_personagens()
	elif onde == "sair_conta" and Conta.logado():
		_espera("Conta", "Guardando e saindo...")
		await Conta.guardar(Chars.slot)
		await Conta.soltar(Chars.slot)
		await _conta_sair()
	else:
		_show_menu()
