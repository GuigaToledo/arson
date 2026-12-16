## Parte 3b: o mundo novo (áreas com nível, portais), imagens do que está selecionado e a queda
## própria de cada monstro posto no mapa. Fica entre editor_p3.gd e editor.gd na cadeia de herança.
extends "res://editor/editor_p3.gd"

const LETRAS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij"
var mostrar_zonas := true
var _zonas_tex: ImageTexture
var _zonas_centro := {}   # nome da área -> centro (tiles)
var _zonas_faixa := {}    # nome da área -> [nível mínimo, máximo]
var _portais_campo := {}  # nome da área -> onde fica o portal dela
var _ilhas_pts: Array = []
var _previas := {}


func carregar() -> void:
	super()
	_carregar_zonas()


## Áreas do continente (continente.json), com os níveis de cada uma (niveis_zonas.json) e onde o jogo
## põe o portal de cada área (o ponto da área mais perto do meio dela, como em viagem.gd).
func _carregar_zonas() -> void:
	_zonas_tex = null
	_zonas_centro = {}
	_portais_campo = {}
	_ilhas_pts = []
	var cont: Dictionary = _json("continente.json", {})
	var grade: Array = cont.get("grade", [])
	var nomes: Array = cont.get("zonas", [])
	_zonas_faixa = _json("niveis_zonas.json", {})
	if grade.is_empty() or nomes.is_empty():
		return
	var ilhas_json: Dictionary = _json("ilhas.json", {})
	var das_ilhas: Array = (ilhas_json.get("ilhas", []) as Array).map(func(i): return str(i.nome))
	if ilhas_json.has("portal_cidade"):
		_ilhas_pts.append(["Portal das ilhas", _v(ilhas_json.portal_cidade)])
	if ilhas_json.has("chegada"):
		_ilhas_pts.append(["Chegada nas ilhas", _v(ilhas_json.chegada)])
	var altura := grade.size()
	var largura := str(grade[0]).length()
	var img := Image.create(largura, altura, false, Image.FORMAT_RGBA8)
	var soma := {}
	var qtd := {}
	var amostras := {}
	for y in altura:
		var linha := str(grade[y])
		for x in linha.length():
			var z := LETRAS.find(linha[x])
			if z <= 0 or z >= nomes.size():
				continue
			img.set_pixel(x, y, Color.from_hsv(fposmod(float(z) * 0.381966, 1.0), 0.65, 0.95, 0.38))
			var n := str(nomes[z])
			soma[n] = Vector2(soma.get(n, Vector2.ZERO)) + Vector2(x, y)
			qtd[n] = int(qtd.get(n, 0)) + 1
			if y % 3 == 0 and x % 3 == 0:
				if not amostras.has(n):
					amostras[n] = []
				amostras[n].append(Vector2(x, y))
	_zonas_tex = ImageTexture.create_from_image(img)
	for n in soma:
		var centro: Vector2 = Vector2(soma[n]) / float(qtd[n])
		_zonas_centro[n] = centro
		if not _zonas_faixa.has(n) or das_ilhas.has(n) or not amostras.has(n):
			continue
		var melhor: Vector2 = amostras[n][0]
		for v: Vector2 in amostras[n]:
			if v.distance_to(centro) < melhor.distance_to(centro):
				melhor = v
		_portais_campo[n] = melhor + Vector2(0.5, 0.5)


func _desenhar_zonas() -> void:
	if not mostrar_zonas or _zonas_tex == null:
		return
	var o := na_tela(Vector2.ZERO)
	tela.draw_set_transform_matrix(Transform2D(na_tela(Vector2(1, 0)) - o, na_tela(Vector2(0, 1)) - o, o))
	tela.draw_texture(_zonas_tex, Vector2.ZERO)
	tela.draw_set_transform_matrix(Transform2D())
	if zoom < 0.12:
		return
	for n in _zonas_centro:
		var f: Array = _zonas_faixa.get(n, [])
		var rot: String = str(n) + ((" · nv %d-%d" % [int(f[0]), int(f[1])]) if f.size() == 2 else "")
		_texto_loja(na_tela(_zonas_centro[n]), rot, Color(1, 1, 1))
	for n in _portais_campo:
		var p := na_tela(_portais_campo[n])
		tela.draw_circle(p, 6.5, Color.BLACK)
		tela.draw_circle(p, 4.5, Color(0.3, 0.9, 0.7))
		if zoom > 0.3:
			_texto_loja(p + Vector2(0, -10), "Portal: " + str(n), Color(0.5, 1, 0.85))
	for par in _ilhas_pts:
		var q := na_tela(par[1])
		tela.draw_circle(q, 6.5, Color.BLACK)
		tela.draw_circle(q, 4.5, Color(0.75, 0.45, 1.0))
		_texto_loja(q + Vector2(0, -10), str(par[0]), Color(0.85, 0.65, 1.0))


func _montar_painel() -> void:
	super()
	var cb := CheckBox.new()
	cb.text = "Mostrar áreas, níveis e portais"
	cb.button_pressed = mostrar_zonas
	cb.focus_mode = Control.FOCUS_NONE
	cb.toggled.connect(func(v): mostrar_zonas = v; tela.queue_redraw())
	painel.add_child(cb)
	painel.move_child(cb, 0)


