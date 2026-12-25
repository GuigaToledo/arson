## Parte 3 de 4 de editor.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://editor/editor_p2.gd"


func _json(nome: String, padrao):
	var j = JSON.parse_string(_ler(nome))
	return j if j != null else padrao


func carregar() -> void:
	linhas = _ler("maps/mundo.txt").trim_suffix("\n").split("\n")
	_w = 0
	for l in linhas:
		_w = maxi(_w, l.length())
	predios = _json("predios.json", [])
	cidade = _json("cidade.json", {})
	regioes = _json("regioes.json", [])
	acampamentos = _json("acampamentos.json", [])
	tipos = _json("tipos_predio.json", {}).get("tipos", {})
	monstros = _json("monstros.json", {})
	saque = _json("saque.json", {})
	quests = _json("quests.json", [])
	falas = _json("falas.json", {})
	ajustes = _json("ajustes.json", {})
	spawns = _json("spawns.json", [])
	continente = _json("continente.json", {})
	niveis = _json("niveis_zonas.json", {})
	_original = _fotos_dados()
	_carimbo = {}
	for a in ARQUIVOS:
		_carimbo[a] = FileAccess.get_md5(base + "/" + a)
	recarregar_itens()
	sel = {}
	_desfazer.clear()
	sujo = false
	_refazer_textura()


func pintar_pincel(centro: Vector2i, c: String) -> void:
	var m := pincel / 2
	for dy in pincel:
		for dx in pincel:
			pintar(centro.x - m + dx, centro.y - m + dy, c)
	_tex.update(_img)


# ------------------------------------------------------------ projeção
func _proj(g: Vector2) -> Vector2:
	return Iso.to_screen(g) if iso else g * 40.0


func na_tela(g: Vector2) -> Vector2:
	return (_proj(g) - cam) * zoom + tela.size * 0.5


func centrar(g: Vector2) -> void:
	cam = _proj(g)
	tela.queue_redraw()


## Onde fica a porta de um prédio, "fora" tiles para o lado de fora.
func _porta_de(b: Dictionary, fora := 0.0) -> Vector2:
	var giro := bool(b.get("giro", false))
	var du := float(tipos.get(str(b.tipo), {}).get("porta", float(b.h if giro else b.w) * 0.5))
	var atras := bool(b.get("atras", false))
	if giro:
		return Vector2(float(b.x) + (-fora if atras else float(b.w) + fora), float(b.y) + du)
	return Vector2(float(b.x) + du, float(b.y) + (-fora if atras else float(b.h) + fora))


## Onde o jogo põe quem mora no prédio: o ponto "npc" do interior (interiores.json), com o giro do prédio.
var _interiores := {}


func _spot_casa(id: String) -> Vector2:
	if _interiores.is_empty():
		_interiores = _json("interiores.json", {"_": {}})
	for b in predios:
		if str(b.id) == id:
			var lay: Dictionary = _interiores.get(str(b.tipo), {})
			var n: Array = b.get("npc", lay.get("npc", [float(b.w) * 0.5, float(b.h) * 0.5]))
			var l := Vector2(float(n[0]), float(n[1]))
			return Vector2(float(b.x), float(b.y)) + (Vector2(l.y, l.x) if bool(b.get("giro", false)) else l)
	return Vector2.ZERO


## Onde fica de fato um morador (dentro da casa: "pos" escolhido, ou o ponto da casa + desvio).
func lugar_morador(p: Dictionary) -> Vector2:
	if p.get("pos") is Array:
		return _v(p.pos)
	var dv: Array = p.get("desvio", [0, 0])
	return _spot_casa(str(p.casa)) + Vector2(float(dv[0]), float(dv[1]))


func _casa_pos(id: String) -> Vector2:
	for b in predios:
		if str(b.id) == id:
			return _porta_de(b, -1.5)
	return Vector2.ZERO


