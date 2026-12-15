extends RefCounted
## Marcenaria (docs/producao.md, seção 4): 3 toras da madeira da faixa + 1 joia de foco (feita na
## joalheria com o metal do conjunto) = o cajado do conjunto. Sem class_name: quem usa faz preload.

const Rocha := preload("res://scripts/world/rocha.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const TORAS := 3
## madeira -> [primeiro conjunto, último conjunto]
const FAIXAS := {
	"salgueiro": [1, 2], "teca": [3, 6], "ebano": [7, 8], "cinzaviva": [9, 11], "pinho_gelo": [12, 14], "sangueira": [15, 17],
	"assombro": [18, 22], "anciao": [23, 24], "raiz_eco": [25, 29], "cronomadeira": [30, 34], "umbral": [35, 39],
	"cristalina": [40, 44], "caotica": [45, 49], "fim": [50, 50],
}


static func madeira_do_conjunto(ordem: int) -> String:
	for m: String in FAIXAS:
		if ordem >= int(FAIXAS[m][0]) and ordem <= int(FAIXAS[m][1]):
			return m
	return ""


## Por que o cajado ainda não pode ser feito ("" = pode).
static func falta(pl, ordem: int) -> String:
	var w := madeira_do_conjunto(ordem)
	if pl.owns_base(pl.Series.id_de(ordem, pl.classe, "cajado")):
		return "você já tem esse cajado"
	if pl.nivel_de("marcenaria") < ordem * 10:
		return "marcenaria nível %d" % (ordem * 10)
	if int(pl.loot.get("tora_" + w, 0)) < TORAS:
		return "%d toras de %s (tem %d)" % [TORAS, Rocha.madeiras()[w].nome, int(pl.loot.get("tora_" + w, 0))]
	var foco := "foco_" + Joalheria.metal(ordem)
	if int(pl.loot.get(foco, 0)) < 1:
		return "1 × %s (faça na joalheria)" % Loot.nome(foco)
	return ""


static func fazer(pl, ordem: int) -> String:
	var por_que := falta(pl, ordem)
	if por_que != "":
		return "Falta: %s." % por_que
	var w := madeira_do_conjunto(ordem)
	var id: String = pl.Series.id_de(ordem, pl.classe, "cajado")
	if not pl.give_item(ItemVariants.sortear(id)):
		return "Sem espaço na mochila para o cajado."
	pl._tirar_loot("tora_" + w, TORAS)
	pl._tirar_loot("foco_" + Joalheria.metal(ordem), 1)
	pl.ganhar_profissao("marcenaria", "Marcenaria", int(Rocha.madeiras()[w].xp) * 4)
	pl.save()
	return "Você fez: %s." % ItemDB.get_item(id).display_name
