class_name HouseStore
## Casas compradas e o baú de casa. Vale para todos os personagens deste aparelho
## (o baú é a forma de passar itens, saque e ouro entre eles).

## Casas à venda: prédio -> [nome, preço, espaços do baú].
const CASAS := {
	"casa_10": ["Casa do Beco", 1500, 40],
	"casa_11": ["Casa do Poço", 3500, 70],
	"casa_13": ["Sobrado do Sul", 6000, 100],
}

## [nome, preço, espaços] de uma casa, com o que o editor mudou.
static func dados(id: String) -> Array:
	var b: Array = CASAS[id]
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


## Espaços do baú: o da melhor casa comprada.
static func capacidade() -> int:
	var n := 0
	for id in donas:
		if CASAS.has(id):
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


static func guardar_item(p: Player, id: String) -> String:
	if not p.bag.has(id) or p.equipment.to_ids().values().has(id):
		return "Tire o item do corpo antes de guardar."
	if usados() >= capacidade():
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
	if itens.size() + _pilhas(novo) > capacidade():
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
