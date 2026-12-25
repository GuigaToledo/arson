extends RefCounted
## A comuna da cidade: o que é de todos e mora no SERVIDOR do jogo, como o leilão (net/leilao_casa.gd).
##   correio: cartas com ouro, item ou material para outro jogador, mesmo desligado
##   obras:   uma por vez; todos doam e, pronta, dá um bônus a todos por 3 dias
##   guildas: criar, convidar, sair, cofre de ouro que sobe o nível da guilda (mais experiência para os membros)
##   arena:   melhores marcas (ondas vencidas) da semana
##   vip:     quem da lista de amigos está no jogo agora, ou quando foi visto
## Guardado em user://comuna.json. Num anfitrião que não é o servidor, fica indisponível (net_pedidos.gd).

const ARQ := "user://comuna.json"
const CARTAS_MAX := 40
const CARTA_DIAS := 30 * 86400
const TEXTO_MAX := 240
const OURO_MAX := 1000000000
const QTD_MAX := 100000
const GUILDA_MAX := 30
const AMIGOS_MAX := 40
const VISTOS_MAX := 5000
const PRECO_GUILDA := 5000
## Ouro no cofre para cada nível da guilda (1 a 5): cada nível dá 1% de experiência a mais.
const NIVEIS_GUILDA := [0, 50000, 250000, 1000000, 5000000]
const OBRA_DURA := 3 * 86400
## O que as obras pedem, em pontos por família. Material melhor vale mais: 1 ponto + 1 a cada 50 níveis dele.
const FAMILIAS := {"madeira": ["tora_"], "minerio": ["min_"], "fibra": ["papiro_", "teia_", "tecido_", "couro_"], "ouro": []}
const OBRAS := [
	{"id": "silo", "nome": "Silos e poços novos", "pede": {"madeira": 200, "fibra": 150, "ouro": 40000}, "efeito": "Plantações e criadouros 20% mais rápidos"},
	{"id": "forja", "nome": "Grande Forja", "pede": {"minerio": 250, "madeira": 120, "ouro": 60000}, "efeito": "+15% de experiência nas profissões"},
	{"id": "templo", "nome": "Restauro da catedral", "pede": {"minerio": 150, "fibra": 150, "ouro": 80000}, "efeito": "+8% de experiência dos monstros"},
	{"id": "mercado", "nome": "Mercado coberto", "pede": {"madeira": 250, "fibra": 120, "ouro": 50000}, "efeito": "5% de desconto em todas as lojas"},
	{"id": "muralha", "nome": "Reforço da muralha", "pede": {"minerio": 300, "madeira": 100, "ouro": 60000}, "efeito": "Prêmio das invasões 50% maior"},
]

var cartas := {}                 # nome em minúsculas -> [{id, de, txt, k, x, q, ouro, quando}]
var obra := {"i": 0, "tem": {}, "quem": {}}
var ativa := {}                  # id da obra pronta -> vale até
var guildas := {}                # id -> {nome, sigla, dono, membros: [nomes], convites: [nomes], cofre}
var arena := {"semana": 0, "marcas": {}}
var vistos := {}                 # nome em minúsculas -> [nome, quando, nível]
var online_fn: Callable = Callable()      # nome em minúsculas -> nível, de quem está no jogo agora (net_pedidos.gd)
var _prox := 1
var gravar := true
var agora_fn: Callable = Callable()


func agora() -> int:
	return int(agora_fn.call()) if agora_fn.is_valid() else int(Time.get_unix_time_from_system())


func carregar() -> void:
	if not FileAccess.file_exists(ARQ):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(ARQ))
	if d is Dictionary:
		for k in ["cartas", "obra", "ativa", "guildas", "arena", "vistos"]:
			if d.get(k) is Dictionary:
				set(k, d[k])
		_prox = int(d.get("prox", 1))


func _salvar() -> void:
	if not gravar:
		return
	var tmp := ARQ + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"cartas": cartas, "obra": obra, "ativa": ativa, "guildas": guildas, "arena": arena, "vistos": vistos, "prox": _prox}))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(ARQ))


static func _limpo(t, n: int) -> String:
	return str(t).replace("[", "(").replace("]", ")").strip_edges().left(n)


static func _chave(nome) -> String:
	return str(nome).strip_edges().to_lower().left(24)


