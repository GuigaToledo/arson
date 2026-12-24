extends ScrollContainer
## Aba "Servidor" do painel do Game Master (F2): o que vale para todos no servidor oficial. Cada botão é uma ordem para ele, que
## confere o papel de quem pediu, faz e anota no registro (servidor_admin.gd). O que é só de administrador aparece apagado para GM.
## Sem class_name: quem usa faz preload.

const Guarda := preload("res://scripts/net/net_guarda.gd")
const GmRede := preload("res://scripts/gm/gm_rede.gd")
const VERDE := Color(0.6, 1, 0.7)
const LILAS := Color(0.9, 0.88, 1.0)

var painel                         # GmPanel (dá a letra do painel)
var gm                             # GameMaster
var rede                           # gm_rede.gd
var _v: VBoxContainer
var _estado: Label
var _msg: Label
var _sel: Label
var _lista: VBoxContainer
var _motivo: LineEdit
var _quem := ""                    # nome do jogador escolhido
var _dele := {}
var _t := 0.0
var _conf: ConfirmationDialog
var _sim := Callable()


func montar(p, g) -> Control:
	painel = p
	gm = g
	rede = NetSync.inst.gm if NetSync.inst != null else null
	_v = VBoxContainer.new()
	_v.add_theme_constant_override("separation", 5)
	add_child(_v)
	_montar()
	if rede != null:
		rede.mudou.connect(_montar)
	return self


func _adm() -> bool:
	return rede != null and rede.papel == "admin"


