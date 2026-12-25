## Parte 7 de 9: arrumar as casas por dentro (móveis, enfeites das lojas e bancadas). Cada casa
## guarda a própria arrumação no predios.json; o que ninguém mexeu continua o padrão.
## Fica entre editor_jogo.gd e editor_novidades.gd na cadeia de herança.
extends "res://editor/editor_jogo.gd"

const Oficina_ := preload("res://scripts/world/oficina.gd")
const DENTRO := ["movel", "enfeite", "bancada"]
## Bancadas de trabalho que o jogo põe em cada casa: [qual, desenho, quantos cantos pular].
const BANCADAS := {
	"casa_elyra": [["escrita", "mov_escrita", 0]], "casa_zaira": [["livraria", "mov_prensa", 0]],
	"casa_lira": [["uniao", "mov_mesa_trabalho", 0]], "casa_tarek": [["tear", "mov_tear", 0], ["corte", "mov_corte", 1]],
	"casa_12": [["marcenaria", "mov_serra", 0], ["curtume", "mov_curtume", 1]], "joalheiro": [["joalheria", "mov_joalheria", 0]],
	"vila_joalheiro": [["joalheria", "mov_joalheria", 0]], "vila_escola": [["livraria", "mov_prensa", 0], ["uniao", "mov_mesa_trabalho", 4]],
	"vila_tecelagem": [["tear", "mov_tear", 0], ["corte", "mov_corte", 1], ["curtume", "mov_curtume", 2]], "vila_serraria": [["marcenaria", "mov_serra", 0]],
}
const NOMES_BANCADA := {"escrita": "Escrivaninha (livros)", "livraria": "Bancada de papel", "uniao": "Junção de varinhas", "tear": "Tear",
	"corte": "Mesa de corte", "marcenaria": "Serraria", "joalheria": "Bancada de joalheiro", "curtume": "Curtume (couro)"}
const NOMES_ENFEITE := {"paes": "Pães", "rolos": "Rolos de tecido", "manequim": "Manequim"}

## Prédios que o jogo procura pelo identificador: esses não mudam de identificador (o nome sim).
const IDS_DO_JOGO := ["templo", "loja", "guilda", "salao", "ferraria", "casa_elyra", "casa_zaira", "casa_lira", "casa_tarek", "casa_nadira",
	"casa_10", "casa_11", "casa_12", "casa_13", "joalheiro", "correio", "botica", "estabulo", "quartel", "casa_de_guilda", "peixaria", "celeiro",
	"vila_ferraria", "vila_tecelagem", "vila_serraria", "vila_escola", "vila_salao", "vila_peixaria", "vila_joalheiro"]
const NOMES_TIPO := {"casa_a": "Casa (modelo A)", "casa_b": "Casa grande (modelo B)", "casinha_a": "Casinha (modelo A)", "casinha_b": "Casinha (modelo B)",
	"capela": "Capela", "loja": "Loja", "ferraria": "Ferraria", "guilda": "Guilda", "templo": "Templo", "salao": "Salão"}

var movel_novo := ""  # "" = só mover (clicar no vazio não cria nada)
var _lojas_dados := {}


# ------------------------------------------------------------ dados de cada casa
func _lojas_int() -> Dictionary:
	if _lojas_dados.is_empty():
		var arq := base + "/lojas_interior.json"
		var j = JSON.parse_string(FileAccess.get_file_as_string(arq)) if FileAccess.file_exists(arq) else null
		_lojas_dados = j if j is Dictionary else {"_": ""}
	return _lojas_dados


func _layout_de(b: Dictionary) -> Dictionary:
	if _interiores.is_empty():
		_interiores = _json("interiores.json", {"_": {}})
	return _interiores.get(str(b.tipo), {})


