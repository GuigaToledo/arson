## Parte 7 de 7 de player.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name Player
extends "res://scripts/character/player_p6.gd"


const Profissoes := preload("res://scripts/game/profissoes.gd")
var mineracao: Node2D
var captura: Node2D  # laço de captura e contagem do criadouro
var caminho: Node    # ir até um ponto do mapa (game/caminho.gd)
## Forja ou bigorna para onde está indo (abre ao chegar).
var _oficina: Node2D


func oficina_at(p: Vector2) -> Node2D:
	for o in get_tree().get_nodes_in_group("oficinas"):
		if o.tocada(self, p):
			return o
	return null


## Escolher onde erguer um criadouro ou plantação (o kit está na mochila).
func construir(tipo_c: String) -> void:
	for n in get_tree().get_nodes_in_group("construindo"):
		n.queue_free()
	var ilha_ = load("res://scripts/world/rocha.gd").ilha
	if ilha_ == null or not is_instance_valid(ilha_):
		return
	var c = (load("res://scripts/world/construir.gd") as GDScript).new()
	c.pl = self
	c.ilha = ilha_
	c.tipo = tipo_c
	ilha_.add_child(c)


func nivel_de(profissao: String) -> int:
	return Profissoes.nivel(int(prof.get(profissao, 0)))


func ganhar_profissao(profissao: String, nome: String, pontos_xp: int) -> void:
	if has_meta("empregado"):
		return
	var antes := nivel_de(profissao)
	pontos_xp = int(round(pontos_xp * CidadeViva.xp_profissao() * Profissoes.ritmo(antes, level)))
	prof[profissao] = int(prof.get(profissao, 0)) + pontos_xp
	CombatText.add(global_position + Vector2(0, -118), "+%d XP de %s (%s%%)" % [pontos_xp, nome.to_lower(), Profissoes.parte(int(prof[profissao]), pontos_xp)], Color(0.7, 0.9, 1.0))
	if nivel_de(profissao) > antes:
		CombatText.add(global_position + Vector2(0, -150), "%s nível %d!" % [nome.to_upper(), nivel_de(profissao)], Color(1, 0.85, 0.35), true)
		Registro.add("aviso", "%s subiu para o nível %d" % [nome, nivel_de(profissao)])


## A ação de minerar (nó criado na primeira vez).
func _minerador() -> Node2D:
	if mineracao == null or not is_instance_valid(mineracao):
		mineracao = (load("res://scripts/game/mineracao.gd") as GDScript).new()
		mineracao.pl = self
		mineracao.z_index = 2
		add_child(mineracao)
	return mineracao


## Vai até um ponto do mundo pelo caminho que dá para andar (missões, clique no mapa). `op`: ver
## game/caminho.gd. Devolve "" ou o motivo.
func ir_para(mundo: Vector2, op := {}) -> String:
	if caminho == null or not is_instance_valid(caminho):
		caminho = (load("res://scripts/game/caminho.gd") as GDScript).new()
		caminho.pl = self
		add_child(caminho)
	if mineracao != null and is_instance_valid(mineracao):
		mineracao.parar()
	var motivo: String = caminho.ir(mundo, op)
	if motivo != "":
		_msg(motivo, Color(1.0, 0.7, 0.5))
	return motivo


## Segue outro jogador: anda até perto dele e acompanha. Andar com as teclas, morrer ou ele sumir encerra.
func seguir(quem: Node2D) -> void:
	if quem == null or seguindo == quem:
		parar_de_seguir()
		return
	seguindo = quem
	_seg_t = 0.0
	_msg("Seguindo %s (ande para parar)" % str(quem.display_name).get_slice(" · ", 0), Color(0.75, 0.95, 0.85))


func parar_de_seguir(por := "") -> void:
	if seguindo == null:
		return
	seguindo = null
	if caminho != null and is_instance_valid(caminho):
		caminho.cancelar()
	_msg(por if por != "" else "Você parou de seguir", Color(1.0, 0.7, 0.5))


