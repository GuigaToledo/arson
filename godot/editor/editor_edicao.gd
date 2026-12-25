## Parte 5 de 6: refazer, copiar e colar, selecionar vários, painel em abas com ícones e miniaturas
## e pintar as áreas do continente. Fica entre editor_extras.gd e editor.gd na cadeia de herança.
extends "res://editor/editor_extras.gd"

const ABAS := [["Mapa", ["terreno", "predio", "portao", "objeto", "ponto", "movel", "recurso"]], ["Habitantes", ["pessoa", "spawn", "chefe"]], ["Áreas", ["area"]]]
## Tipos que dá para marcar em grupo (prédios mexem no piso e portões na muralha: um de cada vez).
const EM_GRUPO := ["movel", "enfeite", "objeto", "lampioes", "bonecos", "spawn", "chefe", "acampamento", "guardas", "moradores", "rochas", "arvores", "colmeias"]

const NOMES_CURTOS := {"movel": "Móveis", "portao": "Portões", "spawn": "Monstros", "chefe": "Chefes", "recurso": "Recursos"}

var _refazer_pilha: Array = []
var varios: Array = []
var _area_copiada: Array = []
var _caixa_ini := Vector2.INF
var _caixa_fim := Vector2.INF
var _grupo_ant := Vector2.INF
var _grupo_marcado := false
var _area_pintada := false
var _filtros := {}
var _icones := {}


# ------------------------------------------------------------ refazer
func carregar() -> void:
	super()
	_refazer_pilha.clear()
	varios.clear()


func marcar() -> void:
	_refazer_pilha.clear()
	super()


func desfazer() -> void:
	varios.clear()
	if _desfazer.is_empty():
		super()
		return
	var agora := _foto()
	super()
	_refazer_pilha.append(agora)


func refazer() -> void:
	if _refazer_pilha.is_empty():
		_diz("Nada para refazer.")
		return
	varios.clear()
	_desfazer.append(_foto())
	_aplicar_foto(_refazer_pilha.pop_back())
	_montar_painel()
	tela.queue_redraw()


# ------------------------------------------------------------ selecionar vários
func _mesmo(a: Dictionary, b: Dictionary) -> bool:
	return str(a.tipo) == str(b.tipo) and int(a.i) == int(b.i) and int(a.get("k", 0)) == int(b.get("k", 0))


func alternar_marcado(it: Dictionary) -> void:
	if not EM_GRUPO.has(str(it.tipo)):
		_diz("Este item só pode ser mexido sozinho.")
		return
	for q in varios.size():
		if _mesmo(varios[q], it):
			varios.remove_at(q)
			return
	varios.append(it.duplicate())


func marcar_caixa(r: Rect2) -> void:
	for it in itens():
		if EM_GRUPO.has(str(it.tipo)) and r.has_point(na_tela(it.pos)) and not varios.any(func(q): return _mesmo(q, it)):
			varios.append(it.duplicate())


func mover_grupo(delta: Vector2) -> void:
	var antes := sel
	for it in varios:
		sel = it
		mover_sel(it.pos + delta)
		it.pos += delta
	sel = antes


## Tira um item dos dados, sem registrar desfazer (quem chama registra uma vez só).
func _remover(s: Dictionary) -> void:
	var i := int(s.i)
	match str(s.tipo):
		"objeto":
			cidade.objetos.remove_at(i)
		"lampioes", "bonecos":
			cidade[s.tipo].remove_at(i)
		"spawn":
			spawns.remove_at(i)
		"acampamento":
			acampamentos.remove_at(i)
		"chefe":
			regioes[i].chefes.remove_at(int(s.k))
		"guardas", "moradores":
			var p: Dictionary = cidade[s.tipo][i]
			if p.has("rota") and p.rota.size() > 1 and int(s.k) > 0:
				p.rota.remove_at(int(s.k))
			else:
				cidade[s.tipo].remove_at(i)