# ------------------------------------------------------------ itens editáveis
## Tudo o que dá para selecionar na ferramenta atual: [{tipo, i, k, pos, nome}]
func itens() -> Array:
	var out: Array = []
	match ferramenta:
		"objeto":
			var objs: Array = cidade.get("objetos", [])
			for i in objs.size():
				out.append({"tipo": "objeto", "i": i, "k": 0, "pos": Vector2(objs[i].x, objs[i].y), "nome": str(objs[i].nome)})
		"predio":
			for i in predios.size():
				var b: Dictionary = predios[i]
				out.append({"tipo": "predio", "i": i, "k": 0, "pos": Vector2(b.x + b.w * 0.5, b.y + b.h * 0.5), "nome": str(b.id)})
		"portao":
			var vaos: Array = cidade.get("portoes", [])
			for i in vaos.size():
				var r: Array = vaos[i].vao
				out.append({"tipo": "portoes", "i": i, "k": 0, "pos": Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5),
					"nome": "porta" if maxf(r[2], r[3]) < 3 else "portão"})
		"ponto":
			for chave in ["lampioes", "bonecos"]:
				var l: Array = cidade.get(chave, [])
				for i in l.size():
					out.append({"tipo": chave, "i": i, "k": 0, "pos": _v(l[i]), "nome": "lampião" if chave == "lampioes" else "boneco"})
			if cidade.has("praca"):
				out.append({"tipo": "praca", "i": -1, "k": 0, "pos": _v(cidade.praca.centro), "nome": "praça"})
				var cam_p: Array = cidade.praca.get("caminho", [])
				for i in cam_p.size():
					out.append({"tipo": "praca", "i": i, "k": 0, "pos": _v(cam_p[i]), "nome": "caminho %d" % (i + 1)})
			if cidade.has("pescador"):
				out.append({"tipo": "pescador", "i": 0, "k": 0, "pos": _v(cidade.pescador), "nome": "pescador"})
			for i in Runas.ELEMENTOS.size():
				out.append({"tipo": "runa", "i": i, "k": 0, "pos": lugar_runa(i), "nome": "runa de " + str(Runas.ELEMENTOS[i])})
			for chave in ["plantacao", "criadouro"]:
				out.append({"tipo": chave, "i": 0, "k": 0, "pos": _v(cidade.get(chave, ESTACOES_PADRAO[chave])), "nome": "plantação de papiro" if chave == "plantacao" else "criadouro de aranhas"})
		"pessoa":
			for chave in ["guardas", "moradores"]:
				var l2: Array = cidade.get(chave, [])
				for i in l2.size():
					var p: Dictionary = l2[i]
					var nome := str(p.nome).get_slice(",", 0)
					if p.has("casa"):
						out.append({"tipo": chave, "i": i, "k": -1, "pos": lugar_morador(p), "nome": nome})
					else:
						for k in p.rota.size():
							out.append({"tipo": chave, "i": i, "k": k, "pos": _v(p.rota[k]), "nome": nome if k == 0 else "%s %d" % [nome, k + 1]})
			var v: Array = cidade.get("viajante", [])
			for k in v.size():
				out.append({"tipo": "viajante", "i": 0, "k": k, "pos": _v(v[k]), "nome": "viajante %d" % (k + 1)})
		"spawn":
			for i in spawns.size():
				var sp: Dictionary = spawns[i]
				out.append({"tipo": "spawn", "i": i, "k": 0, "pos": _v(sp.pos), "nome": _nome_monstro(str(sp.tipo)) + (" (elite)" if sp.get("elite", false) else "")})
		"chefe":
			for i in regioes.size():
				var cs: Array = regioes[i].get("chefes", [])
				for k in cs.size():
					out.append({"tipo": "chefe", "i": i, "k": k, "pos": _v(cs[k].pos), "nome": _nome_monstro(str(cs[k].tipo))})
			for i in acampamentos.size():
				if acampamentos[i].has("pos"):
					out.append({"tipo": "acampamento", "i": i, "k": 0, "pos": _v(acampamentos[i].pos), "nome": str(acampamentos[i].nome)})
	return out


func item_em(p: Vector2) -> Dictionary:
	var g := na_grade(p)
	if ferramenta == "predio":
		for i in range(predios.size() - 1, -1, -1):
			var b: Dictionary = predios[i]
			if Rect2(b.x, b.y, b.w, b.h).has_point(g):
				return {"tipo": "predio", "i": i, "k": 0, "pos": Vector2(b.x + b.w * 0.5, b.y + b.h * 0.5), "nome": str(b.id)}
		return {}
	var melhor := {}
	var d := 16.0
	for it in itens():
		var dd: float = na_tela(it.pos).distance_to(p)
		if dd < d:
			d = dd
			melhor = it
	return melhor


