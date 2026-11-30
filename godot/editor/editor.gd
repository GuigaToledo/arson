extends Control
## EDITOR DE MAPA do Arson (programa do computador; não vai para o site nem para o app).
## Abre pelo atalho "Arson - Editor de Mapa" (ferramentas/editor/instalar.ps1) ou:
##   Godot --path godot res://editor/editor.tscn
## Mexe em: terreno (ilha.txt), prédios (predios.json), cidade (cidade.json: objetos, lampiões,
## portões, bonecos, praça, pescador, guardas e moradores), chefes (regioes.json) e
## acampamentos (acampamentos.json). Os demais dados abrem como texto ("Dados").

const AJUDA := "Botão direito ou do meio: arrastar a tela  ·  Roda: zoom  ·  WASD: mover  ·  Ctrl+Z: desfazer  ·  Ctrl+S: salvar  ·  Del: apagar o selecionado  ·  V: trocar a visão"
## Terrenos: [letra, nome, cor].
const TERRENOS := [
	[".", "Grama", Color(0.24, 0.45, 0.2)], [",", "Areia", Color(0.76, 0.68, 0.45)], [":", "Terra / estrada", Color(0.47, 0.34, 0.2)],
	["#", "Calçamento", Color(0.55, 0.53, 0.5)], ["~", "Água", Color(0.12, 0.3, 0.52)], ["=", "Ponte / píer", Color(0.5, 0.36, 0.18)],
	["f", "Floresta", Color(0.1, 0.28, 0.1)], ["r", "Rocha (andável)", Color(0.4, 0.4, 0.42)], ["R", "Parede de pedra", Color(0.2, 0.18, 0.18)],
	["M", "Muralha da cidade", Color(0.72, 0.7, 0.62)], ["Q", "Torre (bloco 3×3)", Color(0.85, 0.8, 0.66)], ["I", "Piso de prédio", Color(0.62, 0.42, 0.3)],
	["g", "Cemitério", Color(0.3, 0.33, 0.3)], ["j", "Selva", Color(0.07, 0.36, 0.2)], ["k", "Chão de caverna", Color(0.3, 0.26, 0.24)],
	["v", "Cinzas do vulcão", Color(0.28, 0.2, 0.2)], ["w", "Cinzas escuras", Color(0.18, 0.13, 0.13)], ["z", "Arena do dragão", Color(0.42, 0.18, 0.14)],
	["l", "Lava", Color(0.95, 0.42, 0.08)], ["b", "Acampamento (bandidos)", Color(0.46, 0.38, 0.2)], ["o", "Acampamento (orcs)", Color(0.4, 0.28, 0.16)],
	["y", "Chão dos ciclopes", Color(0.55, 0.46, 0.26)],
]
const FERRAMENTAS := [["terreno", "Terreno"], ["objeto", "Objetos"], ["predio", "Prédios"], ["ponto", "Pontos"], ["pessoa", "Pessoas"], ["chefe", "Chefes e acampamentos"]]
const PONTOS := [["lampioes", "Lampião"], ["bonecos", "Boneco de treino"], ["portoes", "Portão (4 tiles)"], ["praca", "Praça (roda da noite)"], ["pescador", "Pescador"]]
const MODELOS := ["taverneira", "vendedora", "carregador", "aguadeira", "anfora", "sacerdotisa", "fregues", "mercador", "ferreiro", "viajante", "guarda"]
## Arquivos que o editor grava.
const ARQUIVOS := ["maps/ilha.txt", "predios.json", "cidade.json", "regioes.json", "acampamentos.json"]
const TEXTOS := ["regioes.json", "acampamentos.json", "cidade.json", "predios.json", "falas.json", "monstros.json", "quests.json", "saque.json"]

var base := "res://data"
var linhas: PackedStringArray = PackedStringArray()
var predios: Array = []
var cidade := {}
var regioes: Array = []
var acampamentos: Array = []
var tipos := {}
var monstros := {}
var _crlf := {}
var _w := 0

var ferramenta := "terreno"
var terreno := "."
var pincel := 1
var balde := false
var objeto_novo := "barril"
var predio_novo := "casa_a"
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
	sel = {}
	_desfazer.clear()
	sujo = false
	_refazer_textura()


