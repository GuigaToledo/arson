## Parte 4 de 6: confirmação do portão, camadas, avisos clicáveis, busca "ir para", minimapa e o
## andamento da publicação. Fica entre editor_mundo.gd e editor_edicao.gd na cadeia de herança.
extends "res://editor/editor_mundo.gd"

const CAMADAS := [["areas", "Áreas, níveis e portais"], ["lojas", "Lojas e estações"], ["monstros", "Monstros em todas as ferramentas"],
	["rotas", "Rotas de quem anda"], ["nomes", "Nomes"], ["mini", "Minimapa"]]
const SITE_VERSAO := "https://guigatoledo.github.io/arson/version.json"
const API_REPO := "https://api.github.com/repos/guigatoledo/arson"
const PUBLICACAO := "user://publicacao.json"

var camadas := {"areas": true, "lojas": true, "monstros": false, "rotas": true, "nomes": true, "mini": true}
var _dlg_portao: ConfirmationDialog
var _dlg_avisos: AcceptDialog
var _busca: LineEdit
var _busca_lista: ItemList
var _busca_res: Array = []
var _ciclo := {}
var _mapinha: Control
var _lbl_pub: Label
var _pub := {}
var _pub_http: HTTPRequest
var _pub_timer: Timer
var _pub_passo := ""
var _pub_versao := ""


# ------------------------------------------------------------ portão: confirmar antes de apagar
func apagar() -> void:
	if str(sel.get("tipo", "")) != "portoes":
		super()
		return
	var i: int = sel.i
	_dlg_portao = ConfirmationDialog.new()
	_dlg_portao.title = "Apagar portão"
	_dlg_portao.dialog_text = "Apagar este portão FECHA a muralha no lugar dele. Quem está do outro lado passa a ter de dar a volta.\n\nApagar mesmo?"
	_dlg_portao.dialog_autowrap = true
	_dlg_portao.min_size = Vector2i(520, 180)
	_dlg_portao.ok_button_text = "Apagar o portão"
	_dlg_portao.cancel_button_text = "Manter"
	add_child(_dlg_portao)
	_dlg_portao.confirmed.connect(_apagar_portao.bind(i))
	_dlg_portao.canceled.connect(_dlg_portao.queue_free)
	_dlg_portao.popup_centered()


func _apagar_portao(i: int) -> void:
	if i < cidade.get("portoes", []).size():
		sel = {"tipo": "portoes", "i": i, "k": 0}
		super.apagar()
		tela.queue_redraw()
	if is_instance_valid(_dlg_portao):
		_dlg_portao.queue_free()


# ------------------------------------------------------------ camadas
func _desenhar_lojas() -> void:
	if camadas.lojas:
		super()


func _texto_loja(p: Vector2, s: String, cor: Color) -> void:
	if camadas.nomes:
		super(p, s, cor)


func _mudar_camada(chave: String, ligada: bool) -> void:
	camadas[chave] = ligada
	mostrar_zonas = camadas.areas
	if _mapinha:
		_mapinha.visible = camadas.mini
	tela.queue_redraw()


## Monstros postos no mapa como pontinhos, quando outra ferramenta está em uso.
func _desenhar_monstros_fundo() -> void:
	if not camadas.monstros or ferramenta == "spawn" or zoom < 0.12:
		return
	var area := Rect2(Vector2.ZERO, tela.size).grow(10)
	for sp in spawns:
		var p := na_tela(_v(sp.pos))
		if area.has_point(p):
			tela.draw_circle(p, 2.5, Color(1.0, 0.55, 0.15, 0.9))


# ------------------------------------------------------------ ir até um lugar
## O item (de qualquer ferramenta) que está em `pos`, para já deixar selecionado.
func _item_perto(pos: Vector2) -> Dictionary:
	var antes := ferramenta
	var melhor := {}
	var d := 1.2
	for f in ["pessoa", "ponto", "chefe", "spawn"]:
		ferramenta = f
		for it in itens():
			var dd: float = it.pos.distance_to(pos)
			if dd < d:
				d = dd
				melhor = {"ferr": f, "sel": it}
	ferramenta = antes
	return melhor


func ir_para(pos: Vector2, ferr := "", alvo := {}) -> void:
	if dados and dados.visible:
		modo_dados(false)
	if ferr == "":
		var perto := _item_perto(pos)
		if not perto.is_empty():
			ferr = perto.ferr
			alvo = perto.sel
	if ferr != "":
		ferramenta = ferr
	sel = alvo.duplicate()
	zoom = maxf(zoom, 0.9)
	_montar_painel()
	centrar(pos)


