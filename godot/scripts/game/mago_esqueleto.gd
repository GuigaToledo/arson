extends Summon
## Mago Esqueleto (Necromancer, 25/12/2026, no lugar da Explosão de Cadáver): dois deles, enquanto a magia estiver na barra. De longe, arranca o
## próprio crânio e o arremessa em chamas verdes; ele explode, fere em volta e envenena (game/veneno.gd), e outro crânio chega ao pescoço
## em fogo verde. Se um monstro encosta, ele foge. Folhas de ferramentas/sprites3d/mago_esqueleto.py: o corpo sem cabeça e, por cima, a
## cabeça, que some quando voa. Sem class_name: quem usa faz load.

const Fx := preload("res://scripts/world/mago_fx.gd")
const CORPO := "res://assets/summons/mago_esqueleto/sprites.json"
const CABECA := "res://assets/summons/mago_esqueleto/cabeca/sprites.json"
const PONTOS := "res://data/mago_pontos.json"
const COR := Color(0.45, 0.95, 0.25)
const LANCE := 1.10                # duração do arremesso
const SOLTA := 0.66                # quando o crânio sai da mão
const ESPERA := 1.15               # entre um arremesso e outro
const ALCANCE := 8.0
const PERIGO := 2.4                # um monstro mais perto que isto faz o mago fugir
const FOLGA := 4.4                 # e ele foge até esta distância
const RAIO := 1.3
static var _pontos := {}
static var _retrato: SpriteFrames

var nivel_magia := 1
var _cabeca: AnimatedSprite2D
var _m_corpo: ShaderMaterial
var _m_cabeca: ShaderMaterial
var _sem := false                  # sem crânio, à espera do novo
var _sem_t := 0.0
var _foge_t := 0.0
var _anim_antes := ""
var _lance_t := -1.0
var _lado := 1.0


static func criar(dono: Player, nivel := 1) -> Summon:
	if not FileAccess.file_exists(CORPO):
		return null
	var c = load("res://scripts/game/mago_esqueleto.gd").new()
	c.owner_p = dono
	c.els = [dono.elem_a()]
	c.nivel_magia = maxi(1, nivel)
	c.display_name = "Mago Esqueleto"
	c.color = COR
	c.body_path = CORPO
	c.quieto = true
	c.perto = ALCANCE
	return c


func _recalc() -> void:
	super()
	var antes := max_hp
	max_hp *= 0.8 * (1.0 + 0.08 * (nivel_magia - 1))
	hp = hp * max_hp / maxf(1.0, antes)


func power() -> float:
	return super() * (1.0 + 0.10 * (nivel_magia - 1))


func efeitos() -> Array:
	return []


func _ready() -> void:
	super()
	visual.scale = Vector2.ONE
	if _aura != null:
		_aura.queue_free()
		_aura = null
	if _pontos.is_empty():
		_pontos = JSON.parse_string(FileAccess.get_file_as_string(PONTOS))
	var it := visual.body_item
	visual.corpo_extra = it
	visual.ritmo_extra = {"arremessa": 12.0 / LANCE}
	visual.ritmo_corpo = {"idle": 8.0 / 1.8, "walk": 8.0 / 0.95}
	var sp: AnimatedSprite2D = visual.layers[-1]._sprite
	_m_corpo = ShaderMaterial.new()
	_m_corpo.shader = preload("res://shaders/mago_corpo.gdshader")
	_m_corpo.set_shader_parameter("sobe", 1.0)
	_m_cabeca = _m_corpo.duplicate()
	_m_cabeca.set_shader_parameter("sobe", 0.0)
	sp.material = _m_corpo
	var cab := Actor.sprite_body(CABECA)
	if cab != null:
		_cabeca = AnimatedSprite2D.new()
		_cabeca.sprite_frames = cab.sprite_frames
		_cabeca.centered = sp.centered
		_cabeca.offset = sp.offset
		_cabeca.material = _m_cabeca
		sp.add_child(_cabeca)
	foto = _retrato_dele()
	sp.frame_changed.connect(_quadro)
	sp.animation_changed.connect(_quadro)
	_quadro()
	for m: ShaderMaterial in [_m_corpo, _m_cabeca]:
		m.set_shader_parameter("chega", 0.0)
		create_tween().tween_property(m, "shader_parameter/chega", 1.0, 0.75).set_delay(0.1)
	Fx.coluna(get_parent(), global_position)


