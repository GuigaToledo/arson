extends RefCounted
## Mochilas: a de partida tem 25 espaços e, a cada 10 níveis até o 500, uma missão da guilda
## (matar o chefe daquele nível, data/mochilas.json) dá a seguinte, com mais 25.
## Sem class_name: quem usa faz preload.

const Series := preload("res://scripts/equipment/item_series.gd")
const POR_MOCHILA := 25
const QUANTAS := 50  # uma por missão de data/mochilas.json

static var _tabela: Array = []


## [{nivel, chefe, onde}] da mochila 1 à 50.
static func tabela() -> Array:
	if _tabela.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/mochilas.json"))
		_tabela = d if d is Array else []
	return _tabela


static func espacos(ordem: int) -> int:
	return POR_MOCHILA * (1 + clampi(ordem, 0, QUANTAS))


static func nome(ordem: int, voc := "") -> String:
	var it := item(ordem, voc)
	if it != null:
		return it.display_name
	return "Mochila de Viajante" if ordem <= 0 else "Mochila %s" % str(Series.MATERIAIS[mini(ordem, QUANTAS) - 1][0])


## A bolsa da classe para essa missão (nulo sem classe).
static func item(ordem: int, voc: String) -> EquipmentItem:
	var C = load("res://scripts/equipment/item_classe.gd")      # sem preload: o jogador carrega este arquivo
	return (Engine.get_main_loop() as SceneTree).root.get_node("ItemDB").get_item(C.id_de(C.nivel_da_bolsa(ordem, voc), voc, "mochila")) if C.ESTILOS.has(voc) else null


static func cor(ordem: int) -> Color:
	return Color(0.55, 0.36, 0.2) if ordem <= 0 else Series.MATERIAIS[mini(ordem, QUANTAS) - 1][1]


static func detalhe(ordem: int) -> Color:
	return Color(0.85, 0.7, 0.45) if ordem <= 0 else Series.MATERIAIS[mini(ordem, QUANTAS) - 1][2]


## Missão que dá a mochila dessa ordem (vazio se não existe).
static func missao(ordem: int) -> Dictionary:
	return tabela()[ordem - 1] if ordem >= 1 and ordem <= tabela().size() else {}


## Este monstro vale para a missão? Há chefes que vivem em mais de um lugar, em níveis diferentes: só conta o do nível da mochila.
static func vale(ordem: int, tipo: String, nivel: int) -> bool:
	var m := missao(ordem)
	return not m.is_empty() and tipo == str(m.chefe) and nivel >= int(m.nivel) - 3


static func nome_chefe(ordem: int) -> String:
	var t := str(missao(ordem).get("chefe", ""))
	return str(Monster.TYPES[t].name) if Monster.TYPES.has(t) else t
