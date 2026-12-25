extends RefCounted
## Papiro e livros (docs/producao.md, seções 9 e 10): cultivo, pilão, prensa, montagem do livro
## e escrita dos encantamentos. A plantação fica no save do jogador:
##   {"canteiros": [[faixa, segundos de crescimento, adubo (0 a 2), estado, fases já sorteadas]], "visto": s}
## O plantio segue o molde do RuneScape: cresce em 4 fases e, no fim de cada uma, pode adoecer. Doente que não é curada até a fase
## seguinte morre; a pronta não adoece mais. Adubo protege e faz render; quem sabe mais colhe mais.
## As páginas escritas ficam no id do livro, depois do "~" (ver runas.gd).
## Sem class_name: quem usa faz preload.

const Aranhas := preload("res://scripts/game/aranhas.gd")
const Posses := preload("res://scripts/game/posses.gd")
const Relogio := preload("res://scripts/game/relogio.gd")
const Runas := preload("res://scripts/game/runas.gd")

const PILAO := "pilao"
const PENA := "pena_tinta"
const PRECO_PILAO := 60
const PRECO_PENA := 80
const MAX_AUSENTE := 12 * 3600  # com o jogo fechado cresce até 12 horas
const COLHEITA := 3             # papiros por canteiro, no mínimo
const SEMENTES := 2              # que cada planta colhida devolve
const FASES := 4
const DOENCA := [0.10, 0.04, 0.012]   # chance no fim de cada fase: sem adubo, adubo, adubo de cinza
const ADUBOS := ["", "adubo", "adubo_forte"]
const CURA_VALE := 12           # canteiros que um frasco de cura-planta trata
const SA := 0
const DOENTE := 1
const MORTA := 2
const PAPIROS_POR_FIBRAS := [3, 2]    # 3 papiros -> 2 fibras
const FIBRAS_POR_FOLHA := [2, 1]      # 2 fibras -> 1 folha
const FOLHAS_LIVRO := 8
const FOLHAS_PAGINA := 2
const Couro := preload("res://scripts/game/couro.gd")
const FORCA_PAGINA := 0.06
const MAX_IGUAIS := 2
## tipo de magia -> nome
const TIPOS := {"alvo": "Alvo único", "controle": "Controle", "escudo": "Escudo", "linha": "Cone ou linha",
	"invocacao": "Invocação", "area": "Área", "mistura_alvo": "Mistura · alvo único", "mistura_area": "Mistura · área",
	"luz": "Cura e bênção"}


static func faixa_do_conjunto(ordem: int) -> int:
	return Aranhas.faixa_do_conjunto(ordem)


static func nome(faixa: int) -> String:
	return Loot.nome("papiro_%d" % faixa)


# ------------------------------------------------------------ cultivo
static func cultivo(pl) -> int:
	return pl.nivel_de("cultivo")


## Canteiros de cada plantação: a área toda dela (6 x 6), desde o começo.
static func canteiros(_pl) -> int:
	return 36


## Segundos para crescer: 30 minutos (faixa 1) até 3 horas (faixa 450).
static func tempo_crescer(faixa: int) -> float:
	var i := maxi(0, Aranhas.FAIXAS.find(faixa))
	return lerpf(1800.0, 10800.0, float(i) / float(Aranhas.FAIXAS.size() - 1))


## A plantação `lugar`: 0 é a primeira da cidade; -1 a -3, as outras dela; 1 em diante, as que o jogador ergueu (construcoes.gd).
static func _plantio(pl, lugar := 0) -> Dictionary:
	var f: Dictionary = pl.plantio
	if lugar > 0:
		f = pl.plantio.extras[lugar - 1]
	elif lugar < 0:
		f = Aranhas.da_cidade(pl.plantio, lugar)
	if not f.has("canteiros"):
		f["canteiros"] = []
	return f


static func lugares(pl) -> Array:
	return Aranhas.lugares_de(pl.plantio)


static func atualizar(pl) -> void:
	var seg := Relogio.credito(_plantio(pl), "cultivo", MAX_AUSENTE) * float(pl.CidadeViva.pressa_fazenda())
	for i: int in lugares(pl):
		for c: Array in _plantio(pl, i).canteiros:
			crescer(c, maxf(0.0, seg), cultivo(pl))


