extends HBoxContainer
## Linha do rodapé: o que cada tecla faz. Troca sozinha para os botões do controle quando ele é usado.
## Sem class_name: quem usa faz preload.

var _lista: Array = []


## [[tecla, o que faz, botão do controle], ...]; "Q|E" desenha duas teclas.
func mostrar(lista: Array) -> void:
	if lista == _lista:
		return
	_lista = lista
	_montar()


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Foco.inst != null:
		Foco.inst.mudou.connect(_montar)


func _montar() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var controle := Foco.modo == "controle"
	var l := []
	for d in _lista:
		var t := str(d[2]) if controle and d.size() > 2 else str(d[0])
		if t != "":
			l.append([t, d[1]])
	var h := UiKit.teclas(l, 13)
	h.add_theme_constant_override("separation", 22)
	add_child(h)