func _montar() -> void:
	for c in _v.get_children():
		c.queue_free()
	_lista = null
	if rede == null or rede.papel == "":
		var porque := "Você não está no servidor oficial agora." if rede == null or not NetSync.is_puppet() or not NetSync.inst._net.confiavel() else ("O servidor ainda não reconheceu a sua chave." if GmRede.tem() else "Este computador não tem uma chave de GM.")
		_v.add_child(painel._txt(porque, 14, painel.OURO))
		_v.add_child(painel._txt("A chave é criada na máquina do servidor (arson gm criar NOME) e digitada uma única vez no chat do jogo: /gm chave NOME:CODIGO. Ela não aparece para ninguém.", 12, LILAS))
		return
	_estado = painel._txt("", 12, VERDE)
	_v.add_child(_estado)
	_msg = painel._txt("", 12, painel.OURO)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.custom_minimum_size = Vector2(590, 0)
	_v.add_child(_msg)
	_v.add_child(painel._txt("Jogadores online", 13, painel.OURO))
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 2)
	_v.add_child(_lista)
	_sel = painel._txt("Escolha um jogador na lista.", 13, painel.OURO)
	_v.add_child(_sel)
	_motivo = LineEdit.new()
	_motivo.placeholder_text = "Motivo (aparece para o jogador)"
	_motivo.max_length = 100
	_v.add_child(_motivo)
	_linha([["Ir até", _ir], ["Trazer até mim", _trazer], ["Curar", func(): _no("dar", {"tipo": "curar"})], ["Reviver", func(): _no("dar", {"tipo": "reviver"})]])
	_linha([["Expulsar", func(): _no("expulsar", {})], ["Sem chat 10 min", func(): _no("silenciar", {"min": 10})], ["Sem chat 1 hora", func(): _no("silenciar", {"min": 60})],
		["Devolver o chat", func(): _no("silenciar", {"min": 0})]])
	_linha([["Bloquear 1 hora", func(): _bloquear(60, "por 1 hora")], ["1 dia", func(): _bloquear(1440, "por 1 dia")], ["7 dias", func(): _bloquear(10080, "por 7 dias")],
		["Para sempre", func(): _bloquear(0, "para sempre"), true]])
	var valor := _numero(1, 100000000, 1000)
	var item := LineEdit.new()
	item.placeholder_text = "nome ou código do item"
	item.custom_minimum_size = Vector2(170, 0)
	_linha([valor, ["Dar ouro", func(): _no("dar", {"tipo": "ouro", "valor": int(valor.value)}), true], ["Mudar o nível", func(): _no("dar", {"tipo": "nivel", "valor": int(valor.value)}), true],
		item, ["Dar item", func(): _no("dar", {"tipo": "item", "item": item.text, "valor": int(valor.value) if int(valor.value) < 1000 else 1}), true]])
	_v.add_child(painel._txt("Para todos", 13, painel.OURO))
	var texto := LineEdit.new()
	texto.placeholder_text = "Escreva o recado..."
	texto.max_length = 160
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_linha([texto, ["Faixa na tela", func(): _para("aviso", {"texto": texto.text})], ["Falar no chat", func(): _para("falar", {"texto": texto.text})]])
	var vezes := _opcoes(["×2", "×3", "×5", "×10"])
	var tempo := _opcoes(["30 minutos", "1 hora", "3 horas", "1 dia"])
	_linha([painel._txt("Experiência:", 12, LILAS), vezes, tempo, ["Começar", func(): _para("xp", {"vezes": [2, 3, 5, 10][vezes.selected], "min": [30, 60, 180, 1440][tempo.selected]}), true],
		["Acabar", func(): _para("xp", {"vezes": 1}), true]])
	_linha([["Reviver monstros", func(): _para("renascer", {})], ["Parar monstros", func(): _para("paralisar", {"v": true})], ["Soltar monstros", func(): _para("paralisar", {"v": false})],
		["Tirar criaturas de evento", func(): _para("limpar", {})]])
	var clima := _opcoes(["Clima natural", "Céu limpo", "Chuva", "Tempestade", "Neblina", "Neve", "Ventania"])
	var hora := _opcoes(["Hora natural", "Dia", "Noite"])
	_linha([clima, ["Mudar o clima", func(): _para("clima", {"e": [-1, Weather.E.CEU_LIMPO, Weather.E.CHUVA, Weather.E.TEMPESTADE, Weather.E.NEBLINA, Weather.E.NEVE_FORTE, Weather.E.VENTANIA][clima.selected]})],
		hora, ["Mudar a hora", func(): _para("hora", {"f": [-1.0, 0.3, 0.85][hora.selected]})]])
	_v.add_child(painel._txt("Criaturas de evento: use a aba Criaturas. No servidor, elas aparecem para todos.", 11, Color(0.7, 0.62, 0.8)))
	_v.add_child(painel._txt("Servidor", 13, painel.OURO))
	var livre := LineEdit.new()
	livre.placeholder_text = "nome para desbloquear"
	livre.custom_minimum_size = Vector2(170, 0)
	_linha([["Ver bloqueados", func(): _para("banidos", {})], livre, ["Desbloquear", func(): _para("desbanir", {"nome": livre.text})],
		["Avisar e reiniciar (30 s)", func(): _perguntar("Reiniciar o servidor em 30 segundos? Todos são avisados e voltam sozinhos.", func(): _para("reiniciar", {"seg": 30, "motivo": "O servidor vai reiniciar."})), true]])
	_conf = ConfirmationDialog.new()
	_conf.ok_button_text = "Sim"
	_conf.cancel_button_text = "Não"
	_conf.confirmed.connect(func():
		if _sim.is_valid():
			_sim.call())
	_v.add_child(_conf)
	_t = 0.0


## Uma linha de botões ([texto, o que faz, só administrador]) e de outros controles.
func _linha(l: Array) -> void:
	var h := HFlowContainer.new()
	for x in l:
		if x is Array:
			var b := Button.new()
			b.text = str(x[0])
			b.pressed.connect(x[1])
			if x.size() > 2 and not _adm():
				b.disabled = true
				b.tooltip_text = "Só administrador"
			h.add_child(b)
		else:
			h.add_child(x)
	_v.add_child(h)


func _numero(de: float, ate: float, v: float) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = de
	s.max_value = ate
	s.value = v
	return s


func _opcoes(l: Array) -> OptionButton:
	var o := OptionButton.new()
	for t in l:
		o.add_item(str(t))
	return o


