extends Control
## EDITOR DE MAPA do Arson (programa do computador; não vai para o site nem para o app).
## Abre pelo atalho "Arson - Editor de Mapa" (ferramentas/editor/instalar.ps1) ou:
##   Godot --path godot res://editor/editor.tscn
## Mexe em: terreno (ilha.txt), prédios (predios.json), cidade (cidade.json: objetos, lampiões,
## portões, bonecos, praça, pescador, guardas e moradores), chefes (regioes.json) e
## acampamentos (acampamentos.json). Os demais dados abrem como texto ("Dados").

const AJUDA := "Botão direito ou do meio: arrastar a tela  ·  Roda: zoom  ·  WASD: mover  ·  Ctrl+Z: desfazer  ·  Ctrl+S: salvar  ·  Del: apagar o selecionado  ·  R: girar  ·  V: trocar a visão"
## Terrenos: [letra, nome, cor].
const TERRENOS := [
	[".", "Grama", Color(0.24, 0.45, 0.2)], [",", "Areia", Color(0.76, 0.68, 0.45)], [":", "Terra / estrada", Color(0.47, 0.34, 0.2)],
	["#", "Calçamento", Color(0.55, 0.53, 0.5)], ["~", "Água", Color(0.12, 0.3, 0.52)], ["=", "Ponte / píer", Color(0.5, 0.36, 0.18)],
	["f", "Floresta", Color(0.1, 0.28, 0.1)], ["r", "Rocha (andável)", Color(0.4, 0.4, 0.42)], ["R", "Parede de pedra", Color(0.2, 0.18, 0.18)],
	["M", "Muralha da cidade", Color(0.72, 0.7, 0.62)], ["Q", "Torre (bloco 3×3)", Color(0.85, 0.8, 0.66)], ["I", "Piso de prédio", Color(0.62, 0.42, 0.3)],
	["g", "Cemitério", Color(0.3, 0.33, 0.3)], ["n", "Neve", Color(0.82, 0.86, 0.92)], ["j", "Selva", Color(0.07, 0.36, 0.2)], ["k", "Chão de caverna", Color(0.3, 0.26, 0.24)],
	["v", "Cinzas do vulcão", Color(0.28, 0.2, 0.2)], ["w", "Cinzas escuras", Color(0.18, 0.13, 0.13)], ["z", "Arena do dragão", Color(0.42, 0.18, 0.14)],
	["l", "Lava", Color(0.95, 0.42, 0.08)], ["b", "Acampamento (bandidos)", Color(0.46, 0.38, 0.2)], ["o", "Acampamento (orcs)", Color(0.4, 0.28, 0.16)],
	["y", "Chão dos ciclopes", Color(0.55, 0.46, 0.26)],
]
const FERRAMENTAS := [["terreno", "Terreno"], ["objeto", "Objetos"], ["predio", "Prédios"], ["portao", "Portões e portas"], ["ponto", "Pontos"], ["pessoa", "Pessoas"], ["spawn", "Monstros (onde nascem)"], ["chefe", "Chefes e acampamentos"]]
const PONTOS := [["lampioes", "Lampião"], ["bonecos", "Boneco de treino"], ["praca", "Praça (roda da noite)"], ["pescador", "Pescador"]]
## Larguras dos vãos que podem ser abertos numa muralha: [tiles, nome].
const VAOS := [["4", "Portão grande (4 tiles)"], ["3", "Portão médio (3 tiles)"], ["2", "Porta (2 tiles)"]]
const MODELOS := ["taverneira", "vendedora", "carregador", "aguadeira", "anfora", "sacerdotisa", "fregues", "mercador", "ferreiro", "viajante", "guarda"]
## Arquivos que o editor grava.
const ARQUIVOS := ["maps/ilha.txt", "predios.json", "cidade.json", "regioes.json", "acampamentos.json", "monstros.json", "saque.json", "quests.json", "falas.json", "ajustes.json", "spawns.json"]
const EditorDados := preload("res://editor/editor_dados.gd")
const TEXTOS := ["ajustes.json", "spawns.json", "regioes.json", "acampamentos.json", "cidade.json", "predios.json", "falas.json", "monstros.json", "quests.json", "saque.json"]

var base := "res://data"
var linhas: PackedStringArray = PackedStringArray()
var predios: Array = []
var cidade := {}
var regioes: Array = []
var acampamentos: Array = []
var tipos := {}
var monstros := {}
var saque := {}
var quests: Array = []
var falas := {}
var ajustes := {}
var spawns: Array = []
## Impressão de cada arquivo no disco ao carregar: se outra pessoa mudar, o editor não grava por cima.
var _carimbo := {}
## Arquivos que o editor gravou e ainda não publicou (só estes vão no Publicar).
const PENDENTES := "user://editor_pendentes.json"
## Como cada arquivo estava ao carregar (só o que mudou é regravado).
var _original := {}
var spawn_novo := "rato"
var spawn_elite := false
var spawn_volta := 0.0
## Tela de dados (monstros, personagens...) e a área do mapa.
var dados: Control
var _meio: HBoxContainer
var _btn_modo: Button
var _crlf := {}
var _w := 0

