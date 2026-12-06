class_name Monster
extends Actor
## Monstro: vaga perto de onde nasceu, persegue o jogador que chega perto,
## ataca (corpo a corpo ou à distância), morre, dá experiência e renasce.
## Arte provisória (mesmo boneco em camadas dos personagens).

const BossPhases := preload("res://scripts/game/boss_phases.gd")
const Dragao := preload("res://scripts/game/dragao.gd")
const Golpes := preload("res://scripts/game/boss_golpes.gd")
## Golpe próprio do chefe: apresentação feita e tempo até o próximo.
var golpe_estado := {}
## Dragões: sono, asas, voo rasante (scripts/game/dragao.gd). Nulo nos outros monstros.
var drag = null

## Tipos de monstro: lidos de data/monstros.json (a wiki do site usa o mesmo arquivo).
static var TYPES := _load_types()


static func _load_types() -> Dictionary:
	var txt := FileAccess.get_file_as_string("res://data/monstros.json")
	var raw = JSON.parse_string(txt)
	if not raw is Dictionary:
		push_error("monstros.json inválido")
		return {}
	for k in raw:
		var m: Dictionary = raw[k]
		if m.has("colors"):
			var c: Dictionary = m.colors
			for ck in c:
				if c[ck] is String and str(c[ck]).begins_with("#"):
					c[ck] = Color.html(c[ck])
		if m.has("proj") and m.proj is String:
			m.proj = Color.html(m.proj)
		if not m.has("items"):
			m.items = []
	return raw

var mtype := ""
## Número fixo do monstro (igual em todos os jogadores: o mapa espalha sempre igual).
var idx := -1
var _rpos := Vector2.ZERO
## Última notícia nova do anfitrião sobre este monstro (convidado).
var _rseen := -100000
var _rquadro := -1
## Acampamentos: tempo fixo até renascer (0 = o normal).
var respawn_fixo := 0.0
var info: Dictionary = {}
var hp := 1.0
var max_hp := 1.0
## Multiplicador de vida (comum, Elite/líder ou chefe). Curas, regeneração e magias que tiram
## percentual da vida dividem por ele, para não crescerem junto.
var vida_mult := 1.0
var home := Vector2.ZERO
var _far := false
var foe: Node2D = null
var dead := false
var hurt_t := 0.0
var _respawn := 0.0
var _atk_cd := 0.0
var _scan := 0.0
var _wander := Vector2.ZERO
var _wander_t := 0.0
var _col: CollisionShape2D
## Habilidades (data/monstros.json): tempo de recarga de cada uma, ação em andamento e bônus de grito/uivo.
var _scd := {}
var _busy := 0.0
var _buff_t := 0.0
## Tempo restante da animação de morte (só corpos em sprite).
var _death_t := 0.0
var _death_tw: Tween


## Elite: versão mais forte de qualquer monstro comum (aura dourada, mais vida, dano e saque).
var elite := false
var boss := false
## Fase do chefe (1 a 3). Líder de acampamento, elite e boneco não usam isto.
var fase := 1
var _fase_cd := 0.0
var _fase_vista := 1
var _ajudantes_chamados := false
## Reservas criadas no início (escondidas). O índice delas é o mesmo em todo jogo.
var reservas: Array = []
var reserva := false
var reserva_ativa := false
## Nível do monstro (data/monstros.json "nivel"; elite +3).
var level := 1


## Nível de quem bate/apanha (jogador, amigo, ou o dono da invocação).
static func level_of(n) -> int:
	if n == null or not is_instance_valid(n):
		return 1
	if n.get("owner_p") != null and is_instance_valid(n.owner_p):
		return int(n.owner_p.get("level")) if n.owner_p.get("level") != null else 1
	return int(n.get("level")) if n.get("level") != null else 1


## Acha o tipo pelo nome mostrado (o saque e as tarefas chegam pelo nome, inclusive pela rede).
static var _by_name := {}


static func lookup(nome: String) -> Dictionary:
	if _by_name.is_empty():
		for k in TYPES:
			_by_name[str(TYPES[k].name)] = k
	var el := nome.ends_with(" Elite")
	var base := nome.trim_suffix(" Elite")
	if not _by_name.has(base):
		return {}
	return {"t": _by_name[base], "elite": el}


## O mesmo bicho num nível diferente do original (áreas do continente). Mantém o jeito dele
## (mais duro, mais forte ou mais frágil que a média), dentro de limites.
static func em_nivel(base: Dictionary, nivel: int) -> Dictionary:
	var d := base.duplicate(true)
	var l0 := float(maxi(1, int(base.get("nivel", 1))))
	var l1 := float(nivel)
	var chefe := bool(base.get("chefe", false))
	d["nivel"] = nivel
	d["hp"] = Rules.mon_hp(l1) * clampf(float(base.hp) / Rules.mon_hp(l0), 0.7, 9.0 if chefe else 2.2)
	d["atk"] = Rules.zona_atk(l1) * clampf(float(base.atk) / Rules.mon_atk(l0), 0.75, 1.5 if chefe else 1.3)
	d["xp"] = int(round(Rules.zona_xp(l1) * clampf(float(base.xp) / Rules.mon_xp(l0), 0.8, 12.0 if chefe else 2.2)))
	d["def"] = l1 * clampf(float(base.def) / l0, 0.08, 0.28)
	var k := pow(l1 / l0, 1.2)
	d["gold"] = [int(float(base.gold[0]) * k), maxi(1, int(float(base.gold[1]) * k))]
	return d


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
	if not info.get("dummy", false):
		vida_mult = Ajustes.geral("mult_vida_chefe" if boss else ("mult_vida_elite" if elite else "mult_vida_comum"))
		info = info.duplicate(true)
		info["hp"] = float(info.hp) * vida_mult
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


## Categoria de balanceamento (data/categorias.json): "elite" e "minichefe" são papéis desta instância;
## as outras vêm do tipo (campo "categoria" em monstros.json).
var lider := false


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
	# líder conta como Elite no multiplicador de vida
	var vm := maxf(vida_mult, Ajustes.geral("mult_vida_elite"))
	info["hp"] = float(info.hp) * 3.2 * vm / vida_mult
	vida_mult = vm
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


