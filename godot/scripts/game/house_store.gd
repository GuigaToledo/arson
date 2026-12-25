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
## Segurança entre os dois arquivos (ver gravar_com): número da última troca, marca deste baú,
## o que está gravado no disco e a impressão do arquivo.
static var troca := 0
static var selo := ""
static var _disco := {}
static var _marca := ""
## Maior que zero: uma troca está no meio (game/posses.gd); a gravação espera ela terminar.
static var segura := 0


static func carregar() -> void:
	if _lido == arquivo:
		return
	_lido = arquivo
	donas = []
	itens = []
	saque = {}
	ouro = 0
	bancada = false
	troca = 0
	selo = ""
	var c := ConfigFile.new()
	if c.load(arquivo) != OK:
		_fotografar()
		_honrar_recibo()
		return
	if int(c.get_value("casa", "mundo", 1)) < Chars.MUNDO:
		# casas, baú e ouro guardado também recomeçam (cópia ao lado)
		if not FileAccess.file_exists(arquivo + ".antes_mundo2"):
			DirAccess.copy_absolute(arquivo, arquivo + ".antes_mundo2")
		salvar()
		return
	_do_arquivo(c)
	_fotografar()
	_honrar_recibo()


static func _do_arquivo(c: ConfigFile) -> void:
	var s = c.get_value("casa", "saque", {})
	_por_estado({"donas": c.get_value("casa", "donas", []), "itens": c.get_value("casa", "itens", []), "saque": s if s is Dictionary else {},
		"ouro": c.get_value("casa", "ouro", 0), "bancada": c.get_value("casa", "bancada", false)})
	troca = int(c.get_value("casa", "troca", 0))
	selo = str(c.get_value("casa", "selo", ""))


static func _estado() -> Dictionary:
	return {"donas": donas.duplicate(), "itens": itens.duplicate(), "saque": saque.duplicate(), "ouro": ouro, "bancada": bancada}


static func _por_estado(e: Dictionary) -> void:
	donas = Array(e.get("donas", [])).duplicate()
	itens = Array(e.get("itens", [])).map(func(x): return str(x))
	saque = Dictionary(e.get("saque", {})).duplicate()
	ouro = maxi(0, int(e.get("ouro", 0)))
	bancada = bool(e.get("bancada", false))
	for id in itens:
		ItemDB.get_item(id)


static func _fotografar() -> void:
	_disco = _estado()
	_marca = FileAccess.get_md5(arquivo) if FileAccess.file_exists(arquivo) else ""


## O jogo fechou entre gravar o personagem e gravar o baú? O recibo dentro do arquivo do personagem diz
## como o baú ficou. Vale uma vez só: o número tem de ser o seguinte ao da última troca deste baú.
static func _honrar_recibo() -> void:
	for n in range(1, Chars.MAX + 1):
		var onde := Chars.path(n)
		if not FileAccess.file_exists(onde) or not FileAccess.get_file_as_string(onde).contains("bau_recibo"):
			continue
		var c := ConfigFile.new()
		if c.load(onde) != OK:
			continue
		var r = c.get_value("jogador", "bau_recibo", {})
		if r is Dictionary and r.get("bau") is Dictionary and int(r.get("n", 0)) == troca + 1 and (str(r.get("selo", "")) == selo or selo == "" and str(r.get("arq", "")) == arquivo):
			_por_estado(r.bau)
			troca += 1
			selo = str(r.get("selo", ""))
			salvar()
			return


## Outra janela do jogo pode ter mexido neste baú: antes de mudar algo, lê de novo se o arquivo não é mais o nosso.
static func conferir() -> void:
	carregar()
	if segura > 0 or _marca == "" or not FileAccess.file_exists(arquivo) or FileAccess.get_md5(arquivo) == _marca:
		return
	var c := ConfigFile.new()
	if c.load(arquivo) == OK:  # não abriu (a outra janela está gravando): fica o que já se sabe
		_do_arquivo(c)
		_fotografar()


## Grava o personagem e o baú juntos. O personagem vai primeiro, com o recibo do que mudou no baú; se o
## jogo fechar entre um e outro, o recibo termina o serviço na próxima leitura. Nada some nem dobra.
static func gravar_com(p) -> void:
	carregar()
	if _estado() == _disco:  # o baú não mudou
		p.save()
		return
	if selo == "":
		selo = "%08x%08x" % [randi(), Time.get_ticks_usec() & 0xffffffff]
	troca += 1
	p.bau_recibo = {"n": troca, "selo": selo, "arq": arquivo, "bau": _estado()}
	p.save()
	p.bau_recibo = {}
	salvar()


