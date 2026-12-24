extends Node
## Servidor dedicado (--servidor, sem tela): o jogo vira o anfitrião fixo do mundo online.
## Ninguém mais precisa hospedar: os jogadores entram nele, ele calcula os monstros e repassa
## o estado de todos. O personagem dele fica parado, invisível e fora de tudo (não é alvo,
## não divide experiência, não aparece para os outros).
##
## Na máquina quem o liga é o systemd (servidor-jogo/). Para testar no computador (pasta godot/ do projeto):
##   godot --headless --path . -- --servidor --sala=nome
## A administração (ordens, equipe, bloqueios, registro) está em servidor_admin.gd.

const QUADROS := 30
var player: Node2D = null
var net: NetSync = null
var _t := 0.0
var _ultimo := ""
var _quadros := 0
var _env := 0
var _rec := 0
var RELATORIO_CADA := 10.0 if "--prof" in OS.get_cmdline_user_args() else 60.0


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
	# sem tela não há o que desenhar: 30 passos por segundo bastam para o mundo e para a física
	Engine.max_fps = QUADROS
	Engine.physics_ticks_per_second = QUADROS
	if net._net != null:
		var adm: Node = load("res://scripts/net/servidor_admin.gd").new()
		adm.name = "Administracao"
		add_child(adm)
		adm.preparar(net)
	print("SERVIDOR iniciado (sala: %s)" % (net._net.sala if net._net and str(net._net.sala) != "" else "principal"))
	# o resto do jogo (interface, clima, moradores) termina de montar neste mesmo quadro: desliga depois
	get_tree().create_timer(1.0).timeout.connect(_so_o_necessario)


## Tudo que só existe para ser visto ou ouvido para de rodar: sobram os monstros, a rede e quem decide quem dorme.
func _so_o_necessario() -> void:
	var fica := {}
	for g in ["monsters", "remote_players", "summons"]:
		for m in get_tree().get_nodes_in_group(g):
			fica[m] = true
	for g in get_tree().get_nodes_in_group("npc_corpos"):
		if g.guarda:                 # os guardas defendem a cidade dos monstros do servidor
			fica[g] = true
	fica[net] = true
	fica[self] = true
	for n in get_tree().root.get_children():
		if n != net.get_parent() and not net.get_parent().is_ancestor_of(n) and not n.is_ancestor_of(net):
			fica[n] = true               # Boot, ItemDB
	var conta := {}
	_desligar(get_tree().root, fica, conta)
	if "--prof" in OS.get_cmdline_user_args():
		print("SERVIDOR desligou ", conta)


func _desligar(n: Node, fica: Dictionary, conta: Dictionary) -> void:
	for f in n.get_children():
		if fica.has(f):
			continue
		if f is Perf:
			f.so_servidor()
			continue
		if f is CanvasLayer or f.is_processing() or f.is_physics_processing() or f is AnimationPlayer or f is GPUParticles2D or f is CPUParticles2D:
			if not f.is_ancestor_of(net) and not _guarda_monstros(f):
				f.process_mode = Node.PROCESS_MODE_DISABLED
				var de: String = str(f.get_script().resource_path).get_file() if f.get_script() != null else f.get_class()
				conta[de] = int(conta.get(de, 0)) + 1
				continue
		_desligar(f, fica, conta)


## O nó que tem os monstros dentro não pode ser desligado (eles parariam junto).
func _guarda_monstros(n: Node) -> bool:
	return n == net.world or n.is_ancestor_of(net.world)


func _process(delta: float) -> void:
	if net == null:
		return
	_quadros += 1
	_t -= delta
	# muda de estado: avisa na hora; senão, um resumo por minuto
	if net.status != _ultimo or _t <= 0.0:
		_ultimo = net.status
		_t = RELATORIO_CADA
		var vivos := 0
		var acordados := 0
		for m in get_tree().get_nodes_in_group("monsters"):
			if not m.dead:
				vivos += 1
			if m.is_physics_processing():
				acordados += 1
		print("%s SERVIDOR %s | jogadores=%d | monstros vivos=%d acordados=%d | fps=%d | quadro=%.1f ms física=%.1f ms | memória=%d MB" % [Time.get_datetime_string_from_system(), net.status, net.remotes.size(), vivos, acordados,
			Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, OS.get_static_memory_usage() / 1048576])
		if "--prof" in OS.get_cmdline_user_args():
			var env: int = net._net._bytes_env
			var rec: int = net._net._bytes_rec
			print("SERVIDOR rede: manda %.0f KB/s recebe %.0f KB/s | partes: %s" % [(env - _env) / 1024.0 / RELATORIO_CADA, (rec - _rec) / 1024.0 / RELATORIO_CADA, Prof.report(_quadros)])
			_env = env
			_rec = rec
		_quadros = 0