func _gravar_texto(nome: String, texto: String) -> bool:
	var f := FileAccess.open(base + "/" + nome, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(texto.replace("\n", "\r\n") if _crlf.get(nome, false) else texto)
	return true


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


func salvar() -> bool:
	var ok := _gravar_texto("maps/ilha.txt", "\n".join(linhas) + "\n")
	ok = _gravar_texto("predios.json", _bonito(predios) + "\n") and ok
	ok = _gravar_texto("cidade.json", _bonito(cidade) + "\n") and ok
	ok = _gravar_texto("regioes.json", JSON.stringify(_inteiros(regioes), " ", false) + "\n") and ok
	ok = _gravar_texto("acampamentos.json", _bonito(acampamentos) + "\n") and ok
	if ok:
		sujo = false
	return ok


# ------------------------------------------------------------ desfazer
func marcar() -> void:
	_desfazer.append({"l": linhas.duplicate(), "p": predios.duplicate(true), "c": cidade.duplicate(true), "r": regioes.duplicate(true), "a": acampamentos.duplicate(true)})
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
		"ponto":
			for chave in ["lampioes", "bonecos"]:
				var l: Array = cidade.get(chave, [])
				for i in l.size():
					out.append({"tipo": chave, "i": i, "k": 0, "pos": _v(l[i]), "nome": "lampião" if chave == "lampioes" else "boneco"})
			var pts: Array = cidade.get("portoes", [])
			for i in pts.size():
				var r: Array = pts[i].vao
				out.append({"tipo": "portoes", "i": i, "k": 0, "pos": Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5), "nome": "portão"})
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
			return Vector2(b.x + b.w * 0.5, b.y + b.h - 1.5)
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
			var r: Array = cidade.portoes[i].vao
			r[0] = roundi(g.x - float(r[2]) * 0.5)
			r[1] = roundi(g.y - float(r[3]) * 0.5)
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
		"chefe":
			regioes[i].chefes[sel.k].pos = _a(g)
		"acampamento":
			acampamentos[i].pos = _a(g)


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
	marcar()
	match ferramenta:
		"objeto":
			var tam := _tamanho(objeto_novo)
			if not cidade.has("objetos"):
				cidade["objetos"] = []
			var x := snappedf(g.x, 0.1)
			var y := snappedf(g.y, 0.1)
			cidade.objetos.append({"nome": objeto_novo, "x": x, "y": y, "cx": snappedf(x - tam.x * 0.5, 0.01), "cy": snappedf(y - tam.y * 0.5, 0.01),
				"w": tam.x, "h": tam.y, "flip": false, "sombra": true, "escala": 1})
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
			var n := 1
			while predios.any(func(q): return str(q.id) == "%s_%d" % [predio_novo, n]):
				n += 1
			var b := {"id": "%s_%d" % [predio_novo, n], "tipo": predio_novo, "x": clampi(roundi(g.x - tw * 0.5), 0, _w - tw), "y": clampi(roundi(g.y - th * 0.5), 0, linhas.size() - th), "w": tw, "h": th}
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
				"portoes":
					cidade.portoes.append({"vao": [roundi(g.x - 2), int(g.y), 4, 1], "dentro": [0, 1]})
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
		"objeto", "lampioes", "bonecos", "portoes":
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
	if templo.is_empty():
		return erros
	var ini := Vector2i(int(templo.x + templo.w * 0.5), int(templo.y + templo.h - 2))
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
		if not livre.has(Vector2i(int(b.x + b.w * 0.5), int(b.y + b.h - 2))):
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
	for b in [["Salvar", func(): _salvar_com_aviso()], ["Desfazer", func(): desfazer()], ["Verificar", func(): _mostrar_verificacao()],
			["Trocar visão", func(): _trocar_visao()], ["Ir para a cidade", func(): centrar(Vector2(28, 98))], ["Dados (texto)", func(): _janela_texto()],
			["Testar no jogo", func(): _testar()], ["Publicar", func(): _confirmar_publicar()], ["Recarregar", func(): carregar(); _montar_painel(); tela.queue_redraw()]]:
		topo.add_child(_botao(b[0], b[1]))
	aviso = Label.new()
	aviso.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	topo.add_child(aviso)
	var meio := HBoxContainer.new()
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
	status = Label.new()
	status.text = AJUDA
	raiz.add_child(status)
	carregar()
	_montar_painel()
	await get_tree().process_frame
	centrar(Vector2(28, 98))
	if args.has("--teste-editor"):
		_teste()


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
		"predio":
			painel.add_child(_rotulo("Clique no vazio para construir; arraste para mover. A porta fica na frente (embaixo)."))
			var ts: Array = tipos.keys()
			ts.sort()
			painel.add_child(_escolha(ts.map(func(n): return [n, n]), predio_novo, func(v): predio_novo = v))
		"ponto":
			painel.add_child(_rotulo("Clique no vazio para colocar o item escolhido; arraste para mover."))
			painel.add_child(_escolha(PONTOS, ponto_novo, func(v): ponto_novo = v))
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
			for par in [["flip", "Espelhado"], ["sombra", "Faz sombra"]]:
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
			painel.add_child(_botao("Virar o portão (deitado / em pé)", func():
				marcar()
				var r: Array = pt.vao
				pt.vao = [r[0], r[1], r[3], r[2]]
				pt.dentro = [pt.dentro[1], pt.dentro[0]]
				tela.queue_redraw()))
			painel.add_child(_botao("Abrir para o outro lado", func():
				marcar()
				pt.dentro = [-pt.dentro[0], -pt.dentro[1]]))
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
	if not salvar():
		_diz("Não consegui gravar os arquivos.")
		return
	var repo := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var log := PackedStringArray()
	var rodar := func(args: Array) -> int:
		var saida: Array = []
		var r := OS.execute("git", ["-C", repo] + args, saida, true)
		log.append("> git %s\n%s" % [" ".join(args), "".join(saida).strip_edges()])
		return r
	var arqs: Array = []
	for a in ARQUIVOS + ["falas.json", "monstros.json", "quests.json", "saque.json"]:
		arqs.append("godot/data/" + a)
	rodar.call(["add"] + arqs)
	var r: int = rodar.call(["commit", "-m", "Mapa: mudanças feitas pelo editor"])
	if r == 0:
		r = rodar.call(["pull", "--rebase", "--autostash"])
		if r == 0:
			r = rodar.call(["push"])
	_popup("Publicado" if r == 0 else "Não foi publicado",
		("Mapa enviado. O site e o app atualizam em alguns minutos.\n\n" if r == 0 else "Veja a mensagem abaixo (se não houve mudanças, não há o que publicar).\n\n") + "\n".join(log).right(1800))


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
	elif k.keycode == KEY_DELETE:
		apagar()
	elif k.keycode == KEY_V:
		_trocar_visao()
	tela.queue_redraw()


