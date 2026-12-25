extends CanvasLayer
## Janela do Top Rank para a tela inicial (no jogo ele é uma aba do menu). O conteúdo é o menu_rank.gd.

var nome := ""
var vocacao := ""


func _ready() -> void:
	layer = 30
	add_child(UiKit.veu(0.72, 2.0))
	var vp := get_viewport().get_visible_rect().size
	var col := UiKit.montar_janela(self, Vector2(minf(1060.0, vp.x - 40.0), minf(596.0, vp.y - 24.0)), queue_free)
	Foco.janela(col.get_parent(), queue_free, {"prende": true})
	col.add_child(UiKit.cabeca("Top Rank", 24))
	var r: VBoxContainer = preload("res://scripts/ui/menu_rank.gd").new()
	r.nome = nome
	r.vocacao = vocacao
	col.add_child(r)
	var pe := HBoxContainer.new()
	var v := UiKit.botao("Voltar", queue_free, 14)
	v.custom_minimum_size.x = 150
	pe.add_child(v)
	var d: HBoxContainer = preload("res://scripts/ui/dicas.gd").new()
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pe.add_child(d)
	d.mostrar([["Setas", "Escolher", "Direcional"], ["Enter", "Confirmar", "A"], ["PgUp|PgDn", "Rolar a lista", "Analógico direito"], ["Esc", "Voltar", "B"]])
	col.add_child(pe)
