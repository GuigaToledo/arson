class_name GmPanel
extends CanvasLayer
## Painel do Game Master (F2). Etapa 1: cabeçalho, aba Jogadores (dados reais dos jogadores online que
## este jogo conhece) e aba Sistema (desativar). As outras abas chegam nas próximas etapas, sem botões vazios.

var gm: GameMaster
var _caixa: PanelContainer
var _lista: VBoxContainer
var _busca: LineEdit
var _t := 0.0
const ROXO := Color(0.62, 0.4, 1.0)
const OURO := Color(1.0, 0.85, 0.4)


func _ready() -> void:
	layer = 30
	_caixa = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.03, 0.075, 0.96)
	sb.border_color = ROXO
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	_caixa.add_theme_stylebox_override("panel", sb)
	_caixa.set_anchors_preset(Control.PRESET_CENTER)
	_caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.custom_minimum_size = Vector2(560, 0)
	_caixa.add_child(v)
	v.add_child(_txt("GAME MASTER", 24, OURO, true))
	v.add_child(_txt("GM — DEUS SUPREMO DA DESTRUIÇÃO", 14, ROXO.lightened(0.3), true))
	v.add_child(_txt("LEVEL %d | MAGIC LEVEL %d" % [GameMaster.NIVEL, GameMaster.NIVEL], 13, Color(0.9, 0.85, 1.0), true))
	v.add_child(_txt("STATUS: GOD MODE", 13, Color(0.5, 1.0, 0.6), true))
	var abas := TabContainer.new()
	abas.custom_minimum_size = Vector2(560, 300)
	v.add_child(abas)
	abas.add_child(_aba_jogadores())
	abas.set_tab_title(0, "Jogadores")
	abas.add_child(_aba_sistema())
	abas.set_tab_title(1, "Sistema")
	v.add_child(_txt("F2 fecha este painel", 11, Color(0.6, 0.55, 0.7), true))
	_atualizar()


func _txt(t: String, fs: int, c: Color, centro := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _aba_jogadores() -> Control:
	var v := VBoxContainer.new()
	_busca = LineEdit.new()
	_busca.placeholder_text = "Pesquisar personagem..."
	_busca.text_changed.connect(func(_t): _atualizar())
	v.add_child(_busca)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(0, 200)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_lista)
	v.add_child(sc)
	v.add_child(_txt("IP e identificador da instalação só existirão quando o servidor registrar os jogadores (etapas 8 e 9).", 11, Color(0.7, 0.62, 0.8)))
	return v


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


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.6:
		_t = 0.0
		_atualizar()


func _atualizar() -> void:
	if _lista == null or gm == null or not is_instance_valid(gm):
		return
	for c in _lista.get_children():
		c.queue_free()
	var filtro := _busca.text.strip_edges().to_lower() if _busca != null else ""
	var linhas: Array = []
	var p: Player = gm.p
	linhas.append("[você] GM · Nv %d · vida 100%% · mana 100%% · posição (%d, %d)" % [GameMaster.NIVEL, int(Iso.to_grid(p.global_position).x), int(Iso.to_grid(p.global_position).y)])
	for r in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(r):
			continue
		var gp := Iso.to_grid(r.global_position)
		linhas.append("%s · Nv %d · vida %d%% · mana %d%% · posição (%d, %d) · id %s%s" % [str(r.display_name).get_slice(" · caído", 0), int(r.level),
			int(r.hp_pct), int(r.mp_pct), int(gp.x), int(gp.y), str(r.uid), " · caído" if int(r.caido) > 0 else ""])
	for l in linhas:
		if filtro != "" and not str(l).to_lower().contains(filtro):
			continue
		_lista.add_child(_txt(str(l), 12, Color(0.92, 0.9, 1.0)))
	if _lista.get_child_count() == 0:
		_lista.add_child(_txt("Nenhum jogador encontrado.", 12, Color(0.7, 0.65, 0.8)))