## Tecla Insert: para o Grande Sábio e tudo o que o jogo faz sozinho (alvo, ataque, cura, poções, escudo, invocação, perseguir, seguir,
## coleta e caminhada). Apertar de novo religa o que estava ligado.
func alternar_automacao() -> void:
	if Settings.alternar_pausa():
		_parar_perseguir()
		parar_de_seguir()
		foe = null
		alvo_mao = null
		if caminho != null and is_instance_valid(caminho) and caminho.ativo():
			caminho.cancelar()
			target = null
		_coleta_parada = coleta_auto
		if mineracao != null and is_instance_valid(mineracao):
			mineracao.parar()
		coleta_auto = ""
		if sabio_ui != null and is_instance_valid(sabio_ui):
			sabio_ui.queue_free()
			sabio_ui = null
		_msg("Grande Sábio desligado: tudo agora é na mão", Color(1.0, 0.72, 0.5))
	else:
		if _coleta_parada != "":
			_minerador().retomar(_coleta_parada)
			coleta_auto = _coleta_parada
		_coleta_parada = ""
		_msg("Grande Sábio ligado: ele luta e cuida de você", Color(0.7, 0.95, 0.75))
	Vila.evento(self, "sabio")


func alternar_perseguir() -> void:
	Settings.auto["perseguir"] = not bool(Settings.auto.get("perseguir", false))
	Settings.save()
	var liga: bool = Settings.auto.perseguir
	_msg("Perseguir o alvo: ligado" if liga else "Perseguir o alvo: desligado", Color(1.0, 0.8, 0.55))
	if not liga:
		_parar_perseguir()


func _parar_perseguir() -> void:
	if not _pers_anda:
		return
	_pers_anda = false
	if _pers_rota and caminho != null and is_instance_valid(caminho):
		caminho.cancelar()
		target = null
	elif target != null and target == _pers_ponto:
		target = null
	_pers_rota = false
	_pers_ponto = Vector2.INF


## Com o modo ligado, anda até o alvo e para a uns 3 quadrados dele: em linha reta e, se algo barra, pelo caminho.
## O que o jogador manda na mão (teclas, clique no chão, conversa) vem antes; um segundo depois a perseguição volta.
func _tick_perseguir(delta: float) -> void:
	if not bool(Settings.auto.get("perseguir", false)):
		return
	_pers_pausa -= delta
	var andando: bool = caminho != null and is_instance_valid(caminho) and caminho.ativo()
	if _pers_rota and not andando:
		_pers_rota = false
	if _direcao_entrada() != Vector2.ZERO or (target != null and target != _pers_ponto and not andando) or NpcDialog.talking:
		_pers_pausa = 1.0
		_pers_anda = false
		_pers_rota = false
		_pers_ponto = Vector2.INF
		return
	var longe := Rules.gdist(global_position, foe.global_position) if _alive_foe() else 0.0
	if _pers_pausa > 0.0 or dead or longe <= (3.0 if _pers_anda else 4.0) or (Rules.is_safe(foe.global_position) and not _boneco(foe)):
		_parar_perseguir()
		return
	if andando and not _pers_rota:      # viagem marcada pelo jogador: só o alvo escolhido na mão a interrompe
		if foe != alvo_mao:
			return
		caminho.cancelar()
		target = null
	_pers_anda = true
	if _pers_rota:
		return
	# em linha reta; meio segundo sem sair do lugar pede o caminho de verdade
	var parado: bool = target == null and _pers_ponto != Vector2.INF or get_real_velocity().length() < 12.0
	_pers_preso = _pers_preso + delta if parado and not (debuffs.has("preso") or debuffs.has("atordoado")) else 0.0
	if _pers_preso > 0.5:
		_pers_preso = 0.0
		var m := foe
		_pers_ponto = Vector2.INF
		if ir_para(m.global_position, {"perto": 3.0, "rever": func(): return [m.global_position] if is_instance_valid(m) and not m.dead else []}) == "":
			_pers_rota = true
			return
	_pers_ponto = foe.global_position
	target = _pers_ponto


