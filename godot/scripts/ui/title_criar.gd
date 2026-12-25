## Parte 4 de 5 de title_screen.gd: criar personagem em etapas (raça, classe, aparência, nome). Voltar guarda as escolhas.
extends "res://scripts/ui/title_personagens.gd"

const ETAPAS := [["raca", "Raça"], ["classe", "Classe"], ["aparencia", "Aparência"], ["nome", "Nome"]]
const CAMPOS_NOMES := {"pele": "Pele", "cabelo": "Cabelo", "cor_cabelo": "Cor do cabelo", "barba": "Barba", "olhos": "Olhos"}

var selected := "arcanista"
## Mago antigo escolhendo a classe (a vaga já tem personagem).
var _antigo := false
var _slot_new := 1
var _etapa := "raca"
## O que já foi escolhido; continua aqui ao voltar uma etapa ou até a escolha de personagem.
var _novo := {}
var _cards := {}
var _name: LineEdit
var _desc: Label
var _livre_l: Label
var _bo: Control
var _criando := false
var _consulta := 0


func _show_create(n: int, antigo := false) -> void:
	_antigo = antigo
	_slot_new = n
	_criando = false
	if _novo.is_empty():
		_novo = {"aparencia": Aparencia.padrao(), "nome": ""}
	_ir_etapa("classe" if antigo else "raca")


func _indice_etapa() -> int:
	for i in ETAPAS.size():
		if str(ETAPAS[i][0]) == _etapa:
			return i
	return 0


func _passo(s: int) -> void:
	if _antigo:
		if s > 0:
			_create()
		else:
			_show_slots()
		return
	var i := _indice_etapa() + s
	if i < 0:
		_show_slots()
	elif i >= ETAPAS.size():
		_create()
	else:
		_ir_etapa(str(ETAPAS[i][0]))


## Q / LB e E / RB andam entre as etapas, sem criar nem sair.
func _etapa_vizinha(s: int) -> void:
	var i := _indice_etapa() + s
	if not _antigo and i >= 0 and i < ETAPAS.size():
		_ir_etapa(str(ETAPAS[i][0]))


func _ir_etapa(e: String) -> void:
	_etapa = e
	_consulta += 1
	_cards.clear()
	_desc = null
	var titulo: String = {"raca": "Escolha a raça", "classe": "Escolha a classe", "aparencia": "Aparência", "nome": "Dê um nome"}[e]
	if _antigo:
		titulo = "%s, escolha a sua classe" % Chars.info(_slot_new).nome
	var dicas := DICAS.duplicate()
	if not _antigo:
		dicas.insert(2, ["Q|E", "Etapa", "LB|RB"])
	var t := _tela(titulo, _passo.bind(-1), "Confirmar e entrar" if _antigo else ("Criar e entrar" if e == "nome" else "Avançar"), _passo.bind(1), _etapa_vizinha, dicas)
	_vai = t.vai
	if not _antigo:
		(t.topo as Container).add_child(_trilha())
	var meio: Container = t.meio
	match e:
		"raca": _etapa_raca(meio)
		"classe": _etapa_classe(meio)
		"aparencia": _etapa_aparencia(meio)
		"nome": _etapa_nome(meio)


## Onde a pessoa está: as etapas já feitas ficam claras e dá para voltar nelas.
func _trilha() -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	h.set_meta("foco_pula", true)
	var agora := _indice_etapa()
	for i in ETAPAS.size():
		var b := UiKit.aba_botao("%d. %s" % [i + 1, ETAPAS[i][1]], _ir_etapa.bind(str(ETAPAS[i][0])), i == agora, 14)
		b.custom_minimum_size = Vector2(170, 32)
		if i < agora:
			b.add_theme_color_override("font_color", UiKit.TITULO)
		h.add_child(b)
	return h


## Personagem grande, com os botões de girar embaixo.
func _palco_novo(onde: Container, larg := 340.0) -> void:
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(larg, 0)
	v.add_theme_constant_override("separation", 6)
	onde.add_child(v)
	_bo = Boneco.new()
	_bo.escala = 3.3
	_bo.sem_cabeca = true
	_bo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_bo)
	_bo.mostrar(str(Pilares.VOCACOES[selected].kit), {}, _novo.aparencia)
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 8)
	for par in [["« Girar", -1], ["Girar »", 1]]:
		var b := UiKit.button(par[0], func(): _bo.girar(int(par[1])), 14)
		b.custom_minimum_size = Vector2(120, 34)
		g.add_child(b)
	v.add_child(g)


