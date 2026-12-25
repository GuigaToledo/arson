extends RefCounted
## Quest inicial em sequência (sem class_name; use load()). Cada passo é conferido pelo estado
## do personagem, sem contador próprio. Marcas em player.ferramentas: quest_casa, quest_casa_ok,
## tut_ferr (ferramentas recebidas) e tut_ok (tutorial concluído).

const FERRAMENTAS := ["machado", "picareta", "martelo", "kit_joalheiro", "pilao", "pena_tinta", "tesoura", "laco"]
const AULAS := ["aula_papel", "aula_escrita", "aula_uniao"]
## quem ensina cada aula (nome começa com)
const PROFESSORES := {"aula_papel": "Zaira", "aula_escrita": "Corvin", "aula_uniao": "Aveline"}
const PECAS_SET := ["cabeca", "peito", "maos", "pernas", "pes", "capa", "cajado", "livro", "anel", "amuleto"]
const IGUAL := {"capuz": "cabeca", "manto": "peito", "luvas": "maos", "calca": "pernas", "sandalias": "pes", "amu": "amuleto"}
const RECOMPENSA := 500
static var _vila: GDScript = load("res://scripts/game/vila.gd")
const PASSOS := 6


static func tem(p, flag: String) -> bool:
	return p.ferramentas.has(flag)


## Peças do conjunto 1 (níveis 1 a 10) que o personagem tem: mochila, corpo e baú.
## Não copia a mochila: o HUD chama isto o tempo todo, e uma mochila inchada travava o quadro.
static func pecas_do_set(p) -> Array:
	var achadas := {}
	_marcar_pecas(achadas, p.bag)
	if achadas.size() < PECAS_SET.size() and p.equipment != null:
		_marcar_pecas(achadas, p.equipment.to_ids().values())
	if achadas.size() < PECAS_SET.size():
		HouseStore.carregar()
		_marcar_pecas(achadas, HouseStore.itens)
	return achadas.keys()


static func _marcar_pecas(achadas: Dictionary, lista: Array) -> void:
	for raw in lista:
		if achadas.size() >= PECAS_SET.size():
			return
		var s := str(raw).get_slice("~", 0)
		var peca := ""
		if s.begins_with("classe.1."):
			peca = {"arma": "cajado", "secundaria": "livro"}.get(s.get_slice(".", 3), s.get_slice(".", 3))
			if not PECAS_SET.has(peca):
				continue
		elif s.begins_with("serie.1."):
			peca = s.get_slice("#", 0).get_slice(".", 3)  # o cajado vem como "cajado#0.4.5" (variante)
		elif s.begins_with("anel.1#"):
			peca = "anel"
		elif s.begins_with("amu.1#"):
			peca = "amuleto"
		if peca == "":
			continue
		achadas[IGUAL.get(peca, peca)] = true


static func fazenda_pronta(p) -> bool:
	return fazenda_contagem(p) == [1, 1, 1]


static func aulas_feitas(p) -> int:
	return AULAS.filter(func(a): return tem(p, a)).size()


## Passo atual (0 a 5); PASSOS = tudo feito.
static func passo(p) -> int:
	if tem(p, "tut_ok"):
		return PASSOS
	if not tem(p, "quest_casa_ok"):
		return 0
	if not tem(p, "tut_ferr"):
		return 1
	if aulas_feitas(p) < AULAS.size():
		return 2
	if not tem(p, "tut_set") and pecas_do_set(p).size() < PECAS_SET.size():
		return 3
	if not tem(p, "tut_faz") and not fazenda_pronta(p):
		return 4
	if p.mochila_missao.is_empty() and p.mochila < 1:
		return 5
	return PASSOS


const NOME_PECA := {"cabeca": "cabeça", "peito": "peito", "maos": "mãos", "pernas": "pernas", "pes": "pés", "capa": "capa",
	"cajado": "cajado", "livro": "livro", "anel": "anel", "amuleto": "amuleto"}
## Onde cada peça se faz (a dica do que fazer agora).
const ONDE_PECA := {
	"cabeca": "forja do Borin (lingotes de cobre) ou tecelagem", "peito": "forja do Borin (lingotes de cobre) ou tecelagem",
	"maos": "forja do Borin (lingotes de cobre) ou tecelagem", "pernas": "forja do Borin (lingotes de cobre) ou tecelagem",
	"pes": "forja do Borin (lingotes de cobre) ou tecelagem", "capa": "mesa de corte da tecelagem (pano de teia de aranha)",
	"cajado": "serraria do Tobias + foco da joalheria + junção da Aveline", "livro": "papel da Zaira + couro (pele de bicho no curtume da serraria)",
	"anel": "joalheria da ferraria (2 lingotes de cobre + gema)", "amuleto": "joalheria da ferraria (2 lingotes de cobre + gema)",
}


static func ferramentas_tem(p) -> int:
	return FERRAMENTAS.filter(func(f): return tem(p, f)).size()


