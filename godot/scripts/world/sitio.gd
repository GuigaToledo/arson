extends Node2D
## O que se vê de um criadouro de aranhas ou de uma plantação de papiro: terreiro, cerca com teias, as aranhas do jogador
## tecendo nas armações, colmeias, fardos de seda; canteiros alagados com o papiro no ponto em que está, espantalho.
## Só existe desenhado com o jogador por perto. Sem class_name: quem usa faz preload.

const OBJ := "res://assets/objetos/"
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Livros := preload("res://scripts/game/livros.gd")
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
var _molduras: Array = []  # [teia, passo mostrado]
var _bichos: Array = []
var _colmeias: Array = []
var _fardos: Array = []
var _canteiros: Array = [] # [chão, planta, planta, chave mostrada]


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
			var teia := _por("faz_teia_x1", Vector2(x, y + 0.02))
			teia.visible = false
			_molduras.append([teia, 0])
	_por("faz_casulo", Vector2(1.55, 1.75))
	_por("faz_casulo", Vector2(-2.0, 1.2), 0.45, true)
	_por("faz_ovos", Vector2(-2.05, 0.35))
	_por("faz_ovos", Vector2(1.9, 2.05), 0.42, true)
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
	# as aranhas: a mesma lista do save, uma por uma
	while _bichos.size() > lista.size():
		_bichos.pop_back().queue_free()
	for i in lista.size():
		var faixa := int(lista[i][0])
		if i >= _bichos.size():
			var b := Bicho.new()
			b.casa = i % _molduras.size()
			b.sitio = self
			_partes.add_child(b)
			b.vestir(faixa)
			_bichos.append(b)
		elif _bichos[i].faixa != faixa:
			_bichos[i].vestir(faixa)
		_bichos[i].com_fome = not comem.has(i)
	# as teias: primeiro as prontas; nas outras armações, o quanto a aranha dali já teceu
	for i in _molduras.size():
		var passo := 0
		if i < prontas:
			passo = 6
		else:
			for j in range(i, lista.size(), _molduras.size()):
				if comem.has(j):
					passo = maxi(passo, 1 + int(5.0 * float(lista[j][1]) / Aranhas.tempo_teia(int(lista[j][0]))))
		if _molduras[i][1] != passo:
			_molduras[i][1] = passo
			var s: Sprite2D = _molduras[i][0]
			s.visible = passo > 0
			if passo > 0:
				s.texture = load(OBJ + "faz_teia_x%d.png" % mini(passo, 6))
				s.offset = -ancora("faz_teia_x%d" % mini(passo, 6))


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

	func vestir(f: int) -> void:
		var primeira := faixa == 0
		faixa = f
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
		_sp.scale = Vector2.ONE * it.sprite_scale * (0.62 if f == 1 else 0.78)
		var c: Array = mt.colors.get("tinta", [1, 1, 1])
		_sp.self_modulate = Color(float(c[0]), float(c[1]), float(c[2]))
		if primeira:
			_g = _pe_da_casa()
			_comecar("tecendo")
			_raio = randf_range(0.15, 0.7)
			_t = randf_range(2.0, 14.0)
			_ang = randf() * TAU

	func _pe_da_casa() -> Vector2:
		return Vector2(COLUNAS[casa % 3], FILAS[casa / 3]) + Vector2(0.0, 0.09)

	func _comecar(e: String) -> void:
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
		match _estado:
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
					_comecar("andando" if com_fome or randf() < 0.45 else "voltando")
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

	func _na_teia() -> Vector2:
		var x := cos(_ang) * _raio
		return LADO_X * x - PRUMO * (1.03 - sin(_ang) * _raio * 0.92)

	## Da beira para o meio, volta a volta, com paradinhas para colar o fio.
	func _tecer(dt: float) -> void:
		_t -= dt
		if fmod(_t, 1.6) > 0.35:
			_ang += dt * 0.55 / maxf(_raio, 0.14)
			_raio = maxf(0.05, _raio - dt * 0.035)
			if _raio <= 0.06:
				_raio = 0.62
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
		_canteiros.append([chao, a, b, ""])
	_por("pap_espantalho", Vector2(0.0, -0.02), 0.5)


func _ver_plantacao(pl) -> void:
	var lista: Array = Livros._plantio(pl, lugar).canteiros
	var total := Livros.canteiros(pl)
	for i in _canteiros.size():
		var c: Array = _canteiros[i]
		var est := -1
		var faixa := 0
		var f := 0.0
		var saude := 0
		var adubo := 0
		if i < lista.size():
			faixa = int(lista[i][0])
			f = clampf(float(lista[i][1]) / Livros.tempo_crescer(faixa), 0.0, 1.0)
			est = 4 if f >= 1.0 else mini(3, int(f * 4.0))
			if lista[i].size() > 3:
				saude = int(lista[i][3])
				adubo = int(lista[i][2])
		var chave := "%s %d %d %d %d" % [i < total, est, faixa, saude, adubo]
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
			var esc := 0.40 + 0.10 * (1.0 if est == 4 else fmod(f * 4.0, 1.0))
			for k in 2:
				var s2: Sprite2D = c[1 + k]
				s2.scale = Vector2(signf(s2.scale.x) * esc, esc)