## A lista que vale para este prédio (a própria; senão a da loja; senão a do tipo).
func lista_dentro(i: int, chave: String) -> Array:
	var b: Dictionary = predios[i]
	var porta_fundos: bool = chave == "moveis" and bool(b.get("atras", false))
	if b.get(chave) is Array and not porta_fundos:
		return b[chave]
	var loja: Dictionary = _lojas_int().get(str(b.id), {}) if _lojas_int().get(str(b.id)) is Dictionary else {}
	var padrao: Array = loja.get(chave, _layout_de(b).get(chave, []) if chave == "moveis" else [])
	if porta_fundos:  # o jogo tira da frente da porta dos fundos
		if b.get(chave) is Array:
			padrao = b[chave]
		var du := float(tipos.get(str(b.tipo), {}).get("porta", _medida(b).x * 0.5))
		return Building.livrar_porta(padrao, du, _medida(b))
	return padrao


## A mesma lista, já copiada para dentro do prédio para poder mudar.
func lista_propria(i: int, chave: String) -> Array:
	var b: Dictionary = predios[i]
	if not (b.get(chave) is Array) or (chave == "moveis" and bool(b.get("atras", false))):
		b[chave] = lista_dentro(i, chave).duplicate(true)
	return b[chave]


## Tamanho por dentro, como o prédio foi desenhado (sem o giro).
func _medida(b: Dictionary) -> Vector2:
	return Vector2(float(b.h), float(b.w)) if bool(b.get("giro", false)) else Vector2(float(b.w), float(b.h))


func _no_mundo(b: Dictionary, p: Vector2) -> Vector2:
	return Vector2(float(b.x), float(b.y)) + (Vector2(p.y, p.x) if bool(b.get("giro", false)) else p)


func _no_predio(b: Dictionary, g: Vector2) -> Vector2:
	var d := g - Vector2(float(b.x), float(b.y))
	return Vector2(d.y, d.x) if bool(b.get("giro", false)) else d


## Não deixa o móvel atravessar as paredes.
func _prender(b: Dictionary, canto: Vector2, tam: Vector2) -> Vector2:
	var m := _medida(b)
	return canto.clamp(Vector2(0.25, 0.25), (m - tam - Vector2(0.1, 0.1)).max(Vector2(0.25, 0.25))).snapped(Vector2(0.001, 0.001))


func canto_bancada(i: int, q: int) -> Vector2:
	var b: Dictionary = predios[i]
	var bc: Array = BANCADAS[str(b.id)][q]
	var propria: Dictionary = b.get("bancadas", {})
	if propria.has(bc[0]):
		return Vector2(float(propria[bc[0]][0]), float(propria[bc[0]][1]))
	if str(b.id) == "ferraria":
		return Oficina_.BANCADA_FERRARIA
	return Oficina_.canto_livre(lista_dentro(i, "moveis"), _medida(b), int(bc[2]))


func tam_bancada(i: int, qual: String) -> Vector2:
	var p: Array = predios[i].get("bancadas", {}).get(qual, [])
	var t: Vector2 = Oficina_.BANCADA_TAM
	return Vector2(t.y, t.x) if p.size() > 2 and int(p[2]) == 1 else t


func _por_bancada(b: Dictionary, qual: String, canto: Vector2, virada: bool) -> void:
	if not b.has("bancadas"):
		b["bancadas"] = {}
	b.bancadas[qual] = [canto.x, canto.y, 1] if virada else [canto.x, canto.y]


func predio_em(g: Vector2) -> int:
	for i in range(predios.size() - 1, -1, -1):
		var b: Dictionary = predios[i]
		if Rect2(b.x, b.y, b.w, b.h).has_point(g):
			return i
	return -1


