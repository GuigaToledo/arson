extends Node2D
## Forja e bigorna da ferraria: tocar (estando dentro) leva até ela e abre o painel. A batida do
## martelo é desenhada por código sobre o personagem. Sem class_name: quem usa faz preload.

const Ferraria := preload("res://scripts/game/ferraria.gd")
const ALCANCE := 2.0  # tiles

var tipo := "forja"
var predio: Node
var _painel: CanvasLayer
var _col: VBoxContainer
var _pl
var _ordem := 1
var _ocupado := false


## Cria as duas estações nos lugares da forja e da bigorna do interior.
static func montar(isl: Node2D, b) -> void:
	for mv in Building.layout(b.tipo).get("moveis", []):
		var t := "forja" if str(mv[0]) == "mov_forja" else ("bigorna" if str(mv[0]) == "mov_bigorna" else "")
		if t == "":
			continue
		var o = load("res://scripts/world/oficina.gd").new()
		o.tipo = t
		o.predio = b
		o.position = Iso.to_screen(b.og + b.local(Vector2(float(mv[1]) + float(mv[3]) * 0.5, float(mv[2]) + float(mv[4]) * 0.5)))
		isl.entities.add_child(o)


func _ready() -> void:
	add_to_group("oficinas")


func jogador_dentro(pl: Node2D) -> bool:
	var g := Iso.to_grid(pl.global_position)
	return Rect2(predio.og, predio.medida()).has_point(g)


## Toque na posição `p` acerta esta estação?
func tocada(pl: Node2D, p: Vector2) -> bool:
	return jogador_dentro(pl) and absf(p.x - global_position.x) < 40.0 and p.y < global_position.y + 16.0 and p.y > global_position.y - 70.0


func abrir(pl) -> void:
	fechar()
	_pl = pl
	_ordem = clampi(pl.nivel_de("ferraria") / 10, 1, 50)
	_painel = CanvasLayer.new()
	_painel.layer = 60
	add_child(_painel)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UiKit.box())
	var r := UiKit.center_rect(get_viewport().get_visible_rect().size, Vector2(520, 480))
	caixa.position = r.position
	caixa.size = r.size
	_painel.add_child(caixa)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	caixa.add_child(_col)
	_render("")


func fechar() -> void:
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
	_painel = null


func _unhandled_input(ev: InputEvent) -> void:
	if _painel != null and ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# saiu de perto: o painel fecha
	if _painel != null and (not is_instance_valid(_pl) or _pl.dead or Rules.gdist(_pl.global_position, global_position) > ALCANCE + 2.0):
		fechar()


func _render(aviso: String) -> void:
	if _painel == null:
		return
	for f in _col.get_children():
		f.queue_free()
	_col.add_child(UiKit.title("Forja" if tipo == "forja" else "Bigorna", 22))
	var nivel: int = _pl.nivel_de("ferraria")
	_col.add_child(UiKit.label("Ferraria nível %d" % nivel, 14, Color(1, 0.85, 0.35)))
	if aviso != "":
		_col.add_child(UiKit.label(aviso, 14, Color(0.75, 0.95, 0.7)))
	_col.add_child(UiKit.sep())
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_col.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	rolagem.add_child(lista)
	if tipo == "forja":
		_forja(lista)
	else:
		_bigorna(lista)
	_col.add_child(UiKit.button("Fechar", fechar, 15, true))


