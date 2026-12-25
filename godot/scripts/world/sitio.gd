extends Node2D
## O que se vê de um criadouro de aranhas ou de uma plantação de papiro: terreiro, cerca com teias, as aranhas do jogador
## tecendo nas armações, colmeias, fardos de seda; canteiros alagados com o papiro no ponto em que está, espantalho.
## Só existe desenhado com o jogador por perto. Sem class_name: quem usa faz preload.

const OBJ := "res://assets/objetos/"
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Livros := preload("res://scripts/game/livros.gd")
const Lida_ := preload("res://scripts/game/lida.gd")
const PERTO := 24.0
const LONGE := 32.0
const PRUMO := Vector2(0.0, 42.6)   # pixels de um metro para cima
const LADO_X := Vector2(34.8, 17.4) # pixels de um metro no eixo x do mapa

static var _anc := {}
static var _mat := {}

var tipo := "criadouro"
var lugar := 0
var meia := 2.5            # metade do lado, em quadrados
var parceiro: Node2D       # a estação (oficina.gd) que abre o painel
var fantasma := false      # só a prévia de quem está escolhendo o lugar
var _montado := false
var _partes: Node2D
var _t := 0.0
var _molduras: Array = []  # [teia, quanto dela está feito (0 a 1), quanto mostra]
var vazias := {}           # armações que o jogador acabou de colher (game/lida.gd)
var _bichos: Array = []
var _colmeias: Array = []
var _fardos: Array = []
var _canteiros: Array = [] # [chão, planta, planta, chave mostrada, estágio]


func _ready() -> void:
	y_sort_enabled = true
	if fantasma:
		_montar()
		set_process(false)
		return
	add_to_group("sitios")
	_t = randf() * 0.4
	_muros()


static func ancora(nome: String) -> Vector2:
	if _anc.is_empty():
		_anc = JSON.parse_string(FileAccess.get_file_as_string(OBJ + "ancoras.json"))
	var a: Array = _anc.get(nome, [0, 0])
	return Vector2(float(a[0]), float(a[1]))


