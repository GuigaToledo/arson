extends Node
## As pessoas da Casa dos Ofícios no mundo (regras em game/empregados.gd). Quem está de serviço sai da casa, anda até a
## plantação, o criadouro, as pedras, a sua cozinha ou o estábulo, faz o gesto em cada lugar e leva o que juntou ao baú da sua casa.
## Longe da tela continua andando (npc.adiantar). Sem class_name: quem usa faz load.

const Emp := preload("res://scripts/game/empregados.gd")
const Ruas := preload("res://scripts/world/ruas.gd")
const Registro := preload("res://scripts/game/registro.gd")
const CASA := "casa_oficios"
## Onde cada um espera dentro da Casa dos Ofícios (quadrados a partir do canto).
const ESPERA := {"fazendeiro": Vector2(1.3, 2.3), "aranhas": Vector2(2.2, 4.4), "minerador": Vector2(1.2, 3.6), "cozinheiro": Vector2(6.6, 2.4),
	"pocoes": Vector2(6.9, 3.6), "estabulo": Vector2(5.6, 4.5), "lenhador": Vector2(2.7, 5.1), "pescador": Vector2(1.5, 4.5),
	"ajudante": Vector2(5.9, 3.3), "vendedor": Vector2(6.5, 4.4), "guarda": Vector2(3.4, 5.2)}
const GESTO := 1.25

var ilha: Node2D
var turno := {}         # id -> {"npc", "fila": passos, "espera": segundos, "volta": quando começou a leva}
var acelera := 1.0      # testes
var _t := 0.0
var _dormindo := 0.0
var _pedras := {}
var _linha: Node2D


func _ready() -> void:
	var b: Building = ilha.predios.get(CASA)
	if b == null:
		return
	for id: String in Emp.LISTA:
		var d: Dictionary = Emp.LISTA[id]
		var n := Npc.new().configure(d.nome, {}, [], "S")
		n.body_path = "res://assets/npcs/%s/sprites.json" % d.corpo
		n.walk_speed = 105.0
		n.position = Iso.to_screen(b.og + b.local(ESPERA[id]))
		n.set_meta("oficios", id)
		if id == "guarda":
			n.guarda = true
			n.run_speed = 150.0
		n.add_to_group("npcs")
		ilha.entities.add_child(n)
		turno[id] = {"npc": n, "fila": [], "espera": randf_range(2.0, 8.0), "volta": -9999.0, "ocupado": false, "onde": Vector2.ZERO, "parou": 0.0}


func _process(delta: float) -> void:
	_dormindo += delta
	if _dormindo >= 1.0:
		for id: String in turno:
			var n: Npc = turno[id].npc
			if is_instance_valid(n) and not n.is_physics_processing():
				n.adiantar(_dormindo)
		_dormindo = 0.0
	_t += delta
	if _t < 0.25:
		return
	var dt := _t * acelera
	_t = 0.0
	var pl = ilha.get("player")
	if pl == null or not is_instance_valid(pl):
		return
	Emp.atualizar(pl)
	for id: String in turno:
		var e: Dictionary = turno[id]
		if not is_instance_valid(e.npc):
			continue
		if e.ocupado:      # quem empacou no caminho (uma briga, uma porta) recomeça a viagem de onde está
			e.parou = e.parou + dt if e.onde.distance_to(e.npc.global_position) < 2.0 else 0.0
			e.onde = e.npc.global_position
			if e.parou > 25.0:
				e.parou = 0.0
				e.ocupado = false
				e.fila.clear()
				if id != "guarda":
					_levar(pl, id, e)
			continue
		if e.npc.conversa_ate > Time.get_ticks_msec():
			continue
		e.espera -= dt
		if e.espera > 0.0:
			continue
		if not e.fila.is_empty():
			_passo(pl, id, e)
		elif Emp.ativo(pl, id):
			_planejar(pl, id, e)
			if e.fila.is_empty():
				e.espera = 20.0
				_para_casa(id, e)
		else:
			e.espera = 3.0
			_para_casa(id, e)


