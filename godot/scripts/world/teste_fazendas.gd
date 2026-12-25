extends RefCounted
## Conferência de criadouros, plantações, couro, bancadas e ferramentas (--teste-fazendas [--so=parte]): regras sempre; com janela, fotos em user://fazendas.

const Construcoes := preload("res://scripts/game/construcoes.gd")
const Couro := preload("res://scripts/game/couro.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Livros := preload("res://scripts/game/livros.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(4.0).timeout
	var p: Player = ilha.player
	var janela := DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute("user://fazendas")
	var so := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--so="):
			so = str(a).get_slice("=", 1)
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	p.photo_mode = true
	p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
	DayNight.force = 0.25
	if Weather.inst != null:
		Weather.inst.forcar(Weather.E.CEU_LIMPO if "CEU_LIMPO" in Weather.E else 0, 9000.0)
	p.immortal_t = 9000.0
	p.level = 200
	p.xp = Rules.xp_to_reach(200)
	p.bag = []
	p.fazenda = {}
	p.plantio = {}
	p.ferramentas = ["picareta", "machado", "martelo", "laco", "tesoura", "agulha", "pilao", "pena_tinta", "kit_joia", "aula_uniao", "aula_papel", "aula_escrita"]
	for pr in ["criacao", "cultivo", "alfaiataria", "ferraria", "marcenaria", "joalheria", "encadernacao", "curtume", "mineracao", "corte"]:
		p.prof[pr] = 0
	var ok := [true]
	var confere := func(nome: String, certo: bool, extra = "") -> void:
		print("FAZENDAS ", nome, " ", "ok" if certo else "FALHOU", " ", extra)
		if not certo:
			ok[0] = false
	var foto := func(nome: String, espera := 0.6) -> void:
		if not janela or (so != "" and not nome.contains(so)):
			return
		await tree.create_timer(espera).timeout
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg("user://fazendas/%s.jpg" % nome, 0.93)
	var est := {}
	for o in tree.get_nodes_in_group("oficinas"):
		if not o.em_casa and not est.has(o.tipo):
			est[o.tipo] = o
	confere.call("estacoes", ["criadouro", "plantacao", "tear", "corte", "livraria", "escrita", "marcenaria", "curtume", "forja", "bigorna", "joalheria", "runa"].all(func(t): return est.has(t)), est.keys())
	# couro: pele cai, vira couro, sobe a profissão
	p.loot = {}
	var lobo := ""
	for t: String in Monster.TYPES:
		if Couro.peles_do_bicho(Monster.TYPES[t]) > 0 and str(Monster.TYPES[t].sprite).contains("/lobo/") and not Monster.TYPES[t].get("chefe", false):
			lobo = t
	for i in 60:
		Couro.queda(p, Monster.TYPES[lobo], 35, false)
	var peles := int(p.loot.get("pelecrua_30", 0))
	p.loot["pelecrua_1"] = 8
	p.loot["pele_lobo"] = 2
	var curtiu := Couro.curtir(p, 1, 5)
	confere.call("couro", peles > 12 and peles < 48 and int(p.loot.get("curtido_1", 0)) == 5 and not p.loot.has("pelecrua_1") and not p.loot.has("pele_lobo") and p.nivel_de("curtume") >= 1, "%s peles=%d %s" % [lobo, peles, curtiu])
	# kits
	p.loot = {"tora_salgueiro": 40, "curtido_1": 12}
	var k1 := Construcoes.fazer_kit(p, "criadouro")
	var k2 := Construcoes.fazer_kit(p, "plantacao")
	confere.call("kits", int(p.loot.get("kit_fazenda", 0)) == 1 and int(p.loot.get("kit_plantacao", 0)) == 1 and int(p.loot.get("tora_salgueiro", 0)) == 18 and int(p.loot.get("curtido_1", 0)) == 6, k1 + " " + k2)
	# erguer: acha um lugar que serve perto da saída norte
	var lugares := {}
	for tipo: String in ["criadouro", "plantacao"]:
		var achou := Vector2.ZERO
		var centro: Vector2 = Iso.to_grid(est["criadouro"].global_position) + Vector2(0, -14)
		for r in 40:
			for a in 16:
				var g: Vector2 = (centro + Vector2.from_angle(a * TAU / 16.0) * r).round()
				p.global_position = Iso.to_screen(g)
				if achou == Vector2.ZERO and Construcoes.recusa(p, ilha, tipo, g) == "":
					achou = g
		lugares[tipo] = achou
		confere.call("lugar " + tipo, achou != Vector2.ZERO, achou)
		var dentro_cidade := Construcoes.recusa(p, ilha, tipo, Vector2(ilha.CIDADE.get_center()))
		confere.call("recusa cidade", dentro_cidade != "", dentro_cidade)
		p.global_position = Iso.to_screen(achou + Vector2(0, 5.5))
		p.construir(tipo)
		var c = tree.get_nodes_in_group("construindo")[-1]
		c.set_process(false)
		if janela:
			await tree.create_timer(1.0).timeout
		c.apontar(achou)
		await foto.call("erguer_" + tipo, 0.4)
		c.apontar(achou + Vector2(30, 0))
		await foto.call("erguer_nao_" + tipo, 0.2)
		confere.call("longe nao ergue " + tipo, not c.confirmar(), c._motivo)
		c.apontar(achou)
		confere.call("ergue " + tipo, c.confirmar() and Construcoes.extras(p, tipo).size() == 1 and not p.loot.has(Construcoes.KITS[tipo].id))
	await tree.create_timer(1.2).timeout
	var extras := tree.get_nodes_in_group("oficinas").filter(func(o): return o.lugar == 1)
	confere.call("nos dos extras", extras.size() == 2 and extras.all(func(o): return o.sitio != null and ilha.map.walkable_grid(Iso.to_grid(o.global_position))), extras.size())
	# salvar e carregar mantém os lugares
	var volta = JSON.parse_string(JSON.stringify(p.fazenda))
	confere.call("save", volta.extras.size() == 1 and is_equal_approx(float(volta.extras[0].x), lugares.criadouro.x))
	# encher tudo
	p.prof["criacao"] = 100000000
	p.prof["cultivo"] = 100000000
	for lugar in 2:
		var f: Dictionary = Aranhas._fazenda(p, lugar)
		for i in 9 + lugar * 8:
			f.aranhas.append([Aranhas.FAIXAS[i % 10], randf() * 1500.0])
		for i in 3 + lugar * 2:
			f.colmeias.append(450)
		f.teias = {"1": 4, "30": 14 * lugar + 2}
		var pt: Dictionary = Livros._plantio(p, lugar)
		for i in Livros.canteiros(p):
			var fx: int = Aranhas.FAIXAS[(i / 6 + lugar * 3) % 10]
			pt.canteiros.append([fx, Livros.tempo_crescer(fx) * minf(1.0, (i % 6 + 1) / 5.0)])
	var sitios := tree.get_nodes_in_group("sitios")
	confere.call("sitios", sitios.size() == 2 * Aranhas.DA_CIDADE + 4, sitios.size())
	for o in [est.criadouro, est.plantacao] + extras:
		var s = o.sitio
		p.global_position = s.global_position + Iso.to_screen(Vector2(-1.2, s.meia + 0.9))
		await tree.create_timer(1.6 if janela else 0.7).timeout
		confere.call("desenhado %s %d" % [o.tipo, o.lugar], s._montado and (s._bichos.size() > 0 if o.tipo == "criadouro" else s._canteiros[0][1].visible), "nos=%d" % s._partes.get_child_count())
		await foto.call("sitio_%s_%d" % [o.tipo, o.lugar], 2.5)
		if janela and o.lugar == 0:
			await foto.call("sitio_%s_depois" % o.tipo, 9.0)
		o.abrir(p)
		await foto.call("painel_%s_%d" % [o.tipo, o.lugar])
		confere.call("painel %s %d" % [o.tipo, o.lugar], o._painel != null and o.entradas_n() > 0, o.entradas_n())
		o.fechar()
		# por dentro do cercado também se trabalha
		p.global_position = s.global_position + Iso.to_screen(Vector2(0.3, 1.0))
		confere.call("dentro", o.perto(p))
	# colher e plantar pelos botões
	p.loot = {"semente_1": 20}
	var antes := Livros.prontos(p, 0)
	Livros.colher(p, 0)
	confere.call("colher papiro", antes > 0 and Livros.prontos(p, 0) == 0, antes)
	Livros.plantar(p, 1, 0, 99)
	confere.call("plantar lote", int(p.loot.get("semente_1", 0)) < 20, p.loot.get("semente_1", 0))
	Aranhas.colher(p, 1)
	confere.call("colher teias do segundo", int(p.loot.get("teia_30", 0)) >= 16 and Aranhas.teias_prontas(p, 1) == 0 and Aranhas.teias_prontas(p, 0) > 0)
	# plantar e colher um por um: o painel fecha, o personagem vai a cada lugar, as plantas não trocam de canteiro
	var Lida := preload("res://scripts/game/lida.gd")
	var sp = est.plantacao.sitio
	Livros._plantio(p, 0).canteiros.clear()
	p.loot = {"semente_1": 5}
	p.global_position = est.plantacao.global_position + Iso.to_screen(Vector2(0.4, 0.5))
	est.plantacao.abrir(p)
	est.plantacao.na_lida(func(): return Lida.plantar(p, sp, 1, 99)).call()
	confere.call("painel fechou", est.plantacao._painel == null and Lida.de(p) != null)
	var t0 := Time.get_ticks_msec()
	await tree.create_timer(3.0).timeout
	var meio: int = Livros._plantio(p, 0).canteiros.size()
	while Lida.de(p) != null and Time.get_ticks_msec() - t0 < 25000:
		await tree.create_timer(0.2).timeout
	confere.call("plantou um a um", meio > 0 and meio < 5 and Livros._plantio(p, 0).canteiros.size() == 5 and not p.loot.has("semente_1"), "no meio %d, %.1f s" % [meio, (Time.get_ticks_msec() - t0) / 1000.0])
	for c in Livros._plantio(p, 0).canteiros:
		c[1] = Livros.tempo_crescer(1)
		c[3] = 0
		c[4] = Livros.FASES
	Livros._plantio(p, 0).canteiros[0][1] = 5.0
	var ficou: int = int(Livros._plantio(p, 0).canteiros[0][5])
	Lida.colher_papiro(p, sp)
	t0 = Time.get_ticks_msec()
	while Lida.de(p) != null and Time.get_ticks_msec() - t0 < 25000:
		await tree.create_timer(0.2).timeout
	confere.call("colheu um a um", int(p.loot.get("papiro_1", 0)) >= 12 and int(p.loot.get("semente_1", 0)) == 8 and Livros._plantio(p, 0).canteiros.size() == 1 and int(Livros._plantio(p, 0).canteiros[0][5]) == ficou, p.loot)
	var sc = est.criadouro.sitio
	Aranhas._fazenda(p, 0).teias = {"1": 11, "30": 9}
	p.global_position = est.criadouro.global_position + Iso.to_screen(Vector2(0.3, 0.5))
	await tree.create_timer(1.2).timeout
	Lida.colher_teias(p, sc)
	t0 = Time.get_ticks_msec()
	await tree.create_timer(4.0).timeout
	var sobra: int = Aranhas.teias_prontas(p, 0)
	while Lida.de(p) != null and Time.get_ticks_msec() - t0 < 40000:
		await tree.create_timer(0.2).timeout
	confere.call("colheu teia a teia", sobra > 0 and sobra < 20 and Aranhas.teias_prontas(p, 0) <= 1 and int(p.loot.get("teia_1", 0)) >= 11 and sc.vazias.is_empty(), "no meio %d, %.1f s, %s" % [sobra, (Time.get_ticks_msec() - t0) / 1000.0, p.loot])
	# casais: o macho morre, nascem dois; as fracas dão lugar às fortes; o criadouro cheio só de fortes para
	var fz: Dictionary = Aranhas._fazenda(p, 0)
	p.prof["criacao"] = 0
	fz.erase("ninho")
	fz.aranhas = [[30, 0.0, 0], [30, 0.0, 1], [1, 0.0], [1, 0.0], [1, 0.0]]
	fz.colmeias = [450, 450]
	await tree.create_timer(1.0).timeout
	var tn := Aranhas.tempo_ninho(30)
	Aranhas._produzir_em(p, 0, 5.0)
	var com_ninho: bool = fz.has("ninho") and int(fz.ninho.faixa) == 30
	await tree.create_timer(1.0).timeout
	var chamou: bool = sc.bicho(int(fz.ninho.m)) != null and (sc.bicho(int(fz.ninho.m))._quer == "namoro" or sc.bicho(int(fz.ninho.m))._estado == "namoro")
	await tree.create_timer(26.0 if so == "" else 1.0).timeout
	var ovos: bool = sc._saco.visible
	Aranhas._produzir_em(p, 0, tn - 10.0)
	await tree.create_timer(1.0).timeout
	Aranhas._produzir_em(p, 0, 12.0)
	var fortes: Array = fz.aranhas.filter(func(a): return int(a[0]) == 30)
	confere.call("casal", com_ninho and chamou and ovos and fortes.size() == 3 and fortes.filter(func(a): return float(a[1]) < 0.0).size() == 2 and fz.aranhas.size() == 6, "ninho=%s chamou=%s ovos=%s %s" % [com_ninho, chamou, ovos, fz.aranhas])
	await tree.create_timer(1.0).timeout
	confere.call("bichos seguem a lista", sc._bichos.size() == fz.aranhas.size(), sc._bichos.size())
	for vez in 12:
		Aranhas._produzir_em(p, 0, 4.0 * 3600.0)
	confere.call("so fortes no fim", fz.aranhas.size() == 6 and fz.aranhas.all(func(a): return int(a[0]) == 30) and not fz.has("ninho"), fz.aranhas)
	p.prof["criacao"] = 100000000
	# desmontar
	var d1 := Construcoes.desmontar(p, "criadouro", 1)
	var total: int = Aranhas._fazenda(p, 0).aranhas.size()
	if d1.begins_with("Não"):
		p.fazenda.extras[0].aranhas.resize(3)
		d1 = Construcoes.desmontar(p, "criadouro", 1)
	confere.call("desmontar", Construcoes.extras(p, "criadouro").is_empty() and int(p.loot.get("kit_fazenda", 0)) == 1, "%s (%d)" % [d1, total])
	await tree.create_timer(1.0).timeout
	confere.call("sitio some", tree.get_nodes_in_group("sitios").size() == 2 * Aranhas.DA_CIDADE + 3)
	p.immortal_t = 0.0
	p.shield_t = 0.0
	p.shield_hp = 0.0
	if p._aura != null:
		p._aura.visible = false
	if so != "":
		p.camera.zoom = Vector2.ONE * 1.6
	# minerar e cortar: com a janela, uma foto no meio da batida
	var Mi = load("res://scripts/game/mineracao.gd")
	for prof: String in ["mineracao", "corte"]:
		var r: Node2D = null
		for n in tree.get_nodes_in_group("rochas"):
			if r == null and n.prop == null and str(n.metal.get("prof", "mineracao")) == prof and int(n.metal.nivel) <= 30 and ilha.map.walkable_grid(Iso.to_grid(n.global_position) + Vector2(0.4, 0.6)):
				r = n
		for m in tree.get_nodes_in_group("monsters"):
			if Rules.gdist(m.global_position, r.global_position) < 16.0:
				m.queue_free()
		p.global_position = r.global_position + Iso.to_screen(Vector2(0.4, 0.6))
		if p.camera:
			p.camera.reset_smoothing()
		await tree.create_timer(2.0).timeout
		p.prof[prof] = 100000000
		Mi.ciclo = 8.0
		p.loot = {}
		p._minerador().tocar(r)
		await foto.call("coleta_" + prof, 1.72)
		await foto.call("coleta2_" + prof, 0.25)
		await tree.create_timer(5.0).timeout
		confere.call("coleta " + prof, not p.loot.is_empty(), "%s ciclo=%.1f" % [p.loot, p.mineracao._ciclo])
	# as bancadas: painel cheio e o gesto com a ferramenta
	for pr in p.prof:
		p.prof[pr] = 100000000
	p.loot = {"tora_salgueiro": 30, "tora_carvalho": 20, "curtido_1": 8, "pelecrua_1": 9, "pele_urso": 6, "pele_lobo": 5, "min_cobre": 60, "min_ferro": 40, "lingote_cobre": 24, "pano_rasgado": 9, "gema_rubi": 3, "gema_quartzo": 2,
		"teia_1": 26, "teia_30": 9, "tecido_1": 14, "papiro_1": 30, "fibra_1": 14, "folha_1": 22, "frag_fogo_1": 13, "runa_fogo_1_0": 2, "foco_cobre": 1, "varinha_salgueiro": 1}
	p.bag = ["serie.1.fogo.livro", "serie.1.fogo.cajado", "serie.1.fogo.peito"]
	for t: String in ["marcenaria", "curtume", "tear", "corte", "livraria", "escrita", "forja", "bigorna", "joalheria", "uniao", "runa"]:
		if not est.has(t):
			continue
		var o = est[t]
		p.global_position = o.global_position + Vector2(20, 26)
		for r in 40:
			var g := Iso.to_grid(o.global_position) + Vector2.from_angle(PI * 0.25 + r * 0.9) * (0.7 + r * 0.04)
			if ilha.map.walkable_grid(g) and (o.ao_ar_livre() or Rect2(o.predio.og, o.predio.medida()).has_point(g)):
				p.global_position = Iso.to_screen(g)
				break
		if janela:
			await tree.create_timer(1.2).timeout
		o.abrir(p)
		confere.call("painel " + t, o.entradas_n() > 0, o.entradas_n())
		await foto.call("painel_" + t)
		if janela and (so == "" or so.begins_with("gesto") or so == t):
			p.facing = Iso.dir_from_vector(o.global_position - p.global_position)
			o._painel.visible = false
			o._bater("")
			await foto.call("gesto_" + t, 0.12)
			await foto.call("gesto2_" + t, 0.2)
		o.fechar()
	print("FAZENDAS TODAS ", "OK" if ok[0] else "FALHOU")
	tree.quit(0 if ok[0] else 1)
