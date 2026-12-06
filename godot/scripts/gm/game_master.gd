class_name GameMaster
extends Node2D
## Game Master (etapa 1): ativação secreta pelo chat, transformação em GM e restauração do personagem.
## IMPORTANTE (limite conhecido): o jogo ainda não tem contas nem servidor com autoridade; por isso a
## "autorização" aqui é só o comando secreto no cliente. Banimentos e permissões reais dependem do servidor
## (etapas 8 e 9 do plano). Nada do GM é salvo no personagem: o arquivo continua com o progresso real.
## O comando secreto não é enviado ao chat (ninguém vê).

const SENHA := "guigamestredojogo"
const NIVEL := 1000

static var inst: GameMaster

var p: Player
var _orig := {}
var _painel: CanvasLayer
var _t := 0.0
## Poderes (cada um liga e desliga). Nada é permanente: desativar o GM desfaz tudo.
var invisivel := false
var voo := false
var noclip := false
var dano_infinito := false
var paralisar_criaturas := false
var paralisar_npcs := false
var visao := false
var vel_mult := 1.0
var pos_anterior := Vector2.INF
var _mask_orig := 1
var _layer_orig := 1
const LOCAIS := [["Vila inicial", Vector2(27, 26)], ["Casas da vila", Vector2(22, 22)], ["Floresta da ilha", Vector2(12, 36)],
	["Cidade murada", Vector2(28, 80)], ["Castelo", Vector2(28, 127)], ["Guilda (dentro)", Vector2(14, 101)], ["Templo (dentro)", Vector2(35, 100)],
	["Campos de Brumavale", Vector2(82, 30)], ["Cemitério Esquecido", Vector2(86, 12)], ["Caverna Uivante", Vector2(116, 22)],
	["Selva Rubra", Vector2(96, 84)], ["Acampamento Orc", Vector2(124, 77)], ["Lava dos Ciclopes", Vector2(104, 100)]]
const FAV := "user://gm_favoritos.json"


## Cria um item do catálogo real na mochila (ignora o limite de espaço) e, se pedido, equipa.
func criar_item(id: String, equipar: bool) -> bool:
	_reg("item criado: %s%s" % [id, " (equipado)" if equipar else ""])
	var it := ItemDB.get_item(id)
	if it == null:
		return false
	if not p.bag.has(id) and not p.give_item(id, true):
		return false
	if equipar:
		p.equipment.equip(it)
		p.bag.erase(id)
	return true


## Criaturas invocadas pelo GM (só existem neste jogo: o servidor de monstros é de quem hospeda o mundo).
var criaturas: Array = []
var _seq := 0


func invocar(tipo: String, qtd: int, nivel: int, vida: float, dano_x: float, vel_x: float, comportamento: String, dist: float) -> Array:
	_reg("invocou %d x %s (nível %d, %s)" % [qtd, tipo, nivel, comportamento])
	var feitas: Array = []
	if not Monster.TYPES.has(tipo):
		return feitas
	var g0 := Iso.to_grid(p.global_position)
	for i in clampi(qtd, 1, 50):
		var gp := g0 + Vector2.from_angle(TAU * float(i) / maxf(1.0, float(qtd)) + randf() * 0.6) * maxf(1.5, dist) + Vector2(0.01, 0.01)
		var m := Monster.new().configure(tipo, Iso.to_screen(gp), false, 999, nivel)
		m.info = m.info.duplicate(true)
		if vida > 0.0:
			m.max_hp = vida
			m.vida_mult = 1.0
			m.hp = vida
		m.info["atk"] = float(m.info.atk) * dano_x
		if vel_x != 1.0:
			m.info["speed"] = float(m.info.speed) * vel_x
			m.walk_speed = float(m.info.speed)
			m.run_speed = m._chase_speed(m.walk_speed)
		match comportamento:
			"passiva":
				m.info["aggro"] = 0.0
				m.info["atk"] = 0.0
			"neutra":
				m.info["aggro"] = 0.0
		m.gm_unico = true
		_seq += 1
		m.name = "GM_Criatura_%d" % _seq
		m.idx = 900000 + _seq
		p.get_parent().add_child(m)
		criaturas.append(m)
		feitas.append(m)
		SpellFx.ring(p.get_parent(), m.global_position, 1.2, Color(0.7, 0.45, 1.0), 0.4)
	return feitas