# ------------------------------------------------------------ itens, seleção e movimento
func itens() -> Array:
	if ferramenta != "movel":
		return super()
	var out: Array = []
	for i in predios.size():
		var b: Dictionary = predios[i]
		if not visivel_quadro(call("_quadro", Rect2(b.x, b.y, b.w, b.h))):
			continue
		var mv := lista_dentro(i, "moveis")
		for k in mv.size():
			var m: Array = mv[k]
			var meio := Vector2(float(m[1]) + float(m[3]) * 0.5, float(m[2]) + float(m[4]) * 0.5)
			out.append({"tipo": "movel", "i": i, "k": k, "pos": _no_mundo(b, meio), "nome": str(m[0]).trim_prefix("mov_").replace("_", " ")})
		var en := lista_dentro(i, "enfeites")
		for k in en.size():
			var e: Array = en[k]
			out.append({"tipo": "enfeite", "i": i, "k": k, "pos": _no_mundo(b, Vector2(float(e[1]), float(e[2]))), "nome": str(NOMES_ENFEITE.get(str(e[0]), e[0]))})
		var bcs: Array = BANCADAS.get(str(b.id), [])
		for q in bcs.size():
			var c := canto_bancada(i, q) + tam_bancada(i, str(bcs[q][0])) * 0.5
			out.append({"tipo": "bancada", "i": i, "k": q, "pos": _no_mundo(b, c), "nome": str(NOMES_BANCADA.get(str(bcs[q][0]), bcs[q][0]))})
	return out


func item_em(p: Vector2) -> Dictionary:
	if ferramenta != "movel":
		return super(p)
	var melhor := {}
	var d := 36.0 * maxf(zoom, 0.7)
	for it in itens():
		var dd: float = na_tela(it.pos).distance_to(p)
		if dd < d:
			d = dd
			melhor = it
	return melhor


func mover_sel(g: Vector2) -> void:
	if sel.is_empty() or not DENTRO.has(str(sel.tipo)):
		super(g)
		return
	var i: int = sel.i
	var b: Dictionary = predios[i]
	var local := _no_predio(b, g)
	match str(sel.tipo):
		"movel":
			var m: Array = lista_propria(i, "moveis")[sel.k]
			var tam := Vector2(float(m[3]), float(m[4]))
			var c := _prender(b, local - tam * 0.5, tam)
			m[1] = c.x
			m[2] = c.y
		"enfeite":
			var e: Array = lista_propria(i, "enfeites")[sel.k]
			var novo := _prender(b, local, Vector2(0.2, 0.2))
			if e.size() > 5:  # o apoio (móvel em cima do qual ele está) anda junto
				e[4] = float(e[4]) + novo.x - float(e[1])
				e[5] = float(e[5]) + novo.y - float(e[2])
			e[1] = novo.x
			e[2] = novo.y
		"bancada":
			var qual: String = BANCADAS[str(b.id)][sel.k][0]
			var ocupa := tam_bancada(i, qual)
			var c2 := _prender(b, local - ocupa * 0.5, ocupa)
			_por_bancada(b, qual, c2, ocupa != Oficina_.BANCADA_TAM)


func criar(g: Vector2) -> void:
	if ferramenta != "movel":
		super(g)
		return
	if movel_novo == "":
		return
	var i := predio_em(g)
	if i < 0:
		_diz("Clique dentro de uma casa para pôr o móvel.")
		return
	marcar()
	var lista := lista_propria(i, "moveis")
	var molde := _molde(movel_novo)
	var tam := Vector2(float(molde[3]), float(molde[4]))
	var c := _prender(predios[i], _no_predio(predios[i], g) - tam * 0.5, tam)
	lista.append([movel_novo, c.x, c.y, tam.x, tam.y, molde[5]])
	sel = {"tipo": "movel", "i": i, "k": lista.size() - 1, "pos": g, "nome": movel_novo}
	_montar_painel()


## Tamanho e colisão de um móvel: copiados de um igual que já exista em alguma casa.
func _molde(nome: String) -> Array:
	if _interiores.is_empty():
		_interiores = _json("interiores.json", {"_": {}})
	for t in _interiores:
		if _interiores[t] is Dictionary:
			for m in _interiores[t].get("moveis", []):
				if str(m[0]) == nome:
					return m if m.size() > 5 else [m[0], m[1], m[2], m[3], m[4], 0]
	return [nome, 0, 0, 0.8, 0.5, 1]


