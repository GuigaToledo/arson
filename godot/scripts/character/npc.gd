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
const GUARDA_ALCANCE := 9.0


## Sentado (rei no trono): o corpo desce um pouco, como quem está no assento.
var sentado := false
## Pescando: vara com linha caindo na água (fica parado).
var pescando := false
## Espada na bainha, presa à cintura (lado esquerdo do corpo).
var espada := false
var _esp: Node2D
var _esp_dir := ""
## Rei: capa vermelha e coroa desenhadas por cima do corpo.
var realeza := false


## Corpos sentados: quando a pessoa anda (ou sai do lugar dela) usa o corpo em pé.
const EM_PE := {"fregues": "fregues_pe", "mercador": "mercador_pe"}
var _corpo_sentado: EquipmentItem
var _corpo_pe: EquipmentItem
var _assento := Vector2.ZERO
var _parado_t := 1.0


func _ready() -> void:
	super._ready()
	var modelo := body_path.get_base_dir().get_file()
	# quem tem rota fixa de caminhada nunca senta
	if EM_PE.has(modelo) and visual:
		_corpo_pe = sprite_body("res://assets/npcs/%s/sprites.json" % EM_PE[modelo])
		_corpo_sentado = null if not waypoints.is_empty() else sprite_body(body_path)
		_assento = position
		if _corpo_sentado == null:
			visual.set_body(_corpo_pe)
	if sentado and visual:
		visual.position.y += 9.0
	if espada:
		_esp = Node2D.new()
		_esp.draw.connect(_desenha_espada)
		add_child(_esp)
	if realeza:
		# capa vermelha atrás dos ombros e coroa dourada na cabeça (o corpo é sprite pronto)
		var capa := Polygon2D.new()
		capa.polygon = PackedVector2Array([Vector2(-15, -17), Vector2(15, -17), Vector2(23, 22), Vector2(-23, 22)])
		capa.color = Color(0.5, 0.04, 0.07)
		capa.z_index = -1
		add_child(capa)
		var coroa := Polygon2D.new()
		coroa.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(-6, -34), Vector2(-3, -30), Vector2(0, -36), Vector2(3, -30), Vector2(6, -34), Vector2(6, -26)])
		coroa.color = Color(0.98, 0.8, 0.2)
		add_child(coroa)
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


func _process(_d: float) -> void:
	if _esp and facing != _esp_dir:
		_esp_dir = facing
		_esp.queue_redraw()


## Bainha de couro com espada de cabo dourado, pendurada no cinto do lado esquerdo.
func _desenha_espada() -> void:
	var f := Iso.dir_vector(facing)
	var l := Vector2(f.y, -f.x)            # lado esquerdo do corpo, na tela
	_esp.show_behind_parent = l.y < -0.2  # lado de trás: fica atrás do corpo
	var h := Vector2(l.x * 11.0, -38.0 + l.y * 5.0)   # cintura
	var d := Vector2(-f.x * 5.0, 22.0 - f.y * 3.0)    # ponta da bainha: para baixo e um pouco para trás
	var cabo := Vector2(f.x * 3.0, -13.0 + f.y * 2.0)
	_esp.draw_line(h - cabo * 0.2, h + d, Color(0.16, 0.1, 0.06), 4.0, true)       # bainha
	_esp.draw_line(h + d * 0.9, h + d, Color(0.72, 0.72, 0.76), 4.4, true)          # ponteira de aço
	_esp.draw_line(h - cabo * 0.1, h + d * 0.18, Color(0.5, 0.35, 0.15), 1.4, true) # tira do cinto
	_esp.draw_line(h, h + cabo, Color(0.35, 0.22, 0.12), 3.0, true)                 # empunhadura
	_esp.draw_line(h + Vector2(-4, 0) * 1.0 + cabo * 0.1, h + Vector2(4, 0) + cabo * 0.1, Color(0.95, 0.78, 0.25), 2.4, true)  # guarda
	_esp.draw_circle(h + cabo * 1.1, 2.3, Color(0.95, 0.78, 0.25))                  # pomo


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


func parar_caminho() -> void:
	_caminho = []
	_ao_chegar = Callable()


## Longe da tela o morador anda sem conferir colisão (a cidade tem muita gente e muita parede;
## o caminho já segue chão livre).
var _vel_solta := -1.0


func _deslizar(delta: float) -> void:
	var vr: Rect2 = CharacterVisual.view_rect
	if not guarda and vr.size.x > 0.0 and not vr.grow(260.0).has_point(global_position):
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
			move(Vector2.ZERO, false, delta)
			if _ao_chegar.is_valid():
				_ao_chegar.call()
		return
	move(falta, false, delta)
	_preso = _preso + delta if _vel_real() < 12.0 else 0.0
	if _preso > 1.5:
		global_position = alvo  # enroscou num canto: passa para o próximo ponto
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
	_levantar_ou_sentar(delta)
	if guarda and _guarda_combate(delta):
		return
	# para de andar enquanto conversa com o jogador
	if NpcDialog.talking and NpcDialog.inst and NpcDialog.inst.npc == self:
		move(Vector2.ZERO, false, delta)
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


## Devolve true quando está lutando (já moveu). Persegue o monstro mais perto e golpeia.
func _guarda_combate(delta: float) -> bool:
	_atk -= delta
	_scan -= delta
	if _foe != null and (not is_instance_valid(_foe) or _foe.dead or Rules.gdist(global_position, _foe.global_position) > GUARDA_ALCANCE + 4.0):
		_foe = null
	if _foe == null and _scan <= 0.0:
		_scan = 0.3
		var bd := GUARDA_ALCANCE
		for m in get_tree().get_nodes_in_group("monsters"):
			if not (m is Monster) or m.dead or m.info.get("dummy", false):
				continue
			var d := Rules.gdist(global_position, m.global_position)
			if d < bd:
				bd = d
				_foe = m
	if _foe == null:
		return false
	var dist := Rules.gdist(global_position, _foe.global_position)
	if dist > 1.4:
		move(_foe.global_position - global_position, true, delta)
	else:
		move(Vector2.ZERO, false, delta)
		facing = Iso.dir_from_vector(_foe.global_position - global_position)
		if _atk <= 0.0:
			_atk = 0.8
			play_action("punch", 0.4)
			_foe.take_damage(int(Rules.roll(60.0, float(_foe.info.get("def", 0))) ), self)
	return true


## Os monstros podem revidar contra o guarda: ele aguenta (não morre), só mostra o golpe.
func take_damage(n: int, _by = null) -> void:
	CombatText.add(global_position + Vector2(0, -80), str(n), Color(1, 0.6, 0.3))
