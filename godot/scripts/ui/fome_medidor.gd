extends Control
## Medidores de fome e de sede (canto de baixo, à direita): uma caixinha do tamanho da das poções,
## com o desenho (biscoito ou gota) e a porcentagem. Aos 10% o personagem come e bebe sozinho
## (a comida só precisa estar na mochila; o cantil tem 10 goles). Tocar na caixinha também come/bebe, e perto da água enche.
## As poções de vida e de mana usam a mesma caixinha, em cima da sede e da fome: tecla, frasco e quantidade.
## Sem class_name: o HUD faz preload.

const Comida := preload("res://scripts/game/comida.gd")
const Registro := preload("res://scripts/game/registro.gd")
const LADO := 31.0
var player: Player
## "fome", "sede", "vida" ou "mana" (as duas últimas são as poções)
var tipo := "fome"
var _pisca := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(LADO, LADO)
	mouse_filter = MOUSE_FILTER_STOP


func porcentagem() -> int:
	if player == null:
		return 0
	var f: float = player.saciedade / Comida.MAXIMO if tipo == "fome" else player.sede / 100.0
	return int(round(clampf(f, 0.0, 1.0) * 100.0))


func _process(delta: float) -> void:
	_pisca += delta
	if player != null and visible:
		queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	var toque: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
	if toque and player != null:
		if tipo == "fome":
			comer_algo()
		elif tipo == "vida" or tipo == "mana":
			player.use_pot("hp" if tipo == "vida" else "mp")
		else:
			# perto da água o toque enche; longe, bebe; vazio, diz onde encher
			var nao: String = player.Cantil.encher(player)
			if nao != "" and player.sede < 99.0 and player.cantil > 0:
				player.beber()
			elif nao != "":
				Registro.add("aviso", "%s %s" % [player.Cantil.texto(player), nao])
		accept_event()


## Come o alimento que dá menos barriga primeiro (guarda os melhores). Devolve o id ou "".
func comer_algo() -> String:
	var melhor := player.melhor_comida()
	if melhor == "":
		Registro.add("aviso", "Você não tem comida. A Dona Berta, a padeira, vende na cidade.")
		return ""
	player.comer(melhor)
	return melhor


func _draw() -> void:
	if player == null:
		return
	if tipo == "vida" or tipo == "mana":
		_pocao(tipo == "vida")
		return
	var p := porcentagem()
	var f := p / 100.0
	var r := Rect2(Vector2.ZERO, Vector2(LADO, LADO))
	draw_rect(r, Color(UiKit.NOITE, 0.88))
	var cor := Color(0.85, 0.55, 0.2, 0.35) if tipo == "fome" else Color(0.25, 0.55, 1.0, 0.4)
	if p <= 10 and fmod(_pisca, 1.0) < 0.5:
		cor = Color(1, 0.2, 0.15, 0.5)
	draw_rect(Rect2(0, LADO * (1.0 - f), LADO, LADO * f), cor)
	var c := Vector2(LADO * 0.5, 12.0)
	if tipo == "fome":
		draw_circle(c + Vector2(0, 1), 8.0, Color(0.36, 0.2, 0.08))
		draw_circle(c, 7.2, Color(0.85, 0.6, 0.28))
		for q in [Vector2(-3, -2), Vector2(2, -3), Vector2(0, 2), Vector2(3, 2)]:
			draw_circle(c + q, 1.1, Color(0.45, 0.27, 0.1))
	else:
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6.5, 1), c + Vector2(5, 6), c + Vector2(0, 8.5), c + Vector2(-5, 6), c + Vector2(-6.5, 1)]), Color(0.35, 0.7, 1.0))
		draw_circle(c + Vector2(-2, 1), 1.8, Color(1, 1, 1, 0.6))
	draw_rect(r, UiKit.FIO, false, 1.5)
	var fonte := ThemeDB.fallback_font
	if tipo == "sede":      # goles que restam, no canto
		var g := str(player.cantil)
		draw_string_outline(fonte, Vector2(3, 11), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
		draw_string(fonte, Vector2(3, 11), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.TITULO if player.cantil > 2 else Color(1, 0.45, 0.35))
	var t := "%d%%" % p
	var tw := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string_outline(fonte, Vector2(LADO * 0.5 - tw * 0.5, LADO - 3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
	draw_string(fonte, Vector2(LADO * 0.5 - tw * 0.5, LADO - 3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.TEXTO)


func _pocao(vida: bool) -> void:
	var r := Rect2(Vector2.ZERO, Vector2(LADO, LADO))
	var q: int = player.hp_pot if vida else player.mp_pot
	draw_rect(r, Color(UiKit.NOITE, 0.88))
	var c := r.get_center() + Vector2(0, -5)
	var cor := Color(0.85, 0.15, 0.12) if vida else Color(0.2, 0.35, 0.95)
	if q <= 0:
		cor = cor.darkened(0.6)
	draw_rect(Rect2(c + Vector2(-3, -12), Vector2(6, 6)), Color(0.6, 0.45, 0.3))
	draw_circle(c + Vector2(0, 2), 9.0, cor)
	draw_circle(c + Vector2(-3, -1), 3.0, Color(1, 1, 1, 0.5))
	if player._pot_cd > 0.0:           # uma poção por segundo
		var f := clampf(player._pot_cd, 0.0, 1.0)
		draw_rect(Rect2(0, LADO * (1.0 - f), LADO, LADO * f), Color(0, 0, 0, 0.65))
	draw_rect(r, UiKit.FIO, false, 1.5)
	var fonte := ThemeDB.fallback_font
	var tecla: String = Player.Teclas.da("vida" if vida else "mana").replace("sem tecla", "").left(6)
	draw_string_outline(fonte, Vector2(3, 11), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
	draw_string(fonte, Vector2(3, 11), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.TITULO)
	var t := str(q)
	var tw := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string_outline(fonte, Vector2(LADO * 0.5 - tw * 0.5, LADO - 3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
	draw_string(fonte, Vector2(LADO * 0.5 - tw * 0.5, LADO - 3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.TEXTO)