## Faz o próximo passo da fila: {"vai": lugar} anda; {"olha": lugar, "faz": Callable, "seg"} faz o gesto e o serviço.
func _passo(pl, id: String, e: Dictionary) -> void:
	var p: Dictionary = e.fila.pop_front()
	if p.has("chama"):
		p.chama.call()
		return
	if p.has("vai"):
		e.ocupado = true
		e.npc.ir_por((p.vai as Array).map(func(q): return Iso.to_screen(q)), func(): e.ocupado = false)
		return
	if not Emp.ativo(pl, id):      # a diária acabou no meio: larga o que faltava, mas ainda entrega o que traz
		return
	e.npc.idle_facing = Iso.dir_from_vector(Iso.to_screen(p.olha) - e.npc.global_position)
	e.npc.facing = e.npc.idle_facing
	var seg: float = p.get("seg", GESTO)
	e.npc.play_action("mine", seg)
	e.espera = seg
	if p.has("faz"):
		e.fila.push_front({"chama": p.faz})


func _onde(n: Npc) -> Vector2:
	return Iso.to_grid(n.global_position)


## Pontos de onde ele está até `ate` (dentro de `destino`, se vier um prédio), saindo antes da casa onde estiver.
func _caminho(n: Npc, ate: Vector2, destino: Building = null) -> Array:
	var de := _onde(n)
	var pts := []
	for b: Building in ilha.predios.values():
		if Rect2(b.og, b.rect.size).has_point(de):
			if b == destino:
				return [ate]
			pts.append_array([b.porta(-0.8), b.porta(0.9)])
			de = b.porta(0.9)
			break
	if destino == null:
		pts.append_array(Ruas.caminho(ilha, de, ate))
		pts.append(ate)
	else:
		pts.append_array(Ruas.caminho(ilha, de, destino.porta(0.9)))
		pts.append_array([destino.porta(0.9), destino.porta(-0.8), ate])
	return pts


func _para_casa(id: String, e: Dictionary) -> void:
	var b: Building = ilha.predios[CASA]
	var alvo: Vector2 = b.og + b.local(ESPERA[id])
	if _onde(e.npc).distance_to(alvo) < 0.4:
		e.npc.idle_facing = "S"
		return
	e.fila.append({"vai": _caminho(e.npc, alvo, b)})


## A casa do jogador que tem o baú: a que ele escolheu para morar ou a primeira comprada.
func casa_dele(pl) -> Building:
	HouseStore.carregar()
	if HouseStore.donas.has(pl.casa) and ilha.predios.has(pl.casa):
		return ilha.predios[pl.casa]
	for c in HouseStore.donas:
		if ilha.predios.has(str(c)):
			return ilha.predios[str(c)]
	return null


## Ponto livre na frente de um móvel da casa e o centro dele. Vazio se não há o móvel.
static func na_frente(b: Building, nomes: Array, longe := Vector2.INF) -> Array:
	for nm: String in nomes:
		for m: Array in b.moveis():
			if str(m[0]) == nm:
				var c := Vector2(float(m[1]) + float(m[3]) * 0.5, float(m[2]) + float(m[4]) * 0.5)
				for v: Vector2 in [Vector2(0, float(m[4]) * 0.5 + 0.42), Vector2(float(m[3]) * 0.5 + 0.42, 0), Vector2(-float(m[3]) * 0.5 - 0.42, 0), Vector2(0, -float(m[4]) * 0.5 - 0.42)]:
					if _livre(b, c + v) and (longe == Vector2.INF or longe.distance_to(b.og + b.local(c + v)) > 1.0):
						return [b.og + b.local(c + v), b.og + b.local(c)]
	return []


static func _livre(b: Building, p: Vector2) -> bool:
	var t: Vector2 = b.rect.size
	if p.x < 0.5 or p.y < 0.5 or p.x > t.x - 0.5 or p.y > t.y - 0.5:
		return false
	for m: Array in b.moveis():
		if int(m[5]) == 1 and Rect2(float(m[1]), float(m[2]), float(m[3]), float(m[4])).grow(0.18).has_point(p):
			return false
	return true


func _levar(pl, id: String, e: Dictionary) -> void:
	e.fila.append({"chama": func():
		if Emp.carga(pl, id) <= 0:
			return
		var b := casa_dele(pl)
		if b == null:
			return
		var bau := na_frente(b, ["mov_bau"])
		if bau.is_empty():
			bau = [b.porta(-1.2), b.porta(-2.0)]
		e.fila.append({"vai": _caminho(e.npc, bau[0], b)})
		e.fila.append({"olha": bau[1], "seg": 0.8, "faz": func(): _entregou(pl, id, e)})})