func apagar_varios() -> void:
	if varios.is_empty():
		return
	marcar()
	var ordem := varios.duplicate()
	# de trás para frente, para os índices que faltam continuarem valendo
	ordem.sort_custom(func(a, b): return int(a.i) > int(b.i) if int(a.i) != int(b.i) else int(a.get("k", 0)) > int(b.get("k", 0)))
	for s in ordem:
		_remover(s)
	_diz("%d itens apagados (Ctrl+Z desfaz)." % ordem.size())
	varios.clear()
	sel = {}
	_montar_painel()


# ------------------------------------------------------------ copiar e colar
func copiar() -> int:
	var lista: Array = varios if not varios.is_empty() else ([sel] if not sel.is_empty() else [])
	_area_copiada = []
	for s in lista:
		var i := int(s.i)
		var d = null
		match str(s.tipo):
			"objeto": d = cidade.objetos[i]
			"lampioes", "bonecos": d = cidade[s.tipo][i]
			"spawn": d = spawns[i]
			"acampamento": d = acampamentos[i]
			"chefe": d = regioes[i].chefes[int(s.k)]
			"guardas", "moradores": d = cidade[s.tipo][i]
			"predio": d = predios[i]
			"rochas", "arvores", "colmeias": d = get("naturais")[s.tipo][i]
		if d == null:
			continue
		var pos: Vector2 = s.pos if s.has("pos") else Vector2.ZERO
		_area_copiada.append({"tipo": str(s.tipo), "i": i, "dados": d.duplicate(true), "pos": pos})
	_diz("%d item(ns) copiado(s). Ctrl+V cola onde está o mouse." % _area_copiada.size() if not _area_copiada.is_empty() else "Selecione algo que dê para copiar.")
	return _area_copiada.size()


func _andar(a, d: Vector2) -> Array:
	return _a(_v(a) + d)


func colar(onde: Vector2) -> int:
	if _area_copiada.is_empty():
		_diz("Nada copiado (Ctrl+C).")
		return 0
	var meio := Vector2.ZERO
	for c in _area_copiada:
		meio += c.pos
	meio /= _area_copiada.size()
	var d := onde - meio
	marcar()
	var novos: Array = []
	for c in _area_copiada:
		var n = c.dados.duplicate(true)
		var tipo: String = c.tipo
		var i := 0
		var k := 0
		match tipo:
			"objeto":
				for par in [["x", d.x], ["cx", d.x], ["y", d.y], ["cy", d.y]]:
					n[par[0]] = snappedf(float(n[par[0]]) + float(par[1]), 0.01)
				cidade.objetos.append(n)
				i = cidade.objetos.size() - 1
			"lampioes", "bonecos":
				cidade[tipo].append(_andar(n, d))
				i = cidade[tipo].size() - 1
			"rochas", "arvores", "colmeias":
				n[1] = floorf(float(n[1]) + d.x) + 0.5
				n[2] = floorf(float(n[2]) + d.y) + 0.5
				get("naturais")[tipo].append(n)
				i = get("naturais")[tipo].size() - 1
			"spawn":
				n.pos = _andar(n.pos, d)
				n.erase("gerado")
				spawns.append(n)
				i = spawns.size() - 1
			"acampamento":
				n.nome = "%s (cópia)" % n.nome
				if n.has("pos"):
					n.pos = _andar(n.pos, d)
				acampamentos.append(n)
				i = acampamentos.size() - 1
			"chefe":
				n.pos = _andar(n.pos, d)
				i = int(c.i)
				regioes[i].chefes.append(n)
				k = regioes[i].chefes.size() - 1
			"guardas", "moradores":
				var base_nome := str(n.nome).get_slice(",", 0) + " (cópia)"
				var nome := base_nome
				var q := 2
				while cidade[tipo].any(func(o): return str(o.nome) == nome):
					nome = "%s %d" % [base_nome, q]
					q += 1
				n.nome = nome
				if n.has("rota"):
					n.rota = n.rota.map(func(p): return _andar(p, d))
					k = 0
				else:
					n["pos"] = _a(c.pos + d)
					n.erase("desvio")
					k = -1
				cidade[tipo].append(n)
				i = cidade[tipo].size() - 1
			"predio":
				var t := str(n.tipo)
				var q2 := 1
				while predios.any(func(o): return str(o.id) == "%s_%d" % [t, q2]):
					q2 += 1
				n.id = "%s_%d" % [t, q2]
				n.x = clampi(roundi(float(n.x) + d.x), 0, _w - int(n.w))
				n.y = clampi(roundi(float(n.y) + d.y), 0, linhas.size() - int(n.h))
				predios.append(n)
				_piso(n, "I")
				_tex.update(_img)
				i = predios.size() - 1
		novos.append({"tipo": tipo, "i": i, "k": k, "pos": c.pos + d, "nome": ""})
	sel = novos[0] if novos.size() == 1 else {}
	varios = novos.filter(func(s): return EM_GRUPO.has(str(s.tipo))) if novos.size() > 1 else []
	_montar_painel()
	tela.queue_redraw()
	return novos.size()


