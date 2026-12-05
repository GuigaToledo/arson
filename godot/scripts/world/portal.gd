extends Node2D
## Portal: quem fica em cima por um instante vai para o destino. Só mexe no jogador local
## (a posição chega aos outros pela rede, como em qualquer passo). Sem class_name.

const ESPERA := 1.0
const RAIO := 1.1

var isl: Node2D
var origem := Vector2.ZERO   # tiles
var destino := Vector2.ZERO  # tiles
var titulo := ""
var nivel := 0
var carga := 0.0
var _armado := false  # só carrega depois que o jogador esteve fora (quem chega em cima não volta na hora)
var _t := 0.0


func montar(ilha: Node2D, de: Vector2, para: Vector2, nome_portal: String, nivel_rec: int) -> void:
	isl = ilha
	origem = de
	destino = para
	titulo = nome_portal
	nivel = nivel_rec
	position = Iso.to_screen(de)
	add_to_group("portais")
	var luz := LightKit.make(Color(0.65, 0.4, 1.0), 1.1, 2.0, false, 0.15)
	luz.range_item_cull_mask = 3
	luz.position = Vector2(0, -50)
	add_child(luz)
	isl.entities.add_child(self)


func _process(delta: float) -> void:
	_t += delta
	var pl = isl.get("player")
	if pl == null or not is_instance_valid(pl) or pl.dead:
		carga = 0.0
		return
	var d := Iso.to_grid(pl.global_position).distance_to(origem)
	if d > RAIO + 0.5:
		_armado = true
		carga = 0.0
	elif d <= RAIO and _armado:
		if carga == 0.0 and nivel > 0 and pl.level < nivel:
			pl._msg("Cuidado: as ilhas são para o nível %d ou mais" % nivel, Color(1.0, 0.5, 0.35))
		carga += delta
		if carga >= ESPERA:
			atravessar(pl)
	if d < 30.0:
		queue_redraw()


func atravessar(pl) -> void:
	carga = 0.0
	_armado = false
	pl.target = null
	pl.velocity = Vector2.ZERO
	pl.global_position = Iso.to_screen(destino)
	pl.reset_physics_interpolation()
	if pl.camera:
		pl.camera.reset_smoothing()
	# as invocações vêm junto
	var i := 0
	for sm in pl.summons.values():
		if is_instance_valid(sm) and not sm.dead:
			sm.global_position = pl.global_position + Vector2(-40 + 80 * (i % 2), 14 + 14 * i)
			i += 1
	SpellFx.ring(pl.get_parent(), pl.global_position, 1.8, Color(0.7, 0.45, 1.0), 0.5)
	pl.save()


func _draw() -> void:
	var cor := Color(0.65, 0.4, 1.0)
	var forca := 0.55 + 0.15 * sin(_t * 3.0) + 0.3 * minf(1.0, carga / ESPERA)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 46.0, Color(cor, 0.22 * forca))
	for k in 3:
		var a := _t * (1.2 + 0.5 * k) + k * 2.1
		draw_arc(Vector2.ZERO, 44.0 - k * 11.0, a, a + 4.2, 32, Color(cor.lightened(0.2 * k), forca), 3.0)
	draw_set_transform(Vector2.ZERO)
	for k in 7:
		var f := fmod(_t * 0.6 + k / 7.0, 1.0)
		var x := sin(k * 2.4 + _t) * 30.0
		draw_circle(Vector2(x, -f * 110.0), 2.5 * (1.0 - f) + 0.5, Color(cor.lightened(0.35), 1.0 - f))
	var fonte := ThemeDB.fallback_font
	var larg := fonte.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var p := Vector2(-larg * 0.5, -128)
	draw_string_outline(fonte, p, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.9))
	draw_string(fonte, p, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.88, 0.78, 1.0))
