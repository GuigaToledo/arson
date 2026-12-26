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
## Invocações deste jogador (só visual): as que estão de pé agora, para as magias dele que as usam.
var _sm_puppets: Array = []
var aliados := Aliados.new()
const Aliados := preload("res://scripts/net/aliados_rede.gd")
## Invisível: os monstros de quem hospeda não o veem.
var invis := false
## Da equipe do servidor (selo no nome).
var gm := false
## Último estado aplicado (o mesmo não é aplicado de novo) e o monstro da morte que está sendo contada.
var _estado = null
var morto_idx := -1
## Servidor sem tela: nada a desenhar, só a posição e os números contam.
static var leve := false


func take_damage(n: int, src: String, nv_atk: int = -1) -> void:
	if NetSync.inst:
		NetSync.inst.send_to(uid, {"t": "hit", "n": n, "src": src, "lv": nv_atk})


## Jogador de outro aparelho: quem desliza é o jogo dele.
func empurrar(v: Vector2, t := 0.3) -> void:
	if NetSync.inst:
		NetSync.inst.send_to(uid, {"t": "emp", "x": snappedf(v.x, 0.1), "y": snappedf(v.y, 0.1), "d": t})


func gain_xp(n: int, g: int, src: String, dividido := 1, rolar := true) -> void:
	if NetSync.inst:
		NetSync.inst.send_to(uid, {"t": "xp", "n": int(n * NetSync.inst.xp_vezes), "g": g, "src": src, "k": dividido, "r": rolar, "i": morto_idx})


## Veneno, lentidão e o resto do que os golpes dos monstros deixam: quem sofre é o jogo dele.
func apply_debuff(tipo: String, dur: float, power: float, src: String) -> void:
	if NetSync.inst:
		NetSync.inst.send_to(uid, {"t": "deb", "k": tipo, "d": snappedf(dur, 0.01), "p": snappedf(power, 0.01), "src": src})


var _target := Vector2.ZERO
var _visto := false      # já foi desenhado num lugar (o primeiro salto é só a chegada na rede)
## Velocidade informada e tempo desde o último estado: prevê onde o jogador está agora
## (o estado chega com atraso: ele -> anfitrião -> eu).
var _vel := Vector2.ZERO
var _aura: Node2D
var _age := 0.0
const LATENCIA := 0.12
const Nuvem := preload("res://scripts/world/nuvem_voadora.gd")
const MontariaDe := preload("res://scripts/world/montaria.gd")
var monta_em := ""               # a montaria do nível 50 ("" = a pé)
var montaria := false            # voa no dragão do Necromancer, não na nuvem
var coruja := false              # voa na coruja do Druida
## Código da aparência já vestida (character/aparencia.gd).
var _ap := ""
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
	if leve:
		visual.process_mode = Node.PROCESS_MODE_DISABLED
		visual.hide()
	collision_layer = 0
	collision_mask = 0
	_target = position
	add_to_group("remote_players")


## Grupo em que o outro jogador está (vem no estado dele).
var grupo := ""
var pvp := false
## O corpo que os meus golpes acertam (game/alvo_pvp.gd), enquanto for adversário.
var alvo_pvp: Node2D


func apply_state(s: Dictionary) -> void:
	if is_same(s, _estado):
		return
	_estado = s
	grupo = str(s.get("pt", ""))
	pvp = int(s.get("pv", 0)) == 1
	_target = Vector2(float(s.get("x", position.x)), float(s.get("y", position.y)))
	_vel = Vector2(float(s.get("vx", 0.0)), float(s.get("vy", 0.0)))
	invis = int(s.get("iv", 0)) == 1
	gm = int(s.get("gm", 0)) == 1
	if leve:
		_age = 0.0
		dead = int(s.get("d", 0)) == 1
		caido = int(s.get("k", 0))
		level = int(s.get("l", 1))
		hp_pct = int(s.get("hp", 100))
		mp_pct = int(s.get("mp", 100))
		classe = str(s.get("c", ""))
		facing = str(s.get("f", "S"))
		display_name = str(s.get("n", ""))
		return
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
	preload("res://scripts/world/casca_fx.gd").armadura_estado(self, visual, str(s.get("arm", "")) if int(s.get("d", 0)) == 0 else "")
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
	var ap := str(s.get("ap", ""))
	if ap != _ap and visual.body_item != null:
		_ap = ap
		Aparencia.aplicar(visual, Aparencia.ler(ap))
	caido = int(s.get("k", 0))
	visible = not dead or caido > 0
	facing = str(s.get("f", "S"))
	if not Iso.DIRS.has(facing):
		facing = "S"
	anim = str(s.get("a", "idle"))
	montaria = anim == "monta"
	if montaria:
		anim = "sit"
	coruja = str(s.get("mt", "")) == "coruja"
	monta_em = str(s.get("mt", "")) if MontariaDe.BICHOS.has(str(s.get("mt", ""))) and not dead else ""
	display_name = str(s.get("n", ""))
	if caido > 0:
		display_name += " · caído %ds" % caido
	visual.modulate.a = 0.3 if invis else 1.0
	var eq: Dictionary = s.get("eq", {})
	var key := JSON.stringify(eq)
	if key != _eq_key:
		_eq_key = key
		var ids := {}
		for k in eq:
			ids[int(k)] = eq[k]
		equipment.load_ids(ids)


## Espelhos das invocações dele (para quem as vê) e, em quem hospeda, os alvos que os monstros atacam.
func _tick_aliados() -> void:
	var rede := NetSync.inst
	var perto := false
	if not leve and rede != null and rede.player != null:
		perto = Rules.gdist(position, rede.player.global_position) < Aliados.LONGE
	aliados.passo(self, _sm_puppets, perto and visible, rede != null and rede.is_host and not dead)


func _exit_tree() -> void:
	if is_instance_valid(alvo_pvp):
		alvo_pvp.queue_free()
	aliados.limpar_tudo()
	_sm_puppets.clear()


## Meu adversário: os dois com o PvP ligado e em grupos diferentes. Na cidade ninguém é.
func adversario() -> bool:
	var eu: Player = NetSync.inst.player if NetSync.inst != null else null
	if eu == null or not pvp or not eu.pvp or Rules.is_safe(global_position) or Rules.is_safe(eu.global_position):
		return false
	return eu.grupo == "" or eu.grupo != grupo


func _physics_process(delta: float) -> void:
	if not leve:
		var hostil := adversario()
		if hostil and not is_instance_valid(alvo_pvp):
			alvo_pvp = load("res://scripts/game/alvo_pvp.gd").criar(self)
			get_parent().add_child(alvo_pvp)
		elif not hostil and is_instance_valid(alvo_pvp):
			alvo_pvp.queue_free()
			alvo_pvp = null
	_age += delta
	_tick_aliados()
	if leve:
		var la := _target + _vel * minf(_age, 0.25)
		position = la if position.distance_squared_to(la) > 160000.0 else position + (la - position) * minf(1.0, delta * 14.0)
		return
	var alvo := _target + _vel * minf(_age + LATENCIA, 0.35)
	var to := alvo - position
	if to.length() > 400.0:
		if _visto and to.length() > 1400.0 and not invis and not dead and visible:
			preload("res://scripts/world/travessia.gd").de_outro(get_parent(), position, alvo, Color(0.62, 0.42, 1.0))      # passou por um portal
		position = alvo
	else:
		position += to * minf(1.0, delta * 14.0)
	_visto = true
	if monta_em != MontariaDe.na_rede(self):
		if monta_em == "":
			MontariaDe.descer(self)
		else:
			MontariaDe.chamar(self, monta_em)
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
