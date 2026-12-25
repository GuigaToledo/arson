extends RefCounted
## A vida da cidade: encomendas do dia (mural), reputação, feira, e o que é de todos e mora no servidor
## (net/comuna.gd: correio, obras, guildas; net/eventos.gd: invasões e arena). Do personagem fica salvo só Player.cidade:
##   {"rep": pontos, "dia": n, "feitas": [0, 2], "feira": {"id": comprados}}
## Sem class_name: quem usa faz preload.

const Posses := preload("res://scripts/game/posses.gd")

const Aranhas := preload("res://scripts/game/aranhas.gd")
const RANKS := [[0, "Forasteiro"], [60, "Conhecido"], [200, "Vizinho"], [500, "Amigo da cidade"], [1200, "Benfeitor"], [2800, "Guardião"], [6000, "Lenda viva"]]
const DESCONTO := [0.0, 0.01, 0.02, 0.04, 0.06, 0.08, 0.10]
const POR_DIA := 3

## Resposta mais nova do servidor (comuna.gd resumo()); vazio = sem servidor.
static var geral := {}
static var _dif := 0             # relógio do servidor menos o daqui
static var _metais: Array = []
static var _madeiras: Array = []
static var _peixes: Array = []


static func dia() -> int:
	return int((Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60) / 86400.0)


static func agora() -> int:
	return int(Time.get_unix_time_from_system()) + _dif


static func receber(g: Dictionary) -> void:
	geral = g
	_dif = int(g.get("agora", 0)) - int(Time.get_unix_time_from_system())


# ------------------------------------------------------------ reputação
static func rep(pl) -> int:
	return int(pl.cidade.get("rep", 0))


static func rank(pl) -> int:
	var n := 0
	for i in RANKS.size():
		if rep(pl) >= int(RANKS[i][0]):
			n = i
	return n


static func ganhar_rep(pl, n: int) -> void:
	var antes := rank(pl)
	pl.cidade["rep"] = rep(pl) + n
	if rank(pl) > antes:
		CombatText.add(pl.global_position + Vector2(0, -170), "A cidade agora chama você de %s!" % RANKS[rank(pl)][1], Color(1, 0.86, 0.45), true)
	pl.save()


static func desconto(pl) -> float:
	return DESCONTO[rank(pl)] + (0.05 if obra_ativa("mercado") else 0.0)


static func com_desconto(pl, preco: int) -> int:
	return preco if preco <= 1 else maxi(1, int(round(preco * (1.0 - desconto(pl)))))


# ------------------------------------------------------------ bônus de todos
static func obra_ativa(id: String) -> bool:
	return int((geral.get("ativa", {}) as Dictionary).get(id, 0)) > agora()


static func nivel_guilda() -> int:
	return int((geral.get("guilda", {}) as Dictionary).get("nivel", 0))


static func xp_monstros() -> float:
	return 1.0 + (0.08 if obra_ativa("templo") else 0.0) + 0.01 * nivel_guilda()


static func xp_profissao() -> float:
	return 1.15 if obra_ativa("forja") else 1.0


static func pressa_fazenda() -> float:
	return 1.2 if obra_ativa("silo") else 1.0


# ------------------------------------------------------------ encomendas
static func _lista(arq: String) -> Array:
	var l = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % arq))
	return l if l is Array else []


static func _acertar_dia(pl) -> void:
	if int(pl.cidade.get("dia", -1)) != dia():
		pl.cidade["dia"] = dia()
		pl.cidade["feitas"] = []
		pl.cidade["feira"] = {}
		pl.cidade["lista"] = []


## O melhor que a pessoa já consegue tirar de uma lista [{id, nivel}] (às vezes um degrau abaixo).
static func _do_nivel(lista: Array, nivel: int, sorte: RandomNumberGenerator) -> Dictionary:
	var da: Array = lista.filter(func(m): return int(m.nivel) <= maxi(1, nivel))
	return da[maxi(0, da.size() - 1 - sorte.randi_range(0, 1))] if not da.is_empty() else {}


## As três encomendas de hoje deste personagem: [{quem, id, q, ouro, xp, prof, nome_prof, rep, feita}].
static func encomendas(pl) -> Array:
	_acertar_dia(pl)
	# sorteadas uma vez por dia e guardadas: subir de nível no meio do dia não troca o pedido
	var guardada = pl.cidade.get("lista")
	if guardada is Array and not guardada.is_empty():
		for i in guardada.size():
			guardada[i]["feita"] = (pl.cidade.feitas as Array).any(func(f): return int(f) == i)
		return guardada
	if _metais.is_empty():
		_metais = _lista("metais")
		_madeiras = _lista("madeiras")
		_peixes = _lista("peixes")
	var s := RandomNumberGenerator.new()
	s.seed = hash("%s|%d" % [Chars.nome, dia()])
	var faixas: Array = Aranhas.FAIXAS.map(func(f): return {"id": str(f), "nivel": f})
	var tipos := [["mineracao", "Mineração", "min_", _metais, 14, "Borin, o Ferreiro"], ["corte", "Corte", "tora_", _madeiras, 14, "Tobias, o Lenhador"],
		["cultivo", "Cultivo", "papiro_", faixas, 18, "Zaira, a Papeleira"], ["criacao", "Criação", "teia_", faixas, 8, "Joana, a Tecelã"],
		["caca", "Caça", "pelecrua_", faixas, 12, "Aveline, a Druida"], ["pesca", "Pesca", "peixe_", _peixes, 14, "Iara, a Peixeira"]]
	var ordem := [0, 1, 2, 3, 4, 5]
	for i in range(5, 0, -1):
		var j := s.randi_range(0, i)
		var x: int = ordem[i]
		ordem[i] = ordem[j]
		ordem[j] = x
	var out := []
	for i in POR_DIA:
		var t: Array = tipos[ordem[i]]
		var nv: int = pl.level if t[0] == "caca" else pl.nivel_de(t[0])
		var m := _do_nivel(t[3], nv, s)
		var id := "%s%s" % [t[2], str(m.id)]
		if not Loot.DATA.has(id):
			continue
		var q := int(t[4]) + s.randi_range(0, int(t[4]) / 2)
		var rende := (18 + int(m.nivel)) * q / 4
		out.append({"quem": t[5], "id": id, "q": q, "ouro": int(Loot.preco(id) * q * 3.0) + 20 + pl.level * 4, "xp": rende, "prof": "" if t[0] == "caca" else t[0], "nome_prof": t[1],
			"rep": 12 + i * 4, "feita": (pl.cidade.feitas as Array).any(func(f): return int(f) == i)})
	pl.cidade["lista"] = out
	return out