func _remover(s: Dictionary) -> void:
	match str(s.tipo):
		"movel":
			lista_propria(int(s.i), "moveis").remove_at(int(s.k))
		"enfeite":
			lista_propria(int(s.i), "enfeites").remove_at(int(s.k))
		"bancada":
			_diz("A bancada é da profissão: dá para mover, não apagar.")
		_:
			super(s)


func apagar() -> void:
	if sel.is_empty() or not DENTRO.has(str(sel.tipo)):
		super()
		return
	marcar()
	_remover(sel)
	sel = {}
	_montar_painel()


## Devolve a casa à arrumação padrão.
func arrumacao_padrao(i: int) -> void:
	marcar()
	for chave in ["moveis", "enfeites", "bancadas"]:
		predios[i].erase(chave)
	sel = {}
	varios.clear()
	_montar_painel()
	tela.queue_redraw()


func copiar() -> int:
	if ferramenta != "movel":
		return super()
	var lista: Array = varios if not varios.is_empty() else ([sel] if not sel.is_empty() else [])
	_area_copiada = []
	for s in lista:
		if str(s.tipo) == "movel":
			_area_copiada.append({"tipo": "movel", "dados": lista_dentro(int(s.i), "moveis")[int(s.k)].duplicate(), "pos": s.pos})
	_diz("%d móvel(is) copiado(s). Ctrl+V cola na casa onde está o mouse." % _area_copiada.size() if not _area_copiada.is_empty() else "Selecione um móvel.")
	return _area_copiada.size()


func colar(onde: Vector2) -> int:
	if _area_copiada.is_empty() or str(_area_copiada[0].tipo) != "movel":
		return super(onde)
	var i := predio_em(onde)
	if i < 0:
		_diz("Ponha o mouse dentro de uma casa para colar.")
		return 0
	var meio := Vector2.ZERO
	for c in _area_copiada:
		meio += c.pos
	meio /= _area_copiada.size()
	marcar()
	var lista := lista_propria(i, "moveis")
	for c in _area_copiada:
		var m: Array = c.dados.duplicate()
		var tam := Vector2(float(m[3]), float(m[4]))
		var canto := _prender(predios[i], _no_predio(predios[i], onde + c.pos - meio) - tam * 0.5, tam)
		m[1] = canto.x
		m[2] = canto.y
		lista.append(m)
	_montar_painel()
	tela.queue_redraw()
	return _area_copiada.size()


# ------------------------------------------------------------ girar
## Espelha um item de dentro da casa (ou um objeto da rua), sem registrar desfazer.
func _girar_um(s: Dictionary) -> bool:
	var i := int(s.i)
	match str(s.tipo):
		"objeto":
			_girar_objeto(cidade.objetos[i])
		"movel":
			var b: Dictionary = predios[i]
			var m: Array = lista_propria(i, "moveis")[int(s.k)]
			var meio := Vector2(float(m[1]) + float(m[3]) * 0.5, float(m[2]) + float(m[4]) * 0.5)
			var tam := Vector2(float(m[4]), float(m[3]))
			var c := _prender(b, meio - tam * 0.5, tam)
			while m.size() < 7:
				m.append(0)
			m[1] = c.x
			m[2] = c.y
			m[3] = tam.x
			m[4] = tam.y
			m[6] = 1 - int(m[6])
		"enfeite":
			var e: Array = lista_propria(i, "enfeites")[int(s.k)]
			if e.size() < 4:
				e.append(0.0)
			while e.size() < 6:
				e.append(e[1] if e.size() == 4 else e[2])
			if e.size() < 7:
				e.append(0)
			e[6] = 1 - int(e[6])
		"bancada":
			var b2: Dictionary = predios[i]
			var qual: String = BANCADAS[str(b2.id)][int(s.k)][0]
			var velho := tam_bancada(i, qual)
			var meio2 := canto_bancada(i, int(s.k)) + velho * 0.5
			var novo := Vector2(velho.y, velho.x)
			_por_bancada(b2, qual, _prender(b2, meio2 - novo * 0.5, novo), novo != Oficina_.BANCADA_TAM)
		_:
			return false
	return true


