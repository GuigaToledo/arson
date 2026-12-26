class_name Perf
extends Node
## Resolução em 6 níveis. Na "Automática", mede o FPS e baixa um nível quando o jogo engasga
## (celular ou PC lento), e sobe de novo quando sobra desempenho. A interface fica do mesmo tamanho;
## só o mundo é desenhado com menos pixels e ampliado.

const BASE := Vector2(960, 540)

var _acc := 0.0
var _frames := 0
var _bad := 0
var _good := 0
var _applied := -1
var _win := Vector2i.ZERO
## Depois de baixar por lag, não volta ao nível que travou por 2 minutos (evita ficar oscilando).
var _ceil := 6
## Primeiros segundos: sobe de nível mais rápido (começa no mais leve).
var _warm := 45.0
var _ceil_t := 0.0
var _espera := 300.0
static var fps := 60.0
## Lutando agora (com alvo ou com magias na tela), e mais uns segundos depois.
static var em_batalha := false
var _batalha_t := 0.0
## Menu aberto: desenha tudo em resolução máxima (texto nítido).
static var force_full := false


func _ready() -> void:
	Settings.load_all()
	if Settings.quality == 0:
		# automática: no navegador e no celular começa no mais leve e sobe enquanto o FPS aguentar;
		# no computador começa alto e baixa se engasgar
		Settings.level_now = 8 if no_computador() else 1
		if Settings.safe_mode():
			_ceil = 3
			_ceil_t = 600.0
		elif Settings.is_mobile():
			# no Redmi a automática subia até o 5 e o FPS caía de ~55 para ~27
			_ceil = 3
	else:
		Settings.level_now = Settings.quality
	if Settings.is_mobile():
		# no celular a física (todos os monstros) roda 30 vezes por segundo em vez de 60, e quando
		# o quadro atrasa não é repetida mais de 2 vezes: era o que mais pesava nas lutas grandes
		Engine.physics_ticks_per_second = 30
		Engine.max_physics_steps_per_frame = 2
	apply()


## Jogo instalado ou rodando direto no computador.
static func no_computador() -> bool:
	return not OS.has_feature("mobile")


## Teto da qualidade automática. No celular para no nível 3 (acima disso o FPS cai pela metade).
func _teto() -> int:
	return 3 if Settings.is_mobile() else 10


## Aplica Settings.level_now (ou chame depois de mudar Settings.quality).
func apply() -> void:
	if Settings.quality != 0:
		Settings.level_now = Settings.quality
	var win := get_window()
	var lv := 10 if force_full else clampi(Settings.level_now, 1, 10)
	_applied = lv
	# efeitos acompanham o nível real (não o do menu aberto)
	if is_inside_tree():
		get_tree().call_group("qualidade", "on_quality", Settings.legado())
	_win = win.size
	# no computador o mundo é sempre desenhado na resolução da tela: o modo de resolução reduzida
	# deixava a tela toda preta em janelas grandes (os níveis mudam só luzes e efeitos)
	if lv >= 10 or no_computador():
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_size = Vector2i(BASE)
		win.content_scale_factor = Settings.ui_pc()
		return
	# altura real de desenho = altura da janela × fração do nível (nunca abaixo de 360 px)
	var h := maxf(360.0, float(win.size.y) * float(Settings.LEVELS[lv]))
	if Settings.modo60() and not force_full:
		h = maxf(360.0, h * 0.8)
	var s := maxf(0.5, h / BASE.y)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	win.content_scale_size = Vector2i((BASE * s).round())
	win.content_scale_factor = s * Settings.ui_pc()


var _cull_t := 0.0
var _aura_lv := -1
var _sono_t := 0.0
const FATIAS := 6
var _fatia := 0
var _esta_t := 3.0


## Todo corpo estático do mundo (paredes, móveis, pilares) fica sem máscara: ele só precisa ser
## encontrado por quem anda (camada), não procurar nada. Tira ~12 ms de cada passo de física.
func _estaticos_sem_mascara() -> void:
	for sb in get_tree().root.find_children("*", "StaticBody2D", true, false):
		if sb.collision_mask != 0:
			sb.collision_mask = 0
