class_name Loot
## Saque das criaturas (data/saque.json): materiais que caem dos monstros e
## são vendidos ao Brann. Os espaços vêm da mochila (mochilas.gd); cada um empilha até 999.

const STACK := 999
static var DATA := _load()


static func _load() -> Dictionary:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/saque.json"))
	if not raw is Dictionary:
		push_error("saque.json inválido")
		return {}
	for k in raw:
		raw[k].cor = Color.html(str(raw[k].cor))
	return raw


## Materiais e peças de confecção (profissões): a venda automática NUNCA leva; só se vende
## escolhendo cada bloco à mão.
const CONFECCAO := ["min_", "lingote_", "tora_", "foco_", "gema_", "teia_", "tecido_", "colmeia_", "semente_", "papiro_", "fibra_", "folha_", "frag_", "runa_", "almas_", "ossochefe_", "varinha_", "pelecrua_", "curtido_", "kit_", "peixe_", "assado_", "adubo", "cura_planta"]


static func eh_confeccao(id: String) -> bool:
	for p: String in CONFECCAO:
		if id.begins_with(p):
			return true
	return false


static func nome(id: String) -> String:
	return str(DATA[id].nome) if DATA.has(id) else id


static func preco(id: String) -> int:
	return int(DATA[id].preco) if DATA.has(id) else 1


static func cor(id: String) -> Color:
	return DATA[id].cor if DATA.has(id) else Color.GRAY


static func forma(id: String) -> String:
	return str(DATA[id].forma) if DATA.has(id) else "pedra"
