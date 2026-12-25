## Parte 1 de 2 de game_master.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Node2D

## Game Master: ativação pelo chat, transformação em GM e restauração do personagem.
## Quem manda é a chave de GM (gm_rede.gd): o servidor oficial confere quem é da equipe e cada ordem. O código do chat só liga
## e desliga o modo para quem tem a chave. Nada do GM é salvo no personagem: o arquivo continua com o progresso real.
## O que é digitado aqui não é enviado ao chat (ninguém vê).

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
const LOCAIS := [["Praça da cidade", Vector2(283, 342)], ["Campo de testes", WorldMap.CAMPO_MEIO], ["Castelo", Vector2(238, 316)], ["Guilda (dentro)", Vector2(261, 325)], ["Templo (dentro)", Vector2(275, 325)], ["Fazendas", Vector2(264, 385)], ["Porto", Vector2(303, 292)], ["Vila dos Slimes", Vector2(330, 363)], ["Selva", Vector2(312, 392)], ["Colinas dos Ogros", Vector2(200, 438)], ["Fortaleza do Lorde", Vector2(421, 277)], ["Pântano", Vector2(104, 350)], ["Caldeira", Vector2(430, 203)], ["Vendaval", Vector2(531, 326)]]
const FAV := "user://gm_favoritos.json"


## Criaturas invocadas pelo GM (só existem neste jogo: o servidor de monstros é de quem hospeda o mundo).
var criaturas: Array = []
var _seq := 0


## Reconhecimento divino: NPCs que veem o GM param, se curvam e falam; criaturas hostis fogem.
const FALAS := ["O DEUS SUPREMO DA DESTRUIÇÃO ESTÁ ENTRE NÓS!", "É ELE! O SER QUE ESTÁ ACIMA DE TODOS OS ELEMENTOS!", "GM! NOSSO SENHOR! NOSSA ÚNICA SALVAÇÃO!",
	"ABAIXEM-SE! O DEUS SUPREMO CHEGOU!", "PERDOE-ME, SENHOR! NÃO SOU DIGNO DE SUA PRESENÇA!", "O CRIADOR DESTE MUNDO CAMINHA ENTRE OS MORTAIS!"]
const RAIO_NPC := 11.0
const COOLDOWN_NPC := 45000
var _rec_t := 0.0


## Velocidade do relógio do mundo (1 = normal, 0 = parado). Vale só neste jogo.
var vel_tempo := 1.0
var _desloc_orig := 0.0

## APOCALIPSE em andamento: onda que se abre a partir de onde o GM a lançou (vazio = nenhuma).
var apoc := {}
const APOC_VEL := 14.0  # tiles por segundo

## NPCs que o GM tirou da rotina (para devolver depois).
var _npcs_mudados: Array = []

## Laboratório e diagnóstico.
var diag_rotas := false
var diag_alcance := false
var diag_ia := false
var diag_fps := false
var diag_coords := false
var diag_hitboxes := false
var _diag: CanvasLayer
var _diag_lbl: Label
var _diag_t := 0.0
var dps := {}


## Sandbox: registro das alterações feitas pelo GM e pontos de restauração do personagem.
var historico: Array = []
var pontos: Dictionary = {}


## Moderação: tudo é decidido pelo servidor (Cloudflare Worker). O token de administrador NÃO fica no jogo:
## é digitado com /gm token <valor> e só vive na memória desta sessão.
static var token := ""


const Registro := preload("res://scripts/game/registro.gd")
const GmRede := preload("res://scripts/gm/gm_rede.gd")


## No servidor, os monstros são dele: a ordem vai para lá e vale para todos. false = não estou no servidor, faz aqui mesmo.
func no_servidor(o: Dictionary) -> bool:
	var r := NetSync.inst
	if r == null or not NetSync.is_puppet() or r.gm == null or r.gm.papel == "":
		return false
	r.gm.ordem(o)
	_reg("ordem ao servidor: %s" % str(o.op))
	return true


const Primordiais := preload("res://scripts/game/primordiais.gd")


func _reg(txt: String) -> void:
	historico.append("%s  %s" % [Time.get_time_string_from_system(), txt])
	if historico.size() > 200:
		historico.pop_front()