func remover_criaturas(todas: bool) -> int:
	var n := 0
	var viva: Array = criaturas.filter(func(m): return is_instance_valid(m))
	if not todas:
		viva.sort_custom(func(a, b): return Rules.gdist(p.global_position, a.global_position) < Rules.gdist(p.global_position, b.global_position))
		viva = viva.slice(0, 1)
	for m in viva:
		m.queue_free()
		criaturas.erase(m)
		n += 1
	return n


## Reconhecimento divino: NPCs que veem o GM param, se curvam e falam; criaturas hostis fogem.
const FALAS := ["O DEUS SUPREMO DA DESTRUIÇÃO ESTÁ ENTRE NÓS!", "É ELE! O SER QUE ESTÁ ACIMA DE TODOS OS ELEMENTOS!", "GM! NOSSO SENHOR! NOSSA ÚNICA SALVAÇÃO!",
	"ABAIXEM-SE! O DEUS SUPREMO CHEGOU!", "PERDOE-ME, SENHOR! NÃO SOU DIGNO DE SUA PRESENÇA!", "O CRIADOR DESTE MUNDO CAMINHA ENTRE OS MORTAIS!"]
const RAIO_NPC := 11.0
const COOLDOWN_NPC := 45000
var _rec_t := 0.0


func _reconhecer(delta: float) -> void:
	_rec_t -= delta
	if _rec_t > 0.0:
		return
	_rec_t = 0.6
	var agora := Time.get_ticks_msec()
	var chamados := 0
	for n in get_tree().get_nodes_in_group("npc_corpos"):
		if not is_instance_valid(n):
			continue
		var d := Rules.gdist(p.global_position, n.global_position)
		if d <= RAIO_NPC and agora - int(n.get_meta("gm_visto", -999999)) > COOLDOWN_NPC:
			n.set_meta("gm_visto", agora)
			_reverencia(n, FALAS[randi() % FALAS.size()])
		elif d > RAIO_NPC and d < 22.0 and chamados < 1 and agora - int(n.get_meta("gm_chamado", -999999)) > COOLDOWN_NPC and n.has_method("ir_por"):
			n.set_meta("gm_chamado", agora)
			chamados += 1
			n.fala = "VENHAM VER! O GM ESTÁ AQUI!"
			n.fala_ate = agora + 5000
			n.ir_por([p.global_position + Vector2(randf_range(-90, 90), randf_range(30, 90))])
	# criaturas hostis por perto sentem medo
	for m in get_tree().get_nodes_in_group("monsters"):
		if is_instance_valid(m) and not m.dead and not m.gm_unico and Rules.gdist(p.global_position, m.global_position) < 9.0:
			m.medo_t = 0.8
			m.medo_de = p.global_position


func _reverencia(n: Node, texto: String) -> void:
	n.fala = texto
	n.fala_ate = Time.get_ticks_msec() + 7000
	n.facing = Iso.dir_from_vector(p.global_position - n.global_position)
	# interrompe a rotina, se ajoelha (sentado) ou levanta os braços (conjurar) e volta depois
	if n._corpo_sentado != null and n.visual != null:
		n.visual.set_body(n._corpo_sentado)
	elif n.has_method("play_action"):
		n.play_action("cast", 0.9)
	n.set_physics_process(false)
	get_tree().create_timer(7.0).timeout.connect(func():
		if is_instance_valid(n) and not paralisar_npcs:
			n.set_physics_process(true))


