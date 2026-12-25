## Parte 2 de 2 de game_master.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name GameMaster
extends "res://scripts/gm/game_master_p1.gd"


static func ativar(jogador: Player) -> void:
	if ativo() or jogador == null:
		return
	var g := GameMaster.new()
	g.p = jogador
	g.name = "GameMaster"
	jogador.add_child(g)
	inst = g
	Foco.gm = GameMaster.ativo
	g._transformar()


## Quem pode usar o modo GM e os códigos de teste do chat. No servidor oficial, só quem ele reconheceu pela chave; fora dele,
## quem tem uma chave neste computador (ou o jogo aberto pelo projeto, nos testes).
static func pode() -> bool:
	if not OS.has_feature("arsonpc"):
		return true
	var r := NetSync.inst
	if r != null and NetSync.is_puppet() and r._net.confiavel():
		return r.gm.papel != ""
	return GmRede.tem()


static func recusar() -> void:
	Registro.add("aviso", "Isso é só para a equipe do servidor. Quem tem uma chave de GM digita uma vez: /gm chave NOME:CODIGO")


## Texto digitado no chat. Devolve true se era um comando do GM (então NÃO vai para o chat).
static func tentar(texto: String, jogador: Player) -> bool:
	var t := texto.strip_edges()
	if t.to_lower().begins_with("/gm chave"):
		if GmRede.guardar(t.substr(9)):
			Registro.add("gm", "Chave guardada neste computador.")
			if NetSync.inst != null and NetSync.inst.gm != null and NetSync.inst.net_ready:
				NetSync.inst.gm.apresentar()
		else:
			Registro.add("aviso", "Chave inválida. O certo é: /gm chave NOME:CODIGO")
		return true
	if t == SENHA or t.to_lower() == "/gm":
		# o mesmo código liga e desliga o modo GM
		if ativo():
			inst.desativar()
		elif pode():
			ativar(jogador)
		else:
			recusar()
		return true
	if ativo() and (t == "/gm off" or t == "/gm desligar"):
		inst.desativar()
		return true
	if ativo() and t.begins_with("/gm "):
		return inst._comando(t)
	return false


func api(rota: String, metodo: int, corpo: Dictionary, cb: Callable) -> void:
	var h := HTTPRequest.new()
	h.timeout = 12.0
	add_child(h)
	h.request_completed.connect(func(_r, codigo: int, _hd, dados: PackedByteArray):
		h.queue_free()
		var j = JSON.parse_string(dados.get_string_from_utf8())
		cb.call(codigo, j))
	var hd := PackedStringArray(["content-type: application/json", "x-admin: " + token])
	h.request(PlayerIdentity.API + rota, hd, metodo, JSON.stringify(corpo) if metodo == HTTPClient.METHOD_POST else "")


static func minutos_de(txt: String) -> int:
	match txt.to_lower():
		"5m": return 5
		"15m": return 15
		"30m": return 30
		"60m": return 60
		"permanent", "permanente": return 0
	return -1


func banir(nome: String, tipos: Array, minutos: int, motivo: String, cb: Callable) -> void:
	_reg("BAN %s (%s) %s" % [nome, ",".join(tipos), "permanente" if minutos == 0 else "%d min" % minutos])
	api("/admin/ban", HTTPClient.METHOD_POST, {"nome": nome, "tipos": tipos, "minutos": minutos, "motivo": motivo, "admin": "GM"}, cb)


func desbanir(nome: String, cb: Callable) -> void:
	_reg("UNBAN %s" % nome)
	api("/admin/unban", HTTPClient.METHOD_POST, {"nome": nome, "admin": "GM"}, cb)


## Comandos do chat: /gm token X | /gm ban N 5m|15m|30m|60m|permanent | /gm baninst N .. | /gm banip N .. | /gm banall N .. | /gm unban N
func _comando(t: String) -> bool:
	var pt := t.split(" ", false)
	var resp := func(codigo: int, j) -> void:
		var txt := "ok" if codigo == 200 else "falhou (%d): %s" % [codigo, str(j.get("erro", "")) if j is Dictionary else ""]
		Registro.add("aviso", "Moderação: %s" % txt)
	if pt.size() >= 3 and pt[1] == "token":
		token = pt[2]
		Registro.add("aviso", "Token de administrador guardado nesta sessão.")
		return true
	if token == "":
		Registro.add("aviso", "Defina o token primeiro: /gm token <valor>")
		return true
	if pt.size() >= 3 and pt[1] == "unban":
		desbanir(pt[2], resp)
		return true
	if pt.size() >= 4 and pt[1] in ["ban", "baninst", "banip", "banall"]:
		var m := minutos_de(pt[3])
		if m < 0:
			Registro.add("aviso", "Duração inválida: use 5m, 15m, 30m, 60m ou permanent")
			return true
		var tipos: Array = {"ban": ["personagem"], "baninst": ["instalacao"], "banip": ["ip"], "banall": ["personagem", "instalacao", "ip"]}[pt[1]]
		banir(pt[2], tipos, m, " ".join(pt.slice(4)), resp)
		return true
	return false


