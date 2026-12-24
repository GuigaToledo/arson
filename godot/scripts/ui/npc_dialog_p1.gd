## Parte 1 de 3 de npc_dialog.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends CanvasLayer

## Conversa com os NPCs da vila: lojas (scripts/game/lojas.gd), Lira (cura) e Elyra (missões).

const Lojas := preload("res://scripts/game/lojas.gd")
const Registro := preload("res://scripts/game/registro.gd")
const Aneis := preload("res://scripts/equipment/aneis.gd")
const Comida := preload("res://scripts/game/comida.gd")
const Amuletos := preload("res://scripts/equipment/amuletos.gd")
const GOLD := Color(0.92, 0.82, 0.6)
const DIM := Color(0.72, 0.66, 0.58)

## Preço fixo de alguns itens das lojas: [id, preço]. O resto sai de item_price().
const SHOP := [["varinha_aprendiz", 30], ["livro_feiticos", 40], ["chapeu_aprendiz", 40], ["sandalias", 20], ["manto_estudioso", 60], ["saia_linho", 30], ["colar_protecao", 150], ["turbante_mistico", 300], ["botas_ligeiras", 350], ["amuleto_mana", 400]]


static var inst: NpcDialog
var player: Player
var npc: Npc
var _box: PanelContainer


var _tab := "pocoes"


## Falas da Elyra, recepcionista da Guilda dos Aventureiros (na cidade murada).
const FALAS_ELFA := [
	"Vim das florestas do leste. A cidade é barulhenta, mas o balcão da guilda tem a melhor vista da praça.",
	"Essa adaga na perna? Presente da minha mãe. Nunca saio sem ela, nem pra tomar sorvete.",
	"Dizem que tem um dragão vermelho lá no norte, depois da caverna. Eu é que não vou lá sozinha.",
	"Os guardas dos portões falam muito, mas lutam bem. Já vi um derrubar um lobo com um soco.",
	"Elfos vivem muito tempo. Mesmo assim, eu acho que a vida é curta demais pra recusar um gelado.",
]
const SOBRE_GUILDA := "A Guilda dos Aventureiros reúne quem caça fora das muralhas: aqui você se registra, pega pedidos do quadro e recebe pelo que trouxe. Peça uma missão a mim e volte quando terminar."
const SERVICO_ELFA := "As missões da guilda vêm em pares: primeiro eu peço uma caçada, depois uma coleta dos itens que esses monstros soltam. Quanto mais forte você fica, mais perigosas elas ficam."
var _fala_elfa := -1


var _fala_morador := {}


## Há conversa aberta? (o HUD não usa os toques enquanto isso)
static var talking := false


## Esperando o "sim" para vender os equipamentos junto com o saque.
var _confirmando := false
## Item da venda avulsa esperando o segundo toque.
var _confirmar_item := ""
static func preco_pocao() -> int:
	return int(Ajustes.geral("preco_pocao"))


func _enter_tree() -> void:
	inst = self
	layer = 3


func _exit_tree() -> void:
	if inst == self:
		inst = null


func _conversar_elfa() -> void:
	_fala_elfa = (_fala_elfa + 1) % FALAS_ELFA.size()
	call("_render", FALAS_ELFA[_fala_elfa])


## Loja de quem está conversando ("" = não vende nada).
func _loja() -> String:
	if npc == null:
		return ""
	return str(npc.get_meta("loja", "mercador" if npc.role == "mercador" else ""))


func close() -> void:
	talking = false
	if _box:
		_box.queue_free()
		_box = null
	npc = null


