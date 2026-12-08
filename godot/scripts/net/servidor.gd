extends Node
## Servidor dedicado (--servidor, sem tela): o jogo vira o anfitrião fixo do mundo online.
## Ninguém mais precisa hospedar: os jogadores entram nele, ele calcula os monstros e repassa
## o estado de todos. O personagem dele fica parado, invisível e fora de tudo (não é alvo,
## não divide experiência, não aparece para os outros).
##
## Para rodar (pasta godot/ do projeto):
##   godot --headless --path . -- --servidor
## Opcional: --sala=nome usa uma sala separada (testes).

var player: Node2D = null
var net: NetSync = null
var _t := 0.0
var _ultimo := ""
const RELATORIO_CADA := 30.0


func preparar(p: Node2D, n: NetSync) -> void:
	player = p
	net = n
	# não é jogador: fora dos grupos (monstros, divisão de experiência, listas) e sem física
	p.remove_from_group("player")
	p.set("invis", true)
	p.hide()
	p.process_mode = Node.PROCESS_MODE_DISABLED
	if p is CollisionObject2D:
		(p as CollisionObject2D).collision_layer = 0
		(p as CollisionObject2D).collision_mask = 0
	# sem tela não há o que desenhar: 30 quadros por segundo bastam (a física segue a 60)
	Engine.max_fps = 30
	print("SERVIDOR iniciado (sala: %s)" % (net._net.sala if net._net and str(net._net.sala) != "" else "principal"))


func _process(delta: float) -> void:
	if net == null:
		return
	_t -= delta
	var linha := "SERVIDOR %s | anfitrião=%s | jogadores=%d" % [net.status, net.is_host, net.remotes.size()]
	# muda de estado: avisa na hora; senão, um resumo a cada 30 s
	if net.status != _ultimo or _t <= 0.0:
		_ultimo = net.status
		_t = RELATORIO_CADA
		var vivos := 0
		for m in get_tree().get_nodes_in_group("monsters"):
			if not m.dead:
				vivos += 1
		var nomes := []
		for r in net.remotes.values():
			if is_instance_valid(r):
				nomes.append(str(r.display_name))
		print("%s %s | monstros vivos=%d | fps=%d | memória=%d MB" % [Time.get_datetime_string_from_system(), linha, vivos, Engine.get_frames_per_second(), OS.get_static_memory_usage() / 1048576])
		if not nomes.is_empty():
			print("  online: ", ", ".join(nomes))
