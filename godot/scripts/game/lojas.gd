extends RefCounted
## Quem vende e quem compra cada coisa na cidade. Sem class_name: quem usa faz preload.
## Brann (e Nadira) vendem poções e itens de chefe e compram de tudo; Borin cuida do que é de
## metal, mais armas e a mão do escudo; Joana (e Mara) cuidam das roupas de tecido.

const DONOS := {"Otília": "oficios", "Gonçalo": "ferreiro", "Isaura": "tecelagem", "Zeca": "lenhador", "Dora": "papelaria", "Nilo": "peixaria", "Âmbar": "joalheiro", "Iara": "peixaria", "Selene": "botica", "Rubi": "joalheiro", "Brann": "mercador", "Nadira": "mercador", "Borin": "ferreiro", "Joana": "tecelagem", "Mara": "tecelagem", "Dona Berta": "padaria", "Corvin": "biblioteca", "Zaira": "papelaria", "Tobias": "lenhador", "Aveline": "druida"}
## Formas desenhadas que são de tecido.
const TECIDO := ["hood", "wizardhat", "turban", "robe", "kilt", "wolfskirt", "pants", "cape", "wolfcape", "sandals", "apron"]
const SAUDACAO := {
	"oficios": "Seja bem-vindo à Casa dos Ofícios, %s! Eu arranjo quem trabalhe para você. A diária sai do baú da sua casa, e o que a pessoa fizer volta para lá.",
	"mercador": "Olá, %s! Compro de tudo. Vendo poções e as peças da sua classe.",
	"ferreiro": "Bem-vindo à forja, %s. Vendo e compro armas, escudos, joias e armaduras de metal.",
	"botica": "Seja bem-vindo à botica, %s. Poções de vida e de mana, feitas hoje.",
	"joalheiro": "Olá, %s! Anéis, amuletos e gemas. A bancada de joalheiro é livre: pode usar à vontade.",
	"padaria": "Bom dia, %s! Pão quentinho, biscoito, queijo, torta e ensopado. Quem está de barriga cheia recupera vida e mana em dobro.",
	"biblioteca": "Seja bem-vindo à biblioteca, %s. Livros de magia, grimórios e tomos: compro e vendo.",
	"tecelagem": "Olá, %s! Chapéus, turbantes, mantos, saias, calças e capas: vendo e compro tecidos.",
	"papelaria": "Bom dia, %s! Sou a Zaira. Compro e vendo papel, e ensino a fazer papel e livros na minha casa. Cuido da plantação de papiro.",
	"peixaria": "Olha o peixe fresco, %s! Vendo vara, compro o que você pescar e empresto o forno para assar.",
	"lenhador": "Olá, %s! Sou o Tobias. Vendo machados e compro e vendo madeira. Minha casa é a serraria, onde se faz o corpo da varinha.",
	"druida": "Que a natureza te guarde, %s. Compro todas as varinhas e vendo as de até o nível 50, sem encantamentos. Ensino a juntar a varinha com a pedra e a encantá-la.",
}
## Materiais que cada loja compra (prefixo do id) e o que vende por conta própria.
const MATERIAIS := {"peixaria": ["peixe_", "assado_"], "lenhador": ["tora_"], "papelaria": ["papiro_", "fibra_", "folha_"]}
## O que a loja vende acima do preço de compra (multiplicador sobre o preço do material).
const MARGEM := 3
## A druida vende varinhas só até este nível, sem encantamentos.
const NIVEL_DRUIDA := 50


static func aceita_material(loja: String, id: String) -> bool:
	for p: String in MATERIAIS.get(loja, []):
		if id.begins_with(p):
			return true
	return false


## Varinha ou cajado (tudo o que vai na mão principal).
static func eh_varinha(it: EquipmentItem) -> bool:
	return it.slot == EquipSlot.Slot.MAIN_HAND
## Menor preço de um item de chefe no Brann.
const PRECO_CHEFE := 100000


static func loja_de(nome: String) -> String:
	return str(DONOS.get(nome.get_slice(",", 0), ""))


## "livro", "tecido" ou "metal" (metal junta tudo o que não é pano nem livro: armas, joias e couro).
static func material(it: EquipmentItem) -> String:
	if it.item_type == "livro" or ["book", "mimic"].has(String(it.placeholder_style)):
		return "livro"
	if String(it.id).contains("cavaleiro"):
		return "metal"
	if it.item_type == "roupa" or TECIDO.has(String(it.placeholder_style)):
		return "tecido"
	return "metal"


static func eh_joia(it: EquipmentItem) -> bool:
	return it.slot in [EquipSlot.Slot.ACCESSORIES, EquipSlot.Slot.RING_1, EquipSlot.Slot.RING_2]


static func de_chefe(it: EquipmentItem) -> bool:
	return String(it.id).begins_with("chefe_")


static func vende(loja: String, it: EquipmentItem) -> bool:
	if String(it.id).begins_with("classe."):
		var p: Array = ItemDB.Classe.partes(String(it.id))
		if p.is_empty() or p[2] == "mochila":
			return false      # a bolsa vem só das missões de chefe
		match loja:      # o Brann tem o conjunto inteiro; os outros, o que é do ofício deles
			"mercador": return true
			"ferreiro": return p[1] == "necromancer" and it.item_type == "armadura" and p[2] != "capa"
			"tecelagem": return p[2] == "capa" or (p[1] != "necromancer" and ItemDB.Classe.ARMADURA.has(p[2]))
			"biblioteca": return p[2] == "secundaria"
			"druida": return p[2] == "arma" and it.level_req <= NIVEL_DRUIDA
		return false
	match loja:
		"mercador": return de_chefe(it)
		"joalheiro": return not de_chefe(it) and eh_joia(it)
		"ferreiro": return not de_chefe(it) and material(it) == "metal" and not eh_varinha(it)
		"tecelagem": return not de_chefe(it) and material(it) == "tecido"
		"biblioteca": return not de_chefe(it) and material(it) == "livro"
		"druida": return eh_varinha(it) and not de_chefe(it) and it.level_req <= NIVEL_DRUIDA
	return false


static func compra(loja: String, it: EquipmentItem) -> bool:
	if it.slot == EquipSlot.Slot.BACKPACK:
		return false
	match loja:
		"mercador": return true
		"joalheiro": return eh_joia(it)
		"ferreiro": return material(it) == "metal" and not eh_varinha(it)
		"tecelagem": return material(it) == "tecido"
		"biblioteca": return material(it) == "livro"
		"druida": return eh_varinha(it)
	return false


static func preco_chefe(it: EquipmentItem) -> int:
	return PRECO_CHEFE + int(round(it.level_req * 1.5)) * 1000
