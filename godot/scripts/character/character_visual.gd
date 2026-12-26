class_name CharacterVisual
extends Node2D
## Monta o personagem em camadas (corpo + um nó por slot), mantém todas
## sincronizadas na mesma direção/animação/quadro e reordena as camadas
## conforme a direção (capa atrás ou na frente, escudo do lado certo...).

const FPS := 10.0
const Series := preload("res://scripts/equipment/item_series.gd")
const Classe := preload("res://scripts/equipment/item_classe.gd")
const AuraSerie := preload("res://scripts/character/aura_serie.gd")
var _aura_serie: Node2D
## Animações com ritmo próprio (quadros por segundo).
const RITMO := {"sleep": 2.2, "wake": 5.5, "dive": 12.0, "mine": 8.0 / 0.9, "chop": 8.0 / 0.9, "forge": 8.0 / 0.8,
	"saw": 6.0 / 0.8, "scissor": 6.0 / 0.9, "pestle": 6.0 / 0.9, "quill": 6.0 / 1.2, "scrape": 6.0 / 1.0, "weave": 6.0 / 1.1, "reap": 6.0 / 0.9, "fill": 6.0 / 2.7, "hoe": 8.0 / 0.9}
## Animações de coleta: a ferramenta toma o lugar da arma (e a mão esquerda fica livre no cabo).
## Vale também para os outros jogadores, que só recebem o nome da animação.
const FERRAMENTAS := {"mine": "picareta", "chop": "machado", "forge": "martelo", "saw": "serrote", "scissor": "tesoura", "pestle": "pilao",
	"quill": "pena", "scrape": "raspador", "weave": "lancadeira", "reap": "foice", "hoe": "enxada", "fish": "vara"}
## Voando na nuvem (nuvem_voadora.gd): direção em 16 avos de volta; menor que 0 = de pé.
var sentado := -1.0
## Quem está num bicho (e não na nuvem) monta de verdade: uma perna de cada lado, mãos na rédea (animação "ride").
var montado := false
## A pose de montar tem os pés mais baixos, então o desenho desce menos na folha: o que vem emprestado da pose sentada
## (capacete, cabelo, mochila, capa, cajado nas costas) sobe isto para casar.
const MONTAR_SOBE := Vector2(0, -5.55)
const DO_TRONCO := [S.HEAD, S.BACKPACK, S.CAPE, S.MAIN_HAND, S.OFF_HAND, S.RING_1, S.ACCESSORIES]


## O corpo e a roupa que passa pelas pernas têm a pose de montar? Se faltar em alguma peça, todos ficam na pose sentada.
func cavalga() -> bool:
	if not montado:
		return false
	for sl in layers:
		var l: EquipLayer = layers[sl]
		if sl == CAPE_FRONT or DO_TRONCO.has(sl) or l.item == null or (sl != -1 and no_corpo(sl)):
			continue
		if l._sprite == null:
			if sl == -1:
				return false
			continue
		if not l.item.supports("ride"):
			return false
	return true
## Transformado (o tigre do Druida, world/montaria.gd): o corpo não aparece, quem aparece é o bicho.
var oculto := false
var na_mao := ""  # ferramenta empunhada agora ("" = o equipamento normal)
## Camada extra desenhada na frente (capuz/manto da capa).
const CAPE_FRONT := 100
const S := EquipSlot.Slot
const BASE_DEPTH := {
	-1: 0.0,
	EquipSlot.Slot.LEGS: 0.1,
	EquipSlot.Slot.FEET: 0.15,
	EquipSlot.Slot.CHEST: 0.2,
	EquipSlot.Slot.HANDS: 0.3,
	EquipSlot.Slot.SHOULDERS: 0.4,
	EquipSlot.Slot.ACCESSORIES: 0.45,
	EquipSlot.Slot.HEAD: 0.5,
}

