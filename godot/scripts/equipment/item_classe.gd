extends RefCounted
## Conjuntos por classe: níveis 1 e 10 e depois um a cada 25, até o 500, com 12 peças que só a classe veste (metal para o Necromancer, tecido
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
## Tipo de cada peça (tecido, metal, cajado, livro...): lojas, brilho e variações usam.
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


static var _bolsas = null


## {niveis: [20, 40...], nomes: {classe: [...]}}: as bolsas das missões de chefe que não são a do conjunto (data/bolsas.json).
static func bolsas() -> Dictionary:
	if _bolsas == null:
		_bolsas = JSON.parse_string(FileAccess.get_file_as_string("res://data/bolsas.json"))
	return _bolsas


## Nível da bolsa que a missão `ordem` (1 a 50, uma a cada 10 níveis) dá: a própria ou, onde há conjunto, a dele.
static func nivel_da_bolsa(ordem: int, voc: String) -> int:
	var n := maxi(1, ordem * 10)
	if bolsas().niveis.has(float(n)) and Arte.existe("%s_b%d" % [voc, n]):
		return n
	return maxi(1, nivel_para(n, voc))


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
	if p[3] == "mochila" and bolsas().niveis.has(float(n)):
		return [n, p[2], p[3]]      # bolsa própria de uma missão de chefe
	if n != 1 and n != 10 and (n < PASSO or n > 500 or n % PASSO != 0):
		return []
	return [n, p[2], p[3]]


static func conjunto(id: String) -> String:
	var p := partes(id)
	if p.is_empty():
		return ""
	return "%s_%s%d" % [p[1], "b" if p[2] == "mochila" and bolsas().niveis.has(float(p[0])) else "", p[0]]


static func ficha(nivel: int, voc: String) -> Dictionary:
	for c: Dictionary in dados().conjuntos[voc]:
		if int(c.nivel) == nivel:
			return c
	return dados().conjuntos[voc][0]


## O conjunto da faixa: o do próprio nível ou o mais alto abaixo dele (as bolsas usam as cores dele).
static func ficha_da_faixa(nivel: int, voc: String) -> Dictionary:
	var melhor: Dictionary = dados().conjuntos[voc][0]
	for c: Dictionary in dados().conjuntos[voc]:
		if int(c.nivel) <= nivel and int(c.nivel) > int(melhor.nivel):
			melhor = c
	return melhor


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
		return {}      # os espaços vêm da missão de chefe (game/mochilas.gd)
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
	var propria: int = bolsas().niveis.find(float(nivel)) if peca == "mochila" else -1
	var f := ficha_da_faixa(nivel, voc) if propria >= 0 else ficha(nivel, voc)
	var it := EquipmentItem.new()
	it.id = StringName(id)
	it.display_name = str(bolsas().nomes[voc][propria]) if propria >= 0 else str(f.pecas[peca])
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
	if peca == "mochila":
		it.detalhes = "Nas cores do conjunto %s.\nVem só das missões de chefe da Elyra: cada uma dá 25 espaços. Conta como peça de qualquer conjunto vestido." % f.nome
		var efeito := efeito_da_bolsa(nivel)
		if efeito != "":
			it.detalhes += "\n" + efeito
	it.set_meta("icone", id.get_slice("~", 0).get_slice("#", 0))
	it.set_meta("cor_serie", Color(str(f.detalhe)).lightened(0.35))
	return it


## O que a bolsa faz nas costas (character/bolsa_fx.gd), do nível 50 em diante.
static func efeito_da_bolsa(nivel: int) -> String:
	for e in [[500, "Única: aura, peças vivas e rastro por onde você passa."], [400, "Aura própria e peças que flutuam em volta."], [300, "Viva: ela respira e tem peças que flutuam."],
			[200, "Brilha e solta partículas."], [100, "As costuras e as runas brilham."], [50, "Os enfeites balançam com o passo."]]:
		if nivel >= int(e[0]):
			return str(e[1])
	return ""


const NOMES := {"necromancer": "Necromancer", "arcanista": "Arcanista", "druida": "Druida"}


## Ícone de uma peça, recortado da folha 4 x 3 do conjunto (null se o id não é de conjunto por classe).
static func icone(id: String) -> Texture2D:
	var p := partes(id)
	if p.is_empty():
		return null
	var chave := "%s_%d.%s" % [p[1], p[0], p[2]]
	if not _icones.has(chave):
		var propria: int = bolsas().niveis.find(float(p[0])) if p[2] == "mochila" else -1
		var arq := "res://assets/classe/icones/%s_%s.webp" % [p[1], "bolsas" if propria >= 0 else str(p[0])]
		var at: AtlasTexture = null
		if ResourceLoader.exists(arq):
			at = AtlasTexture.new()
			at.atlas = load(arq)
			var i: int = propria if propria >= 0 else PECAS.find(p[2])
			at.region = Rect2(160 * (i % 4), 160 * (i / 4), 160, 160)
		_icones[chave] = at
	return _icones[chave]


