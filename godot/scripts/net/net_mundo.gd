extends RefCounted
## Quem hospeda o mundo: os monstros que cada jogador recebe, 10 vezes por segundo.
## Cada um tem a sua lista (só os que estão perto dele, os mais próximos primeiro), então muita gente espalhada pelo mapa não
## disputa a mesma mensagem. Só vai o que mudou, com um lembrete por segundo do que está parado.
## Sem class_name: quem usa faz preload.

const RAIO := 30.0                 # quadrados
const LIMITE := 13000              # bytes de monstros por mensagem (acima de 16 mil a ligação pode recusar)
const LEMBRETE_MS := 1000
const REVER_MS := 900              # de quanto em quanto tempo refaz a lista de quem está perto de cada jogador
## Daqui para cima, o monstro não é do mapa: foi posto pela administração, e o jogo do convidado precisa criá-lo.
const IDX_GM := 100000

var _perto := {}                   # uid -> [monstros]
var _rever := {}                   # uid -> ms da próxima vez
var _enviado := {}                 # uid -> {idx: [linha, ms]}
var _conhece := {}                 # uid -> {idx: monstro da administração que ele já tem}
var _quadro := 0


## uid -> texto pronto da lista. `rede` é o NetSync.
func montar(rede) -> Dictionary:
	var out := {}
	if rede.remotes.is_empty():
		_esquecer({})
		return out
	_quadro += 1
	var agora := Time.get_ticks_msec()
	var todos: Array = []
	var linhas := {}               # idx -> linha, feita uma vez só por quadro
	for uid: String in rede.remotes:
		var r = rede.remotes[uid]
		if not is_instance_valid(r):
			continue
		var g: Vector2 = Iso.to_grid(r.global_position)
		if agora >= int(_rever.get(uid, 0)):
			_rever[uid] = agora + REVER_MS
			if todos.is_empty():
				todos = rede._monsters()
			_perto[uid] = todos.filter(func(m): return g.distance_squared_to(Iso.to_grid(m.global_position)) < (RAIO + 5.0) * (RAIO + 5.0))
			_fichas(rede, uid, _perto[uid])
		var antes: Dictionary = _enviado.get(uid, {})
		var vai: Array = []
		var bytes := 0
		for m in _perto.get(uid, []):
			if not is_instance_valid(m) or m.idx < 0:
				continue
			var d := g.distance_squared_to(Iso.to_grid(m.global_position))
			if d >= RAIO * RAIO:
				continue
			var linha: Array = linhas.get(m.idx, [])
			if linha.is_empty():
				linha = _linha(rede, m)
				linhas[m.idx] = linha
			var ult = antes.get(m.idx)
			if ult != null and ult[0] == linha[0] and agora - int(ult[1]) < LEMBRETE_MS:
				continue
			vai.append([d, linha, m.idx])
			bytes += str(linha[1]).length() + 1
		if bytes > LIMITE:
			vai.sort_custom(func(a, b): return a[0] < b[0])
			bytes = 0
			for i in vai.size():
				bytes += str(vai[i][1][1]).length() + 1
				if bytes > LIMITE:
					vai.resize(i)
					break
		if vai.is_empty():
			continue
		for v in vai:
			antes[v[2]] = [v[1][0], agora]
		_enviado[uid] = antes
		out[uid] = "[" + ",".join(vai.map(func(v): return v[1][1])) + "]"
	_esquecer(rede.remotes)
	return out


## [o que identifica o estado, o texto que vai]: [idx, x, y, direção, animação, vida %, morto, quadro (, quem o chefe persegue)].
func _linha(rede, m) -> Array:
	var base := "[%d,%d,%d,\"%s\",\"%s\",%d,%d," % [m.idx, roundi(m.global_position.x), roundi(m.global_position.y), m.facing, m.anim,
		roundi(100.0 * m.hp / maxf(1.0, m.max_hp)), 1 if m.dead else 0]
	var fim: String = ",\"%s\"]" % rede._mira(m) if m.boss else "]"
	return [base + fim, base + str(_quadro) + fim]


## As criaturas da administração não existem no jogo do convidado: manda quem são, uma vez; e avisa quando foram tiradas.
func _fichas(rede, uid: String, perto: Array) -> void:
	var sabe: Dictionary = _conhece.get(uid, {})
	for m in perto:
		if is_instance_valid(m) and m.idx >= IDX_GM and not sabe.has(m.idx):
			sabe[m.idx] = m
			rede.send_to(uid, {"t": "cri", "i": m.idx, "k": m.mtype, "x": roundi(m.global_position.x), "y": roundi(m.global_position.y), "l": m.level, "e": 1 if m.elite else 0})
	for i in sabe.keys():
		if not is_instance_valid(sabe[i]):
			sabe.erase(i)
			rede.send_to(uid, {"t": "crx", "i": i})
	if not sabe.is_empty() or _conhece.has(uid):
		_conhece[uid] = sabe


## O que foi montado para este jogador não chegou: da próxima vez vai tudo de novo.
func repetir(uid: String) -> void:
	_enviado.erase(uid)


func _esquecer(presentes: Dictionary) -> void:
	for g: Dictionary in [_perto, _rever, _enviado, _conhece]:
		if g.size() > presentes.size():
			for uid in g.keys():
				if not presentes.has(uid):
					g.erase(uid)
