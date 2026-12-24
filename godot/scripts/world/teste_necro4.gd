extends RefCounted
## Teste das magias do Necromancer dos níveis 100 a 120 (--teste-necro --so-novas --parte=podridao, cemiterio, banquete, ceifa,
## procissao, noite). Quem chama é teste_necro.gd, que passa os ajudantes. Com --saida, fotografa.

const N := preload("res://scripts/game/necromante.gd")
const G := preload("res://scripts/game/necro_golpes.gd")
const G4 := preload("res://scripts/game/necro_golpes4.gd")
const E := preload("res://scripts/game/necro_estados.gd")
const Fx := preload("res://scripts/world/necro_magias4_fx.gd")


static func _cenas(p: Player, tipo) -> Array:
	return p.get_parent().get_children().filter(func(c): return is_instance_of(c, tipo) and not c.is_queued_for_deletion())


static func run(ilha, p: Player, parte: String, _saida: String, bicho: Callable, tira: Callable, confere: Callable, lanca: Callable, limpa: Callable) -> void:
	if parte != "" and not parte in ["podridao", "cemiterio", "banquete", "ceifa", "procissao", "noite"]:
		return
	var tree: SceneTree = ilha.get_tree()
	var espera := func(s: float) -> void: await tree.create_timer(s).timeout
	p.level = 120
	p._recalc()
	p.hp = p.max_hp
	p.dead = false
	p.nbuf = {}
	DayNight.force = 0.5
	var tela := Vector2(1100, 760)
	var forca := func(id: String) -> float: return p.spell_power(Spells.get_spell(id, p.classe))
	var chama := func() -> void:
		p.cds.clear()
		p.cast_spell(N.CHAMADO)
		await espera.call(5.0)
	if parte in ["", "podridao"]:
		var l := []
		for i in 4:
			l.append(bicho.call(i, Vector2(200 + 95 * i, 10 * i), 4.0e6))
			l[i].set_physics_process(false)
		var longe: Monster = bicho.call(1, Vector2(-520, 60), 4.0e6)
		longe.set_physics_process(false)
		p.foe = l[0]
		confere.call(G4.vale_atacar(p, G.PODRIDAO, {}) and lanca.call(G.PODRIDAO), "o toque sai")
		await tira.call("podridao", 0, [180, 420, 900, 2200, 4200], tela)
		confere.call(l.all(func(m): return E.podre(m)) and not E.podre(longe), "pega os 4 encostados e não o de longe")
		confere.call(not G4.vale_atacar(p, G.PODRIDAO, {}), "o automático não repete no mesmo alvo")
		var h0: float = l[0].hp
		l[0].take_damage(1000, p)
		confere.call(h0 - l[0].hp >= 1349.0, "sem defesa: 1000 viram %d" % int(h0 - l[0].hp))
		l[3]._die(p)
		await tira.call("podridao_m", 0, [150, 500], tela)
		await espera.call(8.0)
		confere.call(not E.podre(l[0]), "a podridão passa")
		print("NOVAS podridao no primeiro: %.2f da força" % ((l[0].max_hp - l[0].hp) / forca.call(G.PODRIDAO)))
		await espera.call(1.5)
		confere.call(_cenas(p, Fx.Podridao).is_empty(), "a cena some")
		limpa.call()
	if parte in ["", "cemiterio"]:
		var l := []
		for i in 5:
			l.append(bicho.call(i, Vector2(260, 40) + Vector2.from_angle(TAU * i / 5.0) * Vector2(170, 85), 4.0e6))
			l[i].set_physics_process(false)
		p.foe = l[0]
		confere.call(lanca.call(G.CEMITERIO), "as lápides sobem")
		await tira.call("cemiterio", 0, [300, 600, 1400, 2200, 3600, 6000, 12600], Vector2(1200, 800))
		var soma: float = l.reduce(func(s, m): return s + m.max_hp - m.hp, 0.0)
		confere.call(soma > forca.call(G.CEMITERIO), "esqueletos tiraram %.2f da força, em %d dos 5" % [soma / forca.call(G.CEMITERIO), l.filter(func(m): return m.hp < m.max_hp).size()])
		await espera.call(2.6)
		confere.call(_cenas(p, Fx.Cemiterio).is_empty(), "o cemitério afunda")
		limpa.call()
	if parte in ["", "banquete"]:
		await chama.call()
		limpa.call()
		await espera.call(0.3)
		confere.call(not lanca.call(G.BANQUETE), "sem corpo não há banquete")
		for i in 5:
			var m: Monster = bicho.call(i, Vector2.from_angle(TAU * i / 5.0 + 0.3) * Vector2(290, 145))
			m._die(p)
		await espera.call(1.4)
		p.hp = p.max_hp * 0.2
		for a in p.summons.values():
			a.hp = a.max_hp * 0.2
		confere.call(lanca.call(G.BANQUETE), "as bocas abrem")
		await tira.call("banquete", 0, [150, 320, 520, 800, 1100, 1700, 2600], tela)
		confere.call(p.hp > p.max_hp * 0.95 and p.summons.values().all(func(a): return a.hp > a.max_hp * 0.95), "todo o grupo com a vida cheia")
		confere.call(E.forca(p) >= 1.44, "cinco corpos: o grupo bate %.2fx" % E.forca(p))
		confere.call(G.corpos(p).is_empty(), "os corpos foram comidos")
		p.nbuf["banquete"] = 0.01
		p.get_meta("banquete").dur = p.get_meta("banquete").t + 0.8
		await espera.call(1.2)
		confere.call(is_equal_approx(E.forca(p), 1.0) and _cenas(p, Fx.Banquete).is_empty(), "acaba no tempo")
		limpa.call()
	if parte in ["", "ceifa"]:
		var l := []
		for i in 6:
			l.append(bicho.call(i, Vector2.from_angle(TAU * i / 6.0) * Vector2(180, 90), 4.0e6))
			l[i].set_physics_process(false)
		var fora: Monster = bicho.call(0, Vector2(560, 0), 4.0e6)
		fora.set_physics_process(false)
		l[1].hp = l[1].max_hp * 0.2
		p.foe = l[0]
		confere.call(lanca.call(G.CEIFA), "a foice nasce")
		await tira.call("ceifa", 0, [180, 380, 560, 760, 960, 1200, 1500, 1800, 2100], tela)
		confere.call(l[1].dead, "quem tinha um quinto da vida morre")
		confere.call(range(6).all(func(i): return i == 1 or absf((l[i].max_hp - l[i].hp) / forca.call(G.CEIFA) - 1.0) < 0.35) and fora.hp == fora.max_hp, "duas passadas nos outros (%.2f da força) e nada fora do alcance" % ((l[0].max_hp - l[0].hp) / forca.call(G.CEIFA)))
		await espera.call(1.0)
		confere.call(_cenas(p, Fx.Ceifa).is_empty(), "a foice some")
		limpa.call()
	if parte in ["", "procissao"]:
		for d in ([0, 1, 2, 3, 4, 5, 6, 7] if parte != "" else [1]):
			var v := Vector2.from_angle(d * PI / 4.0) * Vector2(1.0, 0.5)
			var l := []
			for i in 3:
				l.append(bicho.call(i, v * (190.0 + 110.0 * i), 4.0e6))
				l[i].set_physics_process(false)
			var fora: Monster = bicho.call(0, v.orthogonal() * Vector2(1.0, 0.5) * 420.0, 4.0e6)
			fora.set_physics_process(false)
			p.foe = l[1]
			var foi: bool = lanca.call(G.PROCISSAO)
			await tira.call("procissao_d%d" % d, 0, [420, 950, 1250, 1700, 2500] if d == 1 else [1150], Vector2(1500, 960))
			await espera.call(1.0)
			confere.call(foi and l.all(func(m): return m.hp < m.max_hp) and fora.hp == fora.max_hp, "direção %d: atropela os 3 da linha e só eles (%.2f da força)" % [d, (l[0].max_hp - l[0].hp) / forca.call(G.PROCISSAO)])
			limpa.call()
			await espera.call(1.2)
		await espera.call(2.0)
		confere.call(_cenas(p, Fx.Procissao).is_empty(), "o carro some")
	if parte in ["", "noite"]:
		await chama.call()
		var m: Monster = bicho.call(0, Vector2(230, 30), 4.0e7)
		m.set_physics_process(false)
		p.foe = m
		confere.call(lanca.call(G.NOITE), "a noite cai")
		await tira.call("noite", 0, [300, 700, 1200, 2500], Vector2(1900, 1000))
		confere.call(is_equal_approx(E.forca(p), 2.0), "o grupo bate %.2fx" % E.forca(p))
		var h0: float = m.hp
		lanca.call(N.OSSO)
		await espera.call(0.65)
		var um: float = h0 - m.hp
		await espera.call(1.4)
		var dois: float = h0 - m.hp - um
		confere.call(um > 0.0 and dois > 0.0, "a lança de osso sai de novo sozinha: %d e depois %d" % [int(um), int(dois)])
		p.nbuf = {}
		p.get_meta("noite").dura = p.get_meta("noite").t
		p.get_meta("noite").dur = p.get_meta("noite").t + 1.1
		await espera.call(1.4)
		confere.call(_cenas(p, Fx.Noite).is_empty() and is_equal_approx(E.forca(p), 1.0), "amanhece")
		DayNight.force = 0.9
		await espera.call(1.5)
		confere.call(DayNight.is_night_now() and is_equal_approx(E.forca(p), 2.0), "de noite o bônus chega sozinho")
		await espera.call(4.0)
		await tira.call("noite_n", 0, [100], Vector2(1900, 1000))
		confere.call(is_equal_approx(E.forca(p), 2.0) and _cenas(p, Fx.Noite).size() == 1, "e fica a noite toda, numa cena só")
		DayNight.force = 0.5
		await espera.call(4.5)
		confere.call(is_equal_approx(E.forca(p), 1.0) and _cenas(p, Fx.Noite).is_empty(), "de dia acaba")
		limpa.call()
	DayNight.force = -1.0
