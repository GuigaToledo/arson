## Parte 2 de 4 de monster.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/game/monster_p1.gd"


func configure(t: String, at: Vector2, is_elite := false, cap := 999, nivel := 0) -> Monster:
	mtype = t
	info = TYPES[t]
	if nivel > 0 and not info.get("dummy", false):
		info = em_nivel(info, nivel)
	boss = bool(info.get("chefe", false))
	elite = is_elite and not boss and not info.get("dummy", false)
	if elite:
		info = info.duplicate(true)
		info["name"] = str(info.name) + " Elite"
		info["hp"] = float(info.hp) * Ajustes.geral("elite_vida")
		info["atk"] = float(info.atk) * Ajustes.geral("elite_dano")
		info["def"] = float(info.def) + 2.0
		info["xp"] = int(float(info.xp) * Ajustes.geral("elite_xp"))
		info["gold"] = [int(info.gold[0]) * 3, int(info.gold[1]) * 3 + 2]
		info["scale"] = float(info.scale) * 1.2
		info["aggro"] = float(info.aggro) + 1.0
		info["speed"] = float(info.speed) * 1.08
		info["nivel"] = int(info.get("nivel", 1)) + 3
	# perto da vila os monstros são mais fracos: nível limitado pela distância
	var l0 := int(info.get("nivel", 1))
	if l0 > cap and not info.get("dummy", false) and not info.get("sem_teto", false):
		if not elite:
			info = info.duplicate(true)
		var l1 := maxi(1, cap)
		info["nivel"] = l1
		info["hp"] = float(info.hp) * Rules.mon_hp(l1) / Rules.mon_hp(l0)
		info["atk"] = float(info.atk) * Rules.mon_atk(l1) / Rules.mon_atk(l0)
		info["xp"] = int(round(float(info.xp) * Rules.mon_xp(l1) / Rules.mon_xp(l0)))
		info["def"] = float(info.def) * float(l1) / float(l0)
		var gk := Rules.mon_xp(l1) / Rules.mon_xp(l0)
		info["gold"] = [int(float(info.gold[0]) * gk), maxi(1, int(float(info.gold[1]) * gk))]
	# multiplicadores gerais do editor
	var kv := Ajustes.geral("vida_monstros")
	var ka := Ajustes.geral("dano_monstros")
	var kx := Ajustes.geral("xp")
	var ko := Ajustes.geral("ouro")
	if not info.get("dummy", false) and (kv != 1.0 or ka != 1.0 or kx != 1.0 or ko != 1.0):
		info = info.duplicate(true)
		info["hp"] = float(info.hp) * kv
		info["atk"] = float(info.atk) * ka
		info["xp"] = int(round(float(info.xp) * kx))
		info["gold"] = [int(round(float(info.gold[0]) * ko)), int(round(float(info.gold[1]) * ko))]
	vida_mult = 1.0
	if int(info.get("nivel", 1)) >= 250 and not info.get("dummy", false):
		# monstros das ilhas (nível 250+): normais, elites e chefes têm vida multiplicada
		vida_mult = Ajustes.geral("mult_vida_ilha_chefe" if boss else ("mult_vida_ilha_elite" if elite else "mult_vida_ilha"))
		info = info.duplicate(true)
		info["hp"] = float(info.hp) * vida_mult
	_ilha = int(info.get("nivel", 1)) >= 250 and not info.get("dummy", false)
	if _ilha:
		info = info.duplicate(true)
		info["speed"] = maxf(float(info.speed), 120.0)  # andar do jogador
	level = int(info.get("nivel", 1))
	display_name = info.name
	body_colors = info.colors
	# corpo renderizado em 3D (ferramentas/sprites3d), ex.: o dragão
	body_path = str(info.get("sprite", ""))
	if body_path.ends_with("/dragao/sprites.json"):
		body_colors = body_colors.duplicate()  # o voo mexe na sombra deste dragão, não na de todos
	# corpo renderizado já traz armas e roupas no desenho: nada de itens por cima
	start_items = info.items if body_path == "" else []
	corpo_depois = body_path.ends_with(".json")
	max_hp = info.hp
	hp = max_hp
	home = at
	position = at
	# caverna: o chão e as pedras seguram quem anda; quem voa não sente (3x), os de quatro patas ganham 2x e as aranhas (oito patas) 4x
	if str(info.get("regiao", "")) == "Caverna Uivante":
		var corpo := str(info.get("body", "humano"))
		_vel_cave = 3.0 if corpo == "morcego" else (4.0 if corpo == "aranha" else (2.0 if corpo == "quadrupede" else 1.0))
		info["speed"] = float(info.speed) * _vel_cave
	walk_speed = info.speed
	run_speed = _chase_speed(float(info.speed))
	_wander_t = randf() * 3.0
	return self


