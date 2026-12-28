extends RefCounted
## Fotos do menu do jogo (--teste-fotomenu, e --so=aba para uma só): grava user://menu/<aba>.jpg. Sem class_name.

const Classe := preload("res://scripts/equipment/item_classe.gd")
const NOMES := ["Korvath", "Lysandra", "Mordrek", "Aurel", "Nyx", "Thalor", "Vespera", "Drakan", "Ilmare", "Sombra", "Eldrin", "Kaelis", "Orwen", "Zephira", "Balthus", "Morgana", "Ravenor", "Selune", "Torvald", "Ysolde"]


## Lista de mentira do Top Rank, só para as fotos e os testes.
static func lista(categoria: String) -> Dictionary:
	var l := []
	var topo: float = {"nivel": 612.0, "magia": 388.0, "dano": 81400000.0, "cura": 9120000.0}.get(categoria, 240.0)
	for i in 100:
		var voc: String = ["arcanista", "necromancer", "druida"][(i * 7 + i / 3) % 3]
		var n: String = NOMES[i % NOMES.size()] + ("" if i < NOMES.size() else ["", " II", " III", " IV", " V"][i / NOMES.size()])
		l.append({"pos": i + 1, "nome": n, "classe": "fogo", "vocacao": voc, "valor": floorf(topo * pow(0.965, i)), "nivel": 600 - i * 4})
	return {"ok": true, "erro": "", "lista": l, "eu": {"pos": 137, "valor": floorf(topo * 0.006) + 12.0}, "quando": 0}


static func rodar(ilha: Node, hud: Hud, args: Array) -> void:
	var tree := ilha.get_tree()
	var pl: Player = hud.player
	await tree.create_timer(1.0).timeout
	pl.immortal_t = 99999.0
	pl.level = 60
	pl.skills.magia = [48, 0.0]
	pl.gold = 1254300
	pl._recalc()
	var so := ""
	for a in args:
		if str(a).begins_with("--so="):
			so = str(a).substr(5)
	preload("res://scripts/ui/menu_rank.gd").de_mentira = lista
	DirAccess.make_dir_recursive_absolute("user://menu")
	var gm: GameMenu = hud.game_menu
	Foco.modo = "teclado"
	var passos := []
	for a in GameMenu.ABAS:
		passos.append([a[0], gm.abrir.bind(a[0])])
	passos.append(["rank_producao", func(): gm.abrir("rank"); gm._rank_onde.get_child(0).trocar("producao:ferraria")])
	passos.append(["ajustes_graficos", func(): gm.abrir("ajustes"); gm._secao(gm._ajustes, "graficos")])
	passos.append(["ajustes_teclas", func(): gm.abrir("ajustes"); gm._secao(gm._ajustes, "teclas")])
	passos.append(["ajustes_conta", func(): gm.abrir("ajustes"); gm._secao(gm._ajustes, "conta")])
	passos.append(["sistema_sair", func(): gm.abrir("sistema"); gm._secao(gm._sistema, "sair")])
	passos.append(["sistema_diag", func(): gm.abrir("sistema"); gm._secao(gm._sistema, "diag")])
	passos.append(["bolsa_rapida", func(): gm.toggle(); hud.panel.toggle()])
	passos.append(["mapa_rapido", func(): hud.panel.toggle(); hud.mapa_grande()])
	passos.append(["jogo", func(): hud.mapa_grande()])
	for p in passos:
		if so != "" and not so.split(",").has(str(p[0])):
			continue
		p[1].call()
		await tree.create_timer(1.2, true, false, true).timeout
		if p[0] == "ajustes_graficos":      # espera o teste dos modos de vídeo e abre a lista
			for i in 200:
				var e := ModoVideo.ler()
				if ModoVideo.ORDEM.all(func(m): return m in ["opengl3", ModoVideo.atual()] or e.bons.has(m) or e.falhas.has(m)):
					break
				await tree.create_timer(0.2, true, false, true).timeout
			await tree.create_timer(0.5, true, false, true).timeout
			for o in gm.find_children("*", "OptionButton", true, false):
				if o.is_visible_in_tree() and o.has_meta("testou"):
					o.show_popup()
					await tree.create_timer(0.4, true, false, true).timeout
		for i in 3:
			await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg("user://menu/%s.jpg" % p[0], 0.88)
		print("FOTOMENU ", p[0])
	print("FOTOSMENU ok")
	tree.quit()


