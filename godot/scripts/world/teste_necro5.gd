extends RefCounted
## Teste das primordiais do Necromancer (--teste-necro --so-novas --parte=lua, exercito, avatar, coracao, eclipse). Quem chama é
## teste_necro.gd, que passa os ajudantes. Com --saida, fotografa.

const N := preload("res://scripts/game/necromante.gd")
const G := preload("res://scripts/game/necro_golpes.gd")
const P := preload("res://scripts/game/necro_prim.gd")
const E := preload("res://scripts/game/necro_estados.gd")
const Fx := preload("res://scripts/world/necro_prim_fx.gd")
const PARTES := ["lua", "exercito", "avatar", "coracao", "eclipse"]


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
	var forca := func(id: String) -> float: return p.spell_power(Spells.get_spell(id, p.classe))
	var chama := func() -> void:
		p.cds.clear()
		if G.exercito(p).size() < 5:
			p.cast_spell(N.CHAMADO)
			await espera.call(5.0)
	var fecha := func(nome: String) -> void:      # adianta o fim da cena
		p.nbuf = {}
		var c = p.get_meta(nome)
		c.dura = c.t
		c.dur = c.t + 1.8
	if parte in ["", "lua"]:
		await chama.call()
		var l := []
		for i in 4:
			l.append(bicho.call(i, Vector2.from_angle(TAU * i / 4.0) * Vector2(330, 170), 4.0e8))
			l[i].set_physics_process(false)
		p.foe = l[0]
		confere.call(P.vale(p, G.LUA) and lanca.call(G.LUA), "a lua desce")
		await tira.call("lua", 0, [250, 600, 1000, 1350, 2200, 5000], tudo)
		confere.call(E.forca(p) >= 2.5 and not P.vale(p, G.LUA), "o grupo bate %.2fx" % E.forca(p))
		confere.call(l.all(func(m): return m.hp < m.max_hp), "a chegada fere os quatro")
		fecha.call("lua")
		await espera.call(2.0)
		confere.call(_cenas(p, Fx.Lua).is_empty() and is_equal_approx(E.forca(p), 1.0), "a lua vai embora")
		limpa.call()
	if parte in ["", "exercito"]:
		await chama.call()
		var l := []
		for i in 5:
			l.append(bicho.call(i, Vector2(330, 0) + Vector2.from_angle(TAU * i / 5.0) * Vector2(210, 110), 4.0e8))
		p.foe = l[0]
		await espera.call(1.0)
		confere.call((G.exercito(p).size() < 2 or P.vale(p, G.EXERCITO)) and lanca.call(G.EXERCITO), "as sombras se levantam")
		await tira.call("exercito", 0, [200, 500, 900, 1800, 3200, 5000], Vector2(1500, 900))
		var c = p.get_meta("exercito")
		confere.call(c._c.size() >= mini(8, G.exercito(p).size() - 1), "%d cópias para %d invocações" % [c._c.size(), G.exercito(p).size()])
		var m: Monster = l[0]
		var a: Node = G.exercito(p)[0]
		for x in G.exercito(p):
			x.set_physics_process(false)
		await espera.call(1.2)
		var h0: float = m.hp
		m.take_damage(100000, a)
		var um: float = h0 - m.hp
		await espera.call(0.5)
		confere.call(absf((h0 - m.hp) / um - 1.0 - P.COPIA) < 0.35 and h0 - m.hp > um * (1.0 + P.COPIA * 0.8), "golpe de %d, com a cópia %d" % [int(um), int(h0 - m.hp)])
		for x in G.exercito(p):
			x.set_physics_process(true)
		fecha.call("exercito")
		await espera.call(2.0)
		confere.call(_cenas(p, Fx.Exercito).is_empty() and p.get_parent().get_children().filter(func(q): return q is AnimatedSprite2D and q.material is ShaderMaterial and q.material.shader == Fx.VULTO).is_empty(), "as sombras se desfazem")
		limpa.call()
	if parte in ["", "avatar"]:
		var l := []
		for i in 5:
			l.append(bicho.call(i, Vector2.from_angle(TAU * i / 5.0 + 0.2) * Vector2(170, 88), 4.0e8))
			l[i].set_physics_process(false)
		l[2].hp = l[2].max_hp * 0.2
		p.foe = l[0]
		p.hp = p.max_hp * 0.3
		confere.call(P.vale(p, G.AVATAR) and lanca.call(G.AVATAR), "a transformação começa")
		await tira.call("avatar", 0, [200, 420, 620, 850, 1100, 1300, 1500, 2100], Vector2(1200, 860))
		confere.call(p.hp > p.max_hp * 0.95 and l[2].dead, "vida cheia, e quem estava no fim cai")
		confere.call(p.visual.modulate.a < 0.05 and E.forca(p) >= 1.8, "o corpo some no ceifador e o grupo bate %.2fx" % E.forca(p))
		p.hp = 100.0
		p.take_damage(90000000, "Teste")
		confere.call(not p.dead and p.hp >= 1.0, "a morte não aceita (vida %.0f)" % p.hp)
		p.hp = p.max_hp
		limpa.call()
		if parte != "":
			for d in 8:
				var m: Monster = bicho.call(1, Iso.dir_vector(Iso.DIRS[d]) * 130.0, 4.0e8)
				m.set_physics_process(false)
				p.get_meta("avatar").dura = 99.0
				p.get_meta("avatar").dur = 100.0
				p.nbuf["avatar"] = 99.0
				p.get_meta("avatar")._falta = 0.0
				await tira.call("avatar_d%d" % d, 0, [330], Vector2(620, 520))
				limpa.call()
				await espera.call(0.4)
		fecha.call("avatar")
		await tira.call("avatar_f", 0, [250, 600], Vector2(1200, 860))
		await espera.call(1.6)
		confere.call(_cenas(p, Fx.Avatar).is_empty() and p.visual.modulate.a > 0.99, "volta ao corpo dele")
		limpa.call()
	if parte in ["", "coracao"]:
		var l := []
		for i in 6:
			l.append(bicho.call(i, Vector2(330, 30) + (Vector2.from_angle(TAU * i / 5.0) * Vector2(330, 165) if i > 0 else Vector2.ZERO), 4.0e8))
			l[i].set_physics_process(false)
		var fora: Monster = bicho.call(0, Vector2(-760, 60), 4.0e8)
		fora.set_physics_process(false)
		p.foe = l[0]
		confere.call(lanca.call(G.CORACAO), "o coração sobe")
		await tira.call("coracao", 0, [300, 700, 1120, 1250, 1500, 3200, 6100], tudo)
		confere.call(l.all(func(m): return m.hp < m.max_hp), "todos no raio sentem as batidas")
		confere.call(E.forca(p) >= 1.4, "seis batidas: o grupo bate %.2fx" % E.forca(p))
		p.get_meta("coracao").dura = p.get_meta("coracao").t
		p.get_meta("coracao").dur = p.get_meta("coracao").t + 1.8
		await tira.call("coracao_f", 0, [150, 400, 800], tudo)
		await espera.call(1.6)
		confere.call(_cenas(p, Fx.Coracao).is_empty(), "o coração se rasga e some")
		p.nbuf = {}
		limpa.call()
	if parte in ["", "eclipse"]:
		var l := []
		for i in 7:
			l.append(bicho.call(i, Vector2.from_angle(TAU * i / 7.0) * Vector2(420, 220), 4.0e8))
			l[i].set_physics_process(false)
		var fora: Monster = bicho.call(0, Vector2(-930, 0), 4.0e8)
		fora.set_physics_process(false)
		p.foe = l[0]
		confere.call(P.vale(p, G.ECLIPSE) and lanca.call(G.ECLIPSE), "o sol morre")
		await tira.call("eclipse", 0, [300, 700, 1300, 1900, 2600, 5000], tudo)
		confere.call(l.all(func(m): return m.hp < m.max_hp), "as lanças acham os sete")
		var c = p.get_meta("eclipse")
		confere.call(c._i > 30, "%d lanças em %.1f s" % [c._i, c.t - c.CAI])
		fecha.call("eclipse")
		await espera.call(2.0)
		confere.call(_cenas(p, Fx.Eclipse).is_empty(), "o céu volta")
		limpa.call()
	DayNight.force = -1.0