const Aliado := preload("res://scripts/gm/aliado.gd")
const MortoVivo := preload("res://scripts/game/morto_vivo.gd")
const Ceifador := preload("res://scripts/game/ceifador.gd")
const ReiAbismo := preload("res://scripts/game/rei_abismo.gd")
const ItemNoChao := preload("res://scripts/world/item_no_chao.gd")
const MAX_ALIADAS := 8
var aliadas: Array = []
var ceifador: Node2D
var rei: Node2D
var _subindo := 0  # sombras ainda saindo da cova: já ocupam vaga


## Invoca monstros que lutam ao lado do jogador. Devolve quantos vieram.
func invocar_aliada(tipo: String, qtd: int) -> int:
	aliadas = aliadas.filter(func(a): return is_instance_valid(a) and not a.dead)
	var n := 0
	for i in clampi(qtd, 1, MAX_ALIADAS):
		if aliadas.size() >= MAX_ALIADAS:
			break
		var a = Aliado.criar(p, tipo)
		if a == null:
			break
		a.position = p.global_position + Vector2.from_angle(TAU * (aliadas.size() / float(MAX_ALIADAS))) * 80.0
		p.get_parent().add_child(a)
		aliadas.append(a)
		n += 1
	if n > 0:
		_reg("invocou %d aliada(s): %s" % [n, tipo])
	return n


## Levantar os Mortos (Necromancer, em teste): o morto mais perto volta como sombra; sem morto por perto,
## usa a criatura escolhida na lista. Devolve quantos começaram a subir.
func levantar_mortos(tipo: String, qtd: int) -> int:
	aliadas = aliadas.filter(func(a): return is_instance_valid(a) and not a.dead)
	var vagas := mini(clampi(qtd, 1, MAX_ALIADAS), MAX_ALIADAS - aliadas.size() - _subindo)
	var guardar := func(a):
		_subindo = maxi(0, _subindo - 1)
		if a != null:
			aliadas.append(a)
	var mortos: Array = p.get_tree().get_nodes_in_group("monsters").filter(func(m): return MortoVivo.pode(p, m, 8.0))
	mortos.sort_custom(func(a, b): return p.global_position.distance_squared_to(a.global_position) < p.global_position.distance_squared_to(b.global_position))
	var n := 0
	for m in mortos:
		if n < vagas and MortoVivo.levantar(p, m, guardar):
			n += 1
	while n < vagas and tipo != "":
		var onde := p.global_position + Vector2.from_angle(TAU * n / float(vagas) + 0.4) * Vector2(190.0, 110.0)
		if not MortoVivo.levantar_tipo(p, tipo, onde, "SE", guardar):
			break
		n += 1
	_subindo += n
	if n > 0:
		_reg("levantou %d morto(s)" % n)
	return n


## Ceifador (Necromancer, em teste): um só por vez. Chamar de novo com ele vivo muda o nível da magia e o cura.
func invocar_ceifador(nivel: int) -> void:
	if is_instance_valid(ceifador) and not ceifador.dead:
		ceifador.nivel_magia = clampi(nivel, 1, Ceifador.NIVEL_MAX)
		ceifador._recalc()
		ceifador.heal(ceifador.max_hp)
		return
	ceifador = Ceifador.criar(p, nivel)
	if ceifador == null:
		return
	ceifador.position = p.global_position + Vector2(-60, 30)
	p.get_parent().add_child(ceifador)
	_reg("invocou o Ceifador (magia nível %d)" % nivel)


## Rei do Abismo (Necromancer, em teste): um só por vez, como o Ceifador.
func invocar_rei(nivel: int) -> void:
	if is_instance_valid(rei) and not rei.dead:
		rei.nivel_magia = clampi(nivel, 1, ReiAbismo.NIVEL_MAX)
		rei._recalc()
		rei.heal(rei.max_hp)
		return
	rei = ReiAbismo.criar(p, nivel)
	if rei == null:
		return
	rei.position = p.global_position + Vector2(110, 40)
	if Actor.walkable.is_valid() and not Actor.walkable.call(rei.position):
		rei.position = p.global_position
	p.get_parent().add_child(rei)
	_reg("invocou o Rei do Abismo (magia nível %d)" % nivel)


func remover_aliadas() -> int:
	var n := 0
	if is_instance_valid(rei):
		rei.queue_free()
		n += 1
	if is_instance_valid(ceifador):
		ceifador.queue_free()
		n += 1
	for a in aliadas:
		if is_instance_valid(a):
			a.queue_free()
			n += 1
	aliadas.clear()
	return n