## Fotos das telas de entrada (--teste-fototitulo): grava user://titulo/<tela>.jpg. Usa só vagas livres do perfil de teste.
static func titulo(ts: TitleScreen, args: Array) -> void:
	var tree := ts.get_tree()
	var i := 0
	for p in [["Korvath", "arcanista", 412000], ["Lysandra", "necromancer", 9100], ["Thalor", "druida", 260]]:
		i += 1
		if not Chars.info(i).existe:
			Chars.create(i, str(Pilares.VOCACOES[p[1]].kit), p[0], p[1], {"raca": ["humano", "elfo", "orc"][i - 1]})
			var c := ConfigFile.new()
			c.load(Chars.path(i))
			c.set_value("jogador", "xp", int(p[2]))
			c.save(Chars.path(i))
		for a in args:      # --veste=N: os três com o conjunto do nível N (--sem=peça tira uma)
			if str(a).begins_with("--veste="):
				var c := ConfigFile.new()
				c.load(Chars.path(i))
				var eq := {}
				for pc: String in Classe.SLOTS:
					if not ("--sem=" + pc) in args:
						eq[int(Classe.SLOTS[pc])] = Classe.id_de(int(str(a).substr(8)), p[1], pc)
				c.set_value("jogador", "equip", eq)
				c.save(Chars.path(i))
	preload("res://scripts/ui/menu_rank.gd").de_mentira = lista
	DirAccess.make_dir_recursive_absolute("user://titulo")
	var so := ""
	for a in args:
		if str(a).begins_with("--so="):
			so = str(a).substr(5)
	Foco.modo = "teclado"
	await tree.create_timer(2.0, true, false, true).timeout
	var passos := [["inicial", ts._show_menu], ["entrar", ts._show_conta_fora], ["criar_conta", ts._show_conta_fora.bind("criar")], ["codigo", ts._show_codigo.bind("ABCD-EFGH-JKLM-NPQR")],
		["vaga1", func(): ts._vaga = 1; ts._show_slots(); ts._escolher_vaga(1); (func(): Foco.focar(ts._vagas[1])).call_deferred()], ["vaga2", func(): ts._vaga = 2; ts._show_slots(); ts._escolher_vaga(2); (func(): Foco.focar(ts._vagas[2])).call_deferred()], ["vaga3", func(): ts._vaga = 3; ts._show_slots(); ts._escolher_vaga(3); (func(): Foco.focar(ts._vagas[3])).call_deferred()], ["levar", ts._show_importar], ["esqueci", ts._show_recuperar], ["personagens", ts._show_slots], ["vaga_livre", func(): ts._vaga = 4; ts._show_slots(); ts._escolher_vaga(4); (func(): Foco.focar(ts._vagas[4])).call_deferred()], ["apagar", ts._show_apagar.bind(1)],
		["espera", ts._espera.bind("Korvath", "Preparando o personagem...")], ["raca", ts._show_create.bind(4)], ["classe", ts._ir_etapa.bind("classe")],
		["aparencia", ts._ir_etapa.bind("aparencia")], ["nome", func(): ts._ir_etapa("nome"); ts._name.text = "Eldrin"; ts._dizer_nome("Nome livre", UiKit.BOM)],
		["novidades", ts._show_updates], ["rank", func(): ts._show_menu(); ts._show_rank()]]
	for p in passos:
		if so != "" and not so.split(",").has(str(p[0])):
			continue
		p[1].call()
		if "--costas" in args:      # de costas, para ver a bolsa e a capa
			await tree.create_timer(0.4, true, false, true).timeout
			for b in ts.find_children("*", "", true, false):
				if b.has_method("girar"):
					b.girar(4)
		await tree.create_timer(1.6, true, false, true).timeout
		for k in 80:                 # o desenho pelo processador é lento: espera a tela acabar de aparecer
			if ts._page != null and ts._page.modulate.a > 0.99 and float(ts._abertura._faixas[0].get_meta("a", 0.0)) < 0.01:
				break
			await tree.create_timer(0.5, true, false, true).timeout
		for k in 3:
			await RenderingServer.frame_post_draw
		ts.get_viewport().get_texture().get_image().save_jpg("user://titulo/%s.jpg" % p[0], 0.88)
		print("FOTOTITULO ", p[0])
	print("FOTOSTITULO ok")
	tree.quit()
