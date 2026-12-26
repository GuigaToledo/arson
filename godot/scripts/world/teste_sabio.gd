extends RefCounted
## Teste do Grande Sábio (--teste-sabio): a magia escolhida é a de maior dano esperado no alvo, muda com a fraqueza, pula o que está em
## recarga, não gasta magia grande em quem está no fim, a cura escolhida é a que deixa a vida mais perto de cheia e os buffs voltam.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(3.0).timeout
	var ok := [true]
	var confere := func(c: bool, txt: String) -> void:
		print("SABIO ", "ok   " if c else "FALHOU ", txt)
		ok[0] = ok[0] and c
	var p: Player = ilha.player
	Chars.create(4, str(Pilares.VOCACOES.arcanista.kit), "Teste Sabio", "arcanista")
	Chars.use(4)
	p.classe = str(Chars.info(4).classe)
	p.reload()
	p.photo_mode = true
	if GameMaster.inst == null:
		GameMaster.inst = preload("res://scripts/gm/game_master.gd").new()
	GameMaster.inst.p = p
	while p.dead:
		await tree.create_timer(0.3).timeout
	p.level = 400
	p.skills.magia = [300, 0.0]
	p._recalc()
	p.max_mp = 1.0e6
	p.mp = p.max_mp
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			Settings.auto[k] = false
	p.global_position = Iso.to_screen(Vector2(WorldMap.CAMPO_MEIO))
	for m in tree.get_nodes_in_group("monsters"):
		if Rules.gdist(m.global_position, p.global_position) < 40.0:
			m.queue_free()
	await tree.create_timer(0.5).timeout
	var bicho := func(vida: float, onde: Vector2) -> Monster:
		var m: Monster = GameMaster.inst.invocar("minotauro_do_caos", 1, 400, 0.0, 0.0, 1.0, "Padrão", 3.0)[0]
		m.global_position = p.global_position + onde
		m.info = m.info.duplicate()
		m.info.fraco = []
		m.info.resiste = []
		m.max_hp = vida
		m.hp = vida
		m.set_physics_process(false)
		return m
	var alvo: Monster = bicho.call(1.0e12, Vector2(220, 0))
	p.foe = alvo
	p.bar = ["fogo:4", "vento:4", "raio:4", "lava:4", "vento:1", "fogo:1", "raio:1"]
	p.cds.clear()
	p.combo_t = 0.0
	var melhor := func() -> String:
		var x := ""
		var v := 0.0
		for a in p._ataques(3.0):
			if a.forca > v:
				v = a.forca
				x = a.id
		return x
	var a: String = melhor.call()
	confere.call(p._valor_magia("fogo:4", p.magia_variada("fogo:4"), 1) > 0.0 and a != "", "escolhe pelo dano esperado: %s" % a)
	alvo.info.fraco = ["vento"]
	alvo.info.resiste = [a.get_slice(":", 0)]
	var b: String = melhor.call()
	confere.call(b != a and not alvo.info.resiste.has(b.get_slice(":", 0)), "com resistência a %s ele troca para %s" % [a, b])
	alvo.info.resiste = ["fogo", "vento", "raio", "lava"]
	alvo.info.fraco = []
	confere.call(melhor.call() == a, "resistente a tudo: volta ao maior dano")
	alvo.info.resiste = []
	p.cds[a] = 9.0
	var c: String = p.escolher_ataque(3.0)
	confere.call(c != "" and c != a, "%s em recarga: lança %s sem esperar" % [a, c])
	p.cds.clear()
	alvo.hp = 10.0
	p.bar = ["fogo:4", "vento:1", "prim:ruina"]
	var d: String = p.escolher_ataque(3.0)
	var voltas: Array = p.bar.slice(0, 2).map(func(id): return float(p.magia_variada(id).cd))
	confere.call(float(p.magia_variada(d).cd) == voltas.min() and not p._auto_prim(), "alvo no fim: usa %s e guarda a primordial" % d)
	alvo.hp = alvo.max_hp
	# cura
	p.bar = ["luz:1", "luz:4", "luz:3"]
	var cura := func(falta: float) -> String:
		p.cds.clear()
		p.hp = p.max_hp - falta
		return p.melhor_cura()
	var pouca: float = p.spell_power(p.magia_variada("luz:1")) * 0.5
	p.max_hp = 1.0e7
	var x1: String = cura.call(pouca)
	var x2: String = cura.call(p.max_hp * 0.9)
	var maior := ""
	var mv := 0.0
	for id in p.bar:
		var s: Dictionary = p.magia_variada(id)
		var v: float = p.spell_power(s) * (1.55 if s.type == "chainheal" else 0.87)
		if v > mv:
			mv = v
			maior = id
	confere.call(x1 == "luz:1" and x2 == maior, "ferida leve: %s; ferida grave: %s" % [x1, x2])
	p.cds[maior] = 5.0
	var outra: bool = p.bar.any(func(id): return id != "" and id != maior and str(p.magia_variada(id).get("type", "")) in ["heal", "chainheal"])      # o Arcanista só tem a Cura Maior
	confere.call(p.melhor_cura() != maior and (p.melhor_cura() != "") == outra, "com ela em recarga, usa %s" % p.melhor_cura())
	# buffs e ritmo, com tudo ligado
	p._recalc()
	p.max_mp = 1.0e6
	p.mp = p.max_mp
	p.hp = p.max_hp
	p.cds.clear()
	p.bar = p.Progressao.da_classe("arcanista").filter(func(id): return not id in ["prim:voar"] and p.spell_unlocked(id))
	for k in ["ataque", "cura", "escudo_auto"]:
		Settings.auto[k] = true
	p.hot_t = 0.0
	p.buff_t = 0.0
	p.nbuf.clear()
	var parado := 0.0
	var t := 0.0
	while t < 20.0:
		await tree.process_frame
		var dt := tree.root.get_process_delta_time()
		t += dt
		p.mp = p.max_mp
		p.foe = alvo
		if p._action_time <= 0.0:
			parado += dt
		if t > 10.0 and not ok.has("buffs"):
			ok.append("buffs")
			confere.call(p.Papeis.tem(p, "guerra") and p.buff_t > 0.0 and p.Papeis.tem(p, "fenix"), "bênção de guerra, aura e fênix ligadas")
			p.nbuf.erase("a:guerra")
			p.cds.erase("luz:2")
	confere.call(p.Papeis.tem(p, "guerra"), "a bênção acabou e voltou sozinha")
	confere.call(parado / t < 0.45, "parado entre as magias: %d%% do tempo" % int(parado / t * 100.0))
	print("SABIO OK" if ok[0] else "SABIO FALHOU")
	tree.quit()
