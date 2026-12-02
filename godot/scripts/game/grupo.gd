extends RefCounted
## Grupo (party): quem está no mesmo grupo divide a experiência (e as quedas, pois cada um sorteia
## o próprio saque) dos monstros que morrem perto. Sem grupo, cada um fica com o que mata.
## O id do grupo é o id de rede de quem criou. Sem class_name: quem usa faz preload.

## Distância (quadrados) até a qual o membro do grupo participa da divisão.
const ALCANCE := 15.0
## Grupo automático: todos os jogadores do servidor continuam no grupo a qualquer distância, mas xp,
## ouro e saque só são divididos com quem está perto o bastante para aparecer na tela um do outro.
const TODOS := "todos"


## Quem divide o que o monstro de `pos` deixou: o matador e os membros do grupo dele que estão
## vivos e perto (sem grupo, só o matador).
static func dividem(matador: Node2D, pos: Vector2, todos: Array) -> Array:
	var res: Array = [matador]
	var g := str(matador.get("grupo")) if matador.get("grupo") != null else ""
	if g == "":
		return res
	for p in todos:
		if p == matador or not is_instance_valid(p) or bool(p.get("dead")) or not p.has_method("gain_xp"):
			continue
		if str(p.get("grupo")) == g and Rules.gdist(pos, p.global_position) <= ALCANCE:
			res.append(p)
	return res
