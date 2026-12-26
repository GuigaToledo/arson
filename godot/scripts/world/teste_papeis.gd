extends RefCounted
## --teste-papeis [--voc=druida] [--saida=<pasta>]: papéis das classes (game/papeis.gd): armadura, escudo de mana, magias novas,
## cura no aliado mais ferido, provocação. Com --saida e uma janela, uma foto de cada magia no meio do efeito.

const Papeis := preload("res://scripts/game/papeis.gd")
const NOVAS := {
	"arcanista": ["fogo:3", "vento:3", "luz:3", "luz:4", "luz:2", "luz:5", "lava:3", "raio:3", "prim:renasc"],
	"druida": ["natureza:3", "agua:3", "luz:1", "terra:3", "gelo:3", "prim:escudo", "prim:renasc"],
	"necromancer": ["necro:armadura", "necro:escudo", "necro:provocar"],
}


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(2.0).timeout
	var p: Player = ilha.player
	var res := [0, 0]
	var ve := func(certo: bool, texto: String):
		res[0 if certo else 1] += 1
		print("PAPEIS ", "ok   " if certo else "ERRO ", texto)
	var so := ""
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--voc="):
			so = str(a).trim_prefix("--voc=")
		if str(a).begins_with("--saida="):
			saida = str(a).trim_prefix("--saida=")
	for voc: String in NOVAS:
		if so != "" and so != voc:
			continue
		Chars.create(4, str(Pilares.VOCACOES[voc].kit), "Teste Papel", voc)
		Chars.use(4)
		p.classe = str(Chars.info(4).classe)
		p.reload()
		p.photo_mode = true
		p.level = 500
		p.mago_real = true
		p.armadura = ""
		p.shield_mana = false
		p.nbuf.clear()
		for k in ["alvo", "ataque", "cura", "summon_auto", "escudo_auto", "pocao_vida", "pocao_mana", "treino"]:
			Settings.auto[k] = false
		p.global_position = Iso.to_screen(Vector2(WorldMap.CAMPO_MEIO))
		p._recalc()
		p.hp = p.max_hp
		p.mp = p.max_mp
		await tree.create_timer(0.6).timeout
		if GameMaster.inst == null:
			GameMaster.inst = preload("res://scripts/gm/game_master.gd").new()
		GameMaster.inst.p = p
		var alvo: Monster = GameMaster.inst.invocar("minotauro_do_caos", 1, 0, 1.0e12, 0.0, 1.0, "Padrão", 3.0)[0]
		if saida != "":      # nas fotos, um boneco parado: o chefe cobriria tudo com as magias dele
			alvo.queue_free()
			alvo = Monster.new().configure("boneco", p.global_position + Vector2(170, 30), false, 5)
			ilha.entities.add_child(alvo)
		var rp := RemotePlayer.new()      # um amigo do grupo e um estranho, os dois feridos
		var fora := RemotePlayer.new()
		for q in [rp, fora]:
			q.uid = "amigo" if q == rp else "fora"
			ilha.entities.add_child(q)
			q.global_position = p.global_position + Vector2(90 if q == rp else -90, 20)
			q._target = q.global_position
		p.grupo = "g1"
		rp.grupo = "g1"
		rp.hp_pct = 40
		fora.hp_pct = 10
		p.camera.reset_smoothing()
		await tree.create_timer(0.3).timeout
		ve.call(Papeis.mais_ferido(p) == rp, "%s: o mais ferido é o do grupo" % voc)
		var arm: String = NOVAS[voc][0]
		var esc: String = NOVAS[voc][1]
		var base := p.max_hp
		ve.call(is_equal_approx(p.max_mp, 2.0 * (Ajustes.classe(p.classe, "mana_base") + Ajustes.classe(p.classe, "mana_nivel") * 499.0 + float(p.gear().get("mana", 0)))), "%s: mana em dobro %d" % [voc, p.max_mp])
		var ids: Array = NOVAS[voc].duplicate()
		if saida != "":      # nas fotos o escudo fica por último e cada magia num lugar limpo
			ids.erase(esc)
			ids.append(esc)
		for id: String in ids:
			if saida != "":
				p.global_position += Vector2(520, 0) if ids.find(id) % 2 == 0 else Vector2(-260, 420)
				p.camera.reset_smoothing()
				rp.global_position = p.global_position + Vector2(-110, 30)
				rp._target = rp.global_position
				fora.visible = false
				await tree.create_timer(0.5).timeout
			var s := Spells.get_spell(id, p.classe)
			ve.call(p.spell_unlocked(id) and str(s.get("desc", "")) != "", "%s nível %d: %s" % [s.nome, p.magic_req(id), str(s.type)])
			p.cds.clear()
			p.mp = p.max_mp
			p._action_time = 0.0
			p.foe = alvo
			alvo.global_position = p.global_position + Vector2(170, 30)
			p.cast_spell(id)
			ve.call(float(p.cds.get(id, 0.0)) > 0.0, "%s sai" % s.nome)
			if saida != "":
				await tree.create_timer(2.4 if id == esc else 1.7 if s.get("ef", "") != "provocar" else 0.7).timeout
				await RenderingServer.frame_post_draw
				p.get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [saida, voc, id.replace(":", "")], 0.9)
			else:
				await tree.create_timer(0.3).timeout
			match str(s.get("ef", "")):
				"incand", "guerra", "fenix", "ruina", "seiva", "sobrecarga": ve.call(Papeis.tem(p, s.ef), "%s ligada: dano x%.2f, ritmo x%.2f" % [s.nome, preload("res://scripts/game/necro_estados.gd").forca(p), Papeis.ritmo(p)])
				"trovao": ve.call(alvo.has_meta("trovao"), "alvo marcado")
				"provocar":
					alvo.foe = null
					await tree.create_timer(0.3).timeout
					ve.call(alvo.foe == p and alvo.provocado_por == p, "o monstro provocado mira em quem gritou")
		ve.call(p.armadura != "" and is_equal_approx(p.max_hp, base * 2.0), "%s: armadura dobra a vida (%d -> %d)" % [voc, base, p.max_hp])
		p.immortal_t = 0.0
		p.nbuf.clear()
		p.hp = p.max_hp
		p.mp = p.max_mp
		var m0 := p.mp
		p._esq_imune = 0.0
		if not p.shield_mana:
			p.cds.clear()
			p.cast_spell(esc)
		m0 = p.mp
		p.take_damage(500, "teste")
		ve.call(p.hp == p.max_hp and p.mp < m0, "%s: o golpe foi para a mana (%d)" % [voc, m0 - p.mp])
		p.mp = 3.0
		p.take_damage(800, "teste")
		ve.call(not p.shield_mana and p.hp < p.max_hp, "%s: sem mana o escudo acaba e a vida leva o resto" % voc)
		p.cds.clear()
		p.mp = p.max_mp
		p.cast_spell(arm)
		ve.call(p.armadura == "" and is_equal_approx(p.max_hp, base), "%s: lançar de novo tira a armadura" % voc)
		ve.call(p.hp <= p.max_hp, "a vida continua dentro do máximo")
		if voc == "arcanista":
			var cura := false
			for id: String in preload("res://scripts/game/progressao.gd").da_classe(voc):
				var s := Spells.get_spell(id, p.classe)
				cura = cura or str(s.type) in ["hot", "chainheal"] or s.has("ring") or id == "prim:renasc" and not s.has("ef")
			ve.call(not cura, "o Arcanista não cura mais o grupo")
		for q in [rp, fora, alvo]:
			q.queue_free()
		p.grupo = ""
		await tree.create_timer(0.2).timeout
	print("PAPEIS total: %d certos, %d errados" % res)
	print("PAPEIS OK" if res[1] == 0 else "PAPEIS FALHOU")
	tree.quit()