func _responder(r: Dictionary) -> void:
	if is_instance_valid(_msg):
		_msg.text = Guarda.texto(r.get("msg", ""), 200) if not r.get("msg", "") is String else str(r.msg)
		_msg.add_theme_color_override("font_color", VERDE if r.get("ok", false) else Color(1, 0.55, 0.45))
	_t = 0.0


func _para(op: String, d: Dictionary) -> void:
	d["op"] = op
	rede.ordem(d, _responder)


## Ordem sobre o jogador escolhido.
func _no(op: String, d: Dictionary) -> void:
	if _quem == "":
		_responder({"ok": false, "msg": "Escolha um jogador na lista."})
		return
	d["nome"] = _quem
	d["motivo"] = _motivo.text
	_para(op, d)


func _bloquear(minutos: int, quanto: String) -> void:
	if _quem == "":
		_no("banir", {})
		return
	_perguntar("Bloquear %s %s?" % [_quem, quanto], func(): _no("banir", {"min": minutos}))


func _perguntar(texto: String, sim: Callable) -> void:
	_sim = sim
	_conf.dialog_text = texto
	_conf.popup_centered()


func _ir() -> void:
	if _dele.is_empty():
		_no("", {})
		return
	gm.teleportar(Vector2(float(_dele.gx), float(_dele.gy)) + Vector2(1, 1))


func _trazer() -> void:
	var g := Iso.to_grid(gm.p.global_position)
	_no("dar", {"tipo": "teleportar", "x": snappedf(g.x, 0.1), "y": snappedf(g.y, 0.1)})


func _process(delta: float) -> void:
	if _lista == null or not is_visible_in_tree():
		return
	_t -= delta
	if _t <= 0.0:
		_t = 3.0
		rede.ordem({"op": "lista"}, _mostrar_lista)


func _mostrar_lista(r: Dictionary) -> void:
	if not is_instance_valid(_lista) or not r.get("d") is Dictionary or not r.d.get("jogadores") is Array:
		return
	var l: Array = r.d.jogadores
	_estado.text = "Servidor oficial · %d online · %d quadros por segundo · demora %d ms · experiência ×%s%s · você é %s" % [l.size(), int(Guarda.num(r.d.get("fps"))), NetSync.inst._net.ping,
		str(Guarda.num(r.d.get("xp"), 0, 100, 1)).trim_suffix(".0"), " · monstros parados" if r.d.get("parados", false) else "", "administrador" if _adm() else "Game Master"]
	for c in _lista.get_children():
		c.queue_free()
	var achou := false
	for j in l:
		if not j is Dictionary:
			continue
		var nome := Guarda.texto(j.get("nome", ""), 24)
		var b := Button.new()
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var marcas := PackedStringArray()
		if str(j.get("gm", "")) != "":
			marcas.append("equipe")
		if j.get("mudo", false):
			marcas.append("sem chat")
		if int(Guarda.num(j.get("suspeito"))) > 0:
			marcas.append("SUSPEITO %d" % int(j.suspeito))
		b.text = "%s · nível %d · %s · vida %d%% · %s (%d, %d) · há %d min%s" % [nome, int(Guarda.num(j.get("nivel"))), Guarda.texto(j.get("classe", ""), 14), int(Guarda.num(j.get("vida"))),
			Guarda.texto(j.get("lugar", ""), 24), int(Guarda.num(j.get("gx"))), int(Guarda.num(j.get("gy"))), int(Guarda.num(j.get("tempo")) / 60.0), " · " + ", ".join(marcas) if not marcas.is_empty() else ""]
		if nome == _quem:
			b.button_pressed = true
			_dele = j
			achou = true
		var ficha: Dictionary = j
		b.pressed.connect(func():
			_quem = nome
			_dele = ficha
			_sel.text = "Escolhido: %s" % nome
			for o in _lista.get_children():
				o.set_pressed_no_signal(o == b))
		_lista.add_child(b)
	if not achou and _quem != "":
		_quem = ""
		_dele = {}
		_sel.text = "Escolha um jogador na lista."
