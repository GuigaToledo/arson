extends Summon
## Rei do Abismo (Necromancer): invocação que segue o dono e luta com a espada de fogo. Além do golpe em arco:
## corte de fogo a distância, rugido que espanta, magia negra em área, sangue que cura e a posse de um chefe caído.
## O desenho é de world/rei_fx.gd. Por enquanto só o painel do GM chama. Sem class_name: quem usa faz preload.

const Efx := preload("res://scripts/world/rei_fx.gd")
const Possuido := preload("res://scripts/game/chefe_possuido.gd")
const MortoVivo := preload("res://scripts/game/morto_vivo.gd")
const CORPO := "res://assets/summons/rei_abismo/sprites.json"
const PONTOS := "res://data/rei_abismo_pontos.json"
const COR := Color(1.0, 0.32, 0.2)
const NIVEL_MAX := 12
const U := 234.0
const GOLPE := 1.05
const HIT := 0.5                   # a lâmina passa pela frente
const ALCANCE := 2.8               # quadrados
const LONGE := 6.5                 # até onde ele solta o corte de fogo
const RECARGA := {"corte": 5.0, "rugido": 16.0, "negra": 14.0, "cura": 22.0}
const MARGEM := 9.0                # distância em que enxerga um chefe caído

static var _pontos := {}
static var _mapa := {}             # animação montada -> [folha, quadro de cada passo]

var nivel_magia := 1
var chefe: Node2D                  # o possuído
var _cd := {"corte": 1.5, "rugido": 8.0, "negra": 3.0, "cura": 0.0}
var _chegando := true
var _chegada: Node2D
var _golpe_t := -1.0
var _rastro_fx: Node2D
var _lamina: Node2D
var _apaga := 1.0                  # fogo da espada (some enquanto ela está cravada)
var _cortes: Array = []            # meias-luas voando: {cena, dir, feridos, chao}
var _corpo_caido: Node2D
var _possuindo := 0                 # nível do chefe que está sendo tomado agora
var _caido := {}
var _olha_t := 0.0


static func criar(dono: Player, nivel := 1) -> Summon:
	if not FileAccess.file_exists(CORPO):
		return null
	var c = load("res://scripts/game/rei_abismo.gd").new()
	c.owner_p = dono
	c.els = [dono.elem_a()]
	c.nivel_magia = clampi(nivel, 1, NIVEL_MAX)
	c.display_name = "Rei do Abismo"
	c.color = COR
	c.body_path = CORPO
	c.quieto = true
	c.perto = 2.0
	return c


## No meio de um golpe ou poder a direção não muda: o desenho do corte segue a direção do começo.
func _encara() -> Node2D:
	return null if _ocupada > 0.0 else super()


## Força do chefe possuído: 50% no nível 1 da magia, 100% no 12.
func fracao() -> float:
	return 0.5 + 0.5 * float(nivel_magia - 1) / float(NIVEL_MAX - 1)


func _recalc() -> void:
	super()
	var antes := max_hp
	max_hp *= 1.25 * (1.0 + 0.06 * (nivel_magia - 1))
	hp = hp * max_hp / maxf(1.0, antes)


func power() -> float:
	return super() * (1.0 + 0.06 * (nivel_magia - 1))


func ataque_comum() -> float:
	return super.power()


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
	_montar_poses(it)
	visual.corpo_extra = it
	visual.ritmo_extra = {"golpe": 10.0 / GOLPE, "ruge": 9.0 / 1.7, "surge": 8.0 / 1.25, "ajoelha": 1.0, "possui": 10.0, "sangra": 10.0, "finca": 10.0}
	visual.ritmo_corpo = {"idle": 4.5, "walk": 8.4}
	var sp: AnimatedSprite2D = visual.layers[-1]._sprite
	var m := ShaderMaterial.new()
	m.shader = Efx.CORPO
	sp.material = m
	sp.frame_changed.connect(_quadro)
	sp.animation_changed.connect(_quadro)
	_rastro_fx = Efx.Alma.Faixa.new()
	_rastro_fx.material = Efx.Alma._mat(Efx.RASTRO)
	add_child(_rastro_fx)
	_lamina = Efx.Lamina.new()
	_lamina.fogo = 0.0
	add_child(_lamina)
	if puppet:           # espelho do Rei de outro jogador: já está de pé
		_chegando = false
		_lamina.fogo = 1.0
		_quadro()
		return
	visual.modulate.a = 0.0
	_sombra(false)
	_ocupada = 99.0
	_chegar.call_deferred()


