extends RefCounted
## Regras de coleta no molde do RuneScape: a cada tentativa há uma chance de sair uma unidade, e a chance sobe com o nível do ofício;
## ferramenta melhor encurta a tentativa. Vale para minerar, cortar e pescar (game/mineracao.gd) e para assar o peixe.
## Os aprimoramentos ficam em Player.ferramentas como "picareta+3". Sem class_name: quem usa faz preload.

const Posses := preload("res://scripts/game/posses.gd")
const TENTATIVA := 2.7       # segundos com a ferramenta comum
const BASE := 0.5            # chance no nível exato do recurso
const POR_GRAU := 0.055      # cada grau tira isto do tempo da tentativa
const PRECO_VARA := 100
## Graus da ferramenta: [nível do ofício, material para picareta e machado, material para a vara]
const GRAUS := [[30, "lingote_ferro", "tora_teca"], [90, "lingote_mithril", "tora_cinzaviva"], [120, "lingote_adamante", "tora_pinho_gelo"], [180, "lingote_draconio", "tora_assombro"],
	[250, "lingote_ecoita", "tora_raiz_eco"], [300, "lingote_cronita", "tora_cronomadeira"], [400, "lingote_glacita", "tora_cristalina"], [500, "lingote_ferro_fim", "tora_fim"]]
const QUANTOS := 10
const OFICIO := {"picareta": ["mineracao", "Mineração"], "machado": ["corte", "Corte"], "vara": ["pesca", "Pesca"]}
const NOME := {"picareta": "Picareta", "machado": "Machado", "vara": "Vara de pesca"}


## Chance de cada tentativa: metade no nível do recurso; chega a 100% uns 40 níveis depois (mais longe nos recursos altos).
static func chance(nivel: int, pede: int) -> float:
	return clampf(BASE + (1.0 - BASE) * float(nivel - pede) / (40.0 + pede * 0.2), BASE, 1.0)


static func grau(pl, ferramenta: String) -> int:
	for g in range(GRAUS.size(), 0, -1):
		if pl.ferramentas.has("%s+%d" % [ferramenta, g]):
			return g
	return 0


static func segundos(pl, ferramenta: String) -> float:
	return TENTATIVA * (1.0 - POR_GRAU * grau(pl, ferramenta))


## O próximo aprimoramento: {} quando já é a melhor.
static func proximo(pl, ferramenta: String) -> Dictionary:
	var g := grau(pl, ferramenta)
	if g >= GRAUS.size():
		return {}
	var l: Array = GRAUS[g]
	return {"grau": g + 1, "nivel": int(l[0]), "mat": str(l[2 if ferramenta == "vara" else 1]), "q": QUANTOS, "ouro": int(l[0]) * 40}


static func falta(pl, ferramenta: String) -> String:
	var p := proximo(pl, ferramenta)
	if not pl.ferramentas.has(ferramenta):
		return "Compre a ferramenta primeiro."
	if p.is_empty():
		return "Já é a melhor que existe."
	if pl.nivel_de(OFICIO[ferramenta][0]) < p.nivel:
		return "Falta: %s nível %d." % [OFICIO[ferramenta][1].to_lower(), p.nivel]
	if Posses.quantos(pl, p.mat) < p.q:
		return "Falta: %d × %s." % [p.q - Posses.quantos(pl, p.mat), Loot.nome(p.mat)]
	if Posses.ouro(pl) < p.ouro:
		return "Faltam %d de ouro." % (p.ouro - Posses.ouro(pl))
	return ""


static func melhorar(pl, ferramenta: String) -> String:
	var f := falta(pl, ferramenta)
	if f != "":
		return f
	var p := proximo(pl, ferramenta)
	if not Posses.trocar(pl, p.ouro, {p.mat: p.q}, func():
		pl.ferramentas.append("%s+%d" % [ferramenta, p.grau])
		return true):
		return "Não deu: confira o material e o ouro."
	pl.save()
	return "Pronto: %s +%d. Cada tentativa leva %.1f s." % [NOME[ferramenta].to_lower(), p.grau, segundos(pl, ferramenta)]


# ------------------------------------------------------------ assar o peixe
## Chance de queimar: 40% no nível do peixe, some 60 níveis depois.
static func queima(pl, peixe: Dictionary) -> float:
	if load("res://scripts/game/vila.gd").ativa(pl):      # no treinamento o Nilo não deixa queimar
		return 0.0
	return clampf(0.4 * (1.0 - float(pl.nivel_de("culinaria") - int(peixe.nivel)) / 60.0), 0.0, 0.4)


static func assar(pl, peixe: Dictionary, vezes: int) -> String:
	var cru := "peixe_" + str(peixe.id)
	if pl.nivel_de("culinaria") < int(peixe.nivel):
		return "Falta: culinária nível %d." % int(peixe.nivel)
	var n := mini(vezes, Posses.quantos(pl, cru))
	if n <= 0:
		return "Falta: %s." % Loot.nome(cru)
	var bons := 0
	var q := queima(pl, peixe)
	for i in n:
		if randf() >= q:
			bons += 1
	if not Posses.trocar(pl, 0, {cru: n}, func(): return bons == 0 or pl.add_loot("assado_" + str(peixe.id), bons)):
		return "Sem espaço na mochila."
	if bons > 0:
		pl.ganhar_profissao("culinaria", "Culinária", bons * int(peixe.xp))
	pl.save()
	return "Você assou %d%s." % [bons, "" if bons == n else " e queimou %d" % (n - bons)]
