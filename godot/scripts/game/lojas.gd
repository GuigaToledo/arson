extends RefCounted
## Quem vende e quem compra cada coisa na cidade. Sem class_name: quem usa faz preload.
## Brann (e Nadira) vendem poções e itens de chefe e compram de tudo; Borin cuida do que é de
## metal, mais armas e a mão do escudo; Joana (e Mara) cuidam das roupas de tecido.

const DONOS := {"Brann": "mercador", "Nadira": "mercador", "Borin": "ferreiro", "Joana": "tecelagem", "Mara": "tecelagem", "Dona Berta": "padaria", "Corvin": "biblioteca"}
## Formas desenhadas que são de tecido.
const TECIDO := ["hood", "wizardhat", "turban", "robe", "kilt", "wolfskirt", "pants", "cape", "wolfcape", "sandals", "apron"]
const SAUDACAO := {
	"mercador": "Olá, %s! Compro de tudo. Vendo poções e, para quem tem ouro de sobra, relíquias dos chefes.",
	"ferreiro": "Bem-vindo à forja, %s. Vendo e compro armas, escudos, joias e armaduras de metal.",
	"padaria": "Bom dia, %s! Pão quentinho, biscoito, queijo, torta e ensopado. Quem está de barriga cheia recupera vida e mana em dobro.",
	"biblioteca": "Seja bem-vindo à biblioteca, %s. Livros de magia, grimórios e tomos: compro e vendo.",
	"tecelagem": "Olá, %s! Chapéus, turbantes, mantos, saias, calças e capas: vendo e compro tecidos.",
}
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


static func de_chefe(it: EquipmentItem) -> bool:
	return String(it.id).begins_with("chefe_")


static func vende(loja: String, it: EquipmentItem) -> bool:
	match loja:
		"mercador": return de_chefe(it)
		"ferreiro": return not de_chefe(it) and material(it) == "metal"
		"tecelagem": return not de_chefe(it) and material(it) == "tecido"
		"biblioteca": return not de_chefe(it) and material(it) == "livro"
	return false


static func compra(loja: String, it: EquipmentItem) -> bool:
	match loja:
		"mercador": return true
		"ferreiro": return material(it) == "metal"
		"tecelagem": return material(it) == "tecido"
		"biblioteca": return material(it) == "livro"
	return false


static func preco_chefe(it: EquipmentItem) -> int:
	return PRECO_CHEFE + int(round(it.level_req * 1.5)) * 1000
