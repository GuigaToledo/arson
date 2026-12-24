extends RefCounted
## Teste (--rede --sala=x --teste-servidor --pasta=<pasta servidor/ dele>), num jogo convidado, com o servidor dedicado ligado na
## mesma sala e uma chave de administrador dos dois lados (user://gm.chave e servidor/gm/NOME.json): entra, prova a chave, dá
## ordens, luta com o monstro do servidor, ganha experiência, é silenciado e expulso. Termina em "SERVTESTE ok" ou nas falhas.

static var falhas := []
static var arvore: SceneTree


static func _ok(nome: String, v: bool, extra = "") -> bool:
	print("SERVTESTE %s | %s | %s" % ["ok" if v else "FALHA", nome, extra])
	if not v:
		falhas.append(nome)
	return v


static func _ate(seg: float, cond: Callable) -> bool:
	var fim := Time.get_ticks_msec() + seg * 1000.0
	while Time.get_ticks_msec() < fim:
		if cond.call():
			return true
		await arvore.create_timer(0.1).timeout
	return cond.call()


static func _ordem(net, o: Dictionary) -> Dictionary:
	var resp := {}
	net.gm.ordem(o, func(r): resp.merge(r, true))
	await _ate(4.0, func(): return not resp.is_empty())
	return resp


## Ordem da máquina (o que o comando "arson" faz): um arquivo na pasta de ordens.
static func _maquina(pasta: String, o: Dictionary) -> Dictionary:
	var id := "t%d" % Time.get_ticks_usec()
	o["id"] = id
	o["de"] = "teste"
	var f := FileAccess.open(pasta.path_join("ordens/.%s" % id), FileAccess.WRITE)
	f.store_string(JSON.stringify(o))
	f.close()
	DirAccess.rename_absolute(pasta.path_join("ordens/.%s" % id), pasta.path_join("ordens/%s.json" % id))
	var arq := pasta.path_join("respostas/%s.json" % id)
	await _ate(4.0, func(): return FileAccess.file_exists(arq))
	var r = JSON.parse_string(FileAccess.get_file_as_string(arq)) if FileAccess.file_exists(arq) else null
	return r if r is Dictionary else {}


