## Parte 2 de 2 de title_screen.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name TitleScreen
extends "res://scripts/ui/title_screen_p1.gd"

const Mostra := preload("res://scripts/ui/mostra.gd")

var _conta_u: LineEdit
var _conta_s: LineEdit
var _conta_s2: LineEdit
var _conta_msg: Label
var _conta_lembrar: CheckBox


## Menu principal: botões embaixo do nome, à esquerda; à direita, a vitrine do que existe no jogo.
func _show_menu() -> void:
	_confirm_del = -1
	if _page:
		_page.queue_free()
	var tela := get_viewport().get_visible_rect().size
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_page = raiz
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
		var v := _lbl("Versão %s · %s" % [log[0].get("versao", ""), log[0].get("titulo", "")], 13, Color(0.95, 0.8, 0.58), false)
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_theme_constant_override("outline_size", 7)
		v.position = Vector2(20, tela.y - 30)
		raiz.add_child(v)
	var mo := Mostra.new()
	raiz.add_child(mo)
	mo.montar(Rect2(tela, Vector2.ZERO).grow_individual(tela.x * 0.27 + 22.0, 292.0, -22.0, -22.0))
	raiz.modulate.a = 0.0
	raiz.create_tween().tween_property(raiz, "modulate:a", 1.0, 0.5)


func _show_rank() -> void:
	var rank = preload("res://scripts/ui/top_rank.gd").new()
	rank.nome = Chars.nome
	add_child(rank)


