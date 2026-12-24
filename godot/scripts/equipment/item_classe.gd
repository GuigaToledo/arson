extends RefCounted
## Conjuntos por classe: um a cada 25 níveis, do 1 ao 500, com 12 peças que só a classe veste (metal para o Necromancer, tecido
## para o Arcanista, couro para o Druida). Os nomes e as cores vêm de data/conjuntos_classe.json, os desenhos de conj_arte.gd e os
## atributos de item_curva.gd com o ajuste da classe. O item é montado pelo id "classe.<nível>.<classe>.<peça>".
## Sem class_name: quem usa faz preload.

const Curva := preload("res://scripts/equipment/item_curva.gd")
const Arte := preload("res://scripts/equipment/conj_arte.gd")
const PASSO := 25
const PECAS := ["cabeca", "peito", "ombros", "maos", "pernas", "pes", "capa", "arma", "secundaria", "anel", "amuleto", "mochila"]
const ARMADURA := ["cabeca", "peito", "ombros", "maos", "pernas", "pes", "capa"]
const S := EquipSlot.Slot
const SLOTS := {"cabeca": S.HEAD, "peito": S.CHEST, "ombros": S.SHOULDERS, "maos": S.HANDS, "pernas": S.LEGS, "pes": S.FEET, "capa": S.CAPE,
	"arma": S.MAIN_HAND, "secundaria": S.OFF_HAND, "anel": S.RING_1, "amuleto": S.ACCESSORIES, "mochila": S.BACKPACK}
## Desenho antigo usado só enquanto o pacote do conjunto não chega.
const ESTILOS := {
	"necromancer": ["helm", "plate", "pauldron", "gauntlets", "greaves", "sabatons", "cape", "staff", "mimic", "ring", "amulet", "mochila"],
	"arcanista": ["hood", "robe", "pauldron", "gloves", "pants", "sandals", "cape", "staff", "book", "ring", "amulet", "mochila"],
	"druida": ["hood", "vest", "pauldron", "gloves", "pants", "boots", "cape", "staff", "mimic", "ring", "amulet", "mochila"]}
## Peças vestidas do mesmo conjunto para cada bônus.
const DEGRAUS := [4, 8, 12]

static var _dados = null
static var _icones := {}


static func dados() -> Dictionary:
	if _dados == null:
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/conjuntos_classe.json"))
	return _dados


static func id_de(nivel: int, voc: String, peca: String) -> String:
	return "classe.%d.%s.%s" % [nivel, voc, peca]


## [nível, classe, peça] de um id, ou vazio.
static func partes(id: String) -> Array:
	if not id.begins_with("classe."):
		return []
	var p := id.get_slice("~", 0).get_slice("#", 0).split(".")
	if p.size() != 4 or not ESTILOS.has(p[2]) or not SLOTS.has(p[3]):
		return []
	var n := int(p[1])
	if n != 1 and (n < PASSO or n > 500 or n % PASSO != 0):
		return []
	return [n, p[2], p[3]]


static func conjunto(id: String) -> String:
	var p := partes(id)
	return "" if p.is_empty() else "%s_%d" % [p[1], p[0]]


static func ficha(nivel: int, voc: String) -> Dictionary:
	return dados().conjuntos[voc][nivel / PASSO]


## Níveis que já têm desenho, do menor para o maior.
static func niveis(voc: String) -> Array:
	var out := []
	if ESTILOS.has(voc):
		for c in dados().conjuntos[voc]:
			if Arte.existe("%s_%d" % [voc, int(c.nivel)]):
				out.append(int(c.nivel))
	return out


## O conjunto mais alto que cabe neste nível (0 = nenhum).
static func nivel_para(nivel: int, voc: String) -> int:
	var melhor := 0
	for n: int in niveis(voc):
		if n <= nivel:
			melhor = n
	return melhor


static func atributos(nivel: int, voc: String, peca: String) -> Dictionary:
	if peca == "mochila":
		return {"espacos": 10 + nivel / 5}
	var els: Array = dados().elementos[voc] if peca == "arma" or peca == "secundaria" else []
	var st: Dictionary = Curva.atributos(SLOTS[peca], nivel, els)
	var aj: Dictionary = dados().ajuste[voc]
	for k in st:
		st[k] = maxi(1, int(round(float(st[k]) * float(aj.get(k, 1.0)))))
	return st