# ------------------------------------------------------------ mouse e teclado dos grupos e das áreas
## Trata o que é de grupo e de área; devolve true quando o evento já foi resolvido.
func _entrada_extra(ev: InputEvent) -> bool:
	var mb := ev as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		if not mb.pressed:
			if _caixa_ini != Vector2.INF:
				marcar_caixa(Rect2(_caixa_ini, mb.position - _caixa_ini).abs())
				_caixa_ini = Vector2.INF
				_montar_painel()
				tela.queue_redraw()
				return true
			if _grupo_ant != Vector2.INF:
				_grupo_ant = Vector2.INF
				_montar_painel()
				return true
			if _area_pintada:
				_area_pintada = false
				_pintando = false
				_carregar_zonas()
				_montar_painel()
				tela.queue_redraw()
				return true
			return false
		get_viewport().gui_release_focus()
		var g := na_grade(mb.position)
		if ferramenta == "area":
			if mb.alt_pressed:
				pegar_area(Vector2i(floori(g.x), floori(g.y)))
			else:
				marcar()
				_pintando = true
				_area_pintada = true
				pintar_area(Vector2i(floori(g.x), floori(g.y)))
			tela.queue_redraw()
			return true
		if ferramenta in ["terreno", "portao", "predio"]:
			return false
		var it := item_em(mb.position)
		if mb.shift_pressed:
			if it.is_empty():
				_caixa_ini = mb.position
				_caixa_fim = mb.position
			else:
				if varios.is_empty() and not sel.is_empty() and EM_GRUPO.has(str(sel.tipo)) and sel.has("pos") and not _mesmo(sel, it):
					varios.append(sel.duplicate())
				alternar_marcado(it)
				sel = {}
				_montar_painel()
			tela.queue_redraw()
			return true
		if not it.is_empty() and varios.size() > 1 and varios.any(func(q): return _mesmo(q, it)):
			_grupo_ant = g
			_grupo_marcado = false
			return true
		if not varios.is_empty():
			varios.clear()
			_montar_painel()
		return false
	var mm := ev as InputEventMouseMotion
	if mm and _caixa_ini != Vector2.INF:
		_caixa_fim = mm.position
		tela.queue_redraw()
		return true
	if mm and _grupo_ant != Vector2.INF:
		var delta := (na_grade(mm.position) - _grupo_ant).snapped(Vector2(0.1, 0.1))
		if delta != Vector2.ZERO:
			if not _grupo_marcado:
				marcar()
				_grupo_marcado = true
			mover_grupo(delta)
			_grupo_ant += delta
			tela.queue_redraw()
		return true
	if mm and _area_pintada and _pintando:
		var gm := na_grade(mm.position)
		_tile = Vector2i(floori(gm.x), floori(gm.y))
		pintar_area(_tile)
		tela.queue_redraw()
		return true
	return false


