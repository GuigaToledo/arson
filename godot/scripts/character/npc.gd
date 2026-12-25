class_name Npc
extends Actor
## NPC simples: fica parado olhando para um lado ou passeia entre pontos.

var waypoints: Array = []
## "mercador" ou "sacerdotisa" = dá para conversar (clique/toque).
var role := ""
## Falas de moradores e guardas (role "morador"), vindas de data/falas.json.
var falas: Array = []
var idle_facing := "S"
var _wp := 0
var _wait := 0.0
var _stuck := 0.0
## Caminho a percorrer uma vez (rotina da cidade); ao terminar chama _ao_chegar.
var _caminho: Array = []
var _ao_chegar := Callable()
var _preso := 0.0
## Guarda: ataca monstros que chegarem perto e depois volta à patrulha.
var guarda := false
var dead := false
var _foe: Node2D = null
var _atk := 0.0
var _scan := 0.0
const GUARDA_ALCANCE := 9.0             # a que distância do posto o monstro já é problema do guarda
const GUARDA_LARGA := 13.0             # mais longe do posto do que isto ele desiste e volta
var _posto := Vector2.INF              # de onde ele saiu para lutar
var _volta: Array = []                 # por onde passou, para voltar pelo mesmo caminho
## Conversando com outro morador (world/conversas.gd): para e olha para ele até esta hora.
var conversa_com: Node2D = null
var conversa_ate := 0


## Sentado (rei no trono): o corpo desce um pouco, como quem está no assento.
var sentado := false
## Pescando: vara com linha caindo na água (fica parado).
var pescando := false


## Corpos sentados: quando a pessoa anda (ou sai do lugar dela) usa o corpo em pé.
const EM_PE := {"fregues": "fregues_pe", "mercador": "mercador_pe"}
var _corpo_sentado: EquipmentItem
var _corpo_pe: EquipmentItem
var _assento := Vector2.ZERO
var _parado_t := 1.0


func _ready() -> void:
	# o desenho só é carregado quando um jogador chega perto (a ilha carrega os mais próximos
	# primeiro): carregar todos os moradores ao entrar deixava a tela parada por segundos
	if body_path.ends_with(".json") and not EM_PE.has(body_path.get_base_dir().get_file()):
		corpo_depois = true
	super._ready()
	add_to_group("npc_corpos")  # perf.gd põe para dormir os que estão longe de todos os jogadores
	var modelo := body_path.get_base_dir().get_file()
	# quem tem rota fixa de caminhada nunca senta
	if EM_PE.has(modelo) and visual:
		_corpo_pe = sprite_body("res://assets/npcs/%s/sprites.json" % EM_PE[modelo])
		_corpo_sentado = null if not waypoints.is_empty() else sprite_body(body_path)
		_assento = position
		if _corpo_sentado == null:
			visual.set_body(_corpo_pe)
	if sentado and visual:
		visual.position.y -= 3.0
	if pescando:
		var vara := Line2D.new()
		vara.points = PackedVector2Array([Vector2(-6, -48), Vector2(-30, -78), Vector2(-50, -92)])
		vara.width = 1.6
		vara.default_color = Color(0.42, 0.28, 0.14)
		vara.z_index = 2
		add_child(vara)
		var linha := Line2D.new()
		linha.points = PackedVector2Array([Vector2(-50, -92), Vector2(-50, -5)])
		linha.width = 0.8
		linha.default_color = Color(0.9, 0.9, 0.85, 0.8)
		linha.z_index = 2
		add_child(linha)
		var boia := Polygon2D.new()
		boia.polygon = PackedVector2Array([Vector2(-52, -8), Vector2(-48, -8), Vector2(-48, -4), Vector2(-52, -4)])
		boia.color = Color(0.9, 0.2, 0.15)
		boia.z_index = 2
		add_child(boia)


func configure(nm: String, colors: Dictionary, items: Array, face: String, pts: Array = []) -> Npc:
	display_name = nm
	body_colors = colors
	start_items = items
	idle_facing = face
	facing = face
	waypoints = pts
	walk_speed = 70.0
	return self


func ir_por(pontos: Array, ao_chegar := Callable()) -> void:
	_caminho = pontos.duplicate()
	_ao_chegar = ao_chegar
	_preso = 0.0
	_wait = 0.0


## Dormindo (longe de todos os jogadores, perf.gd) ele não anda quadro a quadro: a rotina o adianta uma vez por segundo.
func adiantar(seg: float) -> void:
	var resta := maxf(walk_speed, 40.0) * seg
	while resta > 0.0 and not _caminho.is_empty():
		var alvo: Vector2 = _caminho[0]
		var falta := global_position.distance_to(alvo)
		if falta > resta:
			global_position = global_position.move_toward(alvo, resta)
			return
		global_position = alvo
		resta -= falta
		_caminho.pop_front()
		if _caminho.is_empty() and _ao_chegar.is_valid():
			_ao_chegar.call()


func parar_caminho() -> void:
	_solto = 0.0
	_caminho = []
	_ao_chegar = Callable()


## Longe da tela o morador anda sem conferir colisão (a cidade tem muita gente e muita parede;
## o caminho já segue chão livre).
var _vel_solta := -1.0
## Segundos que ainda anda sem colisão, para passar por quem o barrou.
var _solto := 0.0


func _deslizar(delta: float) -> void:
	var vr: Rect2 = CharacterVisual.view_rect
	if _solto > 0.0 or (not guarda and vr.size.x > 0.0 and not vr.grow(260.0).has_point(global_position)):
		global_position += velocity * delta
		_vel_solta = velocity.length()
		return
	_vel_solta = -1.0
	super(delta)


func _vel_real() -> float:
	return _vel_solta if _vel_solta >= 0.0 else get_real_velocity().length()