static func desenho(nome: String, g := Vector2.ZERO, esc := 0.5, flip := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(OBJ + nome + ".png")
	s.centered = false
	s.offset = -ancora(nome)
	s.scale = Vector2(-esc if flip else esc, esc)
	s.position = Iso.to_screen(g)
	return s


func _por(nome: String, g: Vector2, esc := 0.5, flip := false) -> Sprite2D:
	var s := desenho(nome, g, esc, flip)
	_partes.add_child(s)
	return s


## A cerca segura quem passa; a entrada fica no meio do lado de baixo.
func _muros() -> void:
	var corpo := StaticBody2D.new()
	corpo.collision_mask = 0
	var m := meia
	for par in [[Vector2(-m, -m), Vector2(m, -m)], [Vector2(m, -m), Vector2(m, m)], [Vector2(-m, -m), Vector2(-m, m)], [Vector2(-m, m), Vector2(-0.45, m)], [Vector2(0.45, m), Vector2(m, m)]]:
		var a: Vector2 = par[0]
		var b: Vector2 = par[1]
		var n := (b - a).normalized().orthogonal() * 0.07
		var f := CollisionPolygon2D.new()
		f.polygon = PackedVector2Array([Iso.to_screen(a + n), Iso.to_screen(b + n), Iso.to_screen(b - n), Iso.to_screen(a - n)])
		corpo.add_child(f)
	add_child(corpo)


func dentro(g: Vector2) -> bool:
	var d := (g - Iso.to_grid(global_position)).abs()
	return d.x <= meia and d.y <= meia


func _dono() -> Node2D:
	return get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.4
	var pl := _dono()
	if pl == null:
		return
	var d := Rules.gdist(pl.global_position, global_position)
	if _montado and d > LONGE:
		_partes.queue_free()
		_partes = null
		_montado = false
		for l in [_molduras, _bichos, _colmeias, _fardos, _canteiros]:
			l.clear()
	elif not _montado and d < PERTO:
		_montar()
	if _montado:
		atualizar(pl)


func _montar() -> void:
	_montado = true
	_partes = Node2D.new()
	_partes.y_sort_enabled = true
	add_child(_partes)
	var n := int(meia * 2.0)
	for i in n:
		var u := -meia + 0.5 + i
		_por("faz_cerca_x%d" % (i % 3), Vector2(u, -meia))
		_por("faz_cerca_y%d" % ((i + 1) % 3), Vector2(-meia, u))
		_por("faz_cerca_y%d" % (i % 3), Vector2(meia, u))
		if i == n / 2:
			_por("faz_portao_x", Vector2(u, meia))
		else:
			_por("faz_cerca_x%d" % ((i + 2) % 3), Vector2(u, meia))
	if tipo == "criadouro":
		_montar_criadouro()
	else:
		_montar_plantacao()


func atualizar(pl: Node2D) -> void:
	if not _montado:
		return
	if tipo == "criadouro":
		if Aranhas.lugares(pl).has(lugar):
			_ver_criadouro(pl)
	elif Livros.lugares(pl).has(lugar):
		_ver_plantacao(pl)


# ------------------------------------------------------------ criadouro
const FILAS := [-1.75, -0.65, 0.45]
const COLUNAS := [-1.55, -0.35, 0.85]


func _montar_criadouro() -> void:
	var chao := _por("faz_chao", Vector2.ZERO, 1.0)
	chao.z_index = -3
	for y: float in FILAS:
		for x: float in COLUNAS:
			_por("faz_armacao_x", Vector2(x, y))
			var teia := _por("faz_teia_x6", Vector2(x, y + 0.02))
			teia.visible = false
			teia.material = _tecido()
			_molduras.append([teia, -1.0, 0.0])
	_por("faz_casulo", Vector2(1.55, 1.75))
	_por("faz_casulo", Vector2(-2.0, 1.2), 0.45, true)
	_por("faz_ovos", Vector2(-2.05, 0.35))
	_por("faz_ovos", Vector2(1.9, 2.05), 0.42, true)
	_saco = _por("faz_ovos", NINHO, 0.17)
	_saco.visible = false
	_casal = ""
	for i in 6:
		var c := _por("faz_colmeia", Vector2(2.05, -2.0 + i * 0.62), 0.46, i % 2 == 1)
		c.visible = false
		var ab := Abelhas.new()
		ab.fase = i * 1.7
		c.add_child(ab)
		_colmeias.append(c)
	for i in 6:
		var f := _por("faz_fardo", Vector2(-1.75 + (i % 3) * 0.42, 1.6 + (i / 3) * 0.42), 0.5, i % 2 == 1)
		f.visible = false
		_fardos.append(f)


func _ver_criadouro(pl) -> void:
	_relogio -= 0.4
	if _relogio <= 0.0 and Lida_.de(pl) == null:      # de perto, o tempo do ninho e das teias anda a cada segundo
		_relogio = 1.0
		Aranhas.atualizar(pl)
	var f: Dictionary = Aranhas._fazenda(pl, lugar)
	var lista: Array = f.aranhas
	var comem: Array = Aranhas.alimentadas(pl, lugar)
	var prontas := 0
	for k in f.teias:
		prontas += int(f.teias[k])
	for i in _colmeias.size():
		_colmeias[i].visible = i < f.colmeias.size()
	for i in _fardos.size():
		_fardos[i].visible = prontas > i * 6 + 9
	# as aranhas: a mesma lista do save, cada uma pelo número dela
	Aranhas.arrumar(f)
	var primeira := _bichos.is_empty()
	var ficam := {}
	for a: Array in lista:
		ficam[int(a[3])] = true
	var nasceu := false
	for i in lista.size():
		if bicho(int(lista[i][3])) == null and float(lista[i][1]) < -Aranhas.CRESCE + 8.0:
			nasceu = not primeira
	for b: Bicho in _bichos.duplicate():
		if not ficam.has(b.numero):      # o macho morre no ninho; a mais fraca vai embora; a solta também
			_bichos.erase(b)
			if nasceu and b.macho and str(b.numero) == _casal.get_slice(" ", 1):
				b.morrer()
			else:
				b.ir_embora()
	if nasceu:
		_abrir_casulo()
	for i in lista.size():
		var a: Array = lista[i]
		var b := bicho(int(a[3]))
		if b == null:
			b = Bicho.new()
			b.numero = int(a[3])
			b.macho = int(a[2]) == 1
			b.sitio = self
			b.casa = i % _molduras.size()
			_partes.add_child(b)
			b.vestir(int(a[0]), float(a[1]) < 0.0, nasceu and float(a[1]) < 0.0)
			_bichos.append(b)
		b.casa = i % _molduras.size()
		b.com_fome = not comem.has(i)
		b.crescer(clampf(1.0 + float(a[1]) / Aranhas.CRESCE, 0.0, 1.0))
	_ver_ninho(f, primeira)
	# as teias: primeiro as prontas; nas outras armações, o quanto a aranha dali já teceu
	var cheias := teias_cheias(prontas)
	for i in _molduras.size():
		var feito := 0.0
		if cheias.has(i):
			feito = 1.0
		else:
			for j in range(i, lista.size(), _molduras.size()):
				if comem.has(j) and float(lista[j][1]) >= 0.0:
					feito = maxf(feito, 0.04 + 0.95 * float(lista[j][1]) / Aranhas.tempo_teia(int(lista[j][0])))
		if not _enrolando.has(i):
			_mostrar_teia(i, feito, 0.9)


## Armações com teia pronta: as primeiras, menos as que o jogador acabou de colher.
func teias_cheias(prontas: int) -> Array:
	return range(_molduras.size()).filter(func(i): return not vazias.has(i)).slice(0, prontas)


static func armacao(i: int) -> Vector2:
	return Vector2(COLUNAS[i % 3], FILAS[i / 3])


var _enrolando := {}

# ------------------------------------------------------------ ninho
## Onde os casais se encontram e o casulo de ovos cresce.
const NINHO := Vector2(1.0, 1.25)
var _saco: Sprite2D
var _casal := ""          # quem está no ninho agora
var _relogio := 0.0


func bicho(numero: int) -> Bicho:
	for b: Bicho in _bichos:
		if b.numero == numero:
			return b
	return null


## Casal novo: dançam, cruzam e ela põe os ovos. O casulo cresce com o tempo e, no fim, os dois voltam para perto dele.
func _ver_ninho(f: Dictionary, primeira: bool) -> void:
	var n: Dictionary = f.get("ninho", {})
	var quem := "%d %d" % [int(n.f), int(n.m)] if not n.is_empty() else ""
	if quem != _casal:
		_casal = quem
		if quem != "" and not primeira and float(n.t) < 40.0:
			var ela := bicho(int(n.f))
			var ele := bicho(int(n.m))
			if ela != null and ele != null:
				ela.par = ele
				ele.par = ela
				ela.chamar("namoro", NINHO)
				ele.chamar("namoro", NINHO + Vector2(-0.55, 0.1))
	if n.is_empty():
		if _saco.visible and not _saco.has_meta("abre"):
			_saco.visible = false
		return
	var dur := Aranhas.tempo_ninho(int(n.faixa))
	var ela2 := bicho(int(n.f))
	var cruzando: bool = ela2 != null and (ela2._estado == "namoro" or ela2._quer == "namoro")
	if cruzando:
		return
	_saco.visible = true
	_saco.scale = Vector2.ONE * lerpf(0.16, 0.5, clampf(float(n.t) / dur, 0.0, 1.0))
	if dur - float(n.t) < 12.0 and dur > 60.0:
		var ele2 := bicho(int(n.m))
		if ela2 != null and ele2 != null and ele2._estado != "vigia" and ele2._quer != "vigia":
			ela2.chamar("vigia", NINHO + Vector2(0.42, 0.0))
			ele2.chamar("vigia", NINHO + Vector2(-0.42, 0.12))


## Ela pôs os ovos.
func botou() -> void:
	_saco.visible = true
	_saco.scale = Vector2.ONE * 0.02
	_saco.create_tween().tween_property(_saco, "scale", Vector2.ONE * 0.17, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## O casulo treme, rasga e os filhotes saem.
func _abrir_casulo() -> void:
	_saco.visible = true
	_saco.scale = Vector2.ONE * 0.5
	_saco.set_meta("abre", true)
	var tw := _saco.create_tween()
	for i in 9:
		tw.tween_property(_saco, "rotation", (0.09 if i % 2 == 0 else -0.09) * (0.4 + i * 0.1), 0.13)
	tw.tween_callback(_fiapos)
	tw.tween_property(_saco, "scale", Vector2(0.62, 0.05), 0.25)
	tw.tween_callback(func():
		_saco.visible = false
		_saco.rotation = 0.0
		_saco.remove_meta("abre"))


func _fiapos() -> void:
	var p := CPUParticles2D.new()
	p.texture = load("res://assets/itens/mat/frag.png")
	p.one_shot = true
	p.emitting = true
	p.explosiveness = 0.95
	p.amount = 16
	p.lifetime = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 75.0
	p.gravity = Vector2(0, 90)
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 70.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.07
	p.color = Color(0.86, 0.86, 0.80, 0.85)
	p.position = Iso.to_screen(NINHO) + Vector2(0, -10)
	p.z_index = 2
	add_child(p)
	p.finished.connect(p.queue_free)



## A teia vai até este tanto, devagar; na primeira vez já aparece como está.
func _mostrar_teia(i: int, feito: float, seg: float) -> void:
	var m: Array = _molduras[i]
	if is_equal_approx(m[1], feito):
		return
	var s: Sprite2D = m[0]
	var primeira: bool = m[1] < 0.0
	m[1] = feito
	var passa := func(v: float):
		m[2] = v
		s.visible = v > 0.005
		(s.material as ShaderMaterial).set_shader_parameter("feito", v)
	if primeira or fantasma:
		passa.call(feito)
		return
	if s.has_meta("tw") and is_instance_valid(s.get_meta("tw")):
		(s.get_meta("tw") as Tween).kill()
	var tw := s.create_tween()
	s.set_meta("tw", tw)
	tw.tween_method(passa, float(m[2]), feito, seg)


## Até onde a espiral desta armação já chegou, em metros a partir do meio (-1 = pronta ou vazia).
func frente(i: int) -> float:
	var v := float(_molduras[i][2]) if i < _molduras.size() else 1.0
	return clampf(0.72 * inverse_lerp(0.12, 1.0, v), 0.07, 0.66) if v > 0.03 and v < 0.985 else -1.0


## O jogador corta a teia: ela se desfaz da borda para o meio.
func enrolar(i: int, seg: float) -> void:
	vazias[i] = true
	if not _montado:
		return
	_enrolando[i] = true
	_mostrar_teia(i, 0.0, seg)
	get_tree().create_timer(seg + 0.05).timeout.connect(func(): _enrolando.erase(i))


## E vira um novelo que pula para a mochila.
func novelo(i: int, pl: Node2D) -> void:
	if _montado:
		_voar("faz_ovos", armacao(i) + Vector2(0, 0.05), -44.0, pl, 0.2, 0)


## Uma peça do sítio salta até o jogador e some.
func _voar(nome: String, g: Vector2, alto: float, pl: Node2D, esc: float, giro: int, mat: Material = null) -> void:
	var s := desenho(nome, Vector2.ZERO, esc)
	s.material = mat
	s.z_index = 3
	add_child(s)
	var de := Iso.to_screen(g) + Vector2(0, alto)
	s.position = de
	var tw := s.create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(pl):
			var ate: Vector2 = pl.global_position - global_position + Vector2(0, -44)
			s.position = de.lerp(ate, k * k) + Vector2(0, -38.0 * sin(k * PI))
			s.rotation = giro * k * 1.3
			s.scale = Vector2.ONE * esc * (1.0 - 0.6 * k), 0.0, 1.0, 0.55)
	tw.tween_callback(s.queue_free)


## A teia é tecida de verdade: primeiro os raios, depois a espiral, do meio para a borda, e o fio novo brilha.
const TECIDO := "shader_type canvas_item;
uniform sampler2D raios : filter_linear;
uniform float feito = 0.0;
uniform vec2 meio;          // o meio da teia, em pixels da figura
uniform vec2 desvio;        // de um pixel desta figura para o mesmo lugar na dos raios
void fragment() {
	vec2 tam = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = UV * tam;
	vec2 d = px - meio;
	float x = d.x / 69.6;
	float y = (x * 34.8 - d.y) / 85.2;
	float r = length(vec2(x, y)) / 0.76;
	float volta = r - (atan(y, x) / 6.28318 + 0.5) * 0.09;
	vec2 uv2 = (px + desvio) / vec2(textureSize(raios, 0));
	vec4 fio = texture(raios, uv2);
	fio *= step(0.0, min(uv2.x, uv2.y)) * step(max(uv2.x, uv2.y), 1.0) * step(r, feito / 0.12);
	float f = (feito - 0.12) / 0.88 * 1.04;
	float tem = feito >= 0.985 ? 1.0 : 1.0 - smoothstep(f - 0.015, f + 0.005, volta);
	vec4 c = texture(TEXTURE, UV);
	c.a *= tem * step(0.12, feito);
	vec4 s = c.a > fio.a ? c : fio;
	float novo = feito < 0.985 ? smoothstep(0.09, 0.0, abs(volta - f)) * step(volta, f) : 0.0;
	s.rgb += novo * (0.25 + 0.25 * sin(TIME * 5.0 + r * 20.0)) * vec3(0.8, 0.9, 1.0);
	COLOR = s;
}"


static func _tecido() -> ShaderMaterial:
	if not _mat.has("tecido"):
		var sh := Shader.new()
		sh.code = TECIDO
		_mat["tecido"] = sh
	var m := ShaderMaterial.new()
	m.shader = _mat["tecido"]
	m.set_shader_parameter("raios", load(OBJ + "faz_teia_x1.png"))
	m.set_shader_parameter("meio", ancora("faz_teia_x6") - PRUMO * 1.03 / 0.5)
	m.set_shader_parameter("desvio", ancora("faz_teia_x1") - ancora("faz_teia_x6"))
	return m


## Uma aranha do criadouro: desce, anda pelo terreiro, volta para a armação dela e tece em espiral.
class Bicho extends Node2D:
	const VEL := 0.75       # quadrados por segundo
	var sitio: Node2D
	var casa := 0
	var faixa := 0
	var com_fome := false
	var _sp: AnimatedSprite2D
	var _sombra: Sprite2D
	var _g := Vector2.ZERO
	var _alvo := Vector2.ZERO
	var _estado := "parada"
	var _t := 0.0
	var _ang := 0.0
	var _raio := 0.0
	var _alto := Vector2.ZERO
	var _acc := 0.0
	var _dir := "S"
	var numero := 0
	var macho := false
	var filhote := false
	var par: Bicho
	var _quer := ""         # o que vai fazer quando chegar aonde foi chamada
	var _cena := 0.0
	var _esc := 1.0
	var _brilho: Sprite2D

	func vestir(f: int, jovem := false, no_ninho := false) -> void:
		var primeira := faixa == 0
		faixa = f
		filhote = jovem
		var t: String = Aranhas.TIPOS.find_key(f)
		var mt: Dictionary = Monster.TYPES[t]
		var it := Actor.sprite_body(str(mt.sprite))
		if _sp == null:
			_sombra = Sprite2D.new()
			_sombra.texture = LightKit.radial()
			_sombra.modulate = Color(0, 0, 0, 0.5)
			_sombra.scale = Vector2(0.17, 0.08)
			_sombra.material = null
			add_child(_sombra)
			_sp = AnimatedSprite2D.new()
			add_child(_sp)
		_sp.sprite_frames = it.sprite_frames
		_sp.offset = it.anchor
		_esc = it.sprite_scale * (0.62 if f == 1 else 0.78) * float(Monster.TAM_SEXO[int(macho)])
		_sp.scale = Vector2.ONE * _esc
		var c: Array = mt.colors.get("tinta", [1, 1, 1])
		_sp.self_modulate = Color(float(c[0]), float(c[1]), float(c[2])) * (Monster.COR_SEXO[int(macho)] as Color)
		if jovem:
			_g = NINHO if no_ninho else Vector2(randf_range(-1.8, 1.6), randf_range(0.9, 2.0))
			_comecar("andando")
			if no_ninho:
				visible = false
				get_tree().create_timer(1.3).timeout.connect(func(): visible = true)
		elif primeira:
			_g = _pe_da_casa()
			_comecar("tecendo")
			_raio = randf_range(0.15, 0.7)
			_t = randf_range(2.0, 14.0)
			_ang = randf() * TAU

	func _pe_da_casa() -> Vector2:
		return Vector2(COLUNAS[casa % 3], FILAS[casa / 3]) + Vector2(0.0, 0.09)

	## O filhote cresce aos poucos até o tamanho de adulto.
	func crescer(u: float) -> void:
		filhote = u < 1.0
		_sp.scale = Vector2.ONE * _esc * lerpf(0.30, 1.0, u)
		_sombra.scale = Vector2(0.17, 0.08) * lerpf(0.35, 1.0, u)

	## Vai até `onde` e lá começa `que` ("namoro", "vigia").
	func chamar(que: String, onde: Vector2) -> void:
		_quer = que
		_alvo = onde
		_cena = 0.0
		if _alto != Vector2.ZERO:
			_estado = "descendo"
		else:
			_estado = "indo"

	func morrer() -> void:
		_estado = "morte"
		_t = 0.0
		_alto = Vector2.ZERO
		if _sp.sprite_frames.has_animation("death_" + _dir):
			_sp.sprite_frames.set_animation_loop("death_" + _dir, false)
			_sp.play("death_" + _dir, 0.6)
		var tw := create_tween()
		tw.tween_interval(6.0)
		tw.tween_property(self, "modulate:a", 0.0, 2.0)
		tw.tween_callback(queue_free)

	func ir_embora() -> void:
		chamar("sai", Vector2(0.0, sitio.meia + 0.6))

	func _comecar(e: String) -> void:
		if _quer != "" and e == "andando":
			_estado = "indo"
			return
		_estado = e
		match e:
			"tecendo":
				_t = randf_range(9.0, 18.0)
				_raio = 0.62
			"andando":
				_alvo = Vector2(randf_range(-2.1, 1.8), randf_range(0.8, 2.2)) if randf() < 0.75 else Vector2(1.45, randf_range(-2.0, 1.0))
			"voltando":
				_alvo = _pe_da_casa()
			"parada":
				_t = randf_range(1.5, 5.0)

	func _process(delta: float) -> void:
		# a animação roda a 20 quadros por segundo: sobra e pesa menos
		_acc += delta
		if _acc < 0.05:
			return
		var dt := minf(_acc, 0.2)
		_acc = 0.0
		var antes := position + _alto
		if _estado == "morte":
			return
		match _estado:
			"indo":
				_g = _g.move_toward(_alvo, VEL * 1.5 * dt)
				if _g == _alvo:
					_estado = _quer
					_quer = ""
					_cena = 0.0
					if _estado == "sai":
						create_tween().tween_property(self, "modulate:a", 0.0, 0.7).finished.connect(queue_free)
			"sai":
				pass
			"vigia":
				_cena += dt
				if _cena > 40.0:
					_comecar("andando")
			"namoro":
				_namorar(dt)
			"tecendo":
				if com_fome:
					_comecar("andando")
				else:
					_tecer(dt)
			"subindo", "descendo":
				_alto = _alto.move_toward(Vector2.ZERO if _estado == "descendo" else _na_teia(), 34.0 * dt)
				if _estado == "descendo" and _alto == Vector2.ZERO:
					_comecar("andando")
				elif _estado == "subindo" and _alto.distance_to(_na_teia()) < 1.0:
					_comecar("tecendo")
			"parada":
				_t -= dt
				if _t <= 0.0:
					_comecar("andando" if com_fome or filhote or randf() < 0.45 else "voltando")
			_:
				_g = _g.move_toward(_alvo, VEL * dt * (0.55 if com_fome else 1.0))
				if _g == _alvo:
					if _estado == "voltando":
						_estado = "subindo"
						_raio = 0.62
						_ang = -PI * 0.5
					else:
						_comecar("parada")
		position = Iso.to_screen(_g)
		_sp.position = _alto
		_sombra.visible = _alto == Vector2.ZERO
		var v := position + _alto - antes
		if v.length() > 0.05:
			_dir = Iso.dir_from_vector(v)
		var nm := ("walk_" if v.length() > 0.05 else "idle_") + _dir
		if _sp.animation != nm or not _sp.is_playing():
			_sp.play(nm, 1.0)

	## Ele dança em volta dela, chegando perto; depois os dois se juntam e ela põe os ovos.
	func _namorar(dt: float) -> void:
		_cena += dt
		if not is_instance_valid(par) or par._estado != "namoro":
			if _cena > 14.0:
				_alto = Vector2.ZERO
				_comecar("andando")
			elif _cena < 9.0:
				_cena = minf(_cena, 0.1) if is_instance_valid(par) and par._estado in ["indo", "descendo"] else _cena
			return
		if not macho:
			_cena = par._cena
			_dir = Iso.dir_from_vector(par.position - position) if par.position.distance_to(position) > 6.0 else _dir
			if _cena > 9.0:
				_alto = Vector2(sin(_cena * 26.0) * 0.6, 0.0)
			if _cena >= 14.0:
				_alto = Vector2.ZERO
				par._alto = Vector2.ZERO
				par._luz(false)
				sitio.botou()
				par._comecar("andando")
				_comecar("andando")
			return
		if _cena < 9.0:
			var a := PI + _cena * 1.35 + 0.35 * sin(_cena * 5.0)
			_g = NINHO + Vector2.from_angle(a) * lerpf(0.60, 0.20, _cena / 9.0)
		else:
			_g = _g.move_toward(NINHO + Vector2(0.03, 0.03), dt * 0.6)
			_alto = Vector2(sin(_cena * 26.0) * 0.8, -6.0 * clampf(_cena - 9.0, 0.0, 1.0))
			_luz(true)

	func _luz(liga: bool) -> void:
		if liga and _brilho == null:
			_brilho = Sprite2D.new()
			_brilho.texture = LightKit.radial()
			_brilho.modulate = Color(0.85, 0.10, 0.12, 0.0)
			_brilho.scale = Vector2(0.42, 0.24)
			_brilho.show_behind_parent = true
			add_child(_brilho)
		if _brilho != null:
			_brilho.modulate.a = (0.28 + 0.16 * sin(_cena * 5.0)) if liga else 0.0

	func _na_teia() -> Vector2:
		var x := cos(_ang) * _raio
		return LADO_X * x - PRUMO * (1.03 - sin(_ang) * _raio * 0.92)

	## Na ponta da espiral, volta a volta, com paradinhas para colar o fio; com a teia pronta, passeia pela borda.
	func _tecer(dt: float) -> void:
		_t -= dt
		var f: float = sitio.frente(casa)
		if fmod(_t, 1.6) > 0.35:
			_ang += dt * (0.55 if f >= 0.0 else 0.2) / maxf(_raio, 0.14)
			_raio = move_toward(_raio, f if f >= 0.0 else 0.62, dt * 0.25)
		_alto = _alto.move_toward(_na_teia(), 60.0 * dt)
		if _t <= 0.0:
			_estado = "descendo"


## Abelhas em volta de uma colmeia (pontos de cera, de dois pixels, com o brilho da asa).
class Abelhas extends Node2D:
	var fase := 0.0
	var altura := -118.0
	var _acc := 0.0

	func _process(delta: float) -> void:
		_acc += delta
		if _acc > 0.05 and is_visible_in_tree():
			fase += _acc
			_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		for i in 6:
			var a := fase * (1.7 + i * 0.27) + i * 1.9
			var p := Vector2(cos(a) * (34.0 + i * 5.0), altura + sin(a * 1.6 + i) * 30.0)
			draw_circle(p, 3.2, Color(0.16, 0.09, 0.02))
			draw_circle(p + Vector2(1.2, -0.4), 2.2, Color(1.0, 0.72, 0.16))
			draw_circle(p + Vector2(-1.0, -3.4), 2.0, Color(0.9, 0.95, 1.0, 0.45 + 0.3 * sin(fase * 40.0 + i)))


# ------------------------------------------------------------ plantação
const LINHAS := 6
const VENTO := "shader_type canvas_item;
uniform vec3 tinta = vec3(1.0);
uniform float forca = 0.0;
uniform float toda = 0.0;      // doente ou morta: a cor toma a planta inteira
uniform float murcha = 0.0;    // e ela pende para o lado
void vertex() {
	VERTEX.x += pow(1.0 - UV.y, 2.0) * murcha * 90.0;
	VERTEX.y += pow(1.0 - UV.y, 2.0) * murcha * 60.0;
	float f = MODEL_MATRIX[3].x * 0.013 + MODEL_MATRIX[3].y * 0.021;
	VERTEX.x += (sin(TIME * 1.25 + f) * 7.0 + sin(TIME * 2.9 + f * 3.0) * 2.5) * (1.0 - murcha * 0.7) * pow(1.0 - UV.y, 1.6);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.32, 0.56, 0.12));
	// a cor da faixa entra mais nas umbelas (em cima) que nas hastes
	c.rgb = mix(c.rgb, l * tinta * 2.1, forca * max(toda, smoothstep(0.95, 0.35, UV.y)));
	COLOR = c;
}"