func _linha(lista: VBoxContainer, texto: String, botoes: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := UiKit.label(texto, 13)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	for b: Array in botoes:
		var bt := UiKit.button(b[0], b[1], 13)
		bt.custom_minimum_size = Vector2(82, 36)
		bt.disabled = _ocupado or not bool(b[2])
		h.add_child(bt)
	lista.add_child(h)


func _forja(lista: VBoxContainer) -> void:
	var metais: Dictionary = Ferraria.Rocha.metais()
	var algum := false
	for id: String in metais:
		var m: Dictionary = metais[id]
		var tem := int(_pl.loot.get("min_" + id, 0))
		if tem == 0 and int(_pl.loot.get("lingote_" + id, 0)) == 0:
			continue
		algum = true
		var da: int = Ferraria.lingotes_possiveis(_pl, id)
		var pode: bool = da > 0 and _pl.nivel_de("ferraria") >= int(m.nivel)
		_linha(lista, "%s (nível %d)\n%d minérios · %d por lingote · %d lingotes guardados" % [m.nome, int(m.nivel), tem, Ferraria.minerio_por_lingote(m), int(_pl.loot.get("lingote_" + id, 0))],
			[["Fundir 1", _trabalhar.bind(func(): return Ferraria.fundir(_pl, id, 1)), pode], ["Tudo (%d)" % da, _trabalhar.bind(func(): return Ferraria.fundir(_pl, id, da)), pode]])
	if not algum:
		lista.add_child(UiKit.label("Você não tem minérios. Compre uma picareta com o Borin e minere rochas pelo mapa.", 13))


func _bigorna(lista: VBoxContainer) -> void:
	var metal: String = Ferraria.metal_do_conjunto(_ordem)
	var mat: Array = _pl.Series.MATERIAIS[_ordem - 1]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for passo in [-5, -1]:
		h.add_child(UiKit.button("‹" if passo == -1 else "«", _mudar.bind(passo), 16))
	var t := UiKit.label("Conjunto %d · %s\nnível %d · metal: %s" % [_ordem, mat[0], _ordem * 10, Ferraria.Rocha.metais()[metal].nome], 14, mat[2])
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(t)
	for passo in [1, 5]:
		h.add_child(UiKit.button("›" if passo == 1 else "»", _mudar.bind(passo), 16))
	lista.add_child(h)
	for peca: Array in Ferraria.PECAS:
		var por_que: String = Ferraria.falta(_pl, _ordem, peca)
		var texto := "%s: %d lingotes + %d × %s" % [peca[1], int(peca[2]), Ferraria.ACABAMENTOS, Loot.nome(str(Ferraria.FAIXAS[metal][2]))]
		if por_que != "":
			texto += "\nfalta: " + por_que
		_linha(lista, texto, [["Forjar", _trabalhar.bind(func(): return Ferraria.forjar(_pl, _ordem, peca)), por_que == ""]])


func _mudar(passo: int) -> void:
	_ordem = clampi(_ordem + passo, 1, 50)
	_render("")


## O personagem trabalha um instante (martelo desenhado) e então o resultado sai.
func _trabalhar(fazer: Callable) -> void:
	if _ocupado:
		return
	_ocupado = true
	_pl.facing = Iso.dir_from_vector(global_position - _pl.global_position)
	var fx := Martelo.new()
	fx.lado = 1.0 if global_position.x >= _pl.global_position.x else -1.0
	fx.z_index = 2
	_pl.add_child(fx)
	for i in 2:
		_pl.play_action("attack", 0.45)
		await get_tree().create_timer(0.5).timeout
		if not is_instance_valid(_pl):
			return
	_ocupado = false
	_render(str(fazer.call()))


class Martelo extends Node2D:
	var lado := 1.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t >= 1.0:
			queue_free()

	func _draw() -> void:
		var mao := Vector2(13.0 * lado, -52)
		var f := fmod(_t, 0.5) / 0.5
		var ang := lerpf(0.2, -2.0, f / 0.65) if f < 0.65 else lerpf(-2.0, 0.5, (f - 0.65) / 0.2)
		var dir := Vector2(cos(ang) * lado, sin(minf(ang, 0.5)))
		var ponta := mao + dir * 24.0
		var n := dir.orthogonal()
		draw_line(mao - dir * 4.0, ponta, Color(0.55, 0.37, 0.18), 3.2)
		draw_colored_polygon(PackedVector2Array([ponta + n * 9 - dir * 5, ponta + n * 9 + dir * 5, ponta + dir * 5, ponta - dir * 5]), Color(0.68, 0.7, 0.76))
		draw_colored_polygon(PackedVector2Array([ponta - dir * 5, ponta + dir * 5, ponta - n * 9 + dir * 5, ponta - n * 9 - dir * 5]), Color(0.4, 0.42, 0.48))
		if f > 0.82:
			var alvo := Vector2(30.0 * lado, -30)
			for i in 6:
				var v := Vector2.from_angle(-PI * 0.5 + (i - 2.5) * 0.5) * (8.0 + (f - 0.82) * 90.0)
				draw_line(alvo + v * 0.5, alvo + v, Color(1.0, 0.75, 0.3, 1.0 - (f - 0.82) * 5.0), 1.6)
