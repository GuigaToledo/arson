extends RefCounted
## Amuletos por nível: um a cada 10 níveis, do 10 ao 250, com os 25 materiais dos conjuntos (série).
## O id é "amu.<ordem>" e pode ter "#algo" no fim, para o jogador ter amuletos repetidos
## ("amu.3#48213"). Nada fica em arquivo: o item é montado pelo id. Sem class_name.

const Series := preload("res://scripts/equipment/item_series.gd")
const Curva := preload("res://scripts/equipment/item_curva.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const QUANTOS := 50


static func eh(id: String) -> bool:
	return id.begins_with("amu.") and ordem(id) > 0


## Ordem (1 a 25) do amuleto de um id, ou 0.
static func ordem(id: String) -> int:
	if not id.begins_with("amu."):
		return 0
	var o := int(id.get_slice("#", 0).substr(4))
	return o if o >= 1 and o <= QUANTOS else 0


static func id_de(o: int) -> String:
	return "amu.%d" % o


## Id novo de uma cópia (para ter amuletos repetidos).
static func copia(o: int) -> String:
	return "amu.%d#%d" % [o, randi() % 1000000]


static func montar(id: String) -> EquipmentItem:
	var o := ordem(id)
	if o == 0:
		return null
	var mat: Array = Series.MATERIAIS[o - 1]
	var it := EquipmentItem.new()
	it.id = StringName(id)
	it.display_name = "Amuleto %s" % mat[0]
	it.item_type = "amuleto"
	it.slot = EquipSlot.Slot.ACCESSORIES
	it.level_req = o * 10
	it.stats = Curva.atributos(EquipSlot.Slot.ACCESSORIES, o * 10)
	it.placeholder_style = &"amulet"
	it.placeholder_color = mat[1]
	it.placeholder_accent = mat[2]
	it.glow = 0.15 + 0.4 * float(o - 1) / float(QUANTOS - 1) if o >= 8 else 0.0
	it.detalhes = "Amuleto de nível %d. Cada nível tem o seu." % (o * 10)
	Joalheria.aplicar(it, id)
	return it
