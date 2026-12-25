extends RefCounted
## Testes (--teste-rede, --teste-perseguir, --teste-pvp): a rede de captura, o modo de perseguir o alvo e a luta entre jogadores.

const Ar := preload("res://scripts/game/aranhas.gd")
const Rede := preload("res://scripts/game/rede_captura.gd")


static func _preparar(ilha) -> Player:
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			Settings.auto[k] = false
	await ilha.get_tree().create_timer(2.5).timeout
	var p: Player = ilha.player
	p.immortal_t = 1.0e9
	p.global_position = Iso.to_screen(WorldMap.CAMPO_MEIO)
	return p


static func rede(ilha) -> void:
	var p: Player = await _preparar(ilha)
	var tree: SceneTree = ilha.get_tree()
	var f := []
	p.max_mp = 99999.0
	p.mp = 99999.0
	p.ferramentas.append(Ar.LACO)
	p.skills["criacao"] = [100, 0.0]
	p.fazenda = {}
	await tree.create_timer(0.3).timeout
	var ar := Monster.new().configure("aranha_jovem", p.global_position + Vector2(260, 0))
	ilha.entities.add_child(ar)
	ar.take_damage(99999999, p)
	await tree.create_timer(0.3).timeout
	var c: Node2D = p.captura
	for tenta in 40:      # a chance nunca é total
		c.alvo = ar
		c.usar()
		if ar.rede_t > 0.0:
			break
		if c.rede != null:
			c.rede.free()
	if ar.rede_t < 14.0 or ar.nocaute_t < 14.0:
		f.append("não prendeu (%.1f, %.1f)" % [ar.rede_t, ar.nocaute_t])
	await tree.create_timer(2.0).timeout
	if not is_instance_valid(c.rede) or c.rede.resta() <= 0.0:
		f.append("a rede não ficou em cima")
	if not p.fazenda.get("aranhas", []).is_empty():
		f.append("capturou de longe")
	p.global_position = ar.global_position + Vector2(20, 0)
	await tree.create_timer(1.6).timeout
	if p.fazenda.get("aranhas", []).size() != 1 or ar.nocaute_t > 0.0:
		f.append("passar por cima não recolheu: %s" % str(p.fazenda))
	if is_instance_valid(c.rede):
		f.append("a rede ficou no mapa")
	# acordada e presa: foge quando o tempo acaba
	var ar2 := Monster.new().configure("aranha_jovem", p.global_position + Vector2(300, 0))
	ilha.entities.add_child(ar2)
	await tree.process_frame
	ar2.enredar()
	var r = Rede.lancar(p, ar2, true, true)
	var fugiu := [false]
	r.ao_fugir = func(): fugiu[0] = true
	await tree.create_timer(1.2).timeout
	if ar2._stun_t < 10.0:
		f.append("a acordada não ficou presa")
	r.t = Rede.PRESA - 0.1
	await tree.create_timer(0.4).timeout
	if not fugiu[0]:
		f.append("não fugiu")
	# rede que erra murcha e some
	var r2 = Rede.lancar(p, ar2, false, true)
	await tree.create_timer(3.0).timeout
	if is_instance_valid(r2):
		f.append("a rede que errou não sumiu")
	print("REDE OK" if f.is_empty() else "REDE FALHOU " + "; ".join(f))
	tree.quit()