## Move o prédio e o piso dele no mapa (o chão antigo vira calçamento na cidade, grama fora).
func mover_predio(i: int, novo: Vector2i) -> void:
	var b: Dictionary = predios[i]
	if novo == Vector2i(int(b.x), int(b.y)) or novo.x < 0 or novo.y < 0 or novo.x + int(b.w) > _w or novo.y + int(b.h) > linhas.size():
		return
	_piso(b, "#" if CIDADE_MURADA.has_point(Vector2i(int(b.x), int(b.y))) else ".")
	b.x = novo.x
	b.y = novo.y
	_piso(b, "I")
	_tex.update(_img)


func mover_sel(g: Vector2) -> void:
	if sel.is_empty():
		return
	var i: int = sel.i
	match str(sel.tipo):
		"objeto":
			var o: Dictionary = cidade.objetos[i]
			var dx: float = snappedf(g.x, 0.1) - float(o.x)
			var dy: float = snappedf(g.y, 0.1) - float(o.y)
			for par in [["x", dx], ["cx", dx], ["y", dy], ["cy", dy]]:
				o[par[0]] = snappedf(float(o[par[0]]) + float(par[1]), 0.01)
		"predio":
			mover_predio(i, Vector2i(roundi(g.x - float(predios[i].w) * 0.5), roundi(g.y - float(predios[i].h) * 0.5)))
		"lampioes", "bonecos":
			cidade[sel.tipo][i] = _a(g)
		"portoes":
			var pt: Dictionary = cidade.portoes[i]
			var largura := int(maxf(pt.vao[2], pt.vao[3]))
			var novo := vao_na_muralha(g, largura, pt.vao)
			if not novo.is_empty() and novo.vao != pt.vao:
				_muro(pt.vao, "M")
				pt.vao = novo.vao
				pt.dentro = novo.dentro
				_muro(pt.vao, "#")
		"praca":
			if i < 0:
				cidade.praca.centro = _a(g)
			else:
				cidade.praca.caminho[i] = _a(g)
		"pescador":
			cidade.pescador = _a(g)
		"plantacao", "criadouro":
			cidade[str(sel.tipo)] = _a(g)
		"runa":
			por_runa(Runas.ELEMENTOS[i], g)
		"guardas", "moradores":
			if int(sel.k) >= 0:
				cidade[sel.tipo][i].rota[sel.k] = _a(g)
			elif cidade[sel.tipo][i].has("casa"):  # morador de casa: o lugar dele dentro do prédio
				cidade[sel.tipo][i]["pos"] = _a(g)
				cidade[sel.tipo][i].erase("desvio")
		"viajante":
			cidade.viajante[sel.k] = _a(g)
		"spawn":
			spawns[i].pos = _a(g)
		"chefe":
			regioes[i].chefes[sel.k].pos = _a(g)
		"acampamento":
			acampamentos[i].pos = _a(g)


