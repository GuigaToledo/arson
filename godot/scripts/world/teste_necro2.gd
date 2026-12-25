extends RefCounted
## Teste das magias do Necromancer dos níveis 40 a 68 (--teste-necro --so-novas --parte=corvos, casulo, praga, correntes, cranios,
## pacto, cegueira, costelas ou estados). Quem chama é teste_necro.gd, que passa os ajudantes. Com --saida, fotografa.

const N := preload("res://scripts/game/necromante.gd")
const G := preload("res://scripts/game/necro_golpes.gd")
const G2 := preload("res://scripts/game/necro_golpes2.gd")
const Fx := preload("res://scripts/world/necro_magias2_fx.gd")


static func _cenas(p: Player, tipo) -> Array:
	return p.get_parent().get_children().filter(func(c): return is_instance_of(c, tipo) and not c.is_queued_for_deletion())


static func run(ilha, p: Player, parte: String, _saida: String, bicho: Callable, tira: Callable, confere: Callable, lanca: Callable, limpa: Callable) -> void:
	var tree: SceneTree = ilha.get_tree()
	p.level = 68
	p._recalc()
	p.hp = p.max_hp
	var espera := func(s: float) -> void: await tree.create_timer(s).timeout
	if parte in ["", "corvos"]:
		var casa: Vector2 = p.global_position
		var l := []
		for i in 3:
			l.append(bicho.call(i, Vector2(120 + 95 * i, 4 - 6 * i)))
			l[i].set_physics_process(false)
		var fora: Monster = bicho.call(1, Vector2(40, 200))
		fora.set_physics_process(false)
		p.foe = l[0]
		var h0: float = p.hp
		confere.call(lanca.call(G.CORVOS), "a revoada sai")
		p.take_damage(500, "Boneco")
		p.apply_debuff("preso", 3.0, 0.0, "Boneco")
		await tira.call("corvos", 0, [180, 450, 700, 950, 1200, 1500, 1900, 2600])
		confere.call(p.hp >= h0 and not p.debuffs.has("preso"), "voando nada fere nem prende")
		confere.call(absf(Rules.gdist(casa, p.global_position) - 5.0) < 0.3 and p.corvos.is_empty() and p.visual.visible, "andou %.1f quadrados e voltou a aparecer" % Rules.gdist(casa, p.global_position))
		confere.call(l.all(func(m): return m.hp < m.max_hp) and fora.hp == fora.max_hp, "feriu só quem estava no caminho; tirou %d de %d previstos" % [int(l[0].max_hp - l[0].hp), int(p.spell_power(Spells.get_spell(G.CORVOS, p.classe)))])
		p.global_position = casa
		limpa.call()
		await espera.call(2.2)
		confere.call(_cenas(p, Fx.Corvos).is_empty(), "a cena dos corvos some")
		# morrer no meio do voo não deixa o corpo escondido
		p.foe = null
		lanca.call(G.CORVOS)
		await espera.call(0.7)
		var escondeu: bool = not p.visual.visible
		p._esq_imune = 0.0
		p._die("Boneco")
		await espera.call(0.2)
		confere.call(escondeu and p.visual.visible and p.corvos.is_empty(), "morrer voando devolve o corpo (%s %s %s)" % [escondeu, p.visual.visible, p.corvos])
		p.dead = false
		p.caido_t = 0.0
		p.hp = p.max_hp
		p.global_position = casa
		await espera.call(3.0)
		p.level = 68               # a morte refaz o nível pela experiência guardada
		p._recalc()
		p.hp = p.max_hp
		p.visual.modulate = Color.WHITE
		p.global_position = casa
		await espera.call(0.3)
		lanca.call(G.CORVOS)
		await espera.call(0.8)
		var la: Vector2 = casa + Vector2(0, 900)
		p.global_position = la
		await espera.call(0.6)
		confere.call(p.global_position.distance_to(la) < 60.0 and p.visual.visible and p.corvos.is_empty(), "teleporte no meio do voo vale")
		p.global_position = casa
		await espera.call(0.5)
	if parte in ["", "casulo"]:
		print("CASULO em ", Iso.to_grid(p.global_position), " nivel ", p.level, " seguro ", Rules.is_safe(p.global_position))
		var l := []
		for i in 5:
			l.append(bicho.call(i, Vector2.from_angle(TAU * i / 5.0) * Vector2(130, 65)))
			l[i].set_physics_process(false)
		var fora: Monster = bicho.call(1, Vector2(420, 0))
		fora.set_physics_process(false)
		p.hp = p.max_hp * 0.4
		var h0: float = p.hp
		confere.call(G2.vale(p, G.CASULO) == false or p._alive_foe(), "sem alvo o automático não usa")
		p.foe = l[0]
		p._action_time = 0.0
		confere.call(G2.vale(p, G.CASULO), "com pouca vida e inimigo perto o automático usa")
		var casa: Vector2 = p.global_position
		confere.call(lanca.call(G.CASULO), "o casulo sobe")
		await tira.call("casulo", 0, [250, 520, 900])
		p.take_damage(5000, "Boneco")
		p.apply_debuff("atordoado", 3.0, 0.0, "Boneco")
		await tira.call("casulo_g", 0, [80, 1500])
		confere.call(p.hp >= h0 and p.debuffs.is_empty() and p.global_position == casa, "dentro nada fere, atordoa nem tira do lugar")
		await tira.call("casulo_q", 1500, [2750, 2900, 3150, 3600])
		confere.call(l.all(func(m): return m.hp < m.max_hp) and fora.hp == fora.max_hp, "estilhaça e fere os 5 de perto; tirou %d" % int(l[0].max_hp - l[0].hp))
		h0 = p.hp
		p.take_damage(10, "Boneco")
		confere.call(p.hp < h0, "depois volta a tomar dano")
		p.hp = p.max_hp
		limpa.call()
		await espera.call(2.4)
		confere.call(_cenas(p, Fx.Casulo).is_empty(), "a cena do casulo some")
	if parte in ["", "praga"]:
		var a: Monster = bicho.call(2, Vector2(260, -30))
		var b: Monster = bicho.call(0, Vector2(380, 40))
		var c: Monster = bicho.call(1, Vector2(330, -130))
		for m in [a, b, c]:
			m.set_physics_process(false)
		p.foe = a
		lanca.call(G.PRAGA)
		await tira.call("praga", 0, [300, 700, 1300, 2600])
		confere.call(a.hp < a.max_hp and b.hp == b.max_hp and c.hp == c.max_hp, "a praga devora só o alvo; tirou %d até agora" % int(a.max_hp - a.hp))
		a._die(p)
		await tira.call("praga_p", 0, [150, 400, 1200, 3000])
		confere.call(b.hp < b.max_hp and c.hp < c.max_hp, "com o alvo morto pula para os dois vizinhos")
		await espera.call(8.0)
		confere.call(_cenas(p, Fx.Praga).is_empty() or _cenas(p, Fx.Praga)[0]._acaba, "o enxame se desfaz")
		confere.call(absf((b.max_hp - b.hp) / p.spell_power(Spells.get_spell(G.PRAGA, p.classe)) - 1.0) < 0.6, "praga inteira tirou %d de %d previstos" % [int(b.max_hp - b.hp), int(p.spell_power(Spells.get_spell(G.PRAGA, p.classe)))])
		limpa.call()
	if parte in ["", "correntes"]:
		var l := []
		for i in 5:
			l.append(bicho.call(i, Vector2(240, -20) + Vector2.from_angle(TAU * i / 5.0 + 0.4) * Vector2(130, 65), 40000.0))
			l[i].set_physics_process(false)
		p.foe = l[0]
		confere.call(G2.vale_atacar(p, G.CORRENTES, Spells.get_spell(G.CORRENTES, p.classe)), "o automático usa com dois ou mais juntos")
		confere.call(lanca.call(G.CORRENTES), "as correntes saem")
		await tira.call("correntes", 0, [250, 500, 900, 1400, 1900])
		confere.call(l.all(func(m): return m.has_meta("elo") and m.hp < m.max_hp), "os cinco ficam presos")
		var antes := l.map(func(m): return m.hp)
		l[0].take_damage(1000, p)
		confere.call(is_equal_approx(antes[0] - l[0].hp, 1000.0) and range(1, 5).all(func(i): return antes[i] - l[i].hp >= 200.0 and antes[i] - l[i].hp <= 500.0), "1000 em um passa %s aos outros" % str(range(1, 5).map(func(i): return int(antes[i] - l[i].hp))))
		await tira.call("correntes_g", 0, [120, 260, 420, 900])
		l[1]._die(p)
		await tira.call("correntes_m", 0, [200, 700])
		confere.call(not l[1].has_meta("elo") and l[2].has_meta("elo"), "quem morre sai da corrente")
		await espera.call(6.5)
		confere.call(l.all(func(m): return not is_instance_valid(m) or not m.has_meta("elo")), "no fim todos se soltam")
		antes = [l[2].hp]
		l[0].take_damage(1000, p)
		confere.call(l[2].hp == antes[0], "e o dano não passa mais")
		limpa.call()
		await espera.call(1.8)
		confere.call(_cenas(p, Fx.Correntes).is_empty(), "a cena das correntes some")
	if parte in ["", "cranios"]:
		var l := []
		for i in 4:
			l.append(bicho.call(i, Vector2([260, 330, 180, -250][i], [-20, 90, -110, 60][i]), [60.0, 4000.0, 4000.0, 4000.0][i]))
			l[i].set_physics_process(false)
		p.foe = l[0]
		confere.call(lanca.call(G.CRANIOS), "os crânios saem")
		await tira.call("cranios", 0, [350, 650, 950, 1200, 1450, 1800, 2300, 3000])
		confere.call(l.all(func(m): return m.dead or m.hp < m.max_hp), "os crânios acham os quatro; tiraram %s" % str(l.map(func(m): return int(m.max_hp - m.hp))))
		limpa.call()
		await espera.call(0.5)
		p.foe = null
		confere.call(not lanca.call(G.CRANIOS), "sem inimigo por perto não gasta nada")
	if parte in ["", "pacto"]:
		var casa: Vector2 = p.global_position
		p.hp = p.max_hp
		p.level = 400
		p._recalc()
		p.hp = p.max_hp
		p.cast_spell(N.CHAMADO)
		await espera.call(2.5)
		var m: Monster = bicho.call(2, Vector2(260, -30), 1.0e6)
		m.set_physics_process(false)
		for a in G.exercito(p):
			a.set_physics_process(false)
		var h0: float = m.hp
		m.take_damage(1000, p)
		var seco: float = h0 - m.hp
		confere.call(lanca.call(G.PACTO), "o pacto custa %d%% da vida" % int(100 - 100 * p.hp / p.max_hp))
		await tira.call("pacto", 0, [280, 600, 850, 1200, 2000])
		h0 = m.hp
		m.take_damage(1000, p)
		var com: float = h0 - m.hp
		h0 = m.hp
		m.take_damage(1000, G.exercito(p)[0])
		confere.call(com > seco * 1.25 and h0 - m.hp > 1250.0, "golpe de 1000: antes %d, com o pacto %d, invocação %d" % [int(seco), int(com), int(h0 - m.hp)])
		confere.call(p.NecroEstados.ritmo(p) > 1.2 and p.NecroEstados.ritmo(G.exercito(p)[0]) > 1.2, "os dois ficam mais rápidos")
		var vidas: Array = G.exercito(p).map(func(a): return a.hp)
		var ex: Array = G.exercito(p)
		h0 = p.hp
		p.shield_hp = 0.0
		p.take_damage(1000, "Boneco")
		var levou: float = h0 - p.hp
		var rep := 0.0
		for i in ex.size():
			rep += vidas[i] - ex[i].hp
		confere.call(rep > 0.0 and absf(rep - levou) <= levou * 0.35 + 2.0, "golpe de 1000: você levou %d e o grupo %d" % [int(levou), int(rep)])
		await tira.call("pacto_g", 0, [120, 300, 520])
		await espera.call(1.0)
		p.pacto_t = 0.05
		await espera.call(0.3)
		h0 = m.hp
		m.take_damage(1000, p)
		confere.call(is_equal_approx(h0 - m.hp, seco), "acabou o pacto, o dano volta ao normal")
		p._die("Boneco")
		await espera.call(0.3)
		confere.call(_cenas(p, Fx.Pacto).is_empty(), "o pacto acaba com a morte")
		await espera.call(3.0)     # renasce na cidade, onde nada fere: volta para o campo
		p.global_position = casa
		p.visual.modulate = Color.WHITE
		p.dead = false
		p.caido_t = 0.0
		p.hp = p.max_hp
		p.level = 68
		p._recalc()
		limpa.call()
	if parte in ["", "cegueira"]:
		p.hp = p.max_hp
		var l := []
		for i in 5:
			l.append(bicho.call(i, Vector2(260, -10) + Vector2.from_angle(TAU * i / 5.0) * Vector2(80, 40), 40000.0))
			l[i].foe = p
		p.foe = l[0]
		confere.call(lanca.call(G.CEGUEIRA), "a cúpula fecha")
		await tira.call("cegueira", 0, [300, 600, 1000])
		confere.call(l.filter(func(m): return m.cego_t > 0.0).size() >= 4, "%d dos cinco ficam cegos" % l.filter(func(m): return m.cego_t > 0.0).size())
		await espera.call(0.4)
		var cegos: Array = l.filter(func(m): return m.cego_t > 0.0)
		confere.call(cegos.all(func(m): return m.foe == null), "e perdem você de vista")
		var m: Monster = cegos[0]
		var h0: float = m.hp
		m.take_damage(1000, p)
		var um: float = h0 - m.hp
		h0 = m.hp
		m.take_damage(1000, p)
		confere.call(is_equal_approx(um, 2.0 * (h0 - m.hp)), "primeiro golpe %d, segundo %d" % [int(um), int(h0 - m.hp)])
		await tira.call("cegueira_g", 0, [90, 220, 420, 2200, 3600, 4400])
		await espera.call(1.5)
		confere.call(l.all(func(x): return x.cego_t <= 0.0), "a cegueira passa")
		limpa.call()
	if parte in ["", "costelas"]:
		var m: Monster = bicho.call(2, Vector2(250, -30), 40000.0)
		m.foe = p
		p.foe = m
		confere.call(lanca.call(G.COSTELAS), "as costelas saem")
		await tira.call("costelas", 0, [350, 620, 800, 1100, 1600])
		var onde: Vector2 = m.global_position
		await espera.call(1.5)
		confere.call(m._root_t > 0.0 and m.global_position.distance_to(onde) < 2.0, "o alvo fica preso no lugar")
		await espera.call(2.5)
		confere.call(m._root_t <= 0.0 and not m.preso_por_maos, "e se solta no fim; tirou %d de %d previstos" % [int(m.max_hp - m.hp), int(p.spell_power(Spells.get_spell(G.COSTELAS, p.classe)))])
		limpa.call()
		await espera.call(0.3)
		p.sombras = p.sombras.filter(func(a): return is_instance_valid(a))
		var antes: int = p.sombras.size()
		var v: Monster = bicho.call(0, Vector2(230, 20), 4000.0)
		p.foe = v
		p.cds.clear()
		lanca.call(G.COSTELAS)
		await espera.call(1.2)
		v._die(p)
		await tira.call("costelas_m", 0, [400, 900, 1300, 1700, 2400])
		confere.call(p.sombras.size() == antes + 1 and is_instance_valid(p.sombras[-1]) and p.sombras[-1].visual.modulate.a > 0.9, "morreu preso: levanta como servo (%d -> %d)" % [antes, p.sombras.size()])
		for a in p.sombras:
			if is_instance_valid(a):
				a.queue_free()
		p.sombras.clear()
		limpa.call()
		await espera.call(2.6)
		confere.call(_cenas(p, Fx.Costelas).is_empty(), "a cena das costelas some")
	if parte in ["", "estados"]:
		# chefe: não vaga nem vira servo de quem não pode; renascer limpa tudo
		var m: Monster = bicho.call(1, Vector2(200, 0))
		m.set_physics_process(false)
		m.efeito_necro("cego", 3.0, p, true)
		m.efeito_necro("costelas", 3.0, p, true)
		confere.call(m.cego_t > 0.0 and m._root_t > 0.0 and m.preso_por_maos, "cegueira e prisão vindas da rede valem no anfitrião")
		m._clear_status()
		confere.call(m.cego_t == 0.0 and not m.preso_por_maos, "monstro não renasce cego nem preso")
		m.queue_free()
		# barra cheia ou vazia: cada magia nova entra na primeira casa livre
		p.level = 39
		p._recalc()
		confere.call(not p.spell_unlocked(G.CORVOS), "nível 39 ainda não tem a revoada")
		p.level = 68
		p._recalc()
		confere.call([G.CORVOS, G.CASULO, G.PRAGA, G.CORRENTES, G.CRANIOS, G.PACTO, G.CEGUEIRA, G.COSTELAS].all(func(id): return p.spell_unlocked(id) and str(Spells.get_spell(id, p.classe).name if Spells.get_spell(id, p.classe).has("name") else Spells.get_spell(id, p.classe).nome) != ""), "no 68 as oito estão abertas")
		# encosta na borda do mapa: a revoada para antes
		var fim: Vector2 = G2.pouso(p, Vector2.RIGHT, 400.0)
		confere.call(Actor.dentro_do_mapa(fim) == fim and (not Actor.walkable.is_valid() or Actor.walkable.call(fim)), "a revoada para onde dá para pisar")