# ------------------------------------------------------------ avisos da verificação clicáveis
func _mostrar_verificacao() -> void:
	var e := verificar()
	if e.is_empty():
		_popup("Verificação", "Nenhum problema encontrado.")
		return
	_dlg_avisos = AcceptDialog.new()
	_dlg_avisos.title = "Verificação: %d aviso(s)" % e.size()
	_dlg_avisos.min_size = Vector2i(720, 460)
	_dlg_avisos.ok_button_text = "Fechar"
	var v := VBoxContainer.new()
	v.add_child(_rotulo("Clique num aviso para ir até o lugar (▶)."))
	var lista := ItemList.new()
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista.custom_minimum_size = Vector2(680, 340)
	for msg in e:
		lista.add_item(("▶ " if _locais.has(msg) else "   ") + str(msg))
	lista.item_selected.connect(func(k): _ir_para_aviso(str(e[k])))
	v.add_child(lista)
	_dlg_avisos.add_child(v)
	add_child(_dlg_avisos)
	_dlg_avisos.confirmed.connect(_dlg_avisos.queue_free)
	_dlg_avisos.canceled.connect(_dlg_avisos.queue_free)
	_dlg_avisos.popup_centered()


func _ir_para_aviso(msg: String) -> bool:
	if not _locais.has(msg):
		_diz("Este aviso não tem um lugar no mapa.")
		return false
	if is_instance_valid(_dlg_avisos):
		_dlg_avisos.queue_free()
	ir_para(_locais[msg])
	return true


# ------------------------------------------------------------ busca "ir para"
func _sem_acento(s: String) -> String:
	var r := s.to_lower()
	for par in [["á", "a"], ["à", "a"], ["ã", "a"], ["â", "a"], ["é", "e"], ["ê", "e"], ["í", "i"], ["ó", "o"], ["ô", "o"], ["õ", "o"], ["ú", "u"], ["ç", "c"]]:
		r = r.replace(par[0], par[1])
	return r


func _indice_busca() -> Array:
	var out: Array = []
	for i in predios.size():
		var b: Dictionary = predios[i]
		var placa := str(_lojas_nomes.get(str(b.id), ""))
		if str(b.get("nome", "")) != "":
			placa = str(b.nome)
		out.append({"nome": "Prédio: %s%s" % [b.id, (" (" + placa + ")") if placa != "" else ""],
			"pos": Vector2(b.x + b.w * 0.5, b.y + b.h * 0.5), "ferr": "predio", "sel": {"tipo": "predio", "i": i, "k": 0}})
	var antes := ferramenta
	for par in [["pessoa", "Pessoa"], ["ponto", "Ponto"], ["chefe", "Chefe"]]:
		ferramenta = par[0]
		for it in itens():
			var tipo := str(it.tipo)
			if (par[0] == "pessoa" and int(it.k) > 0) or tipo in ["viajante", "lampioes", "bonecos"] or (tipo == "praca" and int(it.i) >= 0):
				continue
			var rot: String = "Acampamento" if tipo == "acampamento" else str(par[1])
			out.append({"nome": "%s: %s" % [rot, it.nome], "pos": it.pos, "ferr": par[0], "sel": it})
	ferramenta = antes
	var por_tipo := {}
	for i in spawns.size():
		var t := str(spawns[i].tipo)
		if not por_tipo.has(t):
			por_tipo[t] = []
		por_tipo[t].append(i)
	for t in por_tipo:
		out.append({"nome": "Monstro: %s (%d no mapa)" % [_nome_monstro(t), por_tipo[t].size()], "monstro": t, "indices": por_tipo[t], "ferr": "spawn"})
	for n in _zonas_centro:
		var f: Array = _zonas_faixa.get(n, [])
		out.append({"nome": "Área: %s%s" % [n, (" (nv %d-%d)" % [int(f[0]), int(f[1])]) if f.size() == 2 else ""], "pos": _zonas_centro[n], "ferr": "area", "sel": {}})
	return out


func buscar(texto: String) -> Array:
	var t := _sem_acento(texto.strip_edges())
	if t == "":
		return []
	return _indice_busca().filter(func(r): return _sem_acento(str(r.nome)).contains(t)).slice(0, 40)


func ir_para_resultado(r: Dictionary) -> void:
	if r.has("monstro"):  # repetir a busca passa pelo próximo monstro daquele tipo
		var idx: Array = r.indices
		var k: int = int(_ciclo.get(r.monstro, 0)) % idx.size()
		_ciclo[r.monstro] = k + 1
		var i: int = idx[k]
		ir_para(_v(spawns[i].pos), "spawn", {"tipo": "spawn", "i": i, "k": 0})
		_diz("%s %d de %d" % [_nome_monstro(str(r.monstro)), k + 1, idx.size()])
	else:
		ir_para(r.pos, str(r.ferr), r.sel)