func npc_trazer(n: Node) -> void:
	n.global_position = p.global_position + Vector2(60, 30)


func npc_congelar(n: Node, b: bool) -> void:
	n.set_physics_process(not b)
	n.set_meta("gm_congelado", b)


func npc_falar(n: Node, texto: String) -> void:
	n.fala = texto
	n.fala_ate = Time.get_ticks_msec() + 7000


## Controle do mundo (só o que o jogo já tem: hora do dia, respawn e limpeza de criaturas).
func hora_fase(f: float) -> void:
	_reg("hora do dia: fase %.2f" % f)
	DayNight.force = clampf(f, 0.0, 0.999)


func forcar_respawn() -> int:
	_reg("forçou o respawn das criaturas mortas")
	var n := 0
	for m in get_tree().get_nodes_in_group("monsters"):
		if is_instance_valid(m) and m.dead and not m.gm_unico:
			m._respawn = 0.0
			n += 1
	return n


func limpar_raio(tiles: float) -> int:
	_reg("limpou criaturas num raio de %d tiles" % int(tiles))
	var n := 0
	for m in get_tree().get_nodes_in_group("monsters"):
		if is_instance_valid(m) and not m.dead and not m.gm_unico and Rules.gdist(p.global_position, m.global_position) <= tiles:
			m.take_damage(99999999, p)
			n += 1
	return n


func reiniciar_regiao(tiles: float) -> int:
	_reg("reiniciou a região (raio %d)" % int(tiles))
	var n := 0
	for m in get_tree().get_nodes_in_group("monsters"):
		if is_instance_valid(m) and not m.gm_unico and Rules.gdist(p.global_position, m.global_position) <= tiles:
			if m.dead:
				m._respawn = 0.0
			else:
				m.hp = m.max_hp
				m.global_position = m.home
				m.foe = null
			n += 1
	return n


## Laboratório e diagnóstico.
var diag_fps := false
var diag_coords := false
var diag_hitboxes := false
var _diag: CanvasLayer
var _diag_lbl: Label
var _diag_t := 0.0
var dps := {}


func ids_magias() -> Array:
	var out: Array = []
	var els := Spellbook.elements_of(p.classe)
	for e in [els[0], els[1], "luz"]:
		for t in range(1, 9):
			var id := "%s:%d" % [e, t]
			if not Spells.get_spell(id, p.classe).is_empty():
				out.append(id)
	for t in range(1, 9):
		var f := "fus:%d" % t
		if not Spells.get_spell(f, p.classe).is_empty():
			out.append(f)
	out.append_array(Primordiais.ids(p.classe))
	return out


## Executa qualquer magia ignorando custo de mana e recarga, na direção do mouse.
func executar_magia(id: String) -> void:
	_reg("executou a magia %s" % id)
	p.mp = p.max_mp
	p.cds.clear()
	p.cast_spell(id, p.get_global_mouse_position())


func definir_diag() -> void:
	if _diag == null:
		_diag = CanvasLayer.new()
		_diag.layer = 25
		_diag_lbl = Label.new()
		_diag_lbl.position = Vector2(10, 110)
		_diag_lbl.add_theme_font_size_override("font_size", 12)
		_diag_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		_diag_lbl.add_theme_constant_override("outline_size", 4)
		_diag.add_child(_diag_lbl)
		add_child(_diag)
	_diag.visible = diag_fps or diag_coords


func _atualizar_diag(delta: float) -> void:
	_diag_t -= delta
	if _diag_t > 0.0 or _diag == null or not _diag.visible:
		return
	_diag_t = 0.3
	var txt := ""
	if diag_fps:
		txt += "FPS %d · nós %d · criaturas %d\n" % [Engine.get_frames_per_second(), get_tree().get_node_count(), get_tree().get_nodes_in_group("monsters").size()]
	if diag_coords:
		var g := Iso.to_grid(p.global_position)
		txt += "posição (%.1f, %.1f) · região %s\n" % [g.x, g.y, str(p.get_parent().nome_regiao(p.global_position)) if p.get_parent().has_method("nome_regiao") else "?"]
	_diag_lbl.text = txt