## Problemas que travariam o jogo: prédios sem caminho a partir do templo, coisas fora do mapa.
func verificar() -> PackedStringArray:
	var erros := PackedStringArray()
	_locais = {}
	var templo: Dictionary = {}
	var ids := {}
	for b in predios:
		if ids.has(str(b.id)):
			erros.append("Dois prédios com o nome %s." % b.id)
		ids[str(b.id)] = true
		if str(b.id) == "templo":
			templo = b
	for id in ["templo", "loja", "guilda", "salao"]:
		if not ids.has(id):
			erros.append("Falta o prédio \"%s\" (o jogo precisa dele)." % id)
	for m in cidade.get("moradores", []):
		if m.has("casa") and not ids.has(str(m.casa)):
			erros.append("%s mora em \"%s\", que não existe." % [m.nome, m.casa])
	for i in Runas.ELEMENTOS.size():
		var rp := lugar_runa(i)
		if WorldMap.BLOCKED.contains(letra(int(rp.x), int(rp.y))):
			erros.append("A pedra rúnica de %s está em parede ou água." % Runas.ELEMENTOS[i])
			_locais[erros[erros.size() - 1]] = rp
	var lugares: Array = []
	for chave in ["moradores", "guardas"]:
		for pe in cidade.get(chave, []):
			var nome_pe := str(pe.nome).get_slice(",", 0)
			if pe.has("casa"):
				var lg := lugar_morador(pe)
				for o in lugares:
					if o[1].distance_to(lg) < 0.8:
						erros.append("%s e %s estão no mesmo lugar (%s): mova um deles." % [nome_pe, o[0], pe.casa])
						_locais[erros[erros.size() - 1]] = lg
				lugares.append([nome_pe, lg])
			for pt in pe.get("rota", []):
				if WorldMap.BLOCKED.contains(letra(int(_v(pt).x), int(_v(pt).y))):
					erros.append("A rota de %s passa por parede ou água (%.0f, %.0f)." % [nome_pe, _v(pt).x, _v(pt).y])
					_locais[erros[erros.size() - 1]] = _v(pt)
					break
	for r0 in regioes:
		for ch in r0.get("tabela", {}):
			for t0 in r0.tabela[ch]:
				if not monstros.has(str(t0)):
					erros.append("A região %s sorteia um monstro que não existe: \"%s\"." % [r0.nome, t0])
	for sp in spawns:
		if not monstros.has(str(sp.tipo)):
			erros.append("Há um monstro posto no mapa que não existe: \"%s\"." % sp.tipo)
		elif WorldMap.BLOCKED.contains(letra(int(sp.pos[0]), int(sp.pos[1]))):
			erros.append("%s foi posto dentro de parede ou água (%.0f, %.0f)." % [_nome_monstro(str(sp.tipo)), _v(sp.pos).x, _v(sp.pos).y])
			_locais[erros[erros.size() - 1]] = _v(sp.pos)
	for chave in ["plantacao", "criadouro"]:
		var e: Vector2 = _v(cidade.get(chave, ESTACOES_PADRAO[chave]))
		if WorldMap.BLOCKED.contains(letra(int(e.x), int(e.y))):
			erros.append("%s foi posta dentro de parede ou água." % ("A plantação de papiro" if chave == "plantacao" else "O criadouro de aranhas"))
			_locais[erros[erros.size() - 1]] = e
	for q0 in quests:
		if not monstros.has(str(q0.monstro)):
			erros.append("A missão \"%s\" pede um monstro que não existe." % q0.titulo)
		if str(q0.tipo) == "coletar" and not saque.has(str(q0.get("item", ""))):
			erros.append("A missão \"%s\" pede um material que não existe." % q0.titulo)
	for k0 in monstros:
		for par in monstros[k0].get("saque", []):
			if not saque.has(str(par[0])):
				erros.append("%s deixa cair um material que não existe: \"%s\"." % [monstros[k0].name, par[0]])
	if templo.is_empty():
		return erros
	var ini := Vector2i(_porta_de(templo, -1.5))
	var livre := {ini: true}
	var fila: Array[Vector2i] = [ini]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if not livre.has(q) and not WorldMap.BLOCKED.contains(letra(q.x, q.y)):
				livre[q] = true
				fila.append(q)
	for b in predios:
		if str(b.id).begins_with("vila_"):
			continue
		if not livre.has(Vector2i(_porta_de(b, -1.5))):
			erros.append("Não dá para chegar andando em %s." % b.id)
			_locais[erros[erros.size() - 1]] = _porta_de(b, -1.5)
	for r in regioes:
		for c in r.get("chefes", []):
			var p := Vector2i(_v(c.pos))
			if not livre.has(p):
				erros.append("Chefe %s está num lugar sem caminho." % _nome_monstro(str(c.tipo)))
				_locais[erros[erros.size() - 1]] = Vector2(p)
	return erros


## Alterna entre o mapa e as telas de dados.
func modo_dados(ligar: bool) -> void:
	get_viewport().gui_release_focus()
	dados.visible = ligar
	_meio.visible = not ligar
	_btn_modo.text = "◀ Voltar ao mapa" if ligar else "▶ Monstros, personagens e jogo"
	if ligar:
		dados.atualizar()
	else:
		sel = {}
		_montar_painel()
		tela.queue_redraw()


func _trocar_visao() -> void:
	var centro := na_grade(tela.size * 0.5)
	iso = not iso
	centrar(centro)


func _salvar_com_aviso() -> void:
	if salvar():
		var e := verificar()
		_diz("Salvo." if e.is_empty() else "Salvo, com %d aviso(s): %s" % [e.size(), e[0]])
	else:
		_diz("Não consegui gravar os arquivos.")


