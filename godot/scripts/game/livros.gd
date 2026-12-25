extends RefCounted
## Papiro e livros (docs/producao.md, seções 9 e 10): cultivo, pilão, prensa, montagem do livro
## e escrita dos encantamentos. A plantação fica no save do jogador:
##   {"canteiros": [[faixa, segundos de crescimento]], "visto": s}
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
const COLHEITA := 3             # papiros por canteiro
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
			var fim := tempo_crescer(int(c[0]))
			c[1] = fim if Rules.craft_instantaneo else minf(float(c[1]) + maxf(0.0, seg), fim)


## Canteiros prontos numa plantação (ou em todas).
static func prontos(pl, lugar := Aranhas.TODOS) -> int:
	var n := 0
	for i: int in lugares(pl) if lugar == Aranhas.TODOS else [lugar]:
		for c: Array in _plantio(pl, i).canteiros:
			if float(c[1]) >= tempo_crescer(int(c[0])):
				n += 1
	return n


## Planta até `quantos` canteiros de uma vez (o que houver de vaga e de semente).
static func plantar(pl, faixa: int, lugar := 0, vezes := 1) -> String:
	atualizar(pl)
	var f := _plantio(pl, lugar)
	if cultivo(pl) < faixa:
		return "Falta: cultivo nível %d." % faixa
	if f.canteiros.size() >= canteiros(pl):
		return "Todos os canteiros estão ocupados."
	if Posses.quantos(pl, "semente_%d" % faixa) < 1:
		return "Falta: semente de %s." % nome(faixa)
	var n := mini(vezes, mini(canteiros(pl) - f.canteiros.size(), Posses.quantos(pl, "semente_%d" % faixa)))
	if not Posses.trocar(pl, 0, {"semente_%d" % faixa: n}, func():
		for i in n:
			f.canteiros.append([faixa, tempo_crescer(faixa) if Rules.craft_instantaneo else 0.0])
		return true):
		return "Falta: semente de %s." % nome(faixa)
	return "Plantado: %s%s." % ["%d × " % n if n > 1 else "", nome(faixa)]


static func colher(pl, lugar := 0) -> String:
	atualizar(pl)
	var f := _plantio(pl, lugar)
	var total := 0
	var xp := 0
	var resta := []
	for c: Array in f.canteiros:
		var faixa := int(c[0])
		if float(c[1]) >= tempo_crescer(faixa) and pl.add_loot("papiro_%d" % faixa, COLHEITA):
			total += COLHEITA
			xp += (8 + faixa) * COLHEITA
		else:
			resta.append(c)
	if total == 0:
		return "Nada pronto para colher." if prontos(pl, lugar) == 0 else "Sem espaço na mochila."
	f.canteiros = resta
	pl.ganhar_profissao("cultivo", "Cultivo", xp)
	pl.save()
	return "Você colheu %d papiros." % total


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
