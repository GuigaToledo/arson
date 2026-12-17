class_name Pilares
extends RefCounted
## Grimório dos Cinco Pilares: só DADOS (ainda não ligado a nenhuma regra do jogo).
## Fonte: docs/prompt-grimorio-espiral.md e docs/hud-magias-espiral.html. Plano: docs/grimorio-espiral-plano.md.
## Todo número é estimativa: a validar no balanceamento.

## Nível do personagem para a promoção a Mago Primordial (uma só, vale para todos os pilares).
const NIVEL_REI := 60
## Nível do elemento base em que a evolução desperta (começa do nível 1 próprio).
const DESPERTA_EVOLUCAO := 31
## Provisório: misturas 7 e 8 e summon fundido pedem estes níveis do elemento evoluído.
const NIVEL_MISTURA := [26, 30]
const NIVEL_SUMMON_FUNDIDO := 31

## Ordem de cada espiral, da borda para o centro. "mix" = FUSOES[x][1] e [2]; "fus" = SUMMON_FUSION[x].
## "prim" = 3 primordiais ("prim:<nome>"); "marcos" = nível do elemento base que libera cada uma (depois do rei);
## "central" = magia central, abre com as 3 primordiais do pilar.
const PILARES := {
	"fogo": {"nome": "Fogo", "base": "fogo", "evolucao": "lava", "legado": "fogo",
		"prim": ["prim:ruina", "prim:ruptura", "prim:ascensao"], "marcos": [71, 81, 91], "central": "prim:lanca"},
	"agua": {"nome": "Água", "base": "agua", "evolucao": "gelo", "legado": "agua",
		"prim": ["prim:eco", "prim:transposicao", "prim:dizimo"], "marcos": [71, 81, 91], "central": "prim:fenda"},
	"vento": {"nome": "Vento", "base": "vento", "evolucao": "raio", "legado": "vento",
		"prim": ["prim:colapso", "prim:caos", "prim:aceleracao"], "marcos": [71, 81, 91], "central": "prim:voar"},
	"natureza": {"nome": "Natureza", "base": "natureza", "evolucao": "terra", "legado": "terra",
		"prim": ["prim:singularidade", "prim:materia", "prim:genese"], "marcos": [71, 81, 91], "central": "prim:escudo"},
	"luz": {"nome": "Luz", "base": "luz", "evolucao": "", "legado": "",
		"prim": ["prim:refracao", "prim:morte", "prim:silencio"], "marcos": [76, 86, 96], "central": "prim:renasc"},
}
## Ordem dos braços no HUD.
const ORDEM := ["luz", "fogo", "vento", "natureza", "agua"]

## Centro de todos os pilares: abre quando as 5 centrais estão liberadas.
const CATACLISMO := "prim:cata"

## Magias novas (ainda não existem no jogo; números a validar): id -> [nome, tipo, mana, recarga, base, por nível].
const NOVAS := {
	"prim:lanca": ["Lança Solar", "Fogo · linha", 160, 60.0, 60.0, 10.0],
	"prim:renasc": ["Renascimento Primordial", "Luz · grupo", 200, 180.0, 40.0, 8.0],
}


static func do_elemento(el: String) -> String:
	## Pilar a que um elemento pertence ("lava" -> "fogo", "terra" -> "natureza").
	for k in PILARES:
		var p: Dictionary = PILARES[k]
		if p.base == el or p.evolucao == el:
			return k
	return ""


static func elementos(pilar: String) -> Array:
	var p: Dictionary = PILARES.get(pilar, {})
	if p.is_empty():
		return []
	return [p.base] if p.evolucao == "" else [p.base, p.evolucao]


## Chave de Spellbook.FUSOES / SUMMON_FUSION do pilar ("" na Luz).
static func chave_legada(pilar: String) -> String:
	return str(PILARES.get(pilar, {}).get("legado", ""))


## Nomes das duas misturas (7 e 8) do pilar, vindos do catálogo atual.
static func misturas(pilar: String) -> Array:
	var k := chave_legada(pilar)
	return (Spellbook.FUSOES[k] as Array).slice(1, 3) if Spellbook.FUSOES.has(k) else []


static func summon_fundido(pilar: String) -> String:
	return str(Spellbook.SUMMON_FUSION.get(chave_legada(pilar), ""))
