extends RefCounted
## Rank dos equipamentos, por prioridade: dano > defesa > velocidade > mana > vida.
## Um critério só desempata o anterior: mais dano ganha sempre, seja qual for o resto.
## Sem class_name: quem usa faz preload.

const Series := preload("res://scripts/equipment/item_series.gd")
## Quanto cada atributo vale como dano: o bônus de magia vale para tudo; o de um elemento só nas
## magias dele; a Luz quase só cura; o ataque só no golpe básico do cajado.
const PESO_MAGIA := 1.0
const PESO_ELEMENTO := 0.6
const PESO_LUZ := 0.25
const PESO_ATAQUE := 0.3


## [dano, defesa, velocidade, mana, vida] de um conjunto de atributos, para uma classe.
static func notas(stats: Dictionary, classe: String) -> Array:
	var meus := Spellbook.elements_of(classe)
	var dano := float(stats.get("magia", 0)) * PESO_MAGIA + float(stats.get("ataque", 0)) * PESO_ATAQUE
	for e in meus:
		dano += float(stats.get(e, 0)) * PESO_ELEMENTO
	if not meus.has("luz"):
		dano += float(stats.get("luz", 0)) * PESO_LUZ
	return [dano, float(stats.get("defesa", 0)), float(stats.get("velocidade", 0)), float(stats.get("mana", 0)), float(stats.get("vida", 0))]


## 1 se a é melhor que b, -1 se é pior, 0 se empatam em tudo.
static func comparar(a: Array, b: Array) -> int:
	for i in a.size():
		if absf(a[i] - b[i]) > 0.001:
			return 1 if a[i] > b[i] else -1
	return 0


## Item a melhor que b (no empate total, o de nível maior).
static func melhor(a: EquipmentItem, b: EquipmentItem, classe: String) -> bool:
	var c := comparar(notas(a.stats, classe), notas(b.stats, classe))
	return c > 0 or (c == 0 and a.level_req > b.level_req)


## Atributos somados de uma escolha {espaço: item}, com os bônus de conjunto.
static func total(escolha: Dictionary) -> Dictionary:
	var eq := EquipmentComponent.new()
	for it: EquipmentItem in escolha.values():
		eq.equip(it)
	var soma := eq.total_stats()
	for extra: Dictionary in [ItemSets.bonus(eq), Series.bonus(eq)]:
		for k in extra:
			soma[k] = soma.get(k, 0) + extra[k]
	eq.free()
	return soma


## A melhor escolha entre os itens (todos já usáveis): primeiro o melhor de cada espaço; depois
## troca por peças de um conjunto quando o bônus dele faz o total subir no rank.
## "vestidos" ganha os empates, para não trocar à toa.
static func escolher(itens: Array, vestidos: Dictionary, classe: String) -> Dictionary:
	var escolha := vestidos.duplicate()
	var grupos := {}
	for it: EquipmentItem in itens:
		var atual: EquipmentItem = escolha.get(it.slot)
		if atual == null or melhor(it, atual, classe):
			escolha[it.slot] = it
		var p := Series.partes(String(it.id))
		var k := "s%d.%s" % [p[0], p[1]] if not p.is_empty() else ItemSets.de(String(it.id))
		if k != "":
			if not grupos.has(k):
				grupos[k] = {}
			var g: Dictionary = grupos[k]
			if not g.has(it.slot) or melhor(it, g[it.slot], classe):
				g[it.slot] = it
	var nota_atual := notas(total(escolha), classe)
	for volta in 3:
		var mudou := false
		for k: String in grupos:
			var pecas: Array = grupos[k].values()
			# as que custam menos trocar vêm primeiro
			var custo := func(it: EquipmentItem) -> Array:
				var meu := notas(it.stats, classe)
				var outro: EquipmentItem = escolha.get(it.slot)
				var dele := notas(outro.stats if outro != null else {}, classe)
				for i in meu.size():
					meu[i] -= dele[i]
				return meu
			pecas.sort_custom(func(a, b): return comparar(custo.call(a), custo.call(b)) > 0)
			var minimo: int = Series.COMPLETO if k.begins_with("s") else 2
			for quantas in range(minimo, pecas.size() + 1):
				var teste := escolha.duplicate()
				for i in quantas:
					teste[pecas[i].slot] = pecas[i]
				var n := notas(total(teste), classe)
				if comparar(n, nota_atual) > 0:
					escolha = teste
					nota_atual = n
					mudou = true
		if not mudou:
			break
	return escolha
