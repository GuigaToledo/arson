extends RefCounted
## Teste (--teste-necrorunas): o farm do Necromancer (game/almas.gd): almas, ossos de chefe, covas, altares, runas e joias sombrias.

const Almas := preload("res://scripts/game/almas.gd")
const Runas := preload("res://scripts/game/runas.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const Posses := preload("res://scripts/game/posses.gd")
const Receitas := preload("res://scripts/world/oficina_receitas.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var gm = await load("res://scripts/world/teste_ceifador.gd").preparar(ilha)
	if gm == null:
		return
	var p: Player = ilha.player
	var f := []
	var ve := func(ok: bool, o_que: String):
		print("NR %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	p.vocacao = "necromancer"
	p.level = 60
	p.loot = {}
	p.bag = []
	p.colheita = {}
	# ---- almas
	Almas.matou(p, "orc", 60, false)
	ve.call(absf(float(p.colheita.n) - 0.5) < 0.01, "sem invocação vale meia alma (%s)" % p.colheita.n)
	gm.invocar_ceifador(1)
	await tree.create_timer(0.5).timeout
	Almas.matou(p, "orc", 60, false)
	Almas.matou(p, "orc", 60, true)
	ve.call(absf(float(p.colheita.n) - 5.5) < 0.01, "com invocação vale inteira, elite 4 (%s)" % p.colheita.n)
	Almas.matou(p, "dragao_rubro" if Monster.TYPES.has("dragao_rubro") else "chefe_orc", 60, false)
	var ossos: Array = p.loot.keys().filter(func(k): return str(k).begins_with("ossochefe_"))
	ve.call(ossos.size() == 1, "chefe deixa o osso dele: %s" % [ossos])
	var antes := float(p.colheita.n)
	for i in 40:
		Almas.matou(p, "orc", 60, false)
	var gr: int = Runas.grau_do_nivel(60)
	ve.call(int(p.loot.get("almas_%d" % gr, 0)) == 1 and float(p.colheita.n) < 60.0, "frasco enche com 60 (tinha %.1f, sobrou %.1f)" % [antes, p.colheita.n])
	# ---- morte de verdade enche o frasco
	antes = float(p.colheita.n)
	var m := Monster.new().configure("esqueleto", p.global_position + Vector2(40, 0), false, 999, 5)
	ilha.entities.add_child(m)
	await tree.process_frame
	m.take_damage(999999999, p)
	await tree.create_timer(0.3).timeout
	ve.call(float(p.colheita.n) > antes, "matar no mapa junta alma (%.1f -> %.1f)" % [antes, p.colheita.n])
	# ---- altares do cemitério
	var altares := {}
	for o in tree.get_nodes_in_group("oficinas"):
		if Runas.SOMBRIOS.has(str(o.get("elemento"))):
			altares[str(o.elemento)] = o
	ve.call(altares.size() == 3, "3 altares no mapa: %s" % [altares.keys()])
	for el: String in altares:
		var o = altares[el]
		o._pl = p
		p.loot = {"almas_%d" % gr: 2, "frag_%s_%d" % [el, gr]: 4, "runa_%s_%d_2" % [el, gr]: 4}
		var ent: Array = Receitas.entradas(o)
		var grupos := ent.map(func(e): return str(e.get("grupo")))
		ve.call("Derramar almas" in grupos and "Fundir" in grupos, "altar de %s mostra derramar e fundir (%d linhas)" % [el, ent.size()])
		print("NR derramar: ", Almas.derramar(p, el, gr))
		ve.call(int(p.loot.get("frag_%s_%d" % [el, gr], 0)) == 8, "frasco vira 4 fragmentos de %s" % el)
		print("NR fundir: ", Runas.fundir(p, el, gr, -1))
		ve.call(int(p.loot.get("runa_%s_%d_0" % [el, gr], 0)) == 1, "runa pequena de %s" % el)
		var sem: String = Runas.fundir(p, el, gr, 2)
		ve.call(sem.contains("osso de chefe"), "gigante pede osso: %s" % sem)
		p.loot["ossochefe_omega" if Loot.DATA.has("ossochefe_omega") else Loot.DATA.keys().filter(func(k): return str(k).begins_with("ossochefe_") and Almas.serve(k, 10))[0]] = 1
		print("NR gigante: ", Runas.fundir(p, el, gr, 2))
		ve.call(int(p.loot.get("runa_%s_%d_3" % [el, gr], 0)) == 1, "runa gigante de %s" % el)
	p.vocacao = "arcanista"
	ve.call(Receitas.entradas(altares.sangue).is_empty() and not Runas.elementos_para(p).has("sangue"), "altar fechado para outra classe")
	p.vocacao = "necromancer"
	# ---- gravar no cajado, na armadura e na joia do Necromancer
	p.level = 100
	var ids := {}
	for peca in ["cajado", "peito", "anel", "amuleto"]:
		var id := _peca(peca)
		if id != "":
			ids[peca] = id
	ve.call(ids.has("cajado") and ids.size() >= 2, "peças do Necromancer que aceitam runa: %s" % ids)
	for peca: String in ids:
		p.bag = [ids[peca]]
		p.loot = {"runa_sangue_1_3": 1}
		var de = ItemDB.get_item(ids[peca]).stats.duplicate()
		print("NR gravar %s: %s" % [peca, Runas.gravar(p, ids[peca], "sangue", 1, 3)])
		var novo: Dictionary = ItemDB.get_item(str(p.bag[0])).stats
		ve.call(int(novo.get("sangue", 0)) > int(de.get("sangue", 0)), "%s ganha sangue: %s -> %s" % [peca, de.get("sangue", 0), novo.get("sangue", 0)])
	# ---- efeito: roubo de vida, invocação mais forte e mais resistente
	var c = gm.ceifador
	p.sombrio = {"sangue": 0, "osso": 0, "sombra": 0}
	c._recalc()
	var v0: float = c.max_hp
	var d0: float = c.power()
	p.sombrio = {"sangue": 100, "osso": 50, "sombra": 50}
	c._recalc()
	ve.call(absf(c.max_hp / v0 - 1.5) < 0.02, "osso 50%% dá vida à invocação: x%.2f" % (c.max_hp / v0))
	ve.call(absf(c.power() / d0 - 1.5) < 0.02, "sombra 50%% dá dano à invocação: x%.2f" % (c.power() / d0))
	p.hp = p.max_hp * 0.5
	var h0: float = p.hp
	p._roubo = 0.0
	p.roubar_vida(int(p.max_hp * 100.0))
	var ganho: float = (p.hp - h0) / p.max_hp
	p.roubar_vida(int(p.max_hp * 100.0))
	ve.call(ganho > 0.045 and ganho < 0.055 and (p.hp - h0) / p.max_hp < 0.06, "roubo de vida limitado a 5%%/s: %.3f" % ganho)
	# ---- joias
	p.ferramentas.append("kit_joalheiro")
	p.loot = {"almas_1": 1, "almas_3": 1, "gema_quartzo": 1}
	print("NR lapidar: ", Almas.lapidar(p, "rubi_sangue"))
	ve.call(int(p.loot.get("gema_rubi_sangue", 0)) == 1 and Almas.frascos(p) == 0 and int(p.loot.get("gema_quartzo", 0)) == 0, "2 frascos + 1 pedra viram 1 rubi-sangue")
	for g: String in Almas.JOIAS:
		print("NR joia %s nível 100: %s" % [g, Joalheria.bonus_texto([g], 100)])
	# ---- covas
	var covas := tree.get_nodes_in_group("rochas").filter(func(r): return r.has_method("recusa"))
	ve.call(covas.size() == 18, "covas no cemitério: %d" % covas.size())
	WorldTime.force = 0.2
	ve.call(not covas[0].cheia() and covas[0].recusa(p) != "", "de dia não cava: %s" % covas[0].recusa(p))
	WorldTime.force = 0.9
	ve.call(covas[0].cheia() and covas[0].recusa(p) == "", "de noite cava")
	p.global_position = covas[0].global_position + Vector2(0, 40)
	await tree.create_timer(0.5).timeout
	var livre := 0
	for k in covas:
		if not Actor.walkable.is_valid() or Actor.walkable.call(k.global_position + Vector2(0, 34)):
			livre += 1
	ve.call(livre == covas.size(), "dá para chegar em todas as covas: %d" % livre)
	# a batida sacode o desenho da cova (na v0.26.86 ela não tinha a peça, e o jogo instalado fechava)
	var mina = p._minerador()
	mina.rocha = covas[1]
	mina._prof = "cova"
	mina._acertou()
	await tree.create_timer(0.05).timeout
	var mexe: float = covas[1]._pivo.rotation
	ve.call(mexe != 0.0, "a cova treme com a batida: %.3f" % mexe)
	mina.rocha = null
	# arquivo cortado no meio (o jogo fechou enquanto gravava): a cópia vale; e a automação é de cada personagem
	var tinha: Dictionary = Settings.auto.duplicate()
	var quem := Settings.dono
	Settings.dono = "a"
	Settings.auto["cura_pct"] = 90
	Settings.save()
	Settings.dono = "b"
	Settings.auto["cura_pct"] = 40
	Settings.save()
	Settings.do_personagem("a")
	ve.call(int(Settings.auto.cura_pct) == 90, "automação de cada personagem")
	Settings.save()
	Settings.save()
	var corta := FileAccess.open(Settings.PATH, FileAccess.WRITE)
	corta.store_string("[conf")
	corta.close()
	Settings._loaded = false
	Settings.auto["cura_pct"] = 60
	Settings.dono = ""
	Settings.do_personagem("a")
	ve.call(int(Settings.auto.cura_pct) == 90, "configuração volta da cópia: %s" % Settings.auto.cura_pct)
	Settings.auto = tinha
	Settings.dono = quem
	Settings.save()
	p.save()
	p.save()
	var ouro: int = p.gold
	corta = FileAccess.open(Chars.path(), FileAccess.WRITE)
	corta.store_string("[joga")
	corta.close()
	p.gold = -5
	var nv: int = p.level
	p._load()
	p.level = nv
	p._recalc()
	ve.call(p.gold == ouro, "personagem volta da cópia: %d de %d" % [p.gold, ouro])
	p.loot = {}
	var frags := 0
	var mortos := 0
	for k in covas:
		k.esgotar()
	await tree.create_timer(0.3).timeout
	for k: String in p.loot:
		if k.begins_with("frag_"):
			frags += int(p.loot[k])
	for x in tree.get_nodes_in_group("monsters"):
		if x.idx > 300000 and x.idx < 400000:
			mortos += 1
			if Monster.level_of(x) < 100 or Monster.level_of(x) > 103:      # elite vem um pouco acima
				f.append("morto da cova nível %d" % Monster.level_of(x))
	ve.call(frags >= 36 and not covas[0].cheia(), "18 covas: %d fragmentos, %d mortos-vivos, saque %s" % [frags, mortos, p.loot])
	WorldTime.force = -1.0
	print("NECRORUNAS OK" if f.is_empty() else "NECRORUNAS FALHOU: " + "; ".join(f))
	tree.quit()


## Uma peça do Necromancer de nível até 100, deste tipo.
static func _peca(peca: String) -> String:
	for n in range(10, 0, -1):
		var id: String = ItemDB.Classe.da_oficina(n, "necromancer", peca)
		if id == "" and peca in ["anel", "amuleto"]:
			id = "%s.%d" % ["anel" if peca == "anel" else "amu", n]
		if id != "" and ItemDB.get_item(id) != null and Runas.profissao_de(id) != "":
			return id
	return ""
