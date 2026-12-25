extends Node
## Eventos da cidade no servidor dedicado: a invasão do portão sul (de tempos em tempos, com alguém jogando) e as ondas da arena.
## Filho do servidor_admin.gd, que também cria as criaturas de evento.

const CADA := 2.5 * 3600.0        # entre uma invasão e outra
const PORTAO := Vector2(264, 386)
const ONDAS := 4
const PRAZO := 420.0              # segundos para vencer cada onda
## Lugares da arena no campo aberto do canto do mapa: uma luta em cada um.
const LUGARES := [Vector2(26, 14), Vector2(48, 14), Vector2(26, 31), Vector2(48, 31)]
const RAIO_ARENA := 13.0

var adm
var _falta := 1500.0              # a primeira vem 25 minutos depois de o servidor subir
var _inv := {}                    # {onda, vivos, nivel, prazo, pausa}
var _arena := {}                  # uid -> {lugar, onda, vivos, pausa}
var _tipos: Array = []
var _chefes: Array = []
var _t := 0.0


func _ready() -> void:
	for k in Monster.TYPES:
		var i: Dictionary = Monster.TYPES[k]
		if str(k).contains("boneco") or str(k) == "omega_o_fim" or float(i.get("atk", 0)) <= 0.0:
			continue
		if bool(i.get("chefe", false)):
			_chefes.append([k, int(i.get("nivel", 1))])
		else:
			_tipos.append([k, int(i.get("nivel", 1))])
	for l in [_tipos, _chefes]:
		l.sort_custom(func(a, b): return a[1] < b[1])


## Um tipo de criatura perto deste nível (o nível dela é ajustado depois).
func _tipo(lista: Array, nivel: int) -> String:
	var perto := lista.filter(func(t): return absi(int(t[1]) - nivel) <= 25)
	if perto.is_empty():
		perto = lista.slice(-6) if nivel > int(lista[-1][1]) else lista.slice(0, 6)
	return str(perto[randi() % perto.size()][0])


func _criar(lista: Array, n: int, nivel: int, onde: Vector2, dist: float, dano := 1.0) -> Array:
	var antes: Array = adm._criaturas.duplicate()
	adm._criar({"tipo": _tipo(lista, nivel), "n": n, "nivel": nivel, "x": onde.x, "y": onde.y, "dist": dist, "dano": dano}, "")
	var novos: Array = adm._criaturas.filter(func(m): return not antes.has(m))
	for m in novos:
		m.info["aggro"] = 18.0
		m.set_meta("evento", true)
	return novos


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	_invasao(0.5)
	_vilas(0.5)
	for u in _arena.keys():
		_luta(u, 0.5)


static func _vivos(l: Array) -> Array:
	return l.filter(func(m): return is_instance_valid(m) and not m.dead)


func _remover(l: Array) -> void:
	for m in _vivos(l):
		m.queue_free()


# ------------------------------------------------------------ invasão
func comecar_invasao() -> bool:
	var gente: Array = adm.rede.remotes.values().filter(func(r): return is_instance_valid(r))
	if gente.is_empty() or not _inv.is_empty():
		return false
	var soma := 0
	for r in gente:
		soma += int(r.level)
	_inv = {"onda": 0, "vivos": [], "nivel": maxi(5, int(soma / float(gente.size()))), "prazo": 0.0, "pausa": 60.0}
	adm._avisar("", {"tipo": "aviso", "texto": "Tochas no horizonte! Uma horda marcha para o portão SUL da cidade. Ela chega em 1 minuto: quem lutar ganha ouro, experiência e reputação."})
	adm.registrar("INVASÃO começou (nível %d)" % int(_inv.nivel))
	return true


func _invasao(d: float) -> void:
	if _inv.is_empty():
		_falta -= d
		if _falta <= 0.0:
			_falta = CADA if comecar_invasao() else 300.0
		return
	_inv.vivos = _vivos(_inv.vivos)
	if not _inv.vivos.is_empty():
		_inv.prazo -= d
		if _inv.prazo <= 0.0:
			_remover(_inv.vivos)
			_fim_invasao(false)
		return
	_inv.pausa -= d
	if _inv.pausa > 0.0:
		return
	if int(_inv.onda) >= ONDAS:
		_fim_invasao(true)
		return
	_inv.onda += 1
	var gente := clampi(adm.rede.remotes.size(), 1, 8)
	var n := 5 + 2 * gente + int(_inv.onda)
	for g in 2:
		_inv.vivos += _criar(_tipos, int(ceil(n / 2.0)), int(_inv.nivel) + int(_inv.onda), PORTAO + Vector2(-7 + 14 * g, 0), 3.5)
	if int(_inv.onda) == ONDAS:
		_inv.vivos += _criar(_chefes, 1, int(_inv.nivel) + 5, PORTAO + Vector2(0, 5), 0.0)
	_inv.prazo = PRAZO
	_inv.pausa = 6.0
	adm._avisar("", {"tipo": "aviso", "texto": "Portão sul: onda %d de %d%s." % [_inv.onda, ONDAS, ", com o chefe da horda" if int(_inv.onda) == ONDAS else ""]})


