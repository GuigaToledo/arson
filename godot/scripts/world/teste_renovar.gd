extends RefCounted
## Teste (--teste-renovar): as peças antigas viram as dos conjuntos por classe, a bolsa só vem de missão de chefe, as oficinas
## fazem as peças da classe e nenhuma fonte entrega item antigo. Imprime "RENOVAR OK" ou o que falhou.

const Aranhas := preload("res://scripts/game/aranhas.gd")
const Ferraria := preload("res://scripts/game/ferraria.gd")
const Livros := preload("res://scripts/game/livros.gd")
const Marcenaria := preload("res://scripts/game/marcenaria.gd")
const Runas := preload("res://scripts/game/runas.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const S := EquipSlot.Slot


static func run(ilha) -> void:
	await ilha.get_tree().create_timer(2.0).timeout
	var p: Player = ilha.player
	var C := ItemDB.Classe
	var f := []
	p.immortal_t = 1.0e9
	var antes := [p.bag, p.vocacao, p.level, p.mochila, p.espaco_bolsa]
	p.segura_save = 1
	for voc: String in ["necromancer", "arcanista", "druida"]:
		p.vocacao = voc
		p.level = 100
		p.mochila = 5
		p.espaco_bolsa = 0
		p.equipment.load_ids({})
		var cl: String = p.classe
		var com_runa := "serie.9.%s.cajado~fogo-2-1||77" % cl
		p.bag = ["serie.9.%s.peito" % cl, "serie.8.%s.manto" % cl, "serie.2.%s.capuz" % cl, com_runa, "chapeu_aprendiz", "chefe_manto_matriarca", "anel.9", "classe.75.%s.mochila" % voc]
		p.equipment.equip(ItemDB.get_item("serie.9.%s.peito" % cl))
		p.equipment.equip(ItemDB.get_item(com_runa))
		p.equipment.equip(ItemDB.get_item("classe.75.%s.mochila" % voc))
		var ouro: int = p.gold
		p.renovar_itens()
		if p.bag.any(func(i): return C.antigo(str(i))) or p.equipment.to_ids().values().any(func(i): return C.antigo(str(i))):
			f.append("%s: sobrou antigo %s" % [voc, p.bag])
		if not p.bag.has("classe.1.%s.peito" % voc) or p.equipment.get_item(S.CHEST) == null:
			f.append("%s: peito %s" % [voc, p.bag])
		var arma: EquipmentItem = p.equipment.get_item(S.MAIN_HAND)
		if arma == null or Runas.runas_de(String(arma.id)).size() != 1:
			f.append("%s: perdeu a runa" % voc)
		if p.gold <= ouro:
			f.append("%s: repetida sem ouro" % voc)
		if p.espaco_bolsa != 25 or p.espacos() != 25 * 6 + 25 or str(p.equipment.get_item(S.BACKPACK).id) != "classe.50.%s.mochila" % voc:
			f.append("%s: bolsa %d %d %s" % [voc, p.espaco_bolsa, p.espacos(), p.equipment.get_item(S.BACKPACK).id])
		var n: int = p.bag.size()
		p.renovar_itens()
		if p.bag.size() != n:
			f.append("%s: a segunda vez mexeu" % voc)
		# ganhar item antigo, bolsa, sorteios
		p.bag = []
		p.give_item("serie.5.%s.cajado" % cl, true)
		if p.give_item("classe.25.%s.mochila" % voc, true) or p.bag != ["classe.50.%s.arma" % voc]:
			f.append("%s: give_item %s" % [voc, p.bag])
		for i in 60:
			p._cair_serie(9, 1.0, true)
			p._cair_conjunto(1.0, true)
		if p.bag.size() < 11 or p.bag.any(func(i): return C.antigo(str(i)) or str(i).ends_with("mochila")):
			f.append("%s: sorteio %s" % [voc, p.bag])
		for id in ItemRewards.ofertas(p):
			if ItemDB.get_item(id) == null or C.partes(id).is_empty() or ItemRewards.raridade(id) == 0:
				f.append("%s: prêmio %s" % [voc, id])
		# oficinas: todas as faixas, todas as peças
		var ordens: Array = C.ordens(voc)
		if ordens.size() != C.niveis(voc).size():
			f.append("%s: faixas %s" % [voc, ordens])
		for o: int in ordens:
			var nv: int = C.nivel_da_ordem(o, voc)
			for peca: Array in Ferraria.pecas(p) + Aranhas.pecas(p) + [["cajado"], ["livro"]]:
				var id: String = p.peca_da_oficina(o, str(peca[0]))
				var it := ItemDB.get_item(id)
				if it == null or it.level_req != nv or Runas.ordem_do_item(id) != o or Runas.profissao_de(id) == "":
					f.append("%s: oficina %d %s -> %s (%d)" % [voc, o, peca[0], id, Runas.ordem_do_item(id)])
		var feitas := (Ferraria.pecas(p) + Aranhas.pecas(p)).size()
		if feitas != 7:
			f.append("%s: %d peças de armadura" % [voc, feitas])
		if not Livros.eh_livro(p.peca_da_oficina(5, "livro")):
			f.append("%s: livro" % voc)
		# baú: vira nível 1, repetida vira ouro
		var casa := [HouseStore.itens.duplicate(), HouseStore.arquivo]
		HouseStore.itens = ["chapeu_feiticeiro#set.arcanista", "elmo_ferro", "manto_mare", "serie.20.%s.cajado~fogo-2-1||78" % cl, "anel.4", "classe.75.%s.capa" % voc]
		p.segura_save = 0
		var g0: int = p.gold
		HouseStore.aposentar_itens(p)
		p.segura_save = 1
		var b2: Array = HouseStore.itens
		if b2.size() != 5 or b2.any(func(i): return C.antigo(str(i))) or not b2.has("classe.1.%s.cabeca" % voc) or not b2.has("classe.1.%s.peito" % voc) or p.gold <= g0:
			f.append("%s: baú %s" % [voc, b2])
		HouseStore.itens = casa[0]
	for id: String in JSON.parse_string(FileAccess.get_file_as_string("res://data/itens_antigos.json")):
		if ItemDB.get_item(id) == null or C.partes(C.aposentar(id, "druida")).is_empty():
			f.append("antigo sem troca: " + id)
	for g: String in Joalheria.GEMAS:
		var liso := ItemDB.get_item("anel.10")
		var com := ItemDB.get_item("anel.10#j.%s.1" % g)
		var b := Joalheria.bonus(g, 100)
		for a: String in b:
			if int(com.stats.get(a, 0)) - int(liso.stats.get(a, 0)) != int(b[a]):
				f.append("gema %s" % g)
		print("gema ", g, ": ", Joalheria.bonus_texto([g], 100))
	p.bag = antes[0]
	p.vocacao = antes[1]
	p.level = antes[2]
	p.mochila = antes[3]
	p.espaco_bolsa = antes[4]
	print("RENOVAR OK" if f.is_empty() else "RENOVAR FALHOU:\n" + "\n".join(PackedStringArray(f.map(func(x): return str(x)))))
	ilha.get_tree().quit()