## Poses longas feitas com os quadros das folhas: a mão erguida que oscila e a espada cravada.
static func _montar_poses(it: EquipmentItem) -> void:
	if it.animations.has("ajoelha"):
		return
	_mapa = {"ajoelha": ["surge", [0]], "possui": ["conjura", _conjura(3.5)], "sangra": ["conjura", _conjura(3.1)], "finca": ["crava", _crava(3.54)]}
	for an in _mapa:
		for d in Actor.SPRITE_DIRS:
			it.sprite_frames.add_animation(an + "_" + d)
			for q in _mapa[an][1]:
				it.sprite_frames.add_frame(an + "_" + d, it.sprite_frames.get_frame_texture(str(_mapa[an][0]) + "_" + d, q))
		it.animations.append(an)


static func _conjura(fim: float) -> Array:
	var l := []
	for i in int((fim + 0.6) * 10.0):
		var u := i / 10.0
		var f := u / 0.225 if u < 1.05 else 5.0 + 0.95 * sin((u - 1.05) * 2.6)
		l.append(int(f if u < fim else minf(8.0, 6.2 + (u - fim) / 0.225)))
	return l


static func _crava(fim: float) -> Array:
	var l := []
	for i in int((fim + 0.6) * 10.0):
		var u := i / 10.0
		var f := u / 0.211 if u < 1.0 else 5.5 + 1.4 * sin((u - 1.0) * 2.4)
		l.append(int(f if u < fim else minf(9.0, 7.0 + (u - fim) / 0.211)))
	return l


## Pontos do quadro atual, em pixels a partir do pé: ponta, base da lâmina, boca, peito, profundidade, mão.
func _ponto(an: String, d: String, q: int) -> Array:
	if _mapa.has(an):
		var l: Array = _mapa[an][1]
		q = l[clampi(q, 0, l.size() - 1)]
		an = _mapa[an][0]
	var p: Array = _pontos[an if _pontos.has(an) else "idle"][Actor.SPRITE_DIRS.find(d)]
	return p[clampi(q, 0, p.size() - 1)]


func _agora() -> Array:
	var sp: AnimatedSprite2D = visual.layers[-1]._sprite
	var nome := str(sp.animation)
	return _ponto(nome.get_slice("_", 0), nome.get_slice("_", 1), sp.frame)


func _quadro() -> void:
	if visual == null or not visual.layers.has(-1) or visual.layers[-1]._sprite == null:
		return
	var sp: AnimatedSprite2D = visual.layers[-1]._sprite
	Efx.Cova.Aj.recorte(sp)
	var at := sp.sprite_frames.get_frame_texture(sp.animation, sp.frame) as AtlasTexture
	if at != null:
		(sp.material as ShaderMaterial).set_shader_parameter("pe", (at.get_size() * 0.5 - visual.body_item.anchor - at.margin.position) / ((0.5 if Settings.is_mobile() else 1.0) * float(sp.sprite_frames.get_meta("nit", 1.0))))


func mao_no_mundo() -> Vector2:
	var p := _agora()
	return global_position + (Vector2(p[9], p[10]) if p.size() > 10 else Vector2(p[6], p[7]))


func _vivo() -> bool:
	return is_instance_valid(self) and not dead and is_inside_tree()


func _por(c: Node2D, onde: Vector2) -> Node2D:
	c.position = onde
	c.vive = _vivo
	get_parent().add_child(c)
	return c


func _brilho(par: String, v: Variant) -> void:
	(visual.layers[-1]._sprite.material as ShaderMaterial).set_shader_parameter(par, v)


# ------------------------------------------------------------ chegada
func _chegar() -> void:
	if not is_inside_tree():
		return
	facing = "SE"
	play_action("ajoelha", 3.05)
	_chegada = Efx.Chegada.new()
	_chegada.marco.connect(_marco_da_chegada)
	_por(_chegada, global_position)