func andando() -> bool:
	return not _caminho.is_empty()


func _seguir_caminho(delta: float) -> void:
	var alvo: Vector2 = _caminho[0]
	var falta := alvo - global_position
	if falta.length() < 8.0:
		_caminho.pop_front()
		_preso = 0.0
		if _caminho.is_empty():
			_solto = 0.0
			move(Vector2.ZERO, false, delta)
			if _ao_chegar.is_valid():
				_ao_chegar.call()
		return
	# barrado por alguém parado na frente ou por um canto: segue no passo dele, atravessando, até desencostar.
	# (antes ele era levado de uma vez até o próximo ponto do caminho, e na tela saía voando)
	_solto = maxf(0.0, _solto - delta)
	voando = _solto > 0.0      # sem conferir chão enquanto atravessa
	move(falta, false, delta)
	voando = false
	_preso = _preso + delta if _vel_real() < 12.0 else 0.0
	if _preso > 0.5:
		_solto = 1.2
		_preso = 0.0


## Levanta para andar e volta a sentar quando está parado no próprio lugar.
func _levantar_ou_sentar(delta: float) -> void:
	if _corpo_pe == null or _corpo_sentado == null:
		return
	if velocity.length() > 1.0 or andando():
		_parado_t = 0.0
		visual.set_body(_corpo_pe)
		return
	_parado_t += delta
	if _parado_t > 0.4:
		visual.set_body(_corpo_sentado if global_position.distance_to(_assento) < 48.0 else _corpo_pe)


func _physics_process(delta: float) -> void:
	var t0 := Prof.t()
	_fis_inner(delta)
	Prof.add("npc_fis", t0)


func _fis_inner(delta: float) -> void:
	var t1 := Prof.t()
	_levantar_ou_sentar(delta)
	Prof.add("npc_sentar", t1)
	if guarda and _guarda_combate(delta):
		return
	# para de andar enquanto conversa com o jogador
	if NpcDialog.talking and NpcDialog.inst and NpcDialog.inst.npc == self:
		move(Vector2.ZERO, false, delta)
		return
	if conversa_ate > 0 and is_instance_valid(conversa_com) and Time.get_ticks_msec() < conversa_ate:
		move(Vector2.ZERO, false, delta)
		facing = Iso.dir_from_vector(conversa_com.global_position - global_position)
		return
	if not _caminho.is_empty():
		_seguir_caminho(delta)
		return
	if waypoints.is_empty() or _wait > 0.0:
		_wait -= delta
		move(Vector2.ZERO, false, delta)
		if waypoints.is_empty():
			facing = idle_facing
		return
	var to: Vector2 = waypoints[_wp] - global_position
	if to.length() < 6.0:
		_wp = (_wp + 1) % waypoints.size()
		_wait = randf_range(1.5, 4.0)
		move(Vector2.ZERO, false, delta)
	else:
		move(to, false, delta)
		_stuck = _stuck + delta if _vel_real() < 10.0 else 0.0
		if _stuck > 1.2:
			_stuck = 0.0
			_wp = (_wp + 1) % waypoints.size()


## Devolve true quando está lutando (já moveu). Ataca quem chega perto do posto e volta para ele quando acaba.
func _guarda_combate(delta: float) -> bool:
	_atk -= delta
	_scan -= delta
	var base := _posto if _posto != Vector2.INF else global_position
	if _foe != null and (not is_instance_valid(_foe) or _foe.dead or Rules.gdist(base, _foe.global_position) > GUARDA_LARGA or Rules.gdist(base, global_position) > GUARDA_LARGA):
		_foe = null
		_scan = 0.0
	if _foe == null and _scan <= 0.0:
		_scan = 0.3
		var bd := GUARDA_ALCANCE
		for m in get_tree().get_nodes_in_group("monsters"):
			if not (m is Monster) or m.dead or m.info.get("dummy", false) or Rules.gdist(base, m.global_position) > GUARDA_ALCANCE:
				continue
			var d := Rules.gdist(global_position, m.global_position)
			if d < bd and Rules.has_sight(global_position, m.global_position):
				bd = d
				_foe = m
	if _foe == null:
		if _posto != Vector2.INF and _caminho.is_empty():      # acabou: volta por onde veio
			var pts := _volta.duplicate()
			pts.reverse()
			pts.append(_posto)
			_posto = Vector2.INF
			_volta.clear()
			ir_por(pts)
		return false
	if _posto == Vector2.INF:
		# chamado de novo no meio da volta: o posto continua sendo o fim do caminho
		_posto = _caminho[-1] if not _caminho.is_empty() else global_position
		_volta = _caminho.duplicate()
		_volta.reverse()
		parar_caminho()
	if _volta.is_empty() or global_position.distance_to(_volta[-1]) > 56.0:
		_volta.append(global_position)
	var dist := Rules.gdist(global_position, _foe.global_position)
	if dist > 1.4:
		move(_foe.global_position - global_position, true, delta)
	else:
		move(Vector2.ZERO, false, delta)
		facing = Iso.dir_from_vector(_foe.global_position - global_position)
		if _atk <= 0.0:
			_atk = 0.8
			play_action("punch", 0.65)  # tempo de sacar a espada e cortar (desenho do guarda)
			# a lâmina dele pesa mais nos monstros grandes, menos nos chefes
			var forte := float(_foe.max_hp) * (0.01 if _foe.boss else 0.14)
			_foe.take_damage(int(maxf(Rules.roll(60.0, float(_foe.info.get("def", 0))), forte)), self)
	return true


## Os monstros podem revidar contra o guarda: ele aguenta (não morre), só mostra o golpe.
func take_damage(n: int, _by = null) -> void:
	CombatText.add(global_position + Vector2(0, -80), str(n), Color(1, 0.6, 0.3))
