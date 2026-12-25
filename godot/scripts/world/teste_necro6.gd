extends RefCounted
## Teste das últimas primordiais do Necromancer (--teste-necro --so-novas --parte=julgamento, dragao, fusao, trono). Quem chama é
## teste_necro.gd, que passa os ajudantes. Com --saida, fotografa.

const N := preload("res://scripts/game/necromante.gd")
const G := preload("res://scripts/game/necro_golpes.gd")
const P := preload("res://scripts/game/necro_prim.gd")
const E := preload("res://scripts/game/necro_estados.gd")
const Fx2 := preload("res://scripts/world/necro_prim2_fx.gd")
const Nuvem := preload("res://scripts/world/nuvem_voadora.gd")
const PARTES := ["julgamento", "dragao", "fusao", "trono"]


static func _cenas(p: Player, tipo) -> Array:
	return p.get_parent().get_children().filter(func(c): return is_instance_of(c, tipo) and not c.is_queued_for_deletion())


static func run(ilha, p: Player, parte: String, _saida: String, bicho: Callable, tira: Callable, confere: Callable, lanca: Callable, limpa: Callable) -> void:
	if parte != "" and not parte in PARTES:
		return
	var tree: SceneTree = ilha.get_tree()
	var espera := func(s: float) -> void: await tree.create_timer(s).timeout
	p.level = 400
	p._recalc()
	p.hp = p.max_hp
	p.dead = false
	p.nbuf = {}
	DayNight.force = 0.5
	var tudo := Vector2(1900, 1060)
	var chama := func() -> void:
		p.cds.clear()
		if G.exercito(p).size() < 5:
			p.cast_spell(N.CHAMADO)
			await espera.call(5.0)
	if parte in ["", "julgamento"]:
		var l := []
		for i in 7:
			l.append(bicho.call(i, Vector2.from_angle(TAU * i / 7.0 + 0.3) * Vector2(360, 200), 4.0e8))
			l[i].set_physics_process(false)
		var fora: Monster = bicho.call(0, Vector2(-930, 0), 4.0e8)
		fora.set_physics_process(false)
		for i in 3:
			var c: Monster = bicho.call(i, Vector2(-200 + 200 * i, 190), 50.0)
			c._die(null)
			c.nocaute_t = 0.0
		p.foe = l[0]
		confere.call(P.vale(p, G.JULGAMENTO) and lanca.call(G.JULGAMENTO), "o juiz sobe")
		await tira.call("julgamento", 0, [350, 800, 1250, 1900, 2350, 2500, 2700, 3400], tudo)
		confere.call(l.all(func(m): return m.hp < m.max_hp) and fora.hp == fora.max_hp, "fere os sete, e não quem está longe")
		await espera.call(1.6)
		confere.call(_cenas(p, Fx2.Julgamento).is_empty(), "o juiz vai embora")
		limpa.call()
	if parte in ["", "dragao"]:
		confere.call(not p.voando and lanca.call(G.DRAGAO) and p.voando, "monta no dragão")
		await tira.call("dragao", 0, [150, 350, 600, 1000, 1600], Vector2(1200, 860))
		confere.call(p.visual.sentado >= 0.0 and absf(p.visual.position.y + 88.0) < 6.0, "sentado na sela, a %.0f px do chão" % -p.visual.position.y)
		confere.call(Nuvem.na_rede(p) == "monta", "os outros recebem a montaria")
		if parte != "":
			for d in 8:
				p.facing = Iso.DIRS[d]
				await espera.call(0.7)
				await tira.call("dragao_d%d" % d, 0, [60, 330], Vector2(700, 520))
		var de: Vector2 = p.global_position
		p.target = de + Vector2(420, 60)
		await tira.call("dragao_v", 0, [500, 900], Vector2(1500, 860))
		confere.call(p.global_position.distance_to(de) > 90.0, "voa para onde o jogador manda")
		p.cds.clear()
		p.cast_spell(G.DRAGAO)
		await tira.call("dragao_f", 0, [200, 500, 900], Vector2(1200, 860))
		await espera.call(1.4)
		confere.call(not p.voando and Nuvem.de(p) == null and p.visual.sentado < 0.0 and absf(p.visual.position.y) < 1.0, "desmonta e volta ao chão")
		# em outro jogador: só o desenho, e ele mesmo ergue o corpo
		var r := RemotePlayer.new()
		p.get_parent().add_child(r)
		r.global_position = p.global_position + Vector2(200, 0)
		r.montaria = true
		r.anim = "sit"
		r.set("_target", r.global_position)
		Nuvem.chamar(r, true)
		await espera.call(1.0)
		confere.call(str(Nuvem.de(r).get_script().resource_path).ends_with("dragao_voador.gd") and r.visual.position.y < -60.0, "o amigo aparece montado")
		r.queue_free()
		limpa.call()
	if parte in ["", "fusao"]:
		await chama.call()
		var l := []
		for i in 5:
			l.append(bicho.call(i, Vector2(300, 20) + Vector2.from_angle(TAU * i / 5.0) * Vector2(190, 95), 4.0e8))
		p.foe = l[0]
		await espera.call(0.8)
		var grupo: Array = G.exercito(p)
		confere.call((grupo.size() < 4 or P.vale(p, G.FUSAO)) and lanca.call(G.FUSAO), "%d invocações se fundem" % grupo.size())
		await tira.call("fusao", 0, [200, 550, 900, 1150, 1500, 2300, 2700, 3100, 3600], tudo)
		var c = p.get_meta("colosso")
		var soma := 0.0
		for a in grupo:
			soma += a.power()
		confere.call(is_instance_valid(c) and G.exercito(p) == [c] and grupo.all(func(a): return not a.visible), "só o colosso de pé, com força %d (soma %d)" % [int(c.power()), int(soma)])
		confere.call(c.power() >= soma, "força somada")
		await espera.call(2.0)
		confere.call(l.filter(func(m): return m.hp < m.max_hp).size() >= 3, "a marretada fere em área")
		if parte != "":
			for d in 8:
				c.set_physics_process(false)
				c.visual.scale = Vector2.ONE
				c.facing = Iso.DIRS[d]
				c.anim = "idle"
				c.play_action("golpe", 0.95)
				var u := 0.0
				while u < 0.42:
					c.visual.tick(tree.root.get_process_delta_time(), c.facing, "golpe", 0.0)
					u += tree.root.get_process_delta_time()
					await tree.process_frame
				await tira.call("fusao_d%d" % d, 0, [10], Vector2(1100, 760))
			c.set_physics_process(true)
		c.desfazer()
		await tira.call("fusao_f", 0, [150, 500, 1000], tudo)
		await espera.call(1.0)
		confere.call(not is_instance_valid(c) and grupo.all(func(a): return a.visible and a.is_in_group("summons") and a.hp >= a.max_hp * 0.9), "as invocações voltam curadas")
		limpa.call()
	if parte in ["", "trono"]:
		await chama.call()
		var l := []
		for i in 3:
			l.append(bicho.call(i, Vector2(300, 40) + Vector2.from_angle(TAU * i / 3.0) * Vector2(120, 60), 4.0e8))
			l[i].set_physics_process(false)
		p.foe = l[0]
		await espera.call(1.0)
		var conta := func(s: float) -> float:
			var h0 := 0.0
			for m in l:
				h0 += m.hp
			await espera.call(s)
			for m in l:
				h0 -= m.hp
			return h0
		var antes: float = await conta.call(4.0)
		confere.call(P.vale(p, G.TRONO) and lanca.call(G.TRONO), "o trono sobe")
		await tira.call("trono", 0, [150, 400, 800, 1500, 2600], tudo)
		confere.call(p.visual.sentado >= 0.0 and p.visual.position.y < -20.0, "sentado no trono")
		var depois: float = await conta.call(4.0)
		confere.call(depois > antes * 1.8, "o grupo tira %.1fx mais" % (depois / maxf(1.0, antes)))
		confere.call(E.ritmo(p) == 1.0 and E.protege(p, 100) == 50, "metade do dano para quem está sentado")
		P.levantar(p)
		await tira.call("trono_f", 0, [150, 500], tudo)
		await espera.call(1.2)
		confere.call(_cenas(p, Fx2.Trono).is_empty() and p.visual.sentado < 0.0 and absf(p.visual.position.y) < 1.0, "levanta e o trono desaba")
		if parte != "":
			for d in 3:
				p.cds.clear()
				p.mp = p.max_mp
				l[0].global_position = p.global_position + Vector2([300, 0, -300][d], 60)
				p.foe = l[0]
				p.cast_spell(G.TRONO)
				await tira.call("trono_d%d" % d, 0, [1100], Vector2(760, 640))
				P.levantar(p)
				await espera.call(1.2)
		limpa.call()