var body_colors: Dictionary = {}
## Corpo renderizado (EquipmentItem com SpriteFrames). Nulo = arte provisória.
var body_item: EquipmentItem
var equipment: EquipmentComponent
var layers: Dictionary = {}
var dir := "S"
var anim := "idle"
var _phase := 0.0
var _time := 0.0
var _frame := 0
var _frame_acc := 0.0
## Andando para trás, de frente para o alvo: os passos tocam ao contrário.
var recua := false
var _order_key := ""
## Segundos desde o começo da animação atual (golpes e magias usam para o movimento).
var _anim_t := 0.0
## Área do mundo na tela (o jogador atualiza): quem está fora não é desenhado nem animado.
static var view_rect := Rect2()
## FPS baixo: personagens que não são o jogador escondem as peças pequenas (ligado pelo Perf).
static var lod := false
const LOD_SLOTS := [S.SHOULDERS, S.HANDS, S.FEET, S.CAPE]
var _draw_acc := 1.0
## Quantas vezes por segundo o desenho é refeito (no navegador o desenho por código é mais lento).
var draw_hz := 30.0
## O personagem do jogador sempre anima liso; os outros seguem a qualidade.
var is_main := false
## Retrato da tela inicial: não está no mundo, então o corte de quem está fora da tela não vale.
var retrato := false
## Cabelo, barba, raça e cor da pele (aparencia_camada.gd). Nulo = o corpo de sempre.
var aparencia
var _eye_light: PointLight2D
var _core_light: PointLight2D


## Corpo que já vem desenhado inteiro (monstros, invocações, guardas): só a camada do corpo é
## criada. As de equipamento (14 por criatura, e há quase mil monstros no mapa) só nascem se
## algo for vestido. Deixa o jogo carregar bem mais rápido e pesar menos.
var so_corpo := false


## Troca o corpo depois de montado (ex.: jogador da rede, cuja classe chega depois).
func set_body(it: EquipmentItem) -> void:
	if it == null or it == body_item:
		return
	body_item = it
	if layers.has(-1):
		layers[-1].set_item(corpo_atual())
	# os itens passam a usar as camadas 3D do corpo renderizado
	for s2 in layers:
		if s2 != -1:
			layers[s2].set_item(layers[s2].item)
	_conferir_conjunto()
	for s in layers:
		layers[s].queue_redraw()


func setup(eq: EquipmentComponent) -> void:
	equipment = eq
	for s in ([-1] if so_corpo else [-1] + EquipSlot.all() + [CAPE_FRONT]):
		var l := _nova_camada(s)
		if s == CAPE_FRONT:
			l.set_item(eq.get_item(S.CAPE))
		elif s != -1:
			l.set_item(eq.get_item(s))
		else:
			l.set_item(body_item)
	eq.equipment_changed.connect(_on_equipment_changed)
	if com_escudo():
		_ajustar_escudo()
	_conferir_conjunto()
	_atualizar_aura()
	if body_colors.get("core", false) and body_item == null:
		_core_light = LightKit.make(body_colors.get("core_col", Color(1, 0.45, 0.1)), 0.6, 0.2, false, 0.2)
		add_child(_core_light)
	if body_colors.get("glow_eyes", false) and body_item == null:
		_eye_light = LightKit.make(body_colors.get("eyes", Color(1, 0.55, 0.15)), 0.45, 0.08, false, 0.1)
		add_child(_eye_light)
	_reorder(true)


## Passa a desenhar as peças de outro conjunto (transmog: o que se vê não é o que conta nos atributos).
func trocar_fonte(eq: EquipmentComponent) -> void:
	if equipment == eq or so_corpo:
		return
	if equipment != null and equipment.equipment_changed.is_connected(_on_equipment_changed):
		equipment.equipment_changed.disconnect(_on_equipment_changed)
	equipment = eq
	eq.equipment_changed.connect(_on_equipment_changed)
	for s in EquipSlot.all():
		_on_equipment_changed(s, eq.get_item(s))


## Troca a cor do núcleo e dos olhos (skin da classe).
func set_glow(core_col: Color, eye_col: Color) -> void:
	body_colors["core_col"] = core_col
	body_colors["eyes"] = eye_col
	if _core_light:
		_core_light.color = core_col
	if _eye_light:
		_eye_light.color = eye_col
	for l in layers.values():
		l.queue_redraw()


func com_escudo() -> bool:
	return na_mao == "" and equipment != null and not escondida(S.OFF_HAND) and EquipLayer.eh_escudo(equipment.get_item(S.OFF_HAND))


