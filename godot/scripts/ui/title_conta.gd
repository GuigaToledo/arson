## Parte 2 de 5 de title_screen.gd: conta (entrar, criar, código de recuperação, trocar a senha, levar personagens).
extends "res://scripts/ui/title_screen_p1.gd"

var _conta_u: LineEdit
var _conta_s: LineEdit
var _conta_s2: LineEdit
var _conta_msg: Label
var _conta_lembrar: CheckBox
var _botao_ir: Button
var _erros := {}               # campo -> linha de erro embaixo dele
var _travar: Array = []
var _caps: Label
## Para onde o Voltar das telas de conta leva: a tela inicial ou a escolha de personagem.
var _conta_volta := Callable()


func _volta_da_conta() -> Callable:
	return _conta_volta if _conta_volta.is_valid() else Callable(self, "_show_menu")


func _show_conta() -> void:
	if Conta.logado():
		_show_conta_dentro()
	else:
		_show_conta_fora()


## Campo com a linha de erro embaixo; senha ganha o botão de ver.
func _campo(col: Container, nome: String, senha := false, maximo := 24) -> LineEdit:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.add_child(_lbl(nome, 14, DIM, false))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	var e := UiKit.campo("", 17, maximo)
	e.custom_minimum_size = Vector2(0, 36)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.secret = senha
	h.add_child(e)
	if senha:
		var olho := UiKit.button("Ver", Callable(), 13)
		olho.custom_minimum_size = Vector2(74, 36)
		olho.pressed.connect(func():
			e.secret = not e.secret
			olho.text = "Ver" if e.secret else "Esconder")
		h.add_child(olho)
	var erro := _lbl("", 13, UiKit.RUIM, false)
	erro.visible = false
	v.add_child(erro)
	col.add_child(v)
	_erros[e] = erro
	e.text_changed.connect(func(_t): erro.visible = false)
	return e


func _nova_conta(titulo: String, lado: Vector2, voltar := Callable()) -> VBoxContainer:
	_erros.clear()
	_travar.clear()
	var col := _janela(titulo, lado, voltar if voltar.is_valid() else _volta_da_conta())
	_caps = null
	return col


func _linha_msg(col: Container) -> void:
	_caps = _lbl("Caps Lock está ligado.", 13, UiKit.AVISO)
	_caps.visible = false
	col.add_child(_caps)
	_conta_msg = _lbl("", 14, UiKit.RUIM)
	_conta_msg.custom_minimum_size = Vector2(0, 18)
	col.add_child(_conta_msg)


