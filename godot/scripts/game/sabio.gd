class_name Sabio
extends RefCounted
## Grande Sábio (evolução da Automação): textos de análise, avisos e guia. Só lê dados do jogo; quem lança
## magia continua sendo o jogador (mana, recarga e alcance valem igual: ver player_p4/_p5).

## Estágio pelo nível: mais brilho no painel e novas funções (1 Desperto ... 5 Onisciente).
static func estagio(nivel: int) -> int:
	if nivel >= 100:
		return 5
	if nivel >= 60:
		return 4
	if nivel >= 30:
		return 3
	if nivel >= 10:
		return 2
	return 1


static func _nome_el(e: String) -> String:
	return str(Spellbook.ELEMENTS[e].nome) if Spellbook.ELEMENTS.has(e) else e.capitalize()


static func _lista(a: Array) -> String:
	var r := []
	for e in a:
		r.append(_nome_el(str(e)))
	return ", ".join(r) if not r.is_empty() else "nenhuma"


## Ameaça de um monstro (para escolher o alvo do controle e o aviso de perigo).
static func ameaca(m) -> float:
	var info: Dictionary = m.info
	var v := float(m.level) * (float(info.get("atk", 5.0)) + 4.0)
	if bool(m.boss):
		v *= 3.0
	return v


static func perigo(m, nivel_jogador: int) -> String:
	var d := int(m.level) - nivel_jogador
	if bool(m.boss) or d >= 6:
		return "mortal"
	if d >= 3:
		return "alto"
	if d >= -2:
		return "médio"
	return "baixo"


## 《Análise》 do monstro. Quanto maior o estágio, mais campos aparecem.
static func analise(m, nivel_jogador: int) -> String:
	var info: Dictionary = m.info
	var est := estagio(nivel_jogador)
	var t := "%s, nível %d. Vida %d/%d." % [str(m.display_name), int(m.level), int(m.hp), int(m.max_hp)]
	var el := str(info.get("el", ""))
	t += " Elemento: %s." % (_nome_el(el) if el != "" else "nenhum")
	if est >= 2:
		t += " Fraco a: %s. Resiste a: %s." % [_lista(info.get("fraco", [])), _lista(info.get("resiste", []))]
	if est >= 3:
		t += " Perigo: %s." % perigo(m, nivel_jogador)
	return t


## Respostas do guia (0 = o que faço agora, 1 = como fico mais forte, 2 = onde acho o monstro).
static func guia(pl, i: int) -> String:
	match i:
		0:
			if not pl.task.is_empty():
				if Quests.completa(pl.task):
					return "Sua missão está cumprida. Volte até Elyra para receber a recompensa."
				var reg := _regiao_de(str(pl.task.get("type", "")))
				return "%s%s" % [Quests.hud(pl.task), (" Procure em %s." % reg) if reg != "" else ""]
			return "Você está sem missão. Fale com Elyra na guilda para pegar a próxima."
		1:
			var cand := _monstros_do_nivel(pl.level)
			var t := "Treine sua magia até a mana acabar e ganhe nível enfrentando criaturas do seu tamanho."
			if not cand.is_empty():
				t += " Boas opções agora: %s." % ", ".join(cand.slice(0, 3))
			if pl.level >= 10:
				t += " Confira também os equipamentos novos na ferraria."
			return t
		2:
			var tipo := str(pl.task.get("type", "")) if not pl.task.is_empty() else ""
			if tipo == "" and pl._alive_foe():
				tipo = str(pl.foe.mtype)
			if tipo == "":
				var cand2 := _monstros_do_nivel(pl.level)
				return ("Diga qual criatura procura: aceite uma missão ou mire nela. Para o seu nível: %s." % ", ".join(cand2.slice(0, 3))) if not cand2.is_empty() else "Mire na criatura ou aceite uma missão para eu procurar."
			var r := _regiao_de(tipo)
			return "%s vive em %s." % [Quests.nome_monstro(tipo), r if r != "" else "um lugar que ainda não mapeei"]
	return ""


static func _regiao_de(tipo: String) -> String:
	return str(Monster.TYPES[tipo].get("regiao", "")) if Monster.TYPES.has(tipo) else ""


## Nomes de monstros comuns perto do nível (do mais próximo para o mais distante).
static func _monstros_do_nivel(nivel: int) -> Array:
	var cand := []
	for k in Monster.TYPES:
		var d: Dictionary = Monster.TYPES[k]
		if bool(d.get("dummy", false)) or str(d.get("categoria", "comum")) != "comum":
			continue
		var dn := absi(int(d.get("nivel", 1)) - nivel)
		if dn <= 4:
			cand.append([dn, "%s (%s)" % [str(d.name), str(d.get("regiao", "?"))]])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	return cand.map(func(x): return x[1])