func categoria() -> String:
	if lider:
		return "minichefe"
	if elite:
		return "elite"
	return str(info.get("categoria", "comum"))


static func categorias() -> Dictionary:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/categorias.json"))
	return raw if raw is Dictionary else {}


## Líder de acampamento: o mesmo bicho, maior, mais forte e com nome próprio. Chamar depois de configure.
func virar_lider(nome: String) -> void:
	info = info.duplicate(true)
	info["name"] = nome
	info["hp"] = float(info.hp) * 3.2
	info["atk"] = float(info.atk) * 1.35
	info["def"] = float(info.def) + 2.0
	info["xp"] = int(float(info.xp) * 4.0)
	info["gold"] = [int(info.gold[0]) * 4, int(info.gold[1]) * 4 + 3]
	info["scale"] = float(info.scale) * 1.28
	info["aggro"] = float(info.aggro) + 1.0
	lider = true
	display_name = nome
	max_hp = info.hp
	hp = max_hp
	boss = false


## Reserva de um chefe: nasce morta e invisível. Só acorda quando o chefe chama.
func preparar_reserva() -> void:
	reserva = true
	reserva_ativa = false
	boss = false
	dead = true
	hp = 0.0


func _make_visual() -> CharacterVisual:
	var b := str(info.get("body", "humano"))
	if b in CREATURES and body_path == "":
		var v := CreatureVisual.new()
		v.body = b
		v.variant = str(info.get("variant", ""))
		return v
	return CharacterVisual.new()


func play_action(a: String, duration: float) -> void:
	# o dragão precisa de tempo para abrir e recolher as asas
	if drag != null and a in ["attack", "punch", "kick", "cast"]:
		duration = maxf(duration, 0.8)
	super(a, duration)


## Quem pode ser ferido (golpes em área pegam as invocações também).
func _valid_foe(p) -> bool:
	return p != null and is_instance_valid(p) and not p.dead and not Rules.is_safe(p.global_position) and not p.get("invis")


## Quem pode ser escolhido como alvo: os chefes ignoram as invocações e miram nos jogadores.
func _valid_alvo(p) -> bool:
	if boss and p != null and is_instance_valid(p) and p.is_in_group("summons"):
		return false
	return _valid_foe(p)


## Jogador mais próximo (o meu e, no anfitrião, os dos amigos).
func _player() -> Node2D:
	var best: Node2D = null
	var bd := 1e9
	for p in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players") + get_tree().get_nodes_in_group("summons"):
		if not _valid_alvo(p):
			continue
		var d := Rules.gdist(global_position, p.global_position)
		if d < bd:
			bd = d
			best = p
	return best


## Até onde o monstro enxerga uma invocação quando não há tela (servidor).
const VER_ISCA := 11.0
## Com uma invocação como alvo ele persegue até aqui antes de desistir.
const SEGUE_ISCA := 16.0
## Quantos monstros as invocações puxam ao mesmo tempo só por serem vistas (a caverna inteira
## vindo de uma vez matava o jogo no celular).
const MAX_ISCADOS := 10
static var _iscados := 0
static var _iscados_t := -1000


## Há vaga para mais um monstro vir atrás de uma invocação? (conta no máximo 2 vezes por segundo)
func _cabe_isca() -> bool:
	var agora := Time.get_ticks_msec()
	if agora - _iscados_t > 500:
		_iscados_t = agora
		_iscados = 0
		for m in get_tree().get_nodes_in_group("monsters"):
			var alvo = m.foe
			if alvo != null and is_instance_valid(alvo) and alvo.is_in_group("summons"):
				_iscados += 1
	return _iscados < MAX_ISCADOS