static func perseguir(ilha) -> void:
	var p: Player = await _preparar(ilha)
	var tree: SceneTree = ilha.get_tree()
	var f := []
	var m := Monster.new().configure("lobo", p.global_position + Vector2(620, 0))
	ilha.entities.add_child(m)
	await tree.process_frame
	m.set_physics_process(false)
	m.max_hp = 1.0e12
	m.hp = 1.0e12
	var d0 := Rules.gdist(p.global_position, m.global_position)
	p.foe = m
	p.alvo_mao = m
	await tree.create_timer(1.0).timeout
	if absf(Rules.gdist(p.global_position, m.global_position) - d0) > 0.3:
		f.append("andou com o modo desligado")
	p.foe = m
	Settings.auto["perseguir"] = true
	await tree.create_timer(5.0).timeout
	var d1 := Rules.gdist(p.global_position, m.global_position)
	if d1 > 4.1 or d1 < 2.0:
		f.append("parou a %.1f quadrados (saiu de %.1f)" % [d1, d0])
	# o alvo anda e ele vai atrás
	m.global_position += Vector2(0, 420)
	await tree.create_timer(6.0).timeout
	var d2 := Rules.gdist(p.global_position, m.global_position)
	if d2 > 4.1:
		f.append("não acompanhou o alvo: %.1f" % d2)
	# clique no chão manda mais do que a perseguição
	var longe: Vector2 = p.global_position + Vector2(-300, 0)
	p.target = longe
	await tree.create_timer(0.8).timeout
	if p._pers_anda or p.target != longe and p.global_position.distance_to(longe) > 30.0:
		f.append("não respeitou o clique no chão")
	# tecla Insert: desliga tudo, guarda o de antes no arquivo e religa
	Settings.auto["ataque"] = true
	var antes: Dictionary = Settings.auto.duplicate()
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_INSERT
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await tree.create_timer(0.3).timeout
	if Settings.pausa.is_empty() or Settings.AUTOMATICOS.any(func(k): return Settings.auto[k]) or p.foe != null:
		f.append("Pause não desligou tudo")
	Settings.save()
	var c := ConfigFile.new()
	c.load(Settings.PATH)
	if not c.get_value("config", "auto", {}).get("ataque", false):
		f.append("a pausa apagou o que estava salvo")
	p.foe = m
	p.target = null      # o clique no chão de antes ainda valia
	await tree.physics_frame
	var onde := p.global_position
	await tree.create_timer(1.5).timeout
	if p.global_position.distance_to(onde) > 6.0:
		f.append("andou pausado")
	Input.parse_input_event(tecla.duplicate())
	await tree.create_timer(0.3).timeout
	if str(Settings.auto) != str(antes):
		f.append("Pause não religou como estava")
	# personagem novo, com tudo desligado: a tecla liga a luta sozinha, e apertar de novo desliga
	for k: String in Settings.LUTA:
		Settings.auto[k] = false
	Input.parse_input_event(tecla.duplicate())
	await tree.create_timer(0.3).timeout
	if not Settings.auto.ataque or not Settings.auto.alvo or not Settings.pausa.is_empty():
		f.append("a tecla não ligou o Grande Sábio parado")
	Input.parse_input_event(tecla.duplicate())
	await tree.create_timer(0.3).timeout
	if Settings.auto.ataque or Settings.pausa.is_empty():
		f.append("a tecla não desligou o Grande Sábio")
	Settings.alternar_pausa()
	Settings.auto = antes.duplicate()
	Settings.auto["perseguir"] = false
	print("PERSEGUIR parou a %.1f, depois a %.1f" % [d1, d2])
	print("PERSEGUIR OK" if f.is_empty() else "PERSEGUIR FALHOU " + "; ".join(f))
	tree.quit()


