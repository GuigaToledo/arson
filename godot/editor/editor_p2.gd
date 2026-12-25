## Parte 2 de 4 de editor.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://editor/editor_p1.gd"


func criar(g: Vector2) -> void:
	if ferramenta == "portao":
		var novo := vao_na_muralha(g, vao_novo)
		if novo.is_empty():
			_diz("Clique em cima de uma muralha para abrir o portão (ou desenhe uma em Terreno → Muralha).")
			return
		marcar()
		if not cidade.has("portoes"):
			cidade["portoes"] = []
		cidade.portoes.append(novo)
		_muro(novo.vao, "#")
		sel = {"tipo": "portoes", "i": cidade.portoes.size() - 1, "k": 0}
		_montar_painel()
		return
	marcar()
	match ferramenta:
		"objeto":
			var tam := _tamanho(objeto_novo)
			if not cidade.has("objetos"):
				cidade["objetos"] = []
			var x := snappedf(g.x, 0.1)
			var y := snappedf(g.y, 0.1)
			if giro_novo:
				tam = Vector2(tam.y, tam.x)
			cidade.objetos.append({"nome": objeto_novo, "x": x, "y": y, "cx": snappedf(x - tam.x * 0.5, 0.01), "cy": snappedf(y - tam.y * 0.5, 0.01),
				"w": tam.x, "h": tam.y, "flip": giro_novo, "sombra": true, "escala": 1})
			sel = {"tipo": "objeto", "i": cidade.objetos.size() - 1, "k": 0}
		"predio":
			var t: Dictionary = tipos.get(predio_novo, {})
			var tw := 7
			var th := 6
			for b0 in predios:
				if str(b0.tipo) == predio_novo:
					tw = int(b0.w)
					th = int(b0.h)
					break
			if t.has("w"):
				tw = int(t.w)
				th = int(t.h)
			if giro_novo:
				var troca := tw
				tw = th
				th = troca
			var n := 1
			while predios.any(func(q): return str(q.id) == "%s_%d" % [predio_novo, n]):
				n += 1
			var b := {"id": "%s_%d" % [predio_novo, n], "tipo": predio_novo, "x": clampi(roundi(g.x - tw * 0.5), 0, _w - tw), "y": clampi(roundi(g.y - th * 0.5), 0, linhas.size() - th), "w": tw, "h": th}
			if giro_novo:
				b["giro"] = true
			predios.append(b)
			_piso(b, "I")
			_tex.update(_img)
			sel = {"tipo": "predio", "i": predios.size() - 1, "k": 0}
		"ponto":
			match ponto_novo:
				"lampioes", "bonecos":
					if not cidade.has(ponto_novo):
						cidade[ponto_novo] = []
					cidade[ponto_novo].append(_a(g))
				"praca":
					cidade.praca.centro = _a(g)
				"pescador":
					cidade.pescador = _a(g)
				"runa":
					por_runa(runa_nova, g)
					sel = {"tipo": "runa", "i": Runas.ELEMENTOS.find(runa_nova), "k": 0}
				"plantacao", "criadouro":
					cidade[ponto_novo] = _a(g)
					sel = {"tipo": ponto_novo, "i": 0, "k": 0}
		"pessoa":
			var nome := "Morador %d" % (cidade.moradores.size() + 1)
			if modelo_novo == "guarda":
				cidade.guardas.append({"nome": "Guarda %d" % (cidade.guardas.size() + 1), "rota": [_a(g)], "face": "S"})
				sel = {"tipo": "guardas", "i": cidade.guardas.size() - 1, "k": 0}
			else:
				cidade.moradores.append({"nome": nome, "modelo": modelo_novo, "rota": [_a(g), _a(g + Vector2(3, 0))]})
				sel = {"tipo": "moradores", "i": cidade.moradores.size() - 1, "k": 0}
		"spawn":
			spawns.append({"tipo": spawn_novo, "pos": _a(g), "elite": spawn_elite, "respawn": spawn_volta})
			if spawn_nivel > 0:
				spawns[-1]["nivel"] = spawn_nivel
			sel = {"tipo": "spawn", "i": spawns.size() - 1, "k": 0}
		"chefe":
			if chefe_novo == "acampamento":
				acampamentos.append({"nome": "Acampamento %d" % (acampamentos.size() + 1), "area": "vila", "pos": _a(g),
					"monstros": ["bandido_novato", "bandido_novato", "bandido"], "lider": "bandido", "titulo": "Líder"})
				sel = {"tipo": "acampamento", "i": acampamentos.size() - 1, "k": 0}
			elif chefe_novo != "" and not regioes.is_empty():
				# entra na região do chefe mais próximo
				var alvo := 0
				var md := 1.0e9
				for i in regioes.size():
					for c in regioes[i].get("chefes", []):
						var d := _v(c.pos).distance_to(g)
						if d < md:
							md = d
							alvo = i
				if not regioes[alvo].has("chefes"):
					regioes[alvo]["chefes"] = []
				regioes[alvo].chefes.append({"tipo": chefe_novo, "pos": _a(g)})
				sel = {"tipo": "chefe", "i": alvo, "k": regioes[alvo].chefes.size() - 1}
	_montar_painel()


