class_name EquipmentComponent
extends Node
## Guarda o que o personagem está vestindo. Independente de movimento e combate.

signal equipment_changed(slot: int, item: EquipmentItem)

var _items: Dictionary = {}


func equip(item: EquipmentItem) -> bool:
	if item == null:
		return false
	var s: int = item.slot
	if s == EquipSlot.Slot.RING_1:
		s = _espaco_do_anel(item)
	_items[s] = item
	equipment_changed.emit(s, item)
	return true


## Anel: fica onde já está; senão no espaço vazio; com os dois ocupados troca o de nível menor.
func _espaco_do_anel(item: EquipmentItem) -> int:
	var a: EquipmentItem = _items.get(EquipSlot.Slot.RING_1)
	var b: EquipmentItem = _items.get(EquipSlot.Slot.RING_2)
	if a != null and a.id == item.id:
		return EquipSlot.Slot.RING_1
	if b != null and b.id == item.id:
		return EquipSlot.Slot.RING_2
	if a == null:
		return EquipSlot.Slot.RING_1
	if b == null or b.level_req < a.level_req:
		return EquipSlot.Slot.RING_2
	return EquipSlot.Slot.RING_1


func equip_to(slot: int, item: EquipmentItem) -> bool:
	if item == null:
		unequip(slot)
		return true
	if not EquipSlot.cabe(item.slot, slot):
		return false
	# o mesmo anel não fica nos dois dedos
	if item.slot == EquipSlot.Slot.RING_1:
		for outro in [EquipSlot.Slot.RING_1, EquipSlot.Slot.RING_2]:
			if outro != slot and _items.has(outro) and _items[outro].id == item.id:
				unequip(outro)
	_items[slot] = item
	equipment_changed.emit(slot, item)
	return true


func unequip(slot: int) -> EquipmentItem:
	var old: EquipmentItem = _items.get(slot)
	if old != null:
		_items.erase(slot)
		equipment_changed.emit(slot, null)
	return old


func get_item(slot: int) -> EquipmentItem:
	return _items.get(slot)


func all() -> Dictionary:
	return _items.duplicate()


func total_stats() -> Dictionary:
	var out := {}
	for it: EquipmentItem in _items.values():
		for k in it.stats:
			out[k] = out.get(k, 0) + it.stats[k]
	return out


## Formato compacto para salvar ou enviar pela rede: {slot: "id"}.
func to_ids() -> Dictionary:
	var out := {}
	for s in _items:
		out[s] = String(_items[s].id)
	return out


func load_ids(d: Dictionary) -> void:
	# personagens antigos guardavam o anel no espaço das luvas: ele vai para o espaço de anel
	var alvo := {}
	for s in EquipSlot.all():
		if not d.has(s):
			continue
		var it := ItemDB.get_item(d[s])
		if it == null:
			continue
		var onde: int = s if EquipSlot.cabe(it.slot, s) else it.slot
		if onde == EquipSlot.Slot.RING_1 and alvo.has(onde):
			onde = EquipSlot.Slot.RING_2
		alvo[onde] = it
	for s in EquipSlot.all():
		if alvo.has(s):
			equip_to(s, alvo[s])
		elif _items.has(s):
			unequip(s)
