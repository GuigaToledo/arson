extends RefCounted
## Invocações de um jogador vistas pelos outros.
## O dono manda, 8 vezes por segundo, onde cada uma está ("l") e, de vez em quando, quem cada uma é ("f", a ficha). Quem está
## perto desenha as dos outros com o mesmo corpo; quem hospeda o mundo põe um alvo (alvo_rede.gd) no lugar de cada uma, para os
## monstros as atacarem, e devolve o dano ao dono.
## Sem class_name: quem usa faz preload.

const Guarda := preload("res://scripts/net/net_guarda.gd")
const MAX := 30
const FICHAS_CADA := 3000          # ms: quem acabou de chegar perto ainda não tem as fichas
const LONGE_DO_DONO := 40.0        # quadrados: mais que isto não é invocação dele
## Quem ela é, pelo script dela. O resto ("e") são os elementais e golens.
const ESPECIAIS := {"ceifador": "c", "rei_abismo": "r", "colosso": "k", "morto_vivo": "s", "alma_ceifada": "s", "chefe_possuido": "p", "aliado": "a", "mago_esqueleto": "m"}
static var _prox := 0
static var _criou := 0             # ms da última criada: uma de cada vez, para não engasgar
var _fichas_t := 0
var _assinatura := ""


# ------------------------------------------------------------ do lado do dono
static func _rid(sm) -> int:
	if not sm.has_meta("rid"):
		_prox = _prox % 30000 + 1
		sm.set_meta("rid", _prox)
	return int(sm.get_meta("rid"))


static func meus(p: Node2D) -> Array:
	return p.get_tree().get_nodes_in_group("summons").filter(func(o): return o is Summon and not o.dead and not o.puppet and o.owner_p == p)


static func por_rid(p: Node2D, rid: int) -> Node2D:
	for sm in meus(p):
		if int(sm.get_meta("rid", -1)) == rid:
			return sm
	return null


static func _ficha(sm) -> Array:
	var t: String = ESPECIAIS.get(str(sm.get_script().resource_path).get_file().get_basename(), "e")
	var bicho: bool = t in ["s", "p", "a"]
	return [t, str(sm.tipo) if bicho else "", snappedf(sm.tamanho, 0.01) if bicho else 1.0, int(sm.nivel) if bicho else 0,
		sm.display_name, sm.els if t == "e" else [], 1 if sm.fused else 0]


## A mensagem deste instante ({} = nada a dizer: não há nenhuma e os outros já sabem).
func mensagem(p: Node2D) -> Dictionary:
	var l := meus(p).slice(0, MAX)
	var rids := ",".join(l.map(func(o): return str(_rid(o))))
	var mudou := rids != _assinatura
	if l.is_empty() and not mudou:
		return {}
	var d := {"t": "al", "l": l.map(func(o): return [_rid(o), roundi(o.global_position.x), roundi(o.global_position.y), Iso.DIRS.find(o.facing), str(o.anim),
		clampi(ceili(100.0 * o.hp / maxf(1.0, o.max_hp)), 1, 100)])}
	var agora := Time.get_ticks_msec()
	if mudou or agora - _fichas_t > FICHAS_CADA:
		_fichas_t = agora
		_assinatura = rids
		var f := {}
		for o in l:
			f[str(_rid(o))] = _ficha(o)
		d["f"] = f
	return d


# ------------------------------------------------------------ o que chega
## Só o que é conhecido, no tipo certo. `dono`: o quadrado em que o dono está (INF = não confere).
static func limpar(d: Dictionary, dono: Vector2) -> Dictionary:
	var l := []
	if d.get("l") is Array:
		for r in (d.l as Array).slice(0, MAX):
			if not r is Array or r.size() < 6:
				continue
			var onde := Vector2(Guarda.num(r[1], -200000, 200000), Guarda.num(r[2], -200000, 200000))
			if dono != Vector2.INF and Iso.to_grid(onde).distance_to(dono) > LONGE_DO_DONO:
				continue
			l.append([int(Guarda.num(r[0], 0, 65535)), onde.x, onde.y, posmod(int(Guarda.num(r[3])), 8), Guarda.codigo(r[4], 14), int(Guarda.num(r[5], 1, 100, 100))])
	var out := {"t": "al", "l": l}
	if d.get("f") is Dictionary:
		var f := {}
		for k in d.f:
			var v = d.f[k]
			if f.size() >= MAX:
				break
			if not v is Array or v.size() < 7:
				continue
			var els := []
			if v[5] is Array:
				for e in (v[5] as Array).slice(0, 3):
					els.append(Guarda.codigo(e, 12))
			f[Guarda.codigo(str(k), 6)] = [Guarda.codigo(v[0], 1), Guarda.codigo(v[1], 40), Guarda.num(v[2], 0.2, 6.0, 1.0), int(Guarda.num(v[3], 0, 9999)),
				Guarda.texto(v[4], 48), els, int(Guarda.num(v[6], 0, 1))]
		if not f.is_empty():
			out["f"] = f
	return out


# ------------------------------------------------------------ do lado de quem vê
const LONGE := 46.0                # quadrados: mais longe que isto não se desenha
const VALE := 4000                 # ms sem notícia: some

var linhas := {}                   # rid -> linha
var fichas := {}                   # rid -> ficha
var nos := {}                      # rid -> espelho
var alvos := {}                    # rid -> alvo_rede (em quem hospeda)
var _visto := 0


func receber(d: Dictionary) -> void:
	linhas.clear()
	for r in d.get("l", []):
		linhas[int(r[0])] = r
	if d.has("f"):
		fichas.clear()
		for k in d.f:
			fichas[int(k)] = d.f[k]
	_visto = Time.get_ticks_msec()


