class_name HouseStore
## Casas compradas e o baú de casa. Vale para todos os personagens deste aparelho
## (o baú é a forma de passar itens, saque e ouro entre eles).

## Casas à venda: prédio -> [nome, preço, espaços do baú].
const CASAS := {
	"casa_10": ["Casa do Beco", 1500, 40],
	"casa_11": ["Casa do Poço", 3500, 70],
	"casa_13": ["Sobrado do Sul", 6000, 100],
}

static var _casas := {}


## Todas as casas à venda: as três de sempre mais as que o editor de mapas pôs à venda
## (predios.json: "venda": {"preco", "espacos"}, com o "nome" da casa).
static func casas() -> Dictionary:
	if _casas.is_empty():
		var lista = JSON.parse_string(FileAccess.get_file_as_string("res://data/predios.json"))
		_casas = casas_de(lista if lista is Array else [])
	return _casas


static func casas_de(predios: Array) -> Dictionary:
	var out := CASAS.duplicate(true)
	for b in predios:
		var v = b.get("venda")
		if v is Dictionary:
			var id := str(b.id)
			var antes: Array = out.get(id, ["Casa", 1000, 40])
			out[id] = [str(b.get("nome", antes[0])), int(v.get("preco", antes[1])), int(v.get("espacos", antes[2]))]
	return out


## [nome, preço, espaços] de uma casa, com o que o editor mudou.
static func dados(id: String) -> Array:
	var b: Array = casas()[id]
	var o = Ajustes.secao("casas").get(id, {})
	return [str(o.get("nome", b[0])), int(o.get("preco", b[1])), int(o.get("espacos", b[2]))]


static var arquivo := "user://arson_casa.cfg"
static var donas: Array = []
static var itens: Array = []
static var saque: Dictionary = {}
static var ouro := 0
## Bancada de joalheiro comprada (aparece nas casas próprias).
static var bancada := false
static var _lido := ""


static func carregar() -> void:
	if _lido == arquivo:
		return
	_lido = arquivo
	donas = []
	itens = []
	saque = {}
	ouro = 0
	bancada = false
	var c := ConfigFile.new()
	if c.load(arquivo) != OK:
		return
	if int(c.get_value("casa", "mundo", 1)) < Chars.MUNDO:
		# casas, baú e ouro guardado também recomeçam (cópia ao lado)
		if not FileAccess.file_exists(arquivo + ".antes_mundo2"):
			DirAccess.copy_absolute(arquivo, arquivo + ".antes_mundo2")
		salvar()
		return
	donas = Array(c.get_value("casa", "donas", []))
	itens = Array(c.get_value("casa", "itens", [])).map(func(x): return str(x))
	var s = c.get_value("casa", "saque", {})
	saque = s if s is Dictionary else {}
	ouro = maxi(0, int(c.get_value("casa", "ouro", 0)))
	bancada = bool(c.get_value("casa", "bancada", false))
	for id in itens:
		ItemDB.get_item(id)


static func salvar() -> void:
	var c := ConfigFile.new()
	c.set_value("casa", "mundo", Chars.MUNDO)
	c.set_value("casa", "donas", donas)
	c.set_value("casa", "itens", itens)
	c.set_value("casa", "saque", saque)
	c.set_value("casa", "ouro", ouro)
	c.set_value("casa", "bancada", bancada)
	c.save(arquivo)


static func tem(id: String) -> bool:
	carregar()
	return donas.has(id)


## Com uma casa comprada o baú não tem limite: o que não cabe na mochila vai para ele sozinho.
static func ilimitado() -> bool:
	carregar()
	return not donas.is_empty()


## Material que não coube na mochila vai para o baú. Devolve false se não há casa.
static func transbordar_saque(id: String, q: int) -> bool:
	if not ilimitado() or q <= 0:
		return false
	saque[id] = int(saque.get(id, 0)) + q
	salvar()
	return true


## Item que não coube na mochila vai para o baú. Devolve false se não há casa ou já tem um igual.
static func transbordar_item(id: String) -> bool:
	if not ilimitado() or itens.has(id):
		return false
	itens.append(id)
	salvar()
	return true


## Ao abrir uma bancada: os materiais de confecção do baú passam para a mochila (valem para a receita).
static func puxar_materiais(p: Player) -> void:
	if not ilimitado() or saque.is_empty():
		return
	var mexeu := false
	for id in saque.keys():
		if Loot.eh_confeccao(str(id)):
			p.loot[id] = int(p.loot.get(id, 0)) + int(saque[id])
			saque.erase(id)
			mexeu = true
	if mexeu:
		salvar()