## Pontos que um material vale numa obra: [família, pontos por unidade] ou [].
static func pontos(id: String) -> Array:
	for f in FAMILIAS:
		for p: String in FAMILIAS[f]:
			if id.begins_with(p) and Loot.DATA.has(id):
				var n := int(id.trim_prefix(p)) if id.trim_prefix(p).is_valid_int() else maxi(1, int(Loot.preco(id)))
				return [f, 1 + mini(10, n / 50)]
	return []


func _guilda_de(eu: String) -> String:
	for id in guildas:
		if (guildas[id].membros as Array).any(func(m): return _chave(m) == eu):
			return id
	return ""


static func nivel_guilda(cofre: int) -> int:
	var n := 1
	for i in NIVEIS_GUILDA.size():
		if cofre >= int(NIVEIS_GUILDA[i]):
			n = i + 1
	return n


## O que vale para todos agora: vai junto de cada resposta (e o jogo aplica: game/cidade_viva.gd).
func resumo(nome: String) -> Dictionary:
	var eu := _chave(nome)
	var t := agora()
	for id in ativa.keys():
		if int(ativa[id]) <= t:
			ativa.erase(id)
	var o: Dictionary = OBRAS[int(obra.i) % OBRAS.size()]
	var g := _guilda_de(eu)
	var gd := {}
	if g != "":
		gd = {"id": g, "nome": guildas[g].nome, "sigla": guildas[g].sigla, "dono": guildas[g].dono, "membros": guildas[g].membros,
			"convites": guildas[g].convites, "cofre": int(guildas[g].cofre), "nivel": nivel_guilda(int(guildas[g].cofre))}
	return {"ativa": ativa, "obra": {"i": int(obra.i) % OBRAS.size(), "tem": obra.tem, "quem": _maiores(obra.quem, 5), "minha": int(obra.quem.get(nome, 0)), "id": o.id},
		"cartas": (cartas.get(eu, []) as Array).size(), "guilda": gd, "agora": t,
		"chamam": guildas.keys().filter(func(k): return (guildas[k].convites as Array).any(func(c): return _chave(c) == eu)).map(func(k): return [k, guildas[k].nome])}


static func _maiores(d: Dictionary, n: int) -> Array:
	var l := d.keys()
	l.sort_custom(func(a, b): return int(d[a]) > int(d[b]))
	return l.slice(0, n).map(func(k): return [k, int(d[k])])


func _semana() -> int:
	return int((agora() + 3 * 86400) / float(7 * 86400))


## Trata um pedido. `nome` é o do personagem que o servidor conhece, não o que a mensagem diz.
func processar(nome: String, e: Dictionary) -> Dictionary:
	var op := str(e.get("op", ""))
	var r := {"t": "comuna", "op": op, "r": int(e.get("r", 0)), "ok": false}
	nome = _limpo(nome, 24)
	var eu := _chave(nome)
	if eu == "":
		r["msg"] = "Não consegui identificar você."
		return r
	var on: Dictionary = online_fn.call() if online_fn.is_valid() else {}
	if on.has(eu):
		vistos[eu] = [nome, agora(), int(on[eu][1])]
	var erro := ""
	match op:
		"ver":
			pass
		"caixa":
			r["cartas"] = _limpar_caixa(eu)
		"enviar":
			erro = _enviar(nome, e, r)
		"desfazer":       # a mercadoria já não estava com quem mandou: a carta não segue
			for k in cartas:
				cartas[k] = (cartas[k] as Array).filter(func(c): return not (int(c.id) == int(e.get("id", -1)) and _chave(c.de) == eu))
			_salvar()
		"pegar":
			var cx: Array = cartas.get(eu, [])
			var alvo := cx.filter(func(c): return int(c.id) == int(e.get("id", -1)))
			if alvo.is_empty():
				erro = "Essa carta já foi aberta."
			else:
				r["carta"] = alvo[0]
				cx.erase(alvo[0])
				if cx.is_empty():
					cartas.erase(eu)
				_salvar()
		"vip":
			r["vip"] = _amigos(e.get("nomes", []))
		"doar":
			erro = _doar(nome, e, r)
		"g_criar", "g_convidar", "g_aceitar", "g_recusar", "g_sair", "g_tirar", "g_ouro":
			erro = _na_guilda(op, nome, eu, e, r)
		"arena":
			if int(arena.semana) != _semana():
				arena = {"semana": _semana(), "marcas": {}}
			var ondas := clampi(int(e.get("ondas", 0)), 0, 500)
			if ondas > int((arena.marcas.get(nome, [0]) as Array)[0]):
				arena.marcas[nome] = [ondas, clampi(int(e.get("nivel", 1)), 1, 9999)]
				_salvar()
			var l: Array = arena.marcas.keys()
			l.sort_custom(func(a, b): return int(arena.marcas[a][0]) > int(arena.marcas[b][0]))
			r["marcas"] = l.slice(0, 20).map(func(k): return [k, int(arena.marcas[k][0]), int(arena.marcas[k][1])])
		_:
			erro = "Pedido desconhecido."
	r["ok"] = erro == ""
	if erro != "":
		r["msg"] = erro
	r["geral"] = resumo(nome)
	return r