func _campo(dica: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = dica
	e.custom_minimum_size = Vector2(0, 42)
	e.add_theme_font_size_override("font_size", UiKit.fs(16))
	return e


func _show_conta() -> void:
	if Conta.logado():
		_show_conta_dentro()
	else:
		_show_conta_fora()


func _show_conta_fora() -> void:
	var col := _janela("Conta", Vector2(540, 480))
	col.add_child(_lbl("Com uma conta, o personagem abre em qualquer computador. Sem conta, o jogo continua só neste.", 14, DIM))
	_conta_u = _campo("usuário")
	col.add_child(_conta_u)
	_conta_s = _campo("senha")
	_conta_s.secret = true
	col.add_child(_conta_s)
	_conta_lembrar = CheckBox.new()
	_conta_lembrar.text = "Continuar conectado neste computador"
	_conta_lembrar.button_pressed = true
	_conta_lembrar.add_theme_font_size_override("font_size", UiKit.fs(14))
	_conta_lembrar.add_theme_color_override("font_color", GOLD)
	col.add_child(_conta_lembrar)
	_conta_msg = _lbl("", 14, Color(1, 0.55, 0.45))
	col.add_child(_conta_msg)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(_button("Entrar", _conta_entrar, true, 16))
	row.add_child(_button("Criar conta", _conta_criar, false, 16))
	col.add_child(_button("Esqueci a senha", _show_recuperar, false, 14))


func _show_conta_dentro() -> void:
	var col := _janela("Conta de %s" % Conta.usuario(), Vector2(540, 360))
	var est: String = str({"guardado": "Guardado no servidor.", "guardando": "Guardando...", "sem_internet": "Sem internet: o progresso fica neste computador até a rede voltar."}.get(Conta.estado(), ""))
	if est != "":
		col.add_child(_lbl(est, 14, DIM))
	col.add_child(_button("Trocar a senha", _show_trocar, false, 16))
	col.add_child(_button("Sair da conta", _conta_sair, false, 16))


func _conta_entrar() -> void:
	_conta_msg.text = "Entrando..."
	var r: Dictionary = await Conta.entrar(_conta_u.text, _conta_s.text, _conta_lembrar.button_pressed)
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		_conta_msg.text = str(r.get("erro", "Não entrei."))
		return
	_depois_da_conta(r)


func _conta_criar() -> void:
	_conta_msg.text = "Criando..."
	var r: Dictionary = await Conta.criar(_conta_u.text, _conta_s.text)
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		_conta_msg.text = str(r.get("erro", "Não criei."))
		return
	_show_codigo(str(r.get("recuperacao", "")))


func _conta_sair() -> void:
	await Conta.sair()
	Chars.migrate()
	if is_instance_valid(self):
		_show_menu()


## Com conta, traz primeiro do servidor os personagens mais novos (computador novo começa sem nenhum).
func _abrir_personagens() -> void:
	if not Conta.logado():
		_show_slots()
		return
	var col := _janela("Personagens", Vector2(420, 160))
	col.add_child(_lbl("Buscando na conta de %s..." % Conta.usuario(), 15, DIM))
	var r: Dictionary = await Conta.sincronizar()
	if not is_instance_valid(self):
		return
	if Conta.venceu:
		_show_conta_fora()
		_conta_msg.text = "Entre de novo na conta."
		return
	_show_slots()
	if not r.get("ok", false):
		_erro("Sem falar com o servidor: estes são os personagens guardados neste computador.")


func _depois_da_conta(r: Dictionary) -> void:
	Chars.migrate()
	var lista: Array = r.get("personagens", [])
	if Conta.vazia(lista) and Conta.tem_local():
		_show_importar()
	else:
		_abrir_personagens()


func _show_codigo(codigo: String, volta := {}) -> void:
	var col := _janela("Anote este código", Vector2(560, 340))
	col.add_child(_lbl("Ele troca a senha se você esquecer. Não aparece de novo.", 15, DIM))
	col.add_child(_lbl(codigo, 22, GOLD))
	col.add_child(_button("Anotei", func(): _depois_da_conta(volta), true, 16))


func _show_importar() -> void:
	var col := _janela("Personagens deste computador", Vector2(580, 320))
	col.add_child(_lbl("Levar os personagens daqui para a conta? Eles passam a abrir em qualquer computador com o seu usuário, e uma cópia fica guardada aqui.", 15, DIM))
	_conta_msg = _lbl("", 14, Color(1, 0.55, 0.45))
	col.add_child(_conta_msg)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(_button("Levar", _importar, true, 16))
	row.add_child(_button("Agora não", _show_slots, false, 16))


func _importar() -> void:
	_conta_msg.text = "Levando..."
	var r: Dictionary = await Conta.importar_deste_computador()
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		_conta_msg.text = str(r.get("erro", "Não levou."))
		return
	_show_slots()
	if not r.get("trocados", []).is_empty():
		_erro("Nome repetido: " + ", ".join(r.trocados) + ".")


func _show_recuperar() -> void:
	var col := _janela("Nova senha", Vector2(540, 420))
	col.add_child(_lbl("Usuário, o código que você anotou e a senha nova.", 14, DIM))
	_conta_u = _campo("usuário")
	col.add_child(_conta_u)
	_conta_s = _campo("código")
	col.add_child(_conta_s)
	_conta_s2 = _campo("senha nova")
	_conta_s2.secret = true
	col.add_child(_conta_s2)
	_conta_msg = _lbl("", 14, Color(1, 0.55, 0.45))
	col.add_child(_conta_msg)
	col.add_child(_button("Trocar e entrar", _recuperar, true, 16))


func _recuperar() -> void:
	_conta_msg.text = "Trocando..."
	var r: Dictionary = await Conta.recuperar(_conta_u.text, _conta_s.text, _conta_s2.text)
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		_conta_msg.text = str(r.get("erro", "Não troquei."))
		return
	_show_codigo(str(r.get("recuperacao", "")), r)


func _show_trocar() -> void:
	var col := _janela("Trocar a senha", Vector2(540, 380))
	_conta_s = _campo("senha atual")
	_conta_s.secret = true
	col.add_child(_conta_s)
	_conta_s2 = _campo("senha nova")
	_conta_s2.secret = true
	col.add_child(_conta_s2)
	_conta_msg = _lbl("", 14, Color(1, 0.55, 0.45))
	col.add_child(_conta_msg)
	col.add_child(_button("Trocar", _trocar_senha, true, 16))


func _trocar_senha() -> void:
	_conta_msg.text = "Trocando..."
	var r: Dictionary = await Conta.trocar_senha(_conta_s.text, _conta_s2.text)
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		_conta_msg.text = str(r.get("erro", "Não troquei."))
		return
	_show_conta_dentro()


func _rever() -> void:
	if _page:
		_page.queue_free()
		_page = null
	_abertura.rever()


func setup() -> void:
	layer = 10
	Chars.migrate()
	if DisplayServer.get_name() == "headless":      # sem tela não há o que pintar
		_show_menu()
		return
	_abertura = Abertura.new()
	add_child(_abertura)
	_abertura.montar(Settings.abertura_vista)
	_abertura.pronto.connect(func():
		if not Settings.abertura_vista:
			Settings.abertura_vista = true
			Settings.save()
		if _page == null:
			_show_menu())
