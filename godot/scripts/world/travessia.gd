extends Node2D
## Portal que se abre no ar, sem moldura (o mesmo véu dos portais de pedra e ferro), e a travessia de quem passa por um:
## anda para dentro, some no véu, aparece do outro lado e o portal se fecha. Sem class_name: quem usa faz preload.

const VEU := """
shader_type canvas_item;
render_mode unshaded;
uniform vec3 cor = vec3(0.6, 0.4, 1.0);
uniform float abre = 1.0;      // 0 = fechado, 1 = aberto
uniform float carga = 0.0;     // clarão de quem está passando
uniform float solto = 0.0;     // 1 = sem moldura: a borda é de energia
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
float f3(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 7.0) * 0.3 + n(p * 4.3 + 19.0) * 0.15; }
void fragment() {
	float z = 1.0 - UV.y;                                      // 0 no chão, 1 na ponta
	float t = TIME;
	float x = (UV.x - 0.5) * 2.0;
	float larg = pow(max(sin(3.14159 * mix(0.06 + z * 0.94, z, solto)), 0.0), 0.72) * 0.86;
	float fenda = smoothstep(0.0, 0.45, abre);                  // primeiro um risco de luz sobe, depois ele se abre
	float vao = larg * mix(0.02, 1.0, smoothstep(0.25, 1.0, abre));
	vao += (f3(vec2(z * 7.0, t * 1.6)) - 0.5) * 0.11 * solto * smoothstep(0.0, 0.3, larg);
	float alto = step(abs(z - 0.42), 0.6 * fenda);
	float d = (vao - abs(x)) * alto - (1.0 - alto);             // > 0 dentro
	float k = abs(x) / max(vao, 0.001);
	// água escura que escorre para o fundo, com brilhos longe
	vec2 p = vec2(x * 1.5 / (0.45 + 0.55 * (1.0 - k * k)), z * 3.2);
	float a = f3(p * 1.6 + vec2(f3(p * 1.2 - t * 0.22) * 1.8, t * 0.42));
	float b = f3(p * 3.4 - vec2(a * 2.2, t * 0.75));
	vec3 fundo = cor * cor * 0.10;
	vec3 c = mix(fundo, cor * 0.75, smoothstep(0.42, 0.85, a) * 0.8);
	c += mix(cor, vec3(1.0), 0.45) * smoothstep(0.62, 0.90, b) * (0.35 + 0.65 * k);
	vec2 g = vec2(x * 11.0, z * 26.0 + t * 0.5); vec2 gi = floor(g);
	float e = h(gi + 3.7);
	c += vec3(1.0) * smoothstep(0.93, 1.0, e) * smoothstep(0.42, 0.0, length(fract(g) - 0.5)) * (0.5 + 0.5 * sin(t * 3.0 + e * 90.0)) * 0.7;
	float borda = exp(-max(d, 0.0) * mix(16.0, 11.0, solto));
	c += mix(cor, vec3(1.0), 0.55 * borda) * borda * mix(0.55, 1.5, solto);
	c += mix(cor, vec3(1.0), 0.7) * carga * (0.25 + 0.95 * exp(-dot(vec2(x * 1.6, z - 0.36), vec2(x * 1.6, z - 0.36)) * 7.0));
	float dentro = smoothstep(0.0, 0.035, d);
	float fora = exp(min(d, 0.0) * 16.0) * (1.0 - dentro) * solto * fenda * smoothstep(1.0, 0.7, abs(x)) * smoothstep(1.0, 0.93, z) * smoothstep(0.0, 0.03, z);
	COLOR = vec4(mix(mix(cor, vec3(1.0), 0.35), c, dentro), max(dentro * (0.94 - 0.10 * a) * step(0.001, abre), fora * 0.75));
}
"""
const LARG := 64.0
const ALTO := 96.0
const ABRIR := 0.38
const ANDAR := 0.34
const FECHAR := 0.34

static var _sh: Shader

var cor := Color(0.62, 0.42, 1.0)
var _mat: ShaderMaterial
var _luz: PointLight2D
var _t := 0.0
var _abre := 0.0


