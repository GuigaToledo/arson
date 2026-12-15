extends Node2D
## Recurso do mundo: rocha de minério ou árvore rara. Um trabalho a esgota; volta depois de um tempo.
## Cada jogador tem as suas (não passam pela rede). Sem class_name: quem usa faz preload.

const OBJ := "res://assets/objetos/"
## Ponto da imagem que fica no chão.
const APOIO := Vector2(75, 138)
const ESCALA := 0.5

## Árvores: cai ao ser cortada, o toco fica 1 minuto e depois ela cresce por mais 1 minuto.
const QUEDA := 1.15
const TOCO := 60.0
const CRESCE := 60.0
## Árvore comum: de 1 a 3 toras, trabalho curto.
const COMUM_QTD := 3
const COMUM_CICLO := 0.4

static var _metais := {}
static var _madeiras := {}
## Árvores comuns já cortadas: chave do lugar -> quando (ms). Vale enquanto o jogo está aberto.
static var arv_estado := {}
static var ilha: Node2D
## Altura do desenho na tela (para o toque e o nome).
var altura := 62.0

var metal := {}
var _cheia := true
## O que já saiu desta rocha neste trabalho (sai aos poucos; quem vai embora antes leva só o que saiu).
var trab := {}
var _volta_em := 0
var _sprite: Sprite2D
var _t := 0.0
## Árvore comum (peça do cenário): este nó só controla o corte; o desenho é o da peça.
var prop: Node2D = null
var chave := Vector2i.ZERO
var _corte_ms := 0
var _pivo: Node2D
var _lado := 1.0
var _fase := ""
var _tex_arvore: Texture2D


static func metais() -> Dictionary:
	if _metais.is_empty():
		var l = JSON.parse_string(FileAccess.get_file_as_string("res://data/metais.json"))
		for m in (l if l is Array else []):
			_metais[str(m.id)] = m
	return _metais


static func madeiras() -> Dictionary:
	if _madeiras.is_empty():
		var l = JSON.parse_string(FileAccess.get_file_as_string("res://data/madeiras.json"))
		for m in (l if l is Array else []):
			_madeiras[str(m.id)] = m
	return _madeiras


## Monta as rochas e as árvores raras do mapa.
static func espalhar(isl: Node2D) -> int:
	ilha = isl
	var n := 0
	for par in [["res://data/rochas.json", metais()], ["res://data/arvores.json", madeiras()]]:
		var lista = JSON.parse_string(FileAccess.get_file_as_string(par[0]))
		for r in (lista if lista is Array else []):
			var m: Dictionary = par[1].get(str(r[0]), {})
			if m.is_empty():
				continue
			var no = load("res://scripts/world/rocha.gd").new()
			no.metal = m
			no.position = Iso.to_screen(Vector2(float(r[1]), float(r[2])))
			isl.entities.add_child(no)
			n += 1
	return n


func _ready() -> void:
	add_to_group("rochas")
	_pivo = Node2D.new()
	add_child(_pivo)
	if prop != null:
		# árvore comum: o desenho e o corpo são da peça; aqui só o controle e a animação
		altura = minf(prop.height, 110.0)
		_sprite = Sprite2D.new()
		_sprite.centered = false
		_sprite.visible = false
		_pivo.add_child(_sprite)
		prop.tree_exited.connect(_peca_saiu)
		_cheia = true
		set_process(false)
		return
	add_to_group("cenario")  # o Perf esconde o que está longe da tela
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.scale = Vector2(ESCALA, ESCALA)
	var apoio: Array = metal.get("apoio", [APOIO.x, APOIO.y])
	_sprite.position = -Vector2(float(apoio[0]), float(apoio[1])) * ESCALA
	if metal.has("apoio"):
		altura = float(apoio[1]) * ESCALA
	_pivo.add_child(_sprite)
	var corpo := StaticBody2D.new()
	corpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 15.0
	forma.shape = c
	corpo.position = Vector2(0, -6)
	corpo.add_child(forma)
	add_child(corpo)
	_encher()


func _encher() -> void:
	_cheia = true
	_volta_em = 0
	_fase = ""
	_pivo.rotation = 0.0
	_pivo.scale = Vector2.ONE
	_pivo.modulate = Color.WHITE
	if prop != null:
		# árvore comum de volta: a peça reaparece e este controle some
		arv_estado.erase(chave)
		if is_instance_valid(prop):
			prop.visible = true
			_corpo_da_peca(true)
		queue_free()
		return
	_sprite.texture = load(OBJ + str(metal.get("img", "rocha_" + str(metal.id))) + ".png")
	if metal.has("apoio"):
		_sprite.position = -Vector2(float(metal.apoio[0]), float(metal.apoio[1])) * ESCALA
	set_process(true)


func cheia() -> bool:
	return _cheia


