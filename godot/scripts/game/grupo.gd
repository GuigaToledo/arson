extends RefCounted
## Grupo (party): só quem foi convidado e aceitou. Os membros que estão perto do monstro dividem a experiência e o ouro por igual,
## e os itens vão um para cada, em rodízio. Sem grupo, cada um fica com o que mata.
## O id do grupo é o id de rede de quem o criou. Quem hospeda o mundo guarda os convites (`convidados`): sem convite, dizer que é
## do grupo não vale nada. Sem class_name: quem usa faz preload.

## Distância (quadrados) até a qual o membro do grupo participa da divisão.
const ALCANCE := 22.0
const MAXIMO := 8
## O grupo automático das versões antigas: hoje não vale como grupo.
const TODOS := "todos"

## Só em quem hospeda: grupo -> {uid: true} de quem foi convidado.
static var convidados := {}
static var _vez := {}


static func id_de(p) -> String:
	if p is Player:
		return NetSync.inst.uid if NetSync.inst != null else ""
	return str(p.get("uid")) if p.get("uid") != null else ""


static func grupo_de(p) -> String:
	var g := str(p.get("grupo")) if p != null and p.get("grupo") != null else ""
	return "" if g == TODOS else g


## Quem hospeda: este jogador é mesmo desse grupo?
static func vale(uid: String, g: String) -> bool:
	return g != "" and (uid == g or convidados.get(g, {}).has(uid))


static func convidar(g: String, uid: String) -> void:
	if not convidados.has(g):
		if convidados.size() > 400:
			convidados.clear()
		convidados[g] = {}
	convidados[g][uid] = true


static func tirar(g: String, uid: String) -> void:
	if convidados.has(g):
		convidados[g].erase(uid)


## Quem criou o grupo; se saiu, o de menor id entre os que ficaram.
static func lider(g: String, uids: Array) -> String:
	if uids.has(g) or uids.is_empty():
		return g
	var l := uids.duplicate()
	l.sort()
	return str(l[0])


## Quem divide o que o monstro de `pos` deixou: o matador e os membros do grupo dele vivos e perto (sem grupo, só o matador).
static func dividem(matador: Node2D, pos: Vector2, todos: Array, conferir := true) -> Array:
	var res: Array = [matador]
	var g := grupo_de(matador)
	if g == "" or (conferir and not vale(id_de(matador), g)):
		return res
	for p in todos:
		if p == matador or not is_instance_valid(p) or bool(p.get("dead")) or not p.has_method("gain_xp") or res.size() >= MAXIMO:
			continue
		if grupo_de(p) == g and Rules.gdist(pos, p.global_position) <= ALCANCE and (not conferir or vale(id_de(p), g)):
			res.append(p)
	return res


## De quem são as quedas desta vez: um de cada vez, na mesma ordem.
static func da_vez(quem: Array) -> Node2D:
	if quem.size() < 2:
		return quem[0]
	var g := grupo_de(quem[0])
	var l := quem.duplicate()
	l.sort_custom(func(a, b): return id_de(a) < id_de(b))
	if _vez.size() > 400:
		_vez.clear()
	_vez[g] = int(_vez.get(g, -1)) + 1
	return l[int(_vez[g]) % l.size()]
