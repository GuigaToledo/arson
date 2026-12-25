extends RefCounted
## Marcenaria (docs/producao.md, seção 4): 3 toras da madeira da faixa + 1 joia de foco (feita na
## joalheria com o metal do conjunto) = o cajado do conjunto. Sem class_name: quem usa faz preload.

const Rocha := preload("res://scripts/world/rocha.gd")
const Posses := preload("res://scripts/game/posses.gd")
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


## A madeira vira o corpo da varinha na serraria (casa do Tobias); o metal vira corpo na bigorna
## (Borin). A Aveline junta o corpo, de madeira ou de metal, com a joia de foco (a pedra) e sai o
## cajado do conjunto. Só quem teve aula com ela faz a junção e grava runas.
const AULA := "aula_uniao"
const AULA_ESCRITA := "aula_escrita"
const AULA_PAPEL := "aula_papel"


static func corpo_id(ordem: int, tipo: String) -> String:
	if tipo == "metal":
		return "varinha_" + load("res://scripts/game/ferraria.gd").metal_do_conjunto(ordem)
	return "varinha_" + madeira_do_conjunto(ordem)


## Serraria: por que o corpo de madeira ainda não pode ser feito ("" = pode).
static func falta_corpo(pl, ordem: int) -> String:
	var w := madeira_do_conjunto(ordem)
	var nv: int = pl.Series.nivel_confeccao(ordem, "cajado")
	if pl.nivel_de("marcenaria") < nv:
		return "marcenaria nível %d" % nv
	if Posses.quantos(pl, "tora_" + w) < TORAS:
		return "%d toras de %s (tem %d)" % [TORAS, Rocha.madeiras()[w].nome, Posses.quantos(pl, "tora_" + w)]
	return ""


static func serrar(pl, ordem: int) -> String:
	var por_que := falta_corpo(pl, ordem)
	if por_que != "":
		return "Falta: %s." % por_que
	var w := madeira_do_conjunto(ordem)
	if not Posses.trocar(pl, 0, {"tora_" + w: TORAS}, func(): return pl.add_loot(corpo_id(ordem, "madeira"))):
		return "Sem espaço na mochila."
	pl.ganhar_profissao("marcenaria", "Marcenaria", load("res://scripts/game/profissoes.gd").xp_item(int(Rocha.madeiras()[w].xp) * 2, pl.Series.nivel_confeccao(ordem, "cajado")))
	pl.save()
	return "Você serrou: %s." % Loot.nome(corpo_id(ordem, "madeira"))


## Aveline: por que a junção ainda não pode ser feita ("" = pode).
static func falta(pl, ordem: int, tipo := "madeira") -> String:
	if not pl.ferramentas.has(AULA):
		return "peça a aula de junção à Aveline"
	var nv: int = pl.Series.nivel_confeccao(ordem, "cajado")
	var prof := "ferraria" if tipo == "metal" else "marcenaria"
	if pl.nivel_de(prof) < nv:
		return "%s nível %d" % [prof, nv]
	var corpo := corpo_id(ordem, tipo)
	if Posses.quantos(pl, corpo) < 1:
		return "1 × %s (%s)" % [Loot.nome(corpo), "bigorna do Borin" if tipo == "metal" else "serraria do Tobias"]
	var foco := "foco_" + Joalheria.metal(ordem)
	if Posses.quantos(pl, foco) < 1:
		return "1 × %s (faça na joalheria)" % Loot.nome(foco)
	return ""


static func fazer(pl, ordem: int, tipo := "madeira") -> String:
	var por_que := falta(pl, ordem, tipo)
	if por_que != "":
		return "Falta: %s." % por_que
	var id: String = pl.Series.id_de(ordem, pl.classe, "cajado")
	if not Posses.trocar(pl, 0, {corpo_id(ordem, tipo): 1, "foco_" + Joalheria.metal(ordem): 1}, func(): return pl.give_item(load("res://scripts/game/runas.gd").unico(ItemVariants.sortear(id)))):
		return "Sem espaço na mochila para o cajado."
	var w := madeira_do_conjunto(ordem)
	pl.ganhar_profissao("marcenaria", "Marcenaria", load("res://scripts/game/profissoes.gd").xp_item(int(Rocha.madeiras()[w].xp) * 2, pl.Series.nivel_confeccao(ordem, "cajado")))
	pl.save()
	return "Você juntou: %s." % ItemDB.get_item(id).display_name