## Passa o tempo num canteiro: a cada fase que termina, sorteia a doença; a doente que não foi curada morre.
static func crescer(c: Array, seg: float, nivel := 1) -> void:
	while c.size() < 5:      # plantado antes das fases existirem
		c.append(0)
	if int(c[3]) == MORTA:
		return
	var fim := tempo_crescer(int(c[0]))
	var vai := fim if Rules.craft_instantaneo else minf(float(c[1]) + seg, fim)
	while int(c[4]) < FASES and vai >= fim * float(int(c[4]) + 1) / FASES:
		c[4] = int(c[4]) + 1
		if Rules.craft_instantaneo:
			continue
		if int(c[3]) == DOENTE:
			c[3] = MORTA
			c[1] = fim * float(c[4]) / FASES
			return
		if int(c[4]) < FASES and randf() < doenca(int(c[2]), nivel, int(c[0])):
			c[3] = DOENTE
	c[1] = vai


## Chance de adoecer no fim de uma fase: cai até um terço com a experiência.
static func doenca(adubo: int, nivel: int, faixa: int) -> float:
	return float(DOENCA[clampi(adubo, 0, 2)]) * lerpf(1.0, 0.33, clampf(float(nivel - faixa) / 100.0, 0.0, 1.0))


static func pronta(c: Array) -> bool:
	return float(c[1]) >= tempo_crescer(int(c[0])) and (c.size() < 4 or int(c[3]) != MORTA)


## Quantos canteiros estão num estado (DOENTE, MORTA).
static func no_estado(pl, estado: int, lugar := 0) -> int:
	return _plantio(pl, lugar).canteiros.filter(func(c): return c.size() > 3 and int(c[3]) == estado).size()


## Quantos ainda podem receber este adubo.
static func sem_adubo(pl, qual: int, lugar := 0) -> int:
	return _plantio(pl, lugar).canteiros.filter(func(c): return not pronta(c) and (c.size() < 4 or (int(c[3]) != MORTA and int(c[2]) < qual))).size()


## Colheita de um canteiro: três "vidas", mais uma por grau de adubo; a cada papiro tirado, quem sabe mais tem mais chance de não gastar a vida.
static func rende(c: Array, nivel: int) -> int:
	var vidas := COLHEITA + (int(c[2]) if c.size() > 2 else 0)
	var salva := clampf(float(nivel - int(c[0])) * 0.004, 0.0, 0.4)
	var n := 0
	while vidas > 0 and n < 20:
		n += 1
		if randf() >= salva:
			vidas -= 1
	return n


static func adubar(pl, qual: int, lugar := 0) -> String:
	atualizar(pl)
	var id := str(ADUBOS[qual])
	var n := mini(sem_adubo(pl, qual, lugar), Posses.quantos(pl, id))
	if n <= 0:
		return "Nada para adubar agora." if sem_adubo(pl, qual, lugar) == 0 else "Falta: %s (Zaira vende)." % Loot.nome(id).to_lower()
	if not Posses.trocar(pl, 0, {id: n}, func():
		var resta := n
		for c: Array in _plantio(pl, lugar).canteiros:
			while c.size() < 5:
				c.append(0)
			if resta > 0 and not pronta(c) and int(c[3]) != MORTA and int(c[2]) < qual:
				c[2] = qual
				resta -= 1
		return true):
		return "Não deu para adubar."
	pl.ganhar_profissao("cultivo", "Cultivo", 2 * qual * n)
	pl.save()
	return "%d canteiro(s) adubado(s)." % n


static func curar(pl, lugar := 0) -> String:
	atualizar(pl)
	var n := no_estado(pl, DOENTE, lugar)
	if n == 0:
		return "Nenhuma planta doente."
	var frascos := mini(ceili(float(n) / CURA_VALE), Posses.quantos(pl, "cura_planta"))
	if frascos == 0:
		return "Falta: cura-planta (Zaira vende)."
	var cabe := frascos * CURA_VALE
	if not Posses.trocar(pl, 0, {"cura_planta": frascos}, func():
		var resta := cabe
		for c: Array in _plantio(pl, lugar).canteiros:
			if resta > 0 and c.size() > 3 and int(c[3]) == DOENTE:
				c[3] = SA
				resta -= 1
		return true):
		return "Não deu para curar."
	pl.save()
	return "%d planta(s) curada(s)." % mini(n, cabe)


