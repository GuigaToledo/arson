extends RefCounted
## As opções de aparência à vista (cor = amostra, resto = palavra): usadas na criação e em "Mudar aparência" no menu do jogo.
## Mexe direto no dicionário recebido e avisa por "mudou". Sem class_name: quem usa faz preload.

const CAMPOS := {"pele": "Pele", "cabelo": "Cabelo", "cor_cabelo": "Cor do cabelo", "barba": "Barba", "olhos": "Olhos"}


static func montar(v: Container, a: Dictionary, mudou: Callable) -> void:
	for campo in CAMPOS:
		linha(v, campo, a, mudou)
	var ck := CheckBox.new()
	ck.text = "Mostrar o elmo por cima do cabelo"
	ck.focus_mode = Control.FOCUS_NONE
	ck.button_pressed = str(a.get("elmo", "mostrar")) != "esconder"
	ck.toggled.connect(func(on):
		a["elmo"] = "mostrar" if on else "esconder"
		mudou.call())
	v.add_child(ck)


static func sortear(a: Dictionary) -> void:
	for campo in CAMPOS:
		var l := Aparencia.opcoes(campo, str(a.raca))
		if not l.is_empty():
			a[campo] = str(l.pick_random().id)


## Uma característica: nome, o que está escolhido e todas as opções à vista (cor = amostra, resto = palavra).
static func linha(onde: Container, campo: String, a: Dictionary, mudou: Callable) -> void:
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 10)
	var t := UiKit.title(CAMPOS[campo], 17)
	cab.add_child(t)
	var qual := UiKit.label("", 14, UiKit.DIM)
	qual.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(qual)
	onde.add_child(cab)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 7)
	f.add_theme_constant_override("v_separation", 7)
	onde.add_child(f)
	var botoes := {}
	var pintar := func():
		for id in botoes:
			var meu := str(a[campo]) == str(id)
			var b: Button = botoes[id][0]
			var o: Dictionary = botoes[id][1]
			if meu:
				qual.text = str(o.nome) if o.has("cor") else ""
			if not o.has("cor"):
				UiKit.vestir_botao(b, 14, false, meu, 8)
				continue
			for st in ["normal", "hover", "pressed"]:
				var sb := UiKit.inner(o.cor, Color.WHITE if meu else (UiKit.ARCANO_LUZ if st == "hover" else UiKit.FIO), 6, 0)
				sb.set_border_width_all(3 if meu else 1)
				b.add_theme_stylebox_override(st, sb)
	for o in Aparencia.opcoes(campo, str(a.raca)):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(38, 32) if o.has("cor") else Vector2(92, 32)
		b.tooltip_text = str(o.nome) if o.has("cor") else ""
		b.text = "" if o.has("cor") else str(o.nome)
		var id := str(o.id)
		b.pressed.connect(func():
			a[campo] = id
			mudou.call()
			pintar.call())
		f.add_child(b)
		botoes[id] = [b, o]
		if campo == "pele" and str(a[campo]) == id:
			b.set_meta("foco_primeiro", true)
	pintar.call()