const CREATURES := ["slime", "quadrupede", "morcego", "aranha", "fantasma", "cobra"]


func _make_visual() -> CharacterVisual:
	var b := str(info.get("body", "humano"))
	if b in CREATURES and body_path == "":
		var v := CreatureVisual.new()
		v.body = b
		v.variant = str(info.get("variant", ""))
		return v
	return CharacterVisual.new()


func _ready() -> void:
	# já nasce ao lado de alguém: carrega o corpo na hora
	for p in get_tree().get_nodes_in_group("player"):
		if Rules.gdist(position, p.global_position) < 24.0:
			corpo_depois = false
	super()
	add_to_group("monsters")
	for i in info.get("habilidades", []).size():
		_scd[i] = randf() * float(info.habilidades[i].get("cd", 6.0)) * 0.6
	visual.scale = Vector2.ONE * float(info.scale)
	if elite or boss:
		var au := RankAura.new()
		au.boss = boss
		au.r = 34.0 * float(info.scale)
		add_child(au)
		move_child(au, 0)
		GlowProps.cull(au, Rect2(-au.r * 1.4, -au.r, au.r * 2.8, au.r * 2.0))
	for c in get_children():
		if c is CollisionShape2D:
			_col = c
	if reserva and not reserva_ativa:
		visible = false
		dead = true
		if _col:
			_col.disabled = true
	if not reserva and Dragao.eh_dragao(self):
		drag = Dragao.new()
		drag.iniciar(self)


func play_action(a: String, duration: float) -> void:
	# o dragão precisa de tempo para abrir e recolher as asas
	if drag != null and a in ["attack", "punch", "kick", "cast"]:
		duration = maxf(duration, 0.8)
	super(a, duration)


## Jogador mais próximo (o meu e, no anfitrião, os dos amigos).
func _player() -> Node2D:
	var best: Node2D = null
	var bd := 1e9
	for p in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players") + get_tree().get_nodes_in_group("summons"):
		if not _valid_foe(p):
			continue
		var d := Rules.gdist(global_position, p.global_position)
		if d < bd:
			bd = d
			best = p
	return best


## Velocidade correndo atrás de alguém: os de 4 patas (e morcegos) são mais rápidos, mas
## ninguém alcança o jogador correndo (210); andando (120) só os rápidos alcançam.
var _vel_cave := 1.0
## Criada pelo Game Master: não renasce; some alguns segundos depois de morrer.
var gm_unico := false


func _chase_speed(ws: float) -> float:
	var four := ["quadrupede", "morcego"].has(str(info.get("body", "humano")))
	return minf(ws * (1.3 if four else 1.15), (175.0 if four else 135.0) * _vel_cave)


func _valid_foe(p) -> bool:
	return p != null and is_instance_valid(p) and not p.dead and not Rules.is_safe(p.global_position) and not p.get("invis")


## Tempo acumulado de quando o monstro fora da tela pulou quadros.
var _pulado := 0.0
var _ciclo := 0


func _physics_process(delta: float) -> void:
	var t0 := Prof.t()
	# fora da tela só vale pensar de 3 em 3 quadros (com o tempo somado): lutas grandes pesam menos
	var tela: Rect2 = CharacterVisual.view_rect
	if tela.size.x > 0.0 and not dead and foe != null and not boss and not tela.grow(240.0).has_point(global_position):
		_ciclo += 1
		_pulado += delta
		if _ciclo % 3 != 0:
			Prof.add("monstros", t0)
			return
		delta = _pulado
		_pulado = 0.0
	_physics_inner(delta)
	Prof.add("monstros", t0)


## Game Master por perto: a criatura hostil foge (medo curto, renovado pelo GM enquanto ele estiver perto).
var medo_t := 0.0
var medo_de := Vector2.ZERO