## Lugar da pedra rúnica `i`: o gravado no cidade.json ou o anel de sempre em volta da cidade (oficina.gd).
func lugar_runa(i: int) -> Vector2:
	var postas: Dictionary = cidade.get("runas", {})
	var el: String = Runas.ELEMENTOS[i]
	if postas.has(el):
		return Vector2(float(postas[el][0]), float(postas[el][1]))
	var centro := Vector2(CIDADE_MURADA.position) + Vector2(CIDADE_MURADA.size) * 0.5
	var ang := TAU * i / Runas.ELEMENTOS.size() + 0.4
	return (centro + Vector2(cos(ang) * 33.0, sin(ang) * 49.0)).floor() + Vector2(0.5, 0.5)


func por_runa(el: String, g: Vector2) -> void:
	if not cidade.has("runas"):
		cidade["runas"] = {}
	cidade.runas[el] = _a(g)


func apagar() -> void:
	if sel.is_empty():
		return
	marcar()
	var i: int = sel.i
	match str(sel.tipo):
		"portoes":
			_muro(cidade.portoes[i].vao, "M")
			cidade.portoes.remove_at(i)
		"objeto", "lampioes", "bonecos":
			var chave := "objetos" if sel.tipo == "objeto" else str(sel.tipo)
			cidade[chave].remove_at(i)
		"predio":
			_piso(predios[i], "#" if CIDADE_MURADA.has_point(Vector2i(int(predios[i].x), int(predios[i].y))) else ".")
			_tex.update(_img)
			predios.remove_at(i)
		"guardas", "moradores":
			var p: Dictionary = cidade[sel.tipo][i]
			if p.has("rota") and p.rota.size() > 1 and int(sel.k) > 0:
				p.rota.remove_at(sel.k)
			else:
				cidade[sel.tipo].remove_at(i)
		"viajante":
			if cidade.viajante.size() > 2:
				cidade.viajante.remove_at(sel.k)
		"praca":
			if i >= 0:
				cidade.praca.caminho.remove_at(i)
		"spawn":
			spawns.remove_at(i)
		"chefe":
			regioes[i].chefes.remove_at(sel.k)
		"acampamento":
			acampamentos.remove_at(i)
	sel = {}
	_montar_painel()


