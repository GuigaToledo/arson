extends Summon
## Ceifador (Necromancer, Coletor de Almas): invocação que segue o dono e caça como as outras, com a foice.
## A alma de quem ELE mata entra na lanterna; com ela cheia ele solta todas e cada uma vira um aliado (alma_ceifada.gd).
## Por enquanto só o painel do GM chama; a classe vem depois. Sem class_name: quem usa faz preload.

const Efx := preload("res://scripts/world/ceifador_fx.gd")
const Alma := preload("res://scripts/game/alma_ceifada.gd")
const Necro := preload("res://scripts/game/necromante.gd")
const NecroFx := preload("res://scripts/world/necro_fx.gd")
const CORPO := "res://assets/summons/ceifador/sprites.json"
const PONTOS := "res://data/ceifador_pontos.json"
const COR := Color(0.62, 0.35, 1.0)
const LANTERNA := 10               # almas na lanterna ao mesmo tempo
const NIVEL_MAX := 12
const GOLPE := 0.85                # duração da ceifada; a lâmina passa pela frente na metade
const ALCANCE := 2.3               # quadrados
## Onde cada alma cai em volta dele (pixels do mundo).
const LUGARES := [Vector2(73, 47), Vector2(-70, 47), Vector2(5, 63), Vector2(94, -5), Vector2(-103, 0), Vector2(-47, -40), Vector2(37, -40), Vector2(-140, 33), Vector2(140, 28), Vector2(108, -44)]

static var _pontos := {}

var nivel_magia := 1
var almas: Array = []              # dados de cada alma na lanterna
var aliados: Array = []
var _a_caminho := 0                # almas arrancadas que ainda não chegaram
var _soltando := false
var _ve_t := 0.0
var _ceifa_t := -1.0
var _gole_t := 3.0
var _lanterna: Node2D
var _rastro_fx: Node2D
## Quem levou ao menos um golpe dele (monstro -> até quando vale). Se morrer e o dono não levantar o corpo, a alma é do Ceifador:
## ela sai no fim, logo antes de o corpo sumir.
var _marcados := {}
const MARCA_MS := 60000
## Gole de Sangue: cura ele e as almas dele (nunca o jogador), quando alguém está ferido.
const GOLE_RECARGA := 9.0
const GOLE_FERIDO := 0.7            # dele; das almas, 0.6 para duas ou 0.35 para uma
const ALMA_ANTES := 1.25           # segundos antes de o corpo começar a sumir


static func criar(dono: Player, nivel := 1) -> Summon:
	if not FileAccess.file_exists(CORPO):
		return null
	var c = load("res://scripts/game/ceifador.gd").new()
	c.owner_p = dono
	c.els = [dono.elem_a()]
	c.nivel_magia = clampi(nivel, 1, NIVEL_MAX)
	c.display_name = "Ceifador"
	c.color = COR
	c.body_path = CORPO
	c.quieto = true
	c.perto = 1.6
	return c


## Tamanho do grupo de mortos do dono neste nível (necromante.gd). Chamado pelo painel do mestre: dez.
func cabem() -> int:
	return Necro.comuns(owner_p) if owner_p is Player and owner_p.summons.get("ceifador") == self else 10


## 50% da força do monstro no nível 1 da magia, 100% no 12.
func fracao() -> float:
	return 0.5 + 0.5 * float(nivel_magia - 1) / float(NIVEL_MAX - 1)


func _recalc() -> void:
	super()
	var antes := max_hp
	max_hp *= 1.0 + 0.06 * (nivel_magia - 1)
	hp = hp * max_hp / maxf(1.0, antes)


func power() -> float:
	return super() * (1.0 + 0.06 * (nivel_magia - 1))


