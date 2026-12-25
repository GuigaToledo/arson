extends RefCounted
## Desenhos dos conjuntos por classe (item_classe.gd). Cada conjunto é um arquivo ".conj" de uns 4 MB com as folhas de todas as
## peças. Os de nível 1 vêm no jogo; os outros o jogo baixa sozinho na primeira vez que alguém veste (ou guarda na mochila) uma
## peça, confere o SHA-256 anunciado em data/conjuntos_pacotes.json e guarda em user://conjuntos. Assim a atualização do jogo não
## carrega os 63 conjuntos. As imagens são abertas fora do desenho da tela, sem travar. Sem class_name: quem usa faz preload.
##
## Arquivo: "CNJ1", 4 bytes com o tamanho do cabeçalho, cabeçalho JSON {folhas: {peça: {tamanho, pe_quadro, escala, imagens:
## [[início, bytes]], anims: {nome: {n, img, recortes}}}}} e as imagens .webp em seguida.

const BASE := "https://github.com/guigatoledo/arson/releases/download/conjuntos/"
const LOCAL := "res://assets/classe/pacotes/%s.conj"
const PASTA := "user://conjuntos"
const DO_JOGO := "aparencia"      # cabelos, barbas e orelhas: vêm sempre no jogo, fora da lista dos conjuntos
const LISTA := "res://data/conjuntos_pacotes.json"
## Quadros da pose sentada (0 a 15) que saíram da produção com a parte de cima cortada: no lugar deles entra o inteiro mais perto.
## Sai daqui quando a pose for redesenhada (ferramentas/sprites3d/conjunto_classe.py).
const SENTADO_CORTADO := {"arcanista_1": [0, 4, 8], "arcanista_125": [0, 8], "arcanista_150": [12], "arcanista_200": [0, 8], "arcanista_225": [0, 8],
	"arcanista_250": [8], "arcanista_350": [0, 8], "arcanista_425": [0, 4, 5], "arcanista_50": [0, 4, 8], "druida_1": [0, 1, 4, 8], "druida_25": [4, 5],
	"druida_300": [4, 5], "druida_75": [4], "necromancer_1": [0, 1, 4], "necromancer_100": [0, 1, 4, 8], "necromancer_150": [3, 4, 5],
	"necromancer_175": [3, 5, 8], "necromancer_200": [4, 5], "necromancer_25": [0, 1, 4, 8], "necromancer_275": [0, 3, 5, 8], "necromancer_325": [5, 12],
	"necromancer_400": [12], "necromancer_50": [0, 1, 4, 5, 8], "necromancer_75": [0, 1, 4, 8]}
const GUARDA := 60      # folhas abertas ao mesmo tempo (as vestidas nunca somem: quem usa segura a imagem)

## Muda a cada folha que termina de abrir (os retratos usam para se refazer).
static var versao := 0
static var _lista = null
static var _cab := {}      # conjunto -> {arq, ini, folhas}
static var _folhas := {}   # "conjunto/peça" -> EquipmentItem
static var _fazendo := {}
static var _ruins := {}
static var _no: Node


## O nó que baixa e avisa: sinal chegou(conjunto, peça) a cada folha pronta (peça vazia = o pacote acabou de baixar).
static func no() -> Node:
	if _no == null or not is_instance_valid(_no):
		_no = load("res://scripts/equipment/conj_carteiro.gd").new()
		_no.arte = load("res://scripts/equipment/conj_arte.gd")
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_no)
	return _no


## {conjunto: {tam, sha256}} dos conjuntos que já existem.
static func lista() -> Dictionary:
	if _lista == null:
		var d = JSON.parse_string(FileAccess.get_file_as_string(LISTA)) if FileAccess.file_exists(LISTA) else null
		_lista = d if d is Dictionary else {}
		# arquivo de versão antiga do mesmo conjunto não serve mais
		var pasta := DirAccess.open(PASTA)
		if pasta != null:
			var bons: Array = (_lista as Dictionary).keys().map(func(c): return nome_no_site(str(c)))
			for f in pasta.get_files():
				if not bons.has(f):
					pasta.remove(f)
	return _lista


## O nome leva o começo do SHA-256: desenho novo é arquivo novo.
static func nome_no_site(conj: String) -> String:
	return "%s_%s.conj" % [conj, str(lista()[conj].sha256).left(8)]


static func existe(conj: String) -> bool:
	return lista().has(conj)


