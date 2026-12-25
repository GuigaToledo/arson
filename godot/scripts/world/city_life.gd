class_name CityLife
extends Node
## Rotina dos moradores da cidade pela hora do jogo (a mesma para todos os jogadores):
##   dia (06h–18h): cada um nos seus afazeres, como sempre
##   fim de tarde (18h–23h30): roda na praça da fogueira, com o bardo e fofocas
##   madrugada (23h30–06h): cada um em casa
## O caminho segue as ruas (ruas.gd): porta de casa → rua → praça.

const Ruas := preload("res://scripts/world/ruas.gd")
const FOFOCAS := [
	"Viu os acampamentos lá fora? Dizem que tem baú cheio.",
	"O Brann aumentou o preço da poção de novo, aposto.",
	"Minha prima jura que viu a água soltar faísca depois de um raio.",
	"Fogo no mato com vento... ninguém apaga.",
	"A Elyra tem pedido novo no balcão todo dia.",
	"Os guardas do portão não dormem. Eu já conferi.",
	"Mais uma rodada de música, Bento!",
	"Lá no vulcão, até a pedra queima.",
	"Quem cai lá fora sozinho volta carregando prejuízo.",
	"Amanhã eu conserto aquele telhado. Amanhã.",
]
const CANCAO := [
	"♪ Quatro magos cruzaram o mar... ♪",
	"♪ Um trazia fogo, outro o luar das águas... ♪",
	"♪ O vento levou o nome do terceiro... ♪",
	"♪ E a terra guardou o último inteiro ♪",
	"♪ Acende a fogueira, que a noite é longa ♪",
	"♪ O dragão ronca, a muralha é de pedra ♪",
]

var mapa: Node2D  # a ilha
var moradores: Array = []  # {npc, casa, dia: Array, estado}
var bardo: Npc
var conversas: Node          # os moradores conversando entre si
var _luz: PointLight2D
var _estado := ""
var _t := 0.0
var _fala_t := 3.0
var _verso := 0


## "dia", "praca" ou "casa" para uma fase do relógio do jogo.
static func periodo(fase: float) -> String:
	if fase >= 0.6 and fase < 0.82:
		return "praca"
	if fase >= 0.82:
		return "casa"
	return "dia"


func registrar(n: Npc, casa: String) -> void:
	moradores.append({"npc": n, "casa": casa, "dia": n.waypoints.duplicate(), "pos": n.position, "face": n.idle_facing, "vel": n.walk_speed})


func _ready() -> void:
	var fogo_em := CityData.praca()
	mapa.piece("fogueira", fogo_em, fogo_em - Vector2(0.4, 0.4), Vector2(0.8, 0.8))
	_luz = LightKit.make(Color(1.0, 0.58, 0.22), 0.0, 1.8, false, 0.25)
	_luz.position = Iso.to_screen(fogo_em) + Vector2(0, -24)
	mapa.add_child(_luz)
	conversas = load("res://scripts/world/conversas.gd").new()
	conversas.mapa = mapa
	add_child(conversas)


func _casa_pontos(i: int) -> Dictionary:
	var b: Building = mapa.predios.get(str(moradores[i].casa))
	if b == null:
		return {}
	var lado := 1.0 if i % 2 == 0 else -1.0
	var dentro: Vector2 = b.npc_spot() + b.local(Vector2(0.9 * lado, 0.2))
	if b.repouso is Array:
		dentro = b.og + b.local(Vector2(float(b.repouso[0]) + 0.45 * lado, float(b.repouso[1]) + 0.1))
	return {"dentro": dentro, "porta_in": b.porta(-0.8), "porta_out": b.porta(0.9), "predio": b}


func _lugar_praca(i: int) -> Vector2:
	var ang := TAU * i / maxi(1, moradores.size()) + 0.25
	var r: float = [2.2, 3.2, 4.0][i % 3]
	return CityData.praca() + Vector2(cos(ang), sin(ang)) * r


## Caminho (em tiles) de onde o morador está até o destino do período.
func _caminho(i: int, destino: String) -> Array:
	var m: Dictionary = moradores[i]
	var n: Npc = m.npc
	var c := _casa_pontos(i)
	var onde := Iso.to_grid(n.global_position)
	var pts: Array = []
	var dentro_de_casa: bool = not c.is_empty() and Rect2(c.predio.og, c.predio.rect.size).has_point(onde)
	if destino == "casa" and dentro_de_casa:
		return [c.dentro]
	if dentro_de_casa:
		pts.append(c.porta_in)
		pts.append(c.porta_out)
		onde = c.porta_out
	var fim: Vector2
	var predio = null            # termina dentro desta casa
	match destino:
		"praca": fim = _lugar_praca(i)
		"casa":
			if c.is_empty():
				return []
			predio = c
		_:
			fim = Iso.to_grid(m.pos)
			if not c.is_empty() and Rect2(c.predio.og, c.predio.rect.size).has_point(fim):
				predio = c
	pts.append_array(Ruas.caminho(mapa, onde, fim if predio == null else c.porta_out))
	if predio == null:
		pts.append(fim)          # o lugar dele pode ficar encostado numa barraca, fora da grade das ruas
	if predio != null:
		pts.append_array([c.porta_out, c.porta_in, c.dentro if destino == "casa" else fim])
	return pts


