## Parte 8 de 9: o que entrou no jogo depois da cidade nova. Aparência das casas, minérios, madeiras, colmeias, lugares de
## pesca, as quatro plantações e os quatro criadouros, o cemitério, o portal e a Vila do Cais Velho (lugares e moradores).
## Fica entre editor_moveis.gd e editor.gd na cadeia de herança.
extends "res://editor/editor_moveis.gd"

const NATURAIS := ["rochas", "arvores", "colmeias", "pesqueiros"]
const FAIXAS_COLMEIA := [1, 30, 70, 90, 120, 150, 180, 230, 250, 300, 350, 400, 450, 500]
const NOMES_PELE := {"alfaiate": "Alfaiataria", "botica": "Botica", "cabana": "Cabana", "casa_azul": "Casa azul", "casa_de_guilda": "Casa de guilda", "casa_musgo": "Casa com musgo",
	"casa_vinho": "Casa vinho", "casebre": "Casebre", "castelo": "Castelo", "catedral": "Catedral", "chale": "Chalé", "correio": "Correio", "druida": "Casa da druida", "escriba": "Casa do escriba",
	"estabulo": "Estábulo", "ferraria": "Ferraria", "guilda": "Guilda", "joalheiro": "Joalheria", "livraria": "Livraria", "mansao": "Mansão", "mercador": "Casa do mercador", "olaria": "Olaria",
	"padaria": "Padaria", "peixaria": "Peixaria", "quartel": "Quartel", "serraria": "Serraria", "sobrado": "Sobrado", "taverna": "Taverna", "torre_casa": "Torre"}
## Lugares da Vila do Cais Velho (cidade.json "vila"): [chave, nome].
const PONTOS_VILA := [["chegada", "Vila: onde o novato acorda"], ["barco", "Vila: barco para a cidade"], ["porto_cidade", "Porto da cidade (chegada do barco)"], ["plantacao", "Vila: plantação"],
	["criadouro", "Vila: criadouro"], ["colmeia", "Vila: colmeia"], ["ataque", "Vila: por onde vem o ataque"], ["runa", "Vila: pedra rúnica"]]

var naturais := {"rochas": [], "arvores": [], "colmeias": [], "pesqueiros": []}
var mochilas: Array = []
var recurso_novo := "rochas:cobre"
var pele_nova := ""
var _peles := {}
var _peixes: Array = []
var _nomes_rec := {}      # "cobre" -> ["Minério de Cobre", nível, desenho]


# ------------------------------------------------------------ ler, gravar e desfazer
func carregar() -> void:
	for n in NATURAIS:
		naturais[n] = _json(n + ".json", [])
	mochilas = _json("mochilas.json", [])
	if _peles.is_empty():
		_peles = _json("peles_predio.json", {})
		_peixes = _json("peixes.json", [])
		for par in [["metais.json", "Minério: "], ["madeiras.json", "Madeira: "]]:
			for m in _json(par[0], []):
				_nomes_rec[str(m.id)] = [par[1] + str(m.nome), int(m.nivel), str(m.get("img", "rocha_" + str(m.id)))]
	super()


func _fotos_dados() -> Dictionary:
	var d := super()
	for n in NATURAIS:
		d[n + ".json"] = JSON.stringify(naturais[n])
	d["mochilas.json"] = JSON.stringify(mochilas)
	return d


func _texto_de(nome: String) -> String:
	if NATURAIS.has(nome.trim_suffix(".json")):
		return _bonito(naturais[nome.trim_suffix(".json")]) + "\n"
	return _bonito(mochilas) + "\n" if nome == "mochilas.json" else super(nome)


func _foto() -> Dictionary:
	var f := super()
	f["nat"] = naturais.duplicate(true)
	f["moc"] = mochilas.duplicate(true)
	return f


func _aplicar_foto(s: Dictionary) -> void:
	naturais = s.nat
	mochilas = s.moc
	super(s)


# ------------------------------------------------------------ o que dá para selecionar
func gente_da_vila() -> Array:
	return cidade.get("vila", {}).get("gente", [])