## O cenário em volta do jogador foi apagado (a peça saiu): o controle some; o estado fica guardado.
func _peca_saiu() -> void:
	if is_inside_tree():
		queue_free()


func eh_arvore() -> bool:
	return str(metal.get("prof", "")) == "corte"


## Minerada: apaga e volta depois. Árvore: cai, vira toco e cresce de novo.
func esgotar() -> void:
	_cheia = false
	trab = {}
	if eh_arvore():
		_corte_ms = Time.get_ticks_msec()
		_volta_em = _corte_ms + int((TOCO + CRESCE) * 1000.0)
		if prop != null:
			arv_estado[chave] = _corte_ms
		_iniciar_queda()
		return
	_volta_em = Time.get_ticks_msec() + int(metal.volta) * 1000
	_sprite.texture = load(OBJ + str(metal.get("vazia", "rocha_vazia")) + ".png")
	if metal.has("vazia"):
		_sprite.position = -Vector2(75, 40) * ESCALA  # o toco fica no pé da árvore


## Posição e escala do desenho da árvore comum, iguais às da peça.
func _copiar_peca() -> void:
	var r: Rect2 = prop._tex_rect()
	var sc: float = prop.tex_scale
	var foot: Vector2 = prop.tex_foot
	_sprite.scale = Vector2(-sc if prop.tex_flip else sc, sc)
	var tam: Vector2 = prop.tex.get_size()
	_sprite.position = foot + Vector2(-r.position.x if prop.tex_flip else r.position.x, r.position.y)
	_tex_arvore = prop.tex
	_sprite.texture = _tex_arvore


func _mostrar_arvore() -> void:
	if prop != null:
		_copiar_peca()
	else:
		_sprite.texture = load(OBJ + str(metal.get("img", "rocha_" + str(metal.id))) + ".png")
		if metal.has("apoio"):
			_sprite.position = -Vector2(float(metal.apoio[0]), float(metal.apoio[1])) * ESCALA


func _mostrar_toco() -> void:
	_sprite.texture = load(OBJ + "rara_toco.png")
	_sprite.scale = Vector2(ESCALA, ESCALA)
	var foot: Vector2 = prop.tex_foot if prop != null else Vector2.ZERO
	_sprite.position = foot - Vector2(75, 40) * ESCALA
	_pivo.rotation = 0.0
	_pivo.scale = Vector2.ONE
	_pivo.modulate = Color.WHITE


func _iniciar_queda() -> void:
	_lado = 1.0 if randf() < 0.5 else -1.0
	_fase = "queda"
	_mostrar_arvore()
	_sprite.visible = true
	if prop != null:
		prop.visible = false
		_corpo_da_peca(false)
		altura = 28.0  # só o toco responde ao toque
	set_process(true)


## Liga ou desliga a colisão do tronco da peça (o toco não bloqueia).
func _corpo_da_peca(ligar: bool) -> void:
	if prop == null:
		return
	for c in prop.get_children():
		if c is CollisionPolygon2D:
			(c as CollisionPolygon2D).set_deferred("disabled", not ligar)


func _poeira() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 26
	p.lifetime = 0.9
	p.explosiveness = 1.0
	p.direction = Vector2(_lado, -0.6)
	p.spread = 70.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 120.0
	p.gravity = Vector2(0, 160)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.2
	p.color = Color.html(str(metal.cor)).lerp(Color(0.45, 0.4, 0.3), 0.5)
	p.position = Vector2(_lado * 34.0, -6.0)
	add_child(p)
	get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(p): p.queue_free())


func _process(delta: float) -> void:
	if eh_arvore() and not _cheia:
		_animar_arvore()
		return
	_t += delta
	if _t < 0.3:
		return
	_t = 0.0
	if _volta_em > 0 and Time.get_ticks_msec() >= _volta_em:
		_encher()
	queue_redraw()


func _animar_arvore() -> void:
	var seg := float(Time.get_ticks_msec() - _corte_ms) / 1000.0
	if seg < QUEDA:
		# gira em volta do pé (cai devagar e acelera); no fim bate no chão
		var k := seg / QUEDA
		_pivo.rotation = _lado * 1.5 * k * k
		_pivo.modulate = Color(1, 1, 1, 1.0 if k < 0.8 else 1.0 - (k - 0.8) * 5.0)
		return
	if _fase == "queda":
		_fase = "toco"
		_poeira()
		if prop != null:
			_corpo_da_peca(true)  # o toco é pequeno; a colisão da peça segue valendo
		_mostrar_toco()
	if seg < TOCO:
		if _t_draw():
			queue_redraw()
		return
	if seg < TOCO + CRESCE:
		if _fase != "cresce":
			_fase = "cresce"
			_mostrar_arvore()
			_pivo.rotation = 0.0
		var g := (seg - TOCO) / CRESCE
		var e := g * g * (3.0 - 2.0 * g)
		var f := lerpf(0.08, 1.0, e)
		_pivo.scale = Vector2(f, f)
		_pivo.modulate = Color(1, 1, 1, lerpf(0.55, 1.0, e))
		if _t_draw():
			queue_redraw()
		return
	_encher()