## O ataque de uma invocação comum do dono, sem o bônus do nível da magia: base das almas.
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
	_baixar_lanterna(it)
	visual.corpo_extra = it
	visual.ritmo_extra = {"ceifa": 10.0 / GOLPE, "solta": 7.0, "guarda": 14.0, "gole": 9.0}
	visual.ritmo_corpo = {"idle": 5.0, "walk": 9.0}
	var sp: AnimatedSprite2D = visual.layers[-1]._sprite
	sp.material = Efx._mat(Efx.CORPO)
	sp.frame_changed.connect(_quadro)
	sp.animation_changed.connect(_quadro)
	_rastro_fx = Efx.Faixa.new()
	_rastro_fx.material = Efx._mat(Efx.RASTRO)
	add_child(_rastro_fx)
	_lanterna = Efx.Lanterna.new()
	visual.add_child(_lanterna)
	_quadro()
	# chega em fumaça e luz
	visual.modulate.a = 0.0
	create_tween().tween_property(visual, "modulate:a", 1.0, 0.7)
	Efx.estouro(get_parent(), global_position + Vector2(0, -60), global_position)


## "guarda" = "solta" de trás para a frente: ele baixa a lanterna em vez de saltar para a pose parada.
static func _baixar_lanterna(it: EquipmentItem) -> void:
	if it.animations.has("guarda"):
		return
	for d in Actor.SPRITE_DIRS:
		it.sprite_frames.add_animation("guarda_" + d)
		for q in range(6, -1, -1):
			it.sprite_frames.add_frame("guarda_" + d, it.sprite_frames.get_frame_texture("solta_" + d, q))
		it.sprite_frames.add_animation("gole_" + d)      # ergue a lanterna para beber o sangue
		for q in 7:
			it.sprite_frames.add_frame("gole_" + d, it.sprite_frames.get_frame_texture("solta_" + d, q))
	it.animations.append("guarda")
	it.animations.append("gole")


## [lanterna, ponta, base da lâmina] no quadro atual, em pixels a partir do pé.
func _ponto(an: String, d: String, q: int) -> Array:
	if an == "guarda":
		an = "solta"
		q = 6 - q
	elif an == "gole":
		an = "solta"
	var l: Array = _pontos[an if _pontos.has(an) else "idle"][Actor.SPRITE_DIRS.find(d)]
	return l[clampi(q, 0, l.size() - 1)]


func _quadro() -> void:
	if visual == null or not visual.layers.has(-1):
		return
	var sp: AnimatedSprite2D = visual.layers[-1]._sprite
	if sp == null:
		return
	var nome := str(sp.animation)
	var an := nome.get_slice("_", 0)
	var pt := _ponto(an, nome.get_slice("_", 1), sp.frame)
	Efx.Cova.Aj.recorte(sp)
	var m := sp.material as ShaderMaterial
	var at := sp.sprite_frames.get_frame_texture(sp.animation, sp.frame) as AtlasTexture
	if m == null or at == null:
		return
	var k: float = (0.5 if Settings.is_mobile() else 1.0) * float(sp.sprite_frames.get_meta("nit", 1.0))
	var pe: Vector2 = (at.get_size() * 0.5 - visual.body_item.anchor - at.margin.position) / k      # pé dentro do recorte
	var esc := visual.body_item.sprite_scale * k
	m.set_shader_parameter("pe", pe.y)
	m.set_shader_parameter("lanterna", pe + Vector2(pt[0], pt[1]) / esc)
	if _lanterna != null:
		_lanterna.position = Vector2(pt[0], pt[1])


func lugar_da_lanterna() -> Vector2:
	return global_position + (_lanterna.position if _lanterna != null else Vector2(20, -50))


## Espelho do Ceifador de outro jogador: o corte aparece quando a animação da foice começa.
var _anim_antes := ""


func _espelho(delta: float) -> void:
	if anim == "ceifa" and _anim_antes != "ceifa":
		_ceifa_t = 0.0
	elif anim == "gole" and _anim_antes != "gole":
		NecroFx.gole(get_parent(), self, null, 1.3)
	_anim_antes = anim
	if _ceifa_t >= 0.0:
		_ceifa_t += delta
		_desenhar_corte()