## O véu, para um portal com moldura ou solto no ar. Os pés ficam na origem.
static func veu(c: Color, no_ar: bool) -> ColorRect:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = VEU
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("cor", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("solto", 1.0 if no_ar else 0.0)
	var v := ColorRect.new()
	v.material = m
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size = Vector2(LARG, ALTO)
	v.position = Vector2(-LARG * 0.5, -ALTO)
	return v


## Abre um portal solto em `onde` (px do mundo). Quem chama manda fechar.
static func abrir(pai: Node, onde: Vector2, c: Color) -> Node2D:
	var p: Node2D = load("res://scripts/world/travessia.gd").new()
	p.cor = c
	p.position = onde
	pai.add_child(p)
	return p


func _ready() -> void:
	var v := veu(cor, true)
	_mat = v.material
	add_child(v)
	_luz = LightKit.make(cor, 0.0, 1.7, false, 0.12)
	_luz.range_item_cull_mask = 3
	_luz.position = Vector2(0, -44)
	add_child(_luz)
	abertura(0.0)


func abertura(a: float) -> void:
	_abre = a
	_mat.set_shader_parameter("abre", a)
	_luz.energy = 0.5 * a


func brilho(k: float) -> void:
	_mat.set_shader_parameter("carga", k)


func crescer(ate: float, seg: float) -> Tween:
	var t := create_tween()
	t.tween_method(abertura, _abre, ate, seg).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return t


func fechar(depois := 0.0) -> void:
	var t := create_tween()
	if depois > 0.0:
		t.tween_interval(depois)
	var ini := [_abre]
	t.tween_callback(func(): ini[0] = _abre)
	t.tween_method(func(k: float): abertura(ini[0] * k), 1.0, 0.0, FECHAR).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)


## Fagulhas que sobem pela borda.
func _process(d: float) -> void:
	_t += d
	queue_redraw()


func _draw() -> void:
	for k in 7:
		var f := fmod(_t * 0.7 + k * 0.143, 1.0)
		var z := 0.1 + f * 0.8
		var x := pow(sin(PI * z), 0.72) * LARG * 0.44 * _abre * (1.0 if k % 2 == 0 else -1.0)
		draw_circle(Vector2(x + sin(_t * 3.0 + k) * 3.0, -z * ALTO), 1.5 * (1.0 - f) + 0.4, Color(cor.lightened(0.5), (1.0 - f) * _abre * 0.8))


# ------------------------------------------------------------ atravessar
## O jogador entra no portal `daqui` (os pés dele, px; Vector2.INF = abre um ao lado dele), chega em `para` (px) e sai pelo de lá.
## `solto` já aberto (a volta para casa) é aproveitado. Enquanto dura, `pl.travessia` não é nulo: não anda, não apanha.
static func passar(pl, para: Vector2, c: Color, daqui := Vector2.INF, solto: Node2D = null) -> void:
	if pl.travessia != null:
		return
	var no: Node2D = load("res://scripts/world/travessia.gd").Passagem.new()
	no.pl = pl
	no.para = para
	no.cor = c
	no.portal = solto
	no.entrada = daqui
	pl.travessia = no
	pl.get_parent().add_child(no)