func _botao(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _rotulo(t: String, cor := Color(0.85, 0.82, 0.75)) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(260, 0)
	l.add_theme_color_override("font_color", cor)
	return l


func _escolha(opcoes: Array, atual: String, ao_mudar: Callable) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	for i in opcoes.size():
		o.add_item(str(opcoes[i][1]))
		if str(opcoes[i][0]) == atual:
			o.selected = i
	o.item_selected.connect(func(i): ao_mudar.call(str(opcoes[i][0])))
	return o


## Gira o selecionado: prédio vira a porta para o outro lado; objeto é espelhado.
func girar() -> void:
	var tipo_sel := str(sel.get("tipo", ""))
	if tipo_sel == "predio":
		marcar()
		var b: Dictionary = predios[sel.i]
		var meio := Vector2(b.x + b.w * 0.5, b.y + b.h * 0.5)
		var nw := int(b.h)
		var nh := int(b.w)
		var nx := clampi(roundi(meio.x - nw * 0.5), 0, _w - nw)
		var ny := clampi(roundi(meio.y - nh * 0.5), 0, linhas.size() - nh)
		_piso(b, "#" if CIDADE_MURADA.has_point(Vector2i(int(b.x), int(b.y))) else ".")
		b.x = nx
		b.y = ny
		b.w = nw
		b.h = nh
		# quatro direções: a cada giro o desenho espelha; de dois em dois a porta troca de parede
		if bool(b.get("giro", false)):
			b["atras"] = not bool(b.get("atras", false))
		b["giro"] = not bool(b.get("giro", false))
		_piso(b, "I")
		_tex.update(_img)
	elif tipo_sel == "objeto":
		marcar()
		_girar_objeto(cidade.objetos[sel.i])
	elif tipo_sel == "portoes":
		marcar()
		var pt: Dictionary = cidade.portoes[sel.i]
		var r: Array = pt.vao
		_muro(r, "M")
		pt.vao = [r[0], r[1], r[3], r[2]]
		pt.dentro = [pt.dentro[1], pt.dentro[0]]
		_muro(pt.vao, "#")
	else:
		giro_novo = not giro_novo
		_diz("Os próximos objetos e prédios nascem %s." % ("girados" if giro_novo else "na posição normal"))
	_montar_painel()
	tela.queue_redraw()


## Espelha um objeto em torno do meio da colisão dele.
func _girar_objeto(o: Dictionary) -> void:
	var c := Vector2(float(o.cx) + float(o.w) * 0.5, float(o.cy) + float(o.h) * 0.5)
	var d := Vector2(float(o.x), float(o.y)) - c
	var w0: float = float(o.w)
	o.w = o.h
	o.h = w0
	o.cx = snappedf(c.x - float(o.w) * 0.5, 0.01)
	o.cy = snappedf(c.y - float(o.h) * 0.5, 0.01)
	o.x = snappedf(c.x + d.y, 0.01)
	o.y = snappedf(c.y + d.x, 0.01)
	o["flip"] = not bool(o.get("flip", false))


func _campo(titulo: String, valor: String, ao_mudar: Callable) -> void:
	painel.add_child(_rotulo(titulo))
	var e := LineEdit.new()
	e.text = valor
	var feito := func(t: String):
		if t != valor:
			marcar()
			ao_mudar.call(t)
			tela.queue_redraw()
	e.text_submitted.connect(feito)
	e.focus_exited.connect(func(): feito.call(e.text))
	painel.add_child(e)


func _painel_sel() -> void:
	painel.add_child(HSeparator.new())
	painel.add_child(_rotulo("Selecionado", Color(1, 0.82, 0.4)))
	var i: int = sel.i
	match str(sel.tipo):
		"objeto":
			var o: Dictionary = cidade.objetos[i]
			painel.add_child(call("previa", call("_tex_obj", str(o.nome)), str(o.nome)))
			painel.add_child(_botao("Girar (R)", girar))
			for par in [["sombra", "Faz sombra"]]:
				var k: String = par[0]
				var c := CheckBox.new()
				c.text = par[1]
				c.button_pressed = bool(o.get(k, k == "sombra"))
				c.toggled.connect(func(v): marcar(); o[k] = v; tela.queue_redraw())
				painel.add_child(c)
			_campo("Escala (1 = normal)", str(o.get("escala", 1)), func(t): o["escala"] = clampf(t.to_float(), 0.2, 4.0))
			_campo("Colisão: largura (tiles)", str(o.w), func(t): o.w = clampf(t.to_float(), 0.1, 6.0))
			_campo("Colisão: altura (tiles)", str(o.h), func(t): o.h = clampf(t.to_float(), 0.1, 6.0))
		"predio":
			var b: Dictionary = predios[i]
			painel.add_child(_rotulo("Tipo: %s · %d × %d" % [b.tipo, int(b.w), int(b.h)]))
			call("_campos_nome", b)
			painel.add_child(_botao("Girar (R): 4 direções", girar))
			var cp := CheckBox.new()
			cp.text = "Com porta que abre"
			cp.button_pressed = bool(b.get("porta", true))
			cp.toggled.connect(func(v): marcar(); b["porta"] = v)
			painel.add_child(cp)
		"guardas", "moradores":
			var p: Dictionary = cidade[sel.tipo][i]
			_campo("Nome", str(p.nome), func(t):
				var dorme: Dictionary = cidade.get("dorme", {})
				if dorme.has(p.nome):
					dorme[t] = dorme[p.nome]
					dorme.erase(p.nome)
				p.nome = t)
			if p.has("modelo"):
				call("_campo_modelo", p)
				painel.add_child(_rotulo("Onde dorme (rotina da cidade)"))
				var casas: Array = [["", "não tem rotina"]]
				for b2 in predios:
					casas.append([str(b2.id), str(b2.id)])
				painel.add_child(_escolha(casas, str(cidade.dorme.get(p.nome, "")), func(v):
					marcar()
					if v == "":
						cidade.dorme.erase(p.nome)
					else:
						cidade.dorme[p.nome] = v))
			if p.has("rota"):
				painel.add_child(_botao("Mais um ponto na rota", func():
					marcar()
					var u := _v(p.rota[p.rota.size() - 1])
					p.rota.append(_a(u + Vector2(2, 1)))
					tela.queue_redraw()))
		"portoes":
			var pt: Dictionary = cidade.portoes[i]
			painel.add_child(_rotulo("Vão de %d tiles" % int(maxf(pt.vao[2], pt.vao[3]))))
			painel.add_child(_botao("Virar: deitado / em pé (R)", girar))
			painel.add_child(_botao("Abrir para o outro lado", func():
				marcar()
				pt.dentro = [-pt.dentro[0], -pt.dentro[1]]))
		"spawn":
			var sp2: Dictionary = spawns[i]
			var ops3: Array = []
			for k3 in monstros:
				ops3.append([k3, _nome_monstro(k3)])
			painel.add_child(_escolha(ops3, str(sp2.tipo), func(v): marcar(); sp2.tipo = v; tela.queue_redraw(); _montar_painel()))
			var ce2 := CheckBox.new()
			ce2.text = "Elite"
			ce2.button_pressed = bool(sp2.get("elite", false))
			ce2.toggled.connect(func(v): marcar(); sp2["elite"] = v; tela.queue_redraw())
			painel.add_child(ce2)
			_campo("Segundos para voltar (0 = normal)", str(sp2.get("respawn", 0)), func(t): sp2["respawn"] = maxf(0.0, t.to_float()))
			call("painel_spawn", sp2)
		"chefe":
			painel.add_child(call("previa_monstro", str(regioes[i].chefes[sel.k].tipo)))
			painel.add_child(_rotulo("Região %s" % regioes[i].nome))
		"acampamento":
			var a: Dictionary = acampamentos[i]
			_campo("Nome", str(a.nome), func(t): a.nome = t)
			_campo("Título do líder", str(a.get("titulo", "")), func(t): a["titulo"] = t)
			_campo("Líder (id do monstro)", str(a.get("lider", "")), func(t): a["lider"] = t.strip_edges())
			_campo("Monstros (ids separados por vírgula)", ", ".join(a.get("monstros", [])), func(t):
				a["monstros"] = Array(t.split(",", false)).map(func(x): return str(x).strip_edges()).filter(func(x): return monstros.has(x)))
		_:
			painel.add_child(_rotulo(str(sel.tipo)))
	painel.add_child(_botao("Apagar (Del)", apagar))


func _montar_painel() -> void:
	for c in painel.get_children():
		c.queue_free()
	call("_barra_ferramentas")
	painel.add_child(HSeparator.new())
	match ferramenta:
		"terreno":
			painel.add_child(_rotulo("Pincel: %d × %d tiles" % [pincel, pincel]))
			var s := HSlider.new()
			s.min_value = 1
			s.max_value = 15
			s.value = pincel
			s.value_changed.connect(func(v): pincel = int(v); _montar_painel())
			painel.add_child(s)
			var bd := CheckBox.new()
			bd.text = "Balde (preencher área)"
			bd.button_pressed = balde
			bd.toggled.connect(func(v): balde = v)
			painel.add_child(bd)
			painel.add_child(_rotulo("Alt + clique pega o terreno debaixo do mouse."))
			for t in TERRENOS:
				var c: String = t[0]
				var b := _botao(("▶ " if c == terreno else "    ") + str(t[1]), func(): terreno = c; _montar_painel())
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				var img := Image.create(18, 18, false, Image.FORMAT_RGBA8)
				img.fill(t[2])
				b.icon = ImageTexture.create_from_image(img)
				painel.add_child(b)
		"objeto":
			painel.add_child(_rotulo("Clique no vazio para colocar; arraste para mover."))
			var nomes: Array = []
			var dir := DirAccess.open("res://assets/objetos")
			if dir:
				for f in dir.get_files():
					var n := f.trim_suffix(".import")
					if n.ends_with(".png") and not n.contains("_frente") and not n.contains("_fundo") and not n.begins_with("muralha") and not n.begins_with("torre"):
						n = n.trim_suffix(".png")
						if not nomes.has(n):
							nomes.append(n)
			for n: String in Cenario.dados():  # do cenário novo: o que se põe à mão (as pedras têm um nome só)
				if not n.contains("macico") and not n.begins_with("rocha_") and not n.begins_with("rara_") and not n.contains("_verde") and not n.contains("_terra") and not n.contains("_cinza") and not n.ends_with("a_neve") and not (n.begins_with("pedra") and n.ends_with("_neve")) and not nomes.has(n):
					nomes.append(n)
			for n: String in Cenario.EXEMPLO:
				if not nomes.has(n):
					nomes.append(n)
			nomes.sort()
			painel.add_child(call("_escolha_visual", "objeto", nomes.map(func(n): return [n, n, call("_tex_obj", n)]), objeto_novo, func(v): objeto_novo = v; _montar_painel.call_deferred(), 3))
			var prev := TextureRect.new()
			prev.texture = call("_tex_obj", objeto_novo)
			prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			prev.custom_minimum_size = Vector2(260, 130)
			painel.add_child(prev)
		"portao":
			painel.add_child(_rotulo("Clique em cima de uma muralha: o vão se abre e o portão se encaixa sozinho. Arraste para mudar de lugar; apagar fecha a muralha de novo."))
			painel.add_child(_escolha(VAOS, str(vao_novo), func(v): vao_novo = int(v)))
			painel.add_child(_rotulo("Para a porta de uma casa: use Prédios → Girar (troca o lado) ou marque / desmarque a porta que abre."))
		"predio":
			painel.add_child(_rotulo("Clique no vazio para construir; arraste para mover. O traço verde é a porta. Selecione e aperte R para virar a porta para o outro lado."))
			var ts: Array = tipos.keys()
			ts.sort()
			call("_escolha_predio", ts)
		"ponto":
			painel.add_child(_rotulo("Clique no vazio para colocar o item escolhido; arraste para mover."))
			painel.add_child(_escolha(PONTOS, ponto_novo, func(v): ponto_novo = v; _montar_painel()))
			if ponto_novo == "runa":
				painel.add_child(_rotulo("Qual pedra o clique põe (dá para arrastar qualquer uma):"))
				painel.add_child(_escolha(Runas.ELEMENTOS.map(func(e): return [e, "Pedra de " + str(e)]), runa_nova, func(v): runa_nova = v))
		"spawn":
			painel.add_child(_rotulo("Clique no mapa para pôr um monstro que sempre nasce ali; arraste para mover. Ele usa o nível e os números da aba de dados."))
			var ops2: Array = []
			for k2 in monstros:
				if k2 != "boneco":
					ops2.append([k2, "%s (nv %d)" % [_nome_monstro(k2), int(monstros[k2].get("nivel", 1))], call("imagem_monstro", k2)])
			painel.add_child(call("_escolha_visual", "spawn", ops2, spawn_novo, func(v): spawn_novo = v; _montar_painel.call_deferred()))
			painel.add_child(call("previa_monstro", spawn_novo))
			painel.add_child(_rotulo("Nível dele (0 = o da área onde ele está)"))
			var sn := SpinBox.new()
			sn.max_value = 250
			sn.value = spawn_nivel
			sn.value_changed.connect(func(v): spawn_nivel = int(v))
			painel.add_child(sn)
			var ce := CheckBox.new()
			ce.text = "Nasce como Elite"
			ce.button_pressed = spawn_elite
			ce.toggled.connect(func(v): spawn_elite = v)
			painel.add_child(ce)
			painel.add_child(_rotulo("Segundos para voltar (0 = normal)"))
			var sv := SpinBox.new()
			sv.max_value = 100000
			sv.value = spawn_volta
			sv.value_changed.connect(func(v): spawn_volta = v)
			painel.add_child(sv)
			painel.add_child(_rotulo("Para ter menos monstros sorteados, mude \"Quantidade de monstros sorteados\" em Regras gerais ou a chance em cada região."))
		"pessoa":
			painel.add_child(_rotulo("Clique no vazio para criar; arraste os pontos da rota."))
			painel.add_child(_rotulo("Dentro da Vila do Cais Velho o morador novo entra na vila."))
			painel.add_child(call("_escolha_visual", "modelo", call("modelos"), modelo_novo, func(v): modelo_novo = v))
		"chefe":
			var ops: Array = [["acampamento", "Acampamento novo", null]]
			for k in monstros:
				if monstros[k] is Dictionary and monstros[k].get("chefe", false):
					ops.append([k, "Chefe: " + _nome_monstro(k), call("imagem_monstro", k)])
			if chefe_novo == "":
				chefe_novo = "acampamento"
			painel.add_child(_rotulo("Clique no vazio para colocar; arraste para mover. Acampamentos sem posição fixa são sorteados pelo jogo."))
			painel.add_child(call("_escolha_visual", "chefe", ops, chefe_novo, func(v): chefe_novo = v))
			for i in acampamentos.size():
				if not acampamentos[i].has("pos"):
					var n: int = i
					painel.add_child(_botao("Fixar \"%s\" no centro da tela" % acampamentos[i].nome, func():
						marcar()
						acampamentos[n]["pos"] = _a(na_grade(tela.size * 0.5))
						_montar_painel()
						tela.queue_redraw()))
		"area":
			call("_painel_area")
	if not sel.is_empty() and ferramenta != "area":
		_painel_sel()


func desfazer() -> void:
	if _desfazer.is_empty():
		_diz("Nada para desfazer.")
		return
	_aplicar_foto(_desfazer.pop_back())
	_montar_painel()


func _aplicar_foto(s: Dictionary) -> void:
	var zonas_mudaram: bool = continente.get("grade", []) != s.g or niveis != s.n
	if not continente.is_empty():
		continente["grade"] = s.g
	niveis = s.n
	linhas = s.l
	predios = s.p
	cidade = s.c
	regioes = s.r
	acampamentos = s.a
	monstros = s.m
	saque = s.s
	quests = s.q
	falas = s.f
	ajustes = s.j
	spawns = s.sp
	recarregar_itens()
	if dados:
		dados.atualizar()
	sel = {}
	sujo = true
	_refazer_textura()
	if zonas_mudaram:
		call("_carregar_zonas")


# ------------------------------------------------------------ dados
func _ler(nome: String) -> String:
	var t := FileAccess.get_file_as_string(base + "/" + nome)
	_crlf[nome] = t.contains("\r\n")
	return t.replace("\r\n", "\n")
