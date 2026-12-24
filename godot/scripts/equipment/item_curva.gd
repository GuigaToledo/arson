extends RefCounted
## Atributos de qualquer equipamento: saem do espaço e do nível, e todos crescem com o nível.
## Assim, no mesmo espaço, um item de nível maior nunca fica atrás de um de nível menor.
## Itens especiais valem como alguns níveis a mais (menos de 10): chefe e conjunto verde +3,
## únicos +1 a +3, recompensas +2, +4 ou +6.
## Sem class_name: quem usa faz preload.

const EXTRA_CHEFE := 3
## fração de cada total por espaço: cabeça, peito, ombros, luvas, pernas, botas, capa, arma,
## mão secundária, amuleto, anel (são dois espaços de anel) e mochila (só dá espaços)
const DEFESA := [0.14, 0.27, 0.12, 0.08, 0.15, 0.08, 0.10, 0.0, 0.06, 0.05, 0.06, 0.06, 0.0]
const VIDA := [0.0, 0.38, 0.16, 0.0, 0.22, 0.05, 0.14, 0.0, 0.0, 0.05, 0.05, 0.05, 0.0]
const MANA := [0.43, 0.0, 0.0, 0.24, 0.0, 0.0, 0.0, 0.0, 0.28, 0.05, 0.14, 0.14, 0.0]
const MAGIA := [0.12, 0.08, 0.04, 0.08, 0.07, 0.02, 0.06, 0.33, 0.16, 0.04, 0.06, 0.06, 0.0]
## quanto do dano elemental vai na arma e no livro
const ELEMENTO := {7: 0.55, 8: 0.45}


## "elementos": os que o item fortalece (só arma e mão secundária). Sem nenhum, o mesmo dano
## vai para o bônus de magia, que vale para qualquer classe.
static func atributos(espaco: int, nivel: int, elementos: Array = [], misturar := false) -> Dictionary:
	var l := float(nivel)
	var st := {}
	var por := func(nome: String, total: float, fracao: float):
		if fracao > 0.0:
			st[nome] = maxi(1, int(round(total * fracao)))
	por.call("defesa", 14.0 + 0.8 * l, DEFESA[espaco])
	por.call("vida", 30.0 + 6.0 * l + 0.002 * l * l, VIDA[espaco])
	por.call("mana", 30.0 + 4.0 * l, MANA[espaco])
	var magia: float = (12.0 + 0.5 * l) * MAGIA[espaco]
	var elem: float = (4.0 + 0.2 * l) * float(ELEMENTO.get(espaco, 0.0))
	if elementos.is_empty():
		magia += elem * 1.2
	# Peças misturadas de armadura: metade da magia da peça vira dano dos elementos pedidos.
	# Só quando pedido (`misturar`) — itens de um pilar só e `reforcar` ficam como eram.
	if misturar and not elementos.is_empty() and not ELEMENTO.has(espaco):
		var parte: float = magia * 0.5
		magia -= parte
		for e in elementos:
			st[str(e)] = maxi(1, int(round(parte / float(elementos.size()))))
	por.call("magia", magia, 1.0)
	if espaco == 7:
		por.call("ataque", 10.0 + 1.2 * l, 1.0)
	for e in elementos:
		# um elemento só leva o dobro: o dano é o mesmo de quem divide entre dois
		por.call(str(e), elem * 2.0 / elementos.size(), 1.0 if elem > 0.0 else 0.0)
	if espaco == 5:
		st["velocidade"] = mini(18, 4 + int(l / 15.0))
	return st


static func elementos_de(stats: Dictionary) -> Array:
	return stats.keys().filter(func(k): return Spellbook.ELEMENTS.has(str(k)))


## Nível que os atributos de um item representam, antes de bônus de raridade ou sorteio.
static func nivel_de(it: EquipmentItem) -> int:
	return it.level_req + (EXTRA_CHEFE if String(it.id).begins_with("chefe_") else 0)


## Mesmo item valendo "extra" níveis a mais (o nível pedido para vestir não muda).
static func reforcar(it: EquipmentItem, base: EquipmentItem, extra: int) -> void:
	if not base.stats.is_empty():
		it.stats = atributos(base.slot, nivel_de(base) + extra, elementos_de(base.stats))
