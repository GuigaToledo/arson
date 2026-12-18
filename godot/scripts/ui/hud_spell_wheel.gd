## Celular: magias em leque em volta do botão principal (casa 1), poções no alto do leque.
class_name SpellWheel
extends Control
const ElemArt := preload("res://scripts/world/elem_art.gd")
var player: Player
var _flash := {}
const M := Vector2(262, 262)
## Tamanho do leque (1 = o antigo).
const K := 0.76
## As poções ficam à esquerda, acima do joystick (posição na tela, preenchida pelo HUD).
var pot_pos := [Vector2.ZERO, Vector2.ZERO]
## Jogando com controle: cada botão mostra a tecla dele.
var controle := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Centro e raio de cada botão: 0 = principal; 1-4 anel de dentro; 5-7 anel de fora; 8/9 poções.
func _btn(i: int) -> Array:
	if i == 0:
		return [M, 50.0 * K]
	if i <= 4:
		return [M + Vector2.RIGHT.rotated(deg_to_rad(180 + (i - 1) * 30)) * 112 * K, 25.0 * K]
	if i <= 7:
		return [M + Vector2.RIGHT.rotated(deg_to_rad(190 + (i - 5) * 35)) * 196 * K, 25.0 * K]
	return [pot_pos[i - 8] - get_global_rect().position, 24.0 * K * 1.15]  # botões das poções 15% maiores

func slot_at(pos: Vector2) -> int:
	if not visible:
		return -1
	var lp := pos - get_global_rect().position
	for i in 10:
		if i < 8 and not Hud.slot_ready(player, i):
			continue
		var b := _btn(i)
		if lp.distance_to(b[0]) <= float(b[1]) + 6:
			return i
	return -1

func flash(i: int) -> void:
	_flash[i] = 1.0

func _process(d: float) -> void:
	for k in _flash.keys():
		_flash[k] = float(_flash[k]) - d * 4.0
		if _flash[k] <= 0.0:
			_flash.erase(k)

func _draw() -> void:
	if player == null:
		return
	var font := ThemeDB.fallback_font
	var nomes: Array = []   # [posição, texto, tamanho]: escritos juntos no fim (menos chamadas de vídeo)
	for i in 10:
		if i < 8 and not Hud.slot_ready(player, i):
			continue
		var b := _btn(i)
		var c: Vector2 = b[0]
		var r: float = b[1]
		var label := ""
		var sid := ""
		var col := Color(0.4, 0.35, 0.3)
		var dim := 0.0
		var cdf := 0.0
		if i < 8:
			var s := player.bar_spell(i)
			if not s.is_empty():
				col = s.color
				label = s.curto
				var id := str(player.bar[i])
				sid = id
				if not player.spell_unlocked(id):
					dim = 0.4
				else:
					var cd := float(player.cds.get(id, 0.0))
					if cd > 0.0:
						cdf = cd / float(s.cd)
					elif player.mp < float(s.mana):
						dim = 0.45
		else:
			var hpk := i == 8
			col = Color(0.85, 0.15, 0.12) if hpk else Color(0.2, 0.35, 0.95)
			label = str(player.hp_pot if hpk else player.mp_pot)
		ElemArt.circle(self, c, r + 3, Color(0, 0, 0, 0.5))
		if sid != "":
			SpellTree.icon_round(self, c, r, sid, player.classe, player.spell_unlocked(sid), Time.get_ticks_msec() / 1000.0)
			if _flash.has(i):
				ElemArt.circle(self, c, r, Color(1, 0.9, 0.6, float(_flash[i]) * 0.4))
		else:
			ElemArt.circle(self, c, r, col.darkened(0.55).lerp(Color(1, 0.9, 0.6), float(_flash.get(i, 0.0)) * 0.5))
			ElemArt.circle(self, c, r * 0.45, col)
			ElemArt.circle(self, c, r * 0.18, Color(1, 1, 0.92))
		if cdf > 0.0:
			ElemArt.arc(self, c, r * 0.75, -PI / 2, -PI / 2 + TAU * cdf, 32, Color(0, 0, 0, 0.7), r * 0.5)
		if dim > 0.0:
			ElemArt.circle(self, c, r, Color(0, 0, 0, dim))
		ElemArt.arc(self, c, r, 0, TAU, 40, Color(0.95, 0.8, 0.5, 0.9) if i == 0 else Color(col.lightened(0.3), 0.8), 3.0 if i == 0 else 2.0)
		if sid != "" and player.combo_vale(sid):
			var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
			ElemArt.arc(self, c, r + 5.0, 0, TAU, 40, Color(1.0, 0.85, 0.2, 0.55 + 0.45 * puls), 4.0)
		var fs := 12 if i == 0 else 9
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var ly := c.y + (r * 0.5 + 4 if i == 0 else r + 12)
		if i >= 8:
			ly = c.y + 4
		nomes.append([Vector2(c.x - w * 0.5, ly), label, fs])
		if controle:
			var t: String = preload("res://scripts/ui/controle.gd").ROTULOS[i]
			var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var at := c + Vector2(r * 0.72, -r * 0.72)
			draw_rect(Rect2(at - Vector2(tw * 0.5 + 4, 8), Vector2(tw + 8, 16)), Color(0.05, 0.04, 0.03, 0.92))
			draw_rect(Rect2(at - Vector2(tw * 0.5 + 4, 8), Vector2(tw + 8, 16)), Color(1.0, 0.82, 0.4), false, 1.0)
			draw_string(font, at + Vector2(-tw * 0.5, 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.95, 0.8))
	for t in nomes:
		draw_string_outline(font, t[0], t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], 4, Color.BLACK)
	for t in nomes:
		draw_string(font, t[0], t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], Color(1, 0.95, 0.85))