var ferramenta := "terreno"
var terreno := "."
var pincel := 1
var balde := false
var objeto_novo := "barril"
var predio_novo := "casa_a"
var vao_novo := 4
## Objetos e prédios novos já nascem girados?
var giro_novo := false
var ponto_novo := "lampioes"
var modelo_novo := "viajante"
var chefe_novo := ""
## O que está selecionado: {tipo, i, k} ({} = nada).
var sel := {}
var iso := true
var cam := Vector2.ZERO
var zoom := 0.45
var sujo := false
var _desfazer: Array = []
var _img: Image
var _tex: ImageTexture
var _arrasto := false
var _pintando := false
var _movendo := false
var _desloc := Vector2.ZERO
var _tile := Vector2i(-1, -1)
var _mini := {}

var tela: Control
var painel: VBoxContainer
var status: Label
var aviso: Label


# ------------------------------------------------------------ dados
func _ler(nome: String) -> String:
	var t := FileAccess.get_file_as_string(base + "/" + nome)
	_crlf[nome] = t.contains("\r\n")
	return t.replace("\r\n", "\n")


func _json(nome: String, padrao):
	var j = JSON.parse_string(_ler(nome))
	return j if j != null else padrao


func carregar() -> void:
	linhas = _ler("maps/ilha.txt").trim_suffix("\n").split("\n")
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
	_original = _fotos_dados()
	_carimbo = {}
	for a in ARQUIVOS:
		_carimbo[a] = FileAccess.get_md5(base + "/" + a)
	recarregar_itens()
	sel = {}
	_desfazer.clear()
	sujo = false
	_refazer_textura()