## Os amigos pedidos: nome em minúsculas -> [nome certo, está no jogo?, nível, visto quando]. Quem o servidor nunca viu não volta.
func _amigos(nomes) -> Dictionary:
	var on: Dictionary = online_fn.call() if online_fn.is_valid() else {}
	var t := agora()
	for k in on:
		vistos[k] = [on[k][0], t, int(on[k][1])]
	if vistos.size() > VISTOS_MAX:
		var velhos := vistos.keys()
		velhos.sort_custom(func(a, b): return int(vistos[a][1]) < int(vistos[b][1]))
		for k in velhos.slice(0, VISTOS_MAX / 10):
			vistos.erase(k)
	var out := {}
	if nomes is Array:
		for n in (nomes as Array).slice(0, AMIGOS_MAX):
			var k := _chave(n)
			if vistos.has(k):
				out[k] = [vistos[k][0], on.has(k), int(vistos[k][2]), int(vistos[k][1])]
	return out


func _limpar_caixa(eu: String) -> Array:
	var t := agora()
	var cx: Array = cartas.get(eu, [])
	var ficam := cx.filter(func(c): return int(c.quando) + CARTA_DIAS > t)
	if ficam.size() != cx.size():
		for c in cx:
			if not ficam.has(c) and (str(c.k) != "" or int(c.ouro) > 0) and not bool(c.get("volta", false)):      # o que ninguém pegou volta a quem mandou
				var dele: Array = cartas.get_or_add(_chave(c.de), [])
				var v: Dictionary = c.duplicate()
				v["txt"] = "Devolvida: %s não abriu a carta em 30 dias." % eu
				v["quando"] = t
				v["volta"] = true
				dele.append(v)
		if ficam.is_empty():
			cartas.erase(eu)
		else:
			cartas[eu] = ficam
		_salvar()
	return ficam


func _enviar(nome: String, e: Dictionary, r: Dictionary) -> String:
	var para := _chave(e.get("para", ""))
	var txt := _limpo(e.get("txt", ""), TEXTO_MAX)
	var k := str(e.get("k", ""))
	var x := str(e.get("x", "")).left(200)
	var q := int(e.get("q", 0))
	var ouro := int(e.get("ouro", 0))
	if para.length() < 2:
		return "Escreva o nome de quem vai receber."
	if para == _chave(nome):
		return "Essa carta é para você mesmo."
	if txt == "" and k == "" and ouro <= 0:
		return "A carta está vazia."
	if ouro < 0 or ouro > OURO_MAX:
		return "Quantia inválida."
	if k == "i":
		q = 1
		if _item(x) == null:
			return "Esse item não pode ir pelo correio."
	elif k == "m":
		if not Loot.DATA.has(x) or q < 1 or q > QTD_MAX:
			return "Esse material não pode ir pelo correio."
	else:
		k = ""
		x = ""
		q = 0
	var cx: Array = cartas.get(para, [])
	if cx.size() >= CARTAS_MAX:
		return "A caixa de correio dessa pessoa está cheia."
	if cx.filter(func(c): return _chave(c.de) == _chave(nome)).size() >= 10:
		return "Você já tem 10 cartas à espera dessa pessoa."
	cx.append({"id": _prox, "de": nome, "txt": txt, "k": k, "x": x, "q": q, "ouro": ouro, "quando": agora()})
	cartas[para] = cx
	r["id"] = _prox
	_prox += 1
	_salvar()
	return ""


