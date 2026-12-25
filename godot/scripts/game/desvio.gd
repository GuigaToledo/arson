extends RefCounted
## Caminho curto em volta de pedra, árvore, água e casa, para quem persegue (as invocações).
## Trabalha nos tiles do mapa, sem física: a mesma regra que barra o passo (Actor.walkable). Sem class_name.
##  reta(a, b)  - dá para ir direto, com a folga do corpo?
##  achar(a, b) - {pts, chega}: pontos (em tiles) até `b`, ou até o lugar mais perto dele que dá para pisar

const FOLGA := 0.24
const MAX_NOS := 420
const VIZ := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]
static var _quadro := -1        # uma busca por quadro, no máximo, somando todas as invocações
static var buscas := 0
static var us_pior := 0


static func pisa(g: Vector2) -> bool:
	var m = Actor.walkable.get_object() if Actor.walkable.is_valid() else null
	return m == null or (m.walkable_grid(g) if m is WorldMap else Actor.walkable.call(Iso.to_screen(g)))


static func reta(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	if d < 0.05:
		return true
	var dir := (b - a) / d
	var lado := Vector2(-dir.y, dir.x) * FOLGA
	var n := ceili(d / 0.25)
	for k in range(1, n + 1):
		var g := a + dir * (d * k / n)
		if not pisa(g) or not pisa(g + lado) or not pisa(g - lado):
			return false
	return true


## O tile livre mais perto de `g` (ele mesmo, se já for livre).
static func livre_perto(g: Vector2, raio := 4) -> Vector2:
	if pisa(g):
		return g
	var c := Vector2i(g.floor())
	var melhor := Vector2.INF
	for y in range(-raio, raio + 1):
		for x in range(-raio, raio + 1):
			var q := Vector2(c + Vector2i(x, y)) + Vector2(0.5, 0.5)
			if (melhor == Vector2.INF or q.distance_squared_to(g) < melhor.distance_squared_to(g)) and pisa(q):
				melhor = q
	return melhor


## Pode buscar neste quadro?
static func vez() -> bool:
	return Engine.get_physics_frames() != _quadro


static func achar(a: Vector2, b: Vector2) -> Dictionary:
	_quadro = Engine.get_physics_frames()
	var t0 := Time.get_ticks_usec()
	buscas += 1
	var ini := Vector2i(a.floor())
	var fim := Vector2i(b.floor())
	var livre := {ini: true}
	var custo := {ini: 0.0}
	var de := {}
	var fechado := {}
	var fila := [[_h(ini, fim), ini]]      # monte binário: [nota, tile]
	var melhor := ini
	var mh := _h(ini, fim)
	while not fila.is_empty() and fechado.size() < MAX_NOS:
		var t: Vector2i = _tira(fila)
		if fechado.has(t):
			continue
		fechado[t] = true
		var h := _h(t, fim)
		if h < mh:
			mh = h
			melhor = t
			if t == fim:
				break
		for k in 8:
			var v: Vector2i = t + VIZ[k]
			if fechado.has(v) or not _livre(livre, v):
				continue
			if k > 3 and not (_livre(livre, Vector2i(v.x, t.y)) and _livre(livre, Vector2i(t.x, v.y))):
				continue      # não corta quina
			var c: float = custo[t] + (1.0 if k < 4 else 1.4142)
			if c < float(custo.get(v, INF)):
				custo[v] = c
				de[v] = t
				_poe(fila, [c + _h(v, fim) * 1.25, v])      # puxa para o alvo: abre bem menos tiles
	var pts := PackedVector2Array()
	var q := melhor
	while q != ini:
		pts.append(Vector2(q) + Vector2(0.5, 0.5))
		q = de[q]
	pts.reverse()
	var chega := melhor == fim
	if chega:
		if pts.is_empty():
			pts.append(b)
		else:
			pts[pts.size() - 1] = b if reta(pts[pts.size() - 1], b) else pts[pts.size() - 1]
	# tira o zigue-zague: liga direto o que se enxerga
	var out := PackedVector2Array()
	var onde := a
	var i := 0
	while i < pts.size():
		var j := mini(i + 14, pts.size() - 1)
		while j > i and not reta(onde, pts[j]):
			j -= 1
		out.append(pts[j])
		onde = pts[j]
		i = j + 1
	us_pior = maxi(us_pior, Time.get_ticks_usec() - t0)
	return {"pts": out, "chega": chega, "fim": out[out.size() - 1] if not out.is_empty() else a}


static func _livre(d: Dictionary, t: Vector2i) -> bool:
	if not d.has(t):
		d[t] = pisa(Vector2(t) + Vector2(0.5, 0.5))
	return d[t]


static func _h(a: Vector2i, b: Vector2i) -> float:
	var x := absi(a.x - b.x)
	var y := absi(a.y - b.y)
	return float(maxi(x, y)) + 0.4142 * float(mini(x, y))


static func _poe(f: Array, e: Array) -> void:
	f.append(e)
	var i := f.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if f[p][0] <= f[i][0]:
			break
		var x = f[p]
		f[p] = f[i]
		f[i] = x
		i = p


static func _tira(f: Array) -> Vector2i:
	var r: Vector2i = f[0][1]
	var u = f.pop_back()
	if f.is_empty():
		return r
	f[0] = u
	var i := 0
	while true:
		var m := i
		for c in [i * 2 + 1, i * 2 + 2]:
			if c < f.size() and f[c][0] < f[m][0]:
				m = c
		if m == i:
			break
		var x = f[m]
		f[m] = f[i]
		f[i] = x
		i = m
	return r
