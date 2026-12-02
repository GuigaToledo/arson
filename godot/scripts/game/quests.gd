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
	# cada missão agora vale duas das antigas (caçar + coletar): quem já tinha progresso continua no lugar certo
	if feitas / 2 < LISTA.size():
		return LISTA[feitas / 2]
	return LISTA[LISTA.size() - 1 - randi() % mini(10, LISTA.size())]


static func tarefa_de(q: Dictionary) -> Dictionary:
	var t := {"kind": str(q.tipo), "type": str(q.monstro), "item": str(q.get("item", "")), "need": int(q.qtd), "count": 0,
		"xp": int(q.xp), "ouro": int(q.ouro), "titulo": str(q.titulo)}
	if q.has("qtd_item"):  # caçar e coletar na mesma missão
		t["need_item"] = int(q.qtd_item)
		t["count_item"] = 0
	return t


## Todas as partes da missão cumpridas (matar e, se houver, os itens).
static func completa(tk: Dictionary) -> bool:
	if int(tk.count) < int(tk.need):
		return false
	return not tk.has("need_item") or int(tk.get("count_item", 0)) >= int(tk.need_item)


## Missão de caçar e coletar na mesma tarefa.
static func mista(tk: Dictionary) -> bool:
	return tk.has("need_item")


static func nome_monstro(t: String) -> String:
	return str(Monster.TYPES[t].name) if Monster.TYPES.has(t) else t


## Pedido completo (o que a Elyra diz ao entregar a missão).
static func briefing(tk: Dictionary) -> String:
	if str(tk.get("kind", "matar")) == "coletar":
		return "Traga %d %s. Eles caem de %s. Fale comigo quando juntar tudo." % [int(tk.need), Loot.nome(str(tk.item)), nome_monstro(str(tk.type))]
	if mista(tk):
		return "Elimine %d %s e traga %d %s (eles caem desses monstros). Fale comigo quando terminar os dois." % [int(tk.need), nome_monstro(str(tk.type)), int(tk.need_item), Loot.nome(str(tk.item))]
	return "Elimine %d %s e volte aqui para receber a recompensa." % [int(tk.need), nome_monstro(str(tk.type))]


## Linha curta do HUD.
static func hud(tk: Dictionary) -> String:
	var coletar := str(tk.get("kind", "matar")) == "coletar"
	if completa(tk):
		return "Missão concluída! Volte até Elyra"
	if mista(tk):
		return "Caçar %d/%d %s · %d/%d %s" % [int(tk.count), int(tk.need), nome_monstro(str(tk.type)), int(tk.get("count_item", 0)), int(tk.need_item), Loot.nome(str(tk.item))]
	if coletar:
		return "Coletar: %d/%d %s" % [int(tk.count), int(tk.need), Loot.nome(str(tk.item))]
	return "Caçar: %d/%d %s" % [int(tk.count), int(tk.need), nome_monstro(str(tk.type))]