## Folha 3D da peça vestida ("" = não tem ou ainda não chegou). A mão esquerda muda com o que ela segura.
static func folha(it: EquipmentItem, com_escudo: bool, basica := false, retrato := false) -> String:
	var p := partes(String(it.id))
	if p.is_empty() or p[2] == "anel" or p[2] == "amuleto":
		return ""
	var peca: String = p[2]
	if peca == "maos" and com_escudo != (p[1] != "arcanista"):
		peca = "maos_b"
	var conj := "%s_%d" % [p[1], p[0]]
	if peca == "mochila" and bolsas().niveis.has(float(p[0])):
		conj = "%s_b%d" % [p[1], p[0]]
	var qual := Arte.escolhe(conj, peca, retrato) if not basica else ""
	if qual != "":
		return "conj:" + qual
	# enquanto o pacote não chega: o conjunto de nível 1 da classe, que vem com o jogo
	conj = "%s_1" % p[1]
	qual = Arte.escolhe(conj, peca, retrato)
	return "conj:" + qual if qual != "" else ""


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
			if c != "" and it.slot != S.BACKPACK:
				n[c] = int(n.get(c, 0)) + 1
		# a bolsa vem das missões, em outro ritmo: vale para o conjunto com mais peças
		if eq.get_item(S.BACKPACK) != null and not n.is_empty():
			var maior: String = n.keys()[0]
			for c: String in n:
				if n[c] > n[maior]:
					maior = c
			n[maior] += 1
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
		if peca == "mochila":
			continue      # só nas missões de chefe
		var id := id_de(n, voc, peca)
		if not bolsa.any(func(b): return String(b).get_slice("~", 0).get_slice("#", 0) == id):
			livres.append(id)
	return "" if livres.is_empty() else str(livres[randi() % livres.size()])


static func kit(nivel: int, voc: String) -> Array:
	return PECAS.filter(func(p): return p != "mochila").map(func(p): return id_de(nivel, voc, p))


# ------------------------------------------------------------ peças antigas e oficinas
## Peça das profissões -> peça do conjunto.
const DA_OFICINA := {"capuz": "cabeca", "manto": "peito", "luvas": "maos", "calca": "pernas", "sandalias": "pes", "cajado": "arma", "livro": "secundaria"}
const DO_PANO := {"cabeca": "capuz", "peito": "manto", "maos": "luvas", "pernas": "calca", "pes": "sandalias"}


## O que a oficina faz na faixa `ordem` (1 a 50): a 1 é o conjunto 1; as outras, o maior até ordem x 10.
static func nivel_da_ordem(ordem: int, voc: String) -> int:
	return 1 if ordem <= 1 else maxi(1, nivel_para(ordem * 10, voc))


static func da_oficina(ordem: int, voc: String, peca: String) -> String:
	return id_de(nivel_da_ordem(ordem, voc), voc, str(DA_OFICINA.get(peca, peca)))


## As faixas em que o conjunto muda (as únicas que a oficina mostra).
static func ordens(voc: String) -> Array:
	var out := []
	for n: int in niveis(voc):
		out.append(1 if n == 1 else (2 if n == 10 else ceili(n / 10.0)))
	return out


## [ordem, classe, peça] no formato das oficinas (item_series.gd), ou vazio.
static func partes_oficina(id: String) -> Array:
	var p := partes(id)
	if p.is_empty():
		return []
	var peca: String = {"arma": "cajado", "secundaria": "livro"}.get(p[2], p[2])
	if p[1] != "necromancer":
		peca = DO_PANO.get(peca, peca)
	return [1 if p[0] == 1 else (2 if p[0] == 10 else ceili(p[0] / 10.0)), p[1], peca]


## Item antigo (por nível, solto, de chefe ou dos conjuntos especiais)?
static func antigo(id: String) -> bool:
	return not (id.begins_with("classe.") or id.begins_with("anel.") or id.begins_with("amu."))


static var _antigos = null


## [espaço, nível] de um item que saiu do jogo (data/itens_antigos.json) ou de um "serie.*"; vazio se não existe.
static func ficha_antiga(id: String) -> Array:
	if _antigos == null:
		_antigos = JSON.parse_string(FileAccess.get_file_as_string("res://data/itens_antigos.json"))
	var a = _antigos.get(id.get_slice("~", 0).get_slice("#", 0))
	if a != null:
		return [int(a[0]), int(a[1])]
	if id.begins_with("serie."):
		var it: EquipmentItem = (Engine.get_main_loop() as SceneTree).root.get_node("ItemDB").get_item(id)      # pelo nó: o ItemDB carrega este arquivo
		if it != null:
			return [it.slot, it.level_req]
	return []


## Troca do que o jogador já tinha: sempre a peça do conjunto de nível 1 da classe (ordem do dono, 25/12).
static func aposentar(id: String, voc: String) -> String:
	return renovar(id, voc, 1)


## O item novo no lugar de um antigo: a mesma peça no conjunto da classe, até 24 níveis acima se o personagem já alcança.
## Runas, páginas e raridade continuam. Os outros ids voltam iguais.
static func renovar(id: String, voc: String, nivel: int) -> String:
	if not ESTILOS.has(voc) or not antigo(id):
		return id
	var velha := ficha_antiga(id)
	if velha.is_empty():
		return id
	var slot: int = S.RING_1 if velha[0] == S.RING_2 else velha[0]
	var peca = SLOTS.find_key(slot)
	if peca == null:
		return id
	var novo := id_de(maxi(1, nivel_para(mini(velha[1] + PASSO - 1, maxi(nivel, 1)), voc)), voc, peca)
	if id.contains("#r."):
		novo += "#" + id.get_slice("~", 0).get_slice("#", 1)
	return novo + ("~" + id.get_slice("~", 1) if id.contains("~") else "")


## Espaços que as bolsas de antes davam (quem tinha não perde).
static func espacos_antigos(id: String) -> int:
	var p := partes(id)
	return 10 + p[0] / 5 if not p.is_empty() and p[2] == "mochila" else 0