func _physics_inner(delta: float) -> void:
	if medo_t > 0.0 and not dead:
		medo_t -= delta
		foe = null
		move(global_position - medo_de, true, delta)
		return
	if dead and _death_t > 0.0 and not reserva:
		# corpo em sprite: toca a queda até o último quadro (depois fica parado nele)
		_death_t -= delta
		visual.tick(delta, facing, "death", 0.0)
	if fantoche():
		_puppet(delta)
		return
	if dead:
		# ajudante não renasce sozinho: só quando o chefe chama de novo
		if reserva:
			return
		_respawn -= delta
		if _respawn <= 0.0:
			_revive()
		return
	if boss:
		BossPhases.tick(self, delta)
		Golpes.tick(self, delta)
	_scan -= delta
	# dormindo longe de todos: só confere de vez em quando se alguém chegou perto
	if _far and not info.get("dummy", false) and foe == null and hurt_t <= 0.0 and _dot_t <= 0.0 and _st_t <= 0.0 and not (drag != null and drag.voando()):
		if drag != null and drag.estado == "chao":
			drag.adormecer(self)
		if _scan > 0.0:
			return
		_scan = 0.6 + randf() * 0.3
		var p0 := _player()
		_far = p0 == null or Rules.gdist(global_position, p0.global_position) > 24.0
		if _far:
			return
	_atk_cd -= delta
	if hurt_t > 0.0:
		hurt_t -= delta
		visual.modulate = Color(1, 0.45, 0.4).lerp(Color.WHITE, 1.0 - hurt_t / 0.25)
	_tint(delta)
	if info.get("dummy", false):
		global_position = home  # nada empurra o boneco
	var preso := _tick_status(delta)
	if drag != null and drag.voando() and not dead:
		drag.voo(self, delta)  # no ar nada segura: a passada segue até o pouso
		return
	if preso:
		return
	for k in _scd:
		_scd[k] -= delta
	_buff_t -= delta
	if info.has("regen") and hp < max_hp:
		hp = minf(max_hp, hp + max_hp * float(info.regen) * delta / vida_mult)
	if _busy > 0.0:
		_busy -= delta
		visual.tick(delta, facing, anim, 0.0)
		return
	if foe != null and (not _valid_foe(foe) or Rules.gdist(global_position, foe.global_position) > maxf(12.0, float(info.aggro) * 1.3 + 3.0)):
		foe = null
	if _scan <= 0.0:
		_scan = 0.4
		var p := _player()
		_far = p == null or Rules.gdist(global_position, p.global_position) > 24.0
		if foe == null:
			var ver := float(info.aggro) * 1.3  # pedido: mira no jogador 30% mais longe
			if drag != null and drag.estado == "sono":
				ver = minf(ver, Dragao.ACORDA)  # dormindo, só nota quem chega perto
			if _valid_foe(p) and Rules.gdist(global_position, p.global_position) < ver:
				foe = p
		elif p != null and p != foe and not info.get("dummy", false):
			# sempre vira para quem estiver mais perto (jogador, amigo ou invocação)
			if Rules.gdist(global_position, p.global_position) + 0.25 < Rules.gdist(global_position, foe.global_position):
				foe = p
	if drag != null and drag.descanso(self, delta):
		return
	if foe == null and _far and not info.get("dummy", false):
		return  # longe de todos: dorme (mapa grande, muitos monstros)
	var d := Vector2.ZERO
	var running := false
	if foe != null:
		var dist := Rules.gdist(global_position, foe.global_position)
		var reach := float(info.range) + 0.45
		if info.get("dummy", false):
			reach = 8.0
			if dist > 9.0:
				foe = null
				return
		if not info.get("dummy", false) and _root_t <= 0.0 and _skill(dist):
			pass
		elif _root_t > 0.0 and dist > reach:
			pass  # preso nas raízes: não anda, só ataca se alcançar
		elif dist <= reach and (float(info.range) <= 2.0 or Rules.has_sight(global_position, foe.global_position)):
			facing = Iso.dir_from_vector(foe.global_position - global_position)
			if _atk_cd <= 0.0:
				_atk_cd = float(info.aspd) * (BossPhases.mult_golpe(fase) if boss else 1.0)
				_attack()
			if float(info.range) > 2.0 and dist < 1.8:
				d = global_position - foe.global_position
		else:
			d = foe.global_position - global_position
			running = true
	else:
		_wander_t -= delta
		if Rules.gdist(global_position, home) > 8.0:
			d = home - global_position
		else:
			if _wander_t <= 0.0:
				_wander_t = randf_range(2.0, 5.0)
				_wander = Vector2.ZERO if randf() < 0.4 else home + Iso.to_screen(Vector2(randf_range(-3, 3), randf_range(-3, 3)))
			if _wander != Vector2.ZERO:
				var to := _wander - global_position
				if to.length() < 6.0:
					_wander = Vector2.ZERO
				else:
					d = to
	if _root_t > 0.0:
		d = Vector2.ZERO
	var ws := walk_speed
	var extra := BossPhases.mult_andar(fase) if boss and fase >= 2 else 1.0
	if _buff_t > 0.0:
		extra *= 1.3
	if extra != 1.0:
		walk_speed *= extra
		run_speed = _chase_speed(walk_speed)
	if caos_t > 0.0:
		if caos_modo == 1:
			d = Vector2.from_angle(randf() * TAU) * (d.length() + 1.0)  # distorção: anda sem rumo
		elif caos_modo == 2:
			d = -d  # direção invertida
	move(d, running, delta)
	walk_speed = ws
	run_speed = _chase_speed(ws)
	if foe != null and d == Vector2.ZERO:
		facing = Iso.dir_from_vector(foe.global_position - global_position)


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


## Monstros grandes de corpo a corpo empurram, como a invocação: a cada terceiro golpe.
const GRANDE := 1.5
## O mesmo afastamento da invocação (260 do vento x 30%); os maiores um pouco mais.
const EMPURRAO_BASE := 78.0
var _golpes_perto := 0


func grande() -> bool:
	return float(info.get("scale", 1.0)) >= GRANDE and not info.has("proj") and not info.get("dummy", false)


func _contar_empurrao(tgt) -> void:
	if not grande():
		return
	_golpes_perto += 1
	if _golpes_perto % 3 == 0:
		_empurrar(tgt)


func _empurrar(tgt) -> void:
	if dead or not grande() or not _valid_foe(tgt) or not tgt.has_method("empurrar"):
		return
	var longe: Vector2 = tgt.global_position - global_position
	if longe.length() < 1.0:
		longe = Vector2(0, 1)
	tgt.empurrar(longe.normalized() * EMPURRAO_BASE * clampf(float(info.scale) / GRANDE, 1.0, 1.5), 0.3)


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


# ------------------------------------------------------------ habilidades dos monstros
func _skill(dist: float) -> bool:
	if silencio_t > 0.0:
		return false  # silenciado: não conjura
	var list: Array = info.get("habilidades", [])
	for i in list.size():
		if _scd.get(i, 0.0) > 0.0:
			continue
		var s: Dictionary = list[i]
		var ok := false
		match str(s.tipo):
			"salto":
				ok = dist >= 1.6 and dist <= float(s.get("alcance", 4.0))
			"onda":
				ok = dist <= float(s.get("raio", 2.0))
			"disparo":
				ok = dist <= float(s.get("alcance", 6.0)) and dist >= 1.0
			"dreno":
				ok = dist <= float(s.get("alcance", 4.0))
			"cura":
				ok = _hurt_ally() != null
			"uivo":
				ok = _buff_t <= 0.0
		# magia à distância precisa ver o alvo (não atravessa parede)
		if ok and str(s.tipo) in ["salto", "disparo", "dreno"] and is_instance_valid(foe) and not Rules.has_sight(global_position, foe.global_position):
			ok = false
		if not ok:
			continue
		_scd[i] = float(s.get("cd", 6.0))
		_do_skill(s)
		return true
	return false


func _foes_near(at: Vector2, r: float) -> Array:
	var out := []
	for p in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players") + get_tree().get_nodes_in_group("summons"):
		if _valid_foe(p) and Rules.gdist(at, p.global_position) <= r:
			out.append(p)
	return out