func _physics_process(delta: float) -> void:
	super(delta)
	if puppet and not dead:
		_espelho(delta)
	if dead or puppet:
		return
	var agora := Time.get_ticks_msec()
	for m in _marcados.keys():
		if not is_instance_valid(m) or m.has_meta("levantado") or (agora > int(_marcados[m]) if not m.dead else not m.visible):
			_marcados.erase(m)
		elif m.dead and m.nocaute_t <= 0.0 and agora - int(m.morreu_ms) >= int((m.CORPO_S - ALMA_ANTES) * 1000.0):
			_marcados.erase(m)
			_colher(m)
	if _ceifa_t >= 0.0:
		_ceifa_t += delta
		_desenhar_corte()
	var teto := cabem()
	var lote := mini(LANTERNA, teto)
	var cheio := float(almas.size()) / lote
	_lanterna.cheio = cheio
	(visual.layers[-1]._sprite.material as ShaderMaterial).set_shader_parameter("luz", 0.35 + 1.5 * cheio)
	_gole_t -= delta
	if _gole_t <= 0.0 and not _soltando and _ceifa_t < 0.0 and _ocupada <= 0.0:
		_gole_t = 0.4
		if _precisa_de_sangue():
			_gole()
			return
	if _soltando or almas.is_empty() or _ceifa_t >= 0.0 or _ocupada > 0.0 and anim == "gole":
		return
	_ve_t -= delta
	if almas.size() >= lote:
		_soltar_almas()
	elif _ve_t <= 0.0:
		# com parte do grupo já de pé, a lanterna solta assim que as almas preenchem os lugares vazios (ou quando nenhuma
		# outra daquele nível caberia)
		_ve_t = 0.5
		var de_pe := _melhores(0)
		if _a_caminho == 0 and (de_pe < teto and almas.size() + de_pe >= teto or almas.size() + _melhores(almas.map(func(d): return d.nivel).min()) >= teto):
			_soltar_almas()


## Os dele que estão de pé.
func _dele() -> Array:
	return aliados.filter(func(a): return is_instance_valid(a) and not a.dead)


func _precisa_de_sangue() -> bool:
	if hp < max_hp * GOLE_FERIDO:
		return true
	var feridos := 0
	for a in _dele():
		if a.hp < a.max_hp * 0.35:
			return true
		if a.hp < a.max_hp * 0.6:
			feridos += 1
	return feridos >= 2


## Gole de Sangue: o sangue do inimigo mais perto (ou do chão) sobe até a lanterna e fecha as feridas dele e das almas.
func _gole() -> void:
	_gole_t = GOLE_RECARGA
	_ocupada = 1.3
	var presa: Node2D = null
	for m in _monsters():
		if Rules.gdist(m.global_position, global_position) < 7.0 and (presa == null or global_position.distance_squared_to(m.global_position) < global_position.distance_squared_to(presa.global_position)):
			presa = m
	play_action("gole", 0.8)
	NecroFx.gole(get_parent(), self, presa, 1.3)
	var bebem := _dele().filter(func(a): return a.hp < a.max_hp * 0.98)
	bebem.sort_custom(func(a, b): return a.hp / a.max_hp < b.hp / b.max_hp)
	for a in bebem.slice(0, 5):      # o desenho em cinco basta; a cura é de todos
		NecroFx.gole(get_parent(), a, self, 0.8)
	await get_tree().create_timer(0.5).timeout
	if dead or not is_inside_tree():
		return
	if is_instance_valid(presa) and not presa.dead:
		presa.take_damage(Rules.roll(power() * 1.2, float(presa.info.def)), self)
	var parte := 0.25 + 0.01 * nivel_magia
	heal(max_hp * parte)
	for a in _dele():
		if a.hp < a.max_hp:
			a.heal(a.max_hp * parte)
	await get_tree().create_timer(0.35).timeout
	if not dead and is_inside_tree() and not _soltando:
		play_action("guarda", 0.45)


## No meio de um golpe ou poder a direção não muda: o desenho do corte segue a direção do começo.
func _encara() -> Node2D:
	return null if _ocupada > 0.0 else super()


