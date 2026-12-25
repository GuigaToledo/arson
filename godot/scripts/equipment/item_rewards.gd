class_name ItemRewards
## Recompensa à escolha: a cada 4 missões entregues a Elyra oferece a arma e o livro do nível, cada um
## com raridade sorteada. O id guarda tudo ("base#r.raridade.semente"), então bolsa, save,
## exportação e multiplayer funcionam sem formato novo.

const A_CADA := 4
const OPCOES := 2
## raridade -> [nome, quantos níveis acima são os atributos, cor]
const RARIDADES := {
	1: ["Comum", 2, Color(0.45, 0.9, 0.45)],
	2: ["Raro", 4, Color(0.35, 0.65, 1.0)],
	3: ["Épico", 6, Color(1.0, 0.6, 0.15)],
}
const Curva := preload("res://scripts/equipment/item_curva.gd")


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
	var it: EquipmentItem = base.duplicate()
	it.id = StringName(id)
	it.display_name = "%s · %s" % [base.display_name, d[0]]
	Curva.reforcar(it, base, int(d[1]))
	it.detalhes = "Recompensa da guilda (%s): atributos %d níveis acima" % [d[0], int(d[1])]
	return it


static func sortear_raridade() -> int:
	var x := randf()
	return 1 if x < 0.55 else (2 if x < 0.9 else 3)


## Duas ofertas: a arma (cajado) e o escudo (livro) do conjunto do nível que o jogador alcançou,
## cada um com raridade sorteada. As outras peças vêm das profissões e dos chefes.
static func ofertas(p: Player) -> Array:
	var ordem := clampi(p.level / 10, 1, p.Series.QUANTOS)
	var out := []
	for peca in ["cajado", "livro"]:
		var it := ItemDB.get_item(p.peca_da_oficina(ordem, peca) if p.level >= 10 else p.peca_da_oficina(1, peca))
		if it != null:
			out.append("%s#r.%d.%d" % [it.id, sortear_raridade(), randi() % 100000])
	return out