func _hurt_ally() -> Monster:
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.dead or m.info.get("dummy", false) or Rules.gdist(global_position, m.global_position) > 6.0:
			continue
		if m.hp < m.max_hp * 0.7:
			return m
	return null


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
			SpellArt.projectile(get_parent(), global_position, tgt, pel, float(s.get("tamanho", 1.0)) > 1.5, [pel], _bolt_hit.bind(tgt, s, col), float(s.get("vel", 360.0)))
		"dreno":
			play_action("attack", 0.5)
			_busy = 0.45
			_drain_fx(tgt, col)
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
			for m in get_tree().get_nodes_in_group("monsters"):
				if not m.dead and m.mtype == mtype and Rules.gdist(global_position, m.global_position) <= 7.0:
					m._buff_t = float(s.get("dur", 8.0))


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


## Explosão/onda da habilidade com a cara do tema (sem anel no chão).
func _burst(at: Vector2, r_tiles: float, th: String) -> void:
	var par := get_parent()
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


func _land(s: Dictionary, col: Color) -> void:
	if dead:
		return
	SpellArt.impact(get_parent(), global_position, "terra", float(info.scale) > 1.4)
	SpellArt.cloud(get_parent(), global_position, 34.0 * float(info.scale), Color(0.55, 0.47, 0.38, 0.4), 6, 0.9)
	if foe != null and _valid_foe(foe) and Rules.gdist(global_position, foe.global_position) <= 1.6:
		_hit(foe, float(s.get("poder", 1.5)), s)
		_empurrar(foe)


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
		_hit(tgt, float(s.get("poder", 1.2)), s)


## Estado vindo do anfitrião: [idx, x, y, direção, animação, vida %, morto].
## Este monstro está sendo conduzido pelo anfitrião? Sem notícia nova há 3 s (anfitrião parado
## ou monstro fora do que ele envia), ele age normalmente aqui, para o jogo nunca congelar.
func fantoche() -> bool:
	return NetSync.is_puppet() and Time.get_ticks_msec() - _rseen < 3000


func apply_remote(row: Array) -> void:
	var q := int(row[7]) if row.size() > 7 else -1
	if q >= 0 and q == _rquadro:
		return  # a mesma mensagem repetida: o anfitrião não andou
	_rquadro = q
	_rseen = Time.get_ticks_msec()
	_rpos = Vector2(float(row[1]), float(row[2]))
	var f := str(row[3])
	if Iso.DIRS.has(f):
		facing = f
	anim = str(row[4])
	hp = max_hp * float(row[5]) / 100.0
	var now_dead := int(row[6]) == 1
	if now_dead and not dead:
		dead = true
		foe = null
		if reserva:
			reserva_ativa = false
			visible = false
			_death_t = 0.0
			if _col:
				_col.set_deferred("disabled", true)
		else:
			_die_visual()
	elif not now_dead and dead:
		dead = false
		global_position = _rpos
		if reserva:
			reserva_ativa = true
		_revive_visual()
	if boss:
		BossPhases.espelhar(self)


func _puppet(delta: float) -> void:
	if dead or _rpos == Vector2.ZERO:
		return
	var to := _rpos - global_position
	if to.length() > 300.0:
		global_position = _rpos
	else:
		global_position += to * minf(1.0, delta * 10.0)
	if hurt_t > 0.0:
		hurt_t -= delta
		visual.modulate = Color(1, 0.45, 0.4).lerp(Color.WHITE, 1.0 - hurt_t / 0.25)
	_tint(delta)
	if drag != null:
		drag.espelho(self, delta)
	var spd := walk_speed * 1.5 if anim == "run" else (walk_speed if anim == "walk" else 0.0)
	visual.tick(delta, facing, anim, spd)


# ------------------------------------------------------------ efeitos das magias
var _dot_t := 0.0
var _dot_dps := 0.0
var _dot_acc := 0.0
var _dot_by: Node2D = null
var _stun_t := 0.0
var _slow_t := 0.0
var _root_t := 0.0
## Magias primordiais (game/prim_ctl.gd): silêncio, lentidão extrema, caos e fraqueza.
var silencio_t := 0.0
var lento_x := 1.0
var lento_t := 0.0
var caos_modo := 0
var caos_t := 0.0
var fraco_t := 0.0
const Prim := preload("res://scripts/game/prim_ctl.gd")
const Grupo := preload("res://scripts/game/grupo.gd")
var _knock_v := Vector2.ZERO
var _knock_t := 0.0
var _st_col := Color.WHITE
var _st_t := 0.0
var _st_el := ""
var _sfx: StatusFx
## Molhado (poça ou magia de água): o raio dói mais.
var molhado_t := 0.0
const RAIO_MOLHADO := 1.5


func _clear_status() -> void:
	_dot_t = 0.0
	_stun_t = 0.0
	_slow_t = 0.0
	_root_t = 0.0
	_knock_t = 0.0
	_st_t = 0.0
	molhado_t = 0.0