func _marco_da_chegada(nome: String) -> void:
	match nome:
		"sobe":
			visual.modulate.a = 1.0
		"abre":
			play_action("surge", 1.25)
		"pulso":
			SpellArt.shake(get_parent(), 6.0, 0.45)
		"fim":
			_chegando = false
			_ocupada = 0.0
		"chao":
			_sombra(true)


## Enquanto sobe do poço ele não tem sombra no chão.
func _sombra(tem: bool) -> void:
	var l: EquipLayer = visual.layers[-1]
	l.body_colors["sem_sombra"] = not tem
	l.queue_redraw()


func _tick_chegada() -> void:
	if not is_instance_valid(_chegada):
		_chegada = null
		visual.position.y = 0.0
		_brilho("cova", Vector4.ZERO)
		_brilho("brasa", 0.0)
		_brilho("luz", 0.0)
		return
	var u: float = _chegada.t
	var no_chao: float = Efx.Chegada.NO_CHAO
	visual.position.y = 0.80 * U * (1.0 - Efx.Aju.sv(Efx.Aju.lim(u, Efx.Chegada.T0, no_chao))) if _chegando else 0.0
	_brilho("cova", Vector4(_chegada.global_position.x, _chegada.global_position.y, maxf(float(_chegada.raio), 0.02) * U, Efx.Aju.lim(u, no_chao, no_chao + 0.4)) if u < no_chao + 0.45 else Vector4.ZERO)
	_brilho("brasa", 1.0 - Efx.Aju.sv(Efx.Aju.lim(u, no_chao - 0.25, no_chao + 1.0)))
	_brilho("luz", 1.1 * (1.0 - Efx.Aju.lim(u, 3.2, 5.4)))
	_lamina.fogo = Efx.Aju.lim(u, no_chao, no_chao + 0.6)


# ------------------------------------------------------------ cada quadro
var _anim_antes := ""


func _physics_process(delta: float) -> void:
	super(delta)
	if dead:
		return
	if puppet:
		if anim == "golpe" and _anim_antes != "golpe":
			_golpe_t = 0.0
		_anim_antes = anim
		_apaga = 0.0 if anim in ["finca", "ajoelha", "surge"] else 1.0
	if _chegada != null:
		_tick_chegada()
	else:
		_lamina.fogo = move_toward(_lamina.fogo, _apaga, delta * 2.5)
	var p := _agora()
	_lamina.ponta = Vector2(p[0], p[1]) + visual.position
	_lamina.base = Vector2(p[2], p[3]) + visual.position
	move_child(_lamina, 0 if float(p[8]) > 0.18 else -1)
	if _golpe_t >= 0.0:
		_golpe_t += delta
		_desenhar_corte()
	if puppet:
		return
	_tick_cortes(delta)
	for k in _cd:
		_cd[k] -= delta * NecroEstados.ritmo(self)
	if _chegando:
		return
	_olha_t -= delta
	if _olha_t <= 0.0:
		_olha_t = 0.25
		_procurar_chefe()
		if _ocupada <= 0.0:
			_decidir()


## Qual poder usar agora. Sem nenhum pronto, fica o golpe comum de Summon (_strike).
func _decidir() -> void:
	if not _caido.is_empty():
		_possuir()
		return
	if not _ok(foe):
		return
	var perto_ := func(r: float) -> Array:
		return _candidatos().filter(func(m): return Rules.gdist(global_position, m.global_position) <= r)
	if _cd.cura <= 0.0 and hp < max_hp * 0.5:
		var v: Array = perto_.call(6.0)
		if not v.is_empty():
			_sangrar(v)
			return
	if _cd.negra <= 0.0:
		var v: Array = perto_.call(3.4)
		if v.size() >= 3:
			_magia_negra(v)
			return
	if _cd.rugido <= 0.0:
		var v: Array = perto_.call(4.0).filter(func(m): return not m.boss)
		if v.size() >= 2:
			_rugir()
			return
	if _cd.corte <= 0.0 and Rules.gdist(global_position, foe.global_position) <= LONGE and Rules.has_sight(global_position, foe.global_position):
		_cortar(true)