func itens() -> Array:
	if ferramenta == "recurso":
		return _itens_recurso()
	var out := super()
	match ferramenta:
		"ponto":
			for par in [["plantacoes", "plantação"], ["criadouros", "criadouro"]]:
				var l: Array = cidade.get(par[0], [])
				for i in range(1, l.size()):      # o primeiro é o ponto antigo, que já está na lista
					out.append({"tipo": par[0], "i": i, "k": 0, "pos": _v(l[i]), "nome": "%s %d" % [par[1], i + 1]})
			for par in [["cemiterio", "cemitério"], ["portal", "portal da cidade"]]:
				if cidade.get(par[0]) is Array:
					out.append({"tipo": par[0], "i": 0, "k": 0, "pos": _v(cidade[par[0]]), "nome": par[1]})
			var vila: Dictionary = cidade.get("vila", {})
			for k in PONTOS_VILA.size():
				if vila.get(PONTOS_VILA[k][0]) is Array:
					out.append({"tipo": "vila", "i": k, "k": 0, "pos": _v(vila[PONTOS_VILA[k][0]]), "nome": PONTOS_VILA[k][1]})
			var bon: Array = vila.get("bonecos", [])
			for i in bon.size():
				out.append({"tipo": "vila_bonecos", "i": i, "k": 0, "pos": _v(bon[i]), "nome": "boneco da vila"})
		"pessoa":
			var g := gente_da_vila()
			for i in g.size():
				var nome := str(g[i].nome).get_slice(",", 0)
				if g[i].has("rota"):
					for k in g[i].rota.size():
						out.append({"tipo": "gente", "i": i, "k": k, "pos": _v(g[i].rota[k]), "nome": nome if k == 0 else "%s %d" % [nome, k + 1]})
				else:
					out.append({"tipo": "gente", "i": i, "k": -1, "pos": lugar_morador(g[i]), "nome": nome})
	return out


func nome_recurso(id: String) -> String:
	return "%s (nv %d)" % [_nomes_rec[id][0], _nomes_rec[id][1]] if _nomes_rec.has(id) else id


func _nome_peixes(l: Dictionary) -> String:
	var n: Array = _peixes.filter(func(p): return (l.peixes as Array).has(p.id)).map(func(p): return str(p.nome))
	return "Pesca: " + ", ".join(n)


func _itens_recurso() -> Array:
	var out: Array = []
	for chave in ["rochas", "arvores"]:
		for i in naturais[chave].size():
			var r: Array = naturais[chave][i]
			out.append({"tipo": chave, "i": i, "k": 0, "pos": Vector2(r[1], r[2]), "nome": nome_recurso(str(r[0]))})
	for i in naturais.colmeias.size():
		var c: Array = naturais.colmeias[i]
		out.append({"tipo": "colmeias", "i": i, "k": 0, "pos": Vector2(c[1], c[2]), "nome": "Colmeia (criação %d)" % int(c[0])})
	for i in naturais.pesqueiros.size():
		var l: Dictionary = naturais.pesqueiros[i]
		for k in l.pts.size():
			out.append({"tipo": "pesqueiros", "i": i, "k": k, "pos": Vector2(l.pts[k][0], l.pts[k][1]), "nome": _nome_peixes(l) if k == 0 else "pesca, ponto %d" % (k + 1)})
	return out


func na_vila(g: Vector2) -> bool:
	var v: Dictionary = cidade.get("vila", {})
	for chave in ["area", "fazendas"]:
		if v.get(chave) is Array and Rect2(v[chave][0], v[chave][1], v[chave][2], v[chave][3]).has_point(g):
			return true
	return false


# ------------------------------------------------------------ mover, apagar e criar
func _meio_tile(g: Vector2) -> Vector2:
	return g.floor() + Vector2(0.5, 0.5)


## Onde a pessoa fica em pé para pescar no ponto `g`: o chão mais perto (INF = longe demais da margem ou fora da água).
func margem_de(g: Vector2) -> Vector2:
	var t := Vector2i(g.floor())
	if letra(t.x, t.y) != "~":
		return Vector2.INF
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not WorldMap.BLOCKED.contains(letra(t.x + d.x, t.y + d.y)):
			return Vector2(t + d) + Vector2(0.5, 0.5)
	return Vector2.INF


