extends RefCounted
## Leilão de itens e materiais: a casa de leilões mora no SERVIDOR do jogo (anfitrião dedicado).
## O que está à venda fica guardado aqui (arquivo user://leilao.json), então a venda continua
## mesmo com o vendedor desligado. Se o anfitrião for um jogador comum (sem servidor), o leilão
## fica indisponível: quando esse jogador sair, o que estivesse guardado se perderia.
##
## Regras: até 20 anúncios por personagem; dura 7 dias (o que não vendeu volta para quem anunciou);
## taxa de 5% sobre o preço (só quem vende paga, tirada do ouro recebido). O ouro das vendas e
## os itens devolvidos esperam em "ganhos" até o dono pegar.
## Itens e materiais só saem da mochila de quem vende depois que a casa confirma o anúncio, e o
## ouro/mercadoria de quem compra só muda depois que a casa confirma a compra.

const ARQ := "user://leilao.json"
const MAX_ANUNCIOS := 20
const DURACAO := 7 * 86400
const TAXA := 0.05
const PRECO_MAX := 1000000000
const QTD_MAX := 100000
const LISTA_MAX := 400

var anuncios: Array = []
var ganhos: Dictionary = {}
var _prox := 1
var gravar := true
## Relógio trocável (testes).
var agora_fn: Callable = Callable()


func agora() -> int:
	if agora_fn.is_valid():
		return int(agora_fn.call())
	return int(Time.get_unix_time_from_system())


func carregar() -> void:
	if not FileAccess.file_exists(ARQ):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
	if d is Dictionary:
		anuncios = d.get("anuncios", [])
		ganhos = d.get("ganhos", {})
		_prox = int(d.get("prox", 1))


func _salvar() -> void:
	if not gravar:
		return
	var tmp := ARQ + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"anuncios": anuncios, "ganhos": ganhos, "prox": _prox}))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(ARQ))


static func _valido(tipo: String, x: String) -> bool:
	if tipo == "i":
		return x != "" and ItemDB.get_item(x) != null
	if tipo == "m":
		return Loot.DATA.has(x)
	return false


func _ganho(dono: String) -> Dictionary:
	if not ganhos.has(dono):
		ganhos[dono] = {"ouro": 0, "itens": [], "mats": {}}
	return ganhos[dono]


func _devolver(dono: String, a: Dictionary) -> void:
	var g := _ganho(dono)
	if str(a.k) == "i":
		(g["itens"] as Array).append(str(a.x))
	else:
		var m: Dictionary = g["mats"]
		m[str(a.x)] = int(m.get(str(a.x), 0)) + int(a.q)


## Tira o que venceu e devolve ao dono (vai para os ganhos dele).
func vencer() -> int:
	var t := agora()
	var n := 0
	for i in range(anuncios.size() - 1, -1, -1):
		if int(anuncios[i].e) <= t:
			_devolver(str(anuncios[i].dono), anuncios[i])
			anuncios.remove_at(i)
			n += 1
	if n > 0:
		_salvar()
	return n


func _pendente(dono: String) -> Dictionary:
	if not ganhos.has(dono):
		return {"ouro": 0, "n": 0}
	var g: Dictionary = ganhos[dono]
	var n: int = (g["itens"] as Array).size() + (g["mats"] as Dictionary).size()
	return {"ouro": int(g["ouro"]), "n": n}


func _meus(dono: String) -> int:
	var c := 0
	for a in anuncios:
		if str(a.dono) == dono:
			c += 1
	return c


## Trata um pedido de um jogador e devolve a resposta (sempre com "t":"leilao","op":...,"r":...).
## `dono` identifica o personagem de quem pediu (instalação + nome); `nome` é o nome mostrado.
func processar(dono: String, nome: String, e: Dictionary) -> Dictionary:
	var op := str(e.get("op", ""))
	var r := {"t": "leilao", "op": op, "r": int(e.get("r", 0)), "ok": false}
	dono = dono.substr(0, 80)
	if dono == "":
		r["msg"] = "Não consegui identificar você."
		return r
	vencer()
	if op == "lista":
		r["ok"] = true
		var rows: Array = []
		for a in anuncios:
			if rows.size() >= LISTA_MAX:
				break
			rows.append({"i": int(a.id), "d": str(a.nome), "m": str(a.dono) == dono, "k": str(a.k), "x": str(a.x), "q": int(a.q), "p": int(a.p), "e": int(a.e)})
		r["rows"] = rows
		r["pend"] = _pendente(dono)
		r["agora"] = agora()
		return r
	if op == "vender":
		var k := str(e.get("k", ""))
		var x := str(e.get("x", ""))
		var q := int(e.get("q", 1))
		var p := int(e.get("p", 0))
		if not _valido(k, x):
			r["msg"] = "Isso não pode ser vendido."
			return r
		if k == "i":
			q = 1
		if q < 1 or q > QTD_MAX or p < 1 or p > PRECO_MAX:
			r["msg"] = "Quantidade ou preço inválido."
			return r
		if _meus(dono) >= MAX_ANUNCIOS:
			r["msg"] = "Você já tem %d anúncios. Cancele ou espere vender." % MAX_ANUNCIOS
			return r
		var a := {"id": _prox, "dono": dono, "nome": nome.substr(0, 16), "k": k, "x": x, "q": q, "p": p, "e": agora() + DURACAO}
		_prox += 1
		anuncios.append(a)
		_salvar()
		r["ok"] = true
		r["id"] = int(a.id)
		return r
	if op == "comprar":
		var id := int(e.get("id", -1))
		var at := _achar(id)
		if at < 0:
			r["msg"] = "Esse anúncio já foi vendido ou cancelado."
			return r
		var a2: Dictionary = anuncios[at]
		if str(a2.dono) == dono:
			r["msg"] = "Você não pode comprar o próprio anúncio."
			return r
		anuncios.remove_at(at)
		var g := _ganho(str(a2.dono))
		g["ouro"] = int(g["ouro"]) + int(a2.p) - int(floor(float(a2.p) * TAXA))
		_salvar()
		r["ok"] = true
		r["k"] = str(a2.k)
		r["x"] = str(a2.x)
		r["q"] = int(a2.q)
		r["p"] = int(a2.p)
		return r
	if op == "cancelar":
		var at2 := _achar(int(e.get("id", -1)))
		if at2 < 0 or str(anuncios[at2].dono) != dono:
			r["msg"] = "Anúncio não encontrado."
			return r
		var a3: Dictionary = anuncios[at2]
		anuncios.remove_at(at2)
		# "descartar": a mercadoria já não existe do lado do jogador (ex.: sumiu antes da confirmação)
		if not bool(e.get("descartar", false)):
			_devolver(dono, a3)
		_salvar()
		r["ok"] = true
		r["pend"] = _pendente(dono)
		return r
	if op == "receber":
		var g2 := _ganho(dono)
		r["ok"] = true
		r["ouro"] = int(g2["ouro"])
		r["itens"] = (g2["itens"] as Array).duplicate()
		r["mats"] = (g2["mats"] as Dictionary).duplicate()
		ganhos.erase(dono)
		_salvar()
		return r
	r["msg"] = "Pedido desconhecido."
	return r


func _achar(id: int) -> int:
	for i in anuncios.size():
		if int(anuncios[i].id) == id:
			return i
	return -1