## Arranca as mortas: viram adubo.
static func limpar(pl, lugar := 0) -> String:
	atualizar(pl)
	var f := _plantio(pl, lugar)
	var n := no_estado(pl, MORTA, lugar)
	if n == 0:
		return "Nenhuma planta morta."
	f.canteiros = f.canteiros.filter(func(c): return c.size() < 4 or int(c[3]) != MORTA)
	pl.add_loot("adubo", n)
	pl.save()
	return "%d planta(s) morta(s) viraram adubo." % n


## Canteiros prontos numa plantação (ou em todas).
static func prontos(pl, lugar := Aranhas.TODOS) -> int:
	var n := 0
	for i: int in lugares(pl) if lugar == Aranhas.TODOS else [lugar]:
		for c: Array in _plantio(pl, i).canteiros:
			if pronta(c):
				n += 1
	return n


## Cada planta tem o seu canteiro, o sexto número dela: colher uma não muda as outras de lugar. Põe o número em quem não tem.
static func arrumar(f: Dictionary) -> void:
	var usados := {}
	var sem := []
	for c: Array in f.canteiros:
		while c.size() < 5:
			c.append(0)
		if c.size() > 5 and not usados.has(int(c[5])):
			usados[int(c[5])] = true
		else:
			sem.append(c)
	var i := 0
	for c: Array in sem:
		while usados.has(i):
			i += 1
		usados[i] = true
		if c.size() > 5:
			c[5] = i
		else:
			c.append(i)


## Canteiros vazios, na ordem em que se enchem.
static func livres(pl, lugar := 0) -> Array:
	var f := _plantio(pl, lugar)
	arrumar(f)
	var usados: Array = f.canteiros.map(func(c): return int(c[5]))
	return range(canteiros(pl)).filter(func(i): return not usados.has(i)).slice(0, maxi(0, canteiros(pl) - usados.size()))


static func vagas_prontas(pl, lugar := 0) -> Array:
	var f := _plantio(pl, lugar)
	arrumar(f)
	return f.canteiros.filter(func(c): return pronta(c)).map(func(c): return int(c[5]))


## Por que não dá para plantar ("" = dá).
static func falta_plantar(pl, faixa: int, lugar := 0) -> String:
	if cultivo(pl) < faixa:
		return "Falta: cultivo nível %d." % faixa
	if livres(pl, lugar).is_empty():
		return "Todos os canteiros estão ocupados."
	if Posses.quantos(pl, "semente_%d" % faixa) < 1:
		return "Falta: semente de %s." % nome(faixa)
	return ""


## Uma semente num canteiro (game/lida.gd). Quem chama salva no fim.
static func plantar_em(pl, faixa: int, lugar: int, vaga: int) -> bool:
	if falta_plantar(pl, faixa, lugar) != "" or not livres(pl, lugar).has(vaga):
		return false
	var f := _plantio(pl, lugar)
	if not Posses.trocar(pl, 0, {"semente_%d" % faixa: 1}, func():
		f.canteiros.append([faixa, tempo_crescer(faixa) if Rules.craft_instantaneo else 0.0, 0, SA, FASES if Rules.craft_instantaneo else 0, vaga])
		return true):
		return false
	load("res://scripts/game/vila.gd").evento(pl, "planta", 1)
	pl.ganhar_profissao("cultivo", "Cultivo", maxi(1, (8 + faixa) / 2))
	return true


## Colhe um canteiro pronto: [papiros, sementes]. Cada planta colhida devolve sementes dela mesma para plantar o dobro.
static func colher_em(pl, lugar: int, vaga: int) -> Array:
	var f := _plantio(pl, lugar)
	arrumar(f)
	for c: Array in f.canteiros:
		if int(c[5]) != vaga or not pronta(c):
			continue
		var faixa := int(c[0])
		var n := rende(c, cultivo(pl))
		if not pl.add_loot("papiro_%d" % faixa, n):
			return [0, 0]
		f.canteiros.erase(c)
		var s := SEMENTES if pl.add_loot("semente_%d" % faixa, SEMENTES) else 0
		pl.ganhar_profissao("cultivo", "Cultivo", (8 + faixa) * n)
		return [n, s]
	return [0, 0]


