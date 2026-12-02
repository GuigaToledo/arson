extends RefCounted
## Grupo (party): quem está no mesmo grupo divide a experiência (e as quedas, pois cada um sorteia
## o próprio saque) dos monstros que morrem perto. Sem grupo, cada um fica com o que mata.
## O id do grupo é o id de rede de quem criou. Sem class_name: quem usa faz preload.

## Distância (quadrados) até a qual o membro do grupo participa da divisão.
const ALCANCE := 15.0
## Grupo automático: todos os jogadores do servidor, a qualquer distância do mapa, sem restrições:
## xp, ouro e saque são divididos entre todos.
const TODOS := "todos"


## Quem divide o que o monstro de `pos` deixou: o matador e os membros do grupo dele que estão
## vivos e perto (sem grupo, só o matador).
static func dividem(matador: Node2D, pos: Vector2, todos: Array) -> Array:
	var res: Array = [matador]
	var g := str(matador.get("grupo")) if matador.get("grupo") != null else ""
	# online: todo mundo do servidor divide, em qualquer distância (mesmo que a versão de alguém ainda não
	# informe o grupo dele): o grupo automático vale para todos os jogadores conectados
	if (g == "" or g == TODOS) and NetSync.inst != null and NetSync.inst.net_ready:
		for p in todos:
			if p != matador and is_instance_valid(p) and p.has_method("gain_xp"):
				res.append(p)
		return res
	if g == "":
		return res
	for p in todos:
		if p == matador or not is_instance_valid(p) or (bool(p.get("dead")) and g != TODOS) or not p.has_method("gain_xp"):
			continue
		if str(p.get("grupo")) == g and (g == TODOS or Rules.gdist(pos, p.global_position) <= ALCANCE):
			res.append(p)
	return res
