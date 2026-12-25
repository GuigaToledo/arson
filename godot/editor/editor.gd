## Parte 9 de 9 de editor.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://editor/editor_novidades.gd"


# ------------------------------------------------------------ mouse e teclado
func _entrada(ev: InputEvent) -> void:
	if _entrada_extra(ev):
		return
	var mb := ev as InputEventMouseButton
	if mb:
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed:
				var antes := (mb.position - tela.size * 0.5) / zoom + cam
				zoom = clampf(zoom * (1.15 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), 0.06, 3.0)
				cam = antes - (mb.position - tela.size * 0.5) / zoom
				tela.queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_arrasto = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().gui_release_focus()
			if mb.pressed:
				_clicar(mb.position, mb.alt_pressed)
			else:
				_pintando = false
				if _movendo:
					_movendo = false
					_montar_painel()
		return
	var mm := ev as InputEventMouseMotion
	if mm:
		var g := na_grade(mm.position)
		_tile = Vector2i(floori(g.x), floori(g.y))
		if _arrasto:
			cam -= mm.relative / zoom
		elif _pintando:
			pintar_pincel(_tile, terreno)
		elif _movendo:
			if _marcar_ao_mover:
				_marcar_ao_mover = false
				marcar()
			mover_sel(g + _desloc)
		status.text = "x %.1f  y %.1f  ·  %s    |    %s" % [g.x, g.y, _nome_terreno(letra(_tile.x, _tile.y)), AJUDA]
		tela.queue_redraw()


