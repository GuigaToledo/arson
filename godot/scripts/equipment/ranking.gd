extends RefCounted
## Rank dos equipamentos, por prioridade: dano > defesa > velocidade > mana > vida.
## Um critério só desempata o anterior: mais dano ganha sempre, seja qual for o resto.
## Sem class_name: quem usa faz preload.

const Classe := preload("res://scripts/equipment/item_classe.gd")
const Pilares := preload("res://scripts/game/pilares.gd")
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
	# Etapa 8: conta todos os elementos do item, não só os dois da classe — assim um cajado/conjunto
	# misturado vale para qualquer pilar que ele fortalece. Luz mantém o peso antigo.
	for e in Spellbook.ELEMENTS:
		var peso := PESO_ELEMENTO
		if str(e) == "luz" and not meus.has("luz"):
			peso = PESO_LUZ
		dano += float(stats.get(e, 0)) * peso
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
	for extra: Dictionary in [ItemSets.bonus(eq), Series.bonus(eq), Classe.bonus(eq)]:
		for k in extra:
			soma[k] = soma.get(k, 0) + extra[k]
	eq.free()
	return soma


## Espaços de um item que não são desta classe: conjunto de outra classe ou só elementos alheios.
static func alheio(it: EquipmentItem, classe: String) -> bool:
	var da := Classe.partes(String(it.id))
	if not da.is_empty():
		return not (Pilares.VOCACOES[da[1]].saque as Array).has(classe)
	var p := Series.partes(String(it.id))
	if not p.is_empty():
		if p[1] == classe:
			return false
		var meus_pilar := Spellbook.elements_of(classe)
		for k in it.stats:
			if meus_pilar.has(str(k)):
				return false
		return true
	var meus := Spellbook.elements_of(classe)
	var outro := false
	for k in it.stats:
		var e := str(k)
		if e == "luz" or not Spellbook.ELEMENTS.has(e):
			continue
		if meus.has(e):
			return false
		outro = true
	var base := String(it.id).get_slice("~", 0).get_slice("#", 0)
	if not (MageClass.info(classe).itens as Array).has(base):
		for c in MageClass.ORDER:
			if c != classe and (MageClass.info(c).itens as Array).has(base):
				return true
	return outro


static func _grupo(it: EquipmentItem, classe: String) -> String:
	if String(it.id).begins_with("classe."):
		return "" if alheio(it, classe) else "c" + Classe.conjunto(String(it.id))
	var p := Series.partes(String(it.id))
	if not p.is_empty():
		return "s%d" % p[0] if p[1] == classe else ""
	return ItemSets.de(String(it.id))


## Desempate quando o rank é igual: item da classe, depois nível maior, depois o já vestido.
static func _preferencia(it: EquipmentItem, vestidos: Dictionary, classe: String) -> Array:
	return [0.0 if alheio(it, classe) else 1.0, float(it.level_req), 1.0 if vestidos.get(it.slot) == it else 0.0]


## Compara [rank, preferência]: o rank manda; a preferência só desempata.
static func _vence(a: Array, b: Array) -> bool:
	var c := comparar(a[0], b[0])
	return c > 0 or (c == 0 and comparar(a[1], b[1]) > 0)