func mover_sel(g: Vector2) -> void:
	if sel.is_empty():
		return
	var i: int = sel.i
	var c := _meio_tile(g)
	match str(sel.tipo):
		"rochas", "arvores", "colmeias":
			naturais[sel.tipo][i][1] = c.x
			naturais[sel.tipo][i][2] = c.y
		"pesqueiros":
			var m := margem_de(g)
			if m != Vector2.INF:      # só anda pela beira da água
				naturais.pesqueiros[i].pts[sel.k] = [c.x, c.y, m.x, m.y]
		"plantacoes", "criadouros":
			cidade[sel.tipo][i] = _a(g)
		"cemiterio", "portal":
			cidade[sel.tipo] = _a(g)
		"vila":
			cidade.vila[PONTOS_VILA[i][0]] = _a(g)
		"vila_bonecos":
			cidade.vila.bonecos[i] = _a(g)
		"gente":
			var p: Dictionary = gente_da_vila()[i]
			if int(sel.k) >= 0:
				p.rota[sel.k] = _a(g)
			else:
				p["pos"] = _a(g)
				p.erase("desvio")
		_:
			super(g)
			if str(sel.tipo) in ["plantacao", "criadouro"]:      # a primeira da lista é este mesmo lugar
				var lista := "plantacoes" if str(sel.tipo) == "plantacao" else "criadouros"
				if cidade.get(lista) is Array and not cidade[lista].is_empty():
					cidade[lista][0] = _a(g)


func _remover(s: Dictionary) -> void:
	var i := int(s.i)
	match str(s.tipo):
		"rochas", "arvores", "colmeias":
			naturais[s.tipo].remove_at(i)
		"pesqueiros":
			var l: Dictionary = naturais.pesqueiros[i]
			l.pts.remove_at(int(s.k))
			if l.pts.is_empty():
				naturais.pesqueiros.remove_at(i)
			else:
				l.n = mini(int(l.n), l.pts.size())
		"plantacoes", "criadouros":
			cidade[s.tipo].remove_at(i)
		"vila_bonecos":
			cidade.vila.bonecos.remove_at(i)
		"gente":
			var p: Dictionary = gente_da_vila()[i]
			if p.has("rota") and p.rota.size() > 1 and int(s.k) > 0:
				p.rota.remove_at(int(s.k))
			else:
				gente_da_vila().remove_at(i)
		_:
			super(s)


func apagar() -> void:
	var t := str(sel.get("tipo", ""))
	if t in ["cemiterio", "portal", "vila"] or (t == "gente" and int(sel.k) <= 0 and _do_treino(gente_da_vila()[sel.i])):
		_diz("O jogo precisa deste: dá para mover, mas não apagar.")
		return
	if NATURAIS.has(t) or t in ["plantacoes", "criadouros", "vila_bonecos", "gente"]:
		marcar()
		_remover(sel)
		sel = {}
		_montar_painel()
		return
	super()


## Quem o treinamento da vila procura pelo nome (game/vila.gd): não pode sumir nem trocar o primeiro nome.
func _do_treino(p: Dictionary) -> bool:
	return FileAccess.get_file_as_string("res://scripts/game/vila.gd").contains(_primeiro(str(p.nome)))


static func _primeiro(nome: String) -> String:
	return nome.get_slice(",", 0).trim_prefix("Mestre ").strip_edges()