## Os dois estão aparecendo na tela?
func _na_tela_com(p: Node2D) -> bool:
	var tela: Rect2 = CharacterVisual.view_rect
	return tela.size.x > 0.0 and tela.has_point(global_position) and tela.has_point(p.global_position)


## Quem o monstro, ainda sem alvo, resolve atacar: o mais perto entre os que ele enxerga.
## Jogadores dentro do alcance `ver`; invocações assim que aparecem na tela junto com ele,
## para elas servirem de isca e puxarem os bichos.
func _quem_vejo(ver: float) -> Node2D:
	var best: Node2D = null
	var bd := 1e9
	for p in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players") + get_tree().get_nodes_in_group("summons"):
		if not _valid_alvo(p):
			continue
		var d := Rules.gdist(global_position, p.global_position)
		var ve := d < ver
		if not ve and ver > 0.0 and p.is_in_group("summons") and (drag == null or drag.estado != "sono"):
			var tem_tela := CharacterVisual.view_rect.size.x > 0.0
			ve = (_na_tela_com(p) if tem_tela else d < VER_ISCA) and _cabe_isca()
		if ve and d < bd:
			bd = d
			best = p
	if best != null and best.is_in_group("summons"):
		_iscados += 1
	return best


func grande() -> bool:
	return float(info.get("scale", 1.0)) >= GRANDE and not info.has("proj") and not info.get("dummy", false)


func _empurrar(tgt) -> void:
	if dead or not grande() or not _valid_foe(tgt) or not tgt.has_method("empurrar"):
		return
	var longe: Vector2 = tgt.global_position - global_position
	if longe.length() < 1.0:
		longe = Vector2(0, 1)
	tgt.empurrar(longe.normalized() * EMPURRAO_BASE * clampf(float(info.scale) / GRANDE, 1.0, 1.5), 0.3)


func _contar_empurrao(tgt) -> void:
	if not grande():
		return
	_golpes_perto += 1
	if _golpes_perto % 3 == 0:
		_empurrar(tgt)


func _hit(tgt, mult := 1.0, sk: Dictionary = {}) -> void:
	if dead or not _valid_foe(tgt):
		return
	if sk.is_empty() and randf() < 0.12:
		CombatText.add(tgt.global_position + Vector2(0, -80), "errou", Color(0.75, 0.75, 0.75))
		return
	var bonus := 1.25 if _buff_t > 0.0 else 1.0
	if info.get("dummy", false):
		# boneco de treino: sempre 5% da vida máxima de quem ele acerta
		var mh = tgt.get("max_hp")
		tgt.take_damage(maxi(1, int(round(float(mh if mh != null else 100.0) * 0.05))), display_name)
		return
	var bruto := Rules.roll(float(info.atk) * mult * bonus * (0.6 if fraco_t > 0.0 else 1.0))
	bruto = maxi(1, int(round(float(bruto) * Rules.nivel_dano_recebido(level, level_of(tgt)))))
	if tgt is Player or tgt is RemotePlayer:
		tgt.take_damage(bruto, display_name, level)
	else:
		tgt.take_damage(bruto, display_name)
	var ef: Dictionary = sk.get("efeito", {}) if not sk.is_empty() else info.get("efeito_ataque", {})
	if not ef.is_empty() and tgt.has_method("apply_debuff") and randf() < float(ef.get("chance", 1.0)):
		tgt.apply_debuff(str(ef.tipo), float(ef.get("dur", 3.0)), float(ef.get("poder", 0.0)), display_name)


## O que o monstro atira no ataque normal à distância.
func _shot_kind() -> String:
	var t := mtype
	if t.contains("arqueiro"):
		return "flecha"
	if t.contains("lanceiro"):
		return "lanca"
	if t.contains("korvo") or t == "bandido":
		return "faca"
	if t.contains("aranha") or t.contains("aracn"):
		return "teia"
	if t.contains("slime"):
		return "gosma"
	if t.contains("necro") or t.contains("lich") or t.contains("fantasma"):
		return "trevas"
	var el := str(info.get("el", ""))
	return el if el != "" else "trevas"


