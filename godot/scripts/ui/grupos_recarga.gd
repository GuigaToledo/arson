extends Control
## Os grupos de recarga (game/recargas.gd) em cima da barra de magias: ataque, cura e apoio, cada um com o ícone de uma magia
## da classe. Escurece e enche de novo enquanto o grupo descansa. Parar o mouse em cima explica a regra.
## Sem class_name: o HUD faz preload.

const Recargas := preload("res://scripts/game/recargas.gd")
const LADO := 21.0
const VAO := 4.0
const GRUPOS := ["ataque", "cura", "apoio"]
const ESPERA := 1.0            # segundos com o mouse parado numa magia até o nome dela aparecer
var player: Player
var barra: SpellBar
var _casa := -1               # magia debaixo do mouse
var _parado := 0.0
var _nome := 0.0              # brilho do nome (0 a 1)
var _dito := ""               # a magia do nome que está na tela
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
	var muda := _ver_mouse(delta, get_viewport().get_mouse_position())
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


## O nome da magia ao lado das recargas, depois de um segundo com o mouse em cima dela na barra. Verdadeiro se mudou algo.
func _ver_mouse(delta: float, onde: Vector2) -> bool:
	var i := barra.slot_at(onde) if barra != null else -1
	if i != _casa:
		_casa = i
		_parado = 0.0
	_parado += delta
	var id := ""
	if i >= 0 and _parado >= ESPERA:
		var c := barra._casa(i)
		id = str(player.bar[c]) if c >= 0 and c < player.bar.size() else ""
	if id != "":
		_dito = id
	var antes := _nome
	_nome = move_toward(_nome, 1.0 if id != "" else 0.0, delta * 6.0)
	return _nome != antes


func nome_na_tela() -> String:
	return str(player.magia_variada(_dito).get("nome", "")) if _nome > 0.0 and _dito != "" else ""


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
	var nome := nome_na_tela()
	if nome != "":
		var fonte := ThemeDB.fallback_font
		var p := Vector2(GRUPOS.size() * (LADO + VAO) + 8.0, LADO * 0.5 + 5.0)
		var cor_n := Color(player.magia_variada(_dito).get("color", UiKit.TITULO)).lerp(Color.WHITE, 0.55)
		draw_string_outline(fonte, p, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, _nome))
		draw_string(fonte, p, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(cor_n, _nome))
