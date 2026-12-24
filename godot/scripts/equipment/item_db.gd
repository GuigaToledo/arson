extends Node
## Catálogo de itens (autoload "ItemDB"). Lê todos os .tres de res://data/items/.

const ITEMS_DIR := "res://data/items"
const Series := preload("res://scripts/equipment/item_series.gd")
const Classe := preload("res://scripts/equipment/item_classe.gd")
const Aneis := preload("res://scripts/equipment/aneis.gd")
const Amuletos := preload("res://scripts/equipment/amuletos.gd")
const RUNAS := "res://scripts/game/runas.gd"

var items: Dictionary = {}


func _ready() -> void:
	var dir := DirAccess.open(ITEMS_DIR)
	if dir == null:
		push_error("ItemDB: pasta de itens não encontrada")
		return
	for f in dir.get_files():
		var file := f.trim_suffix(".remap")
		if not (file.ends_with(".tres") or file.ends_with(".res")):
			continue
		var res = load(ITEMS_DIR + "/" + file)
		if res is EquipmentItem:
			items[res.id] = res
	_aplicar_ajustes()


## Mudanças do editor nos itens; um id novo com "base" cria um item a partir de outro.
func _aplicar_ajustes() -> void:
	var mud := Ajustes.secao("itens")
	for id in mud:
		var o: Dictionary = mud[id]
		var it: EquipmentItem = items.get(StringName(str(id)))
		if it == null:
			it = items.get(StringName(str(o.get("base", ""))))
		if it == null:
			continue
		it = it.duplicate()
		it.id = StringName(str(id))
		if o.has("display_name"):
			it.display_name = str(o.display_name)
		if o.has("level_req"):
			it.level_req = int(o.level_req)
		if o.has("stats"):
			var st := {}
			for k in o.stats:
				st[k] = int(o.stats[k])
			it.stats = st
		items[it.id] = it


func get_item(id) -> EquipmentItem:
	var s := str(id)
	var it: EquipmentItem = items.get(StringName(s))
	if it == null and s.contains("~"):
		# item com runas gravadas: o base mais os bônus escritos no id
		var base := get_item(s.get_slice("~", 0))
		if base != null:
			it = base.duplicate()
			it.id = StringName(s)
			load(RUNAS).aplicar(it, s)
			items[it.id] = it
	elif it == null and s.begins_with("classe.") and not s.contains("#"):
		it = Classe.montar(s)  # conjunto da classe, um a cada 25 níveis
		if it != null:
			items[it.id] = it
	elif it == null and s.begins_with("anel."):
		it = Aneis.montar(s)  # anel por nível (pode ter cópias: "anel.3#123")
		if it != null:
			items[it.id] = it
	elif it == null and s.begins_with("amu."):
		it = Amuletos.montar(s)  # amuleto por nível
		if it != null:
			items[it.id] = it
	elif it == null and s.contains("#"):
		# item único: montado a partir do item base na primeira vez que aparece
		it = ItemVariants.montar(get_item(ItemVariants.base_id(s)), s)
		if it != null:
			items[it.id] = it
	elif it == null and s.begins_with("serie."):
		it = Series.montar(s)  # conjunto por nível: montado pelo id
		if it != null:
			items[it.id] = it
	return it


func for_slot(slot: int) -> Array:
	var out: Array = []
	for it: EquipmentItem in items.values():
		if EquipSlot.cabe(it.slot, slot):
			out.append(it)
	out.sort_custom(func(a, b): return String(a.id) < String(b.id))
	return out