# ------------------------------------------------------------ espada
func _strike() -> void:
	_cortar(false)


## O golpe em arco; com `longe`, a lâmina solta a meia-lua de fogo na direção do inimigo.
func _cortar(longe: bool) -> void:
	_atk_cd = GOLPE + 0.25
	_golpe_t = 0.0
	_ocupada = GOLPE
	var alvo := foe
	if _ok(alvo):
		facing = Iso.dir_from_vector(alvo.global_position - global_position)
	if longe:
		_cd.corte = RECARGA.corte
	play_action("golpe", GOLPE)
	await get_tree().create_timer(HIT).timeout
	if not _vivo():
		return
	var v := Iso.dir_vector(facing) * Vector2(1.0, 0.5)
	if longe and _ok(alvo):
		v = alvo.global_position - global_position
	var ang := atan2(-v.y * 2.0, v.x)
	var risco := Efx.Talho.new()
	risco.ang = ang
	_por(risco, global_position)
	var frente := Iso.to_grid(v)
	for m in _candidatos():
		var ate := Iso.to_grid(m.global_position) - Iso.to_grid(global_position)
		var folga := maxf(0.0, float(m.info.get("scale", 1.0)) - 1.0) * 0.35
		if ate.length() <= ALCANCE + folga and (ate.length() < 0.7 or absf(frente.angle_to(ate)) < deg_to_rad(100.0)):
			m.take_damage(Rules.roll(power() * 1.6, float(m.info.def)), self)
	if longe:
		var lua := Efx.MeiaLua.new()
		lua.ang = ang
		_por(lua, global_position)
		_cortes.append({"cena": lua, "de": Iso.to_grid(global_position), "dir": frente.normalized(), "feridos": {}, "chao": 0.4})


## A meia-lua fere cada um uma vez ao passar; o chão que ela deixou queima quem fica em cima.
func _tick_cortes(delta: float) -> void:
	for c in _cortes.duplicate():
		if not is_instance_valid(c.cena):
			_cortes.erase(c)
			continue
		var d: Vector2 = c.dir
		var ate: float = (Iso.to_grid(c.cena.frente) - c.de).length()
		c.chao -= delta
		var queima: bool = c.chao <= 0.0
		if queima:
			c.chao = 0.5
		for m in _candidatos():
			var r: Vector2 = Iso.to_grid(m.global_position) - c.de
			var x := r.dot(d)
			var y := absf(r.cross(d))
			if x < 0.0 or x > ate + 0.3 or y > 1.4:
				continue
			if not c.feridos.has(m) and c.cena.t < Efx.MeiaLua.VOO:
				c.feridos[m] = true
				m.take_damage(Rules.roll(power() * 1.8, float(m.info.def)), self)
				if _ok(m):
					m.apply_effect("fogo", power(), self, false)
			elif queima and y < 0.8:
				m.take_damage(Rules.roll(power() * 0.18, 0.0), self)


## O rastro atrás da lâmina, pelos pontos dela em cada quadro.
func _desenhar_corte() -> void:
	if _golpe_t >= GOLPE:
		_golpe_t = -1.0
		_rastro_fx.refazer(PackedVector2Array(), PackedVector2Array())
		return
	var di := Actor.SPRITE_DIRS.find(facing)
	move_child(_rastro_fx, 0 if di >= 5 else -1)
	(_rastro_fx.material as ShaderMaterial).set_shader_parameter("forca", Efx.Aju.lim(_golpe_t, 0.30, 0.40) * (1.0 - Efx.Aju.lim(_golpe_t, 0.70, 0.96)))
	var l: Array = _pontos.golpe[di]
	var agora := minf(6.8, _golpe_t / GOLPE * 9.0)
	agora = minf(agora, floorf(agora) + 0.12)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 41:
		var idade := i / 40.0
		var f := agora - idade * 2.7
		var ponta := curva(l, 0, f)
		var x := 1.0 if f < 2.7 else idade
		pts.append(curva(l, 2, f).lerp(ponta, 0.22))
		pts.append(ponta)
		uvs.append(Vector2(x, 0))
		uvs.append(Vector2(x, 1))
	_rastro_fx.refazer(pts, uvs)


