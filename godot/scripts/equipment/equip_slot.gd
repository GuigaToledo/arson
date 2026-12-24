class_name EquipSlot
extends RefCounted
## Slots de equipamento do personagem.

enum Slot { HEAD, CHEST, SHOULDERS, HANDS, LEGS, FEET, CAPE, MAIN_HAND, OFF_HAND, ACCESSORIES, RING_1, RING_2, BACKPACK }

const NAMES := {
	Slot.HEAD: "Cabeça",
	Slot.CHEST: "Peito",
	Slot.SHOULDERS: "Ombros",
	Slot.HANDS: "Luvas",
	Slot.LEGS: "Pernas",
	Slot.FEET: "Botas",
	Slot.CAPE: "Capa",
	Slot.MAIN_HAND: "Arma",
	Slot.OFF_HAND: "Escudo",
	Slot.ACCESSORIES: "Amuleto",
	Slot.RING_1: "Anel",
	Slot.RING_2: "Anel",
	Slot.BACKPACK: "Mochila",
}


## O item pode ir neste espaço? (anel serve em qualquer um dos dois)
static func cabe(do_item: int, espaco: int) -> bool:
	return do_item == espaco or (do_item == Slot.RING_1 and espaco == Slot.RING_2)


static func slot_name(s: int) -> String:
	return NAMES.get(s, "?")


static func all() -> Array:
	return Slot.values()