## Planta até `quantos` canteiros de uma vez (o que houver de vaga e de semente).
static func plantar(pl, faixa: int, lugar := 0, vezes := 1) -> String:
	atualizar(pl)
	var f := _plantio(pl, lugar)
	var recusa := falta_plantar(pl, faixa, lugar)
	if recusa != "":
		return recusa
	var n := mini(vezes, mini(canteiros(pl) - f.canteiros.size(), Posses.quantos(pl, "semente_%d" % faixa)))
	if not Posses.trocar(pl, 0, {"semente_%d" % faixa: n}, func():
		for i in livres(pl, lugar).slice(0, n):
			f.canteiros.append([faixa, tempo_crescer(faixa) if Rules.craft_instantaneo else 0.0, 0, SA, FASES if Rules.craft_instantaneo else 0, i])
		return true):
		return "Falta: semente de %s." % nome(faixa)
	load("res://scripts/game/vila.gd").evento(pl, "planta", n)
	pl.ganhar_profissao("cultivo", "Cultivo", maxi(1, (8 + faixa) * n / 2))      # plantar também ensina
	return "Plantado: %s%s." % ["%d × " % n if n > 1 else "", nome(faixa)]


static func colher(pl, lugar := 0) -> String:
	atualizar(pl)
	var total := 0
	var sementes := 0
	for i: int in vagas_prontas(pl, lugar):
		var r := colher_em(pl, lugar, i)
		total += r[0]
		sementes += r[1]
	if total == 0:
		return "Nada pronto para colher." if prontos(pl, lugar) == 0 else "Sem espaço na mochila."
	pl.save()
	return "Você colheu %d papiros e %d sementes." % [total, sementes]


# ------------------------------------------------------------ pilão, prensa e livro
static func moer(pl, faixa: int, vezes: int) -> String:
	return _passo(pl, "papiro_%d" % faixa, "fibra_%d" % faixa, PAPIROS_POR_FIBRAS, vezes, faixa, PILAO, "do pilão (Borin vende)")


static func prensar(pl, faixa: int, vezes: int) -> String:
	return _passo(pl, "fibra_%d" % faixa, "folha_%d" % faixa, FIBRAS_POR_FOLHA, vezes, faixa, PILAO, "do pilão (Borin vende)")


static func _passo(pl, de: String, para: String, taxa: Array, vezes: int, faixa: int, ferramenta: String, onde: String) -> String:
	if not pl.ferramentas.has(ferramenta):
		return "Falta: precisa %s." % onde
	if pl.nivel_de("encadernacao") < faixa:
		return "Falta: encadernação nível %d." % faixa
	var n := mini(vezes, Posses.quantos(pl, de) / int(taxa[0]))
	if n <= 0:
		return "Falta: %d × %s." % [int(taxa[0]), Loot.nome(de)]
	if not Posses.trocar(pl, 0, {de: n * int(taxa[0])}, func(): return pl.add_loot(para, n * int(taxa[1]))):
		return "Sem espaço na mochila."
	pl.ganhar_profissao("encadernacao", "Encadernação", (8 + faixa) * n)
	pl.save()
	return "Você fez: %d × %s." % [n * int(taxa[1]), Loot.nome(para)]


static func falta_livro(pl, ordem: int) -> String:
	var nv: int = pl.Series.nivel_confeccao(ordem, "livro")
	if pl.nivel_de("encadernacao") < nv:
		return "encadernação nível %d" % nv
	var folha := "folha_%d" % faixa_do_conjunto(ordem)
	if Posses.quantos(pl, folha) < FOLHAS_LIVRO:
		return "%d × %s" % [FOLHAS_LIVRO, Loot.nome(folha)]
	var capa := Couro.curtido(faixa_do_conjunto(ordem))
	if Posses.quantos(pl, capa) < 1:
		return "1 × %s (curtume, na serraria do Tobias)" % Loot.nome(capa)
	return ""