const Mineracao := preload("res://scripts/game/mineracao.gd")
const Ferraria := preload("res://scripts/game/ferraria.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Livros := preload("res://scripts/game/livros.gd")
const LIMITE_LOJA := 25  # conjunto 25 = nível 250


func _comprar_machado() -> void:
	if player.gold < 100:
		call("_render", "O machado custa 100 de ouro, e você tem %d." % player.gold)
		return
	player.gold -= 100
	player.ferramentas.append("machado")
	player.save()
	call("_render", "Bom machado. Há Salgueiros na Vila dos Slimes e na Floresta dos Goblins.")


func _comprar_ferramenta(id: String, preco: int, nome: String, aviso: String) -> void:
	if player.gold < preco:
		call("_render", "%s custa %d de ouro, e você tem %d." % [nome, preco, player.gold])
		return
	player.gold -= preco
	player.ferramentas.append(id)
	player.save()
	call("_render", aviso)


func _comprar_semente(faixa: int, quantas: int) -> void:
	var preco := (2 + faixa / 4) * quantas
	if player.gold < preco:
		call("_render", "Isso custa %d de ouro, e você tem %d." % [preco, player.gold])
		return
	if not player.add_loot("semente_%d" % faixa, quantas):
		call("_render", "Sua mochila está cheia.")
		return
	player.gold -= preco
	player.save()
	call("_render", "Boas sementes. Plante na plantação, fora do portão norte da cidade.")


func _comprar_tesoura() -> void:
	if player.gold < Aranhas.PRECO_TESOURA:
		call("_render", "A tesoura custa %d de ouro, e você tem %d." % [Aranhas.PRECO_TESOURA, player.gold])
		return
	player.gold -= Aranhas.PRECO_TESOURA
	player.ferramentas.append(Aranhas.TESOURA)
	player.save()
	call("_render", "Tesoura boa. O tear e a mesa de corte ficam na casa de Joana e Mara.")


func _aprender_laco() -> void:
	player.ferramentas.append(Aranhas.LACO)
	player.save()
	call("_render", "Atordoe a aranha, lance o laço e leve-a ao criadouro, junto da muralha, fora do portão norte. Para ela tecer, capture também uma colmeia.")


func _comprar_kit() -> void:
	if player.gold < Joalheria.PRECO_KIT:
		call("_render", "O kit custa %d de ouro, e você tem %d." % [Joalheria.PRECO_KIT, player.gold])
		return
	player.gold -= Joalheria.PRECO_KIT
	player.ferramentas.append(Joalheria.FERRAMENTA)
	player.save()
	call("_render", "Alicate e cinzel. A bancada de joalheiro fica ali no canto.")


func _comprar_bancada() -> void:
	if player.gold < Joalheria.PRECO_BANCADA:
		call("_render", "A bancada custa %d de ouro, e você tem %d." % [Joalheria.PRECO_BANCADA, player.gold])
		return
	player.gold -= Joalheria.PRECO_BANCADA
	HouseStore.bancada = true
	HouseStore.salvar()
	player.save()
	call("_render", "Mandei levar a bancada para a sua casa.")


func _comprar_martelo() -> void:
	if player.gold < Ferraria.PRECO:
		call("_render", "O martelo custa %d de ouro, e você tem %d." % [Ferraria.PRECO, player.gold])
		return
	player.gold -= Ferraria.PRECO
	player.ferramentas.append(Ferraria.FERRAMENTA)
	player.save()
	call("_render", "Um bom martelo. A forja funde o minério e a bigorna faz a armadura.")


func _comprar_material(id: String, q: int) -> void:
	var preco: int = Loot.preco(id) * Lojas.MARGEM * q
	if player.gold < preco:
		call("_render", "Isso custa %d de ouro, e você tem %d." % [preco, player.gold])
		return
	if not player.add_loot(id, q):
		call("_render", "Sua mochila está cheia.")
		return
	player.gold -= preco
	player.save()
	call("_render", "Negócio fechado: %d %s por %d de ouro." % [q, Loot.nome(id), preco])


func _comprar_picareta() -> void:
	if player.gold < Mineracao.PRECO:
		call("_render", "A picareta custa %d de ouro, e você tem %d." % [Mineracao.PRECO, player.gold])
		return
	player.gold -= Mineracao.PRECO
	player.ferramentas.append(Mineracao.FERRAMENTA)
	player.save()
	call("_render", "Boa picareta. Há cobre nas rochas da Vila dos Slimes e da Floresta dos Goblins.")


func _comprar_comida(id: String, preco: int) -> bool:
	if player.gold < preco:
		call("_render", "Isso custa %d de ouro, e você só tem %d." % [preco, player.gold])
		return false
	if not player.add_loot(id):
		call("_render", "Sua mochila está cheia. Venda alguma coisa antes.")
		return false
	player.gold -= preco
	player.save()
	call("_render", "Aqui está: %s. Para comer, toque no item na mochila." % Loot.nome(id))
	return true


func _comer_aqui(id: String, preco: int) -> void:
	if _comprar_comida(id, preco):
		player.comer(id)
		call("_render", "Que delícia! Barriga cheia por %d min: vida e mana em dobro." % int(ceil(player.saciedade / 60.0)))


## Preço de um equipamento: o da tabela SHOP, ou nível e atributos. Chefe custa o triplo.
static func item_price(id: String) -> int:
	var o = Ajustes.secao("itens").get(id.get_slice("~", 0).get_slice("#", 0), {})
	if o.has("preco"):
		return int(o.preco)
	for linha in SHOP:
		if String(linha[0]) == id:
			return int(linha[1])
	var it := ItemDB.get_item(id)
	if it == null:
		return 0
	if id.begins_with("chefe_"):
		return Lojas.preco_chefe(it)
	var soma := 0
	for k in it.stats:
		soma += int(it.stats[k])
	return int(round(float(40 + it.level_req * it.level_req * 6 + soma * 10) / 5.0)) * 5


func _buy_item(id: String, price: int) -> void:
	if player.gold < price:
		call("_render", "Isso custa %d de ouro, e você só tem %d." % [price, player.gold])
		return
	if player.cheia():
		call("_render", "Sua mochila está cheia. Venda alguma coisa antes.")
		return
	player.gold -= price
	player.give_item(Aneis.copia(Aneis.ordem(id)) if Aneis.eh(id) else ItemVariants.sortear(id))
	call("_render", "Bom uso! Equipe no painel de equipamento (tecla I ou Menu → Equipamento).")


func _sell(id: String, q: int) -> void:
	q = mini(q, int(player.loot.get(id, 0)))
	if q <= 0:
		return
	var g := q * Loot.preco(id)
	player.loot[id] = int(player.loot[id]) - q
	if int(player.loot[id]) <= 0:
		player.loot.erase(id)
	player.gold += g
	player.save()
	call("_render", "Negócio fechado: %d %s por %d de ouro." % [q, Loot.nome(id), g])


## O que esta loja leva no "vender tudo": só o mercador leva o saque.
func _equips_do_lote() -> Array:
	var loja := _loja()
	return player.equipamentos_para_vender().filter(func(id): return Lojas.compra(loja, ItemDB.get_item(id)))


func _sell_item(id: String) -> void:
	if _confirmar_item != id:
		_confirmar_item = id
		call("_render", "")
		return
	_confirmar_item = ""
	var it := ItemDB.get_item(id)
	if it == null or not player.bag.has(id) or player.equipment.to_ids().values().has(id) or not Lojas.compra(_loja(), it):
		return
	var g: int = player.preco_de_venda(it)
	player.bag.erase(id)
	player.gold += g
	player.save()
	call("_render", "Fico com %s por %d de ouro." % [it.display_name, g])


## Vende direto do baú da casa: materiais (o que a loja compra) e equipamentos.
func _sell_bau(id: String, q: int) -> void:
	q = mini(q, int(HouseStore.saque.get(id, 0)))
	if q <= 0:
		return
	var g := q * Loot.preco(id)
	var resta := int(HouseStore.saque[id]) - q
	if resta > 0:
		HouseStore.saque[id] = resta
	else:
		HouseStore.saque.erase(id)
	HouseStore.salvar()
	player.gold += g
	player.save()
	call("_render", "Negócio fechado (do baú): %d %s por %d de ouro." % [q, Loot.nome(id), g])


func _sell_item_bau(id: String) -> void:
	var chave := "bau:" + id
	if _confirmar_item != chave:
		_confirmar_item = chave
		call("_render", "")
		return
	_confirmar_item = ""
	var it := ItemDB.get_item(id)
	if it == null or not HouseStore.itens.has(id) or not Lojas.compra(_loja(), it):
		return
	var g: int = player.preco_de_venda(it)
	HouseStore.itens.erase(id)
	HouseStore.salvar()
	player.gold += g
	player.save()
	call("_render", "Fico com %s (do baú) por %d de ouro." % [it.display_name, g])
