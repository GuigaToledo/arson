extends RefCounted
## Teste (--teste-chefes): lista os chefes do mapa com o nível de verdade e confere as missões de mochila (data/mochilas.json):
## o chefe tem que existir no mapa, no nível da mochila ou pouco acima.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(4.0).timeout
	var tem := {}
	for m in tree.get_nodes_in_group("monsters"):
		if bool(Monster.TYPES.get(m.mtype, {}).get("chefe", false)) and not m.has_meta("evento"):
			tem.get_or_add(m.mtype, []).append([m.level, Iso.to_grid(m.home).floor(), ilha.nome_regiao(m.home)])
	var l := tem.keys()
	l.sort_custom(func(a, b): return int(tem[a][0][0]) < int(tem[b][0][0]))
	for t in l:
		print("CHEFES %s | %s | %s" % [t, Monster.TYPES[t].name, tem[t]])
	var f := []
	var antes := ""
	for q in load("res://scripts/game/mochilas.gd").tabela():
		var ls: Array = tem.get(q.chefe, []).map(func(x): return int(x[0]))
		var perto: int = 99999
		for n in ls:
			if n >= int(q.nivel) - 3 and absi(n - int(q.nivel)) < absi(perto - int(q.nivel)):
				perto = n
		var ok: bool = not ls.is_empty() and perto >= int(q.nivel) - 2 and perto <= int(q.nivel) + 6 and str(q.chefe) != antes
		antes = str(q.chefe)
		print("CHEFES %s: mochila do %d pede %s, que está no nível %s" % ["ok" if ok else "ERRO", int(q.nivel), q.chefe, ls])
		if not ok:
			f.append(int(q.nivel))
	print("CHEFES total falhas=%d %s" % [f.size(), "OK" if f.is_empty() else str(f)])
	tree.quit()
