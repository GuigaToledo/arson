## O cenário do jogo dentro do editor: usa as mesmas funções da ilha (chão, prédios, muralhas,
## vegetação, objetos, estações, pessoas e monstros) com os dados que o editor tem na memória.
## Sem jogador, telas, rede nem gravação. Nada aqui se mexe: é uma foto viva do mapa.
extends "res://scripts/world/island.gd"

const PREVIA_MAPA := "user://previa_mundo.txt"
const PEDACO_PREVIA := 12
const OficinaJ := preload("res://scripts/world/oficina.gd")
const ViagemJ := preload("res://scripts/world/viagem.gd")

var camada_predios: Node2D
var camada_muros: Node2D
var camada_enfeites: Node2D
var camada_mato: Node2D
var camada_recursos: Node2D
var camada_gente: Node2D
var camada_bichos: Node2D
var _raiz_ents: Node2D
var _marca_predio := {}
var _partes_predio := {}
var _mato: Node
var _pedacos := {}      # Vector2i -> nós de vegetação
var _vida := {}         # Vector2i -> nós de monstros
var _spawns: Array = []
var _spawns_por_pedaco := {}
var _luz: CanvasModulate
var _sol: DirectionalLight2D
var _ed


## Substitui o _ready da ilha: aqui só se prepara o palco.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED  # ninguém anda, ataca nem toca som
	_luz = CanvasModulate.new()
	_luz.color = DayNight.C_DAY
	add_child(_luz)
	_sol = DirectionalLight2D.new()
	_sol.color = Color(1.0, 0.85, 0.65)
	_sol.energy = 0.38
	_sol.rotation_degrees = 35.0
	add_child(_sol)
	fundos = Node2D.new()
	add_child(fundos)
	_raiz_ents = Node2D.new()
	_raiz_ents.y_sort_enabled = true
	add_child(_raiz_ents)
	entities = _raiz_ents


func _process(_delta: float) -> void:
	pass


func noite(ligada: bool) -> void:
	_luz.color = DayNight.C_NIGHT if ligada else DayNight.C_DAY
	_sol.energy = 0.06 if ligada else 0.38


func _nova_camada(antiga: Node2D) -> Node2D:
	if antiga != null:
		antiga.free()
	var n := Node2D.new()
	n.y_sort_enabled = true
	_raiz_ents.add_child(n)
	return n


## Terreno: o mapa do editor vira o mesmo mapa que o jogo lê.
func montar_chao(linhas_: PackedStringArray) -> void:
	var f := FileAccess.open(PREVIA_MAPA, FileAccess.WRITE)
	f.store_string("\n".join(linhas_) + "\n")
	f.close()
	map = WorldMap.load_file(PREVIA_MAPA)
	var velho := get_node_or_null("Chao")
	if velho:
		velho.free()
	_build_ground()


func _usar_dados(ed) -> void:
	_ed = ed
	CityData._d = ed.cidade.duplicate(true)
	continente = ed.continente


## Prédios, móveis, enfeites e bancadas. Só o prédio que mudou é montado de novo.
func montar_predios(ed) -> void:
	_usar_dados(ed)
	if camada_predios == null:
		camada_predios = _nova_camada(null)
	var vivos := {}
	for d in ed.predios:
		var ident := str(d["id"])
		vivos[ident] = true
		var marca := hash(d)
		if _marca_predio.get(ident) == marca:
			continue
		_soltar_predio(ident)
		_marca_predio[ident] = marca
		var cont := Node2D.new()  # tudo do prédio fica aqui dentro: apagar é uma linha
		cont.y_sort_enabled = true
		camada_predios.add_child(cont)
		var fundo := Node2D.new()
		fundos.add_child(fundo)
		var b := Building.new()
		b.id = ident
		b.tipo = str(d["tipo"])
		b.rect = Rect2(float(d["x"]), float(d["y"]), float(d["w"]), float(d["h"]))
		b.sem_porta = not bool(d.get("porta", true))
		b.giro = bool(d.get("giro", false))
		b.usar_arrumacao(d)
		add_child(b)
		b.build(cont, fundo, cont)
		predios[ident] = b
		_partes_predio[ident] = [b, cont, fundo]
		entities = cont
		if ident in ["ferraria", "vila_ferraria"]:
			OficinaJ.montar(self, b)
		for bc in ed.BANCADAS.get(ident, []):
			OficinaJ.bancada(self, b, false, str(bc[0]), str(bc[1]), Vector2(-1, -1), int(bc[2]))
		entities = _raiz_ents
	for ident in _partes_predio.keys():
		if not vivos.has(ident):
			_soltar_predio(ident)
	telhados(telhados_visiveis)


func _soltar_predio(ident: String) -> void:
	if not _partes_predio.has(ident):
		return
	for n in _partes_predio[ident]:
		if is_instance_valid(n):
			n.free()
	_partes_predio.erase(ident)
	_marca_predio.erase(ident)
	predios.erase(ident)


## Muralhas, torres e portões (percorre o mapa inteiro: só quando o terreno ou um portão muda).
func montar_muros(ed) -> void:
	_usar_dados(ed)
	camada_muros = _nova_camada(camada_muros)
	entities = camada_muros
	_build_muralhas()
	_build_portoes()