func girar() -> void:
	if not varios.is_empty():
		marcar()
		var quantos := 0
		for s in varios:
			if _girar_um(s):
				quantos += 1
		_diz("%d item(ns) girado(s)." % quantos)
	elif DENTRO.has(str(sel.get("tipo", ""))):
		marcar()
		_girar_um(sel)
	elif str(sel.get("tipo", "")) == "predio":
		var i: int = sel.i
		var b: Dictionary = predios[i]
		var dentro := _capturar(i)
		var de := Vector2(float(b.x), float(b.y))
		super()
		var para := Vector2(float(b.x), float(b.y))
		_levar(dentro, func(p: Vector2) -> Vector2: return para + Vector2(p.y - de.y, p.x - de.x), true)
	else:
		super()
		return
	_montar_painel()
	tela.queue_redraw()


# ------------------------------------------------------------ o que vai junto com o prédio
var _conteudo := {}


## Tudo o que está em cima do terreno do prédio (ou é de quem mora nele).
func _capturar(i: int) -> Dictionary:
	var b: Dictionary = predios[i]
	var r := Rect2(float(b.x), float(b.y), float(b.w), float(b.h))
	var c := {"i": i, "moradores": [], "objetos": [], "pontos": []}
	for chave in ["moradores", "guardas"]:
		for p in cidade.get(chave, []):
			if p.has("casa"):
				if str(p.casa) == str(b.id):
					c.moradores.append(p)
			else:
				var rota: Array = p.get("rota", [])
				for k in rota.size():
					if r.has_point(_v(rota[k])):
						c.pontos.append([rota, k])
	for o in cidade.get("objetos", []):
		if r.has_point(Vector2(float(o.cx) + float(o.w) * 0.5, float(o.cy) + float(o.h) * 0.5)):
			c.objetos.append(o)
	for lista in [cidade.get("lampioes", []), cidade.get("bonecos", []), cidade.get("viajante", [])]:
		for k in lista.size():
			if r.has_point(_v(lista[k])):
				c.pontos.append([lista, k])
	for s in spawns:
		if r.has_point(_v(s.pos)):
			c.pontos.append([s, "pos"])
	return c


## Leva o que foi capturado com a função `f` (posição antiga -> nova); `girando` espelha também.
func _levar(c: Dictionary, f: Callable, girando: bool) -> void:
	for m in c.moradores:
		if m.has("pos"):
			m.pos = _a(f.call(_v(m.pos)))
		elif girando and m.has("desvio"):
			m.desvio = [m.desvio[1], m.desvio[0]]
	for o in c.objetos:
		var meio := Vector2(float(o.cx) + float(o.w) * 0.5, float(o.cy) + float(o.h) * 0.5)
		var d := Vector2(float(o.x), float(o.y)) - meio
		var novo: Vector2 = f.call(meio)
		if girando:
			d = Vector2(d.y, d.x)
			var w0: float = float(o.w)
			o.w = o.h
			o.h = w0
			o["flip"] = not bool(o.get("flip", false))
		o.cx = snappedf(novo.x - float(o.w) * 0.5, 0.01)
		o.cy = snappedf(novo.y - float(o.h) * 0.5, 0.01)
		o.x = snappedf(novo.x + d.x, 0.01)
		o.y = snappedf(novo.y + d.y, 0.01)
	for par in c.pontos:
		var alvo = par[0]
		alvo[par[1]] = _a(f.call(_v(alvo[par[1]])))


