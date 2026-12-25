extends RefCounted
## Página "Contratar" da Otília (Casa dos Ofícios): quem trabalha, o que faz, a diária e quanto falta do turno.
## Sem class_name: quem usa faz load.

const Emp := preload("res://scripts/game/empregados.gd")
const Retrato := preload("res://scripts/ui/retrato_vivo.gd")


static func montar(d) -> void:
	var pl = d.player
	HouseStore.conferir()
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	d._col.add_child(topo)
	var tem_casa: bool = not HouseStore.donas.is_empty()
	var aviso := UiKit.label("Ouro no baú de casa: %d" % HouseStore.ouro if tem_casa else "Você ainda não tem casa. Sem o baú dela não há de onde tirar a diária.", 14, UiKit.TITULO if tem_casa else UiKit.AVISO)
	aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(aviso)
	topo.add_child(UiKit.label("Uma diária = 8 horas", 12, UiKit.TEXTO))
	var rolo := ScrollContainer.new()
	rolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	d._col.add_child(rolo)
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	rolo.add_child(g)
	for id: String in Emp.LISTA:
		g.add_child(_cartao(d, pl, id, tem_casa))


static func situacao(pl, id: String) -> String:
	if not Emp.contratado(pl, id):
		return "Diária: %d de ouro" % Emp.diaria(pl, id)
	var e: Dictionary = Emp.gente(pl)[id]
	if not Emp.ativo(pl, id):
		return str(e.parado) if str(e.get("parado", "")) != "" else "Esperando a diária."
	var m := int(float(e.resta) / 60.0)
	return "De serviço. Próxima diária (%d) em %dh%02d" % [Emp.diaria(pl, id), m / 60, m % 60]


static func _cartao(d, pl, id: String, tem_casa: bool) -> Control:
	var info: Dictionary = Emp.LISTA[id]
	var meu: bool = Emp.contratado(pl, id)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.cartao(meu, 8.0))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.set_meta("gente", id)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	var r: Control = Retrato.new().preparar("res://assets/npcs/%s/sprites.json" % info.corpo)
	r.custom_minimum_size = Vector2(84, 118)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(r)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	v.add_child(UiKit.title(str(info.oficio), 15))
	v.add_child(d._texto(str(info.nome).get_slice(",", 0), 12, UiKit.TITULO))
	var faz: Label = d._texto(str(info.faz), 12, UiKit.TEXTO)
	faz.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(faz)
	v.add_child(d._texto(situacao(pl, id), 12, UiKit.TITULO if not meu or Emp.ativo(pl, id) else UiKit.AVISO))
	var b: Button
	if meu:
		b = UiKit.botao("Dispensar", func():
			Emp.dispensar(pl, id)
			pl._recalc()
			d._render("%s vai sentir falta do serviço. Quando quiser, é só chamar de novo." % str(info.nome).get_slice(",", 0)), 13)
	else:
		b = UiKit.botao("Contratar", func():
			var erro: String = Emp.contratar(pl, id)
			pl._recalc()
			d._render(erro if erro != "" else "Fechado! %s já está indo para o serviço." % str(info.nome).get_slice(",", 0)), 13, true)
		b.disabled = not tem_casa
	v.add_child(b)
	return p
