extends RefCounted
## Ilhas do Fim (níveis 250 a 500): um mapa à parte (data/maps/ilhas.txt), encostado a leste do
## mapa principal e separado por mar; só se chega pelo portal do lado oeste da cidade.
## Os dois arquivos são gerados por ferramentas/gerar_ilhas.py. Sem class_name: quem usa faz preload.

const MAPA := "res://data/maps/ilhas.txt"
const Portal := preload("res://scripts/world/portal.gd")
const RAIO_SEGURO := 7.0

static var _dados := {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/ilhas.json"))
		if d is Dictionary:
			_dados = d
		else:
			push_error("ilhas.json inválido")
			_dados = {"x0": 0, "ilhas": []}
	return _dados


static func ponto(chave: String) -> Vector2:
	var p: Array = dados().get(chave, [0, 0])
	return Vector2(float(p[0]), float(p[1]))


static func anexar(map: WorldMap) -> void:
	if not dados().get("ilhas", []).is_empty():
		map.anexar(MAPA, int(dados().x0))


## Praça de chegada: ninguém ataca nem é atacado.
static func seguro(gp: Vector2) -> bool:
	return gp.distance_to(ponto("chegada")) <= RAIO_SEGURO


## Distância ao centro da ilha em "raios" (1 = borda).
static func _distancia(ilha: Dictionary, gp: Vector2) -> float:
	var c: Array = ilha.centro
	var r: Array = ilha.raios
	return Vector2((gp.x - float(c[0])) / float(r[0]), (gp.y - float(c[1])) / float(r[1])).length()


## Nome da ilha onde está o ponto ("" no mar e nas pontes entre elas).
static func nome(gp: Vector2) -> String:
	for ilha: Dictionary in dados().get("ilhas", []):
		if _distancia(ilha, gp) <= 1.12:
			return str(ilha.nome)
	return ""


## Monstros das ilhas, sorteados por tile (iguais em todos os jogadores). Chamar depois de todos
## os outros, para não mudar o índice dos monstros do mapa principal.
static func povoar(isl: Node2D, n: int) -> int:
	var map: WorldMap = isl.map
	var chegada := ponto("chegada")
	var densidade := Ajustes.geral("monstros_no_mapa")
	for ilha: Dictionary in dados().get("ilhas", []):
		var c := Vector2(float(ilha.centro[0]), float(ilha.centro[1]))
		var r := Vector2(float(ilha.raios[0]), float(ilha.raios[1]))
		var tipos: Array = ilha.monstros
		var menores: Array = ilha.get("menores", [])
		var lugares: Array = menores.map(func(mn): return Vector2(float(mn.pos[0]), float(mn.pos[1])))
		for y in range(maxi(0, int(c.y - r.y)), mini(map.h, int(c.y + r.y) + 1)):
			for x in range(maxi(map.base_w, int(c.x - r.x)), mini(map.w, int(c.x + r.x) + 1)):
				var gp := Vector2(x + 0.5, y + 0.5)
				if map.tile_rand(x, y, 91) >= float(ilha.dens) * densidade:
					continue
				if _distancia(ilha, gp) > 0.93 or not map.walkable_grid(gp):
					continue
				if gp.distance_to(chegada) < 16.0 or gp.distance_to(c) < 9.0 or lugares.any(func(l): return gp.distance_to(l) < 8.0):
					continue
				var t := str(tipos[int(map.tile_rand(x, y, 92) * tipos.size()) % tipos.size()])
				var m := Monster.new().configure(t, Iso.to_screen(gp), map.tile_rand(x, y, 31) < Ajustes.geral("chance_elite"))
				m.name = "Ilha_%d" % n
				m.idx = n
				isl.entities.add_child(m)
				n += 1
		n = _chefe(isl, str(ilha.chefe), c, ilha, n)
		for k in menores.size():
			n = _chefe(isl, str(menores[k].tipo), lugares[k], ilha, n)
	return n


static func _chefe(isl: Node2D, tipo: String, ponto_chefe: Vector2, ilha: Dictionary, n: int) -> int:
	var bp := ponto_chefe if isl.map.walkable_grid(ponto_chefe) else Vector2(isl._free_tile(ponto_chefe))
	var chefe := Monster.new().configure(tipo, Iso.to_screen(bp))
	chefe.name = "Chefe_%d" % n
	chefe.idx = n
	isl.entities.add_child(chefe)
	return isl._spawn_reservas_chefe(chefe, {"nome": ilha.nome, "tabela": {".": ilha.monstros}}, bp, n + 1)


## Portal da cidade (ida) e o da praça de chegada (volta).
static func portais(isl: Node2D) -> void:
	if dados().get("ilhas", []).is_empty():
		return
	var cidade := ponto("portal_cidade")
	var chegada := ponto("chegada")
	var volta := chegada + Vector2(-4.0, 0.0)
	var nivel := int(dados().get("nivel_recomendado", 250))
	var ida := Portal.new()
	ida.name = "PortalIlhas"
	ida.montar(isl, cidade, chegada, "Ilhas do Fim (nível %d+)" % nivel, nivel)
	var retorno := Portal.new()
	retorno.name = "PortalCidade"
	retorno.cor = Color(0.25, 0.85, 0.8)
	retorno.montar(isl, volta, cidade + Vector2(3.0, 0.0), "Voltar à cidade", 0)
