extends RefCounted
## Forja e bigorna (docs/producao.md, seção 3): 3 minérios viram 1 lingote (4 do Dracônio em
## diante); com lingotes do metal da faixa e um acabamento (saque de monstro) sai uma peça de
## armadura do conjunto. Sem class_name: quem usa faz preload.

const Rocha := preload("res://scripts/world/rocha.gd")
const Posses := preload("res://scripts/game/posses.gd")
const FERRAMENTA := "martelo"
const PRECO := 150
const PECAS := [["cabeca", "Capacete", 3], ["peito", "Peitoral", 6], ["ombros", "Ombreiras", 3], ["maos", "Manoplas", 2], ["pernas", "Grevas", 4], ["pes", "Botas", 2]]
const ACABAMENTOS := 2
## metal -> [primeiro conjunto, último conjunto, saque do acabamento]
const FAIXAS := {
	"cobre": [1, 2, "pano_rasgado"], "ferro": [3, 6, "pele_lobo"], "prata": [7, 8, "seda_aranha"], "mithril": [9, 11, "nucleo_magma"],
	"adamante": [12, 14, "lasca_pedra"], "obsidiana": [15, 17, "glandula_veneno"], "draconio": [18, 22, "olho_aranha"],
	"aco_ancestral": [23, 24, "cranio"], "ecoita": [25, 29, "escama_cinzenta"], "cronita": [30, 34, "lasca_pedra"],
	"umbrita": [35, 39, "ectoplasma"], "glacita": [40, 44, "presa_lobo"], "caosita": [45, 49, "nucleo_magma"], "ferro_fim": [50, 50, "garra_dragao"],
}


## As peças que este personagem forja: a armadura de metal é do Necromancer; tecido e couro saem do corte.
static func pecas(pl) -> Array:
	return PECAS if pl.vocacao == "" or pl.vocacao == "necromancer" else []


static func minerio_por_lingote(metal: Dictionary) -> int:
	return 4 if int(metal.nivel) >= 180 else 3


## Metal de que é feito o conjunto `ordem` (1 a 50).
static func metal_do_conjunto(ordem: int) -> String:
	for m: String in FAIXAS:
		if ordem >= int(FAIXAS[m][0]) and ordem <= int(FAIXAS[m][1]):
			return m
	return ""


## Quantos lingotes do metal dá para fazer com o que está na mochila e no baú.
static func lingotes_possiveis(pl, id: String) -> int:
	return Posses.quantos(pl, "min_" + id) / minerio_por_lingote(Rocha.metais()[id])


## Funde até `quantos` lingotes; devolve a mensagem.
static func fundir(pl, id: String, quantos: int) -> String:
	var m: Dictionary = Rocha.metais()[id]
	if pl.nivel_de("ferraria") < int(m.nivel):
		return "%s pede ferraria nível %d." % [m.nome, int(m.nivel)]
	var n := mini(quantos, lingotes_possiveis(pl, id))
	# a mochila cheia ainda recebe o que falta para fechar a pilha de lingotes
	var na_pilha := posmod(-int(pl.loot.get("lingote_" + id, 0)), Loot.STACK)
	for feitos: int in [n, mini(n, na_pilha)]:
		if feitos > 0 and Posses.trocar(pl, 0, {"min_" + id: feitos * minerio_por_lingote(m)}, func():
			if not pl.add_loot("lingote_" + id, feitos):
				return false
			pl.ganhar_profissao("ferraria", "Ferraria", int(m.xp) * feitos)
			return true):
			return "%d lingote(s) de %s." % [feitos, m.nome]
	return "Faltam minérios (%d por lingote) ou espaço na mochila." % minerio_por_lingote(m)


## Por que a peça ainda não pode ser feita ("" = pode).
static func falta(pl, ordem: int, peca: Array) -> String:
	var id := metal_do_conjunto(ordem)
	var m: Dictionary = Rocha.metais()[id]
	if not pl.ferramentas.has(FERRAMENTA):
		return "precisa de um martelo (Borin vende)"
	var nv: int = pl.Series.nivel_confeccao(ordem, str(peca[0]))
	if pl.nivel_de("ferraria") < nv:
		return "ferraria nível %d" % nv
	if Posses.quantos(pl, "lingote_" + id) < int(peca[2]):
		return "%d lingotes de %s (tem %d)" % [int(peca[2]), m.nome, Posses.quantos(pl, "lingote_" + id)]
	var acab: String = FAIXAS[id][2]
	if Posses.quantos(pl, acab) < ACABAMENTOS:
		return "%d × %s (tem %d)" % [ACABAMENTOS, Loot.nome(acab), Posses.quantos(pl, acab)]
	return ""


const CORPO_LINGOTES := 3


## Corpo de varinha de metal (a Aveline junta com a pedra).
static func falta_varinha(pl, ordem: int) -> String:
	var id := metal_do_conjunto(ordem)
	if not pl.ferramentas.has(FERRAMENTA):
		return "precisa de um martelo (Borin vende)"
	var nv: int = pl.Series.nivel_confeccao(ordem, "cajado")
	if pl.nivel_de("ferraria") < nv:
		return "ferraria nível %d" % nv
	if Posses.quantos(pl, "lingote_" + id) < CORPO_LINGOTES:
		return "%d lingotes de %s (tem %d)" % [CORPO_LINGOTES, Rocha.metais()[id].nome, Posses.quantos(pl, "lingote_" + id)]
	return ""


static func varinha(pl, ordem: int) -> String:
	var por_que := falta_varinha(pl, ordem)
	if por_que != "":
		return "Falta: %s." % por_que
	var id := metal_do_conjunto(ordem)
	if not Posses.trocar(pl, 0, {"lingote_" + id: CORPO_LINGOTES}, func(): return pl.add_loot("varinha_" + id)):
		return "Sem espaço na mochila."
	pl.ganhar_profissao("ferraria", "Ferraria", load("res://scripts/game/profissoes.gd").xp_item(int(Rocha.metais()[id].xp) * 2, pl.Series.nivel_confeccao(ordem, "cajado")))
	pl.save()
	return "Você forjou: %s." % Loot.nome("varinha_" + id)


static func forjar(pl, ordem: int, peca: Array) -> String:
	var por_que := falta(pl, ordem, peca)
	if por_que != "":
		return "Falta: %s." % por_que
	var id := metal_do_conjunto(ordem)
	var item_id: String = pl.peca_da_oficina(ordem, str(peca[0]))
	if not Posses.trocar(pl, 0, {"lingote_" + id: int(peca[2]), str(FAIXAS[id][2]): ACABAMENTOS}, func(): return pl.give_item(load("res://scripts/game/runas.gd").unico(ItemVariants.sortear(item_id)))):
		return "Sem espaço na mochila para a peça."
	pl.ganhar_profissao("ferraria", "Ferraria", load("res://scripts/game/profissoes.gd").xp_item(int(Rocha.metais()[id].xp) * 4, pl.Series.nivel_confeccao(ordem, str(peca[0]))))
	pl.save()
	return "Você forjou: %s." % ItemDB.get_item(item_id).display_name