## Estações, lampiões, objetos, estátua e portais de campo.
func montar_enfeites(ed) -> void:
	_usar_dados(ed)
	ContinentDecor.clareiras.clear()
	camada_enfeites = _nova_camada(camada_enfeites)
	entities = camada_enfeites
	OficinaJ.pedras(self)
	OficinaJ.criadouro(self)
	OficinaJ.plantacao(self)
	load("res://scripts/world/cemiterio.gd").montar(self)
	var vila: Dictionary = CityData.tudo().get("vila", {})
	for chave in ["criadouro", "plantacao"]:
		if vila.get(chave) is Array:
			OficinaJ.sitio_em(self, chave, 0, CityData.v(vila[chave]))
	for c: Vector2 in CityData.pontos(CityData.lista("lampioes")):
		if not map.walkable_grid(c):
			continue
		var post := piece("lampiao", c, c - Vector2(0.07, 0.07), Vector2(0.14, 0.14), false, false)
		var l := LightKit.make(Color(1.0, 0.65, 0.3), 1.0, 1.7, false, 0.12)
		l.range_item_cull_mask = 3
		l.position = post.tex_foot + Vector2(23, -96)
		post.add_child(l)
	for o: Dictionary in CityData.lista("objetos"):
		var col := Vector2(float(o.cx), float(o.cy))
		var tam := Vector2(float(o.w), float(o.h))
		if not map.walkable_grid(col + tam * 0.5):
			continue
		piece(str(o.nome), Vector2(float(o.x), float(o.y)), col, tam, bool(o.get("flip", false)), bool(o.get("sombra", true)), float(o.get("escala", 1.0)))
	var praca := CityData.praca() + Vector2(-7, -5)
	if map.walkable_grid(praca):
		piece("estatua", praca, praca - Vector2(0.65, 0.65), Vector2(1.3, 1.3))
	var Portal_ = load("res://scripts/world/portal.gd")
	for nome in ed._portais_campo:
		var tile: Vector2 = _free_tile(ed._portais_campo[nome])
		var p: Node2D = Portal_.new()
		p.cor = Color(0.3, 0.9, 0.7)
		p.montar(self, tile, tile, "Portal: " + str(nome), 0)


## Minérios, árvores de madeira, colmeias e cardumes, com os dados que o editor tem na memória.
func montar_recursos(ed) -> void:
	camada_recursos = _nova_camada(camada_recursos)
	var Rocha := load("res://scripts/world/rocha.gd")
	for par in [["rochas", Rocha.metais()], ["arvores", Rocha.madeiras()]]:
		for r in ed.naturais[par[0]]:
			if par[1].has(str(r[0])):
				var o: Node2D = Rocha.new()
				o.metal = par[1][str(r[0])]
				o.position = Iso.to_screen(Vector2(float(r[1]), float(r[2])))
				camada_recursos.add_child(o)
	for c in ed.naturais.colmeias:
		var o: Node2D = load("res://scripts/world/colmeia.gd").new()
		o.faixa = int(c[0])
		o.position = Iso.to_screen(Vector2(float(c[1]), float(c[2])))
		camada_recursos.add_child(o)
	var Cardume := load("res://scripts/world/cardume.gd")
	for l in ed.naturais.pesqueiros:
		var peixes: Array = l.peixes.map(func(id): return Cardume.especie(str(id))).filter(func(e): return not e.is_empty())
		if peixes.is_empty():
			continue
		for q in l.pts:      # no editor aparecem todos os pontos de uma vez
			var o: Node2D = Cardume.new()
			o.peixes = peixes
			o.pts = [q]
			o._por()
			camada_recursos.add_child(o)


## Monstros: só são criados perto do que está na tela.
func montar_bichos(ed) -> void:
	_usar_dados(ed)
	camada_bichos = _nova_camada(camada_bichos)
	_vida = {}
	_spawns = ed.spawns.duplicate(true)
	for r in ed.regioes:
		for ch in r.get("chefes", []):
			_spawns.append({"tipo": ch.tipo, "pos": ch.pos, "elite": false})
	_spawns_por_pedaco = {}
	for s in _spawns:
		var gp := CityData.v(s.get("pos", [0, 0]))
		var c := Vector2i(floori(gp.x / PEDACO_PREVIA), floori(gp.y / PEDACO_PREVIA))
		if not _spawns_por_pedaco.has(c):
			_spawns_por_pedaco[c] = []
		_spawns_por_pedaco[c].append(s)