static func _vento(faixa: int, saude := 0) -> ShaderMaterial:
	if saude > 0:
		var base := _vento(faixa)
		var ch := "ruim%d" % saude
		if not _mat.has(ch):
			var r := base.duplicate() as ShaderMaterial
			r.set_shader_parameter("tinta", Vector3(1.55, 1.05, 0.16) if saude == 1 else Vector3(0.62, 0.40, 0.24))
			r.set_shader_parameter("forca", 0.92)
			r.set_shader_parameter("toda", 1.0)
			r.set_shader_parameter("murcha", 0.35 if saude == 1 else 1.0)
			_mat[ch] = r
		return _mat[ch]
	if not _mat.has(faixa):
		if not _mat.has("sh"):
			var sh := Shader.new()
			sh.code = VENTO
			_mat["sh"] = sh
		var m := ShaderMaterial.new()
		m.shader = _mat["sh"]
		var c := Loot.cor("papiro_%d" % faixa)
		m.set_shader_parameter("tinta", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("forca", 0.0 if faixa <= 30 else 0.72)
		_mat[faixa] = m
	return _mat[faixa]


## Lugar do canteiro `i`: enche da fileira do portão para a do fundo, do meio para as pontas.
static func canteiro(i: int) -> Vector2:
	var col: int = [2, 3, 1, 4, 0, 5][i % LINHAS]
	return Vector2(col - 2.5, 2.5 - i / LINHAS)


func _montar_plantacao() -> void:
	for i in LINHAS * LINHAS:
		var g := canteiro(i)
		var chao := _por("pap_seco", g)
		chao.z_index = -3
		var a := _por("pap_0_0", g + Vector2(-0.20, -0.16), 0.46, i % 2 == 1)
		var b := _por("pap_1_0", g + Vector2(0.20, 0.18), 0.46, i % 3 == 1)
		a.visible = false
		b.visible = false
		_canteiros.append([chao, a, b, "", -1])
	_por("pap_espantalho", Vector2(0.0, -0.02), 0.5)


func _ver_plantacao(pl) -> void:
	var plantio: Dictionary = Livros._plantio(pl, lugar)
	Livros.arrumar(plantio)
	var lista := {}
	for q: Array in plantio.canteiros:
		lista[int(q[5])] = q
	var total := Livros.canteiros(pl)
	for i in _canteiros.size():
		var c: Array = _canteiros[i]
		var est := -1
		var faixa := 0
		var f := 0.0
		var saude := 0
		var adubo := 0
		if lista.has(i):
			faixa = int(lista[i][0])
			f = clampf(float(lista[i][1]) / Livros.tempo_crescer(faixa), 0.0, 1.0)
			est = 4 if f >= 1.0 else mini(3, int(f * 4.0))
			saude = int(lista[i][3])
			adubo = int(lista[i][2])
		var chave := "%s %d %d %d %d" % [i < total, est, faixa, saude, adubo]
		var primeira: bool = c[3] == ""
		if c[3] != chave:
			c[3] = chave
			var nome := ("pap_canteiro" if i % 2 == 0 else "pap_canteiro2") if i < total else "pap_seco"
			c[0].texture = load(OBJ + nome + ".png")
			c[0].offset = -ancora(nome)
			c[0].self_modulate = [Color.WHITE, Color(0.80, 0.72, 0.64), Color(0.62, 0.52, 0.50)][clampi(adubo, 0, 2)]      # terra adubada é mais escura
			for k in 2:
				var s: Sprite2D = c[1 + k]
				s.visible = est >= 0
				if est >= 0:
					var n := "pap_%d_%d" % [(i + k * 2) % 3, est]
					s.texture = load(OBJ + n + ".png")
					s.offset = -ancora(n)
					s.material = _vento(faixa, saude)      # doente amarela, morta seca e caída
		if est >= 0:
			for k in 2:
				_crescer(c[1 + k], (i + k * 2) % 3, est, f, primeira, int(c[4]) < 0)
		c[4] = est


## A altura vai de um desenho ao outro sem salto. Semente nova brota da terra; o resto cresce devagar até o tamanho de agora.
func _crescer(s: Sprite2D, qual: int, est: int, f: float, ja: bool, brota: bool) -> void:
	var alto := func(e: int) -> float: return maxf(1.0, ancora("pap_%d_%d" % [qual, e]).y)
	var esc := 0.49
	if est < 4:
		esc = 0.46 * lerpf(1.0, 0.95 * alto.call(est + 1) / alto.call(est), clampf(f * 4.0 - est, 0.0, 1.0))
	var lado := -1.0 if s.scale.x < 0.0 else 1.0
	var quer := Vector2(lado * lerpf(0.46, esc, 0.45), esc)
	if ja or fantasma:
		s.scale = quer
	elif brota:
		s.scale = Vector2(lado * 0.2, 0.02)
		var tw := s.create_tween()
		tw.tween_property(s, "scale", quer, 1.1 if est == 0 else 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		s.set_meta("brota", Time.get_ticks_msec() + 2300)
	elif not s.scale.is_equal_approx(quer) and Time.get_ticks_msec() > int(s.get_meta("brota", 0)):
		s.create_tween().tween_property(s, "scale", quer, 0.4)


## A enxada abre a terra: torrões e respingos de água do canteiro.
func abrir_terra(i: int) -> void:
	if not _montado:
		return
	for agua in [false, true]:
		var p := CPUParticles2D.new()
		p.texture = load("res://assets/itens/mat/frag.png") if not agua else LightKit.radial()
		p.one_shot = true
		p.emitting = true
		p.explosiveness = 0.85
		p.amount = 9
		p.lifetime = 0.6
		p.direction = Vector2(0, -1)
		p.spread = 55.0
		p.gravity = Vector2(0, 260)
		p.initial_velocity_min = 35.0
		p.initial_velocity_max = 85.0
		p.angle_max = 360.0
		p.scale_amount_min = 0.02 if agua else 0.035
		p.scale_amount_max = 0.05 if agua else 0.08
		p.color = Color(0.45, 0.62, 0.62, 0.7) if agua else Color(0.34, 0.23, 0.14)
		p.position = Iso.to_screen(canteiro(i)) + Vector2(0, -3)
		p.z_index = 2
		add_child(p)
		p.finished.connect(p.queue_free)


## A foice passa: as duas touceiras tombam e voam para a mochila.
func ceifar(i: int, pl: Node2D) -> void:
	if not _montado:
		return
	var c: Array = _canteiros[i]
	for k in 2:
		_voar("pap_%d_4" % ((i + k * 2) % 3), canteiro(i) + (Vector2(-0.20, -0.16) if k == 0 else Vector2(0.20, 0.18)), 0.0, pl, 0.46, 1 if k == 0 else -1, c[1 + k].material)