static func curva(l: Array, k: int, f: float) -> Vector2:
	f = clampf(f, 0.0, l.size() - 1.001)
	var i := int(f)
	var g := func(j: int) -> Vector2:
		var q: Array = l[clampi(j, 0, l.size() - 1)]
		return Vector2(q[k], q[k + 1])
	return (g.call(i) as Vector2).cubic_interpolate(g.call(i + 1), g.call(i - 1), g.call(i + 2), f - i)


# ------------------------------------------------------------ rugido
func _rugir() -> void:
	_cd.rugido = RECARGA.rugido
	_ocupada = 1.7
	play_action("ruge", 1.7)
	await get_tree().create_timer(0.5).timeout
	if not _vivo():
		return
	var p := _agora()
	var c := Efx.Rugido.new()
	c.boca = Vector2(p[4], -p[5]) / U
	_por(c, global_position)
	SpellArt.shake(get_parent(), 3.0, 0.8)
	for m in _candidatos():
		if m.boss or Rules.gdist(global_position, m.global_position) > 4.5:
			continue      # chefe não foge
		m.impor("assustar", 2.2, 0.0, global_position)
		var s := Efx.Medo.new()
		s.quem = m
		s.alto = 0.2 * float(m.visual.scale.x) + 0.05
		_por(s, m.global_position)


# ------------------------------------------------------------ magia negra
func _magia_negra(perto_: Array) -> void:
	_cd.negra = RECARGA.negra
	_ocupada = 4.1
	_apaga = 0.0
	var meio := Vector2.ZERO
	for m in perto_:
		meio += m.global_position / perto_.size()
	facing = Iso.dir_from_vector(meio - global_position)
	play_action("finca", 4.1)
	await get_tree().create_timer(0.84).timeout
	if not _vivo():
		_apaga = 1.0
		return
	var c := Efx.MagiaNegra.new()
	var centro := global_position + Iso.dir_vector(facing) * Vector2(24.0, 14.0)
	var p := _agora()
	var ponta := global_position + Vector2(p[0], p[1]) - centro
	c.espada = Vector2(ponta.x, -ponta.y) / U
	c.marco.connect(func(_n): _explodir(c))
	_por(c, centro)
	SpellArt.shake(get_parent(), 4.0, 0.35)
	# a poça alcança um por um e as mãos seguram
	var feitos := {}
	while _vivo() and is_instance_valid(c) and c.t < c.EXPLODE - 0.25:
		for m in _candidatos():
			var d: Vector2 = (m.global_position - centro) / U * Vector2(1.0, 2.0)
			if not feitos.has(m) and feitos.size() < 10 and d.length() < c.RAIO * Efx.Aju.sv(Efx.Aju.lim(c.t, 0.0, c.ABRE)):
				feitos[m] = true
				c.presas.append([m, c.t, clampf(float(m.visual.scale.x), 0.8, 2.2), Vector2.ZERO])
				m.take_damage(Rules.roll(power() * 0.5, float(m.info.def)), self)
				if _ok(m):
					m.preso_por_maos = m.impor("prender", c.EXPLODE - c.t + 0.1)
		await get_tree().create_timer(0.1).timeout


func _explodir(c: Node2D) -> void:
	_apaga = 1.0
	if not _vivo():
		return
	SpellArt.shake(get_parent(), 7.0, 0.4)
	for e in c.presas:
		if is_instance_valid(e[0]):
			if e[0].preso_por_maos:
				e[0].impor("largar", 0.0)
	for m in _candidatos():
		var d: Vector2 = (m.global_position - c.global_position) / U * Vector2(1.0, 2.0)
		if d.length() <= c.RAIO * 1.05:
			m.take_damage(Rules.roll(power() * 3.0, float(m.info.def)), self)