func _doar(nome: String, e: Dictionary, r: Dictionary) -> String:
	var o: Dictionary = OBRAS[int(obra.i) % OBRAS.size()]
	var x := str(e.get("x", ""))
	var q := clampi(int(e.get("q", 0)), 0, OURO_MAX)
	var f := "ouro"
	var vale := 1
	if x != "ouro":
		var p := pontos(x)
		if p.is_empty():
			return "A obra não usa isso."
		f = p[0]
		vale = p[1]
	if not o.pede.has(f):
		return "Esta obra não precisa disso."
	var falta := int(o.pede[f]) - int(obra.tem.get(f, 0))
	q = mini(q, int(ceil(falta / float(vale))))
	if falta <= 0 or q <= 0:
		return "Disso a obra já tem o bastante."
	obra.tem[f] = mini(int(o.pede[f]), int(obra.tem.get(f, 0)) + q * vale)
	var meus := q * vale if f != "ouro" else int(q / 250.0)
	obra.quem[nome] = int(obra.quem.get(nome, 0)) + meus
	r["q"] = q
	r["x"] = x
	r["pontos"] = meus
	if o.pede.keys().all(func(k): return int(obra.tem.get(k, 0)) >= int(o.pede[k])):
		ativa[o.id] = agora() + OBRA_DURA
		obra = {"i": (int(obra.i) + 1) % OBRAS.size(), "tem": {}, "quem": {}}
		r["pronta"] = o.id
	_salvar()
	return ""


func _na_guilda(op: String, nome: String, eu: String, e: Dictionary, r: Dictionary) -> String:
	var minha := _guilda_de(eu)
	var g: Dictionary = guildas.get(minha, {})
	match op:
		"g_criar":
			var n := _limpo(e.get("nome", ""), 24)
			var s := _limpo(e.get("sigla", ""), 4).to_upper()
			if minha != "":
				return "Você já está numa guilda."
			if n.length() < 3 or s.length() < 2:
				return "O nome precisa de 3 letras ou mais e a sigla, de 2 a 4."
			for k in guildas:
				if _chave(guildas[k].nome) == _chave(n) or str(guildas[k].sigla) == s:
					return "Já existe uma guilda com esse nome ou essa sigla."
			guildas[str(_prox)] = {"nome": n, "sigla": s, "dono": nome, "membros": [nome], "convites": [], "cofre": 0}
			_prox += 1
			r["custo"] = PRECO_GUILDA
		"g_convidar":
			var para := _limpo(e.get("para", ""), 24)
			if minha == "" or _chave(g.dono) != eu:
				return "Só o líder da guilda convida."
			if (g.membros as Array).size() + (g.convites as Array).size() >= GUILDA_MAX:
				return "A guilda está cheia (%d pessoas, contando os convites)." % GUILDA_MAX
			if para.length() < 2 or (g.convites as Array).any(func(c): return _chave(c) == _chave(para)):
				return "Essa pessoa já foi convidada."
			if _guilda_de(_chave(para)) != "":
				return "Essa pessoa já está numa guilda."
			g.convites.append(para)
		"g_aceitar", "g_recusar":
			var id := str(e.get("id", ""))
			if not guildas.has(id) or not (guildas[id].convites as Array).any(func(c): return _chave(c) == eu):
				return "Esse convite não vale mais."
			if op == "g_aceitar" and minha != "":
				return "Você já está numa guilda."
			guildas[id].convites = (guildas[id].convites as Array).filter(func(c): return _chave(c) != eu)
			if op == "g_aceitar":
				guildas[id].membros.append(nome)
		"g_sair":
			if minha == "":
				return "Você não está numa guilda."
			g.membros = (g.membros as Array).filter(func(m): return _chave(m) != eu)
			if g.membros.is_empty():
				guildas.erase(minha)
			elif _chave(g.dono) == eu:
				g.dono = g.membros[0]         # a liderança passa ao mais antigo
		"g_tirar":
			var fora := _chave(e.get("para", ""))
			if minha == "" or _chave(g.dono) != eu or fora == eu:
				return "Só o líder tira alguém da guilda."
			g.membros = (g.membros as Array).filter(func(m): return _chave(m) != fora)
			g.convites = (g.convites as Array).filter(func(m): return _chave(m) != fora)
		"g_ouro":
			var q := clampi(int(e.get("q", 0)), 0, OURO_MAX)
			if minha == "" or q <= 0:
				return "Diga quanto ouro vai para o cofre."
			g.cofre = int(g.cofre) + q
			r["q"] = q
	_salvar()
	return ""


## Sem citar o ItemDB direto: o jogador carrega este arquivo por tabela e a volta travaria a compilação.
static func _item(id: String):
	return (Engine.get_main_loop() as SceneTree).root.get_node("ItemDB").get_item(id)
