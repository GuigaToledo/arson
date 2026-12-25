## Parte 1 de 4 de editor.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Control

## EDITOR DE MAPA do Arson (programa do computador; não vai para o site nem para o app).
## Abre pelo atalho "Arson - Editor de Mapa" (ferramentas/editor/instalar.ps1) ou:
##   Godot --path godot res://editor/editor.tscn
## Mexe em: terreno (mundo.txt, 600x600), prédios (predios.json), cidade (cidade.json: objetos, lampiões,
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
const FERRAMENTAS := [["terreno", "Terreno"], ["objeto", "Objetos"], ["predio", "Prédios"], ["portao", "Portões e portas"], ["ponto", "Pontos"], ["movel", "Móveis das casas"], ["recurso", "Minérios, madeiras, colmeias e pesca"], ["pessoa", "Pessoas"], ["spawn", "Monstros (onde nascem)"], ["chefe", "Chefes e acampamentos"], ["area", "Áreas e níveis"]]
const PONTOS := [["lampioes", "Lampião"], ["bonecos", "Boneco de treino"], ["praca", "Praça (roda da noite)"], ["pescador", "Pescador"],
	["plantacao", "Plantação de papiro"], ["criadouro", "Criadouro de aranhas"],
	["plantacoes", "Mais uma plantação (até 4)"], ["criadouros", "Mais um criadouro (até 4)"], ["cemiterio", "Cemitério (altares e covas)"], ["portal", "Portal da cidade"], ["runa", "Pedra rúnica"]]
## Larguras dos vãos que podem ser abertos numa muralha: [tiles, nome].
const VAOS := [["4", "Portão grande (4 tiles)"], ["3", "Portão médio (3 tiles)"], ["2", "Porta (2 tiles)"]]
## Arquivos que o editor grava.
const ARQUIVOS := ["maps/mundo.txt", "predios.json", "cidade.json", "regioes.json", "acampamentos.json", "monstros.json", "saque.json", "quests.json", "falas.json", "ajustes.json", "spawns.json", "continente.json", "niveis_zonas.json",
	"rochas.json", "arvores.json", "colmeias.json", "pesqueiros.json", "mochilas.json"]
const EditorDados := preload("res://editor/editor_dados.gd")
const Cenario := preload("res://scripts/world/cenario.gd")
const TEXTOS := ["ilhas.json", "niveis_zonas.json", "lojas_interior.json", "mochilas.json", "balanceamento.json", "interiores.json", "madeiras.json", "metais.json", "rochas.json", "arvores.json", "categorias.json", "colmeias.json", "pesqueiros.json", "peixes.json", "bolsas.json", "conversas.json", "peles_predio.json", "tipos_predio.json", "aparencia.json", "rendimento.json", "ajustes.json", "spawns.json", "regioes.json", "acampamentos.json", "cidade.json", "predios.json", "falas.json", "monstros.json", "quests.json", "saque.json"]
## URL do GitHub para verificação de versão (raw do repositório).
const GITHUB_RAW := "https://raw.githubusercontent.com/guigatoledo/arson/main/godot/data"
const GITHUB_API := "https://api.github.com/repos/guigatoledo/arson/commits?path=godot/data&per_page=1"

## Dentro das muralhas (ligar_mundo.py) o chão é calçamento; fora, grama.
## Onde o jogo põe as estações se o cidade.json não disser (oficina.gd).
const ESTACOES_PADRAO := {"plantacao": [304.5, 383.5], "criadouro": [258.5, 322.5]}
const Runas := preload("res://scripts/game/runas.gd")
const CIDADE_MURADA := Rect2i(222, 296, 97, 77)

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
var spawn_nivel := 0
var runa_nova := "fogo"
var continente := {}
var niveis := {}
var area_nova := 1
var pincel_area := 7
## Onde fica cada aviso da última verificação (texto do aviso -> posição no mapa).
var _locais := {}
var _marcar_ao_mover := false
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


var _envio: Thread
var _espera: AcceptDialog
var _http: HTTPRequest
var _github_queue: Array = []
var _github_current: Dictionary = {}
var _modo_github := ""


## O conteúdo atual de cada arquivo, em forma comparável.
func _fotos_dados() -> Dictionary:
	return {"maps/mundo.txt": "\n".join(linhas), "predios.json": JSON.stringify(predios), "cidade.json": JSON.stringify(cidade),
		"regioes.json": JSON.stringify(regioes), "acampamentos.json": JSON.stringify(acampamentos), "monstros.json": JSON.stringify(monstros),
		"saque.json": JSON.stringify(saque), "quests.json": JSON.stringify(quests), "falas.json": JSON.stringify(falas),
		"ajustes.json": JSON.stringify(ajustes), "spawns.json": JSON.stringify(spawns),
		"continente.json": JSON.stringify(continente), "niveis_zonas.json": JSON.stringify(niveis)}