func _attack() -> void:
	if info.has("proj"):
		play_action("attack", 0.4)
	elif not info.get("dummy", false):
		play_action("punch" if randf() < 0.6 else "kick", 0.45)
	var tgt := foe
	if info.get("dummy", false):
		# o boneco revida em todos ao mesmo tempo (você e as invocações), 1% da vida total de cada um
		for t2 in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players"):
			if not _valid_foe(t2) or Rules.gdist(global_position, t2.global_position) > 8.0:
				continue
			var mh := float(t2.get("max_hp")) if t2.get("max_hp") != null else 100.0 + 10.0 * (int(t2.get("level")) - 1)
			var dmg := maxi(1, int(ceil(mh * 0.01)))
			SpellArt.projectile(get_parent(), global_position, t2, "lasca", false, ["lasca"], func(): if _valid_foe(t2): t2.take_damage(dmg, display_name), 520.0)
		return
	if info.has("proj"):
		SpellArt.projectile(get_parent(), global_position, tgt, _shot_kind(), false, [], func(): _hit(tgt), 380.0)
	else:
		_hit(tgt)
		_contar_empurrao(tgt)


func _hurt_ally() -> Monster:
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.dead or m.info.get("dummy", false) or Rules.gdist(global_position, m.global_position) > 6.0:
			continue
		if m.hp < m.max_hp * 0.7:
			return m
	return null


## Dreno: fio de vida saindo do alvo e entrando no monstro (gotas correndo pela corrente).
func _drain_fx(tgt: Node2D, col: Color) -> void:
	var me := self
	SpellArt.fx(get_parent(), Vector2.ZERO, 0.7, func(n, k: float):
		if not is_instance_valid(tgt) or not is_instance_valid(me):
			return
		var p0: Vector2 = tgt.global_position + Vector2(0, -40)
		var p1: Vector2 = me.global_position + Vector2(0, -40)
		var nrm := (p1 - p0).orthogonal().normalized()
		var lp := PackedVector2Array()
		for i in 14:
			var f := i / 13.0
			lp.append(p0.lerp(p1, f) + nrm * sin(f * PI * 3.0 + n.t * 14.0) * 8.0 * sin(f * PI))
		ElemArt.ribbon(n, lp, 4.0, 2.0, Color(col, 0.35 * (1.0 - k)))
		ElemArt.ribbon(n, lp, 1.5, 0.8, Color(col.lightened(0.4), 0.8 * (1.0 - k)))
		for i in 6:
			var f := fmod(n.t * 1.8 + i / 6.0, 1.0)
			var q: Vector2 = lp[int(f * 13.0)]
			ElemArt.drop(n, q, (p1 - p0).normalized() * 300.0, 2.5, Color(col.lightened(0.2), 1.0 - k)))


## Urro/uivo: ar tremendo saindo da boca, poeira levantando, olhos acendendo.
func _roar_fx(col: Color) -> void:
	var sc := float(info.scale)
	var at := global_position + Vector2(0, -60 * sc)
	SpellArt.fx(get_parent(), at, 0.8, func(n, k: float):
		for i in 5:
			var f := fmod(k * 1.6 + i * 0.2, 1.0)
			var r := (14.0 + f * 70.0) * sc
			ElemArt.arc(n, Vector2.ZERO, r, -0.9, 0.9, 16, Color(1, 1, 1, 0.35 * (1.0 - f)), 2.0)
			ElemArt.arc(n, Vector2.ZERO, r, PI - 0.9, PI + 0.9, 16, Color(1, 1, 1, 0.35 * (1.0 - f)), 2.0)
		ElemArt.star(n, Vector2(-5, 2) * sc, 4.0 * sc * (1.0 - k), Color(col, 1.0 - k))
		ElemArt.star(n, Vector2(5, 2) * sc, 4.0 * sc * (1.0 - k), Color(col, 1.0 - k)))
	SpellArt.cloud(get_parent(), global_position, 40.0 * sc, Color(0.55, 0.47, 0.38, 0.35), 6, 1.0)