func _mostrar_verificacao() -> void:
	var e := verificar()
	_popup("Verificação", "Nenhum problema encontrado." if e.is_empty() else "\n".join(e))


## Edição direta de um arquivo de dados (valida o JSON antes de gravar).
func _janela_texto() -> void:
	if sujo:
		salvar()
	var d := ConfirmationDialog.new()
	d.title = "Dados em texto"
	d.ok_button_text = "Gravar"
	d.cancel_button_text = "Fechar"
	d.min_size = Vector2i(900, 640)
	var v := VBoxContainer.new()
	var te := CodeEdit.new()
	te.size_flags_vertical = Control.SIZE_EXPAND_FILL
	te.gutters_draw_line_numbers = true
	var atual := [TEXTOS[0]]
	var abrir := func(nome: String):
		atual[0] = nome
		te.text = _ler(nome)
	v.add_child(_escolha(TEXTOS.map(func(n): return [n, n]), TEXTOS[0], abrir))
	v.add_child(te)
	d.add_child(v)
	add_child(d)
	abrir.call(TEXTOS[0])
	d.confirmed.connect(func():
		var j := JSON.new()
		if j.parse(te.text) != OK:
			_popup("Texto com erro", "Linha %d: %s\nNada foi gravado." % [j.get_error_line() + 1, j.get_error_message()])
		else:
			_gravar_texto(atual[0], te.text)
			carregar()
			_montar_painel()
			tela.queue_redraw()
			_diz("%s gravado." % atual[0])
		d.queue_free())
	d.canceled.connect(d.queue_free)
	d.popup_centered()


func _testar() -> void:
	_salvar_com_aviso()
	OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://")])
	_diz("Abrindo o jogo com o mapa salvo…")


func _fim_publicar(r: int, saida: Array) -> void:
	_envio.wait_to_finish()
	_envio = null
	if _espera != null:
		_espera.queue_free()
		_espera = null
	var log := "".join(saida).strip_edges()
	if r == 0 or r == 2:
		_gravar_pendentes([])
	if r == 0:
		carregar()  # pode ter juntado mudanças feitas por outra pessoa
		_montar_painel()
		tela.queue_redraw()
	var titulo := "Publicado" if r == 0 else ("Nada para publicar" if r == 2 else "Não foi publicado")
	_diz(titulo)
	_popup(titulo, log.right(1600))


func _publicar() -> void:
	if _envio != null:
		_diz("Já estou publicando…")
		return
	if not salvar():
		_diz("Não consegui gravar os arquivos.")
		return
	var lista := pendentes()
	if lista.is_empty():
		_popup("Nada para publicar", "Não há mudanças salvas por este editor.")
		return
	_diz("Publicando…")
	var repo := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var args := ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", repo.path_join("ferramentas/editor/publicar.ps1"), "-Repo", repo, "-Arquivos", ";".join(PackedStringArray(lista))]
	# janela de espera: impede mexer no mapa enquanto envia, mas o programa continua vivo
	_espera = AcceptDialog.new()
	_espera.title = "Publicando"
	_espera.dialog_text = "Enviando o mapa para o GitHub…
Pode levar alguns minutos. Se a internet falhar, aparece um aviso."
	_espera.get_ok_button().visible = false
	_espera.exclusive = true
	_espera.canceled.connect(func(): if _envio != null: _espera.popup_centered.call_deferred())
	add_child(_espera)
	_espera.popup_centered()
	_envio = Thread.new()
	_envio.start(func():
		var saida: Array = []
		var r := OS.execute("powershell", args, saida, true)
		_fim_publicar.call_deferred(r, saida))


func _confirmar_publicar() -> void:
	var e := verificar()
	var d := ConfirmationDialog.new()
	d.title = "Publicar o mapa"
	d.dialog_text = "Isto salva e envia o mapa para o site e o app: todos os jogadores passam a ver as mudanças em alguns minutos." + \
		("" if e.is_empty() else "\n\nATENÇÃO, há %d problema(s):\n%s" % [e.size(), "\n".join(e.slice(0, 6))])
	d.dialog_autowrap = true
	d.min_size = Vector2i(560, 220)
	d.ok_button_text = "Publicar"
	d.cancel_button_text = "Cancelar"
	add_child(d)
	d.confirmed.connect(func(): d.queue_free(); _publicar())
	d.canceled.connect(d.queue_free)
	d.popup_centered()


