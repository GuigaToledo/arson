class_name Pilares
extends RefCounted
## Grimório dos Cinco Pilares: só DADOS (ainda não ligado a nenhuma regra do jogo).
## Fonte: docs/prompt-grimorio-espiral.md e docs/hud-magias-espiral.html. Plano: docs/grimorio-espiral-plano.md.
## Todo número é estimativa: a validar no balanceamento.

## Nível do personagem para a promoção a Mago Primordial (uma só, vale para todos os pilares).
const NIVEL_REI := 250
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
		"prim": ["mont:lhama", "prim:colapso", "prim:caos", "prim:aceleracao"], "marcos": [71, 81, 91], "central": "prim:voar"},
	"natureza": {"nome": "Natureza", "base": "natureza", "evolucao": "terra", "legado": "terra",
		"prim": ["mont:tigre", "prim:singularidade", "prim:materia", "prim:genese", "prim:coruja"], "marcos": [71, 81, 91], "central": "prim:escudo"},
	"luz": {"nome": "Luz", "base": "luz", "evolucao": "", "legado": "",
		"prim": ["prim:refracao", "prim:morte", "prim:silencio"], "marcos": [76, 86, 96], "central": "prim:renasc"},
}
## Classes do jogador (2026-12-23). "" = Mago antigo, com todos os pilares, que ainda não escolheu a classe.
## `kit` é a chave antiga de `classe` (itens, cajado e olhos); `saque` são os conjuntos que os monstros deixam.
## O Necromancer (o único que levanta os mortos) está em teste: `so` lista o que ele usa. As magias até o nível 68 existem;
## do 72 ao 120 a árvore de Morte, Sangue e Escuridão ainda é só nome (docs/classes-plano.md).
const VOCACOES := {
	"arcanista": {"nome": "Arcanista", "pilares": ["luz", "fogo", "vento"], "kit": "fogo", "saque": ["fogo", "vento"],
		"elementos": "Fogo, Lava, Vento, Raio e Luz", "cor": Color(1.0, 0.5, 0.15), "cor2": Color(0.62, 0.55, 1.0),
		"desc": "O maior dano do jogo: queima, atordoa e eletriza, e aumenta o dano do grupo todo. A Lança Solar e o voo são só dele.",
		"barra": ["fogo:1", "luz:1", "vento:1", "fogo:3", "fogo:4", "vento:2", "luz:3", "fogo:2"]},
	"druida": {"nome": "Druida", "pilares": ["luz", "natureza", "agua"], "kit": "terra", "saque": ["terra", "agua"],
		"elementos": "Água, Gelo, Natureza, Terra e Luz", "cor": Color(0.42, 0.85, 0.32), "cor2": Color(0.35, 0.72, 1.0),
		"desc": "O curandeiro: o único que cura e levanta os outros jogadores. Também congela, enraíza e prende. A Fenda e a Coruja das Neves são só dele.",
		"barra": ["agua:1", "luz:1", "natureza:1", "natureza:3", "agua:4", "natureza:2", "luz:3", "agua:2"]},
	"necromancer": {"nome": "Necromancer", "pilares": ["luz", "fogo"], "kit": "fogo", "saque": ["fogo"], "teste": true,
		"elementos": "Morte, Sangue e Escuridão", "cor": Color(0.62, 0.35, 1.0), "cor2": Color(0.75, 0.06, 0.14),
		"desc": "O mais resistente: o dobro de vida e os inimigos vêm para cima dele. Levanta os mortos e luta com um exército ao lado.",
		"barra": ["necro:osso", "necro:gole", "necro:mortos", "necro:chamado", "", "", "", ""],
		"so": ["necro:osso", "necro:gole", "necro:mortos", "necro:chamado", "necro:armadura", "necro:provocar", "necro:escudo", "necro:espinhos", "necro:garras", "necro:sangria",
			"necro:medo", "necro:lanca", "necro:magos", "necro:transfusao", "necro:corvos", "necro:casulo", "necro:praga", "necro:correntes",
			"necro:cranios", "necro:pacto", "necro:cegueira", "necro:costelas", "necro:manto", "necro:hemorragia", "necro:marca",
			"necro:muralha", "necro:mare", "necro:olho", "necro:fome", "necro:podridao", "necro:cemiterio", "necro:banquete", "necro:ceifa", "necro:procissao", "necro:noite", "prim:ascensao", "prim:dizimo",
			"prim:lua", "prim:exercito", "prim:avatar", "prim:coracao", "prim:eclipse", "prim:julgamento", "prim:dragao", "prim:fusao", "prim:trono", CATACLISMO]},
}
## Magias que saíram dos pilares e esperam o Necromancer (as invocações de elemento, de número 5, voltaram para os braços em 24/12/2026).
const DO_NECROMANCER := ["prim:ascensao", "prim:dizimo", "prim:lua", "prim:exercito", "prim:avatar", "prim:coracao", "prim:eclipse",
	"prim:julgamento", "prim:dragao", "prim:fusao", "prim:trono"]

## Ordem dos braços no HUD.
const ORDEM := ["luz", "fogo", "vento", "natureza", "agua"]

## Centro de todos os pilares: abre quando as 5 centrais estão liberadas.
const CATACLISMO := "prim:cata"
## A montaria do Druida: só dele, nem o Mago antigo tem.
const CORUJA := "prim:coruja"
## Montarias do nível 50 (world/montaria.gd): cada classe tem a sua.
const MONTARIAS := {"arcanista": "mont:lhama", "druida": "mont:tigre", "necromancer": "mont:cavalo"}

## Magias novas (ainda não existem no jogo; números a validar): id -> [nome, tipo, mana, recarga, base, por nível].
const NOVAS := {
	"prim:lanca": ["Lança Solar", "Fogo · linha", 160, 60.0, 60.0, 10.0],
	"prim:renasc": ["Renascimento Primordial", "Luz · grupo", 200, 180.0, 40.0, 8.0],
}


## Braços da espiral de uma classe.
static func ordem(vocacao: String) -> Array:
	return VOCACOES[vocacao].pilares if VOCACOES.has(vocacao) else ORDEM


## Esta classe pode usar esta magia? (o nível é conferido à parte)
static func permitida(id: String, vocacao: String) -> bool:
	if id.begins_with("mont:"):
		return str(MONTARIAS.get(vocacao, "")) == id
	if vocacao == "necromancer" or id.begins_with("necro:"):
		return vocacao == "necromancer" and (VOCACOES.necromancer.so as Array).has(id)
	if not VOCACOES.has(vocacao) or id == CATACLISMO:
		return id != CORUJA
	if DO_NECROMANCER.has(id):
		return false
	if id == CORUJA:
		return vocacao == "druida"
	var el := id.get_slice(":", 0)
	var pid := ""
	if el == "prim":
		for k in PILARES:
			if (PILARES[k].prim as Array).has(id) or str(PILARES[k].central) == id:
				pid = k
	else:
		if el == "fus":
			pid = id.get_slice("@", 1) if id.contains("@") else str(VOCACOES[vocacao].kit)
			if pid == "terra":
				pid = "natureza"
		else:
			pid = do_elemento(el)
	return (VOCACOES[vocacao].pilares as Array).has(pid)


## Primordiais do pilar que esta classe usa (sem a central).
static func prims(pilar: String, vocacao: String) -> Array:
	return (PILARES[pilar].prim as Array).filter(func(p): return permitida(str(p), vocacao))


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