## Medidor de DPS: cria um boneco de treino com vida enorme e mede o dano que ele recebe por 10 s.
func iniciar_dps() -> bool:
	for m in get_tree().get_nodes_in_group("monsters"):
		if is_instance_valid(m) and m.has_meta("gm_dps"):
			m.queue_free()
	var feitas := invocar("boneco", 1, 0, 1.0e12, 0.0, 1.0, "passiva", 4.0)
	if feitas.is_empty():
		return false
	var m: Monster = feitas[0]
	m.set_meta("gm_dps", true)
	m.gm_unico = false
	dps = {"alvo": m, "hp0": m.hp, "t0": Time.get_ticks_msec(), "fim": 0.0, "resultado": -1.0}
	return true


func _tick_dps() -> void:
	if dps.is_empty() or float(dps.resultado) >= 0.0:
		return
	var m = dps.alvo
	if not is_instance_valid(m):
		dps = {}
		return
	var seg := float(Time.get_ticks_msec() - int(dps.t0)) / 1000.0
	if seg >= 10.0:
		dps["resultado"] = (float(dps.hp0) - m.hp) / seg
		m.hp = m.max_hp


## Sandbox: registro das alterações feitas pelo GM e pontos de restauração do personagem.
var historico: Array = []
var pontos: Dictionary = {}


func _reg(txt: String) -> void:
	historico.append("%s  %s" % [Time.get_time_string_from_system(), txt])
	if historico.size() > 200:
		historico.pop_front()


## Guarda posição, vida, mochila, saque, ouro e equipamento num ponto de restauração.
func criar_ponto(nome: String) -> void:
	pontos[nome] = {"pos": p.global_position, "hp": p.hp, "mp": p.mp, "bag": p.bag.duplicate(), "loot": p.loot.duplicate(true), "ouro": p.gold,
		"equip": p.equipment.to_ids().duplicate(true), "hora": DayNight.force}
	_reg("ponto de restauração: %s" % nome)


func restaurar_ponto(nome: String) -> bool:
	if not pontos.has(nome):
		return false
	var d: Dictionary = pontos[nome]
	p.global_position = d.pos
	p.reset_physics_interpolation()
	p.bag = (d.bag as Array).duplicate()
	p.loot = (d.loot as Dictionary).duplicate(true)
	p.gold = int(d.ouro)
	p.equipment.load_ids(d.equip)
	DayNight.force = float(d.hora)
	remover_criaturas(true)
	_reg("restaurou o ponto: %s" % nome)
	return true


func definir_invisivel(b: bool) -> void:
	_reg("invisibilidade %s" % ("ligada" if b else "desligada"))
	invisivel = b
	p.invis = b


func definir_velocidade(m: float) -> void:
	_reg("velocidade x%.1f" % m)
	vel_mult = clampf(m, 1.0, 10.0)
	p.gm_vel = vel_mult
	p._recalc()


func definir_voo(b: bool) -> void:
	if b == p.voando:
		voo = b
		return
	p.cds.erase("prim:voar")
	p.cast_spell("prim:voar")
	voo = p.voando


func definir_noclip(b: bool) -> void:
	_reg("no clip %s" % ("ligado" if b else "desligado"))
	noclip = b
	# só o corpo deste personagem deixa de colidir; as colisões do mapa não são alteradas
	p.collision_mask = 0 if b else _mask_orig


func definir_dano_infinito(b: bool) -> void:
	_reg("dano infinito %s" % ("ligado" if b else "desligado"))
	dano_infinito = b
	p.gm_dano = 1000000.0 if b else 1.0


