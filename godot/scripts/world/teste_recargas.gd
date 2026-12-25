extends RefCounted
## --teste-recargas: os grupos de recarga (ataque, cura, apoio, poção), a magia apertada um pouco antes e, com --saida=<pasta>, uma foto da barra.

const R := preload("res://scripts/game/recargas.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(2.0).timeout
	var p: Player = ilha.player
	var ok := true
	for voc in ["arcanista", "druida", "necromancer"]:
		Chars.create(4, str(Pilares.VOCACOES[voc].kit), "Teste Recarga", voc)
		Chars.use(4)
		p.classe = str(Chars.info(4).classe)
		p.reload()
		p.photo_mode = true
		p.level = 60
		for k in p.skills:
			p.skills[k] = [60, 0.0]
		p._recalc()
		p.max_mp = 1.0e6
		p.mp = p.max_mp
		p.immortal_t = 9999.0
		for k in ["alvo", "ataque", "cura", "summon_auto", "escudo_auto", "pocao_vida", "pocao_mana", "treino"]:
			Settings.auto[k] = false
		p.global_position = Iso.to_screen(Vector2(WorldMap.CAMPO_MEIO))
		await tree.create_timer(0.5).timeout
		var a := "necro:osso" if voc == "necromancer" else p.elem_a() + ":1"
		var b := "necro:espinhos" if voc == "necromancer" else p.elem_b() + ":1"
		var c := "necro:gole" if voc == "necromancer" else "luz:1"
		var e := "necro:escudo" if voc == "necromancer" else p.elem_a() + ":3"
		if GameMaster.inst == null:
			GameMaster.inst = preload("res://scripts/gm/game_master.gd").new()
		GameMaster.inst.p = p
		var alvo: Monster = GameMaster.inst.invocar("minotauro_do_caos", 1, 0, 1.0e9, 0.0, 1.0, "Padrão", 3.0)[0]
		var mira := func(): p.foe = alvo
		mira.call()
		p.cds.clear()
		p.cast_spell(a)
		var saiu := float(p.cds.get(a, 0.0)) > 0.0 and is_equal_approx(float(p.cds.get("g:ataque", 0.0)), 2.0)
		var preso := p.recarga(b) > 1.0 and p.recarga(c) <= 0.0 and p.recarga(e) <= 0.0
		p.hp = p.max_hp * 0.4
		var pot0 := p.hp_pot
		p._action_time = 0.0
		p.cast_spell(b)
		preso = preso and float(p.cds.get(b, 0.0)) <= 0.0
		p.cast_spell(c)
		var curou := float(p.cds.get("g:cura", 0.0)) > 0.9 and float(p.cds.get(c, 0.0)) > 0.0
		p._action_time = 0.0
		p.cast_spell(e)
		var apoio := float(p.cds.get("g:apoio", 0.0)) > 1.9
		p.hp_pot = 5
		p.use_pot("hp")
		var bebeu := p.hp_pot == 4 or bool(Settings.auto.infinitas)
		p.hp_pot = pot0
		# apertar 0,4 s antes: sai sozinha quando o grupo abre
		p.cds.erase(b)
		p.cds["g:ataque"] = 0.4
		p._action_time = 0.0
		p.cast_spell(b)
		var espera := float(p.cds.get(b, 0.0)) <= 0.0 and p._fila == b
		if voc == "arcanista":
			await _foto(ilha, tree, "recargas_meio")
		await tree.create_timer(0.8).timeout
		mira.call()
		var fila := float(p.cds.get(b, 0.0)) > 0.0
		if voc == "necromancer":
			ok = ok and R.grupo("necro:chamado", Spells.get_spell("necro:chamado", p.classe)) == "ataque" and R.grupo("necro:sangria", Spells.get_spell("necro:sangria", p.classe)) == "cura"
		print("RECARGAS %s: sai=%s prende so o ataque=%s cura=%s apoio=%s pocao=%s espera=%s sai na vez=%s" % [voc, saiu, preso, curou, apoio, bebeu, espera, fila])
		ok = ok and saiu and preso and curou and apoio and bebeu and espera and fila
		if is_instance_valid(alvo):
			alvo.queue_free()
	var grupos := {}
	for voc in ["arcanista", "druida", "necromancer"]:
		for id in Player.Progressao.da_classe(voc):
			var s := Spells.get_spell(str(id), str(Pilares.VOCACOES[voc].kit))
			var g := R.grupo(str(id), s)
			grupos[g] = grupos.get(g, []) + ([str(s.get("nome", id))] if not (grupos.get(g, []) as Array).has(str(s.get("nome", id))) else [])
			ok = ok and (float(s.get("cd", 0.0)) <= 0.0 or float(s.cd) >= float(R.TEMPO[g]))
	for g in grupos:
		print("RECARGAS grupo %s: %s" % [g, ", ".join(grupos[g])])
	# mouse parado numa magia da barra: o nome dela aparece ao lado das recargas depois de um segundo, e some ao sair
	var gr: Control = null
	for c in tree.root.find_children("*", "Control", true, false):
		if c.has_method("nome_na_tela"):
			gr = c
	var achou := false
	if gr != null and gr.barra != null:
		gr.set_process(false)
		var alvo_n := Vector2.INF
		var bh: Control = gr.barra.holder
		for i in gr.barra.TOTAL:
			var pt: Vector2 = bh.get_global_rect().position + gr.barra._rect(i).get_center()
			if alvo_n == Vector2.INF and gr.barra.slot_at(pt) == i and str(p.bar[gr.barra._casa(i)]) != "":
				alvo_n = pt
		print("RECARGAS barra à vista: ", bh.is_visible_in_tree())
		gr._ver_mouse(0.6, alvo_n)
		var cedo: String = gr.nome_na_tela()
		gr._ver_mouse(0.5, alvo_n)
		gr._ver_mouse(0.3, alvo_n)
		var nome: String = gr.nome_na_tela()
		gr._ver_mouse(1.0, Vector2(-500, -500))
		achou = cedo == "" and nome != "" and gr.nome_na_tela() == ""
		print("RECARGAS nome da magia: ponto=%s cedo='%s' depois='%s' ao sair='%s'" % [alvo_n, cedo, nome, gr.nome_na_tela()])
		gr.set_process(true)
	ok = ok and achou
	await _foto(ilha, tree, "recargas")
	print("RECARGAS ", "OK" if ok else "FALHOU")
	tree.quit()


static func _foto(ilha, tree: SceneTree, nome: String) -> void:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			await tree.create_timer(0.15).timeout
			await RenderingServer.frame_post_draw
			ilha.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [str(a).split("=", true, 1)[1], nome])