## Uma ceifada: fere todos num arco largo à frente.
func _strike() -> void:
	_atk_cd = GOLPE + 0.25
	_ceifa_t = 0.0
	_ocupada = GOLPE
	play_action("ceifa", GOLPE)
	await get_tree().create_timer(GOLPE * 0.5).timeout
	if dead or not is_inside_tree():
		return
	var frente := Iso.to_grid(global_position + Iso.dir_vector(facing) * 64.0) - Iso.to_grid(global_position)
	for m in _monsters():
		if Rules.is_safe(m.global_position):
			continue
		var ate := Iso.to_grid(m.global_position) - Iso.to_grid(global_position)
		var folga := maxf(0.0, float(m.info.get("scale", 1.0)) - 1.0) * 0.35
		if ate.length() > ALCANCE + folga or (ate.length() > 0.6 and absf(frente.angle_to(ate)) > deg_to_rad(105.0)):
			continue
		m.take_damage(Rules.roll(power() * 1.5, float(m.info.def)), self)
		_marcados[m] = Time.get_ticks_msec() + MARCA_MS


## A alma do morto vai para a lanterna (se ainda couber).
func _colher(m: Node2D) -> void:
	# lanterna cheia: a alma mais forte ainda entra, no lugar da mais fraca (_guardar)
	if almas.size() + _a_caminho >= mini(LANTERNA, cabem()) and not almas.any(func(d): return d.nivel < m.level) or m.has_meta("levantado") or m.info.get("dummy", false) or m.boss or not str(m.body_path).ends_with(".json"):
		return
	# com o grupo cheio, só interessa a alma mais forte do que alguém que já está nele
	if _melhores(m.level) + almas.filter(func(d): return d.nivel >= m.level).size() >= cabem():
		return
	# (chefe fica no chão: é de Levantar os Mortos ou do Rei do Abismo)
	m.set_meta("levantado", true)      # a alma já tem dono: Levantar os Mortos não usa este corpo
	var d := {"tipo": m.mtype, "nivel": m.level, "nome": str(m.info.get("name", m.display_name)), "corpo": m.body_path, "tamanho": m.visual.scale.x, "vida": float(m.max_hp) / maxf(0.01, m.vida_mult), "jeito": clampf(float(m.info.atk) / Rules.zona_atk(float(m.level)), 0.75, 1.3), "def": float(m.info.def)}
	_a_caminho += 1
	Efx.arrancar(get_parent(), m, func(): return lugar_da_lanterna() if is_instance_valid(self) else Vector2.ZERO, _guardar.bind(d))


## Quantos do grupo do dono já valem tanto quanto uma alma deste nível.
func _melhores(nivel: int) -> int:
	var n: int = Necro.melhores(owner_p, nivel, 0, true) if owner_p is Player else 0
	if not owner_p is Player or owner_p.summons.get("ceifador") != self:      # chamado pelo painel do mestre
		n += aliados.filter(func(a): return is_instance_valid(a) and not a.dead and a.nivel >= nivel).size()
	return n


func _guardar(d: Dictionary) -> void:
	_a_caminho = maxi(0, _a_caminho - 1)
	if dead:
		return
	if almas.size() >= mini(LANTERNA, cabem()):
		var fraca: Dictionary = almas[0]
		for q in almas:
			if q.nivel < fraca.nivel:
				fraca = q
		if fraca.nivel >= d.nivel:
			return
		almas.erase(fraca)
	almas.append(d)
	Efx.Aju.clarao(get_parent(), lugar_da_lanterna(), 0.08 * Efx.U, 0.9, 0.4, 5)
	CombatText.add(global_position + Vector2(0, -125), "Almas %d/%d" % [almas.size(), mini(LANTERNA, cabem())], COR.lightened(0.35))