## Efeito do elemento (docs/magias.md). hard = controle de grupo (atordoar, congelar, raízes).
## Criaturas do mesmo elemento: só atordoar, raízes (sem dano) e afastar funcionam.
## empurrao = quanto do afastamento do vento vale (as invocações empurram bem menos).
func apply_effect(el: String, power: float, by: Node2D, hard: bool, from_net := false, empurrao := 1.0) -> void:
	if dead or not Spellbook.ELEMENTS.has(el) or el == "luz":
		return
	if el == "agua":
		molhado_t = 5.0
	_st_col = Spellbook.ELEMENTS[el].cor
	_st_t = 3.0
	_st_el = el
	if fantoche() and not from_net:
		NetSync.inst.send({"t": "fx", "i": idx, "el": el, "p": power, "h": hard, "k": empurrao})
		return
	var same := str(info.get("el", "")) == el
	var tag := ""
	match el:
		"fogo":
			if not same: _dot(power * 0.12, 3.0, by); tag = "Queimando"
		"lava":
			if not same: _dot(power * 0.12, 3.0, by); tag = "Queimando"
			if hard and not same: _stun_t = maxf(_stun_t, 1.2); tag = "Atordoado"
		"agua":
			if not same: tag = "Sem cura"
		"gelo":
			if not same: _slow_t = maxf(_slow_t, 5.0); tag = "Lento"
			if hard and not same: _stun_t = maxf(_stun_t, 1.5); tag = "Congelado"
		"vento":
			if info.get("dummy", false):
				return  # o boneco de treino nunca sai do lugar
			var away := global_position - (by.global_position if by != null and is_instance_valid(by) else global_position + Vector2(0, -1))
			_knock_v = away.normalized() * 260.0 * empurrao
			_knock_t = 0.3
			tag = "Afastado"
		"raio":
			if not same: _dot(power * 0.1, 3.0, by); tag = "Eletrizado"
			if hard and not same: _stun_t = maxf(_stun_t, 1.0); tag = "Paralisado"
		"terra":
			if hard: _stun_t = maxf(_stun_t, 1.5); tag = "Atordoado"
		"natureza":
			if not same: _dot(power * 0.08, 3.0, by)
			if hard: _root_t = maxf(_root_t, 3.0); tag = "Preso"
	if tag != "" and (hard or el == "vento"):
		CombatText.add(global_position + Vector2(0, -100 * float(info.scale)), tag, _st_col)


func _dot(dps: float, dur: float, by: Node2D) -> void:
	_dot_dps = maxf(_dot_dps if _dot_t > 0.0 else 0.0, dps)
	_dot_t = dur
	_dot_by = by


## Cor do elemento enquanto o efeito dura, e o desenho do estado (gelo, raízes, chamas, faíscas).
func _tint(delta: float) -> void:
	if _sfx == null:
		_sfx = StatusFx.new()
		_sfx.m = self
		add_child(_sfx)
	if not _sfx.is_processing() and (_st_t > 0.0 or _root_t > 0.0 or _stun_t > 0.0 or _dot_t > 0.0):
		_sfx.set_process(true)
	if _st_t <= 0.0:
		return
	_st_t -= delta
	if hurt_t <= 0.0:
		var tk := 0.0
		if _st_t > 0.0:
			tk = 0.14
			if _st_el == "gelo":
				tk = 0.35
		var tc := Color(0.55, 0.3, 0.22) if _st_el == "fogo" or _st_el == "lava" else _st_col
		visual.modulate = Color.WHITE.lerp(tc, tk)


## Conta os efeitos. Devolve true se o monstro não pode agir neste quadro (atordoado/afastado).
func _tick_status(delta: float) -> bool:
	molhado_t -= delta
	if _dot_t > 0.0:
		_dot_t -= delta
		_dot_acc += delta
		if _dot_acc >= 0.5:
			_dot_acc = 0.0
			take_damage(maxi(1, int(round(_dot_dps * 0.5))), _dot_by if is_instance_valid(_dot_by) else null)
			if dead:
				return true
	_slow_t -= delta
	_root_t -= delta
	silencio_t -= delta
	lento_t -= delta
	caos_t -= delta
	fraco_t -= delta
	walk_speed = float(info.speed) * (0.5 if _slow_t > 0.0 else 1.0) * (lento_x if lento_t > 0.0 else 1.0)
	run_speed = _chase_speed(walk_speed)
	if _knock_t > 0.0:
		_knock_t -= delta
		var np := global_position + _knock_v * delta
		if not Actor.walkable.is_valid() or Actor.walkable.call(np):
			global_position = np
		return true
	if _stun_t > 0.0:
		_stun_t -= delta
		move(Vector2.ZERO, false, delta)
		return true
	return false


## De dentro da cidade só dá para atingir os bonecos de treino (ninguém caça protegido pelo muro).
func _protegido(by: Node2D) -> bool:
	return by != null and is_instance_valid(by) and not info.get("dummy", false) and Rules.is_safe(by.global_position)


func take_damage(n: int, by: Node2D, from_net := false, els: Array = []) -> void:
	if _protegido(by):
		return
	if dead:
		return
	if has_meta("ruina"):
		n = Prim.ruina_golpe(self, n)
	if fraco_t > 0.0:
		n = int(n * 1.25)
	# fraqueza / resistência a elementos mágicos
	var em := Rules.elem_mult(info, els)
	if molhado_t > 0.0 and els.has("raio"):
		em *= RAIO_MOLHADO
	var tag := 0
	if em > 1.05:
		tag = 1
	elif em < 0.95:
		tag = -1
	if tag != 0:
		n = maxi(1, int(round(n * em)))
	# monstro muito acima do nível de quem bate recebe menos (a curva não premia caçar o que não se vence)
	if not from_net and by != null and is_instance_valid(by) and not info.get("dummy", false):
		var nv: float = Rules.nivel_dano_causado(level, level_of(by))
		if nv != 1.0:
			n = maxi(1, int(round(float(n) * nv)))
	# o número que aparece; o anfitrião não mede de novo o golpe que o convidado já contou
	if not from_net and n > 0 and Medidor.meu(by):
		Medidor.dano(n)
	# espelho: mostra o número na hora e manda o dano para quem hospeda
	if fantoche() and not from_net:
		hurt_t = 0.25
		CombatText.add(global_position + Vector2(0, -80 * float(info.scale)), _dano_txt(n, tag), _dano_cor(tag))
		SpellArt.blood(get_parent(), global_position, float(n) * vida_mult / max_hp, str(info.get("sangue", "sangue")), 44.0 * float(info.scale))
		NetSync.inst.send({"t": "dmg", "i": idx, "n": n})
		return
	hp -= n
	hurt_t = 0.25
	if drag != null:
		drag.acordar(self)
	CombatText.add(global_position + Vector2(0, -80 * float(info.scale)), _dano_txt(n, tag), _dano_cor(tag))
	SpellArt.blood(get_parent(), global_position, float(n) * vida_mult / max_hp, str(info.get("sangue", "sangue")), 44.0 * float(info.scale))
	if foe == null and _valid_foe(by):
		foe = by
	if info.get("dummy", false):
		hp = max_hp  # imortal
		return
	if hp <= 0.0:
		_die(by)
		return
	if boss:
		BossPhases.atualizar(self)