func _atualizar_busca(texto: String) -> void:
	_busca_res = buscar(texto)
	_busca_lista.clear()
	for r in _busca_res:
		_busca_lista.add_item(str(r.nome))
	_busca_lista.visible = not _busca_res.is_empty()
	if _busca_lista.visible:
		_busca_lista.position = _busca.global_position + Vector2(0, _busca.size.y + 2)
		_busca_lista.size = Vector2(420, minf(360.0, 26.0 * _busca_res.size() + 10.0))
		_busca_lista.move_to_front()


func _escolher_busca(k: int) -> void:
	if k < 0 or k >= _busca_res.size():
		return
	_busca_lista.visible = false
	_busca.release_focus()
	ir_para_resultado(_busca_res[k])


# ------------------------------------------------------------ barra de cima e minimapa
func _montar_barra(topo: Container) -> void:
	var menu := MenuButton.new()
	menu.text = "Camadas ▾"
	menu.flat = false
	var pop := menu.get_popup()
	pop.hide_on_checkable_item_selection = false
	for i in CAMADAS.size():
		pop.add_check_item(CAMADAS[i][1], i)
		pop.set_item_checked(i, camadas[CAMADAS[i][0]])
	pop.id_pressed.connect(func(id):
		var k := pop.get_item_index(id)
		pop.set_item_checked(k, not pop.is_item_checked(k))
		_mudar_camada(CAMADAS[id][0], pop.is_item_checked(k)))
	topo.add_child(menu)
	_busca = LineEdit.new()
	_busca.placeholder_text = "Ir para: pessoa, prédio, monstro, área… (Ctrl+F)"
	_busca.custom_minimum_size = Vector2(340, 0)
	_busca.clear_button_enabled = true
	_busca.text_changed.connect(_atualizar_busca)
	_busca.text_submitted.connect(func(_t): _escolher_busca(0))
	topo.add_child(_busca)
	_busca_lista = ItemList.new()
	_busca_lista.visible = false
	_busca_lista.top_level = true
	var fundo_busca := StyleBoxFlat.new()
	fundo_busca.bg_color = Color(0.1, 0.1, 0.13)
	fundo_busca.set_border_width_all(1)
	fundo_busca.border_color = Color(0.45, 0.4, 0.25)
	_busca_lista.add_theme_stylebox_override("panel", fundo_busca)
	_busca_lista.item_clicked.connect(func(k, _p, _b): _escolher_busca(k))
	add_child(_busca_lista)
	_lbl_pub = Label.new()
	_lbl_pub.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0))
	topo.add_child(_lbl_pub)


func _montar_minimapa() -> void:
	_mapinha = Control.new()
	_mapinha.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_mapinha.offset_left = -232
	_mapinha.offset_top = -232
	_mapinha.offset_right = -12
	_mapinha.offset_bottom = -12
	_mapinha.draw.connect(_desenhar_minimapa)
	_mapinha.gui_input.connect(_entrada_minimapa)
	tela.add_child(_mapinha)
	tela.draw.connect(_mapinha.queue_redraw)


func _desenhar_minimapa() -> void:
	if _tex == null:
		return
	var tam := _mapinha.size
	var esc := Vector2(tam.x / float(_w), tam.y / float(linhas.size()))
	_mapinha.draw_rect(Rect2(Vector2(-3, -3), tam + Vector2(6, 6)), Color(0, 0, 0, 0.85))
	_mapinha.draw_texture_rect(_tex, Rect2(Vector2.ZERO, tam), false)
	var cantos := PackedVector2Array()
	for c in [Vector2.ZERO, Vector2(tela.size.x, 0), tela.size, Vector2(0, tela.size.y), Vector2.ZERO]:
		cantos.append((na_grade(c) * esc).clamp(Vector2.ZERO, tam))
	_mapinha.draw_polyline(cantos, Color(1, 1, 0.3), 2.0)


func _entrada_minimapa(ev: InputEvent) -> void:
	var clicou: bool = ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT
	var arrastou: bool = ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if clicou or arrastou:
		centrar_minimapa(ev.position)
		_mapinha.accept_event()


func centrar_minimapa(p: Vector2) -> void:
	var tam := _mapinha.size
	centrar(Vector2(p.x / tam.x * _w, p.y / tam.y * linhas.size()).clamp(Vector2.ZERO, Vector2(_w, linhas.size())))


# ------------------------------------------------------------ andamento da publicação
func _fim_publicar(r: int, saida: Array) -> void:
	var texto := "".join(saida)
	var sha := ""
	var limpas := PackedStringArray()
	for l in texto.split("\n"):
		if l.strip_edges().begins_with("COMMIT "):
			sha = l.strip_edges().substr(7)
		else:
			limpas.append(l)
	super(r, ["\n".join(limpas)])
	if r == 0 and sha != "":
		acompanhar(sha)