## Animação de transformação: três ondas roxas e douradas e uma coluna de faíscas.
func _animacao() -> void:
	var par := p.get_parent()
	CombatText.add(p.global_position + Vector2(0, -150), "GAME MASTER", Color(0.85, 0.6, 1.0), true)
	for i in 3:
		var cor := Color(0.65, 0.4, 1.0) if i % 2 == 0 else Color(1.0, 0.85, 0.4)
		get_tree().create_timer(0.25 * i).timeout.connect(func():
			if p != null and is_instance_valid(p):
				SpellFx.ring(par, p.global_position, 2.0 + 1.2 * i, cor, 0.7)
				SpellFx.burst(par, p.global_position + Vector2(0, -50), 40, 220.0, 0.9, 0.09, Color(1, 0.95, 0.7), cor, 60.0))


func _transformar() -> void:
	# guarda tudo que vai mudar, para restaurar exatamente depois
	_mask_orig = p.collision_mask
	_orig = {"nome": p.display_name, "level": p.level, "skills": p.skills.duplicate(true), "xp": p.xp, "mago": p.mago_real,
		"imortal": p.immortal_t, "real": p._real.duplicate(true), "invis": p.invis}
	if p._real.is_empty():
		p._real = {"xp": p.xp, "skills": p.skills.duplicate(true)}
	p._real["mago_real"] = p.mago_real  # o arquivo guarda o valor verdadeiro
	p.level = NIVEL
	for k in p.skills:
		p.skills[k] = [NIVEL, 0.0]
	p.mago_real = true
	_desloc_orig = WorldTime.deslocamento
	p.display_name = "GM"
	p._recalc()
	p.hp = p.max_hp
	p.mp = p.max_mp
	set_process_unhandled_input(true)
	_animacao()
	Registro.add("aviso", "Game Master ativado. F2 abre o painel; /gm off desliga.")


func desativar() -> void:
	if p == null or not is_instance_valid(p):
		return
	definir_invisivel(false)
	definir_velocidade(1.0)
	definir_noclip(false)
	definir_dano_infinito(false)
	definir_paralisar(false, false)
	remover_criaturas(true)
	if p.voando:
		p.cast_spell("prim:voar")
	tempo("normal")
	apoc = {}
	remover_aliadas()
	devolver_npcs()
	vel_tempo = 1.0
	WorldTime.deslocamento = _desloc_orig
	if Weather.inst != null:
		Weather.inst.natural()
	p.display_name = str(_orig.get("nome", p.display_name))
	p.level = int(_orig.get("level", 1))
	p.skills = (_orig.get("skills", p.skills) as Dictionary).duplicate(true)
	p.xp = int(_orig.get("xp", p.xp))
	p.mago_real = bool(_orig.get("mago", false))
	p.immortal_t = float(_orig.get("imortal", 0.0))
	p.invis = bool(_orig.get("invis", false))
	p._real = (_orig.get("real", {}) as Dictionary).duplicate(true)
	p._recalc()
	p.hp = minf(p.hp, p.max_hp)
	p.mp = minf(p.mp, p.max_mp)
	SpellFx.ring(p.get_parent(), p.global_position, 2.5, Color(0.7, 0.45, 1.0), 0.6)
	CombatText.add(p.global_position + Vector2(0, -150), "Game Master desativado", Color(0.8, 0.7, 1.0), true)
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
	if inst == self:
		inst = null
	queue_free()


func _physics_process(_delta: float) -> void:
	if p == null or not is_instance_valid(p):
		return
	# vida e mana infinitas, imunidade a dano, morte, venenos e efeitos negativos
	p.immortal_t = maxf(p.immortal_t, 5.0)
	p.hp = p.max_hp
	p.mp = p.max_mp
	p.debuffs.clear()
	p.dead = false
	_reconhecer(_delta)
	_tick_seguidores(_delta)
	_tick_dps()
	if paralisar_criaturas:
		for m in get_tree().get_nodes_in_group("monsters"):
			if is_instance_valid(m):
				m.set_physics_process(false)
	if paralisar_npcs:
		for n in get_tree().get_nodes_in_group("npc_corpos"):
			if is_instance_valid(n):
				n.set_physics_process(false)


func _process(delta: float) -> void:
	_t += delta
	if vel_tempo != 1.0:
		WorldTime.deslocamento += delta * (vel_tempo - 1.0)
	_tick_apocalipse(delta)
	_atualizar_diag(delta)
	queue_redraw()