## Tema visual da habilidade pelo nome/descrição (e elemento do monstro): fogo, gelo, raio,
## terra, trevas, gosma, teia, vento (urros), faca/flecha/lança (arremessos).
func _theme(s: Dictionary) -> String:
	var t := (str(s.get("nome", "")) + " " + str(s.get("desc", ""))).to_lower()
	for pair in [["chama|fogo|brasa|incandesc|flamej|magma|lava", "fogo"], ["gel|neve|congel|frio", "gelo"], ["raio|elétric|trov", "raio"],
			["teia|seda", "teia"], ["veneno|picada|ácido", "gosma"], ["gosma|geleia", "gosma"], ["morte|crânio|sombr|profan|necr|maldi|alma", "trevas"],
			["uivo|grito|rugido|fúria", "vento"], ["faca", "faca"], ["flecha", "flecha"], ["lança", "lanca"],
			["pedra|rocha|terra|terremoto|pisão|esmag|tremor|rúnic|pedregulho", "terra"], ["água|maré", "agua"]]:
		for w in str(pair[0]).split("|"):
			if t.contains(w):
				return str(pair[1])
	var el := str(info.get("el", ""))
	return el if el != "" else "terra"


func _land(s: Dictionary, col: Color) -> void:
	if dead:
		return
	SpellArt.impact(get_parent(), global_position, "terra", float(info.scale) > 1.4)
	if boss:
		BossMagia.explodir(get_parent(), global_position, 1.6, mtype)
	SpellArt.cloud(get_parent(), global_position, 34.0 * float(info.scale), Color(0.55, 0.47, 0.38, 0.4), 6, 0.9)
	if foe != null and _valid_foe(foe) and Rules.gdist(global_position, foe.global_position) <= 1.6:
		_hit(foe, float(s.get("poder", 1.5)), s)
		_empurrar(foe)


func _foes_near(at: Vector2, r: float) -> Array:
	var out := []
	for p in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players") + get_tree().get_nodes_in_group("summons"):
		if _valid_foe(p) and Rules.gdist(at, p.global_position) <= r:
			out.append(p)
	return out


## Explosão/onda da habilidade com a cara do tema (sem anel no chão).
func _burst(at: Vector2, r_tiles: float, th: String) -> void:
	var par := get_parent()
	if boss and BossMagia.tem(mtype):  # chefe: cada um com o seu desenho
		BossMagia.explodir(par, at, r_tiles, mtype)
		if r_tiles >= 1.5:
			SpellArt.shake(par, 4.0, 0.3)
		return
	match th:
		"gosma":
			SpellArt.splash(par, at, int(8 + r_tiles * 4), 60.0 * r_tiles, Color(0.45, 0.9, 0.35, 0.9), 12.0)
			SpellArt.cloud(par, at, 30.0 * r_tiles, Color(0.5, 0.85, 0.35, 0.3), 5, 1.0)
		"teia":
			SpellArt.fxn(par, at, 1.4, func(n, k: float):
				var a := 1.0 - maxf(0.0, k - 0.7) / 0.3
				for i in 10:
					var ang := TAU * i / 10.0
					n.draw_line(Vector2.ZERO, Vector2(cos(ang), sin(ang) * 0.5) * 70.0 * r_tiles * minf(1.0, k * 4.0), Color(0.95, 0.95, 0.9, 0.7 * a), 1.2)
				for j in 4:
					ElemArt.arc(n, Vector2.ZERO, 16.0 * (j + 1) * r_tiles * minf(1.0, k * 4.0), 0, TAU, 20, Color(0.95, 0.95, 0.9, 0.5 * a), 1.0))
		"trevas":
			SpellArt.cloud(par, at, 40.0 * r_tiles, Color(0.25, 0.06, 0.32, 0.55), 9, 1.2, 30.0)
			SpellArt.fx(par, at, 0.9, func(n, k: float):
				for i in 8:
					var ang := TAU * i / 8.0 + k * 2.0
					ElemArt.ribbon(n, PackedVector2Array([Vector2.ZERO + Vector2(0, -10), Vector2(cos(ang), sin(ang) * 0.5) * 60.0 * r_tiles * k + Vector2(0, -30 * k)]), 3.0, 0.5, Color(0.7, 0.35, 1.0, 0.6 * (1.0 - k)), true))
		"faca", "flecha", "lanca":
			SpellArt.impact(par, at, "terra")
		_:
			if r_tiles >= 1.5:
				SpellArt.cc(par, at, r_tiles * 0.8, th)
			else:
				SpellArt.impact(par, at, th, r_tiles >= 1.0)


func _wave(s: Dictionary, col: Color) -> void:
	if dead:
		return
	var r := float(s.get("raio", 2.0))
	_burst(global_position, r, _theme(s))
	for p in _foes_near(global_position, r):
		_hit(p, float(s.get("poder", 1.3)), s)