## Corpo e cabeça juntos, para a foto ao lado da vida.
static func _retrato_dele() -> SpriteFrames:
	if _retrato == null and ResourceLoader.exists("res://assets/summons/mago_esqueleto/foto.webp"):
		_retrato = SpriteFrames.new()
		_retrato.add_animation("idle_S")
		_retrato.add_frame("idle_S", load("res://assets/summons/mago_esqueleto/foto.webp"))
	return _retrato


func _quadro() -> void:
	if visual == null or not visual.layers.has(-1):
		return
	var sp: AnimatedSprite2D = visual.layers[-1]._sprite
	if sp == null:
		return
	Fx.Necro.Cova.Aj.recorte(sp)
	if _cabeca == null:
		return
	_cabeca.visible = not _sem and _cabeca.sprite_frames.has_animation(sp.animation)
	if _cabeca.visible:
		_cabeca.animation = sp.animation
		_cabeca.frame = sp.frame
		_cabeca.flip_h = sp.flip_h
		Fx.Necro.Cova.Aj.recorte(_cabeca)


## [cabeça x, y, pescoço x, y, cajado x, y, brasa x, y] no quadro, em pixels do mundo a partir do pé.
func _ponto(an: String, q: int) -> Array:
	var l: Array = _pontos[an if _pontos.has(an) else "idle"][Actor.SPRITE_DIRS.find(facing)]
	return l[clampi(q, 0, l.size() - 1)]


func _agora() -> Array:
	return _ponto(anim, visual.layers[-1]._sprite.frame if visual != null and visual.layers.has(-1) else 0)


## O crânio saiu da mão.
func perder_cabeca() -> void:
	_sem = true
	_sem_t = 0.0
	_quadro()


## Outro crânio chega ao pescoço, em fogo verde.
func nova_cabeca() -> void:
	if not _sem or dead or _sem_t < -1.0:
		return
	_sem_t = -99.0
	var pt := _agora()
	Fx.volta(self, Vector2(pt[2], pt[3] - 5.0))
	await get_tree().create_timer(0.30).timeout
	if dead or not is_inside_tree():
		return
	_sem = false
	_m_cabeca.set_shader_parameter("chega", 0.0)
	create_tween().tween_property(_m_cabeca, "shader_parameter/chega", 1.0, 0.38)
	_quadro()


func _physics_process(delta: float) -> void:
	if not dead and not puppet:
		_foge_t = maxf(0.0, _foge_t - delta)
		perto = ALCANCE if not _ok(foe) or Rules.has_sight(global_position, foe.global_position) else 1.5
	super(delta)
	if dead:
		return
	if _sem:
		_sem_t += delta
		if _sem_t > 2.2:                 # o aviso da explosão se perdeu
			nova_cabeca()
	if puppet:
		# espelho: o arremesso tira a cabeça no mesmo instante; o crânio e a volta vêm com a mensagem do dono
		if anim == "arremessa" and _anim_antes != "arremessa":
			_lance_t = 0.0
		_anim_antes = anim
		if _lance_t >= 0.0:
			_lance_t += delta
			if _lance_t >= SOLTA:
				_lance_t = -1.0
				if not _sem:
					perder_cabeca()


func _encara() -> Node2D:
	return null if _ocupada > 0.0 else super()