## O jogador preferiu não ver esta peça (character/aparencia.gd)? Ela continua vestida.
func escondida(slot: int) -> bool:
	return aparencia != null and Aparencia.escondida(aparencia.a, S.CAPE if slot == CAPE_FRONT else slot)


## Segundo conjunto de folhas (golpes marciais): usado quando a animação pedida está nele.
var corpo_extra: EquipmentItem
## animação do corpo extra -> quadros por segundo (tocam uma vez e param no último quadro)
var ritmo_extra := {}
## animação do próprio corpo -> quadros por segundo, quando ele não segue o ritmo geral
var ritmo_corpo := {}


## Armadura que substitui o corpo e as roupas enquanto durar (Casca de Árvore). Arma e mão esquerda continuam.
var armadura: EquipmentItem
const FORA_DA_ARMADURA := [-1, S.MAIN_HAND, S.OFF_HAND]
## Corpo já vestido com a armadura inteira de um conjunto da classe (uma folha só: nada atravessa nada).
var conjunto: EquipmentItem
var _conj_nome := ""
var _ouvindo := false


## Este espaço já está desenhado na folha do conjunto inteiro (ou da armadura mágica)?
func no_corpo(slot: int) -> bool:
	if armadura != null:
		return not FORA_DA_ARMADURA.has(slot)
	return conjunto != null and not FORA_DA_ARMADURA.has(slot) and slot != S.BACKPACK


## Confere se as 7 peças de armadura são do mesmo conjunto e troca as camadas pela folha única.
func _conferir_conjunto() -> void:
	if body_item == null or so_corpo or equipment == null:
		return
	if not _ouvindo:
		for it: EquipmentItem in equipment.all().values():
			if String(it.id).begins_with("classe."):
				_ouvindo = true
				Classe.Arte.no().chegou.connect(_chegou_folha)
				break
	var nome := Classe.inteiro(equipment)
	if nome != "" and aparencia != null and (aparencia.pele_propria() or Classe.ARMADURA.any(func(pc): return escondida(Classe.SLOTS[pc]))):
		nome = ""      # a folha única já vem com tudo, até a pele: com peça escondida, outra pele ou só ossos, é peça por peça
	var qual: String = Classe.Arte.escolhe(nome, "completo", retrato) if nome != "" else ""
	var novo: EquipmentItem = Classe.Arte.folha(qual) if qual != "" else null
	var modo := 0 if nome == "" else (1 if novo == null else 2)
	if novo == conjunto and nome == _conj_nome:
		return
	conjunto = novo
	_conj_nome = nome
	for s2 in layers:
		if s2 != CAPE_FRONT and not FORA_DA_ARMADURA.has(s2) and s2 != S.BACKPACK and layers[s2].inteiro != modo:
			layers[s2].inteiro = modo
			layers[s2].set_item(layers[s2].item)
	if layers.has(-1) and layers[-1].item != corpo_atual():
		layers[-1].set_item(corpo_atual())
	_draw_acc = 1.0
	_reorder(true)


func _chegou_folha(conj: String, peca: String) -> void:
	conj = conj.trim_suffix("_hd")
	if equipment == null or not equipment.all().values().any(func(it):
		var c := Classe.conjunto(String(it.id))
		return c == conj or (c != "" and c.get_slice("_", 0) + "_1" == conj)):      # as do nível 1 cobrem as que ainda não chegaram
		return
	_conferir_conjunto()
	if peca == "completo":
		return
	for l: EquipLayer in layers.values():
		l.conferir()
	_draw_acc = 1.0


func vestir(it: EquipmentItem) -> void:
	if it == armadura or body_item == null or so_corpo:
		return
	armadura = it
	if layers.has(-1):
		layers[-1].set_item(corpo_atual())
	for s2 in layers:
		if not FORA_DA_ARMADURA.has(s2):
			layers[s2].visible = it == null and layers[s2].item != null
	_draw_acc = 1.0