func _nome_terreno(c: String) -> String:
	for t in TERRENOS:
		if t[0] == c:
			return t[1]
	return c


func _clicar(p: Vector2, alt: bool) -> void:
	var g := na_grade(p)
	var t := Vector2i(floori(g.x), floori(g.y))
	if ferramenta == "terreno":
		if alt:
			terreno = letra(t.x, t.y)
			_montar_painel()
			return
		marcar()
		if balde:
			preencher(t, terreno)
		else:
			_pintando = true
			pintar_pincel(t, terreno)
	else:
		var it := item_em(p)
		if it.is_empty():
			criar(g)
		else:
			sel = it
			_marcar_ao_mover = true  # só entra no desfazer se o item for mesmo arrastado
			_movendo = true
			_desloc = Vector2.ZERO if ferramenta != "predio" else (it.pos as Vector2) - g
			_montar_painel()
	tela.queue_redraw()


# ------------------------------------------------------------ GitHub sync
## Um só tratador para todas as respostas; _modo_github diz o que a resposta é.
## "auto" confere o GitHub ao abrir e a cada poucos minutos e baixa sozinho o que mudou, mas só quando
## isso não pisa em nada: sem mudança não salva ou não publicada, e sem arquivo que você mexeu por fora.
## Tudo o mais é só avisado; o botão "Atualizar do GitHub" força (e pede confirmação).

func _http_pronto() -> void:
	if _http == null:
		_http = HTTPRequest.new()
		add_child(_http)
		_http.request_completed.connect(_on_github_resposta)


func _atualizar_github_automatico() -> void:
	_http_pronto()
	if _timer_github == null:
		_timer_github = Timer.new()
		_timer_github.wait_time = 180.0
		_timer_github.timeout.connect(func():
			if _modo_github == "" or _modo_github == "auto":
				_atualizar_github_automatico())
		add_child(_timer_github)
		_timer_github.start()
	if _modo_github != "" and _modo_github != "auto":
		return
	_modo_github = "auto"
	_diz("Verificando atualizações no GitHub…")
	_http.request(GITHUB_API, [], HTTPClient.METHOD_GET)


func _verificar_github() -> void:
	_http_pronto()
	_modo_github = "verificar"
	_diz("Verificando GitHub…")
	_http.request(GITHUB_API, [], HTTPClient.METHOD_GET)