static func run(ilha) -> void:
	arvore = ilha.get_tree()
	var pasta := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--pasta="):
			pasta = str(a).split("=", true, 1)[1]
	await arvore.create_timer(2.0).timeout
	var p: Player = ilha.player
	Chars.create(4, "fogo", "Provador", "arcanista")
	Chars.use(4)
	p.classe = "fogo"
	p.reload()
	p.display_name = "Provador"
	p.xp = Rules.xp_to_reach(40)
	p.level = 40
	p._recalc()
	var net = NetSync.inst
	var hospedei: bool = await _ate(6.0, func(): return net.net_ready) and net.is_host
	if hospedei:
		print("SERVTESTE hospedando até o servidor chegar")
	var t0 := Time.get_ticks_msec()
	var saiu := [0]
	net._net.fui_barrado.connect(func(_a, _b, _c): saiu[0] += 1)
	if not _ok("entrou no servidor", await _ate(45.0, func(): return net.net_ready and NetSync.is_puppet()), "%s | oficial=%s | esperou %.1f s" % [net.status, net._net.oficial, (Time.get_ticks_msec() - t0) / 1000.0]):
		return _fim()
	if hospedei:
		_ok("sabe que é o servidor oficial", net._net.oficial)
	_ok("reconhecido pela chave", await _ate(6.0, func(): return net.gm.papel == "admin"), net.gm.papel)
	var falas := []
	net.chat_received.connect(func(q, t, k): falas.append([q, t, k]))
	var r := await _ordem(net, {"op": "lista"})
	var l: Array = r.get("d", {}).get("jogadores", [])
	_ok("lista de jogadores", l.any(func(j): return j.nome == "Provador" and int(j.nivel) == 40), l.map(func(j): return "%s nv%d %s" % [j.nome, int(j.nivel), j.lugar]))
	# ---- criatura posta pelo servidor, luta e experiência
	p.global_position = Iso.to_screen(ilha._free_tile(WorldMap.CAMPO_MEIO))
	p.reset_physics_interpolation()
	await arvore.create_timer(1.0).timeout
	r = await _ordem(net, {"op": "xp", "vezes": 2, "min": 5})
	_ok("evento de experiência", r.get("ok", false), r.get("msg", ""))
	r = await _ordem(net, {"op": "criar", "tipo": "lobo", "n": 1, "dist": 3, "vida": 5000, "nivel": 40})
	_ok("criar criatura", r.get("ok", false), r.get("msg", ""))
	var veio: bool = await _ate(4.0, func(): return not net._criaturas.is_empty())
	_ok("a criatura apareceu aqui", veio)
	if veio:
		var m = net._criaturas.values()[0]
		var vida0: float = m.hp
		p.hp = p.max_hp
		await arvore.create_timer(1.0).timeout
		m.take_damage(1000, p)
		_ok("o golpe chegou ao servidor", await _ate(3.0, func(): return is_instance_valid(m) and m.hp < vida0 * 0.95), "%d de %d" % [int(m.hp), int(m.max_hp)])
		var hp0: float = p.hp
		p.immortal_t = 0.0
		_ok("a criatura me ataca", await _ate(8.0, func(): return p.hp < hp0), "%d de %d" % [int(p.hp), int(p.max_hp)])
		p.immortal_t = 9999.0
		var xp0: int = p.xp
		m.impor("prender", 3.0)
		m.take_damage(200000, p)
		_ok("matei e ganhei experiência", await _ate(4.0, func(): return p.xp > xp0), "+%d (o lobo vale %d, em dobro)" % [p.xp - xp0, int(m.info.xp) if is_instance_valid(m) else 0])
	# ---- monstro do mapa espelhado
	var perto = null
	for m in arvore.get_nodes_in_group("monsters"):
		if not m.dead and not m.reserva and m.idx >= 0 and m.idx < 100000 and not m.boss and not m.info.get("dummy", false):
			perto = m
			break
	p.global_position = perto.global_position + Vector2(60, 30)
	_ok("monstro do mapa vem do servidor", await _ate(5.0, func(): return perto.fantoche()), perto.display_name)
	# ---- presentes, céu, monstros parados
	var ouro0: int = p.gold
	r = await _ordem(net, {"op": "dar", "nome": "Provador", "tipo": "ouro", "valor": 500})
	_ok("dar ouro", await _ate(3.0, func(): return p.gold >= ouro0 + 500), r.get("msg", ""))
	var mat := str(Loot.DATA.keys()[0])
	var q0 := int(p.loot.get(mat, 0))
	r = await _ordem(net, {"op": "dar", "nome": "prov", "tipo": "item", "item": Loot.nome(mat), "valor": 7})
	_ok("dar material pelo nome", await _ate(3.0, func(): return int(p.loot.get(mat, 0)) == q0 + 7), r.get("msg", ""))
	r = await _ordem(net, {"op": "dar", "nome": "Provador", "tipo": "xp", "valor": 1000})
	_ok("dar experiência", r.get("ok", false), r.get("msg", ""))
	r = await _ordem(net, {"op": "dar", "nome": "Provador", "tipo": "teleportar", "x": 104, "y": 100})
	_ok("teleportar", await _ate(3.0, func(): return Iso.to_grid(p.global_position).distance_to(Vector2(104, 100)) < 10.0), r.get("msg", ""))
	r = await _ordem(net, {"op": "clima", "e": Weather.E.TEMPESTADE})
	_ok("clima", await _ate(3.0, func(): return Weather.inst.forcado == Weather.E.TEMPESTADE), r.get("msg", ""))
	r = await _ordem(net, {"op": "hora", "f": 0.85})
	_ok("hora", await _ate(3.0, func(): return DayNight.is_night_now() and DayNight.force > 0.8), r.get("msg", ""))
	await _ordem(net, {"op": "clima", "e": -1})
	await _ordem(net, {"op": "hora", "f": -1})
	_ok("céu volta ao normal", await _ate(3.0, func(): return Weather.inst.forcado == -1 and DayNight.force < 0.0))
	r = await _ordem(net, {"op": "paralisar", "v": true})
	_ok("parar monstros", r.get("ok", false), r.get("msg", ""))
	r = await _ordem(net, {"op": "paralisar", "v": false})
	_ok("soltar monstros", r.get("ok", false), r.get("msg", ""))
	await _ordem(net, {"op": "criar", "tipo": "goblin", "n": 3})
	_ok("três criaturas", await _ate(4.0, func(): return net._criaturas.size() >= 3), net._criaturas.size())
	r = await _ordem(net, {"op": "limpar"})
	_ok("tirar as criaturas", await _ate(4.0, func(): return net._criaturas.is_empty()), r.get("msg", ""))
	# ---- chat
	falas.clear()
	r = await _ordem(net, {"op": "falar", "texto": "Olá a todos"})
	_ok("fala do servidor", await _ate(3.0, func(): return falas.any(func(f): return f[2] == "srv" and f[1] == "Olá a todos")), falas)
	falas.clear()
	net.say("teste [b]um[/b]")
	_ok("falo no chat", await _ate(3.0, func(): return falas.any(func(f): return f[0] == "Provador")), falas)
	r = await _ordem(net, {"op": "silenciar", "nome": "Provador", "min": 5, "motivo": "teste"})
	_ok("administrador não é silenciado de dentro do jogo", not r.get("ok", true), r.get("msg", ""))
	r = await _ordem(net, {"op": "nada"})
	_ok("ordem desconhecida é recusada", not r.get("ok", true), r.get("msg", ""))
	# ---- a máquina manda em todos
	if pasta != "":
		r = await _maquina(pasta, {"op": "silenciar", "nome": "Provador", "min": 5, "motivo": "teste"})
		_ok("máquina: silenciar", r.get("ok", false), r.get("msg", ""))
		falas.clear()
		await arvore.create_timer(2.0).timeout
		net.say("ninguém ouve")
		await arvore.create_timer(1.5).timeout
		_ok("silenciado não fala", falas.is_empty(), falas)
		r = await _maquina(pasta, {"op": "silenciar", "nome": "Provador", "min": 0})
		_ok("máquina: devolver a fala", r.get("ok", false), r.get("msg", ""))
		var est = JSON.parse_string(FileAccess.get_file_as_string(pasta.path_join("estado.json")))
		_ok("retrato do servidor", est is Dictionary and est.get("jogadores", []).size() >= 1, est.get("estado", "") if est is Dictionary else "")
		r = await _maquina(pasta, {"op": "expulsar", "nome": "Provador", "motivo": "fim do teste"})
		_ok("máquina: expulsar", r.get("ok", false), r.get("msg", ""))
		_ok("saí do servidor", await _ate(4.0, func(): return net._net.barrado != "" and not net.net_ready), "%s | %s" % [net._net.barrado, net.status])
		_ok("deixei de ser da equipe", net.gm.papel == "")
	_fim()


static func _fim() -> void:
	print("SERVTESTE ok" if falhas.is_empty() else "SERVTESTE com falhas: %s" % ", ".join(falhas))
	arvore.quit()