## Arrastar o prédio leva junto o que estava nele quando o arraste começou (e não o que for
## encontrando pelo caminho).
func mover_predio(i: int, novo: Vector2i) -> void:
	var b: Dictionary = predios[i]
	if not _movendo or int(_conteudo.get("i", -1)) != i:
		_conteudo = _capturar(i)
	var de := Vector2(float(b.x), float(b.y))
	super(i, novo)
	var d := Vector2(float(b.x), float(b.y)) - de
	if d != Vector2.ZERO:
		_levar(_conteudo, func(p: Vector2) -> Vector2: return p + d, false)


func _clicar(p: Vector2, alt: bool) -> void:
	_conteudo = {}
	super(p, alt)


# ------------------------------------------------------------ criar e renomear casas
## Lista dos modelos de casa com a figura de cada um.
func _escolha_predio(modelos: Array) -> void:
	var ops: Array = []
	for t in modelos:
		var arq := "res://assets/objetos/%s_frente.png" % t
		var medida: Dictionary = tipos.get(t, {})
		var rot: String = str(NOMES_TIPO.get(t, t))
		if medida.has("w"):
			rot += " · %d×%d" % [int(medida.w), int(medida.h)]
		ops.append([t, rot, load(arq) if ResourceLoader.exists(arq) else null])
	painel.add_child(_rotulo("Modelo da casa nova:"))
	painel.add_child(_escolha_visual("predio", ops, predio_novo, func(v): predio_novo = v))


func _campos_nome(b: Dictionary) -> void:
	_campo("Nome da casa (placa na porta, aparece no jogo)", str(b.get("nome", "")), func(t):
		renomear(b, t))
	if IDS_DO_JOGO.has(str(b.id)) or b.has("venda"):  # quem comprou é lembrado pelo identificador
		painel.add_child(_rotulo("Identificador: %s (o jogo usa este, não muda)" % b.id, Color(0.6, 0.6, 0.6)))
	else:
		_campo("Identificador interno (sem espaços)", str(b.id), func(t):
			trocar_id(b, t))
	_campos_venda(b)


## Casa à venda para os jogadores: preço e espaços do baú.
func pode_vender(b: Dictionary) -> bool:
	var id := str(b.id)
	return not ["templo", "loja", "guilda", "salao", "ferraria"].has(id) and not BANCADAS.has(id) and not _lojas_int().has(id) \
		and str(b.tipo).begins_with("cas")


func por_a_venda(b: Dictionary, ligar: bool, preco := 2000, espacos := 50) -> bool:
	if not pode_vender(b):
		return false
	marcar()
	if ligar:
		b["venda"] = {"preco": maxi(0, preco), "espacos": clampi(espacos, 1, 2000)}
	else:
		b.erase("venda")
	return true


func _campos_venda(b: Dictionary) -> void:
	if HouseStore.CASAS.has(str(b.id)) and not b.has("venda"):
		painel.add_child(_rotulo("Já é uma casa à venda (preço em Monstros, personagens e jogo → Casas à venda).", Color(0.6, 0.6, 0.6)))
		return
	if not pode_vender(b):
		return
	var cb := CheckBox.new()
	cb.text = "À venda para os jogadores"
	cb.button_pressed = b.has("venda")
	cb.toggled.connect(func(v):
		por_a_venda(b, v)
		_montar_painel.call_deferred())
	painel.add_child(cb)
	if not b.has("venda"):
		return
	var v: Dictionary = b.venda
	var caixas: Array = []
	for par in [["Preço (ouro) ", "preco", 1000000], ["Espaços do baú ", "espacos", 2000]]:
		var sp := SpinBox.new()
		sp.max_value = par[2]
		sp.min_value = 0 if par[1] == "preco" else 1
		sp.value = float(v[par[1]])
		sp.prefix = par[0]
		painel.add_child(sp)
		caixas.append(sp)
	for sp in caixas:
		sp.value_changed.connect(func(_x):
			marcar()
			b.venda = {"preco": int(caixas[0].value), "espacos": int(caixas[1].value)})


