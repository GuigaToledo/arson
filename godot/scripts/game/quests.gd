class_name Quests
extends RefCounted
## Missões da Elyra (data/quests.json, gerado por ferramentas/gerar_quests.py): em pares,
## primeiro matar N de um monstro e depois coletar itens que ele solta, subindo de nível.

static var LISTA: Array = _load(false)  # a cadeia do começo
static var ILHAS: Array = _load(true)   # as das Ilhas do Fim (nível 250 a 500), com fila própria


static func _load(das_ilhas: bool) -> Array:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/quests.json"))
	return raw.filter(func(q): return bool(q.get("ilha", false)) == das_ilhas) if raw is Array else []


## Próxima missão. Quem já tem nível para a próxima das ilhas recebe ela; senão segue a cadeia
## do começo; acabada a cadeia, sorteia entre as dez últimas ao alcance (repetíveis).
## `feitas` conta todas as entregas (de duas em duas); `ilhas_feitas`, as da fila das ilhas.
static func proxima(feitas: int, ilhas_feitas := 0, nivel := 999) -> Dictionary:
	if ilhas_feitas < ILHAS.size() and nivel >= int(ILHAS[ilhas_feitas].min):
		var q: Dictionary = ILHAS[ilhas_feitas].duplicate()
		q.fila = true
		return q
	if LISTA.is_empty():
		return {}
	# cada missão agora vale duas das antigas (caçar + coletar): quem já tinha progresso continua no lugar certo
	var k := maxi(0, feitas / 2 - ilhas_feitas)
	if k < LISTA.size():
		return LISTA[k]
	var fonte: Array = ILHAS.slice(0, ilhas_feitas).filter(func(q): return nivel >= int(q.min))
	if fonte.is_empty():
		fonte = LISTA
	return fonte[fonte.size() - 1 - randi() % mini(10, fonte.size())]


static func tarefa_de(q: Dictionary) -> Dictionary:
	var t := {"kind": str(q.tipo), "type": str(q.monstro), "item": str(q.get("item", "")), "need": int(q.qtd), "count": 0,
		"xp": int(q.xp), "ouro": int(q.ouro), "titulo": str(q.titulo)}
	if q.has("qtd_item"):  # caçar e coletar na mesma missão
		t["need_item"] = int(q.qtd_item)
		t["count_item"] = 0
	if q.has("fila"):
		t["fila_ilhas"] = true
	return t


const Posses := preload("res://scripts/game/posses.gd")


## Quantos itens a missão pede (0 = nenhum).
static func pede(tk: Dictionary) -> int:
	return int(tk.get("need", 0)) if str(tk.get("kind", "matar")) == "coletar" else int(tk.get("need_item", 0))


## Itens da missão já juntados: os que caíram depois de aceitar ou, se for mais, os que o jogador tem na mochila e no baú.
static func juntou(tk: Dictionary, pl = null) -> int:
	var n := int(tk.get("count", 0)) if str(tk.get("kind", "matar")) == "coletar" else int(tk.get("count_item", 0))
	if pl != null and pede(tk) > n:
		n = maxi(n, mini(pede(tk), Posses.quantos(pl, str(tk.get("item", "")))))
	return n


## Todas as partes da missão cumpridas (matar e, se houver, os itens).
static func completa(tk: Dictionary, pl = null) -> bool:
	if str(tk.get("kind", "matar")) != "coletar" and int(tk.count) < int(tk.need):
		return false
	return juntou(tk, pl) >= pede(tk)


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
static func hud(tk: Dictionary, pl = null) -> String:
	var coletar := str(tk.get("kind", "matar")) == "coletar"
	if completa(tk, pl):
		return "Missão concluída! Volte até Elyra"
	var bau: String = Posses.marca(str(tk.get("item", ""))) if pl != null and pede(tk) > 0 else ""
	if mista(tk):
		return "Caçar %d/%d %s · %d/%d %s%s" % [int(tk.count), int(tk.need), nome_monstro(str(tk.type)), juntou(tk, pl), int(tk.need_item), Loot.nome(str(tk.item)), bau]
	if coletar:
		return "Coletar: %d/%d %s%s" % [juntou(tk, pl), int(tk.need), Loot.nome(str(tk.item)), bau]
	return "Caçar: %d/%d %s" % [int(tk.count), int(tk.need), nome_monstro(str(tk.type))]