func _vestir_cartao(b: Button, aceso: bool) -> void:
	for st in ["normal", "hover", "pressed"]:
		var c: StyleBox = UiKit.cartao(aceso, 14.0)
		if st == "hover" and not aceso:
			c.set("tom", Color(1.5, 1.4, 1.9))
		b.add_theme_stylebox_override(st, c)


## Cartão que é um botão: título e texto dentro. Escolher de novo o que já está escolhido avança.
func _cartao(chave: String, escolher: Callable) -> Array:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.set_meta("foco_ao_pousar", escolher.bind(chave))
	b.pressed.connect(func():
		escolher.call(chave)
		if Foco.modo != "mouse":
			_passo(1))
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, 14)
	b.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	m.add_child(v)
	_cards[chave] = b
	return [b, v]


# ------------------------------------------------------------ 1. raça
func _etapa_raca(meio: Container) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	meio.add_child(h)
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	h.add_child(g)
	for r in Aparencia.opcoes("raca"):
		var c := _cartao(str(r.id), _escolher_raca)
		g.add_child(c[0])
		var v: VBoxContainer = c[1]
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var t := UiKit.title(str(r.nome), 21)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(t)
		v.add_child(_lbl(str(r.get("desc", "")), 14, DIM, false))
	_palco_novo(h)
	_escolher_raca(str(_novo.aparencia.raca))
	Foco.focar.call_deferred(_cards[str(_novo.aparencia.raca)])


func _escolher_raca(id: String) -> void:
	_novo.aparencia.raca = id
	_novo.aparencia.merge(Aparencia.valida(_novo.aparencia), true)      # a pele depende da raça
	for k in _cards:
		_vestir_cartao(_cards[k], k == id)
	if _bo != null and is_instance_valid(_bo):
		_bo.vestir(_novo.aparencia)


# ------------------------------------------------------------ 2. classe
func _etapa_classe(meio: Container) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	meio.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	for c in MageClass.CRIAVEIS:
		h.add_child(_class_card(c))
	_desc = _lbl("", 14, DIM)
	v.add_child(_desc)
	_select(selected)
	Foco.focar.call_deferred(_cards[selected])


func _class_card(c: String) -> Control:
	var d: Dictionary = Pilares.VOCACOES[c]
	var par := _cartao(c, _select)
	var v: VBoxContainer = par[1]
	var av: Control = Heroi.new().carregar("res://assets/abertura/%s.webp" % ARTES[c], 8, 1, 0, 5.0)
	av.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(av)
	var t := UiKit.title(str(d.nome), 24, (d.cor as Color).lightened(0.25))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	v.add_child(_lbl(str(d.elementos) + ("  ·  em teste" if d.get("teste", false) else ""), 14, UiKit.TEXTO))
	var ds := _lbl(str(d.desc), 13, DIM)
	ds.custom_minimum_size = Vector2(0, 52)
	v.add_child(ds)
	return par[0]


func _select(c: String) -> void:
	selected = c
	for k in _cards:
		_vestir_cartao(_cards[k], k == c)
		_cards[k].modulate = Color.WHITE if k == c else Color(0.72, 0.72, 0.80)
	if _desc != null and is_instance_valid(_desc):
		_desc.text = "Você fica com o nível, os itens e o ouro. Os níveis dos elementos da outra classe ficam guardados. A escolha é definitiva." if _antigo else "Cada magia que você usa treina o próprio elemento. Monte a barra com as magias do seu Grimório."


# ------------------------------------------------------------ 3. aparência
func _etapa_aparencia(meio: Container) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	meio.add_child(h)
	_palco_novo(h, 400.0)
	var q := PanelContainer.new()
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.add_theme_stylebox_override("panel", UiKit.quadro(18.0))
	h.add_child(q)
	var rolo := ScrollContainer.new()
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	q.add_child(rolo)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 9)
	rolo.add_child(v)
	for campo in CAMPOS_NOMES:
		_linha_de_opcoes(v, campo)
	# "elmo" chega com o ramo da aparência: a caixa aparece sozinha quando o campo existir
	if Aparencia.padrao().has("elmo"):
		var ck := CheckBox.new()
		ck.text = "Mostrar o elmo por cima do cabelo"
		ck.focus_mode = Control.FOCUS_NONE
		ck.button_pressed = bool(_novo.aparencia.get("elmo", true))
		ck.toggled.connect(func(on):
			_novo.aparencia["elmo"] = on
			_bo.vestir(_novo.aparencia))
		v.add_child(ck)
	var s := UiKit.button("Sortear", _sortear, 14)
	s.custom_minimum_size = Vector2(150, 34)
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(s)


