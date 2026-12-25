extends RefCounted
## O que o jogador tem de verdade: o que está com ele mais o que está no baú de casa. Missões, NPCs e
## oficinas perguntam e gastam por aqui. Sai primeiro o que está com o personagem; o baú completa.
## É tudo ou nada, e os dois arquivos são gravados juntos (HouseStore.gravar_com). Sem casa, o baú vale zero.
## Equipamento guardado nunca é gasto sozinho: só quando o jogador escolhe aquela peça.
## Sem class_name: quem usa faz preload.


static func tem_bau() -> bool:
	return HouseStore.ilimitado()


static func ouro_bau() -> int:
	return HouseStore.ouro if tem_bau() else 0


static func ouro(pl) -> int:
	return int(pl.gold) + ouro_bau()


static func no_bau(id: String) -> int:
	return maxi(0, int(HouseStore.saque.get(id, 0))) if tem_bau() else 0


static func quantos(pl, id: String) -> int:
	return int(pl.loot.get(id, 0)) + no_bau(id)


## Materiais dos dois lados, sem repetir: [id].
static func materiais(pl) -> Array:
	var out: Array = pl.loot.keys()
	if tem_bau():
		for id in HouseStore.saque:
			if not pl.loot.has(id):
				out.append(id)
	return out


## Equipamentos guardados no baú (ids). É uma cópia: quem percorre pode mexer no baú.
static func itens_bau() -> Array:
	return HouseStore.itens.duplicate() if tem_bau() else []


static func pode(pl, custo: int, gasta := {}) -> bool:
	if custo < 0 or ouro(pl) < custo:
		return false
	for id in gasta:
		if int(gasta[id]) < 0 or quantos(pl, str(id)) < int(gasta[id]):
			return false
	return true


static func pagar(pl, n: int) -> bool:
	return trocar(pl, n)


static func gastar(pl, id: String, n: int) -> bool:
	return trocar(pl, 0, {id: n})


## Junta `n` unidades de vários materiais que servem igual, na ordem da lista: {id: quantos}.
static func juntar(pl, ids: Array, n: int) -> Dictionary:
	var out := {}
	for id in ids:
		var q := mini(n, quantos(pl, str(id)))
		if q > 0:
			out[str(id)] = q
			n -= q
	return out


## Troca completa: tira o ouro e os materiais e chama `entrega`, que põe o que foi comprado ou feito e
## devolve true se coube. Qualquer outra resposta desfaz tudo. Durante a entrega nada vai para o disco:
## no fim o personagem e o baú são gravados uma vez, já com o resultado.
static func trocar(pl, custo: int, gasta := {}, entrega := Callable()) -> bool:
	HouseStore.conferir()
	if not pode(pl, custo, gasta):
		return false
	var antes := {"gold": pl.gold, "loot": pl.loot.duplicate(), "bag": pl.bag.duplicate(), "bau": HouseStore._estado()}
	pl.segura_save += 1
	HouseStore.segura += 1
	var da_bolsa := mini(int(pl.gold), custo)
	pl.gold -= da_bolsa
	if custo > da_bolsa:
		HouseStore.ouro -= custo - da_bolsa
	for id in gasta:
		_tirar(pl, str(id), int(gasta[id]))
	var deu := true
	if entrega.is_valid():
		var r = entrega.call()
		deu = r is bool and r
	pl.segura_save -= 1
	HouseStore.segura -= 1
	if not deu:
		pl.gold = antes.gold
		pl.loot = antes.loot
		pl.bag = antes.bag
		HouseStore._por_estado(antes.bau)
		return false
	if pl.segura_save == 0:  # uma troca dentro de outra: quem grava é a de fora
		HouseStore.gravar_com(pl)
	return true


static func _tirar(pl, id: String, n: int) -> void:
	var meus := mini(int(pl.loot.get(id, 0)), n)
	_baixar(pl.loot, id, meus)
	if n > meus:
		_baixar(HouseStore.saque, id, n - meus)


static func _baixar(d: Dictionary, id: String, n: int) -> void:
	if n <= 0:
		return
	var resta := int(d.get(id, 0)) - n
	if resta > 0:
		d[id] = resta
	else:
		d.erase(id)


## Vende o que está no baú, à escolha do jogador. O ouro vai para o personagem.
static func vender_do_bau(pl, id: String, n: int, valor: int) -> bool:
	HouseStore.conferir()
	if n <= 0 or valor < 0 or no_bau(id) < n:
		return false
	_baixar(HouseStore.saque, id, n)
	pl.gold += valor
	HouseStore.gravar_com(pl)
	return true


static func vender_item_do_bau(pl, id: String, valor: int) -> bool:
	HouseStore.conferir()
	if valor < 0 or not itens_bau().has(id):
		return false
	HouseStore.itens.erase(id)
	pl.gold += valor
	HouseStore.gravar_com(pl)
	return true


static func tem_item(pl, id: String) -> bool:
	return pl.bag.has(id) or itens_bau().has(id)


## Peça que muda de nome (runa gravada, página escrita): troca no mesmo lugar, na mochila (e no corpo, se
## estiver vestida) ou no baú.
static func trocar_item(pl, velho: String, novo: String) -> bool:
	if velho == novo or pl.bag.has(novo) or itens_bau().has(novo):
		return false
	var at: int = pl.bag.find(velho)
	if at >= 0:
		pl.bag[at] = novo
		var vestidos: Dictionary = pl.equipment.to_ids()
		for s in vestidos:
			if vestidos[s] == velho:
				pl.equipment.equip_to(s, ItemDB.get_item(novo))
		return true
	at = itens_bau().find(velho)
	if at < 0:
		return false
	HouseStore.itens[at] = novo
	return true


## " (8 no baú)", ou vazio quando nada vem de lá.
static func marca(id: String) -> String:
	var b := no_bau(id)
	return " (%d no baú)" % b if b > 0 else ""


## "12 (8 no baú)"
static func texto(pl, id: String) -> String:
	return str(quantos(pl, id)) + marca(id)


## Ouro para mostrar: "1.500 (500 no baú)"
static func texto_ouro(pl) -> String:
	var V = load("res://scripts/ui/vitrine.gd")
	var b := ouro_bau()
	return V.milhar(ouro(pl)) + (" (%s no baú)" % V.milhar(b) if b > 0 else "")