func criar(g: Vector2) -> void:
	if ferramenta == "recurso":
		_criar_recurso(g)
		return
	if ferramenta == "ponto" and ponto_novo in ["plantacoes", "criadouros"]:
		var l: Array = cidade.get(ponto_novo, [])
		if l.size() >= 4:
			_diz("A cidade já tem as quatro. Arraste uma delas para mudar de lugar.")
			return
		marcar()
		if l.is_empty():
			var antigo := "plantacao" if ponto_novo == "plantacoes" else "criadouro"
			l.append(cidade.get(antigo, ESTACOES_PADRAO[antigo]))
		l.append(_a(g))
		cidade[ponto_novo] = l
		sel = {"tipo": ponto_novo, "i": l.size() - 1, "k": 0}
		_montar_painel()
		return
	if ferramenta == "ponto" and ponto_novo in ["cemiterio", "portal"]:
		marcar()
		cidade[ponto_novo] = _a(g)
		sel = {"tipo": ponto_novo, "i": 0, "k": 0}
		_montar_painel()
		return
	if ferramenta == "pessoa" and modelo_novo != "guarda" and na_vila(g):
		marcar()
		if not cidade.vila.has("gente"):
			cidade.vila["gente"] = []
		var n := 1
		while gente_da_vila().any(func(p): return str(p.nome) == "Aldeão %d" % n):
			n += 1
		gente_da_vila().append({"nome": "Aldeão %d" % n, "modelo": modelo_novo, "rota": [_a(g), _a(g + Vector2(3, 0))]})
		sel = {"tipo": "gente", "i": gente_da_vila().size() - 1, "k": 0}
		_montar_painel()
		return
	super(g)
	if ferramenta == "predio" and pele_nova != "" and str(sel.get("tipo", "")) == "predio":
		predios[sel.i]["pele"] = pele_nova
		_montar_painel()


func _criar_recurso(g: Vector2) -> void:
	var chave := recurso_novo.get_slice(":", 0)
	var id := recurso_novo.get_slice(":", 1)
	var c := _meio_tile(g)
	if chave != "pesqueiros" and WorldMap.BLOCKED.contains(letra(int(c.x), int(c.y))):
		_diz("Aqui é parede ou água: clique no chão.")
		return
	match chave:
		"rochas", "arvores":
			marcar()
			naturais[chave].append([id, c.x, c.y])
		"colmeias":
			marcar()
			naturais.colmeias.append([int(id), c.x, c.y])
		"pesqueiros":
			var m := margem_de(g)
			if m == Vector2.INF:
				_diz("O peixe fica na beira: clique na água encostada no chão.")
				return
			var ponto := [c.x, c.y, m.x, m.y]
			marcar()
			if id == "ponto":      # mais um ponto no lugar de pesca mais perto
				var melhor := -1
				var md := 40.0
				for i in naturais.pesqueiros.size():
					for q in naturais.pesqueiros[i].pts:
						var d := Vector2(q[0], q[1]).distance_to(c)
						if d < md:
							md = d
							melhor = i
				if melhor >= 0:
					naturais.pesqueiros[melhor].pts.append(ponto)
					sel = {"tipo": chave, "i": melhor, "k": naturais.pesqueiros[melhor].pts.size() - 1}
					_montar_painel()
					return
				id = "lambari"
			naturais.pesqueiros.append({"n": 1, "peixes": [id], "pts": [ponto]})
	sel = {"tipo": chave, "i": naturais[chave].size() - 1, "k": 0}
	_montar_painel()


# ------------------------------------------------------------ painel
## Moradores disponíveis: cada pasta de assets/npcs é uma pessoa, com a foto dela.
var _modelos_cache: Array = []


func modelos() -> Array:
	if _modelos_cache.is_empty():
		for d in DirAccess.get_directories_at("res://assets/npcs"):
			var arq := "res://assets/npcs/%s/sprites.json" % d
			if FileAccess.file_exists(arq):
				_modelos_cache.append([d, str(d).capitalize(), _foto_corpo(arq)])
	return _modelos_cache


func _foto_corpo(arq: String) -> Texture2D:
	var it := Actor.sprite_body(arq)
	if it == null or not it.sprite_frames.has_animation("idle_S"):
		return null
	var at := it.sprite_frames.get_frame_texture("idle_S", 0) as AtlasTexture
	var so := AtlasTexture.new()      # só o corpo, sem a margem do quadro
	so.atlas = at.atlas
	so.region = at.region
	return so


func imagem_pele(id: String) -> Texture2D:
	var arq := "res://assets/predios/%s.webp" % id
	if not ResourceLoader.exists(arq):
		arq = Building.PELES + id + ".webp"
	return load(arq) if ResourceLoader.exists(arq) else null


func _opcoes_pele(tipo := "") -> Array:
	var ops: Array = []
	for id in _peles:
		if tipo == "" or str(_peles[id].tipo) == tipo:
			ops.append([id, str(NOMES_PELE.get(id, str(id).capitalize())), imagem_pele(id)])
	return ops