## Lanterna cheia: ergue, estoura e cada alma cai em volta e levanta como aliada.
func _soltar_almas() -> void:
	_soltando = true
	_ocupada = 2.6
	play_action("solta", 2.2)
	await get_tree().create_timer(0.75).timeout
	if dead or not is_inside_tree():
		return
	var leva := almas
	almas = []
	var pai := get_parent()
	var de := lugar_da_lanterna()
	Efx.estouro(pai, de, global_position)
	# o grupo tem limite (cabem), sempre os de maior nível: quem sobra some quando a alma mais forte fica de pé (aparar)
	aliados = aliados.filter(func(a): return is_instance_valid(a) and not a.dead)
	leva.sort_custom(func(a, b): return a.nivel > b.nivel)
	var entram := []
	for d in leva:
		if _melhores(d.nivel) + entram.size() < cabem():
			entram.append(d)
	leva = entram
	for i in leva.size():
		var onde: Vector2 = global_position + LUGARES[i % LUGARES.size()]
		if walkable.is_valid() and not walkable.call(onde):
			onde = global_position + LUGARES[i % LUGARES.size()] * 0.25
		Efx.soltar(pai, de, onde, i, _brotar.bind(leva[i], onde, "SE" if i % 3 != 2 else "S"))
	await get_tree().create_timer(1.45).timeout
	if dead or not is_inside_tree():
		return
	play_action("guarda", 0.5)
	_soltando = false


func _brotar(d: Dictionary, onde: Vector2, dir: String) -> void:
	if dead or not is_inside_tree():
		return
	var b = Efx.brotar(get_parent(), onde, str(d.corpo), float(d.tamanho), dir)
	if b != null:
		b.nasceu.connect(_nasceu.bind(d, onde, dir))


func _nasceu(d: Dictionary, onde: Vector2, dir: String) -> void:
	if not dead and is_inside_tree() and is_instance_valid(owner_p):
		aliados.append(Alma.nascer(self, d, onde, dir))
		while aliados.size() > cabem():
			var sai = aliados[0]
			for a in aliados:
				if a.nivel < sai.nivel:
					sai = a
			aliados.erase(sai)
			sai.sumir()
		Necro.aparar(owner_p)


## A meia-lua atrás da lâmina, pelos pontos dela em cada quadro.
func _desenhar_corte() -> void:
	var u := _ceifa_t / GOLPE
	if u >= 1.0:
		_ceifa_t = -1.0
		_rastro_fx.refazer(PackedVector2Array(), PackedVector2Array())
		return
	var di := Actor.SPRITE_DIRS.find(facing)
	_rastro_fx.show_behind_parent = false
	move_child(_rastro_fx, 0 if di >= 5 else -1)      # de costas, o corte passa por trás dele
	(_rastro_fx.material as ShaderMaterial).set_shader_parameter("forca", smoothstep(0.27, 0.36, u) * (1.0 - smoothstep(0.67, 0.92, u)))
	var l: Array = _pontos.ceifa[di]
	var agora := minf(6.6, u * 9.0)
	agora = minf(agora, floorf(agora) + 0.15)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 37:
		var idade := i / 36.0
		var f := agora - idade * 2.6
		var ponta := _curva_da_lamina(l, 2, f)
		var fora := _curva_da_lamina(l, 4, f).lerp(ponta, 0.92)
		var x := idade if f >= 2.4 else 1.0
		pts.append(ponta.lerp(Vector2(0, -53), 0.5))
		pts.append(fora)
		uvs.append(Vector2(x, 0))
		uvs.append(Vector2(x, 1))
	_rastro_fx.refazer(pts, uvs)


static func _curva_da_lamina(l: Array, k: int, f: float) -> Vector2:
	f = clampf(f, 0.0, l.size() - 1.001)
	var i := int(f)
	var g := func(j: int) -> Vector2:
		var q: Array = l[clampi(j, 0, l.size() - 1)]
		return Vector2(q[k], q[k + 1])
	return (g.call(i) as Vector2).cubic_interpolate(g.call(i + 1), g.call(i - 1), g.call(i + 2), f - i)


## Morreu ou foi dispensado: os convertidos somem com ele.
func _exit_tree() -> void:
	_dispersar()
	super()


func _dispersar() -> void:
	for a in aliados:
		if is_instance_valid(a):
			a.sumir()
	aliados.clear()
	almas.clear()


func _die() -> void:
	_dispersar()
	super()
