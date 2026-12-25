## Teste dos recursos do editor (roda dentro de --teste-editor, sobre a cópia dos dados).
extends RefCounted


static func rodar(ed) -> bool:
	var est := {"ok": true}
	var rel := func(rotulo: String, v: bool):
		print("EDITOR novo ", rotulo, "=", v)
		est["ok"] = est["ok"] and v
	ed.carregar()

	# 3: portão só some com o "sim"
	ed._usar_ferramenta("portao")
	var np: int = ed.cidade.portoes.size()
	ed.sel = {"tipo": "portoes", "i": 0, "k": 0}
	ed.apagar()
	var perguntou: bool = ed.cidade.portoes.size() == np and is_instance_valid(ed._dlg_portao)
	ed._dlg_portao.canceled.emit()
	rel.call("portao pede confirmacao", perguntou and ed.cidade.portoes.size() == np)

	# 4: camadas
	for c in ed.CAMADAS:
		ed._mudar_camada(c[0], false)
	var desligou: bool = not ed.mostrar_zonas and not ed._mapinha.visible
	ed._usar_ferramenta("pessoa")
	ed.tela.queue_redraw()
	await ed.get_tree().process_frame
	for c in ed.CAMADAS:
		ed._mudar_camada(c[0], true)
	ed.tela.queue_redraw()
	await ed.get_tree().process_frame
	rel.call("camadas", desligou and ed.mostrar_zonas and ed._mapinha.visible)

	# 7: aviso leva ao lugar
	var sp0: Array = ed.spawns[0].pos.duplicate()
	ed.spawns[0].pos = [1.5, 1.5]
	var avisos: PackedStringArray = ed.verificar()
	var msg := ""
	for a in avisos:
		if str(a).contains("(2, 2)") or str(a).contains("(1, 1)") or str(a).contains("(1, 2)"):
			msg = str(a)
	ed._mostrar_verificacao()
	var abriu: bool = is_instance_valid(ed._dlg_avisos)
	var foi: bool = msg != "" and ed._ir_para_aviso(msg)
	rel.call("aviso clicavel", abriu and foi and ed.ferramenta == "spawn" and int(ed.sel.get("i", -1)) == 0)
	ed.spawns[0].pos = sp0

	# 5: busca
	var r: Array = ed.buscar("hilda").filter(func(q): return str(q.ferr) == "pessoa")      # a casa dela também aparece
	var b1: bool = r.size() >= 1
	if b1:
		ed.ir_para_resultado(r[0])
		b1 = ed.ferramenta == "pessoa" and str(ed.sel.get("tipo", "")) == "moradores"
	var r2: Array = ed.buscar("predio: ferraria")
	var b2: bool = r2.size() >= 1
	if b2:
		ed.ir_para_resultado(r2[0])
		b2 = ed.ferramenta == "predio" and str(ed.predios[ed.sel.i].id) == "ferraria"
	var r3: Array = ed.buscar("area: floresta dos goblins")
	var b3: bool = r3.size() == 1
	if b3:
		ed.ir_para_resultado(r3[0])
		b3 = ed.ferramenta == "area"
	var r4: Array = ed.buscar("monstro: ")
	var b4: bool = not r4.is_empty()
	if b4:
		ed.ir_para_resultado(r4[0])
		b4 = ed.ferramenta == "spawn" and str(ed.spawns[ed.sel.i].tipo) == str(r4[0].monstro)
	ed._atualizar_busca("tarek")
	var lista: bool = ed._busca_lista.visible and ed._busca_lista.item_count >= 1
	ed._atualizar_busca("")
	rel.call("busca", b1 and b2 and b3 and b4 and lista and not ed._busca_lista.visible)

	# 9: minimapa
	ed.centrar(Vector2(289, 364))
	var cam0: Vector2 = ed.cam
	ed.centrar_minimapa(ed._mapinha.size * 0.1)
	await ed.get_tree().process_frame
	rel.call("minimapa", ed.cam.distance_to(cam0) > 100.0)

	# 1: textos do andamento da publicação
	var sha := "abcdef0123456789abcdef0123456789abcdef01"
	var t1: String = ed.interpretar_publicacao("abcdef0", sha, {}, 9)
	var t2: String = ed.interpretar_publicacao("1111111", sha, {"status": "in_progress", "conclusion": ""}, 3)
	var t3: String = ed.interpretar_publicacao("1111111", sha, {"status": "completed", "conclusion": "failure"}, 3)
	var t4: String = ed.interpretar_publicacao("", sha, {"status": "queued"}, 0)
	rel.call("andamento da publicacao", t1.begins_with("✔") and t2.contains("compilando") and t3.begins_with("✖") and t4.contains("fila"))

	# 8: refazer
	ed.carregar()
	ed._usar_ferramenta("objeto")
	ed.objeto_novo = "barril"
	var no: int = ed.cidade.objetos.size()
	ed.criar(Vector2(320.0, 346.0))
	ed.desfazer()
	var sumiu: bool = ed.cidade.objetos.size() == no
	ed.refazer()
	rel.call("refazer", sumiu and ed.cidade.objetos.size() == no + 1)
	ed.desfazer()

	# 8: vários, copiar e colar (pelos eventos de mouse de verdade)
	ed._usar_ferramenta("spawn")
	ed.spawn_novo = "rato"
	ed.criar(Vector2(320.0, 346.0))
	ed.criar(Vector2(324.0, 346.0))
	ed.sel = {}
	var ns: int = ed.spawns.size()
	ed.zoom = 1.0
	ed.centrar(Vector2(322, 346))
	var clique := func(g: Vector2, apertado: bool, shift: bool):
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = apertado
		ev.shift_pressed = shift
		ev.position = ed.na_tela(g)
		ed._entrada(ev)
	for p in [Vector2(320, 346), Vector2(324, 346)]:
		clique.call(p, true, true)
		clique.call(p, false, true)
	var dois: bool = ed.varios.size() == 2
	# arrastar um dos marcados leva os dois
	clique.call(Vector2(320, 346), true, false)
	var mov := InputEventMouseMotion.new()
	mov.position = ed.na_tela(Vector2(321, 348))
	ed._entrada(mov)
	clique.call(Vector2(321, 348), false, false)
	var andaram: bool = Vector2(ed.spawns[ns - 2].pos[0], ed.spawns[ns - 2].pos[1]).distance_to(Vector2(321, 348)) < 0.3 and Vector2(ed.spawns[ns - 1].pos[0], ed.spawns[ns - 1].pos[1]).distance_to(Vector2(325, 348)) < 0.3
	var copiou: int = ed.copiar()
	var colou: int = ed.colar(Vector2(330, 352))
	var cresceu: bool = ed.spawns.size() == ns + 2 and ed.varios.size() == 2
	ed.apagar_varios()
	var voltou: bool = ed.spawns.size() == ns
	ed.desfazer()
	var desfez: bool = ed.spawns.size() == ns + 2
	rel.call("varios copiar colar apagar", dois and andaram and copiou == 2 and colou == 2 and cresceu and voltou and desfez)
	# caixa de seleção
	ed.varios.clear()
	ed._caixa_ini = ed.na_tela(Vector2(320, 346)) - Vector2(200, 200)
	var solta := InputEventMouseButton.new()
	solta.button_index = MOUSE_BUTTON_LEFT
	solta.position = ed.na_tela(Vector2(325, 348)) + Vector2(200, 200)
	ed._entrada(solta)
	rel.call("caixa de selecao", ed.varios.size() >= 2)
	# morador e prédio copiados ganham nome próprio
	ed.carregar()
	ed._usar_ferramenta("pessoa")
	var h: Dictionary = ed.itens().filter(func(it): return str(it.nome).begins_with("Dona Hilda"))[0]
	ed.sel = h
	var nm: int = ed.cidade.moradores.size()
	ed.copiar()
	ed.colar(h.pos + Vector2(1, 0))
	var novo: Dictionary = ed.cidade.moradores[-1]
	var nomes_ok: bool = ed.cidade.moradores.size() == nm + 1 and str(novo.nome).contains("(cópia)") and novo.has("pos")
	ed._usar_ferramenta("predio")
	var npr: int = ed.predios.size()
	ed.sel = {"tipo": "predio", "i": 0, "k": 0, "pos": Vector2(ed.predios[0].x + ed.predios[0].w * 0.5, ed.predios[0].y + ed.predios[0].h * 0.5)}
	ed.copiar()
	ed.colar(Vector2(330, 360))
	nomes_ok = nomes_ok and ed.predios.size() == npr + 1 and str(ed.predios[-1].id) != str(ed.predios[0].id) and ed.letra(int(ed.predios[-1].x), int(ed.predios[-1].y)) == "I"
	rel.call("copiar morador e predio", nomes_ok)

	# 6: abas, ícones e miniaturas
	ed.carregar()
	var abas_ok := true
	for f in ed.FERRAMENTAS:
		ed._usar_ferramenta(f[0])
		await ed.get_tree().process_frame
		var tem_aba: bool = ed.painel.get_children().any(func(c): return c is TabBar and not c.is_queued_for_deletion())
		abas_ok = abas_ok and tem_aba and ed._icone(f[0]) != null
	var ev: Control = ed._escolha_visual("t", [["a", "Rato", null], ["b", "Lobo", null]], "b", func(_v): pass)
	var campo: LineEdit = ev.get_child(0)
	var il: ItemList = ev.get_child(1)
	var antes: int = il.item_count
	campo.text_changed.emit("lob")
	abas_ok = abas_ok and antes == 2 and il.item_count == 1
	ed._filtros.erase("t")
	ev.free()
	var sem_img: Array = []
	for k in ed.monstros:
		if str(ed.monstros[k].get("sprite", "")) != "" and ed.imagem_monstro(k) == null:
			sem_img.append(k)
	print("EDITOR novo monstros sem imagem: ", sem_img.size(), " ", sem_img.slice(0, 8))
	rel.call("abas e miniaturas", abas_ok)

	# 10: pintar áreas e mudar níveis
	ed.carregar()
	var arq_c: String = FileAccess.get_file_as_string(ed.base + "/continente.json").replace("\r\n", "\n")
	var arq_n: String = FileAccess.get_file_as_string(ed.base + "/niveis_zonas.json").replace("\r\n", "\n")
	var igual_c: bool = ed._texto_de("continente.json") == arq_c
	var igual_n: bool = ed._texto_de("niveis_zonas.json").strip_edges() == arq_n.strip_edges()
	print("EDITOR novo formato preservado: continente=", igual_c, " niveis=", igual_n)
	ed._usar_ferramenta("area")
	ed.area_nova = 3
	ed.pincel_area = 3
	var antes_l: String = str(ed.continente.grade[50])[50]
	ed.marcar()
	ed.pintar_area(Vector2i(50, 50))
	var pintou: bool = str(ed.continente.grade[50])[50] == "D" and antes_l != "D"
	ed.definir_nivel("Floresta dos Goblins", 9, 14)
	ed.salvar()
	ed.carregar()
	var gravou: bool = str(ed.continente.grade[50])[50] == "D" and ed.niveis["Floresta dos Goblins"][0] == 9 and ed.niveis["Floresta dos Goblins"][1] == 14 and ed.continente.grade.size() == 600
	ed.marcar()
	ed.area_nova = 0
	ed.pintar_area(Vector2i(50, 50))
	ed.desfazer()
	gravou = gravou and str(ed.continente.grade[50])[50] == "D"
	rel.call("pintar areas e niveis", igual_c and igual_n and pintou and gravou)
	# 2: só o que está na tela é desenhado
	ed.carregar()
	ed.zoom = 1.0
	ed.centrar(Vector2(289, 364))
	rel.call("fora da tela nao desenha", ed.visivel(ed.na_tela(Vector2(289, 364))) and not ed.visivel(ed.na_tela(Vector2(20, 20))))

	# visão de jogo: o cenário de verdade, e editar nela atualiza
	# fora da cidade, onde há mato e monstros
	var fora := Vector2(ed.spawns[0].pos[0], ed.spawns[0].pos[1])
	ed.centrar(fora)
	var t0 := Time.get_ticks_msec()
	await ed.ver_como_no_jogo(true)
	print("EDITOR novo previa montada em ms=", Time.get_ticks_msec() - t0)
	for i in 40:
		ed.previa_mundo.atualizar_vista(ed.area_na_tela(), 4)
		await ed.get_tree().process_frame
	var c0: Dictionary = ed.previa_mundo.contar()
	print("EDITOR novo previa conteudo ", c0)
	rel.call("visao de jogo monta o cenario", ed.visao_jogo and ed._vista.visible and c0.predios == ed.predios.size() and c0.cidade > 50 and c0.vida >= 25 and c0.mato > 20 and c0.monstros >= 1)
	ed._usar_ferramenta("objeto")
	ed.objeto_novo = "barril"
	ed.criar(fora + Vector2(2, 0))
	var tm := Time.get_ticks_msec()
	var f1: Array = ed.atualizar_previa()
	print("EDITOR novo previa objeto_ms=", Time.get_ticks_msec() - tm)
	ed._usar_ferramenta("spawn")
	ed.spawn_novo = "rato"
	ed.criar(fora + Vector2(0, 2))
	tm = Time.get_ticks_msec()
	var f2: Array = ed.atualizar_previa()
	print("EDITOR novo previa monstro_ms=", Time.get_ticks_msec() - tm)
	for i in 10:
		ed.previa_mundo.atualizar_vista(ed.area_na_tela(), 8)
		await ed.get_tree().process_frame
	var c1: Dictionary = ed.previa_mundo.contar()
	ed._usar_ferramenta("terreno")
	ed.marcar()
	ed.pintar_pincel(Vector2i(fora) + Vector2i(3, 3), "l")
	var f3: Array = ed.atualizar_previa()
	print("EDITOR novo previa refez: ", f1, f2, f3, " monstros ", c0.monstros, " -> ", c1.monstros)
	rel.call("editar na visao de jogo", f1 == ["enfeites"] and f2 == ["bichos"] and f3.has("chao") and c1.monstros == c0.monstros + 1 and ed.atualizar_previa().is_empty())
	ed.mostrar_telhados(false)
	var casa9 = ed.previa_mundo.predios["casa_9"]
	var escondeu: bool = not casa9._tiras.is_empty() and not casa9._tiras[0].visible
	ed.mostrar_telhados(true)
	rel.call("telhados", escondeu and casa9._tiras[0].visible)
	ed.ver_como_no_jogo(false)
	rel.call("volta ao mapa", not ed.visao_jogo and not ed._vista.visible)
	ed.carregar()
	# móveis dentro das casas
	ed.carregar()
	ed.zoom = 1.2
	var ic := -1
	for q in ed.predios.size():
		if str(ed.predios[q].id) == "casa_tarek":
			ic = q
	var pc: Dictionary = ed.predios[ic]
	pc.erase("moveis")  # o teste parte da arrumação padrão, mesmo que a casa já tenha a dela
	pc.erase("enfeites")
	pc.erase("bancadas")
	ed.centrar(Vector2(pc.x + pc.w * 0.5, pc.y + pc.h * 0.5))
	await ed._usar_ferramenta("movel")
	var it: Array = ed.itens().filter(func(o): return o.i == ic)
	var mv: Array = it.filter(func(o): return o.tipo == "movel")
	var bc: Array = it.filter(func(o): return o.tipo == "bancada")
	var en: Array = it.filter(func(o): return o.tipo == "enfeite")
	print("EDITOR novo dentro da casa_tarek: moveis=", mv.size(), " bancadas=", bc.size(), " enfeites=", en.size())
	rel.call("casa mostra moveis, bancadas e enfeites", ed.visao_jogo and not ed.visao_telhados and mv.size() >= 3 and bc.size() == 2 and en.size() >= 1 and not pc.has("moveis"))
	ed.atualizar_previa()
	var meio := Vector2(pc.x + pc.w * 0.5, pc.y + pc.h * 0.5)
	ed.sel = mv[0]
	ed.marcar()
	ed.mover_sel(meio)
	var m0: Array = pc.moveis[0]
	var onde: Vector2 = ed._no_mundo(pc, Vector2(float(m0[1]) + float(m0[3]) * 0.5, float(m0[2]) + float(m0[4]) * 0.5))
	var andou: bool = onde.distance_to(meio) < 0.2
	ed.mover_sel(Vector2(-500, -500))
	andou = andou and float(pc.moveis[0][1]) >= 0.25 and float(pc.moveis[0][2]) >= 0.25
	ed.mover_sel(meio)
	ed.sel = bc[0]
	ed.mover_sel(meio + Vector2(1, 1))
	ed.sel = en[0]
	ed.mover_sel(meio + Vector2(-1, 0))
	var tmv := Time.get_ticks_msec()
	var feito: Array = ed.atualizar_previa()
	print("EDITOR novo previa movel_ms=", Time.get_ticks_msec() - tmv, " ", feito)
	var b3d = ed.previa_mundo.predios["casa_tarek"]
	var jogo_ok: bool = b3d.moveis()[0][1] == pc.moveis[0][1] and not b3d.bancadas_proprias.is_empty()
	ed.movel_novo = "mov_vaso"
	var antes_n: int = pc.moveis.size()
	ed.criar(meio + Vector2(0.5, 1.0))
	var criou: bool = pc.moveis.size() == antes_n + 1
	ed.copiar()
	ed.colar(meio + Vector2(1.5, 0.5))
	criou = criou and pc.moveis.size() == antes_n + 2
	ed.apagar()
	criou = criou and pc.moveis.size() <= antes_n + 2
	ed.movel_novo = ""
	ed.salvar()
	ed.carregar()
	var gravado: bool = ed.predios[ic].has("moveis") and ed.predios[ic].has("bancadas") and ed.predios[ic].has("enfeites")
	rel.call("mover, criar e gravar moveis", andou and jogo_ok and criou and gravado and feito.has("predios"))
	ed.arrumacao_padrao(ic)
	rel.call("voltar ao padrao", not ed.predios[ic].has("moveis") and not ed.predios[ic].has("bancadas"))
	ed.ver_como_no_jogo(false)
	ed.carregar()
	# criar casa nova, dar nome e trocar o identificador
	ed.carregar()
	ed._usar_ferramenta("predio")
	ed.predio_novo = "casinha_a"
	ed._montar_painel()
	var nb: int = ed.predios.size()
	ed.criar(Vector2(330.0, 360.0))
	var casa_n: Dictionary = ed.predios[-1]
	ed.renomear(casa_n, "  Casa do Guiga ")
	var antigo := str(casa_n.id)
	ed.cidade.moradores[0]["casa"] = antigo
	var trocou: bool = ed.trocar_id(casa_n, "Casa do Guiga")
	var recusou_id: bool = not ed.trocar_id(casa_n, "templo") and not ed.trocar_id(ed.predios.filter(func(o): return str(o.id) == "ferraria")[0], "outra")
	await ed.ver_como_no_jogo(true)
	ed.atualizar_previa()
	var nova3d = ed.previa_mundo.predios.get("casa_do_guiga")
	var placa_ok: bool = nova3d != null and nova3d.nome_placa == "Casa do Guiga" and not nova3d.moveis().is_empty()
	ed.ver_como_no_jogo(false)
	ed.salvar()
	ed.carregar()
	var gravou_casa: bool = ed.predios.size() == nb + 1 and str(ed.predios[-1].nome) == "Casa do Guiga" and str(ed.cidade.moradores[0].casa) == "casa_do_guiga" and ed.buscar("casa do guiga").size() >= 1
	print("EDITOR novo casa: ", antigo, " -> ", ed.predios[-1].id, " nome=", ed.predios[-1].get("nome"))
	rel.call("criar e renomear casa", trocou and recusou_id and placa_ok and gravou_casa)
	ed.carregar()
	# girar: o prédio leva tudo que está nele; móveis, enfeites, bancadas e objetos giram
	ed.carregar()
	var it9 := -1
	for q in ed.predios.size():
		if str(ed.predios[q].id) == "casa_tarek":
			it9 = q
	var p9: Dictionary = ed.predios[it9]
	p9.erase("moveis")
	p9.erase("enfeites")
	p9.erase("bancadas")
	var joana: Dictionary = ed.cidade.moradores.filter(func(m): return str(m.get("casa", "")) == "casa_tarek")[0]
	joana["pos"] = ed._a(Vector2(p9.x + 1.5, p9.y + 3.0))
	ed._usar_ferramenta("objeto")
	ed.objeto_novo = "barril"
	ed.criar(Vector2(p9.x + 2.0, p9.y + 4.0))
	var barril: Dictionary = ed.cidade.objetos[-1]
	var de9 := Vector2(p9.x, p9.y)
	ed.sel = {"tipo": "predio", "i": it9, "k": 0}
	ed.girar()
	var para9 := Vector2(p9.x, p9.y)
	var jp: Vector2 = ed._v(joana.pos)
	var bm := Vector2(float(barril.cx) + float(barril.w) * 0.5, float(barril.cy) + float(barril.h) * 0.5)
	var levou: bool = bool(p9.giro) and jp.distance_to(para9 + Vector2(3.0, 1.5)) < 0.1 and bm.distance_to(para9 + Vector2(4.0, 2.0)) < 0.15 and bool(barril.flip)
	ed.sel = {"tipo": "predio", "i": it9, "k": 0}
	ed.girar()
	var fundos_ok: bool = not bool(p9.giro) and bool(p9.atras) and ed._porta_de(p9).y == float(p9.y)
	ed.sel = {"tipo": "predio", "i": it9, "k": 0}
	ed.girar()
	fundos_ok = fundos_ok and bool(p9.giro) and bool(p9.atras) and ed._porta_de(p9).x == float(p9.x)
	ed.sel = {"tipo": "predio", "i": it9, "k": 0}
	ed.girar()
	levou = levou and fundos_ok and not bool(p9.giro) and not bool(p9.atras) and ed._v(joana.pos).distance_to(Vector2(p9.x + 1.5, p9.y + 3.0)) < 0.1
	rel.call("girar predio leva tudo", levou)
	# arrastar também leva
	var antes_j: Vector2 = ed._v(joana.pos)
	ed.mover_predio(it9, Vector2i(int(p9.x), int(p9.y) - 1))
	rel.call("mover predio leva tudo", ed._v(joana.pos).distance_to(antes_j + Vector2(0, -1)) < 0.05)
	# móveis, enfeites e bancadas giram (e o jogo respeita)
	ed.centrar(Vector2(p9.x + 3.5, p9.y + 3.0))
	ed.zoom = 1.2
	await ed._usar_ferramenta("movel")
	var dentro: Array = ed.itens().filter(func(o): return o.i == it9)
	var mv0: Dictionary = dentro.filter(func(o): return o.tipo == "movel")[0]
	var orig: Array = ed.lista_dentro(it9, "moveis")[0].duplicate()
	ed.sel = mv0
	ed.girar()
	var g1m: Array = p9.moveis[0]
	var virou: bool = is_equal_approx(float(g1m[3]), float(orig[4])) and is_equal_approx(float(g1m[4]), float(orig[3])) and int(g1m[6]) == 1
	ed.sel = dentro.filter(func(o): return o.tipo == "bancada")[0]
	ed.girar()
	ed.sel = dentro.filter(func(o): return o.tipo == "enfeite")[0]
	ed.girar()
	virou = virou and int(p9.enfeites[0][6]) == 1 and p9.bancadas.values()[0].size() == 3
	ed.atualizar_previa()
	var p3d = ed.previa_mundo.predios["casa_tarek"]
	var nome_m := "Deco_" + str(g1m[0])
	var sprite_ok := false
	for n in ed.previa_mundo._partes_predio["casa_tarek"][1].get_children():
		if str(n.name).begins_with(nome_m) and n is Sprite2D and n.scale.x < 0.0:
			sprite_ok = true
	ed.sel = mv0
	ed.girar()
	virou = virou and int(p9.moveis[0][6]) == 0 and is_equal_approx(float(p9.moveis[0][3]), float(orig[3]))
	rel.call("girar moveis, enfeites e bancadas", virou and sprite_ok and p3d != null)
	# vários objetos de uma vez
	ed.ver_como_no_jogo(false)
	ed._usar_ferramenta("objeto")
	ed.criar(Vector2(320.0, 346.0))
	ed.criar(Vector2(322.0, 346.0))
	var no2: int = ed.cidade.objetos.size()
	ed.varios = [{"tipo": "objeto", "i": no2 - 2, "k": 0}, {"tipo": "objeto", "i": no2 - 1, "k": 0}]
	ed.sel = {}
	ed.girar()
	rel.call("girar varios objetos", bool(ed.cidade.objetos[-1].flip) and bool(ed.cidade.objetos[-2].flip))
	ed.varios = []
	ed.carregar()
	# casa à venda
	ed.carregar()
	ed._usar_ferramenta("predio")
	ed.predio_novo = "casinha_a"
	ed.criar(Vector2(330.0, 360.0))
	var casas_antes: int = HouseStore.casas_de(ed.predios).size()
	var cv: Dictionary = ed.predios[-1]
	ed.sel = {"tipo": "predio", "i": ed.predios.size() - 1, "k": 0}
	ed.renomear(cv, "Chalé do Lago")
	var ok_v: bool = ed.por_a_venda(cv, true, 4200, 60)
	ed._montar_painel()
	var loja_nao: bool = not ed.por_a_venda(ed.predios.filter(func(o): return str(o.id) == "ferraria")[0], true)
	ed.salvar()
	ed.carregar()
	var casas: Dictionary = HouseStore.casas_de(ed.predios)
	var idv := str(ed.predios[-1].id)
	rel.call("casa a venda", ok_v and loja_nao and casas.has(idv) and casas[idv] == ["Chalé do Lago", 4200, 60] and casas.size() == casas_antes + 1)
	ed.carregar()
	# porta nos fundos no jogo: desenho próprio e sem móvel tapando a porta
	ed.carregar()
	for q in ed.predios.size():
		ed.predios[q]["atras"] = true  # inclusive as casas já arrumadas à mão
	var cp: Vector2 = Vector2(ed.predios[0].x, ed.predios[0].y)
	ed.centrar(cp)
	await ed.ver_como_no_jogo(true)
	ed.atualizar_previa()
	var sem_tampar := true
	var tem_arte := true
	for bf in ed.previa_mundo.predios.values():
		tem_arte = tem_arte and ResourceLoader.exists("res://assets/objetos/%s_costas_frente.png" % bf.tipo) and ResourceLoader.exists("res://assets/objetos/%s_costas_fundo.png" % bf.tipo)
		var vao := Rect2(bf.door_u - 0.7, 0.0, 1.4, 0.9)
		for m in bf.moveis():
			if vao.intersects(Rect2(float(m[1]), float(m[2]), float(m[3]), float(m[4]))):
				sem_tampar = false
				print("EDITOR novo tampa a porta: ", bf.id, " ", m)
	rel.call("porta nos fundos", tem_arte and sem_tampar)

	# o que entrou com a cidade nova
	ed._usar_ferramenta("recurso")
	var zz_nr: int = ed.naturais.rochas.size()
	ed.recurso_novo = "rochas:prata"
	var chao_r: Vector2 = Vector2(ed.naturais.rochas[0][1], ed.naturais.rochas[0][2]) + Vector2(2, 0)
	ed.criar(chao_r)
	var zz_pos_r: bool = ed.naturais.rochas.size() == zz_nr + 1 and str(ed.naturais.rochas[-1][0]) == "prata"
	ed.mover_sel(chao_r + Vector2(1, 1))
	var andou_r: bool = is_equal_approx(float(ed.naturais.rochas[-1][1]), floorf(chao_r.x + 1.0) + 0.5)
	ed.atualizar_previa()
	var zz_no_jogo: int = ed.previa_mundo.camada_recursos.get_child_count()
	ed.sel["pos"] = chao_r
	var copiou_r: bool = ed.copiar() == 1 and ed.colar(chao_r + Vector2(3, 0)) == 1 and ed.naturais.rochas.size() == zz_nr + 2
	ed.apagar()
	ed.desfazer()
	ed.desfazer()
	ed.desfazer()
	rel.call("minerios e madeiras", zz_pos_r and andou_r and copiou_r and zz_no_jogo > zz_nr and ed.naturais.rochas.size() == zz_nr)
	var zz_q0: Array = ed.naturais.pesqueiros[0].pts[0].duplicate()
	ed.sel = {"tipo": "pesqueiros", "i": 0, "k": 0}
	ed._montar_painel()
	ed.mover_sel(Vector2(zz_q0[2], zz_q0[3]))      # em terra: não sai do lugar
	var preso_p: bool = ed.naturais.pesqueiros[0].pts[0] == zz_q0
	ed.recurso_novo = "pesqueiros:ponto"
	var zz_np0: int = ed.naturais.pesqueiros[0].pts.size()
	ed.criar(Vector2(zz_q0[0], zz_q0[1]))
	rel.call("pesca na beira", preso_p and ed.naturais.pesqueiros[0].pts.size() == zz_np0 + 1)
	ed.desfazer()
	ed._usar_ferramenta("predio")
	ed.pele_nova = "padaria"
	ed.predio_novo = "casa_a"
	var zz_npr: int = ed.predios.size()
	ed.criar(Vector2(344, 340))
	ed.atualizar_previa()
	var zz_novo_id := str(ed.predios[-1].id)
	rel.call("casa com desenho novo", ed.predios.size() == zz_npr + 1 and str(ed.predios[-1].get("pele", "")) == "padaria" and not ed.previa_mundo.predios[zz_novo_id].da_pele().is_empty() and ed._opcoes_pele().all(func(o): return o[2] != null))
	ed.desfazer()
	ed.pele_nova = ""
	ed._usar_ferramenta("pessoa")
	var zz_ng: int = ed.gente_da_vila().size()
	ed.modelo_novo = "padeira"
	ed.criar(ed._v(ed.cidade.vila.chegada))
	var zz_entrou: bool = ed.gente_da_vila().size() == zz_ng + 1
	ed.apagar()
	for gi in zz_ng:
		if str(ed.gente_da_vila()[gi].nome).begins_with("Raul"):
			ed.sel = {"tipo": "gente", "i": gi, "k": -1}
			ed._montar_painel()
	ed.apagar()      # o treinamento precisa dele
	rel.call("gente da vila", zz_entrou and ed.gente_da_vila().size() == zz_ng and ed.modelos().size() > 8 and ed.modelos().all(func(m): return m[2] != null))
	ed._usar_ferramenta("ponto")
	var zz_tipos_p := {}
	for zz_it in ed.itens():
		zz_tipos_p[zz_it.tipo] = true
		ed.sel = zz_it
		ed._montar_painel()
		ed.mover_sel(zz_it.pos)
	rel.call("lugares da vila", zz_tipos_p.has("vila") and zz_tipos_p.has("plantacoes") and zz_tipos_p.has("cemiterio") and zz_tipos_p.has("portal"))
	rel.call("mochilas", ed.mochilas.size() > 40)
	for a in ed.verificar():
		print("EDITOR aviso: ", a)
	ed.ver_como_no_jogo(false)
	ed.carregar()
	return est["ok"]