## Prefere quem ainda não está envenenado, mais perto dele; depois, qualquer um.
func _escolher_alvo() -> Node2D:
	var presas := _candidatos()
	var luta := _presas_do_pvp(presas)
	if not luta.is_empty():
		presas = luta
	var melhor: Node2D = null
	var nota := 1e9
	for m in presas:
		var n := Rules.gdist(global_position, m.global_position) + (5.0 if m.has_meta("vapor") else 0.0) - (1.5 if m == foe else 0.0)
		for o in _turma():
			if o != self and o.get_script() == get_script() and o.foe == m:
				n += 2.0
		if n < nota:
			nota = n
			melhor = m
	return melhor


## Um monstro encostou: corre para o lado livre, sem se afastar demais do dono. Vetor zero = pode ficar.
func _foge() -> Vector2:
	var soma := Vector2.ZERO
	var mais := 99.0
	for m in _candidatos():
		var d := Rules.gdist(global_position, m.global_position)
		if d < FOLGA:
			mais = minf(mais, d)
			soma += (global_position - m.global_position).normalized() / maxf(0.4, d)
	if mais < PERIGO:
		_foge_t = 0.9
	if mais >= FOLGA or _foge_t <= 0.0 or soma == Vector2.ZERO:
		return Vector2.ZERO
	var od: Vector2 = owner_p.global_position - global_position
	var longe := Rules.gdist(global_position, owner_p.global_position)
	var quer := soma.normalized() + (od.normalized() * clampf((longe - 6.0) / 5.0, 0.0, 1.2) if od.length() > 1.0 else Vector2.ZERO)
	quer = quer.normalized() if quer.length() > 0.1 else soma.orthogonal().normalized()
	for a: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		var v := quer.rotated(a)
		if not walkable.is_valid() or walkable.call(global_position + v * 60.0):
			return v
	return Vector2.ZERO


## Arranca o crânio e arremessa.
func _strike() -> void:
	if _sem:
		return
	var tgt := foe
	_atk_cd = LANCE + ESPERA
	_ocupada = LANCE
	play_action("arremessa", LANCE)
	await get_tree().create_timer(SOLTA).timeout
	if dead or not is_inside_tree() or not is_instance_valid(owner_p):
		return
	if not _ok(tgt):
		tgt = _escolher_alvo()
		if tgt == null:
			return                         # ninguém mais: o desenho termina e a cabeça continua dele
	var pt := _ponto("arremessa", 7)
	perder_cabeca()
	_lado = -_lado
	var de := global_position + Vector2(pt[0], pt[1])
	var alto := -float(pt[1])
	Fx.cranio(get_parent(), de, alto, tgt, tgt.global_position, RAIO, _lado, _explodiu)
	if NetSync.inst != null:
		NetSync.inst.send({"t": "sp", "id": "necro:magos", "ec": 0, "ax": snappedf(de.x, 0.1), "ay": snappedf(de.y + alto, 0.1), "du": roundi(alto),
			"gx": snappedf(tgt.global_position.x, 0.1), "gy": snappedf(tgt.global_position.y, 0.1), "ti": int(tgt.idx) if tgt.get("idx") != null else -1})


func _explodiu(onde: Vector2) -> void:
	if not is_inside_tree() or not is_instance_valid(owner_p):
		return
	var feridos := []
	for m in _monsters():
		if Rules.gdist(onde, m.global_position) <= RAIO + maxf(0.0, float(m.info.get("scale", 1.0)) - 1.0) * 0.35 and not Rules.is_safe(m.global_position):
			m.take_damage(Rules.roll(power() * 1.9, float(m.info.def)), self)
			feridos.append(m)
	load("res://scripts/game/veneno.gd").contaminar(owner_p, self, feridos)
	nova_cabeca()


func _die() -> void:
	super()
	Fx.coluna(get_parent(), global_position, true)
	if _cabeca != null:
		_cabeca.visible = false
	create_tween().tween_property(_m_corpo, "shader_parameter/chega", 0.0, 0.5)