func _entregou(pl, id: String, e: Dictionary) -> void:
	var txt: String = Emp.entregar(pl, id)
	if txt == "":
		return
	Registro.add("saque", "%s guardou no baú: %s" % [str(Emp.LISTA[id].nome).get_slice(",", 0), txt])
	if Rules.gdist(pl.global_position, e.npc.global_position) < 12.0:
		CombatText.add(e.npc.global_position + Vector2(0, -110), "No baú: " + txt, Color(0.78, 0.92, 0.66))


func _agora() -> float:
	return float(Time.get_ticks_msec()) / 1000.0 * acelera


func _planejar(pl, id: String, e: Dictionary) -> void:
	match id:
		"fazendeiro", "aranhas": _campo(pl, id, e)
		"minerador":
			if _na_hora(e):
				_mina(pl, e)
		"cozinheiro", "pocoes": _em_casa(pl, id, e)
		"estabulo": _baias(e)
		"lenhador":
			if _na_hora(e):
				_corta(pl, e)
		"pescador":
			if _na_hora(e):
				_pesca(pl, e)
		"ajudante":
			if Emp.a_fundir(pl) != "" and _na_hora(e):
				_malha(pl, e)
		"vendedor":
			if _na_hora(e):
				_vende(pl, e)
		"guarda": _ronda(pl, e)


## Uma leva a cada dez minutos para quem produz do nada.
func _na_hora(e: Dictionary) -> bool:
	if _agora() - float(e.volta) < Emp.VOLTA:
		return false
	e.volta = _agora()
	return true


## O sítio (world/sitio.gd) de um lugar da fazenda do jogador; o da vila inicial não conta.
func _sitio(tipo: String, lugar: int) -> Node2D:
	for s in get_tree().get_nodes_in_group("sitios"):
		if s.tipo == tipo and s.lugar == lugar and not s.fantasma and (lugar > 0 or ilha.FAZENDAS.has_point(Vector2i(Iso.to_grid(s.global_position)))):
			return s
	return null


func _campo(pl, id: String, e: Dictionary) -> void:
	var roca := id == "fazendeiro"
	for lugar: int in (Emp.Livros.lugares(pl) if roca else Emp.Aranhas.lugares(pl)):
		var s := _sitio("plantacao" if roca else "criadouro", lugar)
		if s == null:
			continue
		var servico := []
		if roca:
			servico = Emp.canteiros_a_cuidar(pl, lugar)
			servico = load("res://scripts/game/lida.gd").em_vaivem(servico, s.canteiro)
		else:
			var prontas: int = Emp.Aranhas.teias_prontas(pl, lugar)
			servico = range(mini(9, prontas))
		if servico.is_empty():
			continue
		var c := Iso.to_grid(s.global_position)
		var fora: Vector2 = c + Vector2(0, s.meia + 0.9)
		var porta: Vector2 = c + Vector2(0, s.meia - 0.4)
		e.fila.append({"chama": func(): e.fila.push_front({"vai": _caminho(e.npc, fora) + [porta]})})
		for k in servico.size():
			var i: int = servico[k]
			var alvo: Vector2 = c + (s.canteiro(i) if roca else s.armacao(i))
			e.fila.append({"vai": [alvo + Vector2(0, 0.46)]})
			e.fila.append({"olha": alvo, "faz": _colhe_papiro.bind(pl, s, i) if roca else _colhe_teia.bind(pl, s, i, servico.size() - k)})
		e.fila.append({"vai": [porta, fora]})
		break      # um sítio por viagem: leva ao baú e volta para o próximo
	if not e.fila.is_empty():
		_levar(pl, id, e)


func _colhe_papiro(pl, s: Node2D, i: int) -> void:
	if not is_instance_valid(s) or not Emp.contratado(pl, "fazendeiro"):
		return
	var pronta: bool = Emp.Livros.vagas_prontas(pl, s.lugar).has(i)
	if Emp.cuidar_canteiro(pl, s.lugar, i):
		if s._montado:
			if pronta:
				s.ceifar(i, turno.fazendeiro.npc)
			else:
				s.abrir_terra(i)
		s.atualizar(pl)


func _colhe_teia(pl, s: Node2D, i: int, restam: int) -> void:
	if not is_instance_valid(s) or not Emp.contratado(pl, "aranhas"):
		return
	var quer := ceili(float(Emp.Aranhas.teias_prontas(pl, s.lugar)) / float(maxi(1, restam)))
	if quer > 0 and Emp.recolher(pl, s.lugar, quer) > 0 and s._montado:
		s.novelo(i, turno.aranhas.npc)
	s.atualizar(pl)