static func montar(pl, ordem: int) -> String:
	var por_que := falta_livro(pl, ordem)
	if por_que != "":
		return "Falta: %s." % por_que
	var id: String = pl.peca_da_oficina(ordem, "livro")
	var faixa := faixa_do_conjunto(ordem)
	if not Posses.trocar(pl, 0, {"folha_%d" % faixa: FOLHAS_LIVRO, Couro.curtido(faixa): 1}, func(): return pl.give_item(Runas.unico(id))):
		return "Sem espaço na mochila."
	pl.ganhar_profissao("encadernacao", "Encadernação", load("res://scripts/game/profissoes.gd").xp_item((8 + faixa) * FOLHAS_LIVRO, pl.Series.nivel_confeccao(ordem, "livro")))
	pl.save()
	return "Você fez: %s." % ItemDB.get_item(id).display_name


# ------------------------------------------------------------ escrita
static func paginas_de(id: String) -> Array:
	var res := []
	for p: String in Runas.escritas_de(id):
		if TIPOS.has(p):
			res.append(p)
	return res


## Páginas que cabem: 1, mais uma a cada 100 níveis de Encadernação, até 4.
static func vagas(pl) -> int:
	return mini(4, 1 + pl.nivel_de("encadernacao") / 100)


static func eh_livro(id: String) -> bool:
	var p: Array = Runas.partes_de(Runas.base_de(id))
	return not p.is_empty() and p[2] == "livro"


static func falta_pagina(pl, id: String, tipo: String) -> String:
	if not eh_livro(id) or not TIPOS.has(tipo):
		return "isto não é um livro"
	if not pl.ferramentas.has(PENA):
		return "precisa de pena e tinta (Borin vende)"
	var folha := "folha_%d" % faixa_do_conjunto(Runas.ordem_do_item(id))
	if Posses.quantos(pl, folha) < FOLHAS_PAGINA:
		return "%d × %s" % [FOLHAS_PAGINA, Loot.nome(folha)]
	var atuais := paginas_de(id)
	if atuais.size() >= vagas(pl):
		return "sem vaga: encadernação nível %d abre outra página" % (vagas(pl) * 100)
	if atuais.count(tipo) >= MAX_IGUAIS:
		return "no máximo %d páginas do mesmo tipo" % MAX_IGUAIS
	return ""


static func escrever(pl, id: String, tipo: String) -> String:
	var por_que := falta_pagina(pl, id, tipo)
	if por_que != "" or not Posses.tem_item(pl, id):
		return "Não deu: %s." % (por_que if por_que != "" else "o livro não está mais com você")
	var novo := Runas.montar_id(Runas.base_de(id), Runas.runas_de(id), paginas_de(id) + [tipo])
	var it := ItemDB.get_item(novo)
	if it == null:
		return "Não deu para escrever neste livro."
	var faixa := faixa_do_conjunto(Runas.ordem_do_item(id))
	if not Posses.trocar(pl, 0, {"folha_%d" % faixa: FOLHAS_PAGINA}, func(): return Posses.trocar_item(pl, id, novo)):
		return "Não deu para escrever neste livro."
	pl.ganhar_profissao("encadernacao", "Encadernação", load("res://scripts/game/profissoes.gd").xp_item((8 + faixa) * FOLHAS_PAGINA * 2, pl.Series.nivel_confeccao(Runas.ordem_do_item(id), "livro")))
	pl.save()
	return "Escrito: %s." % TIPOS[tipo]


## Tipo de magia de uma magia do catálogo (Spells).
static func tipo_de(s: Dictionary) -> String:
	var id := str(s.get("id", ""))
	if id.begins_with("fus:"):
		return {3: "escudo", 5: "invocacao", 7: "mistura_alvo", 8: "mistura_area"}.get(int(s.get("tier", 0)), "")
	if (s.get("els", []) as Array).has("luz") or str(s.get("type", "")) == "heal":
		return "luz"
	match str(s.get("type", "")):
		"single", "chain": return "alvo"
		"cc": return "controle"
		"shield": return "escudo"
		"cone", "line": return "linha"
		"summon", "necro": return "invocacao"
		"area": return "area"
	return ""


## Multiplicador de força do livro que o jogador veste para um tipo de magia.
static func forca_tipo(pl, tipo: String) -> float:
	if pl == null or tipo == "" or pl.equipment == null:
		return 1.0
	var livro: EquipmentItem = pl.equipment.get_item(EquipSlot.Slot.OFF_HAND)
	if livro == null or not String(livro.id).contains("~"):
		return 1.0
	return 1.0 + FORCA_PAGINA * paginas_de(String(livro.id)).count(tipo)
