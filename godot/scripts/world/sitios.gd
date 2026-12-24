extends Node
## Põe no mundo os criadouros e as plantações que o jogador ergueu (game/construcoes.gd) e acompanha quando ele ergue,
## desmonta ou troca de personagem. Sem class_name: quem usa faz preload.

const Construcoes := preload("res://scripts/game/construcoes.gd")
var ilha: Node2D
var _sinal := ""
var _t := 0.0
var _nos: Array = []


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.4
	var pl = ilha.get("player")
	if pl == null or not is_instance_valid(pl):
		return
	var lista := []
	for tipo: String in Construcoes.KITS:
		var l := Construcoes.extras(pl, tipo)
		for i in l.size():
			lista.append([tipo, i + 1, float(l[i].get("x", 0.0)), float(l[i].get("y", 0.0))])
	var sinal := str(lista)
	if sinal == _sinal:
		return
	_sinal = sinal
	for n in _nos:
		if is_instance_valid(n):
			n.fechar()
			n.sitio.queue_free()
			n.queue_free()
	_nos.clear()
	for e: Array in lista:
		_nos.append(load("res://scripts/world/oficina.gd").sitio_em(ilha, e[0], e[1], Vector2(e[2], e[3])))
