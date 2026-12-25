extends RefCounted
## Teste das magias do Necromancer dos níveis 72 a 120 (--teste-necro --so-novas --parte=manto, hemorragia, marca, muralha, mare, olho,
## fome). Quem chama é teste_necro.gd, que passa os ajudantes. Com --saida, fotografa.

const N := preload("res://scripts/game/necromante.gd")
const G := preload("res://scripts/game/necro_golpes.gd")
const G3 := preload("res://scripts/game/necro_golpes3.gd")
const E := preload("res://scripts/game/necro_estados.gd")
const Fx := preload("res://scripts/world/necro_magias3_fx.gd")


static func _cenas(p: Player, tipo) -> Array:
	return p.get_parent().get_children().filter(func(c): return is_instance_of(c, tipo) and not c.is_queued_for_deletion())


static func run(ilha, p: Player, parte: String, saida: String, bicho: Callable, tira: Callable, confere: Callable, lanca: Callable, limpa: Callable) -> void:
	var minhas := ["manto", "hemorragia", "marca", "muralha", "mare", "olho", "fome"]
	if parte != "" and not minhas.has(parte) and parte != "fps3":
		return
	var tree: SceneTree = ilha.get_tree()
	var espera := func(s: float) -> void: await tree.create_timer(s).timeout
	p.level = 120
	p._recalc()
	p.hp = p.max_hp
	p.dead = false
	var tela := Vector2(1100, 760)
	var chama := func() -> void:       # invocações de pé, paradas no lugar
		p.cds.clear()
		p.cast_spell(N.CHAMADO)
		await espera.call(5.0)
	if parte == "fps3":            # com janela: média e pior quadro de cada magia, na segunda vez que sai
		if "--prims" in OS.get_cmdline_user_args():
			p.level = 400
		await chama.call()
		for i in 7:
			bicho.call(i, Vector2.from_angle(TAU * i / 7.0 + 0.2) * Vector2(170 + 60 * i, 85 + 30 * i), 4.0e8).set_physics_process(false)
		p.foe = p._nearest_to(p.global_position, 20.0, {})
		for id in [""] + (G.PRIMS if "--prims" in OS.get_cmdline_user_args() else G.NOVAS4 if "--altas" in OS.get_cmdline_user_args() else G.NOVAS):
			for vez in 2:
				if id != "":
					lanca.call(id)
				var n := 0
				var soma := 0.0
				var pior := 0.0
				var t0 := Time.get_ticks_usec()
				var ant := t0
				while Time.get_ticks_usec() - t0 < 2600000:
					await tree.process_frame
					var ag := Time.get_ticks_usec()
					soma += ag - ant
					pior = maxf(pior, ag - ant)
					ant = ag
					n += 1
				if vez == 1:
					print("NOVAS fps %-18s média %d, pior quadro %.0f ms" % [id if id != "" else "(nada)", int(n * 1.0e6 / soma), pior / 1000.0])
	if parte in ["", "manto"]:
		await chama.call()
		var m: Monster = bicho.call(0, Vector2(230, 20), 4.0e6)
		m.set_physics_process(false)
		p.hp = p.max_hp * 0.5
		var h0: float = p.hp
		confere.call(is_equal_approx(E.forca(p), 1.0) and lanca.call(G.MANTO), "o manto abre")
		confere.call(is_equal_approx(E.forca(p), 1.30), "o grupo bate %.2fx" % E.forca(p))
		await tira.call("manto", 0, [250, 500, 900, 1600], tela)
		m.take_damage(3000, p)
		await espera.call(0.7)
		confere.call(p.hp > h0, "o golpe devolveu %d de vida" % int(p.hp - h0))
		for d in 8:
			p.facing = Iso.DIRS[d]
			m.take_damage(3000, p)
			await tira.call("manto_d%d" % d, 0, [200], Vector2(420, 320))
		p.nbuf["manto"] = 0.01
		await espera.call(0.2)
		confere.call(is_equal_approx(E.forca(p), 1.0), "acaba no tempo")
		p.get_meta("manto").queue_free()
		limpa.call()
	if parte in ["", "hemorragia"]:
		var a: Monster = bicho.call(2, Vector2(250, -20), 4.0e6)
		var b: Monster = bicho.call(0, Vector2(330, 60), 4.0e6)
		var c: Monster = bicho.call(1, Vector2(-420, 60), 4.0e6)
		for m in [a, b, c]:
			m.set_physics_process(false)
		p.foe = a
		confere.call(lanca.call(G.HEMORRAGIA) and a.has_meta("hemo"), "o ferimento abre")
		await tira.call("hemorragia", 0, [150, 260, 500, 1000])
		confere.call(not G3.vale_atacar(p, G.HEMORRAGIA, {}), "o automático não repete no mesmo alvo")
		var h0: float = a.hp
		for i in 20:
			a.take_damage(1000, p)
			await tree.process_frame
		confere.call(is_equal_approx(h0 - a.hp, 20000.0) and a.get_meta("hemo").guardado >= 2990.0, "20000 de dano guardam %d" % int(a.get_meta("hemo").guardado))
		await tira.call("hemorragia_i", 0, [100, 1500, 3500])
		h0 = a.hp
		var hb: float = b.hp
		await tira.call("hemorragia_z", 4750, [7700, 8080, 8180, 8350, 8700, 9500])
		confere.call(h0 - a.hp >= 2990.0 and hb - b.hp >= 2990.0 and c.hp == c.max_hp, "estoura %d nele, %d no vizinho e nada longe" % [int(h0 - a.hp), int(hb - b.hp)])
		confere.call(not a.has_meta("hemo"), "o ferimento fecha")
		p.foe = b
		lanca.call(G.HEMORRAGIA)
		await espera.call(0.8)
		b.take_damage(10000, p)
		h0 = a.hp
		b._die(p)
		await espera.call(0.5)
		confere.call(h0 - a.hp >= 1490.0, "se ele cai antes, estoura no vizinho (%d)" % int(h0 - a.hp))
		limpa.call()
		await espera.call(2.6)
		confere.call(_cenas(p, Fx.Hemorragia).is_empty(), "a cena some")
	if parte in ["", "marca"]:
		await chama.call()
		var a: Monster = bicho.call(2, Vector2(250, -20), 4.0e6)
		var b: Monster = bicho.call(0, Vector2(380, 90), 4.0e6)
		for m in [a, b]:
			m.set_physics_process(false)
		p.foe = a
		confere.call(G3.vale_atacar(p, G.MARCA, {}) and lanca.call(G.MARCA), "o coração sai")
		await tira.call("marca", 0, [200, 400, 700, 1100, 1500])
		var sm = p.summons.values()[0]
		var h0: float = a.hp
		var normal := 1000.0 * p.NecroEstados.equip(p) * lerpf(1.0, p.NecroEstados.GRUPO_X, clampf((p.level - 72) / 180.0, 0.0, 1.0))
		a.take_damage(1000, sm)
		var dela: float = h0 - a.hp
		h0 = a.hp
		a.take_damage(1000, p)
		confere.call(absf(dela - normal * 2.0) <= 2.0 and is_equal_approx(h0 - a.hp, 1000.0), "1000 da invocação viram %d; do jogador, %d" % [int(dela), int(h0 - a.hp)])
		confere.call(not G3.vale_atacar(p, G.MARCA, {}), "o automático espera a marca acabar")
		a._die(p)
		await tira.call("marca_p", 0, [150, 350, 800])
		confere.call(b.has_meta("marca") and not a.has_meta("marca"), "com ele morto o coração salta")
		b._die(p)
		await espera.call(1.6)
		confere.call(_cenas(p, Fx.Marca).is_empty(), "sem mais ninguém, some")
		limpa.call()
	if parte in ["", "muralha"]:
		await chama.call()
		var raio := float(Spells.get_spell(G.MURALHA, p.classe).radius)
		var a: Monster = bicho.call(0, Vector2(raio * 64.0 * 1.4, 0), 4.0e6)
		a.global_position = Iso.to_screen(Iso.to_grid(p.global_position) + Vector2(raio, 0))
		var b: Monster = bicho.call(1, Vector2(620, 0), 4.0e6)
		for m in [a, b]:
			m.set_physics_process(false)
		p.foe = a
		p.shield_hp = 0.0
		confere.call(lanca.call(G.MURALHA), "a espinha sobe")
		await tira.call("muralha", 0, [180, 350, 600, 1200, 2400], tela)
		p.hp = p.max_hp
		p.take_damage(1000, "Boneco de Treino")
		var levou: float = p.max_hp - p.hp
		confere.call(absf(levou - 600.0) < 40.0, "1000 viram %d" % int(levou))
		print("NOVAS nbuf ", p.nbuf, " escudo ", p.shield_hp)
		await tira.call("muralha_g", 0, [80, 200], tela)
		confere.call(a.hp < a.max_hp and b.hp == b.max_hp, "corta quem encosta (%d até agora) e só ele" % int(a.max_hp - a.hp))
		await tira.call("muralha_f", 2600, [9900, 10250, 10700], tela)
		confere.call(absf((a.max_hp - a.hp) / p.spell_power(Spells.get_spell(G.MURALHA, p.classe)) - 2.4) < 0.9, "inteira tirou %d (força %d)" % [int(a.max_hp - a.hp), int(p.spell_power(Spells.get_spell(G.MURALHA, p.classe)))])
		p.hp = p.max_hp
		p.take_damage(1000, "Boneco de Treino")
		confere.call(absf(p.max_hp - p.hp - 1000.0) < 60.0, "depois volta ao normal (%d, %s)" % [int(p.max_hp - p.hp), str(p.nbuf)])
		p.hp = p.max_hp
		limpa.call()
	if parte in ["", "mare"]:
		await chama.call()
		var l := []
		for i in 7:
			l.append(bicho.call(i, Vector2.from_angle(TAU * i / 7.0 + 0.2) * Vector2(170 + 60 * i, 85 + 30 * i), 4.0e5))
			l[i].set_physics_process(false)
		for a in p.summons.values():
			a.hp = a.max_hp * 0.3
		p.hp = p.max_hp * 0.3
		confere.call(lanca.call(G.MARE), "a maré sobe")
		await tira.call("mare", 0, [300, 550, 750, 1000, 1300, 1700, 2100], Vector2(1880, 1000))
		confere.call(l.all(func(m): return m.hp < m.max_hp), "feriu os 7; tirou %d" % int(l[0].max_hp - l[0].hp))
		confere.call(p.hp > p.max_hp * 0.6 and p.summons.values().all(func(a): return a.hp > a.max_hp * 0.6), "curou o grupo: jogador %d%%" % int(100 * p.hp / p.max_hp))
		p.hp = p.max_hp
		limpa.call()
		await espera.call(2.0)
		confere.call(_cenas(p, Fx.Mare).is_empty(), "a cena some")
	if parte in ["", "olho"]:
		var l := []
		for i in 5:
			l.append(bicho.call(i, Vector2(260, 40) + Vector2.from_angle(TAU * i / 5.0) * Vector2(230, 115), 4.0e5))
			l[i].set_physics_process(false)
		p.foe = l[0]
		confere.call(lanca.call(G.OLHO), "o céu rasga")
		await tira.call("olho", 0, [350, 700, 900, 1250, 1700, 2600, 3600, 5000, 7300], Vector2(1300, 1000))
		var feridos := l.filter(func(m): return m.hp < m.max_hp).size()
		var soma: float = l.reduce(func(s, m): return s + m.max_hp - m.hp, 0.0)
		confere.call(feridos >= 3, "queimou %d dos 5; somou %d (força %d)" % [feridos, int(soma), int(p.spell_power(Spells.get_spell(G.OLHO, p.classe)))])
		limpa.call()
		await espera.call(1.5)
		confere.call(_cenas(p, Fx.Olho).is_empty(), "o olho fecha")
	if parte in ["", "fome"]:
		await chama.call()
		confere.call(lanca.call(G.FOME), "a boca abre")
		await tira.call("fome", 0, [300, 700, 1200], tela)
		var sm = p.summons.values()[-1]
		var t0: float = sm.visual.scale.x
		for k in 12:
			var m: Monster = bicho.call(k, Vector2.from_angle(TAU * k / 12.0) * Vector2(300, 150))
			m._die(p)
			if k == 2:
				await tira.call("fome_a", 0, [200, 450, 700], tela)
			else:
				await espera.call(0.15)
		confere.call(is_equal_approx(E.forca(p), 1.8), "dez almas: o grupo bate %.2fx" % E.forca(p))
		await espera.call(3.0)
		await tira.call("fome_c", 0, [100], tela)
		confere.call(sm.visual.scale.x > t0 * 1.3, "as invocações crescem: %.2f -> %.2f" % [t0, sm.visual.scale.x])
		p.nbuf["fome"] = 0.01
		p.get_meta("fome").dura = p.get_meta("fome").t
		p.get_meta("fome").dur = p.get_meta("fome").t + 0.9
		await espera.call(1.6)
		confere.call(absf(sm.visual.scale.x - t0) < 0.02 and is_equal_approx(E.forca(p), 1.0), "no fim voltam ao tamanho (%.2f)" % sm.visual.scale.x)
		limpa.call()
	if saida != "":
		p.nbuf = {}