class Passagem extends Node2D:
	const T := preload("res://scripts/world/travessia.gd")
	var pl
	var para := Vector2.ZERO
	var entrada := Vector2.INF
	var cor := Color.WHITE
	var portal: Node2D
	var clarao := 0.0      # o portal fixo lê: quem passa acende o véu
	var _fase := 0
	var _t := 0.0
	var _anda := false
	var _de := Vector2.ZERO
	var _camadas := 0
	var _mascara := 0

	func _ready() -> void:
		pl.target = null
		pl.velocity = Vector2.ZERO
		_camadas = pl.collision_layer
		_mascara = pl.collision_mask
		pl.collision_mask = 0
		_de = pl.global_position
		if portal == null and entrada == Vector2.INF:
			portal = T.abrir(get_parent(), T.ao_lado(pl), cor)
			portal.crescer(1.0, T.ABRIR)
		else:
			_fase = 1
		if portal != null:
			entrada = portal.position

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(pl) or pl.dead:
			_acabar()
			return
		_t += delta
		pl.velocity = Vector2.ZERO
		_anda = false
		match _fase:
			0:
				pl.facing = Iso.dir_from_vector(entrada - _de)
				if _t >= T.ABRIR * 0.8:
					_fase = 1
					_t = 0.0
			1:
				var k := clampf(_t / T.ANDAR, 0.0, 1.0)
				pl.global_position = _de.lerp(entrada + Vector2(0, -1), k)
				_sumir(smoothstep(0.35, 1.0, k))
				_anda = true
				clarao = k * k
				if portal != null and is_instance_valid(portal):
					portal.brilho(k * k)
				if k >= 1.0:
					_chegar()
			2:
				if _t >= T.ABRIR * 0.55:
					_fase = 3
					_t = 0.0
			3:
				var k := clampf(_t / T.ANDAR, 0.0, 1.0)
				pl.global_position = portal.position.lerp(para, k)
				_sumir(1.0 - smoothstep(0.0, 0.65, k))
				_anda = true
				portal.brilho((1.0 - k) * (1.0 - k))
				if k >= 1.0:
					_acabar()
					return
		pl.visual.tick(delta, pl.facing, "walk" if _anda else "idle", 90.0 if _anda else 0.0)

	func _chegar() -> void:
		if portal != null and is_instance_valid(portal):
			portal.brilho(0.0)
			portal.fechar(0.12)
		pl.foe = null
		clarao = 0.0
		portal = T.abrir(get_parent(), para + Vector2(0, -16), cor)
		portal.crescer(1.0, T.ABRIR)
		pl.global_position = portal.position
		pl.facing = "S"
		pl.reset_physics_interpolation()
		if pl.camera:
			pl.camera.reset_smoothing()
		_fase = 2
		_t = 0.0

	## Encolhe e clareia até sumir no véu.
	func _sumir(k: float) -> void:
		pl.modulate = Color(1.0 + 0.6 * k, 1.0 + 0.6 * k, 1.0 + 0.7 * k, 1.0 - k)

	func _acabar() -> void:
		if portal != null and is_instance_valid(portal):
			portal.fechar(0.10)
		if is_instance_valid(pl):
			pl.modulate = Color.WHITE
			pl.collision_mask = _mascara
			pl.travessia = null
			if _fase >= 2:
				pl.global_position = para
				pl.reset_physics_interpolation()
				# as invocações vêm junto
				var i := 0
				for sm in pl.summons.values():
					if is_instance_valid(sm) and not sm.dead:
						sm.global_position = pl.global_position + Vector2(-40 + 80 * (i % 2), 14 + 14 * i)
						i += 1
				pl.save()
		queue_free()


## Lugar livre ao lado do jogador para o portal dele: para onde está virado, senão o outro lado.
static func ao_lado(pl) -> Vector2:
	var s := -1.0 if str(pl.facing).ends_with("W") else 1.0
	for v: Vector2 in [Vector2(46 * s, -6), Vector2(-46 * s, -6), Vector2(0, -22), Vector2(0, 0)]:
		var q := PhysicsPointQueryParameters2D.new()
		q.position = pl.global_position + v
		q.collision_mask = 1
		q.exclude = [pl.get_rid()]
		if pl.get_world_2d().direct_space_state.intersect_point(q, 1).is_empty():
			return pl.global_position + v
	return pl.global_position


## Outro jogador sumiu daqui e apareceu longe: ele passou por um portal. Mostra um fechando e outro na chegada.
static func de_outro(pai: Node, de: Vector2, ate: Vector2, c: Color) -> void:
	for x: Vector2 in [de, ate + Vector2(0, -16)]:
		var p := abrir(pai, x, c)
		p.crescer(1.0, ABRIR * 0.6)
		p.fechar(ABRIR + 0.35)