## Corpo desenhado agora: o corpo base ganha a mão esquerda fechada quando há escudo.
func corpo_atual() -> EquipmentItem:
	if armadura != null and na_mao == "":   # coletando, volta o corpo normal (a armadura não tem a animação)
		return armadura
	if conjunto != null:
		return conjunto
	if aparencia != null and body_item != null and body_item == Actor.sprite_body(Actor.CORPO_BASE):
		var ossos: EquipmentItem = aparencia.corpo(com_escudo())
		if ossos != null:
			return ossos
	if body_item != null and com_escudo() and body_item == Actor.sprite_body(Actor.CORPO_BASE):
		var outro := Actor.sprite_body(EquipLayer.CORPO_ESCUDO)
		if outro != null:
			return outro
	return body_item


func _ajustar_escudo() -> void:
	if layers.has(-1) and layers[-1].item != corpo_atual():
		layers[-1].set_item(corpo_atual())
	if layers.has(S.HANDS):
		layers[S.HANDS].set_item(layers[S.HANDS].item)
	_reorder(true)


static func _ferramenta(qual: String) -> EquipmentItem:
	var it := EquipmentItem.new()
	it.id = StringName(qual)
	it.placeholder_style = StringName(qual)
	it.placeholder_color = Color(0.5, 0.33, 0.19)    # cabo de madeira
	it.placeholder_accent = Color(0.74, 0.77, 0.84)  # cabeça de ferro
	if not qual in ["picareta", "machado", "martelo"]:
		it.placeholder_color = Color(0.8, 0.8, 0.8)      # as novas já trazem a cor do cabo no desenho
	return it


## Troca a arma e a mão esquerda pela ferramenta de coleta, ou devolve o equipamento.
func _empunhar(qual: String) -> void:
	na_mao = qual
	if equipment == null or body_item == null or so_corpo:
		return
	for s: int in [S.MAIN_HAND, S.OFF_HAND]:
		if not layers.has(s):
			_nova_camada(s)
		var it: EquipmentItem = equipment.get_item(s)
		if qual != "":
			it = _ferramenta(qual) if s == S.MAIN_HAND else null
		layers[s].set_item(it)
	_ajustar_escudo()
	_draw_acc = 1.0


func _on_equipment_changed(slot: int, item: EquipmentItem) -> void:
	if na_mao != "" and (slot == S.MAIN_HAND or slot == S.OFF_HAND):
		return  # volta ao equipamento quando largar a ferramenta
	if not layers.has(slot):
		_nova_camada(slot)
		_reorder(true)
	layers[slot].set_item(item)
	if slot == S.OFF_HAND:
		_ajustar_escudo()
	if slot == S.CAPE:
		if not layers.has(CAPE_FRONT):
			_nova_camada(CAPE_FRONT)
			_reorder(true)
		layers[CAPE_FRONT].set_item(item)
	_conferir_conjunto()
	_atualizar_aura()


func _nova_camada(s: int) -> EquipLayer:
	var l := EquipLayer.new()
	l.slot = s
	l.body_colors = body_colors
	l.name = "Corpo" if s == -1 else ("CapaFrente" if s == CAPE_FRONT else EquipSlot.slot_name(s))
	add_child(l)
	layers[s] = l
	return l


## Aura de quem veste um conjunto completo (o de nível mais alto; senão, o de nome próprio).
func _atualizar_aura() -> void:
	var melhor := []
	for c in Series.completos(equipment):
		if melhor.is_empty() or c[0] > melhor[0]:
			melhor = c
	var nomeado := ""
	if melhor.is_empty():
		var n := ItemSets.contar(equipment)
		for k: String in n:
			if int(n[k]) >= ItemSets.COMPLETO:
				nomeado = k
	if melhor.is_empty() and nomeado == "":
		if _aura_serie != null:
			_aura_serie.remover()
			_aura_serie = null
		return
	if _aura_serie == null:
		_aura_serie = AuraSerie.new()
		_aura_serie.show_behind_parent = true
		add_child(_aura_serie)
		add_child(_aura_serie.frente)  # _reorder põe as camadas antes: este fica por cima
	if nomeado != "":
		_aura_serie.definir_conjunto(nomeado, ItemSets.dados(nomeado).cor)
	else:
		_aura_serie.definir(melhor[0], melhor[1])


