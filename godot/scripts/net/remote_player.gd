class_name RemotePlayer
extends Actor
## Outro jogador vindo da rede: mostra posição, direção, animação e equipamentos.
## No anfitrião, também é alvo dos monstros: dano e experiência vão pela rede.

var uid := ""
var dead := false
## Segundos que faltam para ele ser reanimado (0 = não está caído).
var caido := 0
var level := 1
## Vida em % (para as curas de Luz escolherem quem está mais ferido).
var hp_pct := 100
var mp_pct := 100
var classe := ""
var _class_aura: ClassAura
## Invocações deste jogador (só visual).
var _sm_puppets: Array = []


func take_damage(n: int, src: String, nv_atk: int = -1) -> void:
	if NetSync.inst:
		NetSync.inst.send_to(uid, {"t": "hit", "n": n, "src": src, "lv": nv_atk})


## Jogador de outro aparelho: quem desliza é o jogo dele.
func empurrar(v: Vector2, t := 0.3) -> void:
	if NetSync.inst:
		NetSync.inst.send_to(uid, {"t": "emp", "x": snappedf(v.x, 0.1), "y": snappedf(v.y, 0.1), "d": t})


func gain_xp(n: int, g: int, src: String, dividido := 1, rolar := true) -> void:
	if NetSync.inst:
		NetSync.inst.send_to(uid, {"t": "xp", "n": n, "g": g, "src": src, "k": dividido, "r": rolar})

var _target := Vector2.ZERO
## Velocidade informada e tempo desde o último estado: prevê onde o jogador está agora
## (o estado chega com atraso: ele -> anfitrião -> eu).
var _vel := Vector2.ZERO
var _aura: Node2D
var _age := 0.0
const LATENCIA := 0.12
const Nuvem := preload("res://scripts/world/nuvem_voadora.gd")
var montaria := false            # voa no dragão do Necromancer, não na nuvem
var _eq_key := ""


func _init() -> void:
	body_colors = {
		"skin": Color(0.09, 0.085, 0.09),
		"under": Color(0.11, 0.1, 0.1),
		"hair": Color(0.07, 0.065, 0.07),
		"eyes": Color(1.0, 0.62, 0.15),
		"glow_eyes": true,
		"core": true,
	}
	body_path = "res://assets/personagens/mago/corpo.tres"


func _ready() -> void:
	super()
	collision_layer = 0
	collision_mask = 0
	_target = position
	add_to_group("remote_players")


## Grupo em que o outro jogador está (vem no estado dele).
var grupo := ""


