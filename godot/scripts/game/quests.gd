class_name Quests
extends RefCounted
## Missões da Elyra (data/quests.json, gerado por ferramentas/gerar_quests.py): em pares,
## primeiro matar N de um monstro e depois coletar itens que ele solta, subindo de nível.

static var LISTA := _load()


static func _load() -> Array:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/quests.json"))
	return raw if raw is Array else []


## Próxima missão da cadeia; depois da última, sorteia entre as dez finais (repetíveis).
static func proxima(feitas: int) -> Dictionary:
	if LISTA.is_empty():
		return {}
	if feitas < LISTA.size():
		return LISTA[feitas]
	return LISTA[LISTA.size() - 1 - randi() % mini(10, LISTA.size())]


static func tarefa_de(q: Dictionary) -> Dictionary:
	return {"kind": str(q.tipo), "type": str(q.monstro), "item": str(q.get("item", "")), "need": int(q.qtd), "count": 0,
		"xp": int(q.xp), "ouro": int(q.ouro), "titulo": str(q.titulo)}


static func nome_monstro(t: String) -> String:
	return str(Monster.TYPES[t].name) if Monster.TYPES.has(t) else t


## Pedido completo (o que a Elyra diz ao entregar a missão).
static func briefing(tk: Dictionary) -> String:
	if str(tk.get("kind", "matar")) == "coletar":
		return "Traga %d %s. Eles caem de %s. Fale comigo quando juntar tudo." % [int(tk.need), Loot.nome(str(tk.item)), nome_monstro(str(tk.type))]
	return "Elimine %d %s e volte aqui para receber a recompensa." % [int(tk.need), nome_monstro(str(tk.type))]


## Linha curta do HUD.
static func hud(tk: Dictionary) -> String:
	var coletar := str(tk.get("kind", "matar")) == "coletar"
	if int(tk.count) >= int(tk.need):
		return "Missão concluída! Volte até Elyra"
	if coletar:
		return "Coletar: %d/%d %s" % [int(tk.count), int(tk.need), Loot.nome(str(tk.item))]
	return "Caçar: %d/%d %s" % [int(tk.count), int(tk.need), nome_monstro(str(tk.type))]
