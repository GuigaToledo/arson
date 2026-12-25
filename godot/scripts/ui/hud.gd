## Parte 3 de 3 de hud.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name Hud
extends "res://scripts/ui/hud_p2.gd"


func _start(pos: Vector2, idx: int) -> bool:
	if rev_btn.visible and rev_btn.hit(pos):
		_rev_idx = idx
		player.rev_segura = true
		return true
	if desistir_btn.visible and desistir_btn.hit(pos):
		player.desistir()
		return true
	if troca_btn and troca_btn.visible and troca_btn.hit(pos):
		troca_btn.flash()
		if troca_painel:
			troca_painel.pedir()
		return true
	if mobile and esq_btn.hit(pos):
		esq_btn.flash()
		player.esquivar()
		return true
	var si := wheel.slot_at(pos) if mobile else spellbar.slot_at(pos)
	if si >= 0 and mobile:
		# leque do celular: botões 0 a 7 são magias; 8 e 9 são as poções
		wheel.flash(si)
		if si == 8:
			player.use_pot("hp")
		elif si == 9:
			player.use_pot("mp")
		else:
			player.cast_slot(si)
			_hold[idx] = si
		return true
	if si >= 0:
		if si >= SpellBar.FILA2:
			# fileiras de cima: casas 13 a 36 da barra
			player.cast_slot(si - SpellBar.FILA2 + SpellBar.N)
			_hold[idx] = si - SpellBar.FILA2 + SpellBar.N
		else:
			player.cast_slot(si)
			_hold[idx] = si
		return true
	if not mobile:
		return false
	if run_btn.hit(pos):
		player.run_toggle = not player.run_toggle
		run_btn.active = player.run_toggle
		run_btn.queue_redraw()
		return true
	if joystick.hit(pos) and _joy_idx == -1:
		_joy_idx = idx
		_move_joy(pos)
		return true
	return false


func _release_joy() -> void:
	_joy_idx = -1
	joystick.reset()
	player.joy = Vector2.ZERO


# ------------------------------------------------------------ toque e mouse
func _input(ev: InputEvent) -> void:
	if player == null:
		return
	# com o menu ou uma conversa aberta, os toques são dos botões deles (os botões de magia
	# ficam por baixo e roubavam o toque, ex.: a casa 8 da barra no menu de magias)
	if (game_menu and game_menu.visible) or NpcDialog.talking:
		return
	var st := ev as InputEventScreenTouch
	if st and not mobile:
		_set_mobile(true)  # tocou na tela: é celular/tablet
	if st:
		if st.pressed:
			if _start(st.position, st.index):
				get_viewport().set_input_as_handled()
		elif st.index == _rev_idx:
			_soltar_reanimar()
			get_viewport().set_input_as_handled()
		elif _hold.has(st.index):
			_hold.erase(st.index)
			get_viewport().set_input_as_handled()
		elif st.index == _joy_idx:
			_release_joy()
			get_viewport().set_input_as_handled()
		return
	var sd := ev as InputEventScreenDrag
	if sd:
		if sd.index == _joy_idx:
			_move_joy(sd.position)
			get_viewport().set_input_as_handled()
		return
	var mb := ev as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.device == EMU:
			if mb.pressed and _over_controls(mb.position):
				get_viewport().set_input_as_handled()
			return
		if mb.pressed and _start(mb.position, MOUSE_JOY):
			get_viewport().set_input_as_handled()
		elif not mb.pressed and _rev_idx == MOUSE_JOY:
			_soltar_reanimar()
		elif not mb.pressed and _hold.has(MOUSE_JOY):
			_hold.erase(MOUSE_JOY)
		elif not mb.pressed and _joy_idx == MOUSE_JOY:
			_release_joy()
			get_viewport().set_input_as_handled()
		return
	var mm := ev as InputEventMouseMotion
	if mm:
		if mm.device == EMU and _joy_idx >= 0:
			get_viewport().set_input_as_handled()
		elif mm.device != EMU and _joy_idx == MOUSE_JOY:
			_move_joy(mm.position)
			get_viewport().set_input_as_handled()


## Casa da barra com magia liberada? (casas vazias ou bloqueadas nem aparecem)
static func slot_ready(pl: Player, i: int) -> bool:
	return pl != null and i >= 0 and i < pl.bar.size() and str(pl.bar[i]) != "" and pl.spell_unlocked(str(pl.bar[i]))