## Uma característica: nome, o que está escolhido e todas as opções à vista (cor = amostra, resto = palavra).
func _linha_de_opcoes(onde: Container, campo: String) -> void:
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 10)
	var t := UiKit.title(CAMPOS_NOMES[campo], 17)
	cab.add_child(t)
	var qual := _lbl("", 14, DIM, false)
	qual.autowrap_mode = TextServer.AUTOWRAP_OFF
	qual.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(qual)
	onde.add_child(cab)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 7)
	f.add_theme_constant_override("v_separation", 7)
	onde.add_child(f)
	var botoes := {}
	var pintar := func():
		for id in botoes:
			var meu := str(_novo.aparencia[campo]) == str(id)
			var b: Button = botoes[id][0]
			var o: Dictionary = botoes[id][1]
			if meu:
				qual.text = str(o.nome) if o.has("cor") else ""
			if not o.has("cor"):
				UiKit.vestir_botao(b, 14, false, meu, 8)
				continue
			for st in ["normal", "hover", "pressed"]:
				var sb := UiKit.inner(o.cor, Color.WHITE if meu else (UiKit.ARCANO_LUZ if st == "hover" else UiKit.FIO), 6, 0)
				sb.set_border_width_all(3 if meu else 1)
				b.add_theme_stylebox_override(st, sb)
	for o in Aparencia.opcoes(campo, str(_novo.aparencia.raca)):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(38, 32) if o.has("cor") else Vector2(92, 32)
		b.tooltip_text = str(o.nome) if o.has("cor") else ""
		b.text = "" if o.has("cor") else str(o.nome)
		var id := str(o.id)
		b.pressed.connect(func():
			_novo.aparencia[campo] = id
			_bo.vestir(_novo.aparencia)
			pintar.call())
		f.add_child(b)
		botoes[id] = [b, o]
		if campo == "pele" and str(_novo.aparencia[campo]) == id:
			b.set_meta("foco_primeiro", true)
	pintar.call()


func _sortear() -> void:
	for campo in CAMPOS_NOMES:
		var l := Aparencia.opcoes(campo, str(_novo.aparencia.raca))
		if not l.is_empty():
			_novo.aparencia[campo] = str(l.pick_random().id)
	var virado: int = _bo.lado
	_ir_etapa("aparencia")
	_bo.lado = virado


# ------------------------------------------------------------ 4. nome
func _etapa_nome(meio: Container) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	meio.add_child(h)
	_palco_novo(h, 400.0)
	var q := PanelContainer.new()
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	q.add_theme_stylebox_override("panel", UiKit.quadro(26.0))
	h.add_child(q)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	q.add_child(v)
	v.add_child(UiKit.title("Como o mundo vai chamar você?", 20))
	_name = UiKit.campo("Nome do personagem", 21, 16)
	_name.custom_minimum_size = Vector2(0, 46)
	_name.text = str(_novo.nome)
	_name.text_submitted.connect(func(_t): _create())
	_name.text_changed.connect(_mudou_nome)
	v.add_child(_name)
	_livre_l = _lbl("Até 16 letras. O nome é só seu: ninguém mais pode usar.", 14, DIM, false)
	_livre_l.custom_minimum_size = Vector2(0, 20)
	v.add_child(_livre_l)
	v.add_child(UiKit.fio())
	var a: Dictionary = _novo.aparencia
	var nome_de := func(campo: String) -> String:
		for o in Aparencia.opcoes(campo, str(a.raca)):
			if str(o.id) == str(a[campo]):
				return str(o.nome)
		return ""
	for x in [["Raça", nome_de.call("raca")], ["Classe", str(Pilares.VOCACOES[selected].nome)], ["Cabelo", "%s, %s" % [nome_de.call("cabelo"), str(nome_de.call("cor_cabelo")).to_lower()]], ["Barba", nome_de.call("barba")]]:
		var l := HBoxContainer.new()
		var e := _lbl(x[0], 15, DIM, false)
		e.custom_minimum_size = Vector2(110, 0)
		l.add_child(e)
		var d := _lbl(str(x[1]), 15, UiKit.TEXTO, false)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(d)
		v.add_child(l)
	Foco.focar.call_deferred(_name)
	if str(_novo.nome) != "":
		_mudou_nome(str(_novo.nome))


