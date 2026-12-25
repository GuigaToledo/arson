extends Node
## Conversas entre os moradores: dois que estão perto um do outro (na fogueira, no portão, ou que se cruzam na rua)
## param, se viram um para o outro e trocam algumas falas em balão. Só acontece perto do jogador deste computador;
## não muda nada no servidor. As falas ficam em data/conversas.json: "pares" (só entre aqueles dois), "guarda", "praca" e "rua".
## Sem class_name.

const PERTO := 13.0              # o jogador precisa estar a esta distância para ouvir
static var _d := {}
var mapa: Node2D
var agora := {}                  # a conversa em curso: {a, b, f, i, t, inicio}
var feitas := 0
var _espera := 4.0
var _descanso := {}              # dupla -> quando pode conversar de novo
var _usadas := {}                # fala já dita nesta sessão (volta a valer quando todas do grupo forem ditas)


static func dados() -> Dictionary:
	if _d.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/conversas.json"))
		_d = j if j is Dictionary else {"pares": []}
	return _d


static func nome_curto(n) -> String:
	return str(n.display_name).get_slice(",", 0)


func _process(delta: float) -> void:
	if mapa == null or mapa.player == null or NetSync.servidor():
		return
	if not agora.is_empty():
		_seguir(delta)
		return
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 2.5
	var par := _achar()
	if not par.is_empty():
		comecar(par[0], par[1])


func _livre(n) -> bool:
	return is_instance_valid(n) and n is Npc and n.visible and not n.dead and n._foe == null and not (NpcDialog.talking and NpcDialog.inst and NpcDialog.inst.npc == n)


## A casa onde a pessoa está ("" = na rua): ninguém conversa através da parede.
func _onde(n: Npc) -> String:
	var g := Iso.to_grid(n.global_position)
	for id in mapa.predios:
		var b = mapa.predios[id]
		if b != null and Rect2(b.og, b.rect.size).has_point(g):
			return str(id)
	return ""


func _achar() -> Array:
	var p: Vector2 = mapa.player.global_position
	var gente: Array = get_tree().get_nodes_in_group("npcs").filter(func(n): return _livre(n) and not n.sentado and not n.pescando and Rules.gdist(p, n.global_position) < PERTO)
	gente.shuffle()
	var t := Time.get_ticks_msec()
	for i in gente.size():
		for j in range(i + 1, gente.size()):
			var a: Npc = gente[i]
			var b: Npc = gente[j]
			var alcance := 6.8 if a.guarda and b.guarda else 3.4
			if Rules.gdist(a.global_position, b.global_position) > alcance or t < int(_descanso.get(_chave(a, b), 0)):
				continue
			if _onde(a) == _onde(b) and not opcoes(a, b).is_empty():
				return [a, b]
	return []


func _chave(a, b) -> String:
	var l := [nome_curto(a), nome_curto(b)]
	l.sort()
	return "%s|%s" % l


## As conversas que cabem a estes dois: [quem começa, falas].
func opcoes(a: Npc, b: Npc) -> Array:
	var r := []
	var na := nome_curto(a)
	var nb := nome_curto(b)
	for e: Dictionary in dados().get("pares", []):
		if na.ends_with(e.q[0]) and nb.ends_with(e.q[1]):
			r.append([a, b, e.f])
		elif na.ends_with(e.q[1]) and nb.ends_with(e.q[0]):
			r.append([b, a, e.f])
	var geral := ""
	if a.guarda and b.guarda:
		geral = "guarda"
	elif not a.guarda and not b.guarda and a.role == "morador" and b.role == "morador":
		geral = "praca" if CityLife.periodo(DayNight.now_phase()) == "praca" else "rua"
	if geral != "":
		for f: Array in dados().get(geral, []):
			r.append([a, b, f])
	return r


func comecar(a: Npc, b: Npc) -> void:
	var ops := opcoes(a, b)
	if ops.is_empty():
		return
	var novas := ops.filter(func(o): return not _usadas.has(str(o[2][0])))
	if novas.is_empty():
		for o in ops:
			_usadas.erase(str(o[2][0]))
		novas = ops
	# metade das vezes, a conversa própria daqueles dois (se ainda houver uma que não foi dita)
	var proprias := novas.filter(func(o): return dados().pares.any(func(e): return e.f[0] == o[2][0]))
	if not proprias.is_empty() and randf() < 0.65:
		novas = proprias
	var o: Array = novas[randi() % novas.size()]
	_usadas[str(o[2][0])] = true
	agora = {"a": o[0], "b": o[1], "f": o[2], "i": 0, "t": 0.6}
	_segurar(3000)


func _segurar(ms: int) -> void:
	var ate := Time.get_ticks_msec() + ms
	for par in [[agora.a, agora.b], [agora.b, agora.a]]:
		par[0].conversa_com = par[1]
		par[0].conversa_ate = ate


func _seguir(delta: float) -> void:
	var a = agora.a
	var b = agora.b
	if not _livre(a) or not _livre(b) or Rules.gdist(mapa.player.global_position, a.global_position) > PERTO + 6.0:
		_acabar()
		return
	agora.t -= delta
	if agora.t > 0.0:
		return
	if agora.i >= agora.f.size():
		_acabar()
		feitas += 1
		return
	var quem: Npc = a if agora.i % 2 == 0 else b
	var fala := texto(str(agora.f[agora.i]))
	var dura := 1.7 + fala.length() / 19.0
	quem.fala = fala
	quem.fala_ate = Time.get_ticks_msec() + int(dura * 1000.0) + 700
	_segurar(int(dura * 1000.0) + 1500)
	agora.i += 1
	agora.t = dura


func texto(f: String) -> String:
	var pl = mapa.player
	return f.replace("{jogador}", pl.display_name if pl.display_name != "" else "aquele aventureiro").replace("{nivel}", str(int(pl.level)))


func _acabar() -> void:
	for n in [agora.a, agora.b]:
		if is_instance_valid(n):
			n.conversa_ate = 0
			n.conversa_com = null
	if is_instance_valid(agora.a) and is_instance_valid(agora.b):
		_descanso[_chave(agora.a, agora.b)] = Time.get_ticks_msec() + randi_range(70, 130) * 1000
	agora = {}
	_espera = randf_range(3.0, 6.0) if CityLife.periodo(DayNight.now_phase()) == "praca" else randf_range(7.0, 14.0)