## Peças do conjunto 1 que ainda faltam (chaves de PECAS_SET).
static func pecas_faltando(p) -> Array:
	var tem_ := pecas_do_set(p)
	return PECAS_SET.filter(func(k): return not tem_.has(k))


## [aranhas, colmeias, canteiros] (0 ou 1 de cada) somando os 4 lugares da cidade e os que o jogador ergueu.
static func fazenda_contagem(p) -> Array:
	var tem_em := func(dado: Dictionary, chave: String) -> int:
		var todos: Array = [dado] + Array(dado.get("cidade", [])) + Array(dado.get("extras", []))
		return 1 if todos.any(func(d): return d is Dictionary and not Array(d.get(chave, [])).is_empty()) else 0
	return [tem_em.call(p.fazenda, "aranhas"), tem_em.call(p.fazenda, "colmeias"), tem_em.call(p.plantio, "canteiros")]


## A missão está em andamento (aceita e ainda não concluída)?
static func ativa(p) -> bool:
	if _vila.ativa(p):
		return true
	return tem(p, "quest_casa") and not tem(p, "tut_ok")


## As aulas só abrem na etapa delas (ou depois, ou para quem nunca fez a missão).
static func aula_liberada(p) -> bool:
	if _vila.ativa(p):
		return true
	return not ativa(p) or passo(p) >= 2


## Texto do HUD: título da etapa com contador e, na linha de baixo, o que falta ("" = nenhuma missão).
static func texto(p) -> String:
	if _vila.ativa(p):
		return _vila.texto(p)
	var n := passo(p)
	var cab := "Etapa %d/%d · " % [n + 1, PASSOS]
	match n:
		0:
			if not tem(p, "quest_casa"):
				return cab + "Fale com Lira, no templo\nEla te leva até a sua primeira casa"
			return cab + "Casa do Beco (0/1)\nEntre na casa e toque no baú para receber as chaves"
		1:
			return cab + "Ferramentas (%d/%d)\nFale com Borin, o Ferreiro, na ferraria" % [ferramentas_tem(p), FERRAMENTAS.size()]
		2:
			var quem: Array = []
			for a: String in AULAS:
				if not tem(p, a):
					quem.append(str(PROFESSORES[a]))
			return cab + "Aulas grátis (%d/%d)\nFalta falar com: %s" % [aulas_feitas(p), AULAS.size(), ", ".join(quem)]
		3:
			var falta_: Array = pecas_faltando(p)
			var nomes: Array = falta_.map(func(k): return NOME_PECA[k])
			return cab + "Conjunto nível 1 a 10 (%d/%d peças)\nFalta: %s\nPróxima: %s" % [PECAS_SET.size() - falta_.size(), PECAS_SET.size(), ", ".join(nomes), ONDE_PECA[falta_[0]]]
		4:
			var c := fazenda_contagem(p)
			return cab + "Fazenda (%d/3)\nAranha no criadouro %d/1 · Colmeia %d/1 · Papiro plantado %d/1" % [c[0] + c[1] + c[2], c[0], c[1], c[2]]
		5:
			var nv: int = int(p.Mochilas.missao(1).nivel)
			if p.level < nv:
				return cab + "Guilda · nível %d/%d\nPeça missões de caça à Elyra e cace monstros até o nível %d; depois ela dá a missão de Chefe (mochila)" % [p.level, nv, nv]
			return cab + "Missão de Chefe (0/1)\nFale com Elyra e toque em Missão de Chefe"
	return ""


## Nome (começa com) do NPC a quem ir agora ("" = nenhum NPC).
static func npc_alvo(p) -> String:
	if _vila.ativa(p):
		return str(_vila.passo(p).get("quem", ""))
	match passo(p):
		0:
			return "" if tem(p, "quest_casa") else "Lira"
		1:
			return "Borin"
		2:
			for a: String in AULAS:
				if not tem(p, a):
					return PROFESSORES[a]
		3:
			return "Borin"
		4:
			return "Zaira"
		5:
			return "Elyra"
	return ""


static func dar_ferramentas(p) -> void:
	for f: String in FERRAMENTAS:
		if not p.ferramentas.has(f):
			p.ferramentas.append(f)
	if not p.ferramentas.has("tut_ferr"):
		p.ferramentas.append("tut_ferr")
	p.save()


## Chamado pelo HUD: fecha o tutorial uma vez, com o prêmio.
static func conferir(p) -> void:
	if _vila.ativa(p):
		return
	# o que já foi feito não se perde se o item for vendido ou o papiro colhido
	if passo(p) == 4 and not tem(p, "tut_set"):
		p.ferramentas.append("tut_set")
	if passo(p) == 5 and not tem(p, "tut_faz"):
		p.ferramentas.append("tut_faz")
	if passo(p) == PASSOS and not tem(p, "tut_ok") and tem(p, "quest_casa_ok"):
		p.ferramentas.append("tut_ok")
		p.gold += RECOMPENSA
		p.save()
		CombatText.add(p.global_position + Vector2(0, -150), "Treinamento concluído! +%d de ouro" % RECOMPENSA, Color(1, 0.9, 0.5), true)