func _on_github_resposta(_result: int, codigo: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var txt := body.get_string_from_utf8()
	if _modo_github == "sync":
		_sync_recebido(codigo, txt)
		return
	if _modo_github == "baixar":
		var nome: String = _github_current.get("arquivo", "")
		if codigo == 200:
			var f := FileAccess.open(base + "/" + nome, FileAccess.WRITE)
			if f:
				f.store_string(txt)
				f.close()
			_diz("OK: %s" % nome)
		else:
			_diz("Falha %s: %d" % [nome, codigo])
		_baixar_proximo_github()
		return
	if codigo != 200:
		if _modo_github == "verificar":
			_popup("Erro ao verificar GitHub", "Código %d: %s" % [codigo, txt.left(500)])
		else:
			_diz("GitHub indisponível (código %d). Usando a versão local." % codigo)
		return
	var j: Variant = JSON.parse_string(txt)
	if not (j is Array and j.size() > 0):
		_diz("Resposta do GitHub inválida.")
		return
	var commit: Dictionary = j[0] as Dictionary
	var sha: String = str(commit.get("sha", "?")).left(7)
	var info: Dictionary = commit.get("commit", {}) if commit.get("commit") is Dictionary else {}
	var msg: String = str(info.get("message", ""))
	if _modo_github == "verificar":
		var data: String = str((info.get("author", {}) as Dictionary).get("date", ""))
		_popup("Última atualização no GitHub", "Commit: %s\nData: %s\nMensagem: %s" % [sha, data.left(19).replace("T", " "), msg.left(200)])
		return
	_modo_github = ""
	var memoria := _sync_ler()
	if str(memoria.get("sha", "")) == sha:
		_diz("Mapa já está atualizado (%s)." % sha)
		return
	if base != "res://data":
		return
	if sujo or not pendentes().is_empty():
		_diz("Há versão nova no GitHub (%s), mas você tem mudanças ainda não publicadas: publique e use \"Atualizar do GitHub\"." % sha)
		return
	_sync_comecar(sha)


func _atualizar_do_github() -> void:
	var d := ConfirmationDialog.new()
	d.title = "Atualizar do GitHub"
	d.dialog_text = "Isso vai baixar os arquivos de mapa mais recentes do GitHub e substituir os locais.\nMudanças não salvas no editor SERÃO PERDIDAS.\n\nContinuar?"
	d.ok_button_text = "Atualizar"
	d.cancel_button_text = "Cancelar"
	d.min_size = Vector2i(480, 180)
	add_child(d)
	d.confirmed.connect(func(): d.queue_free(); _fazer_atualizacao_github())
	d.canceled.connect(d.queue_free)
	d.popup_centered()


func _fazer_atualizacao_github() -> void:
	_http_pronto()
	_modo_github = "baixar"
	_diz("Baixando do GitHub…")
	_github_queue = ARQUIVOS.duplicate()
	_github_queue.reverse()
	_baixar_proximo_github()


func _baixar_proximo_github() -> void:
	if _github_queue.is_empty():
		_modo_github = ""
		_diz("Atualização do GitHub concluída.")
		carregar()
		_montar_painel()
		tela.queue_redraw()
		_popup("Atualizado", "Todos os arquivos foram baixados do GitHub e recarregados.")
		return
	var nome: String = _github_queue.pop_back()
	_diz("Baixando %s…" % nome)
	_github_current = {"arquivo": nome}
	_http.request("%s/%s" % [GITHUB_RAW, nome], [], HTTPClient.METHOD_GET)


# ------------------------------------------------------------ lojas e estações no mapa
## Estações de produção que o jogo monta dentro de cada prédio: id do prédio -> nomes.
const ESTACOES_PREDIO := {
	"ferraria": ["Forja", "Bigorna"], "casa_elyra": ["Escrita de livros"], "casa_zaira": ["Papel e livros"],
	"casa_lira": ["Junção de varinhas"], "casa_tarek": ["Tear", "Mesa de corte"], "casa_12": ["Serraria (bancada)", "Curtume"], "joalheiro": ["Bancada de joalheiro"],
	"vila_ferraria": ["Forja", "Bigorna"], "vila_joalheiro": ["Bancada de joalheiro"], "vila_escola": ["Papel e livros", "Junção de varinhas"], "vila_tecelagem": ["Tear", "Mesa de corte", "Curtume"], "vila_serraria": ["Serraria (bancada)"],
}
var _lojas_nomes := {}


## Placa de cada prédio (lojas_interior.json) e as estações dele, escritas sobre o prédio.
func _texto_loja(p: Vector2, s: String, cor: Color) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	tela.draw_string_outline(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK)
	tela.draw_string(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, cor)


func _desenhar_lojas() -> void:
	if _lojas_nomes.is_empty():
		var arq := base + "/lojas_interior.json"
		var j = JSON.parse_string(FileAccess.get_file_as_string(arq)) if FileAccess.file_exists(arq) else {}
		if j is Dictionary:
			for k in j:
				if j[k] is Dictionary and (j[k] as Dictionary).has("placa"):
					_lojas_nomes[str(k)] = str(j[k].placa)
	if zoom < 0.3 and ferramenta != "predio":
		return
	for chave in ["plantacao", "criadouro"]:  # o jogo abre uma clareira de 12×12 em volta
		var e: Vector2 = _v(cidade.get(chave, ESTACOES_PADRAO[chave]))
		tela.draw_polyline(call("_quadro", Rect2(e.x - 6.0, e.y - 6.0, 12.0, 12.0)), Color(0.55, 0.9, 0.4) if chave == "plantacao" else Color(0.85, 0.6, 0.95), 2.0)
	var fonte := ThemeDB.fallback_font
	for b in predios:
		var id := str(b.id)
		var c := na_tela(Rect2(b.x, b.y, b.w, b.h).get_center())
		var y := 14.0
		if _lojas_nomes.has(id) and str(b.get("nome", "")) == "":  # com nome próprio, ele já está escrito
			_texto_loja(c + Vector2(0, y), "Loja: " + _lojas_nomes[id], Color(1, 0.85, 0.4))
			y += 14.0
		for e in ESTACOES_PREDIO.get(id, []):
			var w := fonte.get_string_size(str(e), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var q := c + Vector2(-w * 0.5 - 9, y - 4)
			tela.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -5), q + Vector2(5, 0), q + Vector2(0, 5), q + Vector2(-5, 0)]), Color(0.95, 0.72, 0.25))
			_texto_loja(c + Vector2(0, y), str(e), Color(0.95, 0.72, 0.25))
			y += 14.0