func _tick_seguir(delta: float) -> void:
	if _pers_anda:
		return      # em luta, primeiro o alvo; depois volta para quem segue
	if seguindo == null:
		return
	if not is_instance_valid(seguindo):
		seguindo = null
		_msg("Quem você seguia saiu", Color(1.0, 0.7, 0.5))
		return
	if dead or _direcao_entrada() != Vector2.ZERO:
		parar_de_seguir()
		return
	_seg_t -= delta
	if _seg_t > 0.0:
		return
	_seg_t = 0.35
	var d := Rules.gdist(global_position, seguindo.global_position)
	var indo: bool = caminho != null and is_instance_valid(caminho) and caminho.ativo()
	if d <= 2.2:
		if indo:
			caminho.cancelar()
		return
	# refaz o caminho quando ele se afastou do ponto para onde eu ia
	if d > 3.0 and (not indo or Rules.gdist(caminho.destino, seguindo.global_position) > maxf(2.0, d * 0.2)):
		ir_para(seguindo.global_position)
		if marker != null and marker.has_method("hide"):
			marker.hide()


## Rocha de minério tocada na posição `p`.
func rocha_at(p: Vector2) -> Node2D:
	for r in get_tree().get_nodes_in_group("rochas"):
		var q: Vector2 = r.global_position
		if r.visible and absf(p.x - q.x) < 32.0 and p.y < q.y + 10.0 and p.y > q.y - minf(r.altura, 110.0):
			return r
	return null


## Clicou num poço, numa fonte ou na água da beira (a água funda, longe de onde se pisa, não conta)?
func _tocou_agua(p: Vector2) -> bool:
	for f in get_tree().get_nodes_in_group("agua_limpa"):
		var q: Vector2 = f.global_position
		var l: float = f.gsize.x * 45.0
		if f.visible and absf(p.x - q.x) < l and p.y < q.y + l * 0.5 and p.y > q.y - l * 1.3:
			return true
	var g := Iso.to_grid(p)
	var mp: WorldMap = Cantil.mapa(self)
	return mp != null and mp.at(floori(g.x), floori(g.y)) == "~" and not Cantil.agua_perto(self, g, 1.6).is_empty()


## Zoom da câmera (menu → Gráficos, roda do mouse, + e -).
func set_zoom(z: float) -> void:
	Settings.zoom = clampf(z, Settings.ZOOM_MIN, Settings.ZOOM_MAX)
	if camera:
		camera.zoom = Vector2.ONE * Settings.zoom_camera()


## O maior alcance entre as magias de ataque da barra (os summons puxam a luta até aqui).
func alcance_de_ataque() -> float:
	var r := 0.0
	for casa in bar:
		var s := magia_variada(str(casa))
		if s.is_empty() or not Spells.is_attack(s) or not spell_unlocked(str(casa)):
			continue
		r = maxf(r, float(s.get("range", 7.0)))
	return r if r > 0.0 else ATTACK_RANGE