func _tecla_extra(k: InputEventKey) -> bool:
	if k.ctrl_pressed and (k.keycode == KEY_Y or (k.keycode == KEY_Z and k.shift_pressed)):
		refazer()
	elif k.ctrl_pressed and k.keycode == KEY_F:
		_busca.grab_focus()
	elif dados.visible:
		return false
	elif k.ctrl_pressed and k.keycode == KEY_C:
		copiar()
	elif k.ctrl_pressed and k.keycode == KEY_V:
		colar(na_grade(tela.get_local_mouse_position()))
	elif k.keycode == KEY_DELETE and not varios.is_empty():
		apagar_varios()
	elif k.keycode == KEY_ESCAPE:
		varios.clear()
		sel = {}
		_busca_lista.visible = false
		_montar_painel()
	else:
		return false
	tela.queue_redraw()
	return true


func _desenhar_extras() -> void:
	for it in varios:
		var p := na_tela(it.pos)
		tela.draw_arc(p, 9.0, 0, TAU, 20, Color(0.3, 1.0, 1.0), 2.5)
	if _caixa_ini != Vector2.INF:
		var r := Rect2(_caixa_ini, _caixa_fim - _caixa_ini).abs()
		tela.draw_rect(r, Color(0.3, 1.0, 1.0, 0.12))
		tela.draw_rect(r, Color(0.3, 1.0, 1.0), false, 1.5)
	if ferramenta == "area" and _tile.x >= 0:
		var m := pincel_area / 2
		tela.draw_polyline(call("_quadro", Rect2(_tile.x - m, _tile.y - m, pincel_area, pincel_area)), Color(1, 1, 1, 0.9), 2.0)


# ------------------------------------------------------------ painel: abas, ícones e miniaturas
func _icone(chave: String) -> Texture2D:
	if _icones.has(chave):
		return _icones[chave]
	var img := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	match chave:
		"terreno":
			img.fill_rect(Rect2i(1, 1, 9, 9), Color(0.24, 0.55, 0.25))
			img.fill_rect(Rect2i(10, 1, 9, 9), Color(0.55, 0.53, 0.5))
			img.fill_rect(Rect2i(1, 10, 9, 9), Color(0.76, 0.68, 0.45))
			img.fill_rect(Rect2i(10, 10, 9, 9), Color(0.15, 0.4, 0.7))
		"predio":
			for y in 7:
				img.fill_rect(Rect2i(9 - y, 2 + y, 2 + y * 2, 1), Color(0.8, 0.3, 0.2))
			img.fill_rect(Rect2i(4, 9, 12, 9), Color(0.85, 0.7, 0.5))
			img.fill_rect(Rect2i(8, 12, 4, 6), Color(0.35, 0.2, 0.1))
		"portao":
			img.fill_rect(Rect2i(1, 4, 18, 14), Color(0.6, 0.6, 0.65))
			img.fill_rect(Rect2i(6, 8, 8, 10), Color(0.4, 0.22, 0.08))
		"movel":
			img.fill_rect(Rect2i(2, 9, 16, 6), Color(0.65, 0.3, 0.3))
			img.fill_rect(Rect2i(2, 4, 4, 6), Color(0.8, 0.75, 0.65))
			img.fill_rect(Rect2i(2, 15, 2, 4), Color(0.35, 0.2, 0.1))
			img.fill_rect(Rect2i(16, 15, 2, 4), Color(0.35, 0.2, 0.1))
		"objeto":
			img.fill_rect(Rect2i(4, 3, 12, 15), Color(0.6, 0.4, 0.2))
			img.fill_rect(Rect2i(4, 6, 12, 2), Color(0.25, 0.2, 0.15))
			img.fill_rect(Rect2i(4, 13, 12, 2), Color(0.25, 0.2, 0.15))
		"ponto":
			for y in 20:
				for x in 20:
					var d := Vector2(x - 9.5, y - 9.5).length()
					if d < 4.0 or (d > 6.5 and d < 8.5):
						img.set_pixel(x, y, Color(1.0, 0.75, 0.2))
		"pessoa", "spawn", "chefe":
			var cor := Color(0.35, 0.8, 1.0) if chave == "pessoa" else (Color(1.0, 0.55, 0.15) if chave == "spawn" else Color(1.0, 0.3, 0.25))
			for y in 20:
				for x in 20:
					if Vector2(x - 9.5, y - 5.5).length() < 4.0 or (y > 10 and Vector2((x - 9.5) * 0.9, y - 17.0).length() < 7.0):
						img.set_pixel(x, y, cor)
			if chave == "chefe":
				img.fill_rect(Rect2i(5, 0, 10, 2), Color(1.0, 0.85, 0.2))
		"area":
			img.fill_rect(Rect2i(1, 1, 12, 12), Color(0.3, 0.8, 0.5, 0.9))
			img.fill_rect(Rect2i(7, 7, 12, 12), Color(0.7, 0.45, 1.0, 0.9))
	_icones[chave] = ImageTexture.create_from_image(img)
	return _icones[chave]