static func salvar() -> void:
	if segura > 0:
		return
	var c := ConfigFile.new()
	c.set_value("casa", "mundo", Chars.MUNDO)
	c.set_value("casa", "donas", donas)
	c.set_value("casa", "itens", itens)
	c.set_value("casa", "saque", saque)
	c.set_value("casa", "ouro", ouro)
	c.set_value("casa", "bancada", bancada)
	c.set_value("casa", "troca", troca)
	c.set_value("casa", "selo", selo)
	c.save(arquivo)
	_fotografar()


static func tem(id: String) -> bool:
	carregar()
	return donas.has(id)


## Com uma casa comprada o baú não tem limite: o que não cabe na mochila vai para ele sozinho.
static func ilimitado() -> bool:
	carregar()
	return not donas.is_empty()


## Material que não coube na mochila vai para o baú. Devolve false se não há casa.
static func transbordar_saque(id: String, q: int) -> bool:
	conferir()
	if not ilimitado() or q <= 0:
		return false
	saque[id] = int(saque.get(id, 0)) + q
	salvar()
	return true


## Item que não coube na mochila vai para o baú. Devolve false se não há casa ou já tem um igual.
static func transbordar_item(id: String) -> bool:
	conferir()
	if not ilimitado() or itens.has(id):
		return false
	itens.append(id)
	salvar()
	return true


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
	conferir()
	if donas.has(id):
		return "Esta casa já é sua."
	var preco := int(dados(id)[1])
	if p.gold + ouro < preco:
		return "Faltam %d de ouro." % (preco - p.gold - ouro)
	var da_bolsa := mini(p.gold, preco)
	p.gold -= da_bolsa
	ouro -= preco - da_bolsa
	donas.append(id)
	gravar_com(p)
	return ""


## Casa do começo: presente do templo (quest de Lira). Vale só para a Casa do Beco.
const CASA_PRESENTE := "casa_10"


static func quest_casa_aceita(p: Player) -> bool:
	return p.ferramentas.has("quest_casa") and not p.ferramentas.has("quest_casa_ok")


static func receber_presente(p: Player, id: String) -> String:
	conferir()
	if id != CASA_PRESENTE or not quest_casa_aceita(p):
		return "Esta casa não é um presente para você."
	if not donas.has(id):
		donas.append(id)
	p.ferramentas.append("quest_casa_ok")
	p.casa = id
	gravar_com(p)
	return ""


static func guardar_item(p: Player, id: String) -> String:
	conferir()
	if not p.bag.has(id) or p.equipment.to_ids().values().has(id):
		return "Tire o item do corpo antes de guardar."
	if not ilimitado() and usados() >= capacidade():
		return "O baú está cheio."
	p.bag.erase(id)
	itens.append(id)
	gravar_com(p)
	return ""


## O que é antigo no baú vira a peça de nível 1 da classe de quem entrou. A repetida vira ouro (devolvido).
static func aposentar_itens(p) -> int:
	conferir()
	if segura > 0 or p.segura_save > 0 or not ItemDB.Classe.ESTILOS.has(p.vocacao) or not itens.any(func(i): return ItemDB.Classe.antigo(str(i))):
		return 0
	if FileAccess.file_exists(arquivo) and not FileAccess.file_exists(arquivo + ".antes_dos_conjuntos"):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(arquivo), ProjectSettings.globalize_path(arquivo + ".antes_dos_conjuntos"))
	var ganho := 0
	var fica := itens.filter(func(i): return not ItemDB.Classe.antigo(str(i)))
	for id in itens:
		if not ItemDB.Classe.antigo(str(id)):
			continue
		var novo: String = ItemDB.Classe.aposentar(str(id), p.vocacao)
		if ItemDB.Classe.antigo(novo):
			continue      # item que nunca existiu
		if ItemDB.Classe.espacos_antigos(novo) > 0:
			p.espaco_bolsa = maxi(p.espaco_bolsa, ItemDB.Classe.espacos_antigos(novo))
		elif fica.has(novo) or (not novo.contains("~") and fica.any(func(t): return ItemVariants.base_id(str(t)) == novo)):
			ganho += p.preco_de_venda(ItemDB.get_item(str(id)))
		else:
			fica.append(novo)
			ItemDB.get_item(novo)
	itens = fica
	p.gold += ganho
	gravar_com(p)
	return ganho