func _fim_invasao(venceu: bool) -> void:
	var ondas := int(_inv.onda) - (0 if venceu else 1)
	for u in adm.rede.remotes:
		var r = adm.rede.remotes[u]
		if is_instance_valid(r) and ondas > 0 and Iso.to_grid(r.global_position).distance_to(PORTAO) < 45.0:
			adm.rede.send_to(u, {"t": "comuna", "op": "invasao", "ondas": ondas, "nivel": int(_inv.nivel)})
	adm._avisar("", {"tipo": "aviso", "texto": "A horda foi vencida! A cidade está a salvo." if venceu else "A horda se dispersou antes do fim. Desta vez a muralha segurou."})
	adm.registrar("INVASÃO terminou: %d onda(s)" % ondas)
	_inv = {}


# ------------------------------------------------------------ a vila do treinamento
var _vila := {}                    # quem pediu -> {vivos, prazo}


## Uma leva de bandidos na estrada da vila para quem está no passo do ataque (uma por vez para cada um).
func atacar_vila(u: String) -> void:
	var V: GDScript = load("res://scripts/game/vila.gd")
	var r = adm.rede.quem(u)
	if _vila.has(u) or _vila.size() >= 6 or r == null or not is_instance_valid(r) or not V.na_ilha(Iso.to_grid(r.global_position)):
		return
	var nv := clampi(int(r.level) - 1, 2, 9)
	_vila[u] = {"prazo": 150.0, "vivos": _criar([["bandido_novato", nv]], 5, nv, V.ponto("ataque"), 5.0, 0.6)}


func _vilas(d: float) -> void:
	for u in _vila.keys():
		var a: Dictionary = _vila[u]
		a.prazo -= d
		a.vivos = _vivos(a.vivos)
		if a.prazo <= 0.0 or a.vivos.is_empty() or adm.rede.quem(u) == null:
			_remover(a.vivos)
			_vila.erase(u)


# ------------------------------------------------------------ arena
## Devolve o lugar da luta ou INF se todos estão ocupados.
func entrar_arena(u: String) -> Vector2:
	if _arena.has(u):
		return LUGARES[int(_arena[u].lugar)]
	var usados: Array = _arena.values().map(func(a): return int(a.lugar))
	for i in LUGARES.size():
		if not usados.has(i):
			_arena[u] = {"lugar": i, "onda": 0, "vivos": [], "pausa": 5.0, "prazo": 0.0}
			return LUGARES[i]
	return Vector2.INF


func sair_arena(u: String) -> void:
	if not _arena.has(u):
		return
	var a: Dictionary = _arena[u]
	_arena.erase(u)
	_remover(a.vivos)
	var venceu := maxi(0, int(a.onda) - (0 if _vivos(a.vivos).is_empty() and int(a.onda) > 0 else 1))
	adm.rede.send_to(u, {"t": "comuna", "op": "arena_fim", "ondas": venceu})
	var r = adm.rede.quem(u)
	if r != null:
		adm.rede._pedidos.marca_da_arena(str(r.display_name).get_slice(" · ", 0), venceu, int(r.level))


func _luta(u: String, d: float) -> void:
	var a: Dictionary = _arena[u]
	var r = adm.rede.quem(u)
	if r == null or not is_instance_valid(r):
		_remover(a.vivos)
		_arena.erase(u)
		return
	var onde: Vector2 = LUGARES[int(a.lugar)]
	a.vivos = _vivos(a.vivos)
	if int(a.onda) > 0 and (_caido(r) or Iso.to_grid(r.global_position).distance_to(onde) > RAIO_ARENA + 6.0):
		sair_arena(u)
		return
	if not a.vivos.is_empty():
		a.prazo -= d
		if a.prazo <= 0.0:
			sair_arena(u)
		return
	a.pausa -= d
	if a.pausa > 0.0:
		return
	a.onda += 1
	a.pausa = 4.0
	a.prazo = 180.0
	var nv := int(r.level) + int(a.onda) * 2 - 4
	a.vivos = _criar(_tipos, mini(9, 3 + int(a.onda) / 2), maxi(1, nv), onde, 6.0, 1.0 + 0.04 * int(a.onda))
	if int(a.onda) % 5 == 0:
		a.vivos += _criar(_chefes, 1, maxi(1, nv), onde + Vector2(0, -6), 0.0)
	adm.rede.send_to(u, {"t": "comuna", "op": "arena_onda", "onda": int(a.onda)})


static func _caido(r) -> bool:
	return float(r.hp_pct) <= 0.0 if "hp_pct" in r else bool(r.dead)