func _process(delta: float) -> void:
	if tela == null or get_viewport().gui_get_focus_owner() != null:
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
		var porta := float(tipos.get(str(b.tipo), {}).get("porta", float(b.w) * 0.5))
		tela.draw_line(na_tela(Vector2(b.x + porta - 0.8, b.y + b.h)), na_tela(Vector2(b.x + porta + 0.8, b.y + b.h)), Color(0.2, 1.0, 0.4), 3.0)
		if zoom > 0.22 or ferramenta == "predio":
			_texto(na_tela(r.get_center()), str(b.id), Color(1, 0.9, 0.75))
	# objetos desenhados
	for ob in cidade.get("objetos", []):
		var t := _tex_obj(str(ob.nome))
		var p := na_tela(Vector2(ob.x, ob.y))
		if t != null and iso and zoom > 0.25:
			var s: Vector2 = t.get_size() * 0.5 * float(ob.get("escala", 1.0)) * zoom
			tela.draw_texture_rect(t, Rect2(p - Vector2(s.x * 0.5, s.y * 0.88), s), false)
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
		var cor := Color(1, 0.35, 0.3) if str(it.tipo) in ["chefe", "acampamento"] else Color(0.35, 0.9, 1.0)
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
## --teste-editor: trabalha numa CÓPIA dos dados (user://editor_teste), nunca nos de verdade.
func _teste() -> void:
	var destino := "user://editor_teste"
	DirAccess.make_dir_recursive_absolute(destino + "/maps")
	for a in ARQUIVOS + ["tipos_predio.json", "monstros.json", "falas.json"]:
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
	ok = ok and salvar()
	carregar()
	ok = ok and cidade.objetos.size() == n + 1 and acampamentos[-1].has("pos")
	print("EDITOR salvo e relido: objetos=", cidade.objetos.size(), " acampamentos=", acampamentos.size())
	print("EDITOR OK" if ok else "EDITOR FALHOU")
	get_tree().quit()