## Os que forem criados depois (varrer o mundo inteiro de novo engasgava o jogo).
func _estatico_novo(n: Node) -> void:
	if n is StaticBody2D:
		n.set_deferred("collision_mask", 0)


## Distância (em tiles) a partir da qual um monstro parado e sem alvo deixa de ser processado.
const DORME_A := 34.0
## No celular a tela mostra uns 12 tiles: quem está bem além disso pode dormir.
const DORME_A_CEL := 18.0
## Moradores e guardas dormem fora da tela (mais esta folga em pixels) e longe de qualquer jogador.
const NPC_FOLGA := 360.0
const NPC_DORME_A := 10.0


## O mundo tem centenas de monstros; os que estão longe de todos e sem alvo dormem de vez (nada
## de física nem de IA) e acordam quando alguém chega perto. Só o jogador local e os que se
## veem de longe contam como "perto".
func _dormir_monstros() -> void:
	if parados:
		return
	var gente: Array = []
	for p in get_tree().get_nodes_in_group("player"):
		gente.append(p.global_position)
	for p in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(p):
			gente.append(p.global_position)
	if gente.is_empty() and not _srv:
		return
	# moradores e guardas longe de todos os jogadores (local e remotos) também dormem
	for n in get_tree().get_nodes_in_group("npc_corpos"):
		if not is_instance_valid(n) or (_srv and not n.guarda):
			continue
		var n_dorme: bool = n.has_meta("dormindo")
		var n_perto := false
		if (n.guarda and n._foe != null) or (NpcDialog.talking and NpcDialog.inst and NpcDialog.inst.npc == n):
			n_perto = true
		else:
			# os moradores existem só neste jogo (não são sincronizados): contam a tela daqui
			# e uma folga em volta, para acordarem antes de aparecer
			var vr: Rect2 = CharacterVisual.view_rect
			if not _srv and (vr.size.x <= 0.0 or vr.grow(NPC_FOLGA).has_point(n.global_position)):
				n_perto = true
			else:
				for g2: Vector2 in gente:
					if Rules.gdist(n.global_position, g2) < NPC_DORME_A:
						n_perto = true
						break
		if n_perto and n_dorme:
			n.remove_meta("dormindo")
			n.set_physics_process(true)
		elif not n_perto and not n_dorme:
			n.set_meta("dormindo", true)
			n.set_physics_process(false)
	# uma fatia dos monstros por vez (o mapa tem uns mil: todos juntos engasgavam o quadro)
	var todos := get_tree().get_nodes_in_group("monsters")
	_fatia = (_fatia + 1) % FATIAS
	for i in range(_fatia, todos.size(), FATIAS):
		var m: Node = todos[i]
		if not is_instance_valid(m):
			continue
		var dormindo: bool = m.has_meta("dormindo")
		if not (m.reserva and not m.reserva_ativa) and (m.boss or m.drag != null or m.dead or m.foe != null or m.info.get("dummy", false)):
			if dormindo:
				m.remove_meta("dormindo")
				m.set_physics_process(true)
			continue
		var perto := false
		var limite := DORME_A_CEL if Settings.is_mobile() else DORME_A
		for g: Vector2 in gente:
			if Rules.gdist(m.global_position, g) < limite:
				perto = true
				break
		if perto and dormindo:
			m.remove_meta("dormindo")
			m.set_physics_process(true)
		elif not perto and not dormindo and m.is_physics_processing():
			m.set_meta("dormindo", true)
			m.set_physics_process(false)
			if m.visual != null:
				m.visual.visible = false  # longe da tela: acorda e volta a desenhar sozinho


## O mundo tem milhares de peças de cenário (árvores, móveis, paredes): as que estão longe da tela
## ficam escondidas (a colisão continua). Menos itens para o motor percorrer a cada quadro.
const CENARIO_FOLGA := 700.0
const CENARIO_FOLGA_CEL := 380.0  # celular: tela menor e a câmera anda menos de uma olhada à outra