func _barra_ferramentas() -> void:
	var aba := 0
	for a in ABAS.size():
		if (ABAS[a][1] as Array).has(ferramenta):
			aba = a
	var tb := TabBar.new()
	for a in ABAS:
		tb.add_tab(a[0])
	tb.current_tab = aba
	tb.focus_mode = Control.FOCUS_NONE
	tb.tab_changed.connect(func(a): _usar_ferramenta(str(ABAS[a][1][0])))
	painel.add_child(tb)
	var grade := GridContainer.new()
	grade.columns = 2
	for f in FERRAMENTAS:
		var chave: String = f[0]
		if not (ABAS[aba][1] as Array).has(chave):
			continue
		var b := _botao(str(NOMES_CURTOS.get(chave, f[1])), _usar_ferramenta.bind(chave))
		b.icon = _icone(chave)
		b.toggle_mode = true
		b.button_pressed = chave == ferramenta
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(134, 30)
		b.clip_text = true
		b.tooltip_text = f[1]
		grade.add_child(b)
	painel.add_child(grade)
	if not varios.is_empty():
		painel.add_child(_rotulo("%d marcados. Arraste um deles para mover todos; Del apaga; Ctrl+C copia; Esc solta." % varios.size(), Color(0.4, 1, 1)))
	elif not (ferramenta in ["terreno", "portao", "predio", "area"]):
		painel.add_child(_rotulo("Shift+clique ou Shift+arrastar no vazio marca vários.", Color(0.6, 0.6, 0.6)))


func _usar_ferramenta(chave: String) -> void:
	ferramenta = chave
	sel = {}
	varios.clear()
	_montar_painel()
	tela.queue_redraw()


## Lista com imagem e campo de filtro. `opcoes`: [[id, nome, imagem ou null]].
func _escolha_visual(chave: String, opcoes: Array, atual: String, ao_mudar: Callable, colunas := 1) -> Control:
	var v := VBoxContainer.new()
	var filtro := LineEdit.new()
	filtro.placeholder_text = "Filtrar…"
	filtro.text = str(_filtros.get(chave, ""))
	v.add_child(filtro)
	var lista := ItemList.new()
	lista.custom_minimum_size = Vector2(270, 240)
	lista.fixed_icon_size = Vector2i(64, 64) if colunas > 1 else Vector2i(36, 36)
	lista.max_columns = colunas
	lista.same_column_width = true
	if colunas > 1:
		lista.icon_mode = ItemList.ICON_MODE_TOP
		lista.fixed_column_width = 80
	var encher := func(t: String):
		lista.clear()
		var q := _sem_acento(t)
		for o in opcoes:
			if q != "" and not _sem_acento(str(o[1])).contains(q):
				continue
			var k := lista.add_item(str(o[1]), o[2])
			lista.set_item_metadata(k, str(o[0]))
			lista.set_item_tooltip(k, str(o[1]))
			if str(o[0]) == atual:
				lista.select(k)
		if not lista.get_selected_items().is_empty():
			lista.ensure_current_is_visible.call_deferred()
	encher.call(filtro.text)
	filtro.text_changed.connect(func(t):
		_filtros[chave] = t
		encher.call(t))
	lista.item_selected.connect(func(k): ao_mudar.call(str(lista.get_item_metadata(k))))
	v.add_child(lista)
	return v