func _escolha_predio(tipos_: Array) -> void:
	painel.add_child(_rotulo("Casas da cidade nova (cada uma tem o seu desenho):"))
	painel.add_child(_escolha_visual("pele", _opcoes_pele(), pele_nova, func(v):
		pele_nova = v
		predio_novo = str(_peles[v].tipo)
		_montar_painel.call_deferred(), 3))
	if pele_nova != "":
		painel.add_child(_botao("Usar um modelo simples em vez disso", func():
			pele_nova = ""
			_montar_painel()))
	else:
		super(tipos_)


func _montar_painel() -> void:
	super()
	if ferramenta != "recurso":
		return
	painel.add_child(_rotulo("Clique no chão para pôr; arraste para mudar de lugar; Del apaga. Peixe: clique na água encostada na margem."))
	var ops: Array = []
	for id in _nomes_rec:
		var arv: bool = str(_nomes_rec[id][0]).begins_with("Madeira")
		ops.append(["%s:%s" % ["arvores" if arv else "rochas", id], nome_recurso(id), call("_tex_obj", _nomes_rec[id][2])])
	for f in FAIXAS_COLMEIA:
		ops.append(["colmeias:%d" % f, "Colmeia (criação %d)" % f, call("_tex_obj", "faz_colmeia_brava")])
	ops.append(["pesqueiros:ponto", "Pesca: mais um ponto no lugar mais perto", null])
	for p in _peixes:
		ops.append(["pesqueiros:%s" % p.id, "Pesca nova: %s (nv %d)" % [p.nome, int(p.nivel)], null])
	painel.add_child(_escolha_visual("recurso", ops, recurso_novo, func(v): recurso_novo = v))
	painel.add_child(_rotulo("No mapa: %d minérios, %d árvores de madeira, %d colmeias, %d lugares de pesca." % [naturais.rochas.size(), naturais.arvores.size(), naturais.colmeias.size(), naturais.pesqueiros.size()], Color(0.6, 0.6, 0.6)))


func _painel_sel() -> void:
	var i: int = sel.i
	match str(sel.tipo):
		"rochas", "arvores":
			_cabeca()
			var r: Array = naturais[sel.tipo][i]
			var ops: Array = []
			for id in _nomes_rec:
				if str(_nomes_rec[id][0]).begins_with("Madeira") == (str(sel.tipo) == "arvores"):
					ops.append([id, nome_recurso(id)])
			painel.add_child(previa(call("_tex_obj", _nomes_rec.get(str(r[0]), ["", 0, ""])[2]), nome_recurso(str(r[0]))))
			painel.add_child(_escolha(ops, str(r[0]), func(v): marcar(); r[0] = v; _montar_painel.call_deferred(); tela.queue_redraw()))
		"colmeias":
			_cabeca()
			var c: Array = naturais.colmeias[i]
			painel.add_child(_rotulo("Nível de criação para capturar"))
			painel.add_child(_escolha(FAIXAS_COLMEIA.map(func(f): return [str(f), "Nível %d" % f]), str(int(c[0])), func(v): marcar(); c[0] = int(v); tela.queue_redraw()))
		"pesqueiros":
			_cabeca()
			var l: Dictionary = naturais.pesqueiros[i]
			_campo("Cardumes ao mesmo tempo", str(int(l.n)), func(t): l.n = clampi(t.to_int(), 1, l.pts.size()))
			painel.add_child(_rotulo("Peixes deste lugar"))
			for p in _peixes:
				var id := str(p.id)
				var cb := CheckBox.new()
				cb.text = "%s (nv %d)" % [p.nome, int(p.nivel)]
				cb.button_pressed = l.peixes.has(id)
				cb.toggled.connect(func(v):
					if not v and l.peixes.size() < 2:
						cb.set_pressed_no_signal(true)
						_diz("Precisa ter pelo menos um peixe.")
						return
					marcar()
					# sempre do mais fácil para o mais difícil, como o jogo espera
					l["peixes"] = _peixes.map(func(q): return q.id).filter(func(q): return (v if q == id else l.peixes.has(q))))
				painel.add_child(cb)
		"gente":
			_cabeca()
			var g: Dictionary = gente_da_vila()[i]
			_campo("Nome", str(g.nome), func(t):
				if t.strip_edges() == "" or (_do_treino(g) and _primeiro(t) != _primeiro(str(g.nome))):
					_diz("O treinamento da vila procura %s pelo primeiro nome: mude só o que vem depois da vírgula." % _primeiro(str(g.nome)))
					return
				g.nome = t)
			_campo_modelo(g)
			if g.has("rota"):
				painel.add_child(_botao("Mais um ponto na rota", func():
					marcar()
					g.rota.append(_a(_v(g.rota[-1]) + Vector2(2, 1)))
					tela.queue_redraw()))
		"cemiterio", "portal", "vila":
			_cabeca()
			painel.add_child(_rotulo("Arraste para mudar de lugar. O jogo precisa dele, por isso não apaga."))
			return
		_:
			super()
			if str(sel.tipo) == "predio":
				_campo_pele(predios[i])
			return
	painel.add_child(_botao("Apagar (Del)", apagar))


