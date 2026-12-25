extends Control
## Os grupos de recarga (game/recargas.gd) em cima da barra de magias: ataque, cura e apoio, cada um com o ícone de uma magia
## da classe. Escurece e enche de novo enquanto o grupo descansa. Parar o mouse em cima explica a regra.
## Sem class_name: o HUD faz preload.

const Recargas := preload("res://scripts/game/recargas.gd")
const LADO := 21.0
const VAO := 4.0
const GRUPOS := ["ataque", "cura", "apoio"]
var player: Player
var _mostra := {}      # grupo -> brilho de quando ele abre


func _init() -> void:
	custom_minimum_size = Vector2((LADO + VAO) * GRUPOS.size(), LADO)
	mouse_filter = MOUSE_FILTER_PASS


func _icone(g: String) -> String:
	if player.vocacao == "necromancer":
		return {"ataque": "necro:osso", "cura": "necro:gole", "apoio": "necro:escudo"}[g]
	return {"ataque": player.elem_a() + ":1", "cura": "luz:1", "apoio": player.elem_a() + ":3"}[g]


func _get_tooltip(em: Vector2) -> String:
	var i := clampi(int(em.x / (LADO + VAO)), 0, GRUPOS.size() - 1)
	return "%s: %s" % [Recargas.NOME[GRUPOS[i]], Recargas.TEXTO[GRUPOS[i]]]


func _process(delta: float) -> void:
	if player == null or not is_visible_in_tree():
		return
	var muda := false
	for g in GRUPOS:
		var falta := float(player.cds.get("g:" + g, 0.0))
		if falta > 0.0:
			_mostra[g] = 1.0
			muda = true
		elif float(_mostra.get(g, 0.0)) > 0.0:
			_mostra[g] = maxf(0.0, float(_mostra[g]) - delta * 3.0)
			muda = true
	if muda or Engine.get_process_frames() % 30 == 0:
		queue_redraw()
	if Engine.get_process_frames() % 30 == 0:
		_encostar()


## Fica logo acima da fileira mais alta que já aparece.
func _encostar() -> void:
	var alta := 0
	for c in Player.BARRA:
		var f := SpellBar.lugar(c).x
		if f > alta and Hud.slot_ready(player, c):
			alta = f
	var y := -(10.0 + (alta + 1) * (SpellBar.SZ + SpellBar.GAP))
	if not is_equal_approx(offset_bottom, y):
		offset_top = y - LADO
		offset_bottom = y


func _draw() -> void:
	if player == null:
		return
	for i in GRUPOS.size():
		var g: String = GRUPOS[i]
		var r := Rect2(Vector2(i * (LADO + VAO), 0), Vector2(LADO, LADO))
		var falta := float(player.cds.get("g:" + g, 0.0))
		var f := clampf(falta / float(Recargas.TEMPO[g]), 0.0, 1.0) if falta > 0.0 else 0.0
		draw_rect(r, Color(UiKit.NOITE, 0.88))
		SpellTree.icon(self, r.grow(-1.5), _icone(g), player.classe, true, 0.0)
		if f > 0.0:
			draw_rect(Rect2(r.position + Vector2(0, r.size.y * (1.0 - f)), Vector2(r.size.x, r.size.y * f)), Color(0, 0, 0, 0.72))
		var cor: Color = Recargas.COR[g]
		draw_rect(r, UiKit.FIO.lerp(cor, 1.0 if f > 0.0 else float(_mostra.get(g, 0.0))), false, 1.5)