func _gravar_texto(nome: String, texto: String) -> bool:
	var f := FileAccess.open(base + "/" + nome, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(texto.replace("\n", "\r\n") if _crlf.get(nome, false) else texto)
	f.close()
	_carimbo[nome] = FileAccess.get_md5(base + "/" + nome)
	if base == "res://data":
		var p := pendentes()
		if not p.has(nome):
			p.append(nome)
			_gravar_pendentes(p)
	return true


func pendentes() -> Array:
	var j = JSON.parse_string(FileAccess.get_file_as_string(PENDENTES)) if FileAccess.file_exists(PENDENTES) else []
	return j if j is Array else []


func _gravar_pendentes(p: Array) -> void:
	var f := FileAccess.open(PENDENTES, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(p))


## Arquivos que mudaram no disco desde que o editor os carregou.
func mudaram_fora() -> PackedStringArray:
	var r := PackedStringArray()
	for a in _carimbo:
		if FileAccess.get_md5(base + "/" + a) != _carimbo[a]:
			r.append(a)
	return r


## JSON legível: uma linha por item das listas.
func _bonito(v) -> String:
	if v is Array:
		if v.is_empty() or not (v[0] is Dictionary or v[0] is Array):
			return JSON.stringify(v)
		return "[\n " + ",\n ".join(v.map(func(x): return JSON.stringify(_inteiros(x), "", false))) + "\n]"
	var partes := PackedStringArray()
	for k in v:
		var val = v[k]
		if val is Array and not val.is_empty() and (val[0] is Dictionary or val[0] is Array):
			partes.append(" %s: [\n  %s\n ]" % [JSON.stringify(k), ",\n  ".join(val.map(func(x): return JSON.stringify(_inteiros(x), "", false)))])
		else:
			partes.append(" %s: %s" % [JSON.stringify(k), JSON.stringify(_inteiros(val), "", false)])
	return "{\n" + ",\n".join(partes) + "\n}"


## O JSON do Godot lê tudo como número quebrado: volta a escrever inteiros como inteiros.
func _inteiros(v):
	if v is float and v == floorf(v) and absf(v) < 1.0e12:
		return int(v)
	if v is Array:
		return v.map(func(x): return _inteiros(x))
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _inteiros(v[k])
		return d
	return v


## O conteúdo atual de cada arquivo, em forma comparável.
func _fotos_dados() -> Dictionary:
	return {"maps/ilha.txt": "\n".join(linhas), "predios.json": JSON.stringify(predios), "cidade.json": JSON.stringify(cidade),
		"regioes.json": JSON.stringify(regioes), "acampamentos.json": JSON.stringify(acampamentos), "monstros.json": JSON.stringify(monstros),
		"saque.json": JSON.stringify(saque), "quests.json": JSON.stringify(quests), "falas.json": JSON.stringify(falas),
		"ajustes.json": JSON.stringify(ajustes), "spawns.json": JSON.stringify(spawns)}


func _texto_de(nome: String) -> String:
	match nome:
		"maps/ilha.txt": return "\n".join(linhas) + "\n"
		"predios.json": return _bonito(predios) + "\n"
		"cidade.json": return _bonito(cidade) + "\n"
		"acampamentos.json": return _bonito(acampamentos) + "\n"
		"spawns.json": return _bonito(spawns) + "\n"
		"regioes.json": return JSON.stringify(_inteiros(regioes), " ", false) + "\n"
		"monstros.json": return JSON.stringify(_inteiros(monstros), " ", false) + "\n"
		"saque.json": return JSON.stringify(_inteiros(saque), " ", false) + "\n"
		"quests.json": return JSON.stringify(_inteiros(quests), " ", false) + "\n"
		"falas.json": return JSON.stringify(falas, " ", false) + "\n"
		_: return JSON.stringify(_inteiros(ajustes), " ", false) + "\n"


## Grava só os arquivos que mudaram.
func salvar() -> bool:
	get_viewport().gui_release_focus()  # campo de texto ainda aberto entra na gravação
	var agora := _fotos_dados()
	var ok := true
	var fora := mudaram_fora()
	for nome in fora:
		if agora.get(nome, "") != _original.get(nome, ""):
			_popup("Nada foi salvo", "Estes arquivos mudaram fora do editor depois que você abriu:\n%s\n\nClique em Recarregar (suas mudanças não salvas neles serão perdidas) e refaça." % "\n".join(fora))
			return false
	for nome in agora:
		if agora[nome] != _original.get(nome, ""):
			ok = _gravar_texto(nome, _texto_de(nome)) and ok
	if ok:
		_original = agora
		sujo = false
	return ok


## Atualiza o catálogo de itens do editor com o que foi mudado (nomes e atributos).
func recarregar_itens() -> void:
	Ajustes.usar(ajustes)
	ItemDB.items.clear()
	ItemDB._ready()


# ------------------------------------------------------------ desfazer
func marcar() -> void:
	_desfazer.append({"l": linhas.duplicate(), "p": predios.duplicate(true), "c": cidade.duplicate(true), "r": regioes.duplicate(true), "a": acampamentos.duplicate(true),
		"m": monstros.duplicate(true), "s": saque.duplicate(true), "q": quests.duplicate(true), "f": falas.duplicate(true), "j": ajustes.duplicate(true), "sp": spawns.duplicate(true)})
	if _desfazer.size() > 80:
		_desfazer.pop_front()
	sujo = true


func desfazer() -> void:
	if _desfazer.is_empty():
		_diz("Nada para desfazer.")
		return
	var s: Dictionary = _desfazer.pop_back()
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
	_montar_painel()


# ------------------------------------------------------------ terreno
func letra(x: int, y: int) -> String:
	if y < 0 or y >= linhas.size() or x < 0 or x >= linhas[y].length():
		return "~"
	return linhas[y][x]


func _cor(c: String) -> Color:
	for t in TERRENOS:
		if t[0] == c:
			return t[2]
	return Color(0.24, 0.45, 0.2) if c == "@" else Color(0.5, 0.0, 0.5)


func pintar(x: int, y: int, c: String) -> void:
	if y < 0 or y >= linhas.size() or x < 0 or x >= linhas[y].length() or linhas[y][x] == c:
		return
	var l: String = linhas[y]
	linhas[y] = l.substr(0, x) + c + l.substr(x + 1)
	_img.set_pixel(x, y, _cor(c))


func pintar_pincel(centro: Vector2i, c: String) -> void:
	var m := pincel / 2
	for dy in pincel:
		for dx in pincel:
			pintar(centro.x - m + dx, centro.y - m + dy, c)
	_tex.update(_img)


## Balde: troca toda a área ligada do mesmo terreno (até 20 mil tiles).
func preencher(ini: Vector2i, c: String) -> void:
	var antes := letra(ini.x, ini.y)
	if antes == c or ini.x < 0 or ini.y < 0 or ini.y >= linhas.size():
		return
	var fila: Array[Vector2i] = [ini]
	var n := 0
	while not fila.is_empty() and n < 20000:
		var p: Vector2i = fila.pop_back()
		if p.x < 0 or p.y < 0 or p.y >= linhas.size() or p.x >= linhas[p.y].length() or linhas[p.y][p.x] != antes:
			continue
		pintar(p.x, p.y, c)
		n += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			fila.append(p + d)
	_tex.update(_img)


func _refazer_textura() -> void:
	_img = Image.create(_w, linhas.size(), false, Image.FORMAT_RGBA8)
	for y in linhas.size():
		for x in linhas[y].length():
			_img.set_pixel(x, y, _cor(linhas[y][x]))
	_tex = ImageTexture.create_from_image(_img)


# ------------------------------------------------------------ projeção
func _proj(g: Vector2) -> Vector2:
	return Iso.to_screen(g) if iso else g * 40.0


func na_tela(g: Vector2) -> Vector2:
	return (_proj(g) - cam) * zoom + tela.size * 0.5


func na_grade(p: Vector2) -> Vector2:
	var m := (p - tela.size * 0.5) / zoom + cam
	return Iso.to_grid(m) if iso else m / 40.0


func centrar(g: Vector2) -> void:
	cam = _proj(g)
	tela.queue_redraw()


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
		"pessoa":
			for chave in ["guardas", "moradores"]:
				var l2: Array = cidade.get(chave, [])
				for i in l2.size():
					var p: Dictionary = l2[i]
					var nome := str(p.nome).get_slice(",", 0)
					if p.has("casa"):
						out.append({"tipo": chave, "i": i, "k": -1, "pos": _casa_pos(str(p.casa)), "nome": nome})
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


func _v(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


func _a(g: Vector2) -> Array:
	return [snappedf(g.x, 0.1), snappedf(g.y, 0.1)]


func _casa_pos(id: String) -> Vector2:
	for b in predios:
		if str(b.id) == id:
			return _porta_de(b, -1.5)
	return Vector2.ZERO


func _nome_monstro(t: String) -> String:
	return str(monstros.get(t, {}).get("name", t))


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
		"guardas", "moradores":
			if int(sel.k) >= 0:
				cidade[sel.tipo][i].rota[sel.k] = _a(g)
		"viajante":
			cidade.viajante[sel.k] = _a(g)
		"spawn":
			spawns[i].pos = _a(g)
		"chefe":
			regioes[i].chefes[sel.k].pos = _a(g)
		"acampamento":
			acampamentos[i].pos = _a(g)


## Onde abrir um vão de "largura" tiles na muralha perto de g ({} = não há muralha ali).
## "atual" é o vão que está sendo movido (conta como muralha).
func vao_na_muralha(g: Vector2, largura: int, atual: Array = []) -> Dictionary:
	var muro := func(x: int, y: int) -> bool:
		if letra(x, y) == "M" or letra(x, y) == "Q":
			return true
		return atual.size() == 4 and Rect2(atual[0], atual[1], atual[2], atual[3]).has_point(Vector2(x + 0.5, y + 0.5))
	var c := Vector2i(floori(g.x), floori(g.y))
	var achou := Vector2i(-1, -1)
	var md := 99.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var q := c + Vector2i(dx, dy)
			var d := (Vector2(q) + Vector2(0.5, 0.5)).distance_to(g)
			if muro.call(q.x, q.y) and d < md:
				md = d
				achou = q
	if achou.x < 0:
		return {}
	# deitado se a muralha segue para os lados; em pé se segue para cima e para baixo
	var lados := 0
	var cima := 0
	for k in range(1, 4):
		lados += int(muro.call(achou.x - k, achou.y)) + int(muro.call(achou.x + k, achou.y))
		cima += int(muro.call(achou.x, achou.y - k)) + int(muro.call(achou.x, achou.y + k))
	var centro := Vector2(28, 98)  # meio da cidade: o portão abre para esse lado
	if lados >= cima:
		var x0 := roundi(g.x - largura * 0.5)
		return {"vao": [x0, achou.y, largura, 1], "dentro": [0, 1 if centro.y > achou.y else -1]}
	var y0 := roundi(g.y - largura * 0.5)
	return {"vao": [achou.x, y0, 1, largura], "dentro": [1 if centro.x > achou.x else -1, 0]}


## Abre ("#") ou fecha ("M") o trecho de muralha de um vão. Torres não são mexidas.
func _muro(vao: Array, c: String) -> void:
	for y in range(int(vao[1]), int(vao[1] + vao[3])):
		for x in range(int(vao[0]), int(vao[0] + vao[2])):
			if letra(x, y) != "Q":
				pintar(x, y, c)
	_tex.update(_img)


## Onde fica a porta de um prédio, "fora" tiles para o lado de fora.
func _porta_de(b: Dictionary, fora := 0.0) -> Vector2:
	var giro := bool(b.get("giro", false))
	var du := float(tipos.get(str(b.tipo), {}).get("porta", float(b.h if giro else b.w) * 0.5))
	if giro:
		return Vector2(float(b.x) + float(b.w) + fora, float(b.y) + du)
	return Vector2(float(b.x) + du, float(b.y) + float(b.h) + fora)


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
		_piso(b, "#" if int(b.x) < 58 and int(b.y) >= 60 else ".")
		b.x = nx
		b.y = ny
		b.w = nw
		b.h = nh
		b["giro"] = not bool(b.get("giro", false))
		_piso(b, "I")
		_tex.update(_img)
	elif tipo_sel == "objeto":
		marcar()
		var o: Dictionary = cidade.objetos[sel.i]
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


## Move o prédio e o piso dele no mapa (o chão antigo vira calçamento na cidade, grama fora).
func mover_predio(i: int, novo: Vector2i) -> void:
	var b: Dictionary = predios[i]
	if novo == Vector2i(int(b.x), int(b.y)) or novo.x < 0 or novo.y < 0 or novo.x + int(b.w) > _w or novo.y + int(b.h) > linhas.size():
		return
	_piso(b, "#" if int(b.x) < 58 and int(b.y) >= 60 else ".")
	b.x = novo.x
	b.y = novo.y
	_piso(b, "I")
	_tex.update(_img)


func _piso(b: Dictionary, c: String) -> void:
	# prédios da vila abandonada não usam piso próprio
	if str(b.id).begins_with("vila_"):
		return
	for y in range(int(b.y), int(b.y) + int(b.h)):
		for x in range(int(b.x), int(b.x) + int(b.w)):
			pintar(x, y, c)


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


func _tamanho(nome: String) -> Vector2:
	if nome.begins_with("npc_"):
		return Vector2(0.32, 0.32)
	if nome.begins_with("arvore") or nome == "pinheiro" or nome == "samambaia":
		return Vector2(0.34, 0.34)
	if nome.begins_with("tenda"):
		return Vector2(1.5, 1.1)
	if nome == "banco" or nome.begins_with("cerca"):
		return Vector2(1.16, 0.27)
	if nome == "carroca":
		return Vector2(1.45, 0.72)
	if nome == "poco":
		return Vector2(1.03, 1.03)
	return Vector2(0.7, 0.7)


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
			_piso(predios[i], "#" if int(predios[i].x) < 58 and int(predios[i].y) >= 60 else ".")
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


## Problemas que travariam o jogo: prédios sem caminho a partir do templo, coisas fora do mapa.
func verificar() -> PackedStringArray:
	var erros := PackedStringArray()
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
	for r0 in regioes:
		for ch in r0.get("tabela", {}):
			for t0 in r0.tabela[ch]:
				if not monstros.has(str(t0)):
					erros.append("A região %s sorteia um monstro que não existe: \"%s\"." % [r0.nome, t0])
	for sp in spawns:
		if not monstros.has(str(sp.tipo)):
			erros.append("Há um monstro posto no mapa que não existe: \"%s\"." % sp.tipo)
		elif WorldMap.BLOCKED.contains(letra(int(sp.pos[0]), int(sp.pos[1]))):
			erros.append("%s foi posto dentro de parede ou água." % _nome_monstro(str(sp.tipo)))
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
	for r in regioes:
		for c in r.get("chefes", []):
			var p := Vector2i(_v(c.pos))
			if not livre.has(p):
				erros.append("Chefe %s está num lugar sem caminho." % _nome_monstro(str(c.tipo)))
	return erros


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
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 8)
	raiz.add_child(topo)
	_btn_modo = _botao("▶ Monstros, personagens e jogo", func(): modo_dados(not dados.visible))
	_btn_modo.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	topo.add_child(_btn_modo)
	for b in [["Salvar", func(): _salvar_com_aviso()], ["Desfazer", func(): desfazer()], ["Verificar", func(): _mostrar_verificacao()],
			["Trocar visão", func(): _trocar_visao()], ["Ir para a cidade", func(): centrar(Vector2(28, 98))], ["Dados (texto)", func(): _janela_texto()],
			["Testar no jogo", func(): _testar()], ["Publicar", func(): _confirmar_publicar()], ["Recarregar", func(): carregar(); _montar_painel(); tela.queue_redraw(); if dados.visible: dados.atualizar()]]:
		topo.add_child(_botao(b[0], b[1]))
	aviso = Label.new()
	aviso.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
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
	dados = EditorDados.new()
	dados.ed = self
	dados.visible = false
	raiz.add_child(dados)
	status = Label.new()
	status.text = AJUDA
	raiz.add_child(status)
	carregar()
	_montar_painel()
	await get_tree().process_frame
	centrar(Vector2(28, 98))
	if args.has("--teste-editor"):
		_teste()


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


func _diz(t: String) -> void:
	if aviso:
		aviso.text = t


func _escolha(opcoes: Array, atual: String, ao_mudar: Callable) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	for i in opcoes.size():
		o.add_item(str(opcoes[i][1]))
		if str(opcoes[i][0]) == atual:
			o.selected = i
	o.item_selected.connect(func(i): ao_mudar.call(str(opcoes[i][0])))
	return o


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


func _montar_painel() -> void:
	for c in painel.get_children():
		c.queue_free()
	painel.add_child(_rotulo("Ferramenta", Color(1, 0.82, 0.4)))
	for f in FERRAMENTAS:
		var chave: String = f[0]
		var b := _botao(f[1], func():
			ferramenta = chave
			sel = {}
			_montar_painel()
			tela.queue_redraw())
		b.toggle_mode = true
		b.button_pressed = chave == ferramenta
		painel.add_child(b)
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
			nomes.sort()
			painel.add_child(_escolha(nomes.map(func(n): return [n, n]), objeto_novo, func(v): objeto_novo = v; _montar_painel()))
			var prev := TextureRect.new()
			prev.texture = load("res://assets/objetos/%s.png" % objeto_novo)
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
			painel.add_child(_escolha(ts.map(func(n): return [n, n]), predio_novo, func(v): predio_novo = v))
		"ponto":
			painel.add_child(_rotulo("Clique no vazio para colocar o item escolhido; arraste para mover."))
			painel.add_child(_escolha(PONTOS, ponto_novo, func(v): ponto_novo = v))
		"spawn":
			painel.add_child(_rotulo("Clique no mapa para pôr um monstro que sempre nasce ali; arraste para mover. Ele usa o nível e os números da aba de dados."))
			var ops2: Array = []
			for k2 in monstros:
				if k2 != "boneco":
					ops2.append([k2, "%s (nv %d)" % [_nome_monstro(k2), int(monstros[k2].get("nivel", 1))]])
			painel.add_child(_escolha(ops2, spawn_novo, func(v): spawn_novo = v))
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
			painel.add_child(_escolha(MODELOS.map(func(n): return [n, n]), modelo_novo, func(v): modelo_novo = v))
		"chefe":
			var ops: Array = [["acampamento", "Acampamento novo"]]
			for k in monstros:
				if monstros[k] is Dictionary and monstros[k].get("chefe", false):
					ops.append([k, "Chefe: " + _nome_monstro(k)])
			if chefe_novo == "":
				chefe_novo = "acampamento"
			painel.add_child(_rotulo("Clique no vazio para colocar; arraste para mover. Acampamentos sem posição fixa são sorteados pelo jogo."))
			painel.add_child(_escolha(ops, chefe_novo, func(v): chefe_novo = v))
			for i in acampamentos.size():
				if not acampamentos[i].has("pos"):
					var n: int = i
					painel.add_child(_botao("Fixar \"%s\" no centro da tela" % acampamentos[i].nome, func():
						marcar()
						acampamentos[n]["pos"] = _a(na_grade(tela.size * 0.5))
						_montar_painel()
						tela.queue_redraw()))
	if not sel.is_empty():
		_painel_sel()


func _painel_sel() -> void:
	painel.add_child(HSeparator.new())
	painel.add_child(_rotulo("Selecionado", Color(1, 0.82, 0.4)))
	var i: int = sel.i
	match str(sel.tipo):
		"objeto":
			var o: Dictionary = cidade.objetos[i]
			painel.add_child(_rotulo(str(o.nome)))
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
			_campo("Nome (id)", str(b.id), func(t): b.id = t.strip_edges())
			painel.add_child(_botao("Girar: porta para o outro lado (R)", girar))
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
				painel.add_child(_rotulo("Aparência"))
				painel.add_child(_escolha(MODELOS.map(func(n): return [n, n]), str(p.modelo), func(v): marcar(); p.modelo = v))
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
			painel.add_child(_escolha(ops3, str(sp2.tipo), func(v): marcar(); sp2.tipo = v; tela.queue_redraw()))
			var ce2 := CheckBox.new()
			ce2.text = "Elite"
			ce2.button_pressed = bool(sp2.get("elite", false))
			ce2.toggled.connect(func(v): marcar(); sp2["elite"] = v; tela.queue_redraw())
			painel.add_child(ce2)
			_campo("Segundos para voltar (0 = normal)", str(sp2.get("respawn", 0)), func(t): sp2["respawn"] = maxf(0.0, t.to_float()))
		"chefe":
			painel.add_child(_rotulo("%s (região %s)" % [_nome_monstro(str(regioes[i].chefes[sel.k].tipo)), regioes[i].nome]))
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


func _popup(titulo: String, texto: String) -> void:
	var d := AcceptDialog.new()
	d.title = titulo
	d.dialog_text = texto
	d.dialog_autowrap = true
	d.min_size = Vector2i(560, 240)
	add_child(d)
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	d.popup_centered()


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


var _envio: Thread
var _espera: AcceptDialog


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


# ------------------------------------------------------------ mouse e teclado
func _entrada(ev: InputEvent) -> void:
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
			mover_sel(g + _desloc)
		status.text = "x %.1f  y %.1f  ·  %s    |    %s" % [g.x, g.y, _nome_terreno(letra(_tile.x, _tile.y)), AJUDA]
		tela.queue_redraw()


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
			marcar()
			_movendo = true
			_desloc = Vector2.ZERO if ferramenta != "predio" else (it.pos as Vector2) - g
			_montar_painel()
	tela.queue_redraw()


func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed:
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


# ------------------------------------------------------------ desenho
func _texto(p: Vector2, s: String, cor := Color.WHITE, tam := 12) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	tela.draw_string_outline(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color.BLACK)
	tela.draw_string(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _quadro(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([na_tela(r.position), na_tela(Vector2(r.end.x, r.position.y)), na_tela(r.end), na_tela(Vector2(r.position.x, r.end.y)), na_tela(r.position)])


func _tex_obj(nome: String) -> Texture2D:
	if not _mini.has(nome):
		var p := "res://assets/objetos/%s.png" % nome
		_mini[nome] = load(p) if ResourceLoader.exists(p) else null
	return _mini[nome]


func _desenhar() -> void:
	if _tex == null:
		return
	var o := na_tela(Vector2.ZERO)
	var ex := na_tela(Vector2(1, 0)) - o
	var ey := na_tela(Vector2(0, 1)) - o
	tela.draw_set_transform_matrix(Transform2D(ex, ey, o))
	tela.draw_texture(_tex, Vector2.ZERO)
	tela.draw_set_transform_matrix(Transform2D())
	# grade quando está perto
	if zoom >= 0.9:
		var c := Vector2i(na_grade(tela.size * 0.5))
		var n := int(22.0 / zoom) + 6
		for x in range(maxi(0, c.x - n), mini(_w, c.x + n) + 1):
			tela.draw_line(na_tela(Vector2(x, maxi(0, c.y - n))), na_tela(Vector2(x, mini(linhas.size(), c.y + n))), Color(0, 0, 0, 0.18))
		for y in range(maxi(0, c.y - n), mini(linhas.size(), c.y + n) + 1):
			tela.draw_line(na_tela(Vector2(maxi(0, c.x - n), y)), na_tela(Vector2(mini(_w, c.x + n), y)), Color(0, 0, 0, 0.18))
	# prédios
	for i in predios.size():
		var b: Dictionary = predios[i]
		var r := Rect2(b.x, b.y, b.w, b.h)
		var marcado: bool = str(sel.get("tipo", "")) == "predio" and sel.i == i
		var q := _quadro(r)
		tela.draw_colored_polygon(q.slice(0, 4), Color(0.9, 0.6, 0.35, 0.35 if ferramenta == "predio" else 0.18))
		tela.draw_polyline(q, Color(1, 0.9, 0.2) if marcado else Color(0.25, 0.12, 0.05), 3.0 if marcado else 1.5)
		if bool(b.get("porta", true)):
			var pp := _porta_de(b)
			var ao_longo := Vector2(0, 0.8) if bool(b.get("giro", false)) else Vector2(0.8, 0)
			tela.draw_line(na_tela(pp - ao_longo), na_tela(pp + ao_longo), Color(0.2, 1.0, 0.4), 4.0)
		if zoom > 0.22 or ferramenta == "predio":
			_texto(na_tela(r.get_center()), str(b.id), Color(1, 0.9, 0.75))
	# objetos desenhados
	for ob in cidade.get("objetos", []):
		var t := _tex_obj(str(ob.nome))
		var p := na_tela(Vector2(ob.x, ob.y))
		if t != null and iso and zoom > 0.25:
			var s: Vector2 = t.get_size() * 0.5 * float(ob.get("escala", 1.0)) * zoom
			# largura negativa desenha espelhado
			var canto := p - Vector2(s.x * 0.5, s.y * 0.88)
			if bool(ob.get("flip", false)):
				tela.draw_texture_rect(t, Rect2(canto, Vector2(-s.x, s.y)), false)
			else:
				tela.draw_texture_rect(t, Rect2(canto, s), false)
		else:
			tela.draw_circle(p, 3.0, Color(0.95, 0.85, 0.5))
	for l in cidade.get("lampioes", []):
		tela.draw_circle(na_tela(_v(l)), 3.5, Color(1.0, 0.7, 0.2))
	for pt in cidade.get("portoes", []):
		var rr: Array = pt.vao
		tela.draw_polyline(_quadro(Rect2(rr[0], rr[1], rr[2], rr[3])), Color(0.9, 0.4, 1.0), 3.0)
	# rotas de quem anda
	if ferramenta == "pessoa":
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
	# acampamentos e chefes sempre à vista na ferramenta deles
	for it in itens():
		var p2 := na_tela(it.pos)
		var marcado2: bool = not sel.is_empty() and it.tipo == sel.tipo and it.i == sel.i and it.k == sel.get("k", 0)
		var cor := Color(1, 0.35, 0.3) if str(it.tipo) in ["chefe", "acampamento"] else (Color(1.0, 0.55, 0.15) if str(it.tipo) == "spawn" else Color(0.35, 0.9, 1.0))
		if it.tipo != "predio":
			tela.draw_circle(p2, 7.0 if marcado2 else 4.5, Color.BLACK)
			tela.draw_circle(p2, 5.5 if marcado2 else 3.2, Color(1, 0.95, 0.2) if marcado2 else cor)
			if marcado2 or (ferramenta != "objeto" and zoom > 0.3) or zoom > 1.1:
				_texto(p2 + Vector2(0, -10), str(it.nome))
	# pincel
	if ferramenta == "terreno" and _tile.x >= 0:
		var m := pincel / 2
		tela.draw_polyline(_quadro(Rect2(_tile.x - m, _tile.y - m, pincel, pincel)), Color(1, 1, 1, 0.9), 2.0)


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
	m["itens_caem"] = [["capuz_aprendiz", 0.5]]
	dados.atual = "rato"
	var travou: bool = not dados.apagar()
	dados._gravar_ajuste("magias", "fogo:1", "mana", 55.0, 12.0)
	dados._gravar_ajuste("classes", "fogo", "dano", 1.5, 1.0)
	dados._gravar_ajuste("classes", "agua", "dano", 1.0, 1.0)
	dados.categoria = "itens"
	dados.atual = "capuz_aprendiz"
	var item: bool = dados.duplicar("capuz_real")
	ok = ok and item and travou and ajustes.itens.capuz_real.base == "capuz_aprendiz" and not ajustes.classes.has("agua") and ItemDB.get_item("capuz_real") != null
	modo_dados(false)
	ferramenta = "spawn"
	spawn_novo = "rato_gigante"
	spawn_elite = true
	criar(Vector2(82.5, 40.5))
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
	for a in ARQUIVOS + ["tipos_predio.json"]:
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
		centrar(Vector2(28, 98))
		await get_tree().process_frame
		await get_tree().process_frame
	ferramenta = "terreno"
	terreno = "~"
	pincel = 3
	_clicar(na_tela(Vector2(80.5, 20.5)), false)
	_pintando = false
	var pintou := letra(80, 20) == "~" and letra(79, 19) == "~"
	desfazer()
	pintou = pintou and letra(80, 20) != "~"
	print("EDITOR pintar e desfazer=", pintou)
	ok = ok and pintou
	ferramenta = "objeto"
	objeto_novo = "barril"
	var n: int = cidade.objetos.size()
	criar(Vector2(80.0, 20.0))
	mover_sel(Vector2(82.0, 21.0))
	var obj: Dictionary = cidade.objetos[n]
	ok = ok and cidade.objetos.size() == n + 1 and absf(float(obj.x) - 82.0) < 0.01 and absf(float(obj.cx) - 81.65) < 0.02
	ferramenta = "predio"
	var casa := -1
	for i in predios.size():
		if str(predios[i].id) == "casa_13":
			casa = i
	var de := Vector2i(int(predios[casa].x), int(predios[casa].y))
	marcar()
	mover_predio(casa, de + Vector2i(0, -1))
	ok = ok and letra(de.x, de.y - 1) == "I" and letra(de.x, de.y + int(predios[casa].h) - 1) == "#"
	desfazer()
	ferramenta = "chefe"
	chefe_novo = "acampamento"
	criar(Vector2(80.0, 25.0))
	ok = ok and acampamentos.size() > 0 and acampamentos[-1].has("pos")
	ferramenta = "pessoa"
	modelo_novo = "viajante"
	criar(Vector2(28.0, 80.0))
	ok = ok and str(cidade.moradores[-1].modelo) == "viajante"
	apagar()
	# muralha em volta do templo: a verificação precisa reclamar
	ferramenta = "terreno"
	marcar()
	for x in range(0, 58):
		pintar(x, 80, "M")
	ok = ok and verificar().size() > e0
	desfazer()
	# portão encaixado na muralha, movido, virado e apagado
	ferramenta = "portao"
	vao_novo = 2
	var ng: int = cidade.portoes.size()
	criar(Vector2(14.0, 60.5))
	var pv: Array = cidade.portoes[-1].vao
	var g1: bool = cidade.portoes.size() == ng + 1 and int(pv[2]) == 2 and int(pv[1]) == 60 and letra(int(pv[0]), 60) == "#" and letra(int(pv[0]) + 1, 60) == "#"
	mover_sel(Vector2(18.0, 60.5))
	g1 = g1 and letra(int(pv[0]), 60) == "M" and letra(int(cidade.portoes[-1].vao[0]), 60) == "#"
	var agora: Array = cidade.portoes[-1].vao.duplicate()
	apagar()
	g1 = g1 and cidade.portoes.size() == ng and letra(int(agora[0]), 60) == "M"
	criar(Vector2(80.0, 40.0))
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
	print("EDITOR OK" if ok else "EDITOR FALHOU")
	get_tree().quit()