func _t_draw() -> bool:
	_t += get_process_delta_time()
	if _t < 0.5:
		return false
	_t = 0.0
	return true


func _draw() -> void:
	var p: Node2D = get_tree().get_first_node_in_group("player")
	if p == null or p.global_position.distance_squared_to(global_position) > 220.0 * 220.0:
		return
	if prop != null and cheia():
		return
	var txt := "%s · nível %d" % [metal.nome, int(metal.nivel)] if cheia() else ("esgotada" if not eh_arvore() else _texto_arvore())
	var fonte := ThemeDB.fallback_font
	var larg := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	# nas árvores o nome vai ao pé: em cima a copa cobriria
	var pos := Vector2(-larg * 0.5, 18.0 if (metal.has("apoio") or prop != null) else -66.0)
	draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0, 0, 0, 0.9))
	draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.html(str(metal.cor)).lightened(0.35) if cheia() else Color(0.6, 0.57, 0.52))


func _texto_arvore() -> String:
	var seg := float(Time.get_ticks_msec() - _corte_ms) / 1000.0
	if seg < TOCO:
		return "toco · volta a crescer em %d s" % int(ceil(TOCO - seg))
	return "crescendo · %d s" % int(ceil(TOCO + CRESCE - seg))


## Madeira que as árvores comuns dão onde estão: a de maior nível que cabe na faixa da área.
static func madeira_da_zona(pos: Vector2) -> Dictionary:
	var nv := 1
	if ilha != null and ilha.has_method("faixa_de_nivel"):
		var f: Array = ilha.faixa_de_nivel(pos)
		if not f.is_empty():
			nv = int(f[0])
	var melhor: Dictionary = {}
	for id: String in madeiras():
		var m: Dictionary = madeiras()[id]
		if int(m.nivel) <= nv and (melhor.is_empty() or int(m.nivel) > int(melhor.nivel)):
			melhor = m
	return melhor


static func _chave_de(pr: Node2D) -> Vector2i:
	var g := Iso.to_grid(pr.global_position)
	return Vector2i(roundi(g.x * 8.0), roundi(g.y * 8.0))


## Controle de corte de uma árvore comum (peça do cenário). Cria sob demanda.
static func controle_da_peca(pr: Node2D) -> Node2D:
	var ch := _chave_de(pr)
	if pr.has_meta("ctl"):
		var ja = pr.get_meta("ctl")
		if is_instance_valid(ja):
			return ja
	var base: Dictionary = madeira_da_zona(pr.global_position)
	if base.is_empty():
		return null
	var m: Dictionary = base.duplicate()
	m["qtd_max"] = COMUM_QTD
	m["frac"] = COMUM_CICLO
	m["xp"] = maxi(1, int(base.xp) / 2)
	m["comum"] = true
	var no = load("res://scripts/world/rocha.gd").new()
	no.metal = m
	no.prop = pr
	no.chave = ch
	no.position = pr.position
	pr.get_parent().add_child(no)
	pr.set_meta("ctl", no)
	return no


## Peça de árvore comum (tronco sólido e desenho) que o toque em `p` acerta.
static func arvore_em(pl: Node2D, p: Vector2) -> Node2D:
	var melhor: Node2D = null
	for pr in Prop.arvores_perto(p, 5.0):
		if not pr.visible:
			continue
		var q: Vector2 = pr.global_position + pr.tex_foot
		var larg: float = minf(pr.tex.get_size().x * pr.tex_scale * 0.35, 44.0)
		if absf(p.x - q.x) < larg and p.y < q.y + 12.0 and p.y > q.y - minf(pr.height, 130.0):
			if melhor == null or pr.global_position.y > melhor.global_position.y:
				melhor = pr
	if melhor == null:
		return null
	return controle_da_peca(melhor)


## Ao recriar uma árvore que já foi cortada (o cenário é montado só perto do jogador).
static func reanexar(pr: Node2D) -> void:
	var ch := _chave_de(pr)
	if not arv_estado.has(ch):
		return
	var no = controle_da_peca(pr)
	if no == null:
		return
	no._corte_ms = int(arv_estado[ch])
	no._cheia = false
	no._lado = 1.0 if (ch.x + ch.y) % 2 == 0 else -1.0
	var seg := float(Time.get_ticks_msec() - no._corte_ms) / 1000.0
	if seg >= TOCO + CRESCE:
		no._encher()
		return
	pr.visible = false
	no._corpo_da_peca(true)
	no._sprite.visible = true
	no._fase = "toco" if seg < TOCO else "cresce"
	if seg < TOCO:
		no._mostrar_toco()
	else:
		no._mostrar_arvore()
	no.set_process(true)
