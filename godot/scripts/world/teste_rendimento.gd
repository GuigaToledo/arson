extends RefCounted
## Mede quanto cada magia rende de verdade, para o Grande Sábio escolher (--teste-rendimento --voc=arcanista --parte=0/4).
## Lança uma de cada vez no meio de cinco alvos e divide o dano pela força da magia: "um" é só no alvo, "cinco" é a soma de todos.
## O resultado vai para data/rendimento.json (junta as partes: ferramentas/junta_rendimento.py). Relógio fixo: --fixed-fps 30.

const LIMITE := 13.0               # segundos de espera por magia
const CALMA := 2.6                 # sem dano por este tempo depois do primeiro golpe: acabou


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var D = load("res://scripts/world/teste_dano.gd")
	await tree.create_timer(3.0).timeout
	var voc: String = D._arg("voc", "arcanista")
	var parte: PackedStringArray = str(D._arg("parte", "0/1")).split("/")
	var p: Player = ilha.player
	Chars.create(4, str(Pilares.VOCACOES[voc].kit), "Teste Rende", voc)
	Chars.use(4)
	p.classe = str(Chars.info(4).classe)
	p.reload()
	p.photo_mode = true
	if GameMaster.inst == null:
		GameMaster.inst = preload("res://scripts/gm/game_master.gd").new()
	GameMaster.inst.p = p
	while p.dead:
		await tree.create_timer(0.3).timeout
	p.mago_real = true
	p.level = 400
	for k in p.skills:
		p.skills[k] = [400, 0.0]
	p._recalc()
	p.max_mp = 1.0e7
	p.immortal_t = 1.0e9
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			Settings.auto[k] = false
	p.global_position = Iso.to_screen(Vector2(WorldMap.CAMPO_MEIO))
	for m in tree.get_nodes_in_group("monsters"):
		if Rules.gdist(m.global_position, p.global_position) < 40.0:
			m.queue_free()
	await tree.create_timer(0.5).timeout
	var ids: Array = p.Progressao.da_classe(voc).filter(func(id):
		var s := Spells.get_spell(id, p.classe)
		return p.spell_unlocked(id) and (Spells.is_attack(s) or str(id).begins_with("prim:")) and not id in ["prim:voar", "prim:dragao", "prim:coruja", "prim:fenda", "prim:fusao", "prim:trono", "prim:exercito", "prim:ascensao"])
	for i in ids.size():
		if D._arg("id", ids[i]) != ids[i] or i % int(parte[1]) != int(parte[0]):
			continue
		var id: String = ids[i]
		var s := Spells.get_spell(id, p.classe)
		var l: Array = []
		for j in 5:
			var m: Monster = GameMaster.inst.invocar("minotauro_do_caos", 1, 400, 0.0, 0.0, 1.0, "Padrão", 3.0)[0]
			m.global_position = p.global_position + Vector2(260, 0) + (Vector2.ZERO if j == 0 else Vector2.from_angle(TAU * j / 4.0) * Vector2(110, 55))
			m.info = m.info.duplicate()
			for k in ["regen", "fraco", "resiste", "el", "habilidades"]:
				m.info.erase(k)
			m.max_hp = 1.0e13
			m.hp = m.max_hp
			m.vida_mult = 1.0e7
			m.set_physics_process(false)
			l.append(m)
		p.cds.clear()
		p.combo = {}
		p.combo_t = 0.0
		p.mp = p.max_mp
		p.hp = p.max_hp
		p.nbuf = {}
		p.pacto_t = 0.0
		p.buff_t = 0.0
		p.foe = l[0]
		p._action_time = 0.0
		p._atk_cd = 1.0e9             # sem o ataque básico na conta
		Medidor.zerar()
		var pw: float = p.spell_power(s)
		p.cast_spell(id)
		if id == "prim:colapso":
			await tree.create_timer(5.0).timeout
			p.cds.clear()
			p.cast_spell(id)
		var t := 0.0
		var quieto := 0.0
		var total := 0.0
		while t < LIMITE and (total <= 0.0 or quieto < CALMA):
			await tree.process_frame
			var d := tree.root.get_process_delta_time()
			t += d
			quieto += d
			var veio := 0.0
			for m in l:
				veio += m.max_hp - m.hp
			if veio > total + 0.5:
				total = veio
				quieto = 0.0
		var base := pw if pw > 1.0 else 0.0
		print("REND {\"id\": \"%s\", \"um\": %.3f, \"cinco\": %.3f, \"dura\": %.1f}" % [id, (l[0].max_hp - l[0].hp) / maxf(1.0, base), total / maxf(1.0, base), t - quieto])
		for m in l:
			m.queue_free()
		for q in tree.get_nodes_in_group("summons"):
			q.queue_free()
		for n in ["avatar", "coracao", "eclipse", "lua", "hemo", "marca"]:
			if p.has_meta(n) and is_instance_valid(p.get_meta(n)):
				p.get_meta(n).queue_free()
				p.remove_meta(n)
		await tree.create_timer(0.6).timeout
	print("REND fim")
	tree.quit()