static func pvp(ilha) -> void:
	var p: Player = await _preparar(ilha)
	var tree: SceneTree = ilha.get_tree()
	var f := []
	p.immortal_t = 0.0
	var rp: RemotePlayer = RemotePlayer.new()
	rp.uid = "rival"
	rp.display_name = "Rival"
	rp.position = p.global_position + Vector2(160, 0)
	ilha.entities.add_child(rp)
	rp.pvp = true
	await tree.create_timer(0.3).timeout
	if rp.adversario() or is_instance_valid(rp.alvo_pvp):
		f.append("adversário com o meu PvP desligado")
	p.pvp = true
	p.grupo = "g"
	rp.grupo = "g"
	if rp.adversario():
		f.append("adversário do mesmo grupo")
	rp.grupo = ""
	await tree.create_timer(0.3).timeout
	var a = rp.alvo_pvp
	if NetSync.inst == null or not is_instance_valid(a):
		f.append("não virou alvo (rede=%s, adversario=%s)" % [NetSync.inst != null, rp.adversario()])
	else:
		if not a.is_in_group("monsters") or a.visual.visible:
			f.append("o alvo não está certo")
		# dez segundos de golpes: fortes e fracos, muitos ou poucos, gastam o mesmo balde
		for caso in [[1.0e7, 4], [3.0e4, 30]]:
			a._balde = a.CABE
			a._maior_t = 0.0
			var soma := 0.0
			for s in 100:
				a._balde = minf(a.CABE, a._balde + a.ENCHE * 0.1)
				if s % maxi(1, 40 / int(caso[1])) == 0:
					soma += a.fracao(float(caso[0]) * randf_range(0.6, 1.0))
			print("PVP em 10 s, golpe de %d: %.0f%% da vida" % [int(caso[0]), soma * 100.0])
			if soma < 0.6 or soma > 1.0:
				f.append("10 s tiraram %.2f" % soma)
		# as invocações vão no jogador inimigo, mesmo com criaturas mais perto; só trocam pela que bater em mim
		p.vocacao = "necromancer"
		p.immortal_t = 1.0e9
		var c = load("res://scripts/game/ceifador.gd").criar(p, 1)
		c.position = p.global_position + Vector2(-40, 20)
		p.get_parent().add_child(c)
		var bichos := []
		for i in 3:
			var m := Monster.new().configure(["orc", "goblin", "esqueleto"][i], p.global_position + Vector2(-90, 30 * i - 30), false, 999, 1)
			ilha.entities.add_child(m)
			m.max_hp = 1.0e12
			m.hp = 1.0e12
			m.info = m.info.duplicate(true)
			m.info["aggro"] = 0.0
			m.info["speed"] = 0.0
			m.info["atk"] = 0.0      # não derruba a invocação no meio do teste
			bichos.append(m)
		await tree.create_timer(1.5).timeout
		if c.foe != a:
			f.append("a invocação não foi no jogador inimigo (%s)" % [c.foe])
		p.take_damage(10, str(bichos[1].info.name))
		await tree.create_timer(1.8).timeout
		if c.foe != bichos[1]:
			f.append("a invocação não trocou pela criatura que me bateu (%s)" % [c.foe])
		print("PVP depois de trocar, quem ainda me bate: ", p.feriu_t, " e persegue ", bichos.map(func(m): return m.foe))
		for m in bichos:      # as acertadas revidam em mim enquanto viverem: a volta é depois que elas caem
			m.queue_free()
		bichos.clear()
		await tree.create_timer(1.8).timeout
		if c.foe != a:
			f.append("a invocação não voltou para o jogador")
		print("PVP invocação: jogador, criatura que bateu, jogador de novo")
		for m in bichos:
			m.queue_free()
		c.queue_free()
		p.immortal_t = 0.0
		a._imune = 0.0
		if not a.cc_stun(5.0) or a.cc_stun(5.0):
			f.append("controle sem imunidade")
	# do lado de quem apanha
	p.hp = p.max_hp
	p.shield_hp = 0.0
	p.golpe_pvp(0.1, "", 0.0, "Rival")
	var tirou: float = 1.0 - p.hp / p.max_hp
	if tirou < 0.05 or tirou > 0.11:
		f.append("golpe de 10%% tirou %.3f" % tirou)
	var h: float = p.hp
	p._heal(p.max_hp * 0.01)
	if p.hp - h > p.max_hp * 0.0045 + 1.0:
		f.append("a cura não diminuiu")
	p.alternar_pvp()
	if not p.pvp:
		f.append("desligou no meio da luta")
	var xp0: float = p.xp
	p.hp = 1.0
	p.golpe_pvp(0.15, "", 0.0, "Rival")
	await tree.create_timer(0.2).timeout
	if not p.dead or p.xp != xp0:
		f.append("morte: caiu=%s xp %s -> %s" % [p.dead, xp0, p.xp])
	print("PVP OK" if f.is_empty() else "PVP FALHOU " + "; ".join(f))
	tree.quit()


## O que quem hospeda responde (--teste-anfitriao): convite, aceite, expulsão e golpes entre jogadores, honestos e adulterados.
class RedeFalsa:
	var player = null
	var remotes := {}
	var uid := "host"
	var _srv := true
	var admin = null
	var saiu := []
	func quem(u: String): return remotes.get(u)
	func send_to(p: String, e: Dictionary) -> void: saiu.append([p, e])
	func da_equipe(_u: String) -> bool: return false