func renomear(b: Dictionary, nome: String) -> void:
	var limpo := nome.strip_edges().left(24)
	if limpo == "":
		b.erase("nome")
	else:
		b["nome"] = limpo


## Muda o identificador e tudo o que aponta para ele (quem mora e quem dorme ali).
func trocar_id(b: Dictionary, novo: String) -> bool:
	var limpo := novo.strip_edges().to_lower().replace(" ", "_")
	var antigo := str(b.id)
	if limpo == antigo:
		return true
	if limpo == "" or IDS_DO_JOGO.has(limpo) or IDS_DO_JOGO.has(antigo) or predios.any(func(o): return str(o.id) == limpo):
		_diz("Identificador \"%s\" não pode ser usado." % limpo)
		return false
	b.id = limpo
	for m in cidade.get("moradores", []):
		if str(m.get("casa", "")) == antigo:
			m.casa = limpo
	var dorme: Dictionary = cidade.get("dorme", {})
	for quem in dorme:
		if str(dorme[quem]) == antigo:
			dorme[quem] = limpo
	return true


# ------------------------------------------------------------ ferramenta e painel
func _usar_ferramenta(chave: String) -> void:
	super(chave)
	if chave != "movel":
		return
	if not visao_jogo:  # só dá para arrumar vendo o que tem dentro
		await ver_como_no_jogo(true)
	mostrar_telhados(false)
	_btn_telhado.set_pressed_no_signal(false)
	zoom = maxf(zoom, 1.1)
	tela.queue_redraw()


func _montar_painel() -> void:
	super()
	if ferramenta != "movel":
		return
	painel.add_child(_rotulo("Arraste os móveis, enfeites e bancadas de qualquer casa. Del apaga o móvel. Para pôr um novo, escolha abaixo e clique dentro da casa."))
	var ops: Array = [["", "Só mover (não criar)", null]]
	var nomes: Array = []
	for f in DirAccess.open("res://assets/objetos").get_files():
		var n := f.trim_suffix(".import").trim_suffix(".png")
		if n.begins_with("mov_") and not nomes.has(n) and not n.ends_with(".json"):
			nomes.append(n)
	nomes.sort()
	for n in nomes:
		ops.append([n, n.trim_prefix("mov_").replace("_", " "), call("_tex_obj", n)])
	painel.add_child(_escolha_visual("movel", ops, movel_novo, func(v): movel_novo = v, 3))


func _painel_sel() -> void:
	if not DENTRO.has(str(sel.tipo)):
		super()
		return
	var i: int = sel.i
	var b: Dictionary = predios[i]
	painel.add_child(HSeparator.new())
	painel.add_child(_rotulo("%s · %s" % [str(sel.get("nome", sel.tipo)).capitalize(), b.id], Color(1, 0.82, 0.4)))
	if str(sel.tipo) == "movel":
		var m: Array = lista_dentro(i, "moveis")[sel.k]
		painel.add_child(previa(call("_tex_obj", str(m[0])), ""))
		var cb := CheckBox.new()
		cb.text = "O personagem não atravessa"
		cb.button_pressed = m.size() > 5 and int(m[5]) == 1
		cb.toggled.connect(func(v):
			marcar()
			var meu: Array = lista_propria(i, "moveis")[sel.k]
			if meu.size() < 6:
				meu.append(0)
			meu[5] = 1 if v else 0)
		painel.add_child(cb)
		painel.add_child(_botao("Girar (R)", girar))
		painel.add_child(_botao("Apagar (Del)", apagar))
	elif str(sel.tipo) == "bancada":
		painel.add_child(_botao("Girar (R)", girar))
	elif str(sel.tipo) == "enfeite":
		painel.add_child(_botao("Girar (R)", girar))
		painel.add_child(_botao("Apagar (Del)", apagar))
	painel.add_child(_botao("Voltar esta casa à arrumação padrão", arrumacao_padrao.bind(i)))
