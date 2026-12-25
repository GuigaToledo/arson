extends RefCounted
## Teste (--teste-conversas): os moradores conversam na fogueira, no portão e quando se cruzam; as duplas do arquivo existem.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	DayNight.force = 0.3
	await tree.create_timer(3.0).timeout
	var p = ilha.player
	p.immortal_t = 9999.0
	var f := []
	var ve := func(ok: bool, o_que: String) -> void:
		print("CONVERSAS %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	var C = ilha.rotina.conversas
	var nomes: Array = tree.get_nodes_in_group("npcs").map(func(n): return C.nome_curto(n))
	for e: Dictionary in C.dados().pares:
		for q: String in e.q:
			if not nomes.any(func(n): return n.ends_with(q)):
				ve.call(false, "%s existe" % q)
	var compridas := []
	for g in [C.dados().pares.map(func(e): return e.f), C.dados().guarda, C.dados().praca, C.dados().rua]:
		for c: Array in g:
			for l: String in c:
				if l.length() > 95:
					compridas.append(l)
	ve.call(compridas.is_empty(), "falas curtas %s" % str(compridas))
	ve.call(not C.texto("{jogador} {nivel}").contains("{"), "nome e nível do jogador: %s" % C.texto("{jogador} no nível {nivel}"))
	var lugares := {"portão sul": [Vector2(264, 372), 0.3], "fogueira": [CityData.praca() + Vector2(1.5, 1.5), 0.7]}
	Engine.time_scale = 3.0
	for l: String in lugares:
		DayNight.force = lugares[l][1]
		if l == "fogueira":
			ilha.rotina.aplicar("praca", true)
		p.global_position = Iso.to_screen(lugares[l][0])
		var antes: int = C.feitas
		var ditas := []
		var viradas := true
		for i in 700:
			await tree.create_timer(0.1).timeout
			if not C.agora.is_empty() and C.agora.i > 0:
				var q = C.agora.a if (int(C.agora.i) - 1) % 2 == 0 else C.agora.b
				if ditas.is_empty() or ditas[-1] != "%s: %s" % [C.nome_curto(q), q.fala]:
					ditas.append("%s: %s" % [C.nome_curto(q), q.fala])
					viradas = viradas and q.velocity.length() < 5.0
			if C.feitas >= antes + 2:
				break
		for d in ditas:
			print("CONVERSAS   ", l, " | ", d)
		ve.call(C.feitas >= antes + (1 if l == "portão sul" else 2) and viradas, "%s: %d conversas" % [l, C.feitas - antes])
	Engine.time_scale = 1.0
	print("CONVERSAS total falhas=%d %s" % [f.size(), "OK" if f.is_empty() else str(f)])
	tree.quit()