static func anfitriao(ilha) -> void:
	var p: Player = await _preparar(ilha)
	var tree: SceneTree = ilha.get_tree()
	var G = load("res://scripts/game/grupo.gd")
	var f := []
	G.convidados = {}
	var rede_ := RedeFalsa.new()
	for u in ["a", "b", "c"]:
		var rp: RemotePlayer = RemotePlayer.new()
		rp.uid = u
		rp.display_name = "Jogador " + u.to_upper()
		rp.position = p.global_position + Vector2(60 * rede_.remotes.size(), 80)
		ilha.entities.add_child(rp)
		rede_.remotes[u] = rp
	await tree.process_frame
	var pd = load("res://scripts/net/net_pedidos.gd").new(rede_)
	var A = rede_.remotes.a
	var B = rede_.remotes.b
	var C = rede_.remotes.c
	A.grupo = "a"
	pd.tratar("b", {"t": "pinv", "to": "c", "k": "c", "grupo": "a"})      # B não é do grupo: não pode convidar
	if not rede_.saiu.is_empty():
		f.append("convite de quem está fora")
	B.grupo = "a"
	if G.dividem(A, A.global_position, [A, B, C]).size() != 1:
		f.append("dividiu com quem não foi convidado")
	pd.tratar("a", {"t": "pinv", "to": "b", "k": "c", "grupo": "a"})
	pd.tratar("b", {"t": "pinv", "to": "a", "k": "a", "grupo": "a"})
	if rede_.saiu.size() != 2 or rede_.saiu[0][0] != "b" or rede_.saiu[1][1].k != "a":
		f.append("convite e aceite: %s" % str(rede_.saiu))
	if G.dividem(A, A.global_position, [A, B, C]).size() != 2:
		f.append("não dividiu com o convidado")
	rede_.saiu.clear()
	pd.tratar("b", {"t": "pinv", "to": "a", "k": "x", "grupo": "a"})      # só o líder expulsa
	if not rede_.saiu.is_empty():
		f.append("expulsão por quem não é líder")
	pd.tratar("a", {"t": "pinv", "to": "b", "k": "x", "grupo": "a"})
	if rede_.saiu.size() != 1 or G.vale("b", "a"):
		f.append("o líder não expulsou")
	# luta
	rede_.saiu.clear()
	A.pvp = true
	pd.tratar("a", {"t": "pvp", "to": "c", "f": 0.1, "k": "", "d": 0.0})
	if not rede_.saiu.is_empty():
		f.append("feriu quem não ligou o PvP")
	C.pvp = true
	var tirou := 0.0
	for i in 300:      # adulterado: 300 golpes cheios de uma vez
		pd.tratar("a", {"t": "pvp", "to": "c", "f": 0.9, "k": "", "d": 0.0})
	for s in rede_.saiu:
		tirou += s[1].f
	if tirou <= 0.05 or tirou > 0.25:
		f.append("golpes adulterados tiraram %.2f de uma vez" % tirou)
	rede_.saiu.clear()
	C.grupo = "a"
	pd._ritmos.clear() if pd.get("_ritmos") != null else null
	pd.tratar("a", {"t": "pvp", "to": "c", "f": 0.02, "k": "preso", "d": 1.0})
	if not rede_.saiu.is_empty():
		f.append("feriu o próprio grupo")
	print("ANFITRIAO adulterado tirou %.0f%% de uma vez" % (tirou * 100.0))
	print("ANFITRIAO OK" if f.is_empty() else "ANFITRIAO FALHOU " + "; ".join(f))
	tree.quit()


## --teste-frente: o Ceifador e o Rei do Abismo batem de frente para o alvo e acertam (antes viravam de costas ao começar o golpe).
static func frente(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var gm = await load("res://scripts/world/teste_ceifador.gd").preparar(ilha)
	if gm == null:
		return
	var p: Player = ilha.player
	var f := []
	for qual in ["ceifador", "rei"]:
		if qual == "ceifador":
			gm.invocar_ceifador(1)
		else:
			gm.invocar_rei(1)
		var s = null
		for i in 60:
			await tree.create_timer(0.2).timeout
			var x = gm.ceifador if qual == "ceifador" else gm.rei
			if x != null and is_instance_valid(x) and x.get("_chegando") != true:
				s = x
			if s != null and s._ocupada <= 0.0:
				break
		if s == null:
			f.append("%s não veio" % qual)
			continue
		# o alvo fica do lado oposto ao dono: o passo de volta é justamente o que virava as costas
		gm.invocar("orc", 1, 60, 9.0e9, 0.01, 0.0, "passiva", 7.0)
		var alvo = null
		for m in tree.get_nodes_in_group("monsters"):
			if not m.dead:
				alvo = m
		var golpes := 0
		var costas := 0
		var acertos := 0
		var antes := ""
		var vida: float = alvo.hp
		var an := "ceifa" if qual == "ceifador" else "golpe"
		var fim := Time.get_ticks_msec() + 14000
		while Time.get_ticks_msec() < fim:
			await tree.physics_frame
			if s.anim == an and antes != an:
				golpes += 1
				await tree.physics_frame
				await tree.physics_frame
				if absf(Iso.dir_vector(s.facing).angle_to(alvo.global_position - s.global_position)) > PI / 3.0:
					costas += 1
				vida = alvo.hp
				await tree.create_timer(1.0).timeout
				if alvo.hp < vida:
					acertos += 1
			antes = s.anim
		print("FRENTE_%s golpes=%d de_costas=%d acertos=%d" % [qual, golpes, costas, acertos])
		if golpes < 3 or costas > 0 or acertos < golpes - 1:      # o último pode cair no fim do tempo
			f.append("%s: %d golpes, %d de costas, %d acertos" % [qual, golpes, costas, acertos])
		s.queue_free()
		alvo.queue_free()
		await tree.create_timer(0.5).timeout
	print("FRENTE OK" if f.is_empty() else "FRENTE FALHOU: " + "; ".join(f))
	tree.quit()