## A melhor combinação possível entre os itens (todos já usáveis) pela ordem do rank, contando
## os bônus de conjunto. Testa sem conjunto, com cada conjunto e com cada par de conjuntos,
## e em cada caso monta espaço por espaço a melhor escolha: o resultado é exato.
static func escolher(itens: Array, vestidos: Dictionary, classe: String) -> Dictionary:
	var todos := itens.duplicate()
	for it: EquipmentItem in vestidos.values():
		if not todos.has(it):
			todos.append(it)
	var fichas := []
	var grupos := {}
	for it: EquipmentItem in todos:
		var g := _grupo(it, classe)
		fichas.append({"it": it, "g": g, "n": notas(it.stats, classe), "p": _preferencia(it, vestidos, classe)})
		if g != "":
			if not grupos.has(g):
				grupos[g] = {}
			grupos[g][it.slot] = true
	# só vale testar conjunto que tem peças suficientes para dar bônus
	var uteis := grupos.keys().filter(func(g): return grupos[g].size() >= _minimo(g))
	var combos := [[]]
	for i in uteis.size():
		combos.append([uteis[i]])
		for j in range(i + 1, uteis.size()):
			if _minimo(uteis[i]) + _minimo(uteis[j]) <= EquipSlot.all().size():
				combos.append([uteis[i], uteis[j]])
	# em cada espaço só interessa a melhor peça de cada grupo (ordenadas, a melhor primeiro)
	var por_grupo := {}
	for f: Dictionary in fichas:
		var s: int = f.it.slot
		if not por_grupo.has(s):
			por_grupo[s] = {}
		var atual = por_grupo[s].get(f.g)
		if atual == null or _vence([f.n, f.p], [atual.n, atual.p]):
			por_grupo[s][f.g] = f
	var ordem := {}
	for s in por_grupo:
		var lista: Array = por_grupo[s].values()
		lista.sort_custom(func(x, y): return _vence([x.n, x.p], [y.n, y.p]))
		ordem[s] = lista
	var melhor_total: Array = []
	var resposta := vestidos.duplicate()
	for combo: Array in combos:
		var cand := _montar(por_grupo, ordem, combo)
		if cand.is_empty():
			continue
		var soma := [notas(total(cand.escolha), classe), cand.p]
		if melhor_total.is_empty() or _vence(soma, melhor_total):
			melhor_total = soma
			resposta = cand.escolha
	# o segundo dedo leva o melhor anel que sobrou
	var dedo := EquipSlot.Slot.RING_1
	var segundo: EquipmentItem = null
	for it: EquipmentItem in todos:
		if it.slot == dedo and it != resposta.get(dedo) and (segundo == null or melhor(it, segundo, classe)):
			segundo = it
	if segundo != null:
		resposta[EquipSlot.Slot.RING_2] = segundo
	return resposta


static func _minimo(g: String) -> int:
	if g.begins_with("cnecromancer_") or g.begins_with("carcanista_") or g.begins_with("cdruida_"):
		return 4
	return Series.COMPLETO if g.begins_with("s") and g.substr(1).is_valid_int() else 2


## A melhor escolha que completa todos os conjuntos do combo (vazio se não dá).
static func _montar(por_grupo: Dictionary, ordem: Dictionary, combo: Array) -> Dictionary:
	var estados := {Vector2i.ZERO: {"n": [0.0, 0.0, 0.0, 0.0, 0.0], "p": [0.0, 0.0, 0.0], "escolha": {}}}
	for slot: int in ordem:
		# a melhor peça de fora do combo e a de cada conjunto dele, neste espaço
		var opcoes: Array = [null, null, null]
		for f: Dictionary in ordem[slot]:
			if not combo.has(f.g):
				opcoes[0] = f
				break
		for i in combo.size():
			opcoes[i + 1] = por_grupo[slot].get(combo[i])
		var novos := {}
		for chave: Vector2i in estados:
			var e: Dictionary = estados[chave]
			var usou := false
			for qual in 3:
				var f = opcoes[qual]
				if f == null:
					continue
				usou = true
				var k := chave
				if qual == 1:
					k.x = mini(k.x + 1, _minimo(combo[0]))
				elif qual == 2:
					k.y = mini(k.y + 1, _minimo(combo[1]))
				var n: Array = (e.n as Array).duplicate()
				for i in n.size():
					n[i] += f.n[i]
				var p: Array = (e.p as Array).duplicate()
				for i in p.size():
					p[i] += f.p[i]
				if not novos.has(k) or _vence([n, p], [novos[k].n, novos[k].p]):
					var esc: Dictionary = (e.escolha as Dictionary).duplicate()
					esc[slot] = f.it
					novos[k] = {"n": n, "p": p, "escolha": esc}
			if not usou and (not novos.has(chave) or _vence([e.n, e.p], [novos[chave].n, novos[chave].p])):
				novos[chave] = e
		estados = novos
	var cheio := Vector2i(_minimo(combo[0]) if combo.size() > 0 else 0, _minimo(combo[1]) if combo.size() > 1 else 0)
	return estados.get(cheio, {})