func _process_hud(_d: float) -> void:
	if player == null:
		return
	_tick_extras(_d)
	if chat != null:
		chat.bloqueado = (game_menu != null and game_menu.visible) or (panel != null and panel.panel != null and panel.panel.visible)
	_npc_fala_t -= _d
	if _npc_fala_t <= 0.0:
		_npc_fala_t = randf_range(11.0, 20.0)
		_falar_npc()
	_posicionar_chat()
	# magias seguradas (mouse em cima do botão, ou as teclas da barra)
	if Foco.prende() or NpcDialog.talking:
		_hold.clear()
	var held := _hold.values()
	var foco := get_viewport().gui_get_focus_owner()
	# escrevendo no chat (ou em outro campo), os números são texto
	if not mobile and not Foco.prende() and not (foco is LineEdit or foco is TextEdit):
		for tecla: int in Player.TECLAS:
			if Input.is_physical_key_pressed(tecla):
				var casa := Player.casa_da_tecla(tecla, Input.is_physical_key_pressed(KEY_ALT), Input.is_physical_key_pressed(KEY_CTRL))
				if casa >= 0:
					held.append(casa)
	for si in held:
		var sid: String = str(player.bar[si]) if si < player.bar.size() else ""
		if sid != "" and float(player.cds.get(sid, 0.0)) <= 0.0 and player._action_time <= 0.0 and player.spell_unlocked(sid) and player.mp >= float(Spells.get_spell(sid, player.classe).get("mana", 0)):
			player.cast_slot(si)
			if mobile:
				wheel.flash(si)
	var online := ("%d online%s%s" % [net.online_count, " · anfitrião" if net.is_host else "", " · %d ms" % net._net.ping if not net.is_host and net._net.ping >= 0 else ""]) if net.enabled else ""
	if Engine.get_process_frames() % 30 == 0:
		clock_lbl.text = ("Noite  " if DayNight.is_night_now() else "Dia  ") + DayNight.clock_text() + ("  ·  %s\n%s" % [WorldTime.nome_estacao(), Weather.NOMES[Weather.inst.estado]] if Weather.inst != null else "")
	bars.hp = player.hp / player.max_hp
	bars.mp = player.mp / player.max_mp
	bars.hp_txt = "%d / %d" % [int(ceil(player.hp)), int(player.max_hp)]
	bars.mp_txt = "%d / %d" % [int(player.mp), int(player.max_mp)]
	bars.sh = player.shield_hp / maxf(1.0, player.shield_max) if player.shield_hp > 0.0 else 0.0
	bars.sh_col = player.shield_col
	bars.sh_txt = str(int(ceil(player.shield_hp)))
	bars.title = "%s · nível %d" % [player.display_name if player.display_name != "" else MageClass.display_name(player.vocacao), player.level]
	var a := Rules.xp_to_reach(player.level)
	var b := Rules.xp_to_reach(player.level + 1)
	bars.xp = float(player.xp - a) / float(maxi(1, b - a))
	bars.gold = player.Posses.ouro(player)
	bars.gold_bau = player.Posses.ouro_bau()
	# a linha de status é curta (o registro completo fica na aba Diagnóstico do menu)
	var stt: String = net.status
	# sem conexão, mostra o motivo mais por extenso
	var limite := 30 if net.net_ready or not net.enabled else 70
	if stt.length() > limite:
		stt = stt.substr(0, limite - 1) + "…"
	bars.sub = "%s %s" % [stt, online]
	bars.fps = int(Engine.get_frames_per_second())
	var inv: Array = []
	for k in player.summons:
		var sm = player.summons[k]
		if is_instance_valid(sm) and not sm.dead:
			var lk: Dictionary = Summon.LOOK[sm.els[0]]
			var corpo = sm.visual.body_item if sm.visual != null else null
			_inv_fotos[k] = [lk.under, sm.hp / maxf(1.0, sm.max_hp), lk.hair, corpo.sprite_frames if corpo != null else null, 0.0]
	for k in _inv_fotos.keys():
		var vivo = player.summons.get(k)
		if not is_instance_valid(vivo) or vivo.dead:
			# morta em combate: a foto fica no lugar, escura, contando os segundos até voltar
			var falta: float = (int(player.summons_volta.get(k, 0)) - Time.get_ticks_msec()) / 1000.0
			if falta < -1.5:                  # não voltou (sem mana ou invocação automática desligada)
				_inv_fotos.erase(k)
				continue
			_inv_fotos[k][1] = 0.0
			_inv_fotos[k][4] = maxf(0.01, falta)
		inv.append(_inv_fotos[k])
	bars.invoc = inv
	bars.update_summons()
	var membros: Array = []
	if player.grupo != "":
		for rp in get_tree().get_nodes_in_group("remote_players"):
			if is_instance_valid(rp) and str(rp.grupo) == str(player.grupo):
				membros.append({"p": rp, "nome": str(rp.display_name).get_slice(" · caído", 0), "nivel": int(rp.level), "hp": float(rp.hp_pct) / 100.0, "mp": float(rp.mp_pct) / 100.0})
	bars.update_grupo(membros)
	bars.update_avatar(player)
	CombatText.step(get_process_delta_time())
	names.foe = player.foe
	if pausa_aviso != null:
		pausa_aviso.visible = not Settings.pausa.is_empty()
	if persegue_btn != null:
		persegue_btn.modulate = Color(1.0, 0.72, 0.4) if bool(Settings.auto.get("perseguir", false)) else Color.WHITE
	names.player = player
	# barra, retrato e magias são desenhos caros: 12 vezes por segundo bastam (os nomes sobre as
	# cabeças seguem a câmera e continuam a cada quadro)
	_ui_t -= _d
	var redesenhar := _ui_t <= 0.0
	if redesenhar:
		_ui_t = 1.0 / 12.0
		quests.atualizar()
		var alvo: Vector2 = quests.alvo()
		if minimap != null:
			minimap.alvo = alvo
		if _mapa_g != null and _mapa_g.get_child_count() > 0:
			_mapa_g.get_child(0).alvo = alvo
		if spellbar_view.is_visible_in_tree():
			spellbar.queue_redraw()
			spellbar_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		if skill_panel.visible:
			skill_panel.queue_redraw()
		bars.queue_redraw()
		bars_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	if mobile:
		# poções em cima dos botões de magia
		var wr := wheel.get_global_rect()
		# poções no canto direito da tela (antes ficavam no meio do leque)
		wheel.pot_pos = [wr.position + Vector2(238, 112), wr.position + Vector2(238, 170)]
		if redesenhar or not wheel._flash.is_empty():
			wheel.queue_redraw()
	names.queue_redraw()