## As peças ficam separadas em quadrados do mundo: a cada olhada só mexe nos quadrados que
## entraram ou saíram da tela, em vez de conferir os milhares de peças (engasgava 4 vezes por segundo).
const QUADRADO := 320.0
var _cen := {}        # Vector2i -> peças do cenário
var _chao := {}       # Vector2i -> pedaços de chão (só no celular)
var _cen_vis := {}
var _chao_vis := {}
var _cen_n := -1
var _chao_meio := 0.0  # metade do maior pedaço de chão


func _montar_quadrados(celular: bool) -> void:
	_cen.clear()
	_chao.clear()
	_cen_vis.clear()
	_chao_vis.clear()
	for p in get_tree().get_nodes_in_group("cenario"):
		_guardar(_cen, p.global_position, p)
	if celular:
		for c in get_tree().get_nodes_in_group("chao_pedacos"):
			var area: Rect2 = c.get_meta("area")
			_chao_meio = maxf(_chao_meio, maxf(area.size.x, area.size.y) * 0.5)
			_guardar(_chao, area.get_center(), c)


func _guardar(onde: Dictionary, pos: Vector2, n: CanvasItem) -> void:
	var k := Vector2i((pos / QUADRADO).floor())
	if not onde.has(k):
		onde[k] = []
	onde[k].append(n)
	n.visible = false


func _mostrar_quadrados(onde: Dictionary, antes: Dictionary, r: Rect2) -> Dictionary:
	var a := Vector2i((r.position / QUADRADO).floor())
	var b := Vector2i((r.end / QUADRADO).floor())
	var agora := {}
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var k := Vector2i(x, y)
			agora[k] = true
			if not antes.has(k):
				_ligar(onde.get(k, []), true)
	for k in antes:
		if not agora.has(k):
			_ligar(onde.get(k, []), false)
	return agora


func _ligar(lista: Array, ver: bool) -> void:
	for n in lista:
		if is_instance_valid(n):
			n.visible = ver and not n.has_meta("atras_da_casa")


func _cull_cenario() -> void:
	var vr: Rect2 = CharacterVisual.view_rect
	if vr.size.x <= 0.0:
		return
	var celular := Settings.is_mobile()
	var folga := CENARIO_FOLGA_CEL if celular else CENARIO_FOLGA
	var total := get_tree().get_node_count_in_group("cenario") + (get_tree().get_node_count_in_group("chao_pedacos") if celular else 0)
	if total != _cen_n:
		_cen_n = total
		_montar_quadrados(celular)
	# os quadrados já arredondam para mais, por isso a folga pode ser um pouco menor
	_cen_vis = _mostrar_quadrados(_cen, _cen_vis, vr.grow(folga - QUADRADO * 0.4))
	if celular:
		_chao_vis = _mostrar_quadrados(_chao, _chao_vis, vr.grow(folga * 0.6 + _chao_meio))


func _ver_batalha() -> void:
	var p = get_tree().get_first_node_in_group("player")
	var alvo = p.get("foe") if p != null else null
	if SpellArt._fx_vivos > 2 or (alvo != null and is_instance_valid(alvo) and not alvo.dead):
		_batalha_t = 4.0
	em_batalha = _batalha_t > 0.0
	if Settings.modo60():
		CharacterVisual.lod = true


