class_name ItemVariants
## Cajados, varinhas e cetros únicos: cada um sorteia madeira, núcleo e temperamento, com
## um reforço pequeno (sempre a favor). O sorteio fica no próprio id ("cajado_brasa#4.0.2"), então
## bolsa, save, exportação e multiplayer funcionam sem formato novo.
const Curva := preload("res://scripts/equipment/item_curva.gd")

## [nome, atributo, valor]
const MADEIRAS := [["Teixo", "ataque", 3], ["Azevinho", "vida", 18], ["Carvalho", "defesa", 2],
	["Salgueiro", "mana", 20], ["Ébano", "magia", 2], ["Freixo", "velocidade", 3]]
const NUCLEOS := [["pena de grifo", "velocidade", 3], ["escama de dragão", "ataque", 4], ["fio de luar", "mana", 25],
	["seiva de árvore anciã", "vida", 22], ["pluma de coruja branca", "magia", 2], ["coração de brasa", "defesa", 2]]
const TEMPERAMENTOS := [["leve e ágil", "velocidade", 2], ["firme", "defesa", 1], ["flexível", "mana", 12],
	["teimoso", "ataque", 3], ["obediente", "magia", 1], ["quente ao toque", "vida", 10]]
const ESTILOS := ["staff", "wand", "rod"]


static func base_id(id: String) -> String:
	return id.get_slice("~", 0).get_slice("#", 0)


static func pode_variar(it: EquipmentItem) -> bool:
	return it != null and not String(it.id).contains("#") and ESTILOS.has(String(it.placeholder_style))


## Id com um sorteio novo (ou o próprio id, se o item não varia).
static func sortear(id: String) -> String:
	if not pode_variar(ItemDB.get_item(id)):
		return id
	return "%s#%d.%d.%d" % [id, randi() % MADEIRAS.size(), randi() % NUCLEOS.size(), randi() % TEMPERAMENTOS.size()]


## Monta o item de um id com sorteio. Nulo se o id for inválido.
static func montar(base: EquipmentItem, id: String) -> EquipmentItem:
	if base == null:
		return null
	if ItemSets.de(id) != "":
		return ItemSets.montar(base, id)
	if ItemRewards.raridade(id) != 0:
		return ItemRewards.montar(base, id)
	var partes := id.get_slice("#", 1).split(".")
	if partes.size() != 3:
		return null
	var m: Array = MADEIRAS[posmod(int(partes[0]), MADEIRAS.size())]
	var n: Array = NUCLEOS[posmod(int(partes[1]), NUCLEOS.size())]
	var t: Array = TEMPERAMENTOS[posmod(int(partes[2]), TEMPERAMENTOS.size())]
	var it: EquipmentItem = base.duplicate()
	it.id = StringName(id)
	it.display_name = "%s · %s" % [base.display_name, m[0]]
	var extra := 1 + posmod(int(partes[0]) + int(partes[1]) + int(partes[2]), 3)
	Curva.reforcar(it, base, extra)
	it.detalhes = "Madeira: %s · Núcleo: %s · Temperamento: %s\nÚnico: atributos %d nível(is) acima" % [m[0], n[0], t[0], extra]
	return it
