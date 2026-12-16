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
const PASSOS := 6


static func tem(p, flag: String) -> bool:
	return p.ferramentas.has(flag)


## Peças do conjunto 1 (níveis 1 a 10) que o personagem tem: mochila, corpo e baú.
static func pecas_do_set(p) -> Array:
	var ids: Array = Array(p.bag)
	ids.append_array(p.equipment.to_ids().values())
	HouseStore.carregar()
	ids.append_array(HouseStore.itens)
	var achadas := {}
	for raw in ids:
		var s := str(raw).get_slice("~", 0)
		var peca := ""
		if s.begins_with("serie.1."):
			peca = s.get_slice(".", 3)
		elif s.begins_with("anel.1#"):
			peca = "anel"
		elif s.begins_with("amu.1#"):
			peca = "amuleto"
		if peca == "":
			continue
		achadas[IGUAL.get(peca, peca)] = true
	return achadas.keys()


static func fazenda_pronta(p) -> bool:
	var f: Dictionary = p.fazenda
	var pl: Dictionary = p.plantio
	return not Array(f.get("aranhas", [])).is_empty() and not Array(f.get("colmeias", [])).is_empty() and not Array(pl.get("canteiros", [])).is_empty()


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


## Linha do HUD ("" = nenhuma missão).
static func texto(p) -> String:
	match passo(p):
		0:
			return "Casa: vá até a Casa do Beco e receba as chaves" if tem(p, "quest_casa") else "Fale com Lira, no templo"
		1:
			return "Ferramentas: fale com Borin, o Ferreiro"
		2:
			return "Aulas grátis (%d/3): Zaira, Corvin e Aveline" % aulas_feitas(p)
		3:
			return "Conjunto nível 1 a 10 (%d/%d peças): minere, funda, forje, teça e escreva" % [pecas_do_set(p).size(), PECAS_SET.size()]
		4:
			return "Fazenda: uma aranha no criadouro, uma colmeia e papiro plantado"
		5:
			return "Guilda: fale com Elyra, pegue a missão de Chefe (mochila) e cace monstros"
	return ""


## Nome (começa com) do NPC a quem ir agora ("" = nenhum NPC).
static func npc_alvo(p) -> String:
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