## Deixa um item (ou material) no chão, ao lado do personagem.
func largar_item(id: String, qtd := 1, eh_material := false) -> bool:
	var n = ItemNoChao.criar(id, qtd, eh_material)
	if n == null:
		return false
	var lugar := p.global_position + Vector2(randf_range(60.0, 100.0), randf_range(20.0, 55.0))
	if Actor.walkable.is_valid() and not Actor.walkable.call(lugar):
		lugar = p.global_position
	n.position = lugar
	p.get_parent().add_child(n)
	_reg("largou no chão: %s" % id)
	return true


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


func _reconhecer(delta: float) -> void:
	_rec_t -= delta
	if _rec_t > 0.0:
		return
	_rec_t = 0.6
	var agora := Time.get_ticks_msec()
	var chamados := 0
	for n in get_tree().get_nodes_in_group("npc_corpos"):
		if not is_instance_valid(n) or n.has_meta("gm_rotina"):
			continue  # quem está sob ordem do GM não para para se curvar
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
			m.impor("assustar", 0.8, 0.0, p.global_position)


func npc_trazer(n: Node) -> void:
	n.global_position = p.global_position + Vector2(60, 30)


func npc_congelar(n: Node, b: bool) -> void:
	n.set_physics_process(not b)
	n.set_meta("gm_congelado", b)


func npc_falar(n: Node, texto: String) -> void:
	n.fala = texto
	n.fala_ate = Time.get_ticks_msec() + 7000


## Muda o que o NPC faz: "seguir" (anda atrás do GM), "parado" (fica onde está) ou "rotina".
func npc_modo(n: Npc, modo: String) -> void:
	if not n.has_meta("gm_rotina"):
		n.set_meta("gm_rotina", [n.waypoints.duplicate(), n.idle_facing])
		_npcs_mudados.append(n)
	n.parar_caminho()
	n.set_meta("gm_segue", modo == "seguir")
	n.set_physics_process(true)
	match modo:
		"seguir":
			n.waypoints = []
		"parado":
			n.waypoints = []
			n.idle_facing = n.facing
		_:
			var antes: Array = n.get_meta("gm_rotina")
			n.waypoints = antes[0]
			n.idle_facing = antes[1]
			n._wp = 0
			n.remove_meta("gm_rotina")
			_npcs_mudados.erase(n)
	_reg("NPC %s: %s" % [str(n.display_name), modo])


## Esquece que o NPC já viu o GM e apaga o balão de fala: ele reage de novo.
func npc_reiniciar_falas(n: Node) -> void:
	for m in ["gm_visto", "gm_chamado"]:
		if n.has_meta(m):
			n.remove_meta(m)
	n.fala = ""
	n.fala_ate = 0


func devolver_npcs() -> void:
	for n in _npcs_mudados.duplicate():
		if is_instance_valid(n):
			npc_modo(n, "rotina")
	_npcs_mudados.clear()


var _segue_t := 0.0


func _tick_seguidores(delta: float) -> void:
	_segue_t -= delta
	if _segue_t > 0.0:
		return
	_segue_t = 0.5
	var i := 0
	for n in _npcs_mudados:
		if is_instance_valid(n) and n.get_meta("gm_segue", false):
			i += 1
			var perto: Vector2 = p.global_position + Vector2(-45.0 * i, 30.0 if i % 2 else -10.0)
			if n.global_position.distance_to(perto) > 55.0:
				n.ir_por([perto])


## As últimas linhas de erro do registro do jogo (só existe no computador; no navegador fica no console).
func erros_recentes(quantos := 12) -> Array:
	var out: Array = []
	var f := FileAccess.open("user://logs/godot.log", FileAccess.READ)
	if f == null:
		return out
	f.seek(maxi(0, f.get_length() - 200000))
	for linha in f.get_buffer(200000).get_string_from_utf8().split("\n", false):
		if linha.begins_with("ERROR") or linha.begins_with("SCRIPT ERROR"):
			out.append(linha.strip_edges())
	return out.slice(maxi(0, out.size() - quantos))