## Só as luzes perto da tela ficam ligadas (a cidade tem centenas; cada uma pesa no desenho).
## Usa `enabled`, que não mexe na regra de quantas luzes decorativas ficam acesas por nível (`visible`).
func _cull_lights() -> void:
	var vp := get_viewport()
	var inv := vp.get_canvas_transform().affine_inverse()
	var half := vp.get_visible_rect().size * 0.5
	var c := inv * half
	var sc := inv.get_scale()
	var r := Vector2(half.x * sc.x, half.y * sc.y).length() + 80.0
	# só as mais próximas do centro ficam acesas: cada luz acesa refaz o desenho da área dela
	var cand: Array = []
	for l in get_tree().get_nodes_in_group("luz_cull"):
		var raio: float = 128.0 * maxf(l.texture_scale, 0.1) + 40.0
		var d: float = l.global_position.distance_to(c)
		if d < r + raio:
			cand.append([d - raio * 0.5, l])
		elif l.enabled:
			l.enabled = false
	cand.sort_custom(func(x, y): return x[0] < y[0])
	var cap: int = 1 if Settings.modo60() else [2, 3, 4, 6, 8, 10][clampi(Settings.legado(), 1, 6) - 1]
	for i in cand.size():
		var on: bool = i < cap
		var l2: PointLight2D = cand[i][1]
		if l2.enabled != on:
			l2.enabled = on


## Servidor dedicado: daqui só serve pôr para dormir os monstros que estão longe de todos.
var _srv := false
## A administração parou os monstros: ninguém acorda até ela soltar.
static var parados := false


func so_servidor() -> void:
	_srv = true
	if _esta_t > 0.0:
		_esta_t = 0.0
		_estaticos_sem_mascara()
		get_tree().node_added.connect(_estatico_novo)


func _process(delta: float) -> void:
	if _srv:
		_sono_t -= delta
		if _sono_t <= 0.0:
			_sono_t = 0.6 / FATIAS
			_dormir_monstros()
		return
	if get_window().size != _win:
		apply()
	if _aura_lv != Settings.level_now:
		_aura_lv = Settings.level_now
		# raio do herói: nos níveis baixos (e no celular) menor, pois cobre a tela inteira e pesa
		var esc := 2.2 if _aura_lv <= 2 else (3.0 if _aura_lv <= 4 else 3.6)
		for a in get_tree().get_nodes_in_group("qualidade_aura"):
			a.texture_scale = esc
	_batalha_t -= delta
	_cull_t -= delta
	if _cull_t <= 0.0:
		_cull_t = 0.25
		_ver_batalha()
		_cull_lights()
		_cull_cenario()
	if _esta_t > 0.0:
		_esta_t -= delta
		if _esta_t <= 0.0:
			_estaticos_sem_mascara()
			get_tree().node_added.connect(_estatico_novo)
	_sono_t -= delta
	if _sono_t <= 0.0:
		_sono_t = 0.6 / FATIAS
		_dormir_monstros()
	_acc += delta
	_warm -= delta
	_ceil_t -= delta
	if _ceil_t <= 0.0:
		_ceil = _teto()
	_frames += 1
	if _acc < 4.0:
		return
	fps = _frames / _acc
	SpellArt.adaptar(fps)
	_fisica_da_batalha()
	# com o FPS baixo, quem não é o jogador perde as peças pequenas (ombros, luvas, botas, capa): menos desenhos
	if fps < 38.0 or Settings.modo60():
		CharacterVisual.lod = true
	elif fps > 48.0:
		CharacterVisual.lod = false
	_perf_log(_frames)
	_acc = 0.0
	_frames = 0
	if Settings.quality != 0 or force_full:
		return
	# os primeiros segundos (mundo carregando) não contam: o FPS cai e travava a qualidade no mínimo
	if _warm > 37.0:
		return
	# minimizado ou atrás de outro programa o Windows segura o jogo: essa medida não diz nada da placa
	if get_window().mode == Window.MODE_MINIMIZED or not get_window().has_focus():
		_bad = 0
		return
	# automática: 2 medições ruins seguidas baixam; 8 boas seguidas (16 s) sobem
	# subir: medições a 54+ contam; uma queda curta (luta) só desconta 1, não zera.
	# baixar: 2 medições seguidas abaixo de 40 (45 no celular, onde o nível sobe fácil demais).
	if fps < (45.0 if Settings.is_mobile() else 40.0):
		_bad += 1
		_good = 0
	elif fps >= 54.0:
		_good += 1
		_bad = 0
	else:
		_bad = 0
		_good = maxi(0, _good - 1)
	if Prof.on:
		print("ARSONQ fps=%.1f nivel=%d bom=%d ruim=%d teto=%d" % [fps, Settings.level_now, _good, _bad, _ceil])
	if _bad >= 2 and Settings.level_now > 1:
		_ceil = mini(Settings.level_now - 1, _teto())
		# tenta de novo em 5 minutos; cada nova queda dobra a espera (sem ficar oscilando)
		_ceil_t = _espera
		_espera = minf(_espera * 2.0, 900.0)
		Settings.level_now -= 1
		_bad = 0
		apply()
	elif _good >= 15 and Settings.level_now >= _ceil and _ceil < _teto():
		_ceil += 1      # um minuto folgado: foi só um engasgo, não precisa esperar o prazo todo no nível baixo
		_good = 0
	elif _good >= (1 if _warm > 0.0 else 3) and Settings.level_now < _ceil:
		Settings.level_now += 1
		_good = 0
		apply()


