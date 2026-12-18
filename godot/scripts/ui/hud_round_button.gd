## Botão redondo de ação.
class_name RoundButton
extends Control
const ElemArt := preload("res://scripts/world/elem_art.gd")
var text := ""
var color := Color.RED
var active := false
var enabled := true
var fonte := 14
var _flash := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func hit(pos: Vector2) -> bool:
	var r := get_global_rect()
	return pos.distance_to(r.get_center()) < r.size.x * 0.55

func flash() -> void:
	_flash = 1.0

func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.0)
		queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	var col := color if enabled else color.darkened(0.6)
	if active:
		col = col.lightened(0.35)
	ElemArt.circle(self, c, r, Color(0, 0, 0, 0.45))
	ElemArt.circle(self, c, r - 4, col.lerp(Color(1, 0.9, 0.6), _flash * 0.6))
	ElemArt.arc(self, c, r - 2, 0, TAU, 48, Color(0.95, 0.8, 0.5, 0.9), 3.0)
	var font := ThemeDB.fallback_font
	var lines := text.split("\n")
	for i in lines.size():
		var w := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x
		var y := c.y + fonte * 0.36 + (i - (lines.size() - 1) * 0.5) * (fonte + 2)
		draw_string_outline(font, Vector2(c.x - w * 0.5, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fonte, 4, Color.BLACK)
		draw_string(font, Vector2(c.x - w * 0.5, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fonte, Color(1, 0.95, 0.85))