## A pedra (ou árvore) desse material mais perto do portão leste.
func _pedra(portao: Vector2, qual := "cobre") -> Vector2:
	if not _pedras.has(qual):
		var _rocha := Vector2.INF
		var melhor := INF
		for r in get_tree().get_nodes_in_group("rochas"):
			if r.get("metal") is Dictionary and str(r.metal.get("id", "")) == qual:
				var d := Iso.to_grid(r.global_position).distance_to(portao)
				if d < melhor:
					melhor = d
					_rocha = Iso.to_grid(r.global_position)
		_pedras[qual] = _rocha
	return _pedras[qual]


func _mina(pl, e: Dictionary) -> void:
	var portao := Vector2(320.0, 343.0)
	var r := _pedra(portao)
	if r == Vector2.INF:
		return
	var pe := r + (portao - r).normalized() * 1.1
	e.fila.append({"vai": _caminho(e.npc, portao) + [pe]})
	for i in Emp.POR_VIAGEM:
		e.fila.append({"olha": r, "seg": 3.2})
		e.fila.append({"olha": r, "seg": 3.2, "faz": func():
			if Emp.contratado(pl, "minerador"):
				Emp.carregar(pl, "minerador", "min_" + Emp.metal(pl), 1)})
	e.fila.append({"vai": [portao]})
	_levar(pl, "minerador", e)


func _em_casa(pl, id: String, e: Dictionary) -> void:
	var b := casa_dele(pl)
	if b == null:
		return
	var fogo := na_frente(b, ["mov_fogao", "mov_lareira", "mov_mesa_cozinha", "mov_mesa"])
	var posto := fogo
	if id == "pocoes":      # a mesa dele, longe de quem cozinha
		posto = na_frente(b, ["mov_alambique", "mov_mesa_livros", "mov_mesa_redonda", "mov_mesa", "mov_mesa_longa", "mov_armario", "mov_estante", "mov_despensa", "mov_bau"], Vector2.INF if fogo.is_empty() else fogo[0])
	if posto.is_empty():
		posto = na_frente(b, ["mov_bau"])
	if posto.is_empty():
		posto = [b.porta(-1.4), b.porta(-2.2)]
	if _onde(e.npc).distance_to(posto[0]) > 0.4:
		e.fila.append({"vai": _caminho(e.npc, posto[0], b)})
	if not _na_hora(e):      # entre uma leva e outra, mexe a panela de vez em quando
		e.fila.append({"olha": posto[1], "seg": 5.0})
		e.fila.append({"chama": func(): e.espera = randf_range(3.0, 7.0)})
		return
	for i in 4:
		e.fila.append({"olha": posto[1], "seg": 2.4})
	e.fila.append({"olha": posto[1], "seg": 1.2, "faz": func():
		if not Emp.contratado(pl, id):
			return
		if id == "cozinheiro":
			Emp.cozinhar(pl)
		else:
			Emp.preparar(pl)})
	_levar(pl, id, e)


func _baias(e: Dictionary) -> void:
	var b: Building = ilha.predios.get("estabulo")
	if b == null or b.bichos.is_empty():
		return
	for d: Array in b.bichos:
		var bicho: Vector2 = b.og + b.local(Vector2(float(d[1]), float(d[2])))
		var pe: Vector2 = b.og + b.local(Vector2(float(d[1]), 3.35))
		e.fila.append({"chama": func(): e.fila.push_front({"vai": _caminho(e.npc, pe, b)})})
		for i in 3:
			e.fila.append({"olha": bicho, "seg": 3.0})
	e.fila.append({"chama": func(): e.espera = 6.0})


func _corta(pl, e: Dictionary) -> void:
	var portao := Vector2(320.0, 343.0)
	var r := _pedra(portao, "salgueiro")
	if r == Vector2.INF:
		return
	e.fila.append({"vai": _caminho(e.npc, portao) + [r + Vector2(-0.35, 1.2)]})
	for i in Emp.TORAS:
		e.fila.append({"olha": r, "seg": 3.4})
		e.fila.append({"olha": r, "seg": 3.4, "faz": func():
			if Emp.contratado(pl, "lenhador"):
				Emp.carregar(pl, "lenhador", Emp.madeira(pl), 1)})
	e.fila.append({"vai": [portao]})
	_levar(pl, "lenhador", e)


const PESQUEIRO := [Vector2(295.2, 279.6), Vector2(297.0, 277.8)]      # onde ele pisa e onde cai a boia (data/pesqueiros.json)


