## Parte 3 de 5 de title_screen.gd: as 4 vagas, com o personagem grande e vivo, entrar no jogo e apagar.
extends "res://scripts/ui/title_conta.gd"

const Rank := preload("res://scripts/ui/menu_rank.gd")

var _vaga := 0
var _vagas := {}               # número -> cartão
var _palco: Control            # onde o personagem escolhido aparece
var _ficha: VBoxContainer
var _vai: Button
var _apaga_nome: LineEdit
var _apaga_botao: Button


func _show_create(_n: int, _antigo_ := false) -> void:
	pass


# ------------------------------------------------------------ vagas
func _show_slots() -> void:
	_conta_volta = Callable()
	var t := _tela("Escolha o seu personagem", Callable(self, "_show_menu"), "Jogar", _jogar)
	_vai = t.vai
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	(t.meio as Container).add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(330, 0)
	esq.alignment = BoxContainer.ALIGNMENT_CENTER
	esq.add_theme_constant_override("separation", 10)
	h.add_child(esq)
	_vagas.clear()
	for n in range(1, Chars.MAX + 1):
		var b := _cartao_da_vaga(n)
		esq.add_child(b)
		_vagas[n] = b
	_palco = Control.new()
	_palco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_palco)
	var dir := PanelContainer.new()
	dir.custom_minimum_size = Vector2(290, 0)
	dir.add_theme_stylebox_override("panel", UiKit.quadro(18.0))
	h.add_child(dir)
	_ficha = VBoxContainer.new()
	_ficha.add_theme_constant_override("separation", 8)
	dir.add_child(_ficha)
	if _vaga < 1 or _vaga > Chars.MAX or not Chars.info(_vaga).existe:
		_vaga = _mais_recente()
	_escolher_vaga(_vaga)
	Foco.focar.call_deferred(_vagas[_vaga])


## A vaga usada por último; sem nenhuma, a primeira.
func _mais_recente() -> int:
	var melhor := 1
	var quando := -1
	for n in range(1, Chars.MAX + 1):
		if Chars.info(n).existe:
			var q := int(FileAccess.get_modified_time(Chars.path(n)))
			if q > quando:
				quando = q
				melhor = n
	return melhor


func _classe_de(inf: Dictionary) -> String:
	return MageClass.display_name(inf.vocacao) if str(inf.vocacao) != "" else "Mago: escolha a classe"