## Aura exclusiva do GM: anel violeta e dourado girando ao redor do personagem (desenhado no mundo).
func _draw() -> void:
	draw_set_transform(Vector2(0, -6), 0.0, Vector2(1, 0.5))
	for k in 2:
		var r := 34.0 + 8.0 * k + 3.0 * sin(_t * 2.0 + k)
		var cor := Color(0.65, 0.4, 1.0, 0.55) if k == 0 else Color(1.0, 0.85, 0.4, 0.5)
		draw_arc(Vector2.ZERO, r, _t * (1.2 if k == 0 else -0.9), _t * (1.2 if k == 0 else -0.9) + TAU * 0.78, 40, cor, 2.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 6:
		var a := _t * 1.4 + i * TAU / 6.0
		draw_circle(Vector2(cos(a) * 26.0, -30.0 + sin(a * 1.7) * 24.0), 1.8, Color(1.0, 0.9, 0.6, 0.85))
	if diag_hitboxes:
		for m in get_tree().get_nodes_in_group("monsters"):
			if is_instance_valid(m) and not m.dead and Rules.gdist(p.global_position, m.global_position) < 25.0:
				draw_arc(m.global_position - p.global_position, 14.0, 0.0, TAU, 20, Color(1, 0.4, 0.3, 0.9), 1.2)
		draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 20, Color(0.4, 1, 0.5, 0.9), 1.2)
	if diag_rotas:
		for n in get_tree().get_nodes_in_group("npc_corpos"):
			if not is_instance_valid(n) or Rules.gdist(p.global_position, n.global_position) > 22.0:
				continue
			var de: Vector2 = n.global_position - p.global_position
			var rota: Array = n.waypoints
			for i in rota.size():  # a ronda fixa, em círculo
				var a: Vector2 = rota[i] - p.global_position
				draw_line(a, rota[(i + 1) % rota.size()] - p.global_position, Color(0.4, 0.9, 1.0, 0.55), 1.2)
				draw_circle(a, 2.5, Color(0.4, 0.9, 1.0, 0.9))
			var ant := de
			for q in n._caminho:  # o caminho que está seguindo agora
				draw_line(ant, q - p.global_position, Color(1.0, 0.8, 0.3, 0.9), 1.4)
				ant = q - p.global_position
	if diag_alcance or diag_ia:
		var fonte := ThemeDB.fallback_font
		for m in get_tree().get_nodes_in_group("monsters"):
			if not is_instance_valid(m) or m.dead or Rules.gdist(p.global_position, m.global_position) > 18.0:
				continue
			var q3: Vector2 = m.global_position - p.global_position
			if diag_alcance:
				_circulo_chao(m.global_position, float(m.info.get("aggro", 0.0)), Color(1.0, 0.85, 0.3, 0.45))  # percebe
				_circulo_chao(m.global_position, float(m.info.get("range", 1.0)), Color(1.0, 0.3, 0.25, 0.8))  # ataca
			if diag_ia:
				var alvo = m.foe
				var estado := "parada"
				if alvo != null and is_instance_valid(alvo):
					draw_line(q3, alvo.global_position - p.global_position, Color(1.0, 0.5, 0.9, 0.7), 1.0)
					estado = "alvo: %s" % str(alvo.get("display_name"))
				draw_line(q3, m.home - p.global_position, Color(0.5, 0.8, 1.0, 0.35), 1.0)  # para onde volta
				draw_string(fonte, q3 + Vector2(-20, 12), "%s · vida %d%%" % [estado, int(100.0 * m.hp / maxf(1.0, m.max_hp))], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.85, 1.0))
	if visao:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
		draw_arc(Vector2.ZERO, RAIO_NPC * 64.0 * 0.7, 0.0, TAU, 60, Color(0.5, 0.9, 1.0, 0.35), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# visão de GM: marca criaturas e NPCs num raio de 40 tiles, com nome e nível
		var f := ThemeDB.fallback_font
		for m in get_tree().get_nodes_in_group("monsters"):
			if is_instance_valid(m) and not m.dead and Rules.gdist(p.global_position, m.global_position) < 40.0:
				var q: Vector2 = m.global_position - p.global_position
				draw_circle(q, 4.0, Color(1, 0.3, 0.25, 0.9))
				draw_string(f, q + Vector2(6, -2), "%s Nv%d" % [str(m.display_name), int(m.level)], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.7, 0.65))
		for n in get_tree().get_nodes_in_group("npc_corpos"):
			if is_instance_valid(n) and Rules.gdist(p.global_position, n.global_position) < 40.0:
				var q2: Vector2 = n.global_position - p.global_position
				draw_circle(q2, 3.0, Color(0.5, 0.9, 1.0, 0.9))
				draw_string(f, q2 + Vector2(5, -2), str(n.display_name), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.7, 0.95, 1.0))


func _alternar_painel() -> void:
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
		_painel = null
		return
	_painel = GmPanel.new()
	_painel.gm = self
	get_tree().root.add_child(_painel)


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_F2:
		_alternar_painel()
		get_viewport().set_input_as_handled()