func _pesca(pl, e: Dictionary) -> void:
	e.fila.append({"vai": _caminho(e.npc, PESQUEIRO[0])})
	e.fila.append({"chama": _lancar})
	for i in Emp.PEIXES:
		e.fila.append({"olha": PESQUEIRO[1], "seg": 5.0})
		e.fila.append({"olha": PESQUEIRO[1], "seg": 5.0, "faz": func():
			if Emp.contratado(pl, "pescador"):
				Emp.carregar(pl, "pescador", Emp.peixe(pl), 1)})
	e.fila.append({"chama": _recolher_linha})
	_levar(pl, "pescador", e)


## A linha da ponta do caniço até a boia, que balança na água.
func _lancar() -> void:
	_recolher_linha()
	_linha = load("res://scripts/world/linha_pesca.gd").new()
	_linha.pescador = turno.pescador.npc
	_linha.position = Iso.to_screen(PESQUEIRO[1])
	ilha.entities.add_child(_linha)


func _recolher_linha() -> void:
	if is_instance_valid(_linha):
		_linha.queue_free()
	_linha = null


func _malha(pl, e: Dictionary) -> void:
	var b: Building = ilha.predios.get("ferraria")
	if b == null:
		return
	_ir_ao_bau(pl, e)
	var posto := na_frente(b, ["mov_bigorna", "mov_forja"])
	if posto.is_empty():
		return
	e.fila.append({"chama": func(): e.fila.push_front({"vai": _caminho(e.npc, posto[0], b)})})
	for i in 6:
		e.fila.append({"olha": posto[1], "seg": 2.4})
	e.fila.append({"olha": posto[1], "seg": 1.2, "faz": func():
		if Emp.contratado(pl, "ajudante"):
			Emp.fundir(pl)})
	_levar(pl, "ajudante", e)


## Passa no baú para pegar o que vai trabalhar ou vender.
func _ir_ao_bau(pl, e: Dictionary) -> void:
	var b := casa_dele(pl)
	if b == null:
		return
	var bau := na_frente(b, ["mov_bau"])
	if bau.is_empty():
		bau = [b.porta(-1.2), b.porta(-2.0)]
	e.fila.append({"vai": _caminho(e.npc, bau[0], b)})
	e.fila.append({"olha": bau[1], "seg": 0.8})


func _vende(pl, e: Dictionary) -> void:
	var pn = load("res://scripts/ui/leilao_painel.gd").inst
	if pn == null or not pn._online():
		return
	var lista: Array = Emp.a_venda(pl).filter(func(k): return int(HouseStore.saque.get(k, 0)) > 0).slice(0, 3)
	if lista.is_empty() and not pn.bau_tem_a_receber():
		pn.atualizar()      # a resposta chega antes da próxima volta
		return
	if not lista.is_empty():
		_ir_ao_bau(pl, e)
	var praca := Vector2(287.2, 339.6)
	e.fila.append({"chama": func(): e.fila.push_front({"vai": _caminho(e.npc, praca)})})
	for k: String in lista:
		e.fila.append({"olha": praca + Vector2(0.5, 1.0), "seg": 3.0})
		e.fila.append({"olha": praca + Vector2(0.5, 1.0), "seg": 3.0, "faz": func():
			if Emp.contratado(pl, "vendedor"):
				pn.vender_do_bau(k, mini(Emp.LOTE, int(HouseStore.saque.get(k, 0))))})
	e.fila.append({"olha": praca + Vector2(0.5, 1.0), "seg": 3.0, "faz": func():
		if Emp.contratado(pl, "vendedor"):
			pn.receber_no_bau()})


## A volta em torno da casa do dono, parando em cada canto.
func _ronda(pl, e: Dictionary) -> void:
	var b := casa_dele(pl)
	if b == null:
		return
	var t: Vector2 = b.rect.size
	for c: Vector2 in [Vector2(-0.9, t.y + 1.0), b.porta(1.6) - b.og, Vector2(t.x + 0.9, t.y + 1.0), Vector2(t.x + 0.9, -0.9), Vector2(-0.9, -0.9)]:
		var alvo: Vector2 = b.og + c
		if not ilha.map.walkable_grid(alvo):
			continue
		e.fila.append({"chama": func(): e.fila.push_front({"vai": _caminho(e.npc, alvo)})})
		e.fila.append({"chama": func(): e.espera = randf_range(4.0, 9.0)})
	if e.fila.is_empty():
		e.fila.append({"vai": _caminho(e.npc, b.porta(1.2))})