func _cartao_da_vaga(n: int) -> Button:
	var inf := Chars.info(n)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 88)
	b.clip_contents = false
	b.pressed.connect(_apertar_vaga.bind(n))
	b.set_meta("foco_ao_pousar", _escolher_vaga.bind(n))
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["left", "right"]:
		m.add_theme_constant_override("margin_" + lado, 16)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 14)
	m.add_child(h)
	if not inf.existe:
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		var l := _lbl("Vaga livre  ·  criar personagem", 16, DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		return b
	h.add_child(Rank.Retrato.new().de(str(inf.vocacao), Vector2(58, 58)))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var nome := UiKit.title(str(inf.nome), 20)
	nome.clip_text = true
	v.add_child(nome)
	v.add_child(_lbl(_classe_de(inf), 14, UiKit.TEXTO, false))
	var nv := UiKit.title(str(inf.nivel), 24, Color.WHITE)
	nv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(nv)
	for l in [nome, nv]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _apertar_vaga(n: int) -> void:
	# no teclado e no controle a vaga já está escolhida quando o foco chega: confirmar é entrar
	if Foco.modo != "mouse" or not Chars.info(n).existe:
		_escolher_vaga(n)
		_jogar()
	else:
		_escolher_vaga(n)


func _escolher_vaga(n: int) -> void:
	_vaga = n
	for k in _vagas:
		for st in ["normal", "hover", "pressed"]:
			var c: StyleBox = UiKit.cartao(k == n, 8.0)
			if st == "hover" and k != n:
				c.set("tom", Color(1.5, 1.4, 1.9))
			_vagas[k].add_theme_stylebox_override(st, c)
	for c in _palco.get_children() + _ficha.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var inf := Chars.info(n)
	_vai.text = "Jogar" if inf.existe else "Criar personagem"
	if not inf.existe:
		_ficha.add_child(UiKit.title("Vaga %d" % n, 22))
		_ficha.add_child(UiKit.fio())
		_ficha.add_child(_lbl("Um novo mago espera por um nome. Escolha a raça, a classe e a aparência.", 15, DIM, false))
		_espaco(_ficha)
		_pe_da_ficha()
		return
	var bo: Control = Boneco.new()
	bo.escala = 3.3
	bo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_palco.add_child(bo)
	bo.mostrar(str(inf.classe), Chars.equip_ids(n), inf.aparencia)
	var nome := UiKit.title(str(inf.nome), 25)
	nome.clip_text = true
	_ficha.add_child(nome)
	_ficha.add_child(UiKit.fio())
	var raca := ""
	for r in Aparencia.opcoes("raca"):
		if str(r.id) == str(inf.aparencia.raca):
			raca = str(r.nome)
	for x in [["Classe", _classe_de(inf) if str(inf.vocacao) != "" else "Mago"], ["Raça", raca], ["Nível", str(inf.nivel)], ["Última vez", _quando(int(FileAccess.get_modified_time(Chars.path(n))))]]:
		var l := HBoxContainer.new()
		var a := _lbl(x[0], 15, DIM, false)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(a)
		var b := _lbl(x[1], 15, Color.WHITE, false)
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.add_child(b)
		_ficha.add_child(l)
	if str(inf.vocacao) == "":
		_ficha.add_child(_lbl("O Mago se dividiu em três classes. Ao entrar você escolhe a sua e fica com o nível, os itens e o ouro.", 13, UiKit.AVISO, false))
	_espaco(_ficha)
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 8)
	for par in [["« Girar", -1], ["Girar »", 1]]:
		var b := UiKit.button(par[0], func(): bo.girar(int(par[1])), 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 34
		g.add_child(b)
	_ficha.add_child(g)
	var ap := UiKit.button("Apagar personagem", func(): _show_apagar(n), 13)
	ap.custom_minimum_size.y = 34
	_ficha.add_child(ap)
	_pe_da_ficha()


func _pe_da_ficha() -> void:
	_ficha.add_child(UiKit.fio())
	var b := UiKit.button("Conta: " + Conta.usuario() if Conta.logado() else "Entrar numa conta", func():
		_conta_volta = Callable(self, "_show_slots")
		_show_conta(), 13)
	b.custom_minimum_size.y = 34
	b.clip_text = true
	_ficha.add_child(b)


func _quando(unix: int) -> String:
	if unix <= 0:
		return "nunca"
	var fuso := int(Time.get_time_zone_from_system().bias) * 60
	var d := Time.get_datetime_dict_from_unix_time(unix + fuso)
	var dia := (unix + fuso) / 86400
	var hoje := (int(Time.get_unix_time_from_system()) + fuso) / 86400
	var hora := "%02d:%02d" % [d.hour, d.minute]
	if dia == hoje:
		return "hoje, " + hora
	if dia == hoje - 1:
		return "ontem, " + hora
	return "%02d/%02d/%d" % [d.day, d.month, d.year]


func _jogar() -> void:
	if Chars.info(_vaga).existe:
		_play(_vaga)
	else:
		_show_create(_vaga)


# ------------------------------------------------------------ entrar no jogo
func _play(n: int) -> void:
	if Chars.info(n).vocacao == "":
		_show_create(n, true)      # Mago antigo: escolhe a classe antes de entrar
		return
	if Conta.logado():
		_espera(str(Chars.info(n).nome), "Preparando o personagem...")
		var r: Dictionary = await Conta.preparar(n)
		if not is_instance_valid(self):
			return
		if not r.get("ok", false) and not (str(r.get("erro", "")) == "Sem internet." and Chars.info(n).existe):
			_show_slots()
			_erro(str(r.get("erro", "Não abri o personagem.")))
			return
	Chars.use(n)
	chosen.emit(n)
	queue_free()


# ------------------------------------------------------------ apagar (só escrevendo o nome)
func _show_apagar(n: int) -> void:
	var nome := str(Chars.info(n).nome)
	var col := _nova_conta("Apagar personagem", Vector2(560, 310), Callable(self, "_show_slots"))
	col.add_child(_lbl("%s, nível %d, some para sempre com os itens e o ouro. Isto não tem volta." % [nome, int(Chars.info(n).nivel)], 15, UiKit.AVISO))
	_apaga_nome = _campo(col, "Para confirmar, escreva: " + nome, false, 24)
	_linha_msg(col)
	_espaco(col)
	_pe_conta(col, Callable(self, "_show_slots"), "Apagar", _delete.bind(n))
	_apaga_botao = _botao_ir
	_apaga_botao.disabled = true
	_apaga_nome.text_changed.connect(func(t: String): _apaga_botao.disabled = t.strip_edges().to_lower() != nome.to_lower())
	_apaga_nome.text_submitted.connect(func(_t):
		if not _apaga_botao.disabled:
			_delete(n))
	Foco.focar.call_deferred(_apaga_nome)


func _delete(n: int) -> void:
	if Conta.logado():
		_ocupar("Apagando...")
		var r: Dictionary = await Conta.apagar(n)
		if not is_instance_valid(self):
			return
		if not r.get("ok", false):
			_conta_erro(str(r.get("erro", "Não apaguei.")))
			return
	Chars.delete(n)
	_vaga = 0
	_show_slots()
