extends Monster
## O corpo que as minhas magias e invocações acertam quando o outro jogador também está com o PvP ligado: um monstro invisível
## colado nele. Nada aqui tira vida de verdade; cada golpe vira uma fração da vida do adversário e segue para o jogo dele
## (evento "pvp"), e quem hospeda o mundo confere tudo de novo (net/net_pedidos.gd).
## A luta dura o mesmo entre quaisquer classes: magias, venenos e invocações gastam o mesmo balde, que enche devagar.
## Sem class_name: quem usa faz load.

const ENCHE := 0.07          # da vida do adversário por segundo (uns 12 s de golpes seguidos derrubam)
const CABE := 0.22           # o maior golpe
const MIN_GOLPE := 0.05      # um golpe fraco perto do meu mais forte
const CONTROLE := {"atordoar": ["atordoado", 1.0], "congelar": ["atordoado", 1.0], "prender": ["preso", 1.5], "segurar": ["preso", 0.8], "puxar": ["preso", 0.8],
	"frear": ["lento", 2.0], "gelado": ["lento", 2.0], "assustar": ["lento", 1.5], "caos": ["lento", 1.5]}
const IMUNE := 8.0           # depois de um controle, este tempo sem outro

var quem: RemotePlayer
var _balde := CABE
var _maior := 1.0
var _maior_t := 0.0
var _imune := 0.0
var _junta := 0.0
var _junta_t := 0.0


static func criar(rp: RemotePlayer) -> Node:
	var a = load("res://scripts/game/alvo_pvp.gd").new()
	a.configure("boneco", rp.global_position)
	a.info = a.info.duplicate(true)
	a.info["dummy"] = false
	a.info["name"] = str(rp.display_name)
	a.info["speed"] = 0.0
	a.info["aggro"] = 0.0
	a.quem = rp
	a.level = rp.level
	a.display_name = str(rp.display_name)
	a.max_hp = 1000.0
	a.hp = 10.0 * rp.hp_pct
	return a


func _ready() -> void:
	super()
	add_to_group("alvos_pvp")
	visual.visible = false
	collision_layer = 0
	collision_mask = 0
	if _col:
		_col.disabled = true


## O golpe vale entre 5% e 22% da vida, conforme o tamanho dele perto do meu maior dos últimos 10 s, e nunca mais do que há no balde.
func fracao(n: float) -> float:
	if _maior_t <= 0.0 or n > _maior:
		_maior = maxf(n, 1.0)
	_maior_t = 10.0
	var f := minf(MIN_GOLPE + (CABE - MIN_GOLPE) * sqrt(clampf(n / _maior, 0.0, 1.0)), _balde)
	_balde -= f
	return f


func take_damage(n: int, by: Node2D, _from_net := false, _els: Array = []) -> void:
	if dead or n <= 0 or by == null or not is_instance_valid(by) or not is_instance_valid(quem):
		return
	var p: Player = by.owner_p if by.get("owner_p") is Player else (by as Player)
	if p == null or not p.is_in_group("player"):
		return      # guardas, monstros e amigos não entram
	var f := fracao(float(n))
	if f < 0.0005:
		return
	hurt_t = 0.25
	p.lutou_pvp()
	_junta += f
	if _junta_t <= 0.0:
		_junta_t = 0.1      # vários golpes no mesmo instante vão numa mensagem só


func impor(ef: String, dur: float, _v := 0.0, _onde := Vector2.ZERO, _da_rede := false) -> bool:
	if dead or not CONTROLE.has(ef) or _imune > 0.0 or NetSync.inst == null:
		return false
	_imune = IMUNE
	NetSync.inst.send({"t": "pvp", "to": quem.uid, "f": 0.0, "k": CONTROLE[ef][0], "d": minf(dur, CONTROLE[ef][1])})
	return true


func cc_stun(dur: float, _tipo := "atordoar") -> bool:
	return impor("atordoar", dur)


func cc_root(dur: float, _tipo := "prender") -> bool:
	return impor("prender", dur)


func efeito_necro(ef: String, dur: float, _by: Node2D, _from_net := false) -> void:
	impor({"cego": "frear", "costelas": "prender", "medo": "assustar"}.get(ef, "frear"), dur)


func apply_effect(el: String, power: float, by: Node2D, hard: bool, _from_net := false, _empurrao := 1.0) -> void:
	if hard:
		impor("frear" if el in ["fogo", "vento", "luz", "morte"] else ("prender" if el in ["terra", "natureza"] else "atordoar"), 1.0)
	elif el in ["agua", "gelo"]:
		impor("frear", 1.5)
	if el in ["fogo", "natureza", "morte"]:
		_dot(power * 0.2, 3.0, by)


func _die(_by: Node2D) -> void:
	pass


func _physics_process(delta: float) -> void:
	if not is_instance_valid(quem):
		queue_free()
		return
	global_position = quem.global_position
	level = quem.level
	display_name = quem.display_name
	hp = 10.0 * quem.hp_pct
	dead = quem.dead or quem.caido > 0
	visible = quem.visible and not quem.invis
	_balde = minf(CABE, _balde + ENCHE * delta)
	_maior_t -= delta
	_imune -= delta
	hurt_t = maxf(0.0, hurt_t - delta)
	# sangramentos e venenos: um golpe por segundo, do mesmo balde
	if _dot_t > 0.0 and not dead:
		_dot_t -= delta
		_dot_acc += delta
		if _dot_acc >= 1.0:
			_dot_acc = 0.0
			take_damage(maxi(1, int(_dot_dps)), _dot_by)
	if _junta_t > 0.0:
		_junta_t -= delta
		if _junta_t <= 0.0 and NetSync.inst != null and not dead:
			NetSync.inst.send({"t": "pvp", "to": quem.uid, "f": snappedf(_junta, 0.0001), "k": "", "d": 0.0})
			CombatText.add(global_position + Vector2(0, -80), "-%.1f%%" % (_junta * 100.0), Color(1.0, 0.45, 0.35), false, "monstro")
			SpellArt.blood(get_parent(), global_position, _junta)
			_junta = 0.0