# ------------------------------------------------------------ áreas do continente
func _nomes_zonas() -> Array:
	return continente.get("zonas", [])


func pintar_area(centro: Vector2i) -> void:
	var grade: Array = continente.get("grade", [])
	if grade.is_empty() or _zonas_img == null or area_nova >= _nomes_zonas().size():
		return
	var letra_z := LETRAS[area_nova]
	var cor := cor_zona(area_nova)
	var m := pincel_area / 2
	var mudou := false
	for y in range(maxi(0, centro.y - m), mini(grade.size(), centro.y - m + pincel_area)):
		var linha := str(grade[y])
		for x in range(maxi(0, centro.x - m), mini(linha.length(), centro.x - m + pincel_area)):
			if linha[x] != letra_z:
				linha = linha.substr(0, x) + letra_z + linha.substr(x + 1)
				_zonas_img.set_pixel(x, y, cor)
				mudou = true
		grade[y] = linha
	if mudou:
		_zonas_tex.update(_zonas_img)


func pegar_area(t: Vector2i) -> void:
	var grade: Array = continente.get("grade", [])
	if t.y < 0 or t.y >= grade.size() or t.x < 0 or t.x >= str(grade[t.y]).length():
		return
	area_nova = maxi(0, LETRAS.find(str(grade[t.y])[t.x]))
	_montar_painel()


func definir_nivel(nome: String, minimo: int, maximo: int) -> void:
	marcar()
	niveis[nome] = [minimo, maxi(minimo, maximo)]
	_carregar_zonas()
	tela.queue_redraw()


func _painel_area() -> void:
	painel.add_child(_rotulo("Pinte o continente com a área escolhida. Alt + clique pega a área debaixo do mouse. \"Mar\" apaga a área."))
	painel.add_child(_rotulo("Pincel: %d × %d tiles" % [pincel_area, pincel_area]))
	var s := HSlider.new()
	s.min_value = 1
	s.max_value = 31
	s.value = pincel_area
	s.value_changed.connect(func(v): pincel_area = int(v); _montar_painel())
	painel.add_child(s)
	var ops: Array = []
	var nomes := _nomes_zonas()
	for z in nomes.size():
		var img := Image.create(18, 18, false, Image.FORMAT_RGBA8)
		var cor := cor_zona(z)
		img.fill(Color(0.12, 0.3, 0.52) if z == 0 else Color(cor, 1.0))
		var f: Array = niveis.get(str(nomes[z]), [])
		ops.append([str(z), str(nomes[z]) + ((" · nv %d-%d" % [int(f[0]), int(f[1])]) if f.size() == 2 else ""), ImageTexture.create_from_image(img)])
	painel.add_child(_escolha_visual("area", ops, str(area_nova), func(v):
		area_nova = int(v)
		_montar_painel.call_deferred()))
	if area_nova <= 0 or area_nova >= nomes.size():
		return
	var nome := str(nomes[area_nova])
	var faixa: Array = niveis.get(nome, [1, 1])
	painel.add_child(_rotulo("Níveis dos monstros em \"%s\"" % nome, Color(1, 0.82, 0.4)))
	var caixas: Array = []
	for par in [["Mínimo ", int(faixa[0])], ["Máximo ", int(faixa[1])]]:
		var sp := SpinBox.new()
		sp.min_value = 1
		sp.max_value = 500
		sp.value = par[1]
		sp.prefix = par[0]
		painel.add_child(sp)
		caixas.append(sp)
	for sp in caixas:
		sp.value_changed.connect(func(_v): definir_nivel(nome, int(caixas[0].value), int(caixas[1].value)))
	if _zonas_centro.has(nome):
		painel.add_child(_botao("Ir até esta área", func(): ir_para(_zonas_centro[nome], "area")))
