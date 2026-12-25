extends Node2D
## Animação de comer e de beber (por código, em cima do personagem de qualquer classe): o alimento
## (ou o cantil) sobe da mão até a boca, o corpo "mastiga" ou "engole" e saem migalhas ou gotas.
## Sem class_name: quem usa faz preload.

const DURACAO := 1.7
var tipo := "comida"
var _t := 0.0
var _corpo: Node2D


static func tocar(p: Node2D, qual: String) -> void:
	for velho in p.get_children():
		if velho.has_meta("comer_fx"):
			return  # já está comendo
	var fx: Node2D = (load("res://scripts/game/comer_fx.gd") as GDScript).new()
	fx.tipo = qual
	fx.set_meta("comer_fx", true)
	fx.z_index = 3
	p.add_child(fx)
	fx._corpo = p.get("visual")


func _process(delta: float) -> void:
	_t += delta
	# o corpo balança: mastiga (pequenos pulos) ou inclina a cabeça para trás ao beber
	if is_instance_valid(_corpo):
		var k := clampf((_t - 0.55) / 0.9, 0.0, 1.0)
		var mexe := sin(_t * 22.0) * 0.022 * (1.0 if tipo == "comida" else 0.4) * sin(k * PI)
		_corpo.scale = Vector2(1.0 - mexe, 1.0 + mexe)
		_corpo.rotation = (-0.1 * sin(k * PI) if tipo == "bebida" else 0.0)
	if _t >= DURACAO:
		if is_instance_valid(_corpo):
			_corpo.scale = Vector2.ONE
			_corpo.rotation = 0.0
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var sobe := clampf(_t / 0.55, 0.0, 1.0)
	sobe = sobe * sobe * (3.0 - 2.0 * sobe)
	var mao := Vector2(16, -52)
	var boca := Vector2(3, -96)
	var pos := mao.lerp(boca, sobe)
	var some := 1.0 - clampf((_t - 1.2) / 0.4, 0.0, 1.0)
	if tipo == "comida":
		var mordida := clampf((_t - 0.6) / 0.6, 0.0, 1.0)
		if some > 0.0:
			draw_circle(pos + Vector2(0, 1), 6.5 * (1.0 - 0.6 * mordida), Color(0.36, 0.2, 0.08, some))
			draw_circle(pos, 5.8 * (1.0 - 0.6 * mordida), Color(0.85, 0.6, 0.28, some))
			draw_circle(pos + Vector2(-1.5, -1.5), 1.6, Color(1, 0.85, 0.55, some * 0.8))
		# migalhas
		if _t > 0.6:
			for i in 6:
				var a := float(i) * 1.1
				var d := clampf((_t - 0.6) / 0.9, 0.0, 1.0)
				draw_circle(boca + Vector2(cos(a) * 9.0 * d, 3.0 + sin(a) * 4.0 * d + 12.0 * d * d), 1.3 * (1.0 - d), Color(0.9, 0.7, 0.35, 1.0 - d))
	else:
		# cantil inclinando
		var gira := -1.1 * clampf((_t - 0.45) / 0.35, 0.0, 1.0) * some
		draw_set_transform(pos, gira, Vector2.ONE)
		if some > 0.0:
			var t: Texture2D = preload("res://scripts/game/cantil.gd").TEX
			var lado := t.get_size() * (22.0 / maxf(t.get_width(), t.get_height()))
			draw_texture_rect(t, Rect2(-lado * 0.5, lado), false, Color(1, 1, 1, some))
		draw_set_transform(Vector2.ZERO)
		if _t > 0.7:
			for i in 5:
				var d := clampf((_t - 0.7 - i * 0.06) / 0.6, 0.0, 1.0)
				draw_circle(boca + Vector2(2.0 - i * 0.6, 4.0 + 14.0 * d * d), 1.5 * (1.0 - d * 0.5), Color(0.4, 0.75, 1.0, 1.0 - d))