## Controle do mundo (só o que o jogo já tem: hora do dia, respawn e limpeza de criaturas).
func hora_fase(f: float) -> void:
	_reg("hora do dia: fase %.2f" % f)
	DayNight.force = clampf(f, 0.0, 0.999)


func forcar_respawn() -> int:
	if no_servidor({"op": "renascer"}):
		return 0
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
			# na cidade o golpe de quem está em lugar seguro não fere: o GM limpa sem autor
			m.take_damage(99999999, null if Rules.is_safe(p.global_position) else p)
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
	if criaturas != paralisar_criaturas:
		no_servidor({"op": "paralisar", "v": criaturas})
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


func definir_vel_tempo(x: float) -> void:
	vel_tempo = clampf(x, 0.0, 200.0)
	if vel_tempo != 1.0:
		DayNight.force = -1.0  # hora fixada (Dia/Noite) não andaria
	_reg("velocidade do tempo x%d" % int(vel_tempo))


## Força um clima (Weather.E) ou volta ao natural (-1).
func clima(e: int) -> bool:
	if Weather.inst == null:
		return false
	if e < 0:
		Weather.inst.natural()
	else:
		Weather.inst.forcar(e)
	_reg("clima: %s" % ("natural" if e < 0 else str(Weather.NOMES[e])))
	return true


## Cada criatura é ferida uma vez, quando a frente da onda passa por ela.
func apocalipse(raio: float, dano: int) -> bool:
	if not apoc.is_empty():
		return false
	apoc = {"centro": p.global_position, "raio": maxf(3.0, raio), "dano": maxi(1, dano), "t": 0.0, "anel": 0.0, "feridas": {}}
	_reg("APOCALIPSE: raio %d, dano %d" % [int(raio), dano])
	CombatText.add(p.global_position + Vector2(0, -170), "APOCALIPSE", Color(1.0, 0.35, 0.15), true)
	return true


func cancelar_apocalipse() -> bool:
	if apoc.is_empty():
		return false
	apoc = {}
	_reg("APOCALIPSE cancelado")
	return true


func _tick_apocalipse(delta: float) -> void:
	if apoc.is_empty():
		return
	apoc["t"] = float(apoc.t) + delta
	var raio: float = apoc.raio
	var frente := minf(float(apoc.t) * APOC_VEL, raio)
	var centro: Vector2 = apoc.centro
	var par := p.get_parent()
	apoc["anel"] = float(apoc.anel) - delta
	if float(apoc.anel) <= 0.0:
		apoc["anel"] = 0.1
		SpellFx.ring(par, centro, frente, Color(1.0, 0.42, 0.1), 0.45)
		var g0 := Iso.to_grid(centro)
		for i in 5:
			var q := Iso.to_screen(g0 + Vector2.from_angle(randf() * TAU) * frente)
			SpellFx.burst(par, q + Vector2(0, -20), 14, 190.0, 0.6, 0.12, Color(1, 0.85, 0.35), Color(0.9, 0.15, 0.05), 140.0)
	var feridas: Dictionary = apoc.feridas
	for m in get_tree().get_nodes_in_group("monsters"):
		if is_instance_valid(m) and not m.dead and not feridas.has(m.get_instance_id()) and Rules.gdist(centro, m.global_position) <= frente:
			feridas[m.get_instance_id()] = true
			# na cidade o golpe de quem está em lugar seguro não fere: vai sem autor
			m.take_damage(int(apoc.dano), null if Rules.is_safe(p.global_position) else p)
	if frente >= raio:
		apoc = {}


## Tira um item (ou uma pilha de material) da mochila.
func remover_item(id: String, eh_material: bool) -> bool:
	if eh_material:
		if not p.loot.has(id):
			return false
		p.loot.erase(id)
	else:
		if not p.bag.has(id):
			return false
		p.bag.erase(id)
	_reg("item removido: %s" % id)
	return true


## Círculo no chão, em tiles, desenhado em coordenadas deste nó (para o diagnóstico).
func _circulo_chao(centro: Vector2, tiles: float, cor: Color) -> void:
	var g := Iso.to_grid(centro)
	var pts := PackedVector2Array()
	for k in 33:
		pts.append(Iso.to_screen(g + Vector2.from_angle(TAU * k / 32.0) * tiles) - p.global_position)
	draw_polyline(pts, cor, 1.0)


static func ativo() -> bool:
	return inst != null and is_instance_valid(inst)