static func entregar(pl, i: int) -> String:
	var l := encomendas(pl)
	if i < 0 or i >= l.size() or l[i].feita:
		return "Essa encomenda já foi entregue."
	var e: Dictionary = l[i]
	if not Posses.trocar(pl, 0, {e.id: e.q}, func():
		pl.gold += int(e.ouro)
		pl.cidade.feitas.append(i)
		return true):
		return "Faltam %d de %s." % [int(e.q) - Posses.quantos(pl, e.id), Loot.nome(e.id)]
	if e.prof != "":
		pl.ganhar_profissao(e.prof, e.nome_prof, int(e.xp))
	else:
		pl.gain_xp(int(Rules.mon_xp(pl.level) * 4), 0, "Encomenda", 1, false)
	ganhar_rep(pl, int(e.rep))
	return "%s agradece: %d de ouro e +%d de reputação." % [str(e.quem).get_slice(",", 0), int(e.ouro), int(e.rep)]


# ------------------------------------------------------------ feira
## O que a Lívia e o Matias têm hoje: [{id, q, preco}]. Muda todo dia e é igual para todos do mesmo nível.
static func feira(pl) -> Array:
	_acertar_dia(pl)
	if _metais.is_empty():
		encomendas(pl)
	var s := RandomNumberGenerator.new()
	s.seed = hash("feira|%d" % dia())
	var faixas: Array = Aranhas.FAIXAS.map(func(f): return {"id": str(f), "nivel": f})
	var out := []
	for t in [["min_", _metais, 20], ["tora_", _madeiras, 20], ["semente_", faixas, 36], ["papiro_", faixas, 18], ["teia_", faixas, 10], ["curtido_", faixas, 10], ["lingote_", _metais, 6]]:
		var m := _do_nivel(t[1], pl.level, s)
		var id := "%s%s" % [t[0], str(m.get("id", ""))]
		if Loot.DATA.has(id) and s.randf() < 0.8:
			out.append({"id": id, "q": int(t[2]), "preco": maxi(2, int(Loot.preco(id) * s.randf_range(1.8, 2.6)))})
	var gemas := ["gema_quartzo", "gema_ametista", "gema_topazio", "gema_safira", "gema_esmeralda"]
	var g: String = gemas[mini(gemas.size() - 1, int(pl.level / 70.0) + s.randi_range(0, 1))]
	out.append({"id": g, "q": 2, "preco": int(Loot.preco(g) * 2.2)})
	return out


static func comprar_na_feira(pl, i: int, n: int) -> String:
	var l := feira(pl)
	if i < 0 or i >= l.size():
		return ""
	var f: Dictionary = pl.cidade.feira
	n = mini(n, int(l[i].q) - int(f.get(l[i].id, 0)))
	if n <= 0:
		return "Isso acabou por hoje. Amanhã tem mais."
	var custo := com_desconto(pl, int(l[i].preco)) * n
	if Posses.ouro(pl) < custo:
		return "Isso custa %d de ouro, e você tem %d." % [custo, Posses.ouro(pl)]
	if not Posses.trocar(pl, custo, {}, func(): return pl.add_loot(l[i].id, n)):
		return "Sua mochila está cheia."
	f[l[i].id] = int(f.get(l[i].id, 0)) + n
	pl.save()
	return "Comprou %d × %s." % [n, Loot.nome(l[i].id)]


# ------------------------------------------------------------ prêmios de invasão e arena (vindos do servidor)
static func premio_invasao(pl, ondas: int, nivel: int) -> String:
	var m := 1.5 if obra_ativa("muralha") else 1.0
	var ouro := int((40 + nivel * 12) * ondas * m)
	pl.gold += ouro
	pl.gain_xp(int(Rules.mon_xp(pl.level) * 6 * ondas * m), 0, "Invasão", 1, false)
	ganhar_rep(pl, int(15 * ondas * m))
	return "A cidade agradece: %d de ouro e +%d de reputação." % [ouro, int(15 * ondas * m)]


static func premio_arena(pl, ondas: int) -> String:
	if ondas <= 0:
		return "Nenhuma onda vencida desta vez."
	var melhor := int(pl.cidade.get("arena", 0))
	var ouro: int = (15 + pl.level * 3) * ondas
	pl.gold += ouro
	pl.gain_xp(int(Rules.mon_xp(pl.level) * ondas), 0, "Arena", 1, false)
	if ondas > melhor:
		pl.cidade["arena"] = ondas
	ganhar_rep(pl, mini(20, ondas))
	return "%d onda(s) vencida(s)%s. Prêmio: %d de ouro." % [ondas, ": sua melhor marca!" if ondas > melhor else "", ouro]