static func montar(id: String) -> EquipmentItem:
	var p := partes(id)
	if p.is_empty():
		return null
	var nivel: int = p[0]
	var voc: String = p[1]
	var peca: String = p[2]
	var f := ficha(nivel, voc)
	var it := EquipmentItem.new()
	it.id = StringName(id)
	it.display_name = str(f.pecas[peca])
	it.slot = SLOTS[peca]
	it.level_req = nivel
	it.stats = atributos(nivel, voc, peca)
	it.placeholder_style = StringName(ESTILOS[voc][PECAS.find(peca)])
	it.placeholder_color = Color(str(f.cor))
	it.placeholder_accent = Color(str(f.detalhe))
	match peca:
		"arma": it.item_type = "arma"
		"secundaria": it.item_type = "livro" if voc == "arcanista" else "escudo"
		"anel", "amuleto", "mochila": it.item_type = peca
		_: it.item_type = "roupa" if voc == "arcanista" else "armadura"
	var brilho := Color(str(f.brilho))
	if peca == "arma" and brilho.get_luminance() > 0.02:
		it.placeholder_accent = brilho
		it.glow = 0.25 + 0.5 * float(nivel) / 500.0
	it.detalhes = "Conjunto %s (nível %d), só para %s.\n%s" % [f.nome, nivel, NOMES[voc], f.desc]
	for n in DEGRAUS:
		it.detalhes += "\n%d peças: +%d vida e +%d%% magias" % [n, bonus_vida(nivel, n), bonus_magia(nivel, n)]
	it.set_meta("icone", id.get_slice("~", 0).get_slice("#", 0))
	it.set_meta("cor_serie", Color(str(f.detalhe)).lightened(0.35))
	return it


const NOMES := {"necromancer": "Necromancer", "arcanista": "Arcanista", "druida": "Druida"}


## Ícone de uma peça, recortado da folha 4 x 3 do conjunto (null se o id não é de conjunto por classe).
static func icone(id: String) -> Texture2D:
	var p := partes(id)
	if p.is_empty():
		return null
	var chave := "%s_%d.%s" % [p[1], p[0], p[2]]
	if not _icones.has(chave):
		var arq := "res://assets/classe/icones/%s_%d.webp" % [p[1], p[0]]
		var at: AtlasTexture = null
		if ResourceLoader.exists(arq):
			at = AtlasTexture.new()
			at.atlas = load(arq)
			var i := PECAS.find(p[2])
			at.region = Rect2(160 * (i % 4), 160 * (i / 4), 160, 160)
		_icones[chave] = at
	return _icones[chave]


## Folha 3D da peça vestida ("" = não tem ou ainda não chegou). A mão esquerda muda com o que ela segura.
static func folha(it: EquipmentItem, com_escudo: bool) -> String:
	var p := partes(String(it.id))
	if p.is_empty() or p[2] == "anel" or p[2] == "amuleto":
		return ""
	var peca: String = p[2]
	if peca == "maos" and com_escudo != (p[1] != "arcanista"):
		peca = "maos_b"
	var conj := "%s_%d" % [p[1], p[0]]
	return "conj:%s/%s" % [conj, peca] if Arte.tem(conj, peca) else ""


## Conjunto de quem veste as 7 peças de armadura iguais ("" = não veste).
static func inteiro(eq: EquipmentComponent) -> String:
	if eq == null:
		return ""
	var conj := ""
	for peca: String in ARMADURA:
		var it := eq.get_item(SLOTS[peca])
		var c := conjunto(String(it.id)) if it != null else ""
		if c == "" or (conj != "" and c != conj):
			return ""
		conj = c
	return conj


static func bonus_vida(nivel: int, pecas: int) -> int:
	return int(round((10.0 + float(nivel)) * float(pecas) / 4.0))


static func bonus_magia(nivel: int, pecas: int) -> int:
	return int(round((2.0 + 0.08 * float(nivel)) * float(pecas) / 4.0))


## Conjuntos vestidos com bônus: [[nível, classe, peças vestidas, degrau], ...]
static func completos(eq: EquipmentComponent) -> Array:
	var n := {}
	if eq != null:
		for it: EquipmentItem in eq.all().values():
			var c := conjunto(String(it.id))
			if c != "":
				n[c] = int(n.get(c, 0)) + 1
	var res := []
	for c: String in n:
		var degrau := 0
		for d: int in DEGRAUS:
			if int(n[c]) >= d:
				degrau = d
		# são 12 peças: o segundo dedo não conta duas vezes o mesmo conjunto
		if degrau > 0:
			res.append([int(c.get_slice("_", 1)), c.get_slice("_", 0), mini(12, int(n[c])), degrau])
	return res


static func bonus(eq: EquipmentComponent) -> Dictionary:
	var out := {}
	for c in completos(eq):
		out["vida"] = int(out.get("vida", 0)) + bonus_vida(c[0], c[3])
		out["magia"] = int(out.get("magia", 0)) + bonus_magia(c[0], c[3])
	return out


## Uma peça da classe que o jogador ainda não tem ("" = nenhuma).
static func sortear(bolsa: Array, nivel: int, voc: String) -> String:
	var n := nivel_para(nivel, voc)
	if n == 0:
		return ""
	var livres := []
	for peca: String in PECAS:
		var id := id_de(n, voc, peca)
		if not bolsa.any(func(b): return String(b).get_slice("~", 0).get_slice("#", 0) == id):
			livres.append(id)
	return "" if livres.is_empty() else str(livres[randi() % livres.size()])


static func kit(nivel: int, voc: String) -> Array:
	return PECAS.map(func(p): return id_de(nivel, voc, p))