## Texto do andamento, a partir da versão no ar e da compilação do GitHub ({} = não sei).
func interpretar_publicacao(versao: String, sha: String, run: Dictionary, minutos: int) -> String:
	if versao != "" and sha.begins_with(versao):
		return "✔ Seu mapa está no jogo (versão %s). Recarregue o jogo." % versao
	var estado := str(run.get("status", ""))
	var fim := str(run.get("conclusion", ""))
	if estado == "completed" and fim == "failure":
		return "✖ A compilação falhou: o jogo continua com o mapa anterior. Peça ajuda."
	if estado == "completed" and fim == "cancelled":
		return "⏳ Uma publicação mais nova entrou na frente; esperando ela… (%d min)" % minutos
	if estado == "completed":
		return "⏳ Compilado; o site está atualizando… (%d min)" % minutos
	if estado in ["queued", "waiting", "pending"]:
		return "⏳ Enviado; na fila para compilar… (%d min)" % minutos
	return "⏳ Enviado; compilando o jogo… (%d min, costuma levar uns 10)" % minutos


func acompanhar(sha: String, inicio := 0.0) -> void:
	_pub = {"sha": sha, "inicio": inicio if inicio > 0.0 else Time.get_unix_time_from_system()}
	var f := FileAccess.open(PUBLICACAO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_pub))
		f.close()
	if _pub_http == null:
		_pub_http = HTTPRequest.new()
		add_child(_pub_http)
		_pub_http.request_completed.connect(_pub_resposta)
		_pub_timer = Timer.new()
		_pub_timer.wait_time = 90.0  # o GitHub limita as consultas sem login
		_pub_timer.timeout.connect(_pub_consultar)
		add_child(_pub_timer)
	_pub_timer.start()
	_lbl_pub.text = interpretar_publicacao("", sha, {}, 0)
	_pub_consultar()


## Continua acompanhando uma publicação feita antes de o editor ser fechado.
func retomar_acompanhamento() -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string(PUBLICACAO)) if FileAccess.file_exists(PUBLICACAO) else null
	if j is Dictionary and j.has("sha") and Time.get_unix_time_from_system() - float(j.get("inicio", 0)) < 2400.0:
		acompanhar(str(j.sha), float(j.inicio))


func _pub_consultar() -> void:
	if _pub.is_empty() or _pub_passo != "":
		return
	_pub_passo = "versao"
	_pub_http.request("%s?t=%d" % [SITE_VERSAO, int(Time.get_unix_time_from_system())])


func _pub_resposta(_res: int, codigo: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var j = JSON.parse_string(body.get_string_from_utf8()) if codigo == 200 else null
	var minutos := int((Time.get_unix_time_from_system() - float(_pub.inicio)) / 60.0)
	var sha := str(_pub.sha)
	var passo := _pub_passo
	_pub_passo = ""
	if passo == "versao":
		_pub_versao = str(j.get("v", "")) if j is Dictionary else ""
		if _pub_versao != "" and sha.begins_with(_pub_versao):
			_pub_fim(interpretar_publicacao(_pub_versao, sha, {}, minutos))
			return
		_pub_passo = "compilacao"
		_pub_http.request("%s/actions/runs?head_sha=%s&per_page=10" % [API_REPO, sha])
		return
	if passo == "contem":
		if j is Dictionary and str(j.get("status", "")) in ["ahead", "identical"]:
			_pub_fim("✔ Seu mapa está no jogo (versão %s). Recarregue o jogo." % _pub_versao)
		return
	var run := {}
	if j is Dictionary:
		for r in j.get("workflow_runs", []):
			if str(r.get("name", "")).begins_with("Godot"):
				run = {"status": r.get("status", ""), "conclusion": str(r.get("conclusion", ""))}
				break
	_lbl_pub.text = interpretar_publicacao(_pub_versao, sha, run, minutos)
	if str(run.get("conclusion", "")) == "failure" or minutos >= 40:
		_pub_fim(_lbl_pub.text)
	elif str(run.get("status", "")) == "completed" and _pub_versao != "":
		_pub_passo = "contem"  # a versão no ar pode ser mais nova que a minha e já conter o mapa
		_pub_http.request("%s/compare/%s...%s" % [API_REPO, sha, _pub_versao])


func _pub_fim(texto: String) -> void:
	_lbl_pub.text = texto
	_pub = {}
	if _pub_timer:
		_pub_timer.stop()
	if FileAccess.file_exists(PUBLICACAO):
		DirAccess.remove_absolute(PUBLICACAO)