# ------------------------------------------------------------ imagens do que está selecionado
## Primeiro quadro parado do monstro (ou null se ele não tem desenho próprio).
func imagem_monstro(tipo: String) -> Texture2D:
	if _previas.has(tipo):
		return _previas[tipo]
	var tex: Texture2D = null
	var sp := str(monstros.get(tipo, {}).get("sprite", ""))
	if sp != "" and FileAccess.file_exists(sp):
		var j = JSON.parse_string(FileAccess.get_file_as_string(sp))
		var folha = load(sp.get_base_dir() + "/idle.webp")
		if j is Dictionary and folha is Texture2D and j.get("anims", {}).has("idle"):
			var q: Array = j.anims.idle.quadro
			var at := AtlasTexture.new()
			at.atlas = folha
			at.region = Rect2(0, 0, float(q[0]), float(q[1]))
			tex = at
	_previas[tipo] = tex
	return tex


## Caixa com a imagem e uma legenda, para o topo do painel.
func previa(tex: Texture2D, legenda: String) -> Control:
	var v := VBoxContainer.new()
	if tex != null:
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(260, 150)
		v.add_child(r)
	v.add_child(_rotulo(legenda, Color(1, 0.9, 0.6)))
	return v


func previa_monstro(tipo: String) -> Control:
	var m: Dictionary = monstros.get(tipo, {})
	var leg := "%s · nível %d · vida %d · ataque %s" % [_nome_monstro(tipo), int(m.get("nivel", 1)), int(m.get("hp", 0)), str(m.get("atk", 0))]
	return previa(imagem_monstro(tipo), leg + ("" if imagem_monstro(tipo) != null else "\n(sem imagem própria)"))


# ------------------------------------------------------------ nível e queda de um monstro posto
func _nome_material(id: String) -> String:
	return str(saque.get(id, {}).get("nome", id))


## Painel de um monstro posto no mapa: nível dele e o que ele deixa cair.
func painel_spawn(sp: Dictionary) -> void:
	var tipo := str(sp.tipo)
	var base_nv := int(monstros.get(tipo, {}).get("nivel", 1))
	painel.add_child(previa_monstro(tipo))
	if sp.has("gerado"):
		painel.add_child(_rotulo("Posto pelo gerador do mundo: se o gerador rodar de novo, esta posição é refeita.", Color(1, 0.7, 0.4)))
	var nv := SpinBox.new()
	nv.min_value = 0
	nv.max_value = 250
	nv.value = float(sp.get("nivel", 0))
	nv.prefix = "Nível "
	nv.value_changed.connect(func(v):
		marcar()
		if int(v) <= 0:
			sp.erase("nivel")
		else:
			sp["nivel"] = int(v)
		tela.queue_redraw())
	painel.add_child(_rotulo("Nível deste monstro (0 = o da área; o do tipo é %d)" % base_nv))
	painel.add_child(nv)
	painel.add_child(HSeparator.new())
	painel.add_child(_rotulo("O que ele deixa cair", Color(1, 0.82, 0.4)))
	if not (sp.get("saque") is Array):
		var tipo_saque: Array = monstros.get(tipo, {}).get("saque", [])
		var linhas_t: Array = tipo_saque.map(func(p): return "%s · %d%%" % [_nome_material(str(p[0])), int(round(float(p[1]) * 100.0))])
		painel.add_child(_rotulo("Igual ao do tipo:\n" + ("\n".join(linhas_t) if not linhas_t.is_empty() else "nada")))
		painel.add_child(_botao("Mudar a queda só deste monstro", func():
			marcar()
			sp["saque"] = tipo_saque.duplicate(true)
			sp["itens"] = (monstros.get(tipo, {}).get("itens_caem", []) as Array).duplicate(true)
			_montar_painel()))
		return
	painel.add_child(_rotulo("Materiais (chance de 0 a 1)"))
	var lista: Array = sp.saque
	for k in lista.size():
		painel.add_child(_linha_queda(lista, k, _nome_material(str(lista[k][0]))))
	var mats: Array = []
	for id in saque:
		mats.append([id, _nome_material(str(id))])
	mats.sort_custom(func(a, b): return str(a[1]) < str(b[1]))
	var escolhido := [mats[0][0] if not mats.is_empty() else ""]
	painel.add_child(_escolha(mats, str(escolhido[0]), func(v): escolhido[0] = v))
	painel.add_child(_botao("Adicionar material", func():
		if str(escolhido[0]) == "":
			return
		marcar()
		lista.append([escolhido[0], 0.25])
		_montar_painel()))
	painel.add_child(_rotulo("Itens (id do item, chance de 0 a 1)"))
	if not (sp.get("itens") is Array):
		sp["itens"] = []
	var itens: Array = sp.itens
	for k in itens.size():
		var it0 = ItemDB.get_item(str(itens[k][0]))
		painel.add_child(_linha_queda(itens, k, str(it0.display_name) if it0 != null else str(itens[k][0])))
	var novo_id := LineEdit.new()
	novo_id.placeholder_text = "id do item (ex.: elmo_ferro)"
	painel.add_child(novo_id)
	painel.add_child(_botao("Adicionar item", func():
		var id := novo_id.text.strip_edges()
		if ItemDB.get_item(id) == null:
			_diz("Item \"%s\" não existe." % id)
			return
		marcar()
		itens.append([id, 0.1])
		_montar_painel()))
	painel.add_child(_botao("Voltar à queda do tipo", func():
		marcar()
		sp.erase("saque")
		sp.erase("itens")
		_montar_painel()))


func _linha_queda(lista: Array, k: int, nome: String) -> Control:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = nome
	l.custom_minimum_size = Vector2(120, 0)
	l.clip_text = true
	h.add_child(l)
	var s := SpinBox.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = float(lista[k][1])
	s.value_changed.connect(func(v): marcar(); lista[k][1] = v)
	h.add_child(s)
	h.add_child(_botao("✕", func():
		marcar()
		lista.remove_at(k)
		_montar_painel()))
	return h
