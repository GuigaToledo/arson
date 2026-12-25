extends Control
## Personagem vivo dentro de uma tela: corpo, equipamento e aparência, com giro. Sem class_name: quem usa faz preload.

const LADOS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]

var classe := "fogo"
var equip = null                    # espaço -> item; null = os itens com que a classe começa; {} = sem nada
var aparencia: Dictionary = {}
var escala := 1.6
var lado := 0
var sem_cabeca := false          # tira o chapéu para o cabelo e o rosto aparecerem
var _vis: CharacterVisual
var _raiz: Node2D
var _acc := 0.0
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	montar()


func mostrar(c: String, itens = null, a := {}) -> void:
	classe = c
	equip = itens
	aparencia = a
	if is_inside_tree():
		montar()


## Só a aparência mudou: não refaz o corpo.
func vestir(a: Dictionary) -> void:
	aparencia = a
	if _vis != null:
		Aparencia.aplicar(_vis, aparencia)


func girar(s: int) -> void:
	lado = posmod(lado + s, LADOS.size())
	if _vis != null:
		_vis.tick(0.0, LADOS[lado], "idle", 0.0)


func montar() -> void:
	if _raiz != null:
		_raiz.queue_free()
	_raiz = Node2D.new()
	add_child(_raiz)
	var eq := EquipmentComponent.new()
	_raiz.add_child(eq)
	var ci := MageClass.info(classe)
	if equip == null:
		for id in ci.itens:
			var it := ItemDB.get_item(id)
			if not (sem_cabeca and it != null and it.slot == EquipSlot.Slot.HEAD):
				eq.equip(it)
	else:
		eq.load_ids(equip)
	_vis = CharacterVisual.new()
	_vis.body_colors = {"eyes": ci.olhos, "core_col": ci.nucleo}
	var bp := Actor.class_body(classe)
	if bp.ends_with(".json"):
		_vis.body_item = Actor.sprite_body(bp)
	_vis.is_main = true
	_vis.retrato = true
	_raiz.add_child(_vis)
	_vis.setup(eq)
	_vis.scale = Vector2(escala, escala)
	if not aparencia.is_empty():
		Aparencia.aplicar(_vis, aparencia)
	_vis.tick(0.0, LADOS[lado], "idle", 0.0)
	_por_no_lugar()
	queue_redraw()


func _por_no_lugar() -> void:
	if _vis != null:
		_vis.position = Vector2(size.x * 0.5, size.y - 11.0 * escala)


func _process(d: float) -> void:
	if _vis == null or not is_visible_in_tree():
		return
	_por_no_lugar()
	_acc += d
	_t += d
	if _acc > 1.0 / 20.0:
		_vis.tick(_acc, LADOS[lado], "idle", 0.0)
		_acc = 0.0
	queue_redraw()


## Roda de luz arcana no chão, sob os pés.
func _draw() -> void:
	var pe := Vector2(size.x * 0.5, size.y - 11.0 * escala)
	var r := 46.0 * escala
	draw_set_transform(pe, 0.0, Vector2(1.0, 0.36))
	for i in 5:
		var k := 1.0 - i * 0.18
		draw_circle(Vector2.ZERO, r * k, Color(0.34, 0.26, 0.86, 0.045 + 0.012 * sin(_t * 1.7)))
	draw_set_transform(Vector2.ZERO)