func _process(_d: float) -> void:
	var t0 := Prof.t()
	_process_hud(_d)
	Prof.add("hud", t0)


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_R and not chat_input.visible and player != null and player.caido_t > 0.0:
		player.desistir()
		get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER) and not chat_input.visible:
		_open_chat()
		get_viewport().set_input_as_handled()
	# Alt + M: minimiza o jogo (só no computador)
	if k and k.pressed and not k.echo and k.alt_pressed and k.physical_keycode == KEY_M and not OS.has_feature("mobile"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
		get_viewport().set_input_as_handled()
		return
	if k and k.pressed and not k.echo and not chat_input.visible and not NpcDialog.talking and get_viewport().gui_get_focus_owner() == null:
		if k.physical_keycode == KEY_M:
			mapa_grande()
			get_viewport().set_input_as_handled()
		elif k.physical_keycode == KEY_ESCAPE and _mapa_g != null:
			mapa_grande()
			get_viewport().set_input_as_handled()
		elif k.physical_keycode == KEY_P and game_menu:
			if game_menu.visible and game_menu._cur == 0:
				game_menu.toggle()
			else:
				if not game_menu.visible:
					game_menu.toggle()
				game_menu._show(0)
			get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_L and not chat_input.visible and not NpcDialog.talking and leilao_painel and not (game_menu and game_menu.visible):
		leilao_painel.toggle()
		get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_L and leilao_painel and leilao_painel.aberto() and not chat_input.visible:
		leilao_painel.toggle()
		get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and (k.physical_keycode == KEY_PAUSE or k.keycode == KEY_PAUSE):
		player.alternar_automacao()
		get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_X and not chat_input.visible and not NpcDialog.talking and get_viewport().gui_get_focus_owner() == null:
		player.alternar_perseguir()
		get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_J and not chat_input.visible and not NpcDialog.talking and grupo_painel:
		grupo_painel.toggle()
		get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_G and not chat_input.visible and not NpcDialog.talking and not (game_menu and game_menu.visible):
		if troca_painel:
			troca_painel.pedir()  # sem o botão na tela (computador): a tecla G pede a troca do mesmo jeito
			get_viewport().set_input_as_handled()


func _fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
