extends VBoxContainer
## Aba Missões do menu: um cartão para cada missão aberta, com o que falta, seguir no mapa e ir até lá.
## A conta é toda do quests_hud.gd. Sem class_name: quem usa faz preload.

const NOMES := {"caca": "Caçada da guilda", "mochila": "Missão de chefe", "tut": "Primeiros passos"}

var hud: Hud
var player: Player
var foi: Callable
var _marca := ""
var _t := 0.0


func _ready() -> void:
	add_theme_constant_override("separation", 10)


func _process(d: float) -> void:
	_t += d
	if _t > 0.5 and is_visible_in_tree():
		_t = 0.0
		atualizar()


func atualizar(forcar := false) -> void:
	if hud == null or hud.quests == null or player == null:
		return
	var q = hud.quests
	var textos: Dictionary = q._textos()
	var marca := str(textos) + str(q.seguindo)
	if marca == _marca and not forcar:
		return
	_marca = marca
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for chave in ["caca", "mochila", "tut"]:
		if textos.has(chave):
			add_child(_cartao(chave, str(textos[chave])))
	if not textos.has("caca"):
		add_child(_livre())


func _cartao(chave: String, texto: String) -> Control:
	var q = hud.quests
	var segue: bool = q.seguindo == chave
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.cartao(segue, 16.0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	h.add_child(v)
	var linhas := texto.split("\n")
	v.add_child(UiKit.title(NOMES[chave], 19))
	for i in linhas.size():
		var l := UiKit.label(linhas[i], 15 if i == 0 else 14, UiKit.TEXTO if i == 0 else UiKit.DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	if chave == "caca" and not Quests.completa(player.task, player):
		var b := UiKit.label(Quests.briefing(player.task), 14, UiKit.DIM)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(b)
	var f: float = q._quanto(chave)
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 10)
	var pb := UiKit.barra(f, 1.0, UiKit.BOM if f >= 1.0 else UiKit.ARCANO, 9.0)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.add_child(pb)
	barra.add_child(UiKit.label("%d%%" % int(f * 100.0), 14, UiKit.TEXTO))
	v.add_child(barra)
	var bts := VBoxContainer.new()
	bts.custom_minimum_size = Vector2(200, 0)
	bts.alignment = BoxContainer.ALIGNMENT_CENTER
	bts.add_theme_constant_override("separation", 8)
	h.add_child(bts)
	bts.add_child(UiKit.botao("Ir até lá", func():
		q.seguindo = chave
		q.atualizar()
		if q.andar() == "" and foi.is_valid():
			foi.call(), 14, true))
	bts.add_child(UiKit.botao("Parar de seguir" if segue else "Seguir no mapa", func():
		q.seguindo = "" if segue else chave
		q.atualizar()
		atualizar(true), 14))
	return p


## Sem caçada aberta: de onde vem a próxima.
func _livre() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.cartao(false, 16.0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UiKit.title("Nenhuma caçada aberta", 19, UiKit.DIM))
	var l := UiKit.label("Elyra, na guilda, tem a próxima caçada: ouro, experiência e prêmios.", 14, UiKit.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var b := UiKit.botao("Ir até a guilda", func():
		for n in get_tree().get_nodes_in_group("npcs"):
			if n is Npc and n.role == "elfa" and player.ir_para(n.global_position) == "" and foi.is_valid():
				foi.call()
				return, 14)
	b.custom_minimum_size.x = 200
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return p