func _dizer_nome(t: String, cor: Color) -> void:
	if _livre_l != null and is_instance_valid(_livre_l):
		_livre_l.text = t
		_livre_l.add_theme_color_override("font_color", cor)


## Meio segundo parado: pergunta ao servidor se o nome está livre.
func _mudou_nome(t: String) -> void:
	_novo.nome = t
	_consulta += 1
	var este := _consulta
	if t.strip_edges() == "":
		_dizer_nome("Até 16 letras. O nome é só seu: ninguém mais pode usar.", DIM)
		return
	var erro := Conta.conferir_nome(t)
	if erro == "" and _ja_tenho(t):
		erro = "Você já tem um personagem com esse nome."
	if erro != "":
		_dizer_nome(erro, UiKit.RUIM)
		return
	_dizer_nome("Conferindo...", DIM)
	await get_tree().create_timer(0.5).timeout
	if not is_instance_valid(self) or este != _consulta:
		return
	var r: Dictionary = await Conta.nome_livre(t.strip_edges())
	if not is_instance_valid(self) or este != _consulta:
		return
	if not r.get("ok", false):
		_dizer_nome("Sem internet para conferir o nome agora." if Conta.logado() else "Este personagem fica só neste computador.", DIM)
	elif r.get("livre", false):
		_dizer_nome("Nome livre", UiKit.BOM)
	else:
		_dizer_nome(str(r.erro) if str(r.get("erro", "")) != "" else "Esse nome já tem dono", UiKit.RUIM)


func _ja_tenho(nm: String) -> bool:
	for i in range(1, Chars.MAX + 1):
		if i != _slot_new and Chars.info(i).existe and str(Chars.info(i).nome).to_lower() == nm.strip_edges().to_lower():
			return true
	return false


# ------------------------------------------------------------ criar
func _travar_criar(on: bool) -> void:
	_criando = on
	if _vai != null and is_instance_valid(_vai):
		_vai.disabled = on


func _create() -> void:
	if _antigo:
		if Chars.escolher_vocacao(_slot_new, selected):
			_play(_slot_new)
		else:
			_erro("Não consegui salvar a escolha. Tente de novo.")
		return
	if _criando:
		return
	var nm := _name.text.strip_edges().substr(0, 16)
	var erro := Conta.conferir_nome(nm)
	if erro == "" and _ja_tenho(nm):
		erro = "Você já tem um personagem com esse nome."
	if erro != "":
		_dizer_nome(erro, UiKit.RUIM)
		Foco.focar(_name)
		return
	_consulta += 1
	_travar_criar(true)
	_dizer_nome("Conferindo o nome...", DIM)
	var livre: Dictionary = await Conta.nome_livre(nm)
	if not is_instance_valid(self):
		return
	_travar_criar(false)
	if livre.get("ok", false) and not livre.get("livre", false):
		_dizer_nome(str(livre.erro) if str(livre.get("erro", "")) != "" else "Esse nome já tem dono", UiKit.RUIM)
		return
	if Conta.logado() and not livre.get("ok", false):
		_dizer_nome(str(livre.get("erro", "Sem internet.")), UiKit.RUIM)
		return
	Chars.create(_slot_new, str(Pilares.VOCACOES[selected].kit), nm, selected, _novo.aparencia)
	_novo = {}
	# personagem novo: toda a automação ligada e a Cura Maior como magia de treino
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			# o filtro de saque, perseguir o alvo e o modo 60 fps começam desligados
			if k != "modo60":
				Settings.auto[k] = not k in ["so_meu_nivel", "perseguir"]
	Settings.auto["treino_id"] = "luz:1"
	Settings.dono = Chars.path(_slot_new)
	Settings.save()
	_play(_slot_new)