## Moradores, guardas, viajante e pescador, parados no começo da rota.
func montar_gente(ed) -> void:
	_usar_dados(ed)
	camada_gente = _nova_camada(camada_gente)
	entities = camada_gente
	for m: Dictionary in CityData.lista("moradores"):
		var lugar: Vector2 = ed.lugar_morador(m) if m.has("casa") else CityData.v(m.rota[0])
		_pessoa(str(m.nome), str(m.modelo), lugar)
	for g: Dictionary in ed.gente_da_vila():
		_pessoa(str(g.nome), str(g.modelo), CityData.v(g.rota[0]) if g.has("rota") else ed.lugar_morador(g))
	for gd: Dictionary in CityData.lista("guardas"):
		_pessoa(str(gd.nome), "guarda", CityData.v(gd.rota[0]))
	var viajante: Array = CityData.tudo().get("viajante", [])
	if not viajante.is_empty():
		_pessoa("Viajante", "viajante", CityData.v(viajante[0]))
	_pessoa("Marlon, o Pescador", "barqueiro", CityData.v(CityData.tudo().get("pescador", [28.0, 147.3])))


func _pessoa(nome: String, modelo: String, gp: Vector2) -> void:
	var n := Npc.new().configure(nome, {}, [], "S")
	n.body_path = _corpo_npc(modelo)
	n.position = Iso.to_screen(gp)
	entities.add_child(n)
	n.carregar_corpo()  # no jogo o desenho só carrega com o jogador perto


## Monta a vegetação e os monstros dos pedaços que aparecem na tela (`area` em tiles) e solta
## os que ficaram longe. `por_vez` limita o trabalho de cada quadro.
func atualizar_vista(area: Rect2, por_vez := 4) -> int:
	if map == null or camada_bichos == null:
		return 0
	if _mato == null:
		camada_mato = _nova_camada(null)
		_mato = ContinentDecor.new()
		_mato.ilha = self
		add_child(_mato)
	var de := Vector2i(floori(area.position.x / PEDACO_PREVIA), floori(area.position.y / PEDACO_PREVIA))
	var ate := Vector2i(floori(area.end.x / PEDACO_PREVIA), floori(area.end.y / PEDACO_PREVIA))
	# muito afastado não dá para ver árvore nem bicho: limita a quantidade de pedaços
	if (ate.x - de.x + 1) * (ate.y - de.y + 1) > 120:
		return 0
	var meio := (de + ate) / 2
	var faltam: Array = []
	for cy in range(de.y, ate.y + 1):
		for cx in range(de.x, ate.x + 1):
			if not _pedacos.has(Vector2i(cx, cy)) or not _vida.has(Vector2i(cx, cy)):
				faltam.append(Vector2i(cx, cy))
	faltam.sort_custom(func(a, b): return Vector2(a - meio).length_squared() < Vector2(b - meio).length_squared())
	for c: Vector2i in faltam.slice(0, por_vez):
		if not _pedacos.has(c):
			_montar_mato(c)
		if not _vida.has(c):
			_montar_monstros(c)
	for c in _pedacos.keys():
		if c.x < de.x - 3 or c.x > ate.x + 3 or c.y < de.y - 3 or c.y > ate.y + 3:
			for n in _pedacos[c]:
				if is_instance_valid(n):
					n.free()
			_pedacos.erase(c)
	return faltam.size()


func _montar_mato(c: Vector2i) -> void:
	entities = camada_mato
	var antes := camada_mato.get_child_count()
	for y in range(c.y * PEDACO_PREVIA, (c.y + 1) * PEDACO_PREVIA):
		for x in range(c.x * PEDACO_PREVIA, (c.x + 1) * PEDACO_PREVIA):
			if x >= 0 and y >= 0 and x < map.w and y < map.h:
				_mato._tile(map, x, y)
	_pedacos[c] = camada_mato.get_children().slice(antes)


func _montar_monstros(c: Vector2i) -> void:
	entities = camada_bichos
	var lista: Array = []
	for s in _spawns_por_pedaco.get(c, []):
		var t := str(s.get("tipo", ""))
		if not Monster.TYPES.has(t):
			continue
		var gp := CityData.v(s.get("pos", [0, 0]))
		var tela_ := Iso.to_screen(gp)
		var m := Monster.new().configure(t, tela_, bool(s.get("elite", false)), 999, nivel_do_posto(t, tela_, gp, int(s.get("nivel", 0))))
		entities.add_child(m)
		m.carregar_corpo()  # no jogo o desenho só carrega com o jogador perto
		lista.append(m)
	_vida[c] = lista


## Terreno mudou: a vegetação é refeita.
func soltar_mato() -> void:
	if camada_mato != null:
		for n in camada_mato.get_children():
			n.free()
	_pedacos = {}


var telhados_visiveis := true


## Esconde telhados e fachadas, para ver e posicionar quem mora dentro das casas.
func telhados(ligados: bool) -> void:
	telhados_visiveis = ligados
	for b in predios.values():
		for t in b._tiras:
			t.visible = ligados


func contar() -> Dictionary:
	var mato := 0
	for c in _pedacos:
		mato += _pedacos[c].size()
	var bichos := 0
	for c in _vida:
		bichos += _vida[c].size()
	var cidade_n := 0
	for n in [camada_predios, camada_muros, camada_enfeites, camada_recursos]:  # prédios: um grupo cada
		cidade_n += n.get_child_count() if n else 0
	return {"predios": predios.size(), "cidade": cidade_n, "mato": mato, "monstros": bichos, "vida": camada_gente.get_child_count() if camada_gente else 0}