## Voltar e a ação principal, lado a lado.
func _pe_conta(col: Container, voltar: Callable, texto: String, cb: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var a := _button("Voltar", voltar, false, 16)
	_botao_ir = _button(texto, cb, true, 16)
	for b in [a, _botao_ir]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
		_travar.append(b)
	col.add_child(h)


## Trava os botões enquanto o servidor responde.
func _ocupar(texto: String) -> void:
	for b in _travar:
		if is_instance_valid(b):
			b.disabled = texto != ""
	_conta_msg.add_theme_color_override("font_color", DIM)
	_conta_msg.text = texto


## Erro curto: embaixo do campo a que ele se refere, ou no pé da janela.
func _conta_erro(texto: String, campo: LineEdit = null) -> void:
	_ocupar("")
	if texto == "":
		texto = "Não deu certo. Tente de novo."
	if campo != null and _erros.has(campo) and is_instance_valid(_erros[campo]):
		_erros[campo].text = texto
		_erros[campo].visible = true
		Foco.focar(campo)
		return
	_conta_msg.add_theme_color_override("font_color", UiKit.RUIM)
	_conta_msg.text = texto


## Sem aviso do sistema: letra maiúscula sem Shift (ou minúscula com Shift) é Caps Lock ligado.
func _input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or _caps == null or not is_instance_valid(_caps):
		return
	if k.keycode == KEY_CAPSLOCK:
		_caps.visible = false
		return
	var c := char(k.unicode) if k.unicode > 32 else ""
	if c == "" or c.to_upper() == c.to_lower():
		return
	_caps.visible = (c == c.to_upper()) != k.shift_pressed


# ------------------------------------------------------------ entrar e criar
func _show_conta_fora(modo := "entrar") -> void:
	var criar := modo == "criar"
	var col := _nova_conta("Conta", Vector2(560, 500 if criar else 470))
	col.add_child(UiKit.abas([["entrar", "Entrar"], ["criar", "Criar conta"]], modo, _show_conta_fora))
	col.add_child(_lbl("Escolha um usuário e uma senha. Seus personagens passam a abrir em qualquer computador." if criar else "Com a conta, seus personagens abrem em qualquer computador.", 14, DIM))
	_conta_u = _campo(col, "Usuário")
	_conta_s = _campo(col, "Senha", true, 72)
	_conta_s2 = _campo(col, "Senha de novo", true, 72) if criar else null
	var acao := _conta_criar if criar else _conta_entrar
	for e in [_conta_u, _conta_s, _conta_s2]:
		if e != null:
			e.text_submitted.connect(func(_t): _seguir(e, acao))
	_conta_lembrar = CheckBox.new()
	_conta_lembrar.text = "Continuar conectado neste computador"
	_conta_lembrar.button_pressed = true
	_conta_lembrar.focus_mode = Control.FOCUS_NONE
	_conta_lembrar.add_theme_font_size_override("font_size", UiKit.fs(14))
	_conta_lembrar.visible = not criar
	col.add_child(_conta_lembrar)
	_linha_msg(col)
	_espaco(col)
	_pe_conta(col, _volta_da_conta(), "Criar conta" if criar else "Entrar", acao)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := []
	if not criar:
		l.append(["Esqueci a senha", _show_recuperar])
	l.append(["Jogar sem conta", _jogar_sem_conta])
	for x in l:
		var b := UiKit.button(x[0], x[1], 14)
		b.custom_minimum_size = Vector2(0, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
		_travar.append(b)
	col.add_child(h)
	Foco.focar.call_deferred(_conta_u)


## Enter num campo: passa para o próximo vazio ou confirma.
func _seguir(de: LineEdit, acao: Callable) -> void:
	var l := [_conta_u, _conta_s, _conta_s2].filter(func(e): return e != null and is_instance_valid(e))
	var i := l.find(de)
	if i >= 0 and i < l.size() - 1:
		Foco.focar(l[i + 1])
	elif _botao_ir != null and not _botao_ir.disabled:
		acao.call()


func _jogar_sem_conta() -> void:
	sem_conta = true
	_show_slots()


func _conferir(criando: bool) -> bool:
	var e := Conta.conferir_usuario(_conta_u.text)
	if e != "":
		_conta_erro(e, _conta_u)
		return false
	e = Conta.conferir_senha(_conta_u.text, _conta_s.text) if criando else ("Escreva a senha." if _conta_s.text == "" else "")
	if e != "":
		_conta_erro(e, _conta_s)
		return false
	if criando and _conta_s2 != null and _conta_s2.text != _conta_s.text:
		_conta_erro("As duas senhas estão diferentes.", _conta_s2)
		return false
	return true


func _conta_entrar() -> void:
	if not _conferir(false):
		return
	_ocupar("Entrando...")
	var r: Dictionary = await Conta.entrar(_conta_u.text, _conta_s.text, _conta_lembrar.button_pressed)
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		_conta_erro(str(r.get("erro", "Não entrei.")))
		return
	_depois_da_conta(r)


func _conta_criar() -> void:
	if not _conferir(true):
		return
	_ocupar("Criando a conta...")
	var r: Dictionary = await Conta.criar(_conta_u.text, _conta_s.text)
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		var e := str(r.get("erro", "Não criei."))
		_conta_erro(e, _conta_u if e.to_lower().contains("usuário") else null)
		return
	_show_codigo(str(r.get("recuperacao", "")))


## Com conta, traz primeiro do servidor os personagens mais novos (computador novo começa sem nenhum).
func _abrir_personagens() -> void:
	_conta_volta = Callable()
	if not Conta.logado():
		if sem_conta:
			_show_slots()
		else:
			_show_conta_fora()
		return
	_espera("Personagens", "Buscando na conta de %s..." % Conta.usuario())
	var r: Dictionary = await Conta.sincronizar()
	if not is_instance_valid(self):
		return
	if Conta.venceu:
		_show_conta_fora()
		_conta_erro("Entre de novo na conta.")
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


# ------------------------------------------------------------ dentro da conta
func _show_conta_dentro() -> void:
	var col := _nova_conta("Conta de %s" % Conta.usuario(), Vector2(540, 330))
	var est: String = str({"guardado": "Guardado no servidor.", "guardando": "Guardando...", "sem_internet": "Sem internet: o progresso fica neste computador até a rede voltar."}.get(Conta.estado(), ""))
	_conta_msg = _lbl(est, 14, DIM)
	col.add_child(_conta_msg)
	_espaco(col)
	for x in [["Trocar a senha", _show_trocar], ["Sair da conta", _conta_sair]]:
		var b := _button(x[0], x[1], false, 16)
		col.add_child(b)
		_travar.append(b)
	_espaco(col)
	var volta := _button("Voltar", _volta_da_conta(), false, 16)
	col.add_child(volta)
	_travar.append(volta)


func _conta_sair() -> void:
	_espera("Conta", "Guardando e saindo...")
	await Conta.sair()
	Chars.migrate()
	sem_conta = false
	_conta_volta = Callable()
	if is_instance_valid(self):
		_show_menu()


func _show_codigo(codigo: String, volta := {}) -> void:
	var col := _nova_conta("Anote este código", Vector2(580, 280), func(): _depois_da_conta(volta))
	col.add_child(_lbl("Ele troca a senha se você esquecer. Não aparece de novo.", 15, DIM))
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", UiKit.pergaminho(20.0))
	var l := UiKit.title(codigo, 26, UiKit.MOEDA)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.add_child(l)
	col.add_child(q)
	_espaco(col)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var cp := _button("Copiar", Callable(), false, 16)
	cp.pressed.connect(func():
		DisplayServer.clipboard_set(codigo)
		cp.text = "Copiado")
	for b in [cp, _button("Já anotei", func(): _depois_da_conta(volta), true, 16)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	col.add_child(h)


func _show_importar() -> void:
	var col := _nova_conta("Personagens deste computador", Vector2(600, 260), Callable(self, "_show_slots"))
	col.add_child(_lbl("Levar os personagens daqui para a conta? Eles passam a abrir em qualquer computador com o seu usuário, e uma cópia fica guardada aqui.", 15, UiKit.TEXTO))
	_linha_msg(col)
	_espaco(col)
	_pe_conta(col, Callable(self, "_show_slots"), "Levar", _importar)
	(_travar[0] as Button).text = "Agora não"


func _importar() -> void:
	_ocupar("Levando...")
	var r: Dictionary = await Conta.importar_deste_computador()
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		_conta_erro(str(r.get("erro", "Não levou.")))
		return
	_show_slots()
	if not r.get("trocados", []).is_empty():
		_erro("Nome repetido: " + ", ".join(r.trocados) + ".")


# ------------------------------------------------------------ senha
func _show_recuperar() -> void:
	var col := _nova_conta("Esqueci a senha", Vector2(560, 440), _show_conta_fora)
	col.add_child(_lbl("Escreva o código que você anotou ao criar a conta e uma senha nova.", 14, DIM))
	_conta_u = _campo(col, "Usuário")
	_conta_s = _campo(col, "Código", false, 40)
	_conta_s2 = _campo(col, "Senha nova", true, 72)
	for e in [_conta_u, _conta_s, _conta_s2]:
		e.text_submitted.connect(func(_t): _seguir(e, _recuperar))
	_linha_msg(col)
	_espaco(col)
	_pe_conta(col, _show_conta_fora, "Trocar e entrar", _recuperar)
	Foco.focar.call_deferred(_conta_u)


func _recuperar() -> void:
	var e := Conta.conferir_usuario(_conta_u.text)
	if e != "":
		_conta_erro(e, _conta_u)
		return
	if _conta_s.text.strip_edges() == "":
		_conta_erro("Escreva o código.", _conta_s)
		return
	e = Conta.conferir_senha(_conta_u.text, _conta_s2.text)
	if e != "":
		_conta_erro(e, _conta_s2)
		return
	_ocupar("Trocando...")
	var r: Dictionary = await Conta.recuperar(_conta_u.text, _conta_s.text, _conta_s2.text)
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		_conta_erro(str(r.get("erro", "Não troquei.")))
		return
	_show_codigo(str(r.get("recuperacao", "")), r)


func _show_trocar() -> void:
	var col := _nova_conta("Trocar a senha", Vector2(540, 380), _show_conta_dentro)
	_conta_u = null
	_conta_s = _campo(col, "Senha de agora", true, 72)
	_conta_s2 = _campo(col, "Senha nova", true, 72)
	for e in [_conta_s, _conta_s2]:
		e.text_submitted.connect(func(_t): _seguir(e, _trocar_senha))
	_linha_msg(col)
	_espaco(col)
	_pe_conta(col, _show_conta_dentro, "Trocar", _trocar_senha)
	Foco.focar.call_deferred(_conta_s)


func _trocar_senha() -> void:
	if _conta_s.text == "":
		_conta_erro("Escreva a senha de agora.", _conta_s)
		return
	var e := Conta.conferir_senha(Conta.usuario(), _conta_s2.text)
	if e != "":
		_conta_erro(e, _conta_s2)
		return
	_ocupar("Trocando...")
	var r: Dictionary = await Conta.trocar_senha(_conta_s.text, _conta_s2.text)
	if not is_instance_valid(self):
		return
	if not r.get("ok", false):
		_conta_erro(str(r.get("erro", "Não troquei.")))
		return
	_show_conta_dentro()
	_conta_msg.text = "Senha trocada."
	_conta_msg.add_theme_color_override("font_color", UiKit.BOM)