# ------------------------------------------------------------ atualização automática
const SYNC := "user://sync_github.json"
const EXTRAS := ["ilhas.json", "lojas_interior.json", "tipos_predio.json", "interiores.json",
	"mochilas.json", "balanceamento.json", "madeiras.json", "metais.json", "rochas.json", "arvores.json", "colmeias.json", "categorias.json"]
var _timer_github: Timer
var _sync_fila: Array = []
var _sync_atual := ""
var _sync_sha := ""
var _sync_mudou: Array = []
var _sync_conflitos: Array = []
var _sync_memoria := {}


func _sync_ler() -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string(SYNC)) if FileAccess.file_exists(SYNC) else {}
	return j if j is Dictionary else {}


func _sync_gravar() -> void:
	var f := FileAccess.open(SYNC, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_sync_memoria))
		f.close()


func _texto_local(nome: String) -> String:
	return FileAccess.get_file_as_string(base + "/" + nome).replace("\r\n", "\n")


func _sync_comecar(sha: String) -> void:
	_sync_memoria = _sync_ler()
	if not _sync_memoria.has("md5"):
		_sync_memoria["md5"] = {}
	_sync_sha = sha
	_sync_mudou = []
	_sync_conflitos = []
	_sync_fila = ARQUIVOS.duplicate()
	_sync_fila.append_array(EXTRAS)
	_sync_fila.reverse()
	_modo_github = "sync"
	_sync_proximo()


func _sync_proximo() -> void:
	if _sync_fila.is_empty():
		_modo_github = ""
		_sync_memoria["sha"] = _sync_sha
		_sync_gravar()
		if not _sync_mudou.is_empty():
			carregar()
			_montar_painel()
			tela.queue_redraw()
		var msg := "Atualizado do GitHub (%s): %d arquivo(s) novo(s)." % [_sync_sha, _sync_mudou.size()] if not _sync_mudou.is_empty() else "Mapa já está atualizado (%s)." % _sync_sha
		if not _sync_conflitos.is_empty():
			msg += " Não mexi em %s (mudaram aqui e no GitHub): use \"Atualizar do GitHub\" se quiser a versão de lá." % ", ".join(_sync_conflitos)
		print("EDITOR sync: ", msg)
		_diz(msg)
		return
	_sync_atual = _sync_fila.pop_back()
	_http.request("%s/%s" % [GITHUB_RAW, _sync_atual], [], HTTPClient.METHOD_GET)


func _sync_recebido(codigo: int, txt: String) -> void:
	var nome := _sync_atual
	if codigo == 200 and txt != "":
		var remoto := txt.replace("\r\n", "\n")
		var local := _texto_local(nome)
		var md_local := local.md5_text()
		var md_remoto := remoto.md5_text()
		var md: Dictionary = _sync_memoria["md5"]
		var conhecido := str(md.get(nome, ""))
		if md_local == md_remoto:
			md[nome] = md_remoto
		else:
			var no_git := DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://").path_join("../.git")) or FileAccess.file_exists(ProjectSettings.globalize_path("res://").path_join("../.git"))
			# só troco o que ninguém mexeu desde a última vez; num clone do git quem decide é o git
			if (conhecido != "" and conhecido == md_local) or (conhecido == "" and (local == "" or not no_git)):
				var f := FileAccess.open(base + "/" + nome, FileAccess.WRITE)
				if f:
					f.store_string(remoto.replace("\n", "\r\n") if FileAccess.get_file_as_string(base + "/" + nome).contains("\r\n") else remoto)
					f.close()
					md[nome] = md_remoto
					_sync_mudou.append(nome)
			else:
				_sync_conflitos.append(nome)
	_sync_proximo()
