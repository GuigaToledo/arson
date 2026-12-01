class_name ItemRewards
## Recompensa à escolha: a cada 4 missões entregues a Elyra oferece 3 equipamentos, cada um
## com raridade sorteada. O id guarda tudo ("base#r.raridade.semente"), então bolsa, save,
## exportação e multiplayer funcionam sem formato novo.

const A_CADA := 4
const OPCOES := 3
## raridade -> [nome, multiplicador dos atributos, quantos bônus extras, cor]
const RARIDADES := {
	1: ["Comum", 1.1, 0, Color(0.45, 0.9, 0.45)],
	2: ["Raro", 1.3, 1, Color(0.35, 0.65, 1.0)],
	3: ["Épico", 1.6, 2, Color(1.0, 0.6, 0.15)],
}
const BONUS := [["vida", 25], ["mana", 30], ["defesa", 3], ["magia", 2], ["ataque", 4], ["velocidade", 3]]


static func raridade(id: String) -> int:
	if not id.contains("#r."):
		return 0
	var r := int(id.get_slice("#r.", 1).get_slice(".", 0))
	return r if RARIDADES.has(r) else 0


static func montar(base: EquipmentItem, id: String) -> EquipmentItem:
	var r := raridade(id)
	if base == null or r == 0:
		return null
	var d: Array = RARIDADES[r]
	var semente := absi(int(id.get_slice("#r.", 1).get_slice(".", 1)))
	var it: EquipmentItem = base.duplicate()
	it.id = StringName(id)
	it.display_name = "%s · %s" % [base.display_name, d[0]]
	var st := {}
	for k in base.stats:
		st[k] = int(ceil(float(base.stats[k]) * float(d[1])))
	var extras := PackedStringArray()
	for i in int(d[2]):
		var b: Array = BONUS[(semente + i * 5) % BONUS.size()]
		var v := int(b[1]) + int(base.level_req / 10.0)
		st[b[0]] = st.get(b[0], 0) + v
		extras.append("+%d %s" % [v, "magias" if b[0] == "magia" else b[0]])
	it.stats = st
	it.detalhes = "Recompensa da guilda (%s)%s" % [d[0], "" if extras.is_empty() else ": " + ", ".join(extras)]
	return it


static func sortear_raridade() -> int:
	var x := randf()
	return 1 if x < 0.55 else (2 if x < 0.9 else 3)


## Três ofertas de espaços diferentes, perto do nível do jogador. Às vezes uma é peça de conjunto.
static func ofertas(p: Player) -> Array:
	var pool := []
	for id in ItemDB.items:
		var s := String(id)
		var it: EquipmentItem = ItemDB.items[id]
		if not s.contains("#") and not s.begins_with("chefe_") and not s.begins_with("serie.") and it.level_req <= p.level + 3 and not it.stats.is_empty():
			pool.append(it)
	# peças do conjunto por nível que o jogador alcança
	var ordem := mini((p.level + 3) / 10, p.Series.QUANTOS)
	if ordem >= 1:
		for peca in p.Series.PECAS:
			pool.append(ItemDB.get_item(p.Series.id_de(ordem, p.classe, peca)))
	pool.shuffle()
	# primeiro os itens mais próximos do nível (com um pouco de sorte no meio)
	var nota := {}
	for it in pool:
		nota[it.id] = float(it.level_req) + randf() * 12.0
	pool.sort_custom(func(a, b): return nota[a.id] > nota[b.id])
	var out := []
	var slots := {}
	if randf() < 0.3:
		var peca := ItemSets.sortear(p, 3)
		if peca != "":
			out.append(peca)
			slots[ItemDB.get_item(peca).slot] = true
	for it: EquipmentItem in pool:
		if out.size() >= OPCOES:
			break
		if slots.has(it.slot):
			continue
		slots[it.slot] = true
		out.append("%s#r.%d.%d" % [it.id, sortear_raridade(), randi() % 100000])
	return out