func _dano_txt(n: int, tag: int) -> String:
	return "%d!" % n if tag > 0 else ("%d (resiste)" % n if tag < 0 else str(n))


func _dano_cor(tag: int) -> Color:
	return Color(1, 0.85, 0.2) if tag > 0 else (Color(0.62, 0.72, 0.85) if tag < 0 else Color(1, 0.35, 0.25))


## Jogadores até esta distância (quadrados) do monstro dividem a experiência.
const XP_SHARE_RANGE := 15.0


func _die(by: Node2D) -> void:
	dead = true
	foe = null
	get_tree().call_group("prim_morte", "monstro_morreu", self)
	if boss:
		BossPhases.reiniciar(self)
	_respawn = float(info.get("respawn", 30.0)) * randf_range(0.85, 1.25) if boss else randf_range(25.0, 40.0) * (2.0 if elite else 1.0)
	if respawn_fixo > 0.0:
		_respawn = respawn_fixo
	_respawn *= Ajustes.geral("respawn") * 2.0  # pedido: o dobro do tempo para renascer
	if gm_unico:
		get_tree().create_timer(4.0).timeout.connect(queue_free)
	_die_visual()
	if by != null and is_instance_valid(by) and by.has_method("gain_xp"):
		# quem matou (a invocação conta como o dono)
		var killer: Node2D = by
		if by.get("owner_p") != null and is_instance_valid(by.owner_p):
			killer = by.owner_p
		# experiência dividida entre os jogadores que estão jogando juntos (vivos e perto do monstro)
		# só quem está no mesmo grupo (party) divide; sem grupo cada um fica com o que mata
		var grupo: Array = Grupo.dividem(killer, global_position, get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players"))
		var g: Array = info.gold
		var ouro := randi_range(int(g[0]), int(g[1]))
		# xp e ouro divididos por igual entre todos (sem olhar o nível de cada um); as quedas vão para um sorteado
		var xm := Rules.nivel_xp(level, level_of(killer))
		var parte := 0 if xm <= 0.0 else maxi(1, int(round(float(info.xp) * xm / float(grupo.size()))))
		var parte_ouro := int(round(float(ouro) / float(grupo.size())))
		var sorteado: Node2D = grupo[randi() % grupo.size()]
		for p in grupo:
			p.gain_xp(maxi(1, parte), parte_ouro, display_name, grupo.size(), p == sorteado)


func _die_visual() -> void:
	if boss and not reserva:
		Golpes.queda(self)
	golpe_estado = {}
	visual.position.y = 0.0
	if drag != null:
		drag.cair(self)
	if _col:
		_col.set_deferred("disabled", true)
	if _death_tw != null and is_instance_valid(_death_tw) and _death_tw.is_valid():
		_death_tw.kill()
	var tw := create_tween()
	_death_tw = tw
	if body_path.ends_with(".json"):
		_death_t = 0.78
		if boss and str(info.get("el", "")) == "fogo":
			_die_organic(tw)
			return
		tw.tween_interval(2.6)
	tw.tween_property(visual, "modulate", Color(0.2, 0.2, 0.2, 0.0), 0.8)
	tw.tween_callback(func(): visible = false)


## Morte orgânica dos grandes monstros de fogo: tremor da queda, o corpo esfria e escurece como
## brasa apagando, solta fagulhas e fumaça por toda a carcaça e, por fim, desmancha em cinzas
## afundando devagar no chão.
func _die_organic(tw: Tween) -> void:
	var sc := float(info.scale)
	var base := visual.position
	# fagulhas e fumaça saindo do corpo durante toda a queda
	var fx := DeathEmbers.new()
	fx.scale = Vector2.ONE * sc
	fx.z_index = 3
	add_child(fx)
	# tremor da queda (0,8 s) e depois o corpo esfria
	tw.tween_method(func(t: float):
		var k := 1.0 - t
		visual.position = base + Vector2(sin(t * 70.0), cos(t * 53.0)) * 3.5 * k * sc, 0.0, 1.0, 0.8)
	tw.tween_property(visual, "modulate", Color(0.62, 0.34, 0.26), 1.6)
	tw.tween_property(visual, "modulate", Color(0.34, 0.27, 0.25), 2.2)
	tw.set_parallel(true)
	tw.tween_property(visual, "position", base + Vector2(0, 7.0 * sc), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(visual, "scale", Vector2(1.0, 0.94) * sc, 3.0)
	tw.set_parallel(false)
	tw.tween_property(visual, "modulate", Color(0.14, 0.12, 0.12, 0.0), 2.4)
	tw.tween_callback(func():
		visible = false
		visual.position = base
		visual.scale = Vector2.ONE * sc
		fx.queue_free())


## Fagulhas e fumaça subindo do corpo caído (dura cerca de 6 s e se apaga sozinha).
class DeathEmbers:
	extends Node2D
	var _t := 0.0
	var _p := []  # [pos, vel, vida, vida_max, tam, fumaça?]

	func _process(d: float) -> void:
		_t += d
		if _t < 5.2:
			var n := 3 if _t < 3.0 else 1
			for i in n:
				var fumaca := randf() < 0.45
				_p.append([Vector2(randf_range(-46, 46), randf_range(-70, -8)), Vector2(randf_range(-10, 10), randf_range(-44, -20) if not fumaca else randf_range(-26, -12)),
					randf_range(0.9, 1.8), 1.8, randf_range(1.5, 3.2) if not fumaca else randf_range(6, 12), fumaca])
		for q in _p:
			q[2] -= d
			q[0] += q[1] * d
		_p = _p.filter(func(q): return q[2] > 0.0)
		queue_redraw()
		if _t > 7.0 and _p.is_empty():
			set_process(false)

	func _draw() -> void:
		for q in _p:
			var a := clampf(q[2] / q[3], 0.0, 1.0)
			if q[5]:
				draw_circle(q[0], q[4] * (1.6 - a), Color(0.2, 0.18, 0.18, 0.28 * a))
			else:
				draw_circle(q[0], q[4], Color(1.0, 0.55 + 0.3 * a, 0.15, a))


func _revive_visual() -> void:
	if _death_tw != null and is_instance_valid(_death_tw) and _death_tw.is_valid():
		_death_tw.kill()
	_death_tw = null
	visible = true
	visual.modulate = Color.WHITE
	if _col:
		_col.set_deferred("disabled", false)
	if drag != null:
		drag.adormecer(self)


func _revive() -> void:
	_clear_status()
	dead = false
	hp = max_hp
	global_position = home
	_revive_visual()
	if boss:
		BossPhases.reiniciar(self)


## Estouro do círculo de aviso: fere quem ainda está dentro. O anfitrião calcula;
## no amigo o dano chega pelo mesmo caminho dos outros golpes.
func _atingir_aviso(at: Vector2, r: float, golpe: Dictionary = {}) -> void:
	if dead:
		return
	var sk := golpe if not golpe.is_empty() else {"tipo": "aviso"}
	for p in _foes_near(at, r):
		_hit(p, float(sk.get("poder", 1.2)), sk)


## Estado do monstro desenhado no próprio corpo: chamas saindo de várias partes (cabeça,
## ombros, braços, costas, pernas) com fumaça e brasas; geada grudada em pedaços do corpo e
## bloco de gelo facetado quando congela; arcos elétricos pulando entre partes; gotas d'água
## escorrendo; raízes subindo pelas pernas; estrelas/pedrinhas no atordoado.
class StatusFx:
	extends Node2D
	var m: Node
	var _t := 0.0
	var glow: StatusGlow
	var _smoke := []  # [pos, vel, vida, tam]

	func _ready() -> void:
		z_index = 2
		glow = StatusGlow.new()
		glow.fx = self
		add_child(glow)

	func _process(d: float) -> void:
		_t += d
		visible = m._st_t > 0.0 or m._root_t > 0.0 or m._stun_t > 0.0 or m._dot_t > 0.0 or not _smoke.is_empty()
		if not visible:
			set_process(false)  # volta quando o monstro recebe outro efeito
			return
		var el: String = m._st_el
		var burning: bool = m._dot_t > 0.0 and (el == "fogo" or el == "lava")
		if burning and randf() < d * 9.0:
			var an := anchors()
			var p: Vector2 = an[randi() % an.size()]
			_smoke.append([p + Vector2(randf_range(-3, 3), -6), Vector2(randf_range(-8, 8), randf_range(-38, -22)), 1.2, randf_range(4, 7)])
		for sm in _smoke:
			sm[2] -= d
			sm[0] += sm[1] * d
		_smoke = _smoke.filter(func(sm): return sm[2] > 0.0)
		queue_redraw()
		glow.queue_redraw()

	## Pontos do corpo (já na escala do monstro), pelo tipo de corpo.
	func anchors() -> Array:
		var s := float(m.info.scale)
		var pts: Array
		match str(m.info.get("body", "humano")):
			"quadrupede":
				pts = [Vector2(-20, -24), Vector2(-8, -30), Vector2(6, -30), Vector2(18, -26), Vector2(26, -36), Vector2(-16, -10), Vector2(14, -10), Vector2(-26, -26)]
			"slime":
				pts = [Vector2(-12, -10), Vector2(0, -22), Vector2(12, -10), Vector2(-6, -16), Vector2(8, -18)]
			"cobra":
				pts = [Vector2(-14, -8), Vector2(-4, -10), Vector2(6, -8), Vector2(14, -14), Vector2(18, -20)]
			"aranha":
				pts = [Vector2(-10, -16), Vector2(8, -18), Vector2(0, -22), Vector2(-22, -8), Vector2(22, -8), Vector2(-16, -4), Vector2(16, -4)]
			"morcego":
				pts = [Vector2(0, -52), Vector2(-20, -56), Vector2(20, -56), Vector2(-10, -50), Vector2(10, -50)]
			"fantasma":
				pts = [Vector2(0, -70), Vector2(-10, -56), Vector2(10, -56), Vector2(-6, -36), Vector2(6, -36)]
			_:
				pts = [Vector2(0, -80), Vector2(-11, -64), Vector2(11, -64), Vector2(-16, -46), Vector2(16, -46), Vector2(0, -52), Vector2(-6, -30), Vector2(6, -30), Vector2(-6, -12), Vector2(6, -12)]
		var out := []
		for p in pts:
			out.append(p * s)
		return out

	func _draw() -> void:
		var s := float(m.info.scale)
		var el: String = m._st_el
		var an := anchors()
		# fumaça das partes queimando (por baixo das chamas)
		for sm in _smoke:
			var k: float = 1.0 - float(sm[2]) / 1.2
			ElemArt.circle(self, sm[0], float(sm[3]) * (1.0 + k * 1.6) * s, Color(0.18, 0.16, 0.15, 0.32 * (1.0 - k)))
		if m._stun_t > 0.0 and el == "gelo":
			# bloco de gelo facetado em volta do corpo
			var h := 92.0 * s
			var w := 24.0 * s
			var outl := PackedVector2Array([Vector2(-w, 0), Vector2(-w * 1.1, -h * 0.45), Vector2(-w * 0.8, -h), Vector2(w * 0.3, -h * 1.05), Vector2(w * 1.05, -h * 0.7), Vector2(w, 0)])
			ElemArt.poly(self, outl, Color(0.72, 0.9, 1.0, 0.38))
			ElemArt.poly(self, PackedVector2Array([Vector2(-w * 0.8, -h), Vector2(w * 0.3, -h * 1.05), Vector2(w * 0.1, -h * 0.6), Vector2(-w * 0.5, -h * 0.55)]), Color(0.9, 0.97, 1.0, 0.35))
			var o2 := outl.duplicate()
			o2.append(outl[0])
			ElemArt.polyline(self, o2, Color(0.92, 1, 1, 0.8), 1.5)
			draw_line(Vector2(-w * 0.6, -h * 0.9), Vector2(-w * 0.2, -h * 0.2), Color(1, 1, 1, 0.55), 1.5)
			draw_line(Vector2(w * 0.5, -h * 0.75), Vector2(w * 0.7, -h * 0.35), Color(1, 1, 1, 0.4), 1.2)
		elif m._slow_t > 0.0 and el == "gelo":
			# geada grudada em partes do corpo
			for i in an.size():
				if i % 2 == 0:
					var p: Vector2 = an[i]
					for j in 3:
						var a := j * 2.1 + i
						var d := Vector2(cos(a), sin(a) - 0.6).normalized() * 6.0 * s
						ElemArt.poly(self, PackedVector2Array([p, p + d.rotated(0.4) * 0.5, p + d, p + d.rotated(-0.4) * 0.5]), Color(0.85, 0.96, 1, 0.75))
		elif el == "agua" and m._st_t > 0.0:
			for i in an.size():
				var p: Vector2 = an[i]
				var f := fmod(_t * 1.4 + i * 0.37, 1.0)
				var q := p + Vector2(0, f * 22.0 * s)
				ElemArt.poly(self, PackedVector2Array([q + Vector2(0, -3.5), q + Vector2(2, 1), q + Vector2(0, 2.5), q + Vector2(-2, 1)]), Color(0.55, 0.8, 1, 0.8 * (1.0 - f)))
		elif m._stun_t > 0.0 and el != "raio":
			for i in 3:
				var a := _t * 5.0 + TAU * i / 3.0
				var p := Vector2(cos(a) * 12, -96 + sin(a) * 4) * s
				if el == "terra":
					SpellArt.rock(self, p, 3.0, Color(0.5, 0.42, 0.32), i, _t * 6.0)
				else:
					var st := PackedVector2Array()
					for j in 10:
						var r := 4.0 if j % 2 == 0 else 1.8
						st.append(p + Vector2.from_angle(j * TAU / 10.0 - PI / 2 + _t * 3.0) * r)
					ElemArt.poly(self, st, Color(1, 0.9, 0.4))
		if m._root_t > 0.0:
			# raízes subindo pelas pernas e prendendo no chão
			for i in 6:
				var a := TAU * i / 6.0
				SpellArt.root(self, Vector2(cos(a) * 12, sin(a) * 5) * s, (26 + (i % 3) * 8) * s, (i % 2 * 2 - 1) * 9, 1.0, Color(0.33, 0.25, 0.12), 3.0)
			for i in 4:
				var p2 := Vector2((i - 1.5) * 6, -14 - i * 3) * s
				ElemArt.poly(self, PackedVector2Array([p2, p2 + Vector2(5, -3), p2 + Vector2(1, -6)]), Color(0.35, 0.65, 0.2))

## Camada que brilha (chamas, brasas, faíscas), somada à cor do monstro.
class StatusGlow:
	extends Node2D
	var fx

	func _ready() -> void:
		material = SpellFx._add_mat()

	func _draw() -> void:
		var m = fx.m
		var el: String = m._st_el
		var t: float = fx._t
		var s := float(m.info.scale)
		var an: Array = fx.anchors()
		if m._dot_t > 0.0 and (el == "fogo" or el == "lava"):
			# cada parte do corpo pega fogo num ritmo diferente (umas crescem, outras diminuem)
			for i in an.size():
				var p: Vector2 = an[i]
				var life := 0.5 + 0.5 * sin(t * (2.3 + i * 0.37) + i * 1.9)
				if life < 0.2:
					continue
				var hh := (10.0 + 9.0 * life) * s
				SpellArt.flame(self, p, hh, 4.5 * s, t, i * 2.7, 0.9)
				if el == "lava":
					ElemArt.circle(self, p + Vector2(0, 2), 2.2 * s, Color(1, 0.4, 0.05, 0.8))
			for i in 5:
				var f := fmod(t * 0.9 + i * 0.21, 1.0)
				var b: Vector2 = an[i % an.size()] + Vector2(sin(t * 3.0 + i) * 6.0, -f * 36.0 * s)
				ElemArt.circle(self, b, 1.3, Color(1, 0.7, 0.25, 1.0 - f))
		elif el == "raio" and (m._dot_t > 0.0 or m._stun_t > 0.0):
			# arcos pulando de uma parte do corpo para outra
			for i in 3:
				var a: Vector2 = an[(int(t * 12.0) + i * 3) % an.size()]
				var b: Vector2 = an[(int(t * 12.0) + i * 3 + 4) % an.size()]
				SpellArt.jag(self, a, b, Color(0.85, 0.85, 1, 0.9), 1.3, 5, 6.0 * s)
			var e: Vector2 = an[int(t * 7.0) % an.size()]
			SpellArt.jag(self, e, e + Vector2(randf_range(-14, 14), randf_range(8, 18)) * s, Color(0.75, 0.75, 1, 0.7), 1.0, 3, 4.0)


## Aura no chão: dourada no elite, vermelha com runas girando no chefe.
class RankAura:
	extends Node2D
	var boss := false
	var r := 34.0
	var _t := 0.0

	func _ready() -> void:
		z_index = -1
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

	func _process(d: float) -> void:
		_t += d
		var p := get_parent()
		visible = p.visible and not p.dead
		if visible:
			queue_redraw()

	func _draw() -> void:
		var c := Color(1.0, 0.25, 0.15) if boss else Color(1.0, 0.8, 0.3)
		var pulse := 0.75 + 0.25 * sin(_t * 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
		ElemArt.circle(self, Vector2.ZERO, r * 1.1, Color(c, 0.12 * pulse))
		ElemArt.arc(self, Vector2.ZERO, r, 0, TAU, 48, Color(c, 0.55 * pulse), 2.5)
		if boss:
			ElemArt.arc(self, Vector2.ZERO, r * 1.25, 0, TAU, 48, Color(c, 0.3 * pulse), 1.5)
			for i in 6:
				var a := _t * 0.8 + i * TAU / 6.0
				ElemArt.circle(self, Vector2(cos(a), sin(a)) * r * 1.12, 3.0, Color(1, 0.6, 0.3, 0.8 * pulse))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