## Jogo lento: a física roda 2 ou 3 vezes por quadro e a pose era calculada em todas, mas só a
## última aparece na tela. Guarda o tempo das repetidas e aplica junto na próxima.
var _tick_quadro := -1
var _tick_sobra := 0.0


func tick(delta: float, new_dir: String, new_anim: String, speed: float) -> void:
	if sentado >= 0.0 and new_anim != "death":
		new_anim = "ride" if cavalga() else "sit"
		new_dir = Actor.SPRITE_DIRS[(int(roundf(sentado)) % 16) / 2]
	var quadro := Engine.get_process_frames()
	if quadro == _tick_quadro and new_anim == anim and new_dir == dir and Engine.is_in_physics_frame():
		_tick_sobra += delta
		return
	_tick_quadro = quadro
	var t0 := Prof.t()
	_tick_inner(delta + _tick_sobra, new_dir, new_anim, speed)
	_tick_sobra = 0.0
	Prof.add("pose_personagens", t0)


func _tick_inner(delta: float, new_dir: String, new_anim: String, speed: float) -> void:
	_time += delta
	if new_anim != anim:
		_frame = 0
		_anim_t = 0.0
	_anim_t += delta
	dir = new_dir
	anim = new_anim
	var ferramenta := str(FERRAMENTAS.get(anim, ""))
	if ferramenta != na_mao:
		_empunhar(ferramenta)
	if anim == "walk" or anim == "run":
		_phase += delta * speed * (-0.085 if recua else 0.085)
	else:
		_phase = lerpf(_phase, roundf(_phase / PI) * PI, delta * 8.0)
	var extra := corpo_extra != null and ritmo_extra.has(anim)
	_frame_acc += delta * float(ritmo_extra[anim] if extra else ritmo_corpo.get(anim, RITMO.get(anim, FPS)))
	while _frame_acc >= 1.0:
		_frame_acc -= 1.0
		_frame = posmod(_frame - 1, 55440) if recua and (anim == "walk" or anim == "run") else _frame + 1
	if (anim == "sit" or anim == "ride") and sentado >= 0.0:
		_frame = int(roundf(sentado)) % 2      # o segundo quadro é a direção do meio
	if anim == "fish":      # lança uma vez e fica com a vara à frente, esperando
		_frame = int(_anim_t * 10.0) % 8 if _anim_t < 0.8 else 0
	if extra:
		_frame = mini(_frame, corpo_extra.sprite_frames.get_frame_count("%s_%s" % [anim, dir]) - 1)
	if corpo_extra != null and layers.has(-1):
		var quer: EquipmentItem = corpo_extra if extra else corpo_atual()
		if layers[-1].item != quer and quer != null:
			layers[-1].set_item(quer)
			_draw_acc = 1.0
	# a queda acontece uma vez só: fica no último quadro (caído no chão)
	if (anim == "death" or anim == "wake") and body_item != null and body_item.sprite_frames != null:
		var nm := "%s_%s" % [anim, dir]
		if body_item.sprite_frames.has_animation(nm):
			_frame = mini(_frame, body_item.sprite_frames.get_frame_count(nm) - 1)
	# otimização: fora da tela não desenha; na tela, atualiza o desenho no máximo 30x por segundo
	if not retrato and view_rect.size.x > 0.0 and not view_rect.has_point(global_position):
		visible = false
		_draw_acc = 1.0
		return
	visible = not oculto
	if oculto:
		_draw_acc = 1.0
		return
	_draw_acc += delta
	if _draw_acc < 1.0 / (draw_hz if is_main else minf(draw_hz, Settings.anim_hz())):
		return
	_draw_acc = 0.0
	var pose := PlaceholderPainter.pose(dir, anim, _phase, _time, _anim_t)
	for l: EquipLayer in layers.values():
		l.update_pose(dir, anim, _frame, pose)
	for sl in LOD_SLOTS:
		if layers.has(sl):
			var ly: EquipLayer = layers[sl]
			ly.visible = ly.item != null and not (lod and not is_main)
	if aparencia != null:
		aparencia.quadro(anim, dir, _frame)
		for s2 in layers:
			if s2 != -1 and escondida(s2) and (na_mao == "" or (s2 != S.MAIN_HAND and s2 != S.OFF_HAND)):
				layers[s2].visible = false
	if armadura != null and na_mao == "":
		for s3 in layers:
			if not FORA_DA_ARMADURA.has(s3):
				layers[s3].visible = false
	elif conjunto != null:
		for s4 in layers:
			if no_corpo(s4):
				layers[s4].visible = false
	if _eye_light:
		_eye_light.visible = pose.toward
		_eye_light.position = pose.head + Vector2(0, 0.5)
	if _core_light:
		_core_light.visible = pose.toward
		_core_light.position = Vector2(0, -51)
	_reorder(false)