func _bolt_hit(tgt, s: Dictionary, col: Color) -> void:
	if dead or tgt == null or not is_instance_valid(tgt):
		return
	var area := float(s.get("area", 0.0))
	var th := _theme(s)
	if area > 0.0:
		_burst(tgt.global_position, area, th)
		for p in _foes_near(tgt.global_position, area):
			_hit(p, float(s.get("poder", 1.2)), s)
	else:
		if th not in ["fogo", "gelo", "raio", "agua", "terra", "natureza"]:
			_burst(tgt.global_position, 0.6, th)
		if boss:
			BossMagia.explodir(get_parent(), tgt.global_position, 0.8, mtype)
		_hit(tgt, float(s.get("poder", 1.2)), s)


func _do_skill(s: Dictionary) -> void:
	var col := Color.html(str(s.get("cor", "#ffd27a")))
	var tgt := foe
	var sc := float(info.scale)
	if tgt != null:
		facing = Iso.dir_from_vector(tgt.global_position - global_position)
	CombatText.add(global_position + Vector2(0, -96 * sc), str(s.get("nome", "")), col)
	match str(s.tipo):
		"salto":
			play_action("attack", 0.5)
			_busy = 0.5
			_busy = 1.0
			var to: Vector2 = tgt.global_position - global_position
			# pulo de verdade: agacha, sobe num arco e cai (no máximo ~3 tiles, dá para ver e desviar)
			var end: Vector2 = global_position + to.limit_length(maxf(0.0, to.length() - 20.0)).limit_length(190.0)
			if Actor.walkable.is_valid() and not Actor.walkable.call(end):
				end = global_position
			var y0 := visual.position.y
			var tw := create_tween()
			tw.tween_interval(0.3)
			tw.tween_property(self, "global_position", end, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.parallel().tween_method(func(k: float): visual.position.y = y0 - sin(k * PI) * 46.0, 0.0, 1.0, 0.55)
			tw.tween_callback(func(): visual.position.y = y0)
			tw.tween_callback(_land.bind(s, col))
		"onda":
			play_action("attack", 0.6)
			_busy = 0.55
			get_tree().create_timer(0.3).timeout.connect(_wave.bind(s, col))
		"disparo":
			play_action("attack", 0.45)
			_busy = 0.35
			var th := _theme(s)
			var pel := th if th != "vento" else "terra"
			if Prim.silenciado(get_parent(), global_position, tgt, col):
				return
			SpellArt.projectile(get_parent(), global_position, tgt, pel, float(s.get("tamanho", 1.0)) > 1.5, [pel], _bolt_hit.bind(tgt, s, col), float(s.get("vel", 360.0)))
		"dreno":
			play_action("attack", 0.5)
			_busy = 0.45
			_drain_fx(tgt, col)
			if boss:
				BossMagia.explodir(get_parent(), tgt.global_position, 0.7, mtype)
			_hit(tgt, float(s.get("poder", 1.0)), s)
			var heal := float(info.atk) * float(s.get("poder", 1.0)) * 0.7
			hp = minf(max_hp, hp + heal)
			if boss:
				BossPhases.atualizar(self)
			CombatText.add(global_position + Vector2(0, -80 * sc), "+%d" % int(heal), Color(0.4, 1, 0.4))
		"cura":
			var al := _hurt_ally()
			play_action("cast", 0.6)
			_busy = 0.5
			if al != null:
				var n := al.max_hp * float(s.get("poder", 0.25)) / al.vida_mult
				al.hp = minf(al.max_hp, al.hp + n)
				if al.boss:
					BossPhases.atualizar(al)
				SpellArt.light(get_parent(), "heal", al.global_position)
				CombatText.add(al.global_position + Vector2(0, -80), "+%d" % int(n), Color(0.4, 1, 0.4))
		"uivo":
			play_action("cast", 0.7)
			_busy = 0.6
			_roar_fx(col)
			if boss:
				BossMagia.explodir(get_parent(), global_position, 1.2 * float(info.scale), mtype)
			for m in get_tree().get_nodes_in_group("monsters"):
				if not m.dead and m.mtype == mtype and Rules.gdist(global_position, m.global_position) <= 7.0:
					m._buff_t = float(s.get("dur", 8.0))
