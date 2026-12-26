extends RefCounted
## Transmog: a aparência de cada espaço pode ser a de qualquer peça que o jogador já teve; os atributos continuam os da peça vestida.
## A coleção vale para todos os personagens; a escolha é de cada um. O jogador tem dois conjuntos de peças: `equipment` (o que conta
## para tudo) e `vista` (só o desenho), e o segundo é o que o corpo mostra e o que os outros recebem pela rede.
## Sem class_name: quem usa faz preload.

const Classe := preload("res://scripts/equipment/item_classe.gd")
const S := EquipSlot.Slot
## Espaços que aparecem no corpo, na ordem da tela.
const ESPACOS := [S.HEAD, S.SHOULDERS, S.CHEST, S.HANDS, S.LEGS, S.FEET, S.CAPE, S.MAIN_HAND, S.OFF_HAND, S.BACKPACK]


## Id que representa o desenho da peça, sem runas nem número de cópia ("" = não muda o corpo).
static func base(id: String) -> String:
	var p := Classe.partes(id)
	return "" if p.is_empty() or not ESPACOS.has(Classe.SLOTS[p[2]]) else Classe.id_de(p[0], p[1], p[2])


static func espaco(id: String) -> int:
	return int(Classe.SLOTS[Classe.partes(id)[2]])


## Junta à coleção o que o jogador tem agora (bolsa, corpo, baú e as mochilas das missões já feitas). Verdadeiro se entrou algo novo.
static func anotar(pl) -> bool:
	var antes: int = pl.visuais.size()
	for id in pl.bag:
		_por(pl.visuais, str(id))
	for id in pl.equipment.to_ids().values():
		_por(pl.visuais, str(id))
	for id in HouseStore.itens:
		_por(pl.visuais, str(id))
	return pl.visuais.size() > antes


static func _por(d: Dictionary, id: String) -> void:
	if not id.begins_with("classe."):
		return
	var b := base(id)
	if b != "":
		d[b] = 1


## Ao entrar no jogo: as mochilas antigas e a coleção dos outros personagens.
static func reunir(pl) -> void:
	for n in range(1, Chars.MAX + 1):
		var c := ConfigFile.new()
		if n == Chars.slot or c.load(Chars.path(n)) != OK:
			continue
		var v = c.get_value("jogador", "visuais", [])
		for id in v if v is Array else []:
			_por(pl.visuais, str(id))
		var b = c.get_value("jogador", "bolsa", [])
		for id in b if b is Array else []:
			_por(pl.visuais, str(id))
		var e = c.get_value("jogador", "equip", {})
		for id in e.values() if e is Dictionary else []:
			_por(pl.visuais, str(id))
	if Classe.ESTILOS.has(pl.vocacao):
		for ordem in range(0, int(pl.mochila) + 1):
			_por(pl.visuais, Classe.id_de(Classe.nivel_da_bolsa(ordem, pl.vocacao), pl.vocacao, "mochila"))
	anotar(pl)


## O que já pode usar neste espaço, por classe e nível.
static func lista(pl, slot: int) -> Array:
	var l: Array = pl.visuais.keys().filter(func(id): return espaco(id) == slot)
	l.sort_custom(func(a, b): return _ordem(a) < _ordem(b))
	return l


static func _ordem(id: String) -> int:
	var p := Classe.partes(id)
	return Classe.ESTILOS.keys().find(p[1]) * 10000 + int(p[0])


## Tudo que existe neste espaço (para mostrar o que falta).
static func todas(slot: int) -> Array:
	var l := []
	var peca: String = Classe.SLOTS.find_key(slot)
	for voc: String in Classe.ESTILOS:
		var niveis: Array = Classe.niveis(voc)
		if slot == S.BACKPACK:
			niveis = []
			for ordem in range(0, 51):
				var n := Classe.nivel_da_bolsa(ordem, voc)
				if not niveis.has(n):
					niveis.append(n)
		for n in niveis:
			l.append(Classe.id_de(int(n), voc, peca))
	return l


## Usa a aparência no espaço ("" = volta à da própria peça).
static func usar(pl, slot: int, id: String) -> void:
	if id == "":
		pl.transmog.erase(slot)
	elif pl.visuais.has(id) and espaco(id) == slot:
		pl.transmog[slot] = id
		Classe.Arte.adiantar(Classe.conjunto(id))
	refazer(pl, slot)
	pl.save()


## A escolha guardada no arquivo, só com o que existe e está na coleção.
static func valida(d, visuais: Dictionary) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in d:
			var id := str(d[k])
			if ESPACOS.has(int(k)) and base(id) == id and id != "" and espaco(id) == int(k) and visuais.has(id):
				out[int(k)] = id
	return out


## Passa a desenhar o corpo com as peças da `vista`.
static func ligar(pl) -> void:
	if pl.vista != null:
		refazer_tudo(pl)
		return
	pl.vista = EquipmentComponent.new()
	pl.vista.name = "Vista"
	pl.add_child(pl.vista)
	refazer_tudo(pl)
	pl.equipment.equipment_changed.connect(func(s, _i): refazer(pl, s))
	pl.visual.trocar_fonte(pl.vista)


static func refazer_tudo(pl) -> void:
	for id in pl.transmog.values():
		Classe.Arte.adiantar(Classe.conjunto(str(id)))
	for s in EquipSlot.all():
		refazer(pl, s)


static func refazer(pl, s: int) -> void:
	if pl.vista == null:
		return
	var real: EquipmentItem = pl.equipment.get_item(s)
	var it := real
	if real != null and pl.transmog.has(s):
		var outra := ItemDB.get_item(pl.transmog[s])
		if outra != null:
			it = outra
	if it == pl.vista.get_item(s):
		return
	if it == null:
		pl.vista.unequip(s)
	else:
		pl.vista.equip_to(s, it)


## Peças que se vê no jogador, no formato de to_ids().
static func ids(pl) -> Dictionary:
	return pl.equipment.to_ids() if pl.vista == null else pl.vista.to_ids()