func definir_paralisar(criaturas: bool, npcs: bool) -> void:
	paralisar_criaturas = criaturas
	paralisar_npcs = npcs
	if not criaturas:
		for m in get_tree().get_nodes_in_group("monsters"):
			if is_instance_valid(m) and not m.has_meta("dormindo"):
				m.set_physics_process(true)
	if not npcs:
		for n in get_tree().get_nodes_in_group("npc_corpos"):
			if is_instance_valid(n) and not n.has_meta("dormindo"):
				n.set_physics_process(true)


## Teleporta para uma posição do mapa (em tiles). Guarda a posição de antes para "voltar".
func teleportar(tile: Vector2) -> bool:
	_reg("teleporte para (%d, %d)" % [int(tile.x), int(tile.y)])
	var destino := Iso.to_screen(tile)
	if not noclip and not voo and Actor.walkable.is_valid() and not Actor.walkable.call(destino):
		var achou := false
		for r in range(1, 8):
			for a in 12:
				var q := Iso.to_screen(tile + Vector2.from_angle(TAU * a / 12.0) * r)
				if Actor.walkable.call(q):
					destino = q
					achou = true
					break
			if achou:
				break
	pos_anterior = p.global_position
	p.global_position = destino
	p.reset_physics_interpolation()
	if p.camera:
		p.camera.reset_smoothing()
	SpellFx.ring(p.get_parent(), destino, 1.8, Color(0.7, 0.45, 1.0), 0.5)
	return true


func voltar_posicao() -> bool:
	if pos_anterior == Vector2.INF:
		return false
	var agora := p.global_position
	p.global_position = pos_anterior
	pos_anterior = agora
	p.reset_physics_interpolation()
	if p.camera:
		p.camera.reset_smoothing()
	return true


func favoritos() -> Array:
	var f = JSON.parse_string(FileAccess.get_file_as_string(FAV)) if FileAccess.file_exists(FAV) else []
	return f if f is Array else []


func salvar_favorito(nome: String) -> void:
	var f := favoritos()
	var g := Iso.to_grid(p.global_position)
	f.append({"nome": nome if nome != "" else "Ponto %d" % (f.size() + 1), "x": snappedf(g.x, 0.1), "y": snappedf(g.y, 0.1)})
	var arq := FileAccess.open(FAV, FileAccess.WRITE)
	if arq:
		arq.store_string(JSON.stringify(f))


func tempo(modo: String) -> void:
	match modo:
		"dia": DayNight.force = 0.3
		"noite": DayNight.force = 0.85
		_: DayNight.force = -1.0


static func ativo() -> bool:
	return inst != null and is_instance_valid(inst)


## Texto digitado no chat. Devolve true se era um comando do GM (então NÃO vai para o chat).
static func tentar(texto: String, jogador: Player) -> bool:
	var t := texto.strip_edges()
	if t == SENHA:
		# o mesmo código liga e desliga o modo GM
		if ativo():
			inst.desativar()
		else:
			ativar(jogador)
		return true
	if ativo() and (t == "/gm off" or t == "/gm desligar"):
		inst.desativar()
		return true
	if ativo() and t.begins_with("/gm "):
		return inst._comando(t)
	return false


static func ativar(jogador: Player) -> void:
	if ativo() or jogador == null:
		return
	var g := GameMaster.new()
	g.p = jogador
	g.name = "GameMaster"
	jogador.add_child(g)
	inst = g
	g._transformar()


## Moderação: tudo é decidido pelo servidor (Cloudflare Worker). O token de administrador NÃO fica no jogo:
## é digitado com /gm token <valor> e só vive na memória desta sessão.
static var token := ""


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


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_F2:
		_alternar_painel()
		get_viewport().set_input_as_handled()


func _alternar_painel() -> void:
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
		_painel = null
		return
	_painel = GmPanel.new()
	_painel.gm = self
	get_tree().root.add_child(_painel)


const Registro := preload("res://scripts/game/registro.gd")
const Primordiais := preload("res://scripts/game/primordiais.gd")