static func pegar_item(p: Player, id: String) -> String:
	conferir()
	if not itens.has(id):
		return "Esse item não está no baú."
	if p.bag.has(id):
		return "Você já carrega um igual."
	if p.cheia():
		return "Sua mochila está cheia."
	itens.erase(id)
	# peça antiga guardada: sai do baú já como a do conjunto de quem pega
	var novo: String = ItemDB.Classe.aposentar(id, p.vocacao)
	if ItemDB.Classe.espacos_antigos(novo) > 0:
		p.espaco_bolsa = maxi(p.espaco_bolsa, ItemDB.Classe.espacos_antigos(novo))
		gravar_com(p)
		return ""
	p.bag.append(novo if not p.bag.has(novo) else load("res://scripts/game/runas.gd").unico(novo.get_slice("~", 0)))
	ItemDB.get_item(str(p.bag.back()))
	gravar_com(p)
	return ""


static func guardar_saque(p: Player, id: String) -> String:
	conferir()
	var q := int(p.loot.get(id, 0))
	if q <= 0:
		return "Você não tem mais disso."
	var novo := saque.duplicate()
	novo[id] = int(novo.get(id, 0)) + q
	if not ilimitado() and itens.size() + _pilhas(novo) > capacidade():
		return "O baú está cheio."
	saque = novo
	p.loot.erase(id)
	gravar_com(p)
	return ""


## Fica com o personagem quando ele manda guardar tudo: comida e bebida (as poções e o cantil nem são material).
static func fica_na_mochila(id: String) -> bool:
	return Player.Comida.eh(id) or id.begins_with("pocao") or id.begins_with("*")


## O que o "Guardar tudo" levaria: equipamentos soltos na mochila ou pilhas de material.
static func quantos_guarda(p: Player, equipamentos: bool) -> int:
	if equipamentos:
		var vestidos: Array = p.equipment.to_ids().values()
		return p.bag.filter(func(i): return not vestidos.has(i)).size()
	return p.loot.keys().filter(func(k): return int(p.loot[k]) > 0 and not fica_na_mochila(str(k))).size()


## Guarda de uma vez tudo o que pode ir para o baú (uma gravação só). O que está vestido fica no corpo.
static func guardar_tudo(p: Player, equipamentos: bool) -> String:
	conferir()
	var foram := 0
	var ficou := 0
	if equipamentos:
		var vestidos: Array = p.equipment.to_ids().values()
		for id in p.bag.duplicate():
			if vestidos.has(id):
				continue
			if not ilimitado() and usados() >= capacidade():
				ficou += 1
				continue
			p.bag.erase(id)
			itens.append(id)
			foram += 1
	else:
		for k in p.loot.keys():
			var q := int(p.loot[k])
			if q <= 0 or fica_na_mochila(str(k)):
				continue
			var novo := saque.duplicate()
			novo[k] = int(novo.get(k, 0)) + q
			if not ilimitado() and itens.size() + _pilhas(novo) > capacidade():
				ficou += 1
				continue
			saque = novo
			p.loot.erase(k)
			foram += 1
	if foram == 0:
		return "O baú está cheio." if ficou > 0 else "Nada para guardar."
	gravar_com(p)
	return "Guardado: %d %s.%s" % [foram, "equipamentos" if equipamentos else "materiais", " O baú encheu e %d ficaram com você." % ficou if ficou > 0 else ""]


static func pegar_saque(p: Player, id: String) -> String:
	conferir()
	var q := int(saque.get(id, 0))
	if q <= 0:
		return "Isso não está no baú."
	if id == "pocao_vida" or id == "pocao_mana":      # poções vão para o cinto, sem ocupar a mochila
		if id == "pocao_vida":
			p.hp_pot += q
		else:
			p.mp_pot += q
		saque.erase(id)
		gravar_com(p)
		return ""
	var tem_q := int(p.loot.get(id, 0))
	var novas := int(ceil(float(tem_q + q) / Loot.STACK)) - int(ceil(float(tem_q) / Loot.STACK))
	if novas > 0 and p.usados() + novas > p.espacos():
		return "Sua mochila está cheia."
	# direto na bolsa, sem passar pelo add_loot: não é saque novo
	p.loot[id] = tem_q + q
	saque.erase(id)
	gravar_com(p)
	return ""


## n positivo guarda ouro no baú; negativo tira.
static func mover_ouro(p: Player, n: int) -> void:
	conferir()
	var v := clampi(n, -ouro, p.gold)
	p.gold -= v
	ouro += v
	gravar_com(p)