## Luta pesada no computador: a física (todos os monstros) passa de 60 para 30 vezes por segundo,
## como já é no celular. Com 24 a 40 monstros isso rendeu de 40% a 70% mais FPS; abaixo de 35 FPS
## a tela já não mostra diferença. Volta a 60 quando a luta acaba.
func _fisica_da_batalha() -> void:
	if Settings.is_mobile():
		return  # o celular já roda a 30 o tempo todo (ver _ready)
	var leve := Engine.physics_ticks_per_second == 30
	if not leve and em_batalha and fps < 35.0:
		Engine.physics_ticks_per_second = 30
		Engine.max_physics_steps_per_frame = 2
	elif leve and (not em_batalha or fps > 70.0):
		Engine.physics_ticks_per_second = 60
		Engine.max_physics_steps_per_frame = 3


var _log_n := 0


## A cada ~5 s (no Android): FPS, tempo de processamento, desenhos, objetos e o tempo de cada parte.
func _perf_log(frames: int) -> void:
	if not Prof.on:
		return
	_log_n += 1
	if _log_n == 2:
		_census()   # uma vez só: percorre os milhares de nós e trava o quadro
	var vis := 0
	for a in get_tree().get_nodes_in_group("actors"):
		if a.visual and a.visual.visible:
			vis += 1
	var lights := 0
	for l in get_tree().get_nodes_in_group("luz_cull"):
		if l.visible and l.enabled:
			lights += 1
	print("ARSONPERF fps=%.1f nivel=%d proc=%.1fms fis=%.1fms desenhos=%d objs=%d prims=%d nos=%d atores_visiveis=%d luzes=%d mem=%dMB | %s" % [fps, Settings.level_now,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		vis, lights, int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), "" if Prof.segurar else Prof.report(frames)])


## Quantos objetos de cada tipo existem (e quantos visíveis), para achar o que pesa.
func _census() -> void:
	var tot := {}
	var vis := {}
	var procs := {}
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var k := n.get_class()
		var sc = n.get_script()
		if sc:
			var arq := str(sc.resource_path).get_file().get_basename()
			if arq == "":
				# classe interna: identifica pelo script e pelo pai (ex.: Mushrooms, Crystal, DrawFx)
				arq = "interna#%d@%s" % [int(sc.get_instance_id()) % 100000, n.get_parent().name.get_slice("@", 0) if n.get_parent() else "?"]
			k = arq + ":" + k
		tot[k] = int(tot.get(k, 0)) + 1
		if n is CanvasItem and n.is_visible_in_tree():
			vis[k] = int(vis.get(k, 0)) + 1
		if n.is_processing() or n.is_physics_processing():
			procs[k] = int(procs.get(k, 0)) + 1
	var keys := tot.keys()
	keys.sort_custom(func(x, y): return tot[x] > tot[y])
	var out := PackedStringArray()
	for k in keys.slice(0, 18):
		out.append("%s=%d/vis%d/proc%d" % [k, tot[k], int(vis.get(k, 0)), int(procs.get(k, 0))])
	print("ARSONCENSO ", " ".join(out))

