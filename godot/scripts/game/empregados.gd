extends RefCounted
## Gente contratada na Casa dos Ofícios. A diária (8 horas de serviço) sai do ouro do baú de casa; o que cada um colhe
## ou faz vai para esse baú. Quem anda e trabalha no mundo é world/empregados_mundo.gd; aqui ficam as regras.
## Guardado em pl.fazenda.gente = {id: {"resta": segundos pagos, "carga": {material: quantos}, "parado": motivo}}.
## Sem class_name: quem usa faz preload.

const Livros := preload("res://scripts/game/livros.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Relogio := preload("res://scripts/game/relogio.gd")
const Rocha := preload("res://scripts/world/rocha.gd")
const Ferraria := preload("res://scripts/game/ferraria.gd")

const TURNO := 8.0 * 3600.0
const MAX_AUSENTE := 12 * 3600
const VOLTA := 600.0             # segundos de uma leva de trabalho (com o jogo fechado conta por levas)
const POR_VIAGEM := 6            # minérios numa viagem
const TORAS := 4                  # por viagem
const PEIXES := 5
const LINGOTES := 2               # por leva
const LOTE := 50                  # quanto o vendedor põe em cada anúncio
const LISTA := {
	"fazendeiro": {"nome": "Jonas, o Fazendeiro", "corpo": "trab_fazendeiro", "oficio": "Fazendeiro",
		"faz": "Colhe os papiros prontos, replanta com as sementes, arranca as plantas mortas e usa a cura do baú nas doentes."},
	"aranhas": {"nome": "Dália, a Criadora", "corpo": "trab_aranhas", "oficio": "Criadora de aranhas",
		"faz": "Passa pelos seus criadouros e recolhe as teias prontas."},
	"minerador": {"nome": "Gaspar, o Minerador", "corpo": "trab_minerador", "oficio": "Minerador",
		"faz": "Vai às pedras fora do portão leste e traz o melhor minério que o seu nível de mineração permite."},
	"cozinheiro": {"nome": "Fabrício, o Cozinheiro", "corpo": "trab_cozinheiro", "oficio": "Cozinheiro",
		"faz": "Cozinha na sua casa. Com duas carnes no baú faz um ensopado; sem carne, faz pão."},
	"pocoes": {"nome": "Silas, o Alquimista", "corpo": "trab_pocoes", "oficio": "Fazedor de poções",
		"faz": "Prepara na sua casa uma poção de vida e uma de mana por leva."},
	"estabulo": {"nome": "Luana, a Tratadora", "corpo": "trab_estabulo", "oficio": "Tratadora do estábulo",
		"faz": "Escova e alimenta as suas montarias no estábulo. Bem cuidadas, elas correm 10% mais."},
	"lenhador": {"nome": "Valter, o Mateiro", "corpo": "trab_lenhador", "oficio": "Lenhador",
		"faz": "Vai ao mato fora do portão leste e traz a melhor madeira que o seu nível de corte permite."},
	"pescador": {"nome": "Damião, o Pescador", "corpo": "trab_pescador", "oficio": "Pescador",
		"faz": "Pesca na beira do porto. O peixe depende do seu nível de pesca."},
	"ajudante": {"nome": "Otto, o Ajudante", "corpo": "trab_ajudante", "oficio": "Ajudante de ferreiro",
		"faz": "Leva o minério do baú à ferraria e volta com lingotes, até o seu nível de ferraria."},
	"vendedor": {"nome": "Ulisses, o Vendedor", "corpo": "trab_vendedor", "oficio": "Vendedor no leilão",
		"faz": "Anuncia no leilão, pelo dobro do preço de loja, os materiais que você marcar no baú. O ouro volta para o baú."},
	"guarda": {"nome": "Rodolfo, o Vigia", "corpo": "guarda", "oficio": "Guarda da casa",
		"faz": "Faz a ronda da sua casa, enfrenta os monstros e socorre você: ao morrer, perde metade da experiência que perderia."},
}


static func gente(pl) -> Dictionary:
	if not pl.fazenda.get("gente") is Dictionary:
		pl.fazenda["gente"] = {}
	return pl.fazenda.gente


static func contratado(pl, id: String) -> bool:
	return gente(pl).has(id)


## Está de serviço: contratado e com a diária em dia.
static func ativo(pl, id: String) -> bool:
	return contratado(pl, id) and float(gente(pl)[id].get("resta", 0.0)) > 0.0


static func metal(pl) -> String:
	var melhor := "cobre"
	var nv := 0
	for m: String in Rocha.metais():
		var d: Dictionary = Rocha.metais()[m]
		if int(d.nivel) <= pl.nivel_de("mineracao") and int(d.nivel) >= nv and Loot.DATA.has("min_" + m):
			nv = int(d.nivel)
			melhor = m
	return melhor


static func _melhor(lista: Array, prefixo: String, nivel: int) -> String:
	var melhor := ""
	var nv := 0
	for d: Dictionary in lista:
		if int(d.nivel) <= nivel and int(d.nivel) >= nv and Loot.DATA.has(prefixo + str(d.id)):
			nv = int(d.nivel)
			melhor = prefixo + str(d.id)
	return melhor


static func madeira(pl) -> String:
	return _melhor(Rocha.madeiras().values(), "tora_", maxi(1, pl.nivel_de("corte")))


## O peixe que dá no porto (até a carpa).
static func peixe(pl) -> String:
	var l = JSON.parse_string(FileAccess.get_file_as_string("res://data/peixes.json"))
	return _melhor((l if l is Array else []).slice(0, 3), "peixe_", maxi(1, pl.nivel_de("pesca")))


## O metal mais nobre que o baú tem para fundir ("" = nenhum).
static func a_fundir(pl) -> String:
	var melhor := ""
	var nv := 0
	for m: String in Rocha.metais():
		var d: Dictionary = Rocha.metais()[m]
		if int(d.nivel) <= maxi(1, pl.nivel_de("ferraria")) and int(d.nivel) >= nv and Loot.DATA.has("lingote_" + m) and int(HouseStore.saque.get("min_" + m, 0)) >= Ferraria.minerio_por_lingote(d):
			nv = int(d.nivel)
			melhor = m
	return melhor


static func fundir(pl) -> int:
	HouseStore.conferir()
	var n := 0
	for i in LINGOTES:
		var m := a_fundir(pl)
		if m == "":
			break
		var k := "min_" + m
		HouseStore.saque[k] = int(HouseStore.saque[k]) - Ferraria.minerio_por_lingote(Rocha.metais()[m])
		if int(HouseStore.saque[k]) <= 0:
			HouseStore.saque.erase(k)
		carregar(pl, "ajudante", "lingote_" + m, 1)
		n += 1
	return n


## Materiais que o dono mandou o vendedor anunciar.
static func a_venda(pl) -> Array:
	if not pl.fazenda.get("vender") is Array:
		pl.fazenda["vender"] = []
	return pl.fazenda.vender


static func marcar_venda(pl, mat: String) -> void:
	var l := a_venda(pl)
	if l.has(mat):
		l.erase(mat)
	else:
		l.append(mat)
	pl.save()


## Quanto custa um turno de 8 horas. Quem lida com coisa mais cara cobra mais.
static func diaria(pl, id: String) -> int:
	match id:
		"fazendeiro": return 200 + 12 * Livros.cultivo(pl)
		"aranhas": return 200 + 12 * Aranhas.criacao(pl)
		"minerador": return maxi(400, int(round(TURNO / VOLTA * POR_VIAGEM * Loot.preco("min_" + metal(pl)) * 0.04)) * 10)
		"cozinheiro": return 250
		"pocoes": return 600
		"lenhador": return maxi(300, int(round(TURNO / VOLTA * TORAS * Loot.preco(madeira(pl)) * 0.04)) * 10)
		"pescador": return maxi(300, int(round(TURNO / VOLTA * PEIXES * Loot.preco(peixe(pl)) * 0.04)) * 10)
		"ajudante", "vendedor": return 300
		"guarda": return 350
	return 150


static func contratar(pl, id: String) -> String:
	HouseStore.conferir()
	if HouseStore.donas.is_empty():
		return "Você precisa de uma casa: a diária sai do baú dela, e o trabalho volta para lá."
	if contratado(pl, id):
		return "Já trabalha para você."
	if HouseStore.ouro < diaria(pl, id):
		return "O baú de casa tem %d de ouro e a diária é %d. Guarde mais ouro lá." % [HouseStore.ouro, diaria(pl, id)]
	gente(pl)[id] = {"resta": 0.0, "carga": {}, "parado": ""}
	_pagar(pl, id)
	HouseStore.gravar_com(pl)
	return ""


static func dispensar(pl, id: String) -> void:
	if not contratado(pl, id):
		return
	entregar(pl, id)
	gente(pl).erase(id)
	pl.save()


static func _pagar(pl, id: String) -> bool:
	HouseStore.conferir()
	var g: Dictionary = gente(pl)[id]
	var custo := diaria(pl, id)
	if HouseStore.donas.is_empty() or HouseStore.ouro < custo:
		g["parado"] = "Parado: falta ouro no baú para a diária de %d." % custo
		return false
	HouseStore.ouro -= custo
	g["resta"] = float(g.get("resta", 0.0)) + TURNO
	g["parado"] = ""
	return true


## Conta o tempo. Com o jogo aberto quem trabalha é a pessoa no mundo; o tempo com ele fechado vira levas de uma vez.
static func atualizar(pl) -> void:
	var gs := gente(pl)
	if not pl.fazenda.get("gente_hora") is Dictionary:
		pl.fazenda["gente_hora"] = {}
	var seg := Relogio.credito(pl.fazenda.gente_hora, "gente", MAX_AUSENTE)
	if seg <= 0.0 or gs.is_empty():
		return
	var pagou := false
	for id: String in gs:
		if not LISTA.has(id):
			continue
		var g: Dictionary = gs[id]
		var falta := seg
		var feito := 0.0
		while falta > 0.0:
			if float(g.get("resta", 0.0)) <= 0.0:
				if not _pagar(pl, id):
					break
				pagou = true
			var u := minf(falta, float(g.resta))
			g.resta = float(g.resta) - u
			falta -= u
			feito += u
		if seg >= VOLTA and feito >= VOLTA:
			entregar(pl, id, false)
			for i in mini(int(feito / VOLTA), 72):
				if not leva(pl, id):
					break
			entregar(pl, id, false)
			pagou = true
	if pagou:
		HouseStore.gravar_com(pl)


## O que sai das mãos de quem trabalha entra na carga dele, não na mochila (player_p5.add_loot e ganhar_profissao olham isto).
static func por_conta(pl, id: String, faz: Callable):
	pl.set_meta("empregado", id)
	var r = faz.call()
	pl.remove_meta("empregado")
	return r


static func carregar(pl, id: String, mat: String, n: int) -> void:
	var c: Dictionary = gente(pl)[id].get("carga", {})
	c[mat] = int(c.get(mat, 0)) + n
	gente(pl)[id]["carga"] = c


static func carga(pl, id: String) -> int:
	var n := 0
	for k in gente(pl).get(id, {}).get("carga", {}).values():
		n += int(k)
	return n


## Põe a carga no baú. Devolve o texto do que entrou.
static func entregar(pl, id: String, grava := true) -> String:
	var c: Dictionary = gente(pl).get(id, {}).get("carga", {})
	if c.is_empty():
		return ""
	HouseStore.conferir()
	var txt := []
	for k: String in c:
		HouseStore.saque[k] = int(HouseStore.saque.get(k, 0)) + int(c[k])
		txt.append("%d %s" % [int(c[k]), Loot.nome(k)])
	gente(pl)[id]["carga"] = {}
	if grava:
		HouseStore.gravar_com(pl)
	return ", ".join(txt)


# ------------------------------------------------------------ o serviço de cada um
## Uma leva inteira de uma vez (jogo fechado). Falso = não havia o que fazer.
static func leva(pl, id: String) -> bool:
	match id:
		"fazendeiro":
			var fez := false
			for s: int in Livros.lugares(pl):
				for i: int in canteiros_a_cuidar(pl, s):
					fez = cuidar_canteiro(pl, s, i) or fez
			return fez
		"aranhas":
			var n := 0
			for s: int in Aranhas.lugares(pl):
				n += recolher(pl, s, 1 << 30)
			return n > 0
		"minerador": carregar(pl, id, "min_" + metal(pl), POR_VIAGEM)
		"cozinheiro": cozinhar(pl)
		"pocoes": preparar(pl)
		"lenhador": carregar(pl, id, madeira(pl), TORAS)
		"pescador": carregar(pl, id, peixe(pl), PEIXES)
		"ajudante":
			entregar(pl, id, false)
			return fundir(pl) > 0
		"vendedor", "guarda", "estabulo": return false
	return true


## Lugares da plantação que pedem alguma coisa: colher, arrancar a morta ou plantar no vazio.
static func canteiros_a_cuidar(pl, lugar: int) -> Array:
	Livros.atualizar(pl)
	Livros.arrumar(Livros._plantio(pl, lugar))
	var res: Array = Livros.vagas_prontas(pl, lugar)
	for c: Array in Livros._plantio(pl, lugar).canteiros:
		if int(c[3]) == Livros.MORTA:
			res.append(int(c[5]))
	if Livros.no_estado(pl, Livros.DOENTE, lugar) > 0:
		por_conta(pl, "fazendeiro", func(): return Livros.curar(pl, lugar))
	var sem := sementes(pl)
	if sem.x > 0:
		res.append_array(Livros.livres(pl, lugar).slice(0, sem.y))
	return res


## [nível, quantas] da melhor semente que pode ser plantada: as que ele traz e as do baú.
static func sementes(pl) -> Vector2i:
	var c: Dictionary = gente(pl).get("fazendeiro", {}).get("carga", {})
	var melhor := Vector2i.ZERO
	for d: Dictionary in [c, HouseStore.saque]:
		for k: String in d:
			if k.begins_with("semente_") and int(d[k]) > 0:
				var f := int(k.get_slice("_", 1))
				if f <= Livros.cultivo(pl) and f >= melhor.x:
					melhor = Vector2i(f, int(c.get(k, 0)) + int(HouseStore.saque.get(k, 0)))
	return melhor


static func cuidar_canteiro(pl, lugar: int, vaga: int) -> bool:
	var f: Dictionary = Livros._plantio(pl, lugar)
	var fez := false
	var faixa := 0
	for c: Array in f.canteiros:
		if int(c[5]) == vaga:
			faixa = int(c[0])
			if int(c[3]) == Livros.MORTA:
				f.canteiros.erase(c)
				carregar(pl, "fazendeiro", "adubo", 1)
				fez = true
			elif Livros.pronta(c):
				fez = int(por_conta(pl, "fazendeiro", func(): return Livros.colher_em(pl, lugar, vaga))[0]) > 0
			break
	if not Livros.livres(pl, lugar).has(vaga):
		return fez
	var s := sementes(pl)
	if faixa > 0 and _tem_semente(pl, faixa):      # replanta a mesma
		s.x = faixa
	if s.x > 0 and _gastar_semente(pl, s.x):
		f.canteiros.append([s.x, Livros.tempo_crescer(s.x) if Rules.craft_instantaneo else 0.0, 0, Livros.SA, Livros.FASES if Rules.craft_instantaneo else 0, vaga])
		fez = true
	return fez


static func _tem_semente(pl, faixa: int) -> bool:
	var k := "semente_%d" % faixa
	return int(gente(pl).fazendeiro.get("carga", {}).get(k, 0)) + int(HouseStore.saque.get(k, 0)) > 0


static func _gastar_semente(pl, faixa: int) -> bool:
	var k := "semente_%d" % faixa
	for d: Dictionary in [gente(pl).fazendeiro.get("carga", {}), HouseStore.saque]:
		if int(d.get(k, 0)) > 0:
			d[k] = int(d[k]) - 1
			if int(d[k]) <= 0:
				d.erase(k)
			return true
	return false


static func recolher(pl, lugar: int, quer: int) -> int:
	return int(por_conta(pl, "aranhas", func(): return Aranhas.colher_ate(pl, lugar, quer)))


static func cozinhar(pl) -> String:
	HouseStore.conferir()
	var prato := "pao"
	if int(HouseStore.saque.get("carne", 0)) >= 2:
		HouseStore.saque["carne"] = int(HouseStore.saque.carne) - 2
		if int(HouseStore.saque.carne) <= 0:
			HouseStore.saque.erase("carne")
		prato = "ensopado"
	carregar(pl, "cozinheiro", prato, 1)
	return prato


static func preparar(pl) -> void:
	carregar(pl, "pocoes", "pocao_vida", 1)
	carregar(pl, "pocoes", "pocao_mana", 1)