## Cabeçalho do pacote, se ele já está no computador ({} = ainda não: manda baixar).
static func _abrir(conj: String) -> Dictionary:
	if _cab.has(conj):
		return _cab[conj]
	if conj != DO_JOGO and not existe(conj):
		return {}
	var arq := LOCAL % conj
	if not FileAccess.file_exists(arq) or ("--so-baixados" in OS.get_cmdline_user_args() and not conj.ends_with("_1") and conj != DO_JOGO):      # o teste finge que o pacote não veio junto
		arq = PASTA + "/" + nome_no_site(conj)
		if not FileAccess.file_exists(arq):
			no().pedir(conj)
			return {}
	var f := FileAccess.open(arq, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "CNJ1":
		return {}
	var n := f.get_32()
	var d = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	if not d is Dictionary:
		return {}
	_cab[conj] = {"arq": arq, "ini": 8 + n, "folhas": d.folhas}
	return _cab[conj]


## Deixa o pacote no computador antes de alguém precisar dele.
static func adiantar(conj: String) -> void:
	_abrir(conj)


## A folha desta peça está pronta para desenhar? Se não, começa a preparar (e "chegou" avisa).
static func tem(conj: String, peca: String) -> bool:
	var chave := conj + "/" + peca
	if _folhas.has(chave):
		var it = _folhas[chave]      # a mais usada vai para o fim da fila de descarte
		_folhas.erase(chave)
		_folhas[chave] = it
		return true
	if _fazendo.has(chave) or _ruins.has(chave):
		return false
	var c := _abrir(conj)
	if c.is_empty() or not (c.folhas as Dictionary).has(peca):
		return false
	_fazendo[chave] = true
	var carteiro := no()
	var pedacos: Array = c.folhas[peca].imagens
	var arq: String = c.arq
	var ini: int = c.ini
	var id := [0]
	carteiro.lendo[chave] = id
	var quem: int = carteiro.get_instance_id()      # pelo número: no fechamento do jogo o nó pode já ter saído
	id[0] = WorkerThreadPool.add_task(func():
		var imgs := []
		var f := FileAccess.open(arq, FileAccess.READ)
		for p in pedacos:
			f.seek(ini + int(p[0]))
			var im := Image.new()
			if im.load_webp_from_buffer(f.get_buffer(int(p[1]))) != OK:
				imgs = []
				break
			imgs.append(im)
		(func():
			var c2 = instance_from_id(quem)
			if c2 != null:
				c2.pronta(chave, imgs, id[0])).call_deferred())
	return false


## Fim da leitura das imagens (já na linha principal): monta a folha. false = pacote estragado.
static func guardar(chave: String, imgs: Array) -> bool:
	_fazendo.erase(chave)
	if imgs.is_empty():
		_ruins[chave] = true
		return false
	_folhas[chave] = _montar(chave, imgs)
	while _folhas.size() > GUARDA:
		_folhas.erase(_folhas.keys()[0])
	versao += 1
	return true


static func folha(chave: String) -> EquipmentItem:
	return _folhas.get(chave)


static func sentado_inteiro(conj: String, quadro: int) -> int:
	var ruins: Array = SENTADO_CORTADO.get(conj, [])
	for passo: int in [0, 1, -1, 2, -2, 3]:
		if not ruins.has(posmod(quadro + passo, 16)):
			return posmod(quadro + passo, 16)
	return quadro


static func _montar(chave: String, imgs: Array) -> EquipmentItem:
	var d: Dictionary = _cab[chave.get_slice("/", 0)].folhas[chave.get_slice("/", 1)]
	var tex := imgs.map(func(im): return ImageTexture.create_from_image(im))
	var lado := float(d.tamanho)
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var anims := PackedStringArray()
	for anim: String in d.anims:
		var info: Dictionary = d.anims[anim]
		var n := int(info.n)
		var rec: Array = info.recortes
		for di in Actor.SPRITE_DIRS.size():
			var nm := "%s_%s" % [anim, Actor.SPRITE_DIRS[di]]
			sf.add_animation(nm)
			sf.set_animation_loop(nm, anim != "death")
			for q in n:
				var j: Array = rec[di * n + q]
				if anim == "sit" and n == 2 and chave.ends_with("/completo"):
					j = rec[sentado_inteiro(chave.get_slice("/", 0), di * 2 + q)]
				var at := AtlasTexture.new()
				at.atlas = tex[int(j[6]) if j.size() > 6 else int(info.img)]
				at.region = Rect2(j[0], j[1], j[2], j[3])
				at.margin = Rect2(j[4], j[5], lado - j[2], lado - j[3])
				sf.add_frame(nm, at)
		anims.append(anim)
	for a: String in Actor.SPRITE_ALIAS:
		if anims.has(a):
			continue
		for op: String in Actor.SPRITE_ALIAS[a]:
			if anims.has(op):
				for dd: String in Actor.SPRITE_DIRS:
					sf.add_animation("%s_%s" % [a, dd])
					for k in sf.get_frame_count("%s_%s" % [op, dd]):
						sf.add_frame("%s_%s" % [a, dd], sf.get_frame_texture("%s_%s" % [op, dd], k))
				anims.append(a)
				break
	# altura que este quadro teria na medida das folhas comuns (256 px): os retratos usam
	sf.set_meta("altura", 256.0 * float(d.reducao))
	var it := EquipmentItem.new()
	it.id = StringName("conj:" + chave)
	it.sprite_frames = sf
	it.directions = PackedStringArray(Actor.SPRITE_DIRS)
	it.animations = anims
	it.sprite_scale = 0.47 / float(d.reducao)
	it.anchor = Vector2(lado * 0.5 - float(d.pe_quadro[0]), lado * 0.5 - float(d.pe_quadro[1]))
	return it