## Profundidade de cada camada para a direção atual (menor = desenhado antes).
func _depth(slot: int, f: Vector2) -> float:
	var r := Vector2(-f.y, f.x)
	if anim == "sit" or anim == "ride":      # cajado atravessado nas costas, livro na frente do joelho, pés por baixo da saia
		if slot == S.MAIN_HAND:
			return 1.0 if f.y < -0.1 else 0.05
		if slot == S.OFF_HAND and not com_escudo():
			return 1.1 if f.y >= -0.1 else 0.07
		if slot == S.FEET and layers.has(S.LEGS) and layers[S.LEGS].item != null and layers[S.LEGS].item.placeholder_style in [&"kilt", &"wolfskirt"]:
			return 0.09
	if slot == S.CAPE:
		return -1.0 - f.y * 5.0
	if slot == S.BACKPACK:      # nas costas, por cima da capa; de frente, atrás de tudo
		if conjunto != null and absf(f.y) <= 0.1:
			return 0.04      # a folha única já tem a capa: a mochila, recortada, fica logo por cima
		return -0.95 - f.y * 5.0 if f.y <= 0.1 else -1.05 - f.y * 5.0
	if slot == CAPE_FRONT:
		return 0.6
	# mão direita = lado r; esquerda = lado -r. O item fica na frente do corpo quando o lado dele
	# está virado para a câmera, e atrás quando o personagem está de costas (o item fica do outro lado).
	# Nas camadas 3D o corpo já recorta o que está atrás dele, então "atrás" é logo acima do corpo
	# (a roupa e a capa continuam cobrindo o item).
	var tras := body_item != null
	if slot == S.MAIN_HAND and na_mao != "":
		return 1.0 if f.y >= -0.1 else 0.05  # duas mãos: segue o lado para onde o corpo olha
	if slot == S.MAIN_HAND:
		if r.y * 0.8 + f.y * 0.6 >= -0.1:
			return 1.0
		return 0.05 if tras else -2.0
	if slot == S.OFF_HAND:
		if -r.y * 0.8 + f.y * 0.6 >= -0.1:
			return 1.1
		return 0.07 if tras else -2.1
	return BASE_DEPTH.get(slot, 0.0)


## Elmo vestido e aparecendo (cobre o cabelo)?
func elmo_a_mostra() -> bool:
	return equipment != null and equipment.get_item(S.HEAD) != null and not escondida(S.HEAD)


## A aparência mudou: monta de novo a pose na próxima vez.
func refazer() -> void:
	_draw_acc = 1.0
	_conferir_conjunto()
	for s in layers:
		if s != -1 and armadura == null and not no_corpo(s):
			layers[s].visible = layers[s].item != null and not escondida(s)
	if equipment != null and not so_corpo and body_item != null:
		_ajustar_escudo()
	_reorder(true)


func _reorder(force: bool) -> void:
	var chave := dir + ("_sit" if anim == "sit" or anim == "ride" else "")
	if not force and _order_key == chave:
		return
	_order_key = chave
	var f := Iso.dir_vector(dir)
	var keys: Array = layers.keys()
	keys.sort_custom(func(a, b): return _depth(a, f) < _depth(b, f))
	if aparencia == null or aparencia._sp.is_empty():
		for i in keys.size():
			move_child(layers[keys[i]], i)
		return
	var todos := keys.map(func(k): return [_depth(k, f), layers[k]])
	for p: String in aparencia._sp:
		todos.append([aparencia.profundidade(p, dir), aparencia._sp[p]])
	todos.sort_custom(func(x, y): return x[0] < y[0])
	for i in todos.size():
		move_child(todos[i][1], i)