func apply_state(s: Dictionary) -> void:
	grupo = str(s.get("pt", ""))
	_target = Vector2(float(s.get("x", position.x)), float(s.get("y", position.y)))
	_vel = Vector2(float(s.get("vx", 0.0)), float(s.get("vy", 0.0)))
	# escudo mágico do outro jogador: a mesma aura do jogador
	var sh = s.get("sh", [])
	if sh is Array and not sh.is_empty():
		if _aura == null:
			_aura = Player.StatusAura.new()
			add_child(_aura)
		_aura.shield = not sh.has("morte")
		_aura.shield_els = sh
		_aura.force = float(s.get("shf", 1.0))
		var e0 := str(sh[0])
		_aura.shield_col = Spellbook.ELEMENTS[e0].cor if Spellbook.ELEMENTS.has(e0) else Color.WHITE
	elif _aura != null:
		_aura.shield = false
	# Escudo Primordial do outro jogador: veste a armadura; se sumiu com pouca vida, foi quebrado
	const Guardiao := preload("res://scripts/world/guardiao_fx.gd")
	var prim: bool = sh is Array and not sh.is_empty() and int(s.get("shp", 0)) == 1
	if not prim and has_meta("guardiao") and is_instance_valid(get_meta("guardiao")) and get_meta("guardiao").forca < 0.35:
		Guardiao.quebrar(self, visual, get_meta("guardiao").els)
	Guardiao.estado(self, visual, prim, float(s.get("shf", 1.0)), sh if sh is Array else [])
	preload("res://scripts/world/casca_fx.gd").escudo_estado(self, visual, sh is Array and sh.has("natureza") and not prim)
	preload("res://scripts/world/necro_magias_fx.gd").escudo_estado(self, sh is Array and sh.has("morte") and not prim and int(s.get("d", 0)) == 0, float(s.get("shf", 1.0)))
	_age = 0.0
	dead = int(s.get("d", 0)) == 1
	level = int(s.get("l", 1))
	mp_pct = int(s.get("mp", 100))
	hp_pct = int(s.get("hp", 100))
	var c := str(s.get("c", ""))
	if MageClass.valid(c) and c != classe:
		classe = c
		var ci := MageClass.info(c)
		visual.set_glow(ci.nucleo, ci.olhos)
		if _class_aura == null:
			_class_aura = ClassAura.new()
			add_child(_class_aura)
		_class_aura.setup(c)
		# corpo renderizado da classe (se existir)
		var corpo := Actor.class_body(c)
		if FileAccess.file_exists(corpo):
			visual.set_body(Actor.sprite_body(corpo))
	caido = int(s.get("k", 0))
	visible = not dead or caido > 0
	facing = str(s.get("f", "S"))
	if not Iso.DIRS.has(facing):
		facing = "S"
	anim = str(s.get("a", "idle"))
	montaria = anim == "monta"
	if montaria:
		anim = "sit"
	display_name = str(s.get("n", ""))
	if caido > 0:
		display_name += " · caído %ds" % caido
	_sync_summons(s.get("sm", []))
	var eq: Dictionary = s.get("eq", {})
	var key := JSON.stringify(eq)
	if key != _eq_key:
		_eq_key = key
		var ids := {}
		for k in eq:
			ids[int(k)] = eq[k]
		equipment.load_ids(ids)


func _sync_summons(list) -> void:
	if not list is Array:
		list = []
	while _sm_puppets.size() > list.size():
		var p0 = _sm_puppets.pop_back()
		if is_instance_valid(p0):
			p0.queue_free()
	for i in list.size():
		var row: Array = list[i]
		var el := str(row[2])
		if not Summon.LOOK.has(el):
			continue
		var fused := int(row[3]) == 1
		var p: Summon = _sm_puppets[i] if i < _sm_puppets.size() and is_instance_valid(_sm_puppets[i]) else null
		if p != null and (p.els[0] != el or p.fused != fused):
			p.queue_free()
			p = null
		if p == null:
			var els2 := [el]
			if fused:
				for c in Spellbook.CLASS_ELEMENTS:
					if Spellbook.CLASS_ELEMENTS[c][0] == el:
						els2 = Spellbook.CLASS_ELEMENTS[c].duplicate()
			p = Summon.make(null, els2, fused, "Invocação de %s" % display_name)
			p.puppet = true
			p.position = Vector2(float(row[0]), float(row[1]))
			get_parent().add_child(p)
			if i < _sm_puppets.size():
				_sm_puppets[i] = p
			else:
				_sm_puppets.append(p)
		p.puppet_target = Vector2(float(row[0]), float(row[1]))
		p.facing = str(row[4]) if Iso.DIRS.has(str(row[4])) else "S"
		p.anim = str(row[5])


func _exit_tree() -> void:
	for p in _sm_puppets:
		if is_instance_valid(p):
			p.queue_free()


func _physics_process(delta: float) -> void:
	_age += delta
	var alvo := _target + _vel * minf(_age + LATENCIA, 0.35)
	var to := alvo - position
	if to.length() > 400.0:
		position = alvo
	else:
		position += to * minf(1.0, delta * 14.0)
	# voando: a nuvem ergue o corpo e o deixa sentado
	if anim == "sit" and visible:
		Nuvem.chamar(self, true)
	elif Nuvem.de(self) != null:
		Nuvem.de(self).dispensar()
	var spd := 210.0 if anim == "run" else (120.0 if anim == "walk" else 0.0)
	# magia lançada andando: a posição ainda está mudando
	var andando := to.length() > 2.0
	if anim == "cast" and andando:
		spd = 120.0
	visual.tick(delta, facing, moving_anim(anim, andando, to.length() > 12.0), spd)