# ------------------------------------------------------------ sangue
func _sangrar(perto_: Array) -> void:
	_cd.cura = RECARGA.cura
	_ocupada = 3.7
	perto_.sort_custom(func(a, b): return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
	var v := perto_.slice(0, 4)
	facing = Iso.dir_from_vector(v[0].global_position - global_position)
	play_action("sangra", 3.7)
	var c := Efx.Sangue.new()
	c.mao_dele = func(): return mao_no_mundo() if is_instance_valid(self) else Vector2.ZERO
	for m in v:
		c.vitimas.append([m, clampf(float(m.visual.scale.x), 0.7, 2.4), Vector2.ZERO])
	c.marco.connect(func(nome: String):
		if not _vivo():
			return
		if nome == "seca":
			for m in v:
				if _ok(m):
					m.take_damage(Rules.roll(power() * 1.6, float(m.info.def)), self)
		else:
			heal(max_hp * (0.25 + 0.10 * v.size()))
			var tw := create_tween()
			tw.tween_method(func(k: float): _brilho("luz", 1.1 * sin(k * PI)), 0.0, 1.0, 1.6))
	_por(c, global_position)


# ------------------------------------------------------------ posse
## Chefe morto por perto, até o nível do dono. Fica com o de maior nível e só troca o que já tem por um mais forte.
func _procurar_chefe() -> void:
	if not _caido.is_empty():
		return
	var perto_dele := get_tree().get_nodes_in_group("monsters").filter(func(m): return m.dead and m.boss)
	perto_dele.sort_custom(func(a, b): return a.level > b.level)
	for m in perto_dele:
		if m.reserva or float(m._death_t) > 0.0 or not MortoVivo.pode(owner_p, m, 14.0) or Rules.gdist(global_position, m.global_position) > MARGEM:
			continue
		if _possuindo >= m.level or (is_instance_valid(chefe) and not chefe.dead and int(chefe.dados.nivel) >= m.level):
			continue
		var it := Actor.sprite_body(m.body_path)
		if it == null or not it.sprite_frames.has_animation("death_" + m.facing):
			continue
		m.set_meta("levantado", true)      # o corpo já tem dono e espera por ele no chão
		if m._death_tw != null and m._death_tw.is_valid():
			m._death_tw.kill()
		_corpo_caido = m
		_caido = {"tipo": m.mtype, "nome": str(m.info.get("name", m.display_name)), "corpo": m.body_path, "tamanho": m.visual.scale.x, "vida": float(m.max_hp) / maxf(0.01, m.vida_mult), "nivel": m.level,
			"jeito": clampf(float(m.info.atk) / Rules.zona_atk(float(m.level)), 1.0, 1.6), "def": float(m.info.def), "onde": m.global_position, "dir": m.facing, "item": it}
		return


func _possuir() -> void:
	var d := _caido
	_caido = {}
	_possuindo = int(d.nivel)
	_soltar_corpo()
	_ocupada = 4.1
	facing = Iso.dir_from_vector(d.onde - global_position)
	play_action("possui", 4.1)
	var c := Efx.Posse.new()
	c.item = d.item
	c.dir = d.dir
	c.esc = d.tamanho
	c.mao_dele = func(): return mao_no_mundo() if is_instance_valid(self) else Vector2.ZERO
	c.marco.connect(func(_n):
		_possuindo = 0
		if not _vivo() or not is_instance_valid(owner_p):
			return
		if is_instance_valid(chefe):
			chefe.sumir()
		chefe = Possuido.possuir(self, d, d.onde, d.dir)
		SpellArt.shake(get_parent(), 5.0, 0.4)
		CombatText.add(d.onde + Vector2(0, -130.0), "%s possuído" % str(d.nome), Possuido.VERMELHO, true))
	_por(c, d.onde)


func _soltar_corpo() -> void:
	if is_instance_valid(_corpo_caido):
		_corpo_caido.visible = false
	_corpo_caido = null


# ------------------------------------------------------------ fim
func take_damage(n: int, src) -> void:
	if not _chegando:
		super(n, src)


## Morreu ou foi dispensado: o chefe possuído cai com ele.
func _dispersar() -> void:
	_soltar_corpo()
	if is_instance_valid(chefe):
		chefe.sumir()
	chefe = null
	_possuindo = 0


func _exit_tree() -> void:
	_dispersar()
	super()


func _die() -> void:
	_dispersar()
	super()