## Atualiza o catálogo de itens do editor com o que foi mudado (nomes e atributos).
func recarregar_itens() -> void:
	Ajustes.usar(ajustes)
	ItemDB.items.clear()
	ItemDB._ready()


func _cor(c: String) -> Color:
	for t in TERRENOS:
		if t[0] == c:
			return t[2]
	return Color(0.24, 0.45, 0.2) if c == "@" else Color(0.5, 0.0, 0.5)


func _refazer_textura() -> void:
	_img = Image.create(_w, linhas.size(), false, Image.FORMAT_RGBA8)
	for y in linhas.size():
		for x in linhas[y].length():
			_img.set_pixel(x, y, _cor(linhas[y][x]))
	_tex = ImageTexture.create_from_image(_img)


func pendentes() -> Array:
	var j = JSON.parse_string(FileAccess.get_file_as_string(PENDENTES)) if FileAccess.file_exists(PENDENTES) else []
	return j if j is Array else []


func _gravar_pendentes(p: Array) -> void:
	var f := FileAccess.open(PENDENTES, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(p))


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


## Arquivos que mudaram no disco desde que o editor os carregou.
func mudaram_fora() -> PackedStringArray:
	var r := PackedStringArray()
	for a in _carimbo:
		if FileAccess.get_md5(base + "/" + a) != _carimbo[a]:
			r.append(a)
	return r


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


func _texto_de(nome: String) -> String:
	match nome:
		"maps/mundo.txt": return "\n".join(linhas) + "\n"
		"predios.json": return _bonito(predios) + "\n"
		"cidade.json": return _bonito(cidade) + "\n"
		"acampamentos.json": return _bonito(acampamentos) + "\n"
		"spawns.json": return _bonito(spawns) + "\n"
		"regioes.json": return JSON.stringify(_inteiros(regioes), " ", false) + "\n"
		"monstros.json": return JSON.stringify(_inteiros(monstros), " ", false) + "\n"
		"saque.json": return JSON.stringify(_inteiros(saque), " ", false) + "\n"
		"quests.json": return JSON.stringify(_inteiros(quests), " ", false) + "\n"
		"falas.json": return JSON.stringify(falas, " ", false) + "\n"
		"continente.json": return JSON.stringify(_inteiros(continente), "", false) + "\n"
		"niveis_zonas.json": return JSON.stringify(_inteiros(niveis), " ", false) + "\n"
		_: return JSON.stringify(_inteiros(ajustes), " ", false) + "\n"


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


# ------------------------------------------------------------ desfazer
## Cópia de tudo o que o editor mexe, para desfazer e refazer.
func _foto() -> Dictionary:
	return {"l": linhas.duplicate(), "p": predios.duplicate(true), "c": cidade.duplicate(true), "r": regioes.duplicate(true), "a": acampamentos.duplicate(true),
		"m": monstros.duplicate(true), "s": saque.duplicate(true), "q": quests.duplicate(true), "f": falas.duplicate(true), "j": ajustes.duplicate(true), "sp": spawns.duplicate(true),
		"g": (continente.get("grade", []) as Array).duplicate(), "n": niveis.duplicate(true)}


func marcar() -> void:
	_desfazer.append(_foto())
	if _desfazer.size() > 80:
		_desfazer.pop_front()
	sujo = true


func _diz(t: String) -> void:
	if aviso:
		aviso.text = t


# ------------------------------------------------------------ terreno
func letra(x: int, y: int) -> String:
	if y < 0 or y >= linhas.size() or x < 0 or x >= linhas[y].length():
		return "~"
	return linhas[y][x]


func pintar(x: int, y: int, c: String) -> void:
	if y < 0 or y >= linhas.size() or x < 0 or x >= linhas[y].length() or linhas[y][x] == c:
		return
	var l: String = linhas[y]
	linhas[y] = l.substr(0, x) + c + l.substr(x + 1)
	_img.set_pixel(x, y, _cor(c))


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


func na_grade(p: Vector2) -> Vector2:
	var m := (p - tela.size * 0.5) / zoom + cam
	return Iso.to_grid(m) if iso else m / 40.0


func _a(g: Vector2) -> Array:
	return [snappedf(g.x, 0.1), snappedf(g.y, 0.1)]


func _nome_monstro(t: String) -> String:
	return str(monstros.get(t, {}).get("name", t))


func _v(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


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


func _piso(b: Dictionary, c: String) -> void:
	# prédios da vila abandonada não usam piso próprio
	if str(b.id).begins_with("vila_"):
		return
	for y in range(int(b.y), int(b.y) + int(b.h)):
		for x in range(int(b.x), int(b.x) + int(b.w)):
			pintar(x, y, c)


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