func _unhandled_input(ev: InputEvent) -> void:
	if dead:
		return
	var mb := ev as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		if mineracao != null and is_instance_valid(mineracao):
			mineracao.parar()  # qualquer outro toque larga a picareta
		var np := npc_at(get_global_mouse_position())
		if np != null:
			if Rules.gdist(global_position, np.global_position) <= (3.2 if np is HouseChest else 2.5):
				_open_npc(np)
			else:
				_talk = np
				target = np.global_position
				marker.show_at(target)
			return
		var m := monster_at(get_global_mouse_position())
		if m != null:
			foe = m
			alvo_mao = m
			_pers_pausa = 0.0
			return
		var of := oficina_at(get_global_mouse_position())
		if of != null:
			if of.perto(self):
				of.abrir(self)
			else:
				_oficina = of
				target = of.global_position + (global_position - of.global_position).limit_length(46.0)
				marker.show_at(target)
			return
		_oficina = null
		var pedra := rocha_at(get_global_mouse_position())
		if pedra == null:
			pedra = load("res://scripts/world/rocha.gd").arvore_em(self, get_global_mouse_position())
		if pedra != null:
			_minerador().tocar(pedra)
			return
		if cantil < Cantil.USOS and foe == null and _tocou_agua(get_global_mouse_position()):
			var nao: String = Cantil.encher(self, get_global_mouse_position())
			if nao == "":
				marker.show_at(get_global_mouse_position())
				return
		target = get_global_mouse_position()
		marker.show_at(target)
	if mb and mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		set_zoom(Settings.zoom * (1.08 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.08))
		Settings.save()
		return
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		cast_at(get_global_mouse_position())
	if mb and mb.pressed and not Teclas.esperando and Teclas.casa(Teclas.do_evento(mb)) >= 0:      # botão do meio e os laterais
		cast_slot(Teclas.casa(Teclas.do_evento(mb)), get_global_mouse_position())
	var mm := ev as InputEventMouseMotion
	if mm and mm.button_mask & MOUSE_BUTTON_MASK_LEFT and target != null:
		target = get_global_mouse_position()
	var k := ev as InputEventKey
	if get_viewport().gui_get_focus_owner() == null and k and k.pressed and not k.echo:
		var casa := -1 if Teclas.esperando else casa_da_tecla(k.physical_keycode, k.alt_pressed, k.ctrl_pressed, k.shift_pressed)
		var kc := Teclas.canon(k)
		if casa >= 0:
			cast_slot(casa, get_global_mouse_position())
		elif kc == KEY_EQUAL or kc == KEY_KP_ADD or kc == KEY_MINUS or kc == KEY_KP_SUBTRACT:
			set_zoom(Settings.zoom * (1.1 if kc == KEY_EQUAL or kc == KEY_KP_ADD else 1.0 / 1.1))
			Settings.save()
		elif kc == KEY_C:
			esquivar()
		elif kc == KEY_T:
			retornar(true)  # teleporta para o templo
		elif kc == KEY_SHIFT:
			esquivar()  # dash
		elif kc == KEY_R and caido_t <= 0.0:
			run_toggle = not run_toggle
			_msg("Corrida automática %s" % ("ligada" if run_toggle else "desligada"), Color(0.8, 0.95, 0.8))
		elif kc == KEY_Q:
			use_pot("hp")
		elif kc == KEY_E:
			use_pot("mp")
		elif kc == KEY_SPACE:
			target_nearest()
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if travessia != null:
		return      # atravessando um portal: quem move é ela
	_tick_perseguir(delta)
	_tick_seguir(delta)
	pvp_t = maxf(0.0, pvp_t - delta)
	_passo_fisico(delta)
	# barreira da borda: vale para andar, voar, teleporte, empurrão e o modo do mestre
	var preso := Actor.dentro_do_mapa(global_position)
	if preso != global_position:
		global_position = preso
		velocity = Vector2.ZERO


func _passo_fisico(delta: float) -> void:
	if dead:
		velocity = Vector2.ZERO
		return
	if coleta_auto != "" and (mineracao == null or not is_instance_valid(mineracao)):
		_minerador().retomar(coleta_auto)  # o "sem parar" sobrevive à atualização do jogo
	if captura == null and ferramentas.has("laco"):
		captura = (load("res://scripts/game/captura.gd") as GDScript).new()
		captura.pl = self
		captura.z_index = 2
		add_child(captura)
	_tick_empurrao(delta)
	if _oficina != null and is_instance_valid(_oficina) and _oficina.perto(self):
		var chegou := _oficina
		_oficina = null
		target = null
		chegou.abrir(self)
	if _talk != null and is_instance_valid(_talk) and Rules.gdist(global_position, _talk.global_position) <= 2.2:
		_open_npc(_talk)
	if not corvos.is_empty():
		_mover_corvos(delta)
		return
	if _esq_t > 0.0:
		_mover_esquiva(delta)
		return
	var d := _direcao_entrada()
	if float(nbuf.get("trono", 0.0)) > 0.0:      # sentado no Trono do Rei Morto: só a mão do jogador levanta
		target = null
		if d != Vector2.ZERO:
			load("res://scripts/game/necro_prim.gd").levantar(self)
	if d != Vector2.ZERO:
		target = null
	elif target != null:
		var to: Vector2 = target - global_position
		if to.length() < 5.0:
			target = null
		else:
			d = to
			if get_slide_collision_count() > 0 and get_real_velocity().length() < 5.0:
				target = null
	_tick_debuffs(delta)
	if debuffs.has("preso") or debuffs.has("atordoado") or casulo_t > 0.0:
		d = Vector2.ZERO
	var ws := walk_speed
	var rs := run_speed
	if debuffs.has("lento"):
		walk_speed *= 0.55
		run_speed *= 0.55
	move(d, run_toggle, delta)
	walk_speed = ws
	run_speed = rs
	if target != null and velocity == Vector2.ZERO:
		target = null