## Ao fechar a bancada: o que passou do espaço da mochila volta para o baú.
static func devolver_excedente(p: Player) -> void:
	if not ilimitado():
		return
	var mexeu := false
	while p.usados() > p.espacos() and not p.loot.is_empty():
		var escolha := ""
		for id in p.loot.keys():
			if Loot.eh_confeccao(str(id)) and (escolha == "" or int(p.loot[id]) > int(p.loot[escolha])):
				escolha = str(id)
		if escolha == "":
			escolha = str(p.loot.keys()[0])
		saque[escolha] = int(saque.get(escolha, 0)) + int(p.loot[escolha])
		p.loot.erase(escolha)
		mexeu = true
	if mexeu:
		salvar()
		p.save()


## Espaços do baú: o da melhor casa comprada.
static func capacidade() -> int:
	var n := 0
	for id in donas:
		if casas().has(id):
			n = maxi(n, int(dados(id)[2]))
	return n


static func _pilhas(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(ceil(float(d[k]) / Loot.STACK))
	return n


static func usados() -> int:
	return itens.size() + _pilhas(saque)


## Todas as operações devolvem "" quando dão certo, ou a mensagem do motivo.
static func comprar(p: Player, id: String) -> String:
	carregar()
	if donas.has(id):
		return "Esta casa já é sua."
	var preco := int(dados(id)[1])
	if p.gold + ouro < preco:
		return "Faltam %d de ouro." % (preco - p.gold - ouro)
	var da_bolsa := mini(p.gold, preco)
	p.gold -= da_bolsa
	ouro -= preco - da_bolsa
	donas.append(id)
	salvar()
	p.save()
	return ""


## Casa do começo: presente do templo (quest de Lira). Vale só para a Casa do Beco.
const CASA_PRESENTE := "casa_10"


static func quest_casa_aceita(p: Player) -> bool:
	return p.ferramentas.has("quest_casa") and not p.ferramentas.has("quest_casa_ok")


static func receber_presente(p: Player, id: String) -> String:
	carregar()
	if id != CASA_PRESENTE or not quest_casa_aceita(p):
		return "Esta casa não é um presente para você."
	if not donas.has(id):
		donas.append(id)
		salvar()
	p.ferramentas.append("quest_casa_ok")
	p.casa = id
	p.save()
	return ""


static func guardar_item(p: Player, id: String) -> String:
	if not p.bag.has(id) or p.equipment.to_ids().values().has(id):
		return "Tire o item do corpo antes de guardar."
	if not ilimitado() and usados() >= capacidade():
		return "O baú está cheio."
	p.bag.erase(id)
	itens.append(id)
	salvar()
	p.save()
	return ""


static func pegar_item(p: Player, id: String) -> String:
	if not itens.has(id):
		return "Esse item não está no baú."
	if p.bag.has(id):
		return "Você já carrega um igual."
	if p.cheia():
		return "Sua mochila está cheia."
	itens.erase(id)
	p.bag.append(id)
	ItemDB.get_item(id)
	salvar()
	p.save()
	return ""


static func guardar_saque(p: Player, id: String) -> String:
	var q := int(p.loot.get(id, 0))
	if q <= 0:
		return "Você não tem mais disso."
	var novo := saque.duplicate()
	novo[id] = int(novo.get(id, 0)) + q
	if not ilimitado() and itens.size() + _pilhas(novo) > capacidade():
		return "O baú está cheio."
	saque = novo
	p.loot.erase(id)
	salvar()
	p.save()
	return ""


static func pegar_saque(p: Player, id: String) -> String:
	var q := int(saque.get(id, 0))
	if q <= 0:
		return "Isso não está no baú."
	var tem_q := int(p.loot.get(id, 0))
	var novas := int(ceil(float(tem_q + q) / Loot.STACK)) - int(ceil(float(tem_q) / Loot.STACK))
	if novas > 0 and p.usados() + novas > p.espacos():
		return "Sua mochila está cheia."
	# direto na bolsa: o que sai do baú não conta para missões de coleta
	p.loot[id] = tem_q + q
	saque.erase(id)
	salvar()
	p.save()
	return ""


## n positivo guarda ouro no baú; negativo tira.
static func mover_ouro(p: Player, n: int) -> void:
	var v := clampi(n, -ouro, p.gold)
	p.gold -= v
	ouro += v
	salvar()
	p.save()