# ------------------------------------------------------------ desenho
func _texto(p: Vector2, s: String, cor := Color.WHITE, tam := 12) -> void:
	if not camadas.nomes:
		return
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	tela.draw_string_outline(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color.BLACK)
	tela.draw_string(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _quadro(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([na_tela(r.position), na_tela(Vector2(r.end.x, r.position.y)), na_tela(r.end), na_tela(Vector2(r.position.x, r.end.y)), na_tela(r.position)])


func _tex_obj(nome: String) -> Texture2D:
	if not _mini.has(nome):
		var p := "res://assets/objetos/%s.png" % nome
		var novo := str(Cenario.EXEMPLO.get(nome, nome))
		if Cenario.dados().has(novo):  # árvores, pedras e mato: os desenhos novos do cenário
			p = Cenario.DIR + novo + ".webp"
		_mini[nome] = load(p) if ResourceLoader.exists(p) else null
	return _mini[nome]


func _desenhar() -> void:
	if _tex == null:
		return
	var o := na_tela(Vector2.ZERO)
	var ex := na_tela(Vector2(1, 0)) - o
	var ey := na_tela(Vector2(0, 1)) - o
	if not visao_jogo:  # na visão de jogo o cenário de verdade fica por baixo
		tela.draw_set_transform_matrix(Transform2D(ex, ey, o))
		tela.draw_texture(_tex, Vector2.ZERO)
		tela.draw_set_transform_matrix(Transform2D())
	# grade quando está perto
	if zoom >= 0.9 and not visao_jogo:
		var c := Vector2i(na_grade(tela.size * 0.5))
		var n := int(22.0 / zoom) + 6
		for x in range(maxi(0, c.x - n), mini(_w, c.x + n) + 1):
			tela.draw_line(na_tela(Vector2(x, maxi(0, c.y - n))), na_tela(Vector2(x, mini(linhas.size(), c.y + n))), Color(0, 0, 0, 0.18))
		for y in range(maxi(0, c.y - n), mini(linhas.size(), c.y + n) + 1):
			tela.draw_line(na_tela(Vector2(maxi(0, c.x - n), y)), na_tela(Vector2(mini(_w, c.x + n), y)), Color(0, 0, 0, 0.18))
	if not visao_jogo:
		_desenhar_zonas()
	# prédios
	for i in predios.size():
		var b: Dictionary = predios[i]
		var r := Rect2(b.x, b.y, b.w, b.h)
		var marcado: bool = str(sel.get("tipo", "")) == "predio" and sel.i == i
		var q := _quadro(r)
		if not visivel_quadro(q):
			continue
		if visao_jogo:  # só o contorno do que se pode mexer
			if ferramenta != "predio" and not marcado:
				continue
		else:
			tela.draw_colored_polygon(q.slice(0, 4), Color(0.9, 0.6, 0.35, 0.35 if ferramenta == "predio" else 0.18))
		tela.draw_polyline(q, Color(1, 0.9, 0.2) if marcado else Color(0.25, 0.12, 0.05), 3.0 if marcado else 1.5)
		if bool(b.get("porta", true)):
			var pp := _porta_de(b)
			var ao_longo := Vector2(0, 0.8) if bool(b.get("giro", false)) else Vector2(0.8, 0)
			tela.draw_line(na_tela(pp - ao_longo), na_tela(pp + ao_longo), Color(0.2, 1.0, 0.4), 4.0)
		if zoom > 0.22 or ferramenta == "predio":
			_texto(na_tela(r.get_center()), str(b.get("nome", b.id)), Color(1, 0.9, 0.75))
	if not visao_jogo:
		_desenhar_lojas()
	# objetos desenhados
	for ob in ([] if visao_jogo else cidade.get("objetos", [])):
		var p := na_tela(Vector2(ob.x, ob.y))
		if not visivel(p):
			continue
		var t := _tex_obj(str(ob.nome))
		if t != null and iso and zoom > 0.25:
			var dc: Array = Cenario.dados().get(str(Cenario.EXEMPLO.get(str(ob.nome), ob.nome)), [])
			var s: Vector2 = t.get_size() * (float(dc[2]) if dc.size() > 2 else 0.5) * float(ob.get("escala", 1.0)) * zoom
			# largura negativa desenha espelhado
			var canto := p - Vector2(s.x * 0.5, s.y * 0.88)
			if bool(ob.get("flip", false)):
				tela.draw_texture_rect(t, Rect2(canto, Vector2(-s.x, s.y)), false)
			else:
				tela.draw_texture_rect(t, Rect2(canto, s), false)
		else:
			tela.draw_circle(p, 3.0, Color(0.95, 0.85, 0.5))
	for l in ([] if visao_jogo else cidade.get("lampioes", [])):
		if visivel(na_tela(_v(l))):
			tela.draw_circle(na_tela(_v(l)), 3.5, Color(1.0, 0.7, 0.2))
	for pt in cidade.get("portoes", []):
		var rr: Array = pt.vao
		if (visao_jogo and ferramenta != "portao") or not visivel_quadro(_quadro(Rect2(rr[0], rr[1], rr[2], rr[3]))):
			continue
		tela.draw_polyline(_quadro(Rect2(rr[0], rr[1], rr[2], rr[3])), Color(0.9, 0.4, 1.0), 3.0)
	# rotas de quem anda
	if ferramenta == "pessoa" and camadas.rotas:
		var rotas: Array = []
		for chave in ["guardas", "moradores"]:
			for pe in cidade.get(chave, []):
				if pe.has("rota") and pe.rota.size() > 1:
					rotas.append([pe.rota, Color(0.5, 0.75, 1.0) if chave == "guardas" else Color(0.6, 1.0, 0.6)])
		rotas.append([cidade.get("viajante", []), Color(1.0, 0.75, 0.45)])
		for rt in rotas:
			var pts := PackedVector2Array()
			for pe2 in rt[0]:
				pts.append(na_tela(_v(pe2)))
			if pts.size() > 1:
				pts.append(pts[0])
				tela.draw_polyline(pts, Color(rt[1], 0.6), 1.5)
	_desenhar_monstros_fundo()
	# acampamentos e chefes sempre à vista na ferramenta deles
	for it in itens():
		var p2 := na_tela(it.pos)
		if not visivel(p2):
			continue
		var marcado2: bool = not sel.is_empty() and it.tipo == sel.tipo and it.i == sel.i and it.k == sel.get("k", 0)
		var cor := Color(1, 0.35, 0.3) if str(it.tipo) in ["chefe", "acampamento"] else (Color(1.0, 0.55, 0.15) if str(it.tipo) == "spawn" else Color(0.35, 0.9, 1.0))
		if it.tipo != "predio":
			tela.draw_circle(p2, 7.0 if marcado2 else 4.5, Color.BLACK)
			tela.draw_circle(p2, 5.5 if marcado2 else 3.2, Color(1, 0.95, 0.2) if marcado2 else cor)
			if marcado2 or (ferramenta != "movel" and ((ferramenta != "objeto" and zoom > 0.3) or zoom > 1.1)):
				_texto(p2 + Vector2(0, -10), str(it.nome))
	# pincel
	if ferramenta == "terreno" and _tile.x >= 0:
		var m := pincel / 2
		tela.draw_polyline(_quadro(Rect2(_tile.x - m, _tile.y - m, pincel, pincel)), Color(1, 1, 1, 0.9), 2.0)
	_desenhar_extras()


# ------------------------------------------------------------ teste sem janela
## Teste das telas de dados: só grava o que mudou; monstro, magia, item, drop e nascimento.
func _teste_dados() -> bool:
	carregar()
	var ler := func(n: String) -> String: return FileAccess.get_file_as_string(base + "/" + n)
	var intactos := {}
	for n in ARQUIVOS:
		intactos[n] = ler.call(n)
	var ok := salvar()
	for n in ARQUIVOS:
		ok = ok and ler.call(n) == intactos[n]
	print("EDITOR salvar sem mudar nao toca nos arquivos=", ok)
	modo_dados(true)
	dados.categoria = "monstros"
	dados.atual = "rato"
	dados.atualizar()
	var criou: bool = dados.duplicar("rato gigante")
	ok = ok and criou and monstros.has("rato_gigante")
	var m: Dictionary = monstros.rato_gigante
	m.hp = 999
	m["habilidades"] = [dados._catalogo()[0][2].duplicate(true)]
	m["itens_caem"] = [["classe.1.arcanista.cabeca", 0.5]]
	dados.atual = "rato"
	var travou: bool = not dados.apagar()
	dados._gravar_ajuste("magias", "fogo:1", "mana", 55.0, 12.0)
	dados._gravar_ajuste("classes", "fogo", "dano", 1.5, 1.0)
	dados._gravar_ajuste("classes", "agua", "dano", 1.0, 1.0)
	dados.categoria = "itens"
	dados.atual = "classe.1.arcanista.cabeca"
	var item: bool = dados.duplicar("capuz_real")
	ok = ok and item and travou and ajustes.itens.capuz_real.base == "classe.1.arcanista.cabeca" and not ajustes.classes.has("agua") and ItemDB.get_item("capuz_real") != null
	modo_dados(false)
	ferramenta = "spawn"
	spawn_novo = "rato_gigante"
	spawn_elite = true
	criar(Vector2(320.5, 346.5))
	ok = ok and salvar()
	carregar()
	ok = ok and int(monstros.rato_gigante.hp) == 999 and monstros.rato_gigante.itens_caem.size() == 1 and float(ajustes.magias["fogo:1"].mana) == 55.0
	ok = ok and spawns.size() >= 1 and str(spawns[-1].tipo) == "rato_gigante" and bool(spawns[-1].elite)
	ok = ok and ler.call("quests.json") == intactos["quests.json"] and ler.call("saque.json") == intactos["saque.json"]
	var erros := verificar()
	print("EDITOR dados: verificacao=", erros, " ajustes=", JSON.stringify(ajustes).left(200))
	spawns[-1].tipo = "nao_existe"
	ok = ok and verificar().size() > erros.size()
	desfazer()
	carregar()
	var outro := FileAccess.get_file_as_string(base + "/quests.json") + " "
	var fq := FileAccess.open(base + "/quests.json", FileAccess.WRITE)
	fq.store_string(outro)
	fq.close()
	quests[0].xp = 12345
	var recusou: bool = not salvar() and FileAccess.get_file_as_string(base + "/quests.json") == outro
	print("EDITOR recusa gravar por cima=", recusou)
	ok = ok and recusou
	print("EDITOR dados=", ok)
	carregar()
	return ok


## --teste-editor: trabalha numa CÓPIA dos dados (user://editor_teste), nunca nos de verdade.
func _teste() -> void:
	var destino := "user://editor_teste"
	DirAccess.make_dir_recursive_absolute(destino + "/maps")
	for a in ARQUIVOS + ["tipos_predio.json", "ilhas.json", "lojas_interior.json", "interiores.json", "peles_predio.json", "peixes.json", "metais.json", "madeiras.json"]:
		DirAccess.copy_absolute("res://data/" + a, destino + "/" + a)
	base = destino
	carregar()
	var antes := "\n".join(linhas)
	var jantes := JSON.stringify([predios, cidade, regioes, acampamentos])
	var ok := salvar()
	carregar()
	ok = ok and "\n".join(linhas) == antes and JSON.stringify([predios, cidade, regioes, acampamentos]) == jantes
	print("EDITOR ida e volta sem mudar nada=", ok)
	var erros := verificar()
	print("EDITOR verificacao do mapa atual: ", erros)
	var e0 := erros.size()
	for f in FERRAMENTAS:
		ferramenta = f[0]
		_montar_painel()
		centrar(Vector2(289, 364))
		await get_tree().process_frame
		await get_tree().process_frame
	ferramenta = "terreno"
	terreno = "~"
	pincel = 3
	_clicar(na_tela(Vector2(320.5, 345.5)), false)
	_pintando = false
	var pintou := letra(320, 345) == "~" and letra(319, 344) == "~"
	desfazer()
	pintou = pintou and letra(320, 345) != "~"
	print("EDITOR pintar e desfazer=", pintou)
	ok = ok and pintou
	ferramenta = "objeto"
	objeto_novo = "barril"
	var n: int = cidade.objetos.size()
	criar(Vector2(320.0, 346.0))
	mover_sel(Vector2(322.0, 347.0))
	var obj: Dictionary = cidade.objetos[n]
	ok = ok and cidade.objetos.size() == n + 1 and absf(float(obj.x) - 322.0) < 0.01 and absf(float(obj.cx) - 321.65) < 0.02
	ferramenta = "predio"
	var casa := -1
	for i in predios.size():
		if str(predios[i].id) == "casa_13":
			casa = i
	var de := Vector2i(int(predios[casa].x), int(predios[casa].y))
	marcar()
	mover_predio(casa, de + Vector2i(0, -1))
	ok = ok and letra(de.x, de.y - 1) == "I" and letra(de.x, de.y + int(predios[casa].h) - 1) != "I"
	desfazer()
	ferramenta = "chefe"
	chefe_novo = "acampamento"
	criar(Vector2(320.0, 352.0))
	ok = ok and acampamentos.size() > 0 and acampamentos[-1].has("pos")
	ferramenta = "pessoa"
	modelo_novo = "viajante"
	criar(Vector2(300.0, 350.0))
	ok = ok and str(cidade.moradores[-1].modelo) == "viajante"
	apagar()
	# muralha em volta do templo: a verificação precisa reclamar
	ferramenta = "terreno"
	marcar()
	var pt0 := Vector2i(_porta_de(predios[predios.map(func(q): return str(q.id)).find("templo")], -1.5))
	for x in range(pt0.x - 3, pt0.x + 4):
		for y in range(pt0.y - 3, pt0.y + 4):
			if Vector2i(x, y) != pt0:
				pintar(x, y, "M")
	ok = ok and verificar().size() > e0
	desfazer()
	# portão encaixado na muralha, movido, virado e apagado
	ferramenta = "portao"
	vao_novo = 2
	var ng: int = cidade.portoes.size()
	criar(Vector2(258.0, 296.5))
	var pv: Array = cidade.portoes[-1].vao
	var g1: bool = cidade.portoes.size() == ng + 1 and int(pv[2]) == 2 and int(pv[1]) == 296 and letra(int(pv[0]), 296) == "#" and letra(int(pv[0]) + 1, 296) == "#"
	mover_sel(Vector2(264.0, 296.5))
	g1 = g1 and letra(int(pv[0]), 296) == "M" and letra(int(cidade.portoes[-1].vao[0]), 296) == "#"
	var agora: Array = cidade.portoes[-1].vao.duplicate()
	apagar()  # pede confirmação: nada some sem o "sim"
	g1 = g1 and cidade.portoes.size() == ng + 1 and is_instance_valid(_dlg_portao)
	_apagar_portao(sel.i)
	g1 = g1 and cidade.portoes.size() == ng and letra(int(agora[0]), 296) == "M"
	criar(Vector2(332.0, 360.0))
	g1 = g1 and cidade.portoes.size() == ng
	print("EDITOR portao=", g1)
	ferramenta = "predio"
	sel = {"tipo": "predio", "i": casa, "k": 0}
	var antes_b: Dictionary = predios[casa].duplicate()
	girar()
	var b2: Dictionary = predios[casa]
	var g2: bool = int(b2.w) == int(antes_b.h) and int(b2.h) == int(antes_b.w) and bool(b2.giro) and letra(int(b2.x + b2.w) - 1, int(b2.y)) == "I"
	g2 = g2 and _porta_de(b2).x == float(b2.x + b2.w)
	girar()
	g2 = g2 and not bool(predios[casa].giro) and int(predios[casa].w) == int(antes_b.w)
	print("EDITOR girar predio=", g2)
	ferramenta = "objeto"
	sel = {"tipo": "objeto", "i": n, "k": 0}
	var w0: float = float(cidade.objetos[n].w)
	var h0: float = float(cidade.objetos[n].h)
	girar()
	var g3: bool = bool(cidade.objetos[n].flip) and is_equal_approx(float(cidade.objetos[n].w), h0) and is_equal_approx(float(cidade.objetos[n].h), w0)
	print("EDITOR girar objeto=", g3)
	ok = ok and g1 and g2 and g3
	sel = {}
	ok = ok and salvar()
	carregar()
	ok = ok and cidade.objetos.size() == n + 1 and acampamentos[-1].has("pos")
	print("EDITOR salvo e relido: objetos=", cidade.objetos.size(), " acampamentos=", acampamentos.size())
	ok = _teste_dados() and ok
	await get_tree().process_frame
	for c in dados.CATEGORIAS:
		dados.categoria = c[0]
		dados.atual = ""
		dados.atualizar()
		var ents: Array = dados._entradas()
		for k in [0, ents.size() / 2, ents.size() - 1]:
			if k >= 0 and k < ents.size():
				dados.atual = str(ents[k][0])
				dados._montar()
				await get_tree().process_frame
		print("EDITOR tela ", c[0], " entradas=", ents.size(), " campos=", dados._form.get_child_count())
		ok = ok and not ents.is_empty() and dados._form.get_child_count() > 1
	# mundo novo: áreas, portais, imagem do monstro, nível e queda própria de um monstro posto
	carregar()
	var mundo_ok: bool = _zonas_centro.size() >= 20 and _portais_campo.size() >= 10 and _zonas_tex != null and linhas.size() >= 600 and _w >= 600
	var img_ok: bool = imagem_monstro("esqueleto") != null
	ferramenta = "spawn"
	spawn_novo = "esqueleto"
	spawn_nivel = 77
	criar(Vector2(320.5, 346.5))
	spawn_nivel = 0
	var sp_i: int = spawns.size() - 1
	var nasceu: bool = int(spawns[sp_i].get("nivel", 0)) == 77 and str(spawns[sp_i].tipo) == "esqueleto"
	sel = {"tipo": "spawn", "i": sp_i, "k": 0}
	_montar_painel()
	spawns[sp_i]["saque"] = [["osso", 0.9]]
	spawns[sp_i]["itens"] = [["classe.1.necromancer.cabeca", 0.5]]
	_montar_painel()
	var painel_ok: bool = painel.get_child_count() > 8
	ok = ok and salvar()
	carregar()
	var grav: Dictionary = spawns[sp_i]
	var queda_ok: bool = int(grav.nivel) == 77 and grav.saque.size() == 1 and str(grav.saque[0][0]) == "osso" and grav.itens.size() == 1
	# moradores de casa: mover grava "pos"; dois no mesmo lugar são apontados pela verificação
	ferramenta = "pessoa"
	var hi := -1
	for q in cidade.moradores.size():
		if str(cidade.moradores[q].nome).begins_with("Dona Hilda"):
			hi = q
	var antes_h := lugar_morador(cidade.moradores[hi])
	sel = {"tipo": "moradores", "i": hi, "k": -1}
	mover_sel(antes_h + Vector2(1.0, 1.0))
	var casa_ok: bool = cidade.moradores[hi].has("pos") and not cidade.moradores[hi].has("desvio") and lugar_morador(cidade.moradores[hi]).distance_to(antes_h + Vector2(1.0, 1.0)) < 0.6
	var tarek: Dictionary = cidade.moradores.filter(func(q): return str(q.nome).begins_with("Tarek"))[0]
	cidade.moradores[hi]["pos"] = _a(lugar_morador(tarek))
	var junto: bool = Array(verificar()).any(func(e): return str(e).contains("no mesmo lugar"))
	cidade.moradores[hi]["pos"] = _a(antes_h)
	var limpo: bool = not Array(verificar()).any(func(e): return str(e).contains("no mesmo lugar") or str(e).contains("rota de"))
	print("EDITOR moradores: mover=", casa_ok, " sobrepostos apontados=", junto, " dados sem problema=", limpo, " hilda=", antes_h, " tarek=", lugar_morador(tarek))
	ok = ok and casa_ok and junto and limpo
	ferramenta = "ponto"
	ponto_novo = "plantacao"
	criar(Vector2(330.5, 350.5))
	ponto_novo = "criadouro"
	criar(Vector2(335.5, 356.5))
	sel = {"tipo": "criadouro", "i": 0, "k": 0}
	mover_sel(Vector2(336.5, 357.5))
	var ests: bool = itens().filter(func(it): return str(it.tipo) in ["plantacao", "criadouro"]).size() == 2
	ok = ok and salvar()
	carregar()
	ests = ests and cidade.plantacao == [330.5, 350.5] and cidade.criadouro == [336.5, 357.5]
	ponto_novo = "runa"
	runa_nova = "gelo"
	criar(Vector2(325.5, 350.5))
	sel = {"tipo": "runa", "i": 0, "k": 0}
	mover_sel(Vector2(327.5, 352.5))
	var runas_ok: bool = itens().filter(func(it): return str(it.tipo) == "runa").size() == 8
	ok = ok and salvar()
	carregar()
	runas_ok = runas_ok and cidade.runas.gelo == [325.5, 350.5] and cidade.runas.fogo == [327.5, 352.5]
	print("EDITOR runas=", runas_ok, " ", cidade.get("runas"))
	ok = ok and runas_ok
	print("EDITOR estacoes (plantacao e criadouro)=", ests, " ", cidade.get("plantacao"), cidade.get("criadouro"))
	ok = ok and ests
	print("EDITOR mundo=", mundo_ok, " imagem=", img_ok, " spawn com nivel=", nasceu, " painel=", painel_ok, " queda gravada=", queda_ok, " areas=", _zonas_centro.size(), " portais=", _portais_campo.size())
	ok = ok and mundo_ok and img_ok and nasceu and painel_ok and queda_ok
	ok = (await load("res://editor/editor_teste_novos.gd").rodar(self)) and ok
	print("EDITOR OK" if ok else "EDITOR FALHOU")
	get_tree().quit()


# ------------------------------------------------------------ janela
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var win := get_window()
	win.title = "Arson — Editor de Mapa"
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	win.content_scale_factor = 1.0
	if DisplayServer.get_name() != "headless":
		win.mode = Window.MODE_MAXIMIZED
	var fundo := ColorRect.new()
	fundo.color = Color(0.07, 0.07, 0.09)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var raiz := VBoxContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	var topo := HFlowContainer.new()  # quebra em duas linhas em tela estreita
	topo.add_theme_constant_override("h_separation", 8)
	raiz.add_child(topo)
	_btn_modo = _botao("▶ Monstros, personagens e jogo", func(): modo_dados(not dados.visible))
	_btn_modo.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	topo.add_child(_btn_modo)
	for b in [["Salvar", func(): _salvar_com_aviso()], ["Desfazer", func(): desfazer()], ["Refazer", func(): refazer()], ["Verificar", func(): _mostrar_verificacao()],
			["Trocar visão", func(): _trocar_visao()], ["Ir para a cidade", func(): centrar(Vector2(289, 364))], ["Dados (texto)", func(): _janela_texto()],
			["Testar no jogo", func(): _testar()], ["Publicar", func(): _confirmar_publicar()], ["Recarregar", func(): carregar(); _montar_painel(); tela.queue_redraw(); if dados.visible: dados.atualizar()],
			["Verificar GitHub", func(): _verificar_github()], ["Atualizar do GitHub", func(): _atualizar_do_github()]]:
		topo.add_child(_botao(b[0], b[1]))
	_montar_barra(topo)
	aviso = Label.new()
	aviso.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	aviso.clip_text = true
	aviso.custom_minimum_size = Vector2(470, 0)
	topo.add_child(aviso)
	var meio := HBoxContainer.new()
	_meio = meio
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(meio)
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(290, 0)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	meio.add_child(rol)
	painel = VBoxContainer.new()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(painel)
	tela = Control.new()
	tela.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tela.clip_contents = true
	tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tela.draw.connect(_desenhar)
	tela.gui_input.connect(_entrada)
	meio.add_child(tela)
	_montar_minimapa()
	dados = EditorDados.new()
	dados.ed = self
	dados.visible = false
	raiz.add_child(dados)
	status = Label.new()
	status.text = AJUDA
	status.clip_text = true
	raiz.add_child(status)
	# Carrega local primeiro para poder comparar
	carregar()
	_montar_painel()
	await get_tree().process_frame
	centrar(Vector2(289, 364))
	# Atualização automática do GitHub ao abrir (não bloqueia a UI) — pula em testes
	if not args.has("--teste-editor"):
		_atualizar_github_automatico()
		retomar_acompanhamento()
	if args.has("--teste-editor"):
		_teste()


func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed:
		return
	if _tecla_extra(k):
		return
	if k.ctrl_pressed and k.keycode == KEY_Z:
		desfazer()
	elif k.ctrl_pressed and k.keycode == KEY_S:
		_salvar_com_aviso()
	elif dados.visible:
		return
	elif k.keycode == KEY_DELETE:
		apagar()
	elif k.keycode == KEY_V:
		_trocar_visao()
	elif k.keycode == KEY_R:
		girar()
	tela.queue_redraw()


func _process(delta: float) -> void:
	_processar_vista(delta)
	if tela == null or dados.visible or get_viewport().gui_get_focus_owner() != null:
		return
	var d := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D): d.x += 1
	if Input.is_physical_key_pressed(KEY_W): d.y -= 1
	if Input.is_physical_key_pressed(KEY_S) and not Input.is_physical_key_pressed(KEY_CTRL): d.y += 1
	if d != Vector2.ZERO:
		cam += d * delta * 700.0 / zoom
		tela.queue_redraw()