## Manda todos para o período. instantaneo = já aparecem no lugar (ao entrar no jogo).
func aplicar(per: String, instantaneo: bool) -> void:
	_estado = per
	for i in moradores.size():
		var m: Dictionary = moradores[i]
		var n: Npc = m.npc
		if not is_instance_valid(n):
			continue
		var pts := _caminho(i, per)
		if per == "casa" and pts.is_empty():
			continue
		n.waypoints = []
		var chegar := func():
			if per == "dia":
				n.waypoints = (m.dia as Array).duplicate()
				n.idle_facing = m.face
				n._wp = 0
			elif per == "praca":
				n.idle_facing = Iso.dir_from_vector(Iso.to_screen(CityData.praca()) - n.global_position)
			else:
				n.idle_facing = "S"
		if instantaneo:
			if per != "dia" and not pts.is_empty():
				n.global_position = Iso.to_screen(pts[pts.size() - 1])
				n.parar_caminho()
				chegar.call()
		else:
			n.walk_speed = maxf(70.0, float(m.vel))
			n.ir_por(pts.map(func(p): return Iso.to_screen(p)), chegar)
	_bardo(per == "praca")
	_luz.energy = 1.1 if per != "dia" else 0.0
	_luz.base_energy = _luz.energy


func _bardo(tocando: bool) -> void:
	if tocando and bardo == null:
		bardo = Npc.new().configure("Bento, o Bardo", {}, [], "S")
		bardo.body_path = "res://assets/npcs/bardo/sprites.json"
		bardo.position = Iso.to_screen(CityData.praca() + Vector2(-1.5, -0.2))
		bardo.idle_facing = "E"
		bardo.facing = "E"
		bardo.falas = ["Música é a única magia que não gasta mana.", "Toda noite eu canto aqui, ao lado da fogueira. Fique um pouco.",
			"Se derrotar o dragão, volte: quero compor sobre isso."]
		bardo.role = "morador"
		bardo.add_to_group("npcs")
		mapa.entities.add_child(bardo)
		var notas := MusicNotes.new()
		bardo.add_child(notas)
	elif not tocando and bardo != null:
		bardo.queue_free()
		bardo = null


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 1.0
		for m in moradores:
			if is_instance_valid(m.npc) and not m.npc.is_physics_processing():
				m.npc.adiantar(1.0)
		var per := periodo(DayNight.now_phase())
		if per != _estado:
			aplicar(per, _estado == "")
	if _estado != "praca" or mapa.player == null:
		return
	_fala_t -= delta
	if _fala_t > 0.0:
		return
	_fala_t = randf_range(3.5, 6.0)
	var p: Vector2 = mapa.player.global_position
	if Rules.gdist(p, Iso.to_screen(CityData.praca())) > 13.0:
		return
	if bardo != null and randf() < 0.5:
		CombatText.add(bardo.global_position + Vector2(0, -105), CANCAO[_verso % CANCAO.size()], Color(1.0, 0.85, 0.5), true)
		_verso += 1
		return
	if not conversas.agora.is_empty() or randf() < 0.6:
		return      # estão conversando: ninguém fala por cima
	var perto: Array = moradores.filter(func(m): return is_instance_valid(m.npc) and not m.npc.andando() and Rules.gdist(m.npc.global_position, Iso.to_screen(CityData.praca())) < 6.0)
	if perto.is_empty():
		return
	var quem: Npc = perto[randi() % perto.size()].npc
	var linhas := FOFOCAS.duplicate()
	HouseStore.carregar()
	for id in HouseStore.donas:
		linhas.append("Souberam? A %s foi comprada!" % HouseStore.dados(id)[0])
	quem.fala = str(linhas[randi() % linhas.size()])
	quem.fala_ate = Time.get_ticks_msec() + 5000


## Notas musicais subindo do bardo.
class MusicNotes:
	extends Node2D
	var _t := 0.0

	func _ready() -> void:
		z_index = 5

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		var f := ThemeDB.fallback_font
		for i in 4:
			var k := fmod(_t * 0.4 + i * 0.25, 1.0)
			var p := Vector2(sin(_t * 2.0 + i * 1.7) * 14.0 + 12.0 + i * 3.0, -60.0 - k * 48.0)
			var cor := Color(1.0, 0.86, 0.45, 1.0 - k)
			draw_string_outline(f, p, "♪" if i % 2 == 0 else "♫", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 4, Color(0, 0, 0, 1.0 - k))
			draw_string(f, p, "♪" if i % 2 == 0 else "♫", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, cor)