func _cabeca() -> void:
	painel.add_child(HSeparator.new())
	painel.add_child(_rotulo("Selecionado: " + str(sel.get("nome", sel.tipo)), Color(1, 0.82, 0.4)))


## Aparência da pessoa, com foto (o painel dos moradores da cidade também usa).
func _campo_modelo(p: Dictionary) -> void:
	painel.add_child(_rotulo("Aparência"))
	painel.add_child(_escolha_visual("modelo", modelos(), str(p.modelo), func(v):
		marcar()
		p.modelo = v))


func _campo_pele(b: Dictionary) -> void:
	painel.add_child(_rotulo("Desenho por fora"))
	var ops := [["", "Comum (modelo simples)", null]]
	ops.append_array(_opcoes_pele(str(b.tipo)))
	painel.add_child(_escolha_visual("pele_sel", ops, str(b.get("pele", "")), func(v):
		marcar()
		if v == "":
			b.erase("pele")
		else:
			b["pele"] = v
		tela.queue_redraw()))
	if b.get("pele", "") != "" and b.get("atras", false):
		painel.add_child(_rotulo("Com a porta virada para trás o jogo usa o modelo simples.", Color(1, 0.6, 0.4)))


func _icone(chave: String) -> Texture2D:
	if chave == "recurso" and not _icones.has(chave):
		var img := Image.create(20, 20, false, Image.FORMAT_RGBA8)
		for y in 12:
			img.fill_rect(Rect2i(4 - y / 4, 7 + y, 9 + y / 2, 1), Color(0.55, 0.57, 0.62).lerp(Color(0.3, 0.31, 0.36), y / 12.0))
		for q in [Vector2i(6, 9), Vector2i(10, 13), Vector2i(5, 15)]:
			img.fill_rect(Rect2i(q, Vector2i(3, 2)), Color(1.0, 0.62, 0.25))
		_icones[chave] = ImageTexture.create_from_image(img)
	return super(chave)


# ------------------------------------------------------------ desenho e avisos
const CORES_REC := {"rochas": Color(0.72, 0.76, 0.85), "arvores": Color(0.45, 0.95, 0.5), "colmeias": Color(1.0, 0.8, 0.2), "pesqueiros": Color(0.35, 0.75, 1.0)}


