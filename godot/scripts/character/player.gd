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
	var antes := nivel_de(profissao)
	prof[profissao] = int(prof.get(profissao, 0)) + pontos_xp
	CombatText.add(global_position + Vector2(0, -118), "+%d XP de %s" % [pontos_xp, nome.to_lower()], Color(0.7, 0.9, 1.0))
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


## Vai até um ponto do mundo pelo caminho que dá para andar (clique no mapa). Devolve "" ou o motivo.
func ir_para(mundo: Vector2) -> String:
	if caminho == null or not is_instance_valid(caminho):
		caminho = (load("res://scripts/game/caminho.gd") as GDScript).new()
		caminho.pl = self
		add_child(caminho)
	if mineracao != null and is_instance_valid(mineracao):
		mineracao.parar()
	var motivo: String = caminho.ir(mundo)
	if motivo != "":
		_msg(motivo, Color(1.0, 0.7, 0.5))
	return motivo


## Rocha de minério tocada na posição `p`.
func rocha_at(p: Vector2) -> Node2D:
	for r in get_tree().get_nodes_in_group("rochas"):
		var q: Vector2 = r.global_position
		if r.visible and absf(p.x - q.x) < 32.0 and p.y < q.y + 10.0 and p.y > q.y - minf(r.altura, 110.0):
			return r
	return null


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
		target = get_global_mouse_position()
		marker.show_at(target)
	if mb and mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		set_zoom(Settings.zoom * (1.08 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.08))
		Settings.save()
		return
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		cast_at(get_global_mouse_position())
	var mm := ev as InputEventMouseMotion
	if mm and mm.button_mask & MOUSE_BUTTON_MASK_LEFT and target != null:
		target = get_global_mouse_position()
	var k := ev as InputEventKey
	if get_viewport().gui_get_focus_owner() == null and k and k.pressed and not k.echo:
		var kc := k.physical_keycode
		if casa_da_tecla(kc) >= 0:
			cast_slot(casa_da_tecla(kc) + POR_FILEIRA * fileira(k.alt_pressed, k.ctrl_pressed), get_global_mouse_position())
		elif kc >= KEY_KP_1 and kc <= KEY_KP_8:
			cast_slot(kc - KEY_KP_1 + POR_FILEIRA * fileira(k.alt_pressed, k.ctrl_pressed), get_global_mouse_position())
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