## Um passo: cria, move e tira os espelhos (`ver`) e os alvos (`hospeda`). `lista` é a dos espelhos de pé, que as magias usam.
func passo(dono: Node2D, lista: Array, ver: bool, hospeda: bool) -> void:
	var agora := Time.get_ticks_msec()
	if not linhas.is_empty() and agora - _visto > VALE:
		linhas.clear()
	for g: Dictionary in [nos, alvos]:
		for rid in g.keys():
			if not is_instance_valid(g[rid]) or not linhas.has(rid):
				_tirar(g, rid)
	for rid in linhas:
		var r: Array = linhas[rid]
		var onde := Vector2(r[1], r[2])
		if hospeda:
			if not alvos.has(rid):
				var a: Node2D = load("res://scripts/net/alvo_rede.gd").new()
				a.owner_p = dono
				a.rid = rid
				a.position = onde
				if fichas.has(rid):
					a.display_name = str(fichas[rid][4])
				dono.get_parent().add_child(a)
				alvos[rid] = a
			alvos[rid].ir(onde, int(r[5]))
		if not ver:
			continue
		var n: Node2D = nos.get(rid)
		if n == null:
			if agora - _criou < 90 or not fichas.has(rid) or not _pronta(fichas[rid]):
				continue
			n = _criar(fichas[rid], str(Iso.DIRS[int(r[3])]))
			if n == null:
				continue
			_criou = agora
			n.position = onde
			nos[rid] = n
			dono.get_parent().add_child(n)
		n.puppet_target = onde
		n.facing = str(Iso.DIRS[int(r[3])])
		n.anim = str(r[4])
		n.hp = n.max_hp * float(r[5]) / 100.0
	lista.clear()
	lista.append_array(nos.values())


func _tirar(g: Dictionary, rid: int) -> void:
	var n = g[rid]
	g.erase(rid)
	if not is_instance_valid(n):
		return
	if is_same(g, alvos) or not n.is_inside_tree():
		n.dead = true
		n.queue_free()
		return
	# o espelho some aos poucos, como quem se desfaz
	n.dead = true
	n.set_physics_process(false)
	var tw: Tween = n.create_tween()
	tw.tween_property(n, "modulate:a", 0.0, 0.5)
	tw.tween_callback(n.queue_free)


func limpar_tudo() -> void:
	for g: Dictionary in [nos, alvos]:
		for rid in g.keys():
			if is_instance_valid(g[rid]):
				g[rid].queue_free()
		g.clear()
	linhas.clear()


static func _corpo(f: Array) -> String:
	match str(f[0]):
		"c": return "res://assets/summons/ceifador/sprites.json"
		"r": return "res://assets/summons/rei_abismo/sprites.json"
		"k": return "res://assets/summons/colosso/sprites.json"
		"m": return "res://assets/summons/mago_esqueleto/sprites.json"
		"s", "p", "a":
			return str(Monster.TYPES[f[1]].get("sprite", "")) if Monster.TYPES.has(f[1]) else ""
	var els: Array = f[5]
	if int(f[6]) == 1 and not els.is_empty():
		for c in Spellbook.CLASS_ELEMENTS:
			var fundido := "res://assets/summons/fus_%s/sprites.json" % c
			if Spellbook.CLASS_ELEMENTS[c].has(els[0]) and FileAccess.file_exists(fundido):
				return fundido
	return str(Summon.LOOK[els[0]].get("sprite", "")) if not els.is_empty() and Summon.LOOK.has(els[0]) else ""


## As folhas do corpo (e as dos golpes) já estão na memória? Se não, começa a carregar em segundo plano.
static func _pronta(f: Array) -> bool:
	var c := _corpo(f)
	if c == "" or not FileAccess.file_exists(c):
		return true
	var g := c.get_base_dir() + ("/cabeca" if str(f[0]) == "m" else "/golpes") + "/sprites.json"
	return Actor.corpo_pronto(c) and (not FileAccess.file_exists(g) or Actor.corpo_pronto(g))


static func _criar(f: Array, dir: String) -> Node2D:
	var corpo := _corpo(f)
	if corpo == "" or not FileAccess.file_exists(corpo):
		return null
	var t := str(f[0])
	var a = null
	if t == "e":
		var els: Array = (f[5] as Array).filter(func(e): return Summon.LOOK.has(e))
		if els.is_empty():
			return null
		a = Summon.make(null, els, int(f[6]) == 1 and els.size() > 1, str(f[4]))
	else:
		var arq: String = {"c": "game/ceifador", "r": "game/rei_abismo", "k": "game/colosso", "s": "game/morto_vivo", "p": "game/chefe_possuido", "a": "gm/aliado", "m": "game/mago_esqueleto"}[t]
		a = load("res://scripts/%s.gd" % arq).new()
		a.els = ["fogo"]
		a.body_path = corpo
		if t in ["s", "p", "a"]:
			a.tipo = str(f[1])
			a.nivel = int(f[3])
			a.tamanho = float(f[2])
			a.color = Color(1.0, 0.28, 0.24) if t == "p" else (Color(0.62, 0.35, 1.0) if t == "s" else Color(0.55, 1.0, 0.65))
			a.body_colors = (Monster.TYPES[f[1]].get("colors", {}) as Dictionary).duplicate()
		else:
			a.color = a.COR
		a.walk_speed = 165.0
		a.run_speed = 330.0
	a.puppet = true
	a.quieto = true
	a.facing = dir
	a.display_name = str(f[4])
	return a