func _desenhar_extras() -> void:
	super()
	if ferramenta == "recurso":
		for it in itens():
			var p := na_tela(it.pos)
			if visivel(p) and not (str(sel.get("tipo", "")) == it.tipo and int(sel.i) == it.i and int(sel.k) == it.k):
				tela.draw_circle(p, 3.2, CORES_REC[it.tipo])
		if str(sel.get("tipo", "")) == "pesqueiros":      # de onde se pesca
			var q: Array = naturais.pesqueiros[sel.i].pts[sel.k]
			tela.draw_line(na_tela(Vector2(q[0], q[1])), na_tela(Vector2(q[2], q[3])), Color(1, 1, 1, 0.8), 2.0)
	elif ferramenta == "pessoa" and camadas.rotas:
		for g in gente_da_vila():
			if g.has("rota") and g.rota.size() > 1:
				var pts := PackedVector2Array()
				for q in g.rota + [g.rota[0]]:
					pts.append(na_tela(_v(q)))
				tela.draw_polyline(pts, Color(0.6, 1.0, 0.6, 0.6), 1.5)
	elif ferramenta == "ponto":
		for par in [["plantacoes", Color(0.55, 0.9, 0.4)], ["criadouros", Color(0.85, 0.6, 0.95)]]:
			for e in (cidade.get(par[0], []) as Array).slice(1):
				tela.draw_polyline(call("_quadro", Rect2(_v(e) - Vector2(4, 4), Vector2(8, 8))), par[1], 2.0)
		if cidade.get("cemiterio") is Array:
			tela.draw_polyline(call("_quadro", Rect2(_v(cidade.cemiterio) - Vector2(7, 7), Vector2(14, 14))), Color(0.8, 0.3, 0.4), 2.0)


func verificar() -> PackedStringArray:
	var erros := super()
	var acusa := func(t: String, p: Vector2):
		erros.append(t)
		_locais[t] = p
	for chave in ["rochas", "arvores", "colmeias"]:
		for r in naturais[chave]:
			var p := Vector2(r[1], r[2])
			if WorldMap.BLOCKED.contains(letra(int(p.x), int(p.y))):
				acusa.call("%s está em parede ou água (%.0f, %.0f)." % ["Colmeia" if chave == "colmeias" else nome_recurso(str(r[0])), p.x, p.y], p)
			elif chave != "colmeias" and not _nomes_rec.has(str(r[0])):
				acusa.call("Há um minério ou madeira que não existe: \"%s\"." % r[0], p)
	for l in naturais.pesqueiros:
		for q in l.pts:
			if letra(int(q[0]), int(q[1])) != "~" or WorldMap.BLOCKED.contains(letra(int(q[2]), int(q[3]))):
				acusa.call("Um ponto de pesca ficou fora da beira da água (%.0f, %.0f)." % [q[0], q[1]], Vector2(q[0], q[1]))
	for b in predios:
		if str(b.get("pele", "")) != "" and str(_peles.get(b.pele, {}).get("tipo", "")) != str(b.tipo):
			acusa.call("O desenho \"%s\" não serve no prédio %s." % [b.pele, b.id], Vector2(b.x, b.y))
	for chave in ["plantacoes", "criadouros"]:
		for e in cidade.get(chave, []):
			if WorldMap.BLOCKED.contains(letra(int(e[0]), int(e[1]))):
				acusa.call("%s em parede ou água (%.0f, %.0f)." % ["Plantação" if chave == "plantacoes" else "Criadouro", e[0], e[1]], _v(e))
	for g in gente_da_vila():
		for q in g.get("rota", []):
			if WorldMap.BLOCKED.contains(letra(int(q[0]), int(q[1]))):
				acusa.call("A rota de %s passa por parede ou água (%.0f, %.0f)." % [str(g.nome).get_slice(",", 0), q[0], q[1]], _v(q))
	for m in mochilas:
		if not monstros.has(str(m.chefe)):
			erros.append("A mochila de nível %d pede um chefe que não existe: \"%s\"." % [int(m.nivel), m.chefe])
	return erros


func _indice_busca() -> Array:
	var out := super()
	var antes := ferramenta
	ferramenta = "recurso"
	for it in itens():
		if it.tipo != "pesqueiros" or it.k == 0:
			out.append({"nome": "Recurso: %s" % it.nome, "pos": it.pos, "ferr": "recurso", "sel": it})
	ferramenta = antes
	return out


# ------------------------------------------------------------ copiar e colar (minérios, madeiras e colmeias)
func _impressoes() -> Dictionary:
	var d := super()
	d["enfeites"] = hash([d.enfeites, cidade.get("plantacoes"), cidade.get("criadouros"), cidade.get("cemiterio"), cidade.get("portal"), cidade.get("vila")])
	d["gente"] = hash([d.gente, gente_da_vila()])
	d["recursos"] = hash(naturais)
	return d
