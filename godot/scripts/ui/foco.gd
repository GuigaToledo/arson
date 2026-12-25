class_name Foco
extends Node
## Ajudante único de foco: teclado e controle em qualquer janela ou tela do jogo.
## Janela com ✕ (UiKit.fechar_x) já entra sozinha; tela própria chama Foco.janela(raiz, voltar, opções).
## Setas (e WASD em tela cheia), direcional e analógico esquerdo movem; Enter / A confirma; Esc / B volta um nível;
## Q e E / LB e RB trocam de aba; o analógico direito e PageUp / PageDown rolam.
##
## Marcas (set_meta) num Control: "foco_pula" (não entra, nem o que está dentro), "foco_primeiro" (onde o foco começa),
## "foco" (entra mesmo sem ser botão; clique simulado), "foco_clique" (botão que ouve o clique do mouse, não o pressed), "foco_abas" (fila de abas, posta pelo UiKit.abas),
## "foco_ao_pousar" (função chamada quando o foco chega).
## Desenho próprio com vários pontos: foco_pontos() -> [[id, Rect2], ...], foco_usar(id) e, se quiser, foco_em(id).

signal mudou      # trocou entre mouse, teclado e controle

const Moldura := preload("res://scripts/ui/moldura.gd")
const APARELHO := 78         # marca o clique simulado
const FOLGA := 7.0           # quanto o anel passa do botão
const ZONA := 0.55
const ESPERA := 0.38
const REPETE := 0.11
const Teclas := preload("res://scripts/game/teclas.gd")
const SETAS := {KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT}
const LETRAS := {KEY_W: Vector2.UP, KEY_S: Vector2.DOWN, KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT}
const DIRECIONAL := {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}

static var inst: Foco = null
static var modo := "teclado"          # "mouse", "teclado" ou "controle"
static var _janelas: Array = []
static var _conta := 0
static var _prende := false
static var _tem := false

var _camada: CanvasLayer
var _anel: Panel
var _caixa: StyleBox
var _ordem_vista := -1
var _t := 0.0
var _pisca := 0.0
var _eixos := {}
var _segura := Vector2.ZERO
var _segura_t := 0.0
var _botao_dir := -1


# ------------------------------------------------------------ para as telas
## Põe uma janela sob o foco. opções: "prende" (tela cheia: segura andar, magias e poções), "abas" (recebe -1 ou +1), "start",
## "teclas" (recebe a tecla que ninguém usou; verdadeiro = usou).
static func janela(raiz: Control, voltar: Callable, opcoes := {}) -> void:
	_ligar()
	for j in _janelas:
		if is_instance_valid(j.raiz) and j.raiz == raiz:
			j.voltar = voltar
			for k in opcoes:
				j[k] = opcoes[k]
			return
	_conta += 1
	_janelas.append({"raiz": raiz, "voltar": voltar, "abas": opcoes.get("abas", Callable()), "prende": bool(opcoes.get("prende", false)),
		"start": opcoes.get("start", Callable()), "teclas": opcoes.get("teclas", Callable()), "ordem": _conta, "via": false, "alvo": null, "id": null, "onde": Rect2()})


## Diz se o modo GM está ligado (F2 é o painel dele). O GameMaster se apresenta aqui: chamado pelo nome, ele puxaria o jogo
## inteiro para dentro das peças de janela, e a ordem de abrir os scripts viraria sorte.
static var gm := Callable()


## Uma tela que segura o teclado inteiro está aberta: o personagem não anda, não lança magia nem bebe poção.
static func prende() -> bool:
	return _prende


## Há qualquer janela sob o foco (as setas são dela).
static func ativo() -> bool:
	return _tem


## Leva o foco para um controle desta tela.
static func focar(c: Control) -> void:
	if inst == null or not is_instance_valid(inst) or not is_instance_valid(c):
		return
	for j in _janelas:
		if is_instance_valid(j.raiz) and j.raiz.is_ancestor_of(c):
			inst._pousar(j, {"c": c, "id": null, "r": inst._ret(c, null), "rolo": null})


## A página mudou: o foco recomeça no primeiro item dela.
static func esquecer(raiz: Control) -> void:
	for j in _janelas:
		if is_instance_valid(j.raiz) and j.raiz == raiz:
			j.alvo = null
			j.id = null
			j.onde = Rect2()


## O controle que está com o foco na janela da frente (para os testes e para mostrar detalhe).
static func atual() -> Control:
	var j := _escolher()
	if j.is_empty() or j.alvo == null:
		return null
	return j.alvo.get_ref() as Control


static func _ligar() -> void:
	if inst != null and is_instance_valid(inst):
		return
	var arv := Engine.get_main_loop() as SceneTree
	if arv == null:
		return
	inst = Foco.new()
	inst.name = "Foco"
	inst.process_mode = Node.PROCESS_MODE_ALWAYS
	arv.root.add_child.call_deferred(inst)


# ------------------------------------------------------------ qual janela manda
static func _nivel(c: Node) -> int:
	var n := c
	while n != null:
		if n is CanvasLayer:
			return (n as CanvasLayer).layer
		n = n.get_parent()
	return 0


static func _escolher() -> Dictionary:
	var vivas: Array = []
	for j in _janelas:
		if is_instance_valid(j.raiz) and not j.raiz.is_queued_for_deletion():
			vivas.append(j)
	_janelas = vivas
	var melhor := {}
	var alto := -1
	for j in vivas:
		var vis: bool = j.raiz.is_inside_tree() and j.raiz.is_visible_in_tree()
		if vis and not j.via:
			_conta += 1
			j.ordem = _conta
		j.via = vis
		if not vis:
			continue
		var n := _nivel(j.raiz)
		if melhor.is_empty() or n > alto or (n == alto and int(j.ordem) > int(melhor.ordem)):
			melhor = j
			alto = n
	# janela encaixada dentro de outra (a bolsa dentro do menu): quem manda é a de fora
	if not melhor.is_empty():
		for j in vivas:
			if j.via and j.raiz != melhor.raiz and j.raiz.is_ancestor_of(melhor.raiz):
				melhor = j
	return melhor


func _ready() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 120
	add_child(_camada)
	_caixa = Moldura.new()
	_caixa.set("arte", "foco")
	_caixa.set("canto", 34.0)
	_anel = Panel.new()
	_anel.add_theme_stylebox_override("panel", _caixa)
	_anel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anel.visible = false
	_camada.add_child(_anel)


# ------------------------------------------------------------ o que pode receber foco
func _ret(c: Control, id) -> Rect2:
	var r := Rect2(Vector2.ZERO, c.size)
	if id != null:
		for p in c.call("foco_pontos"):
			if p[0] == id:
				r = p[1]
	return c.get_global_transform_with_canvas() * r


func _serve(c: Control) -> bool:
	if c is BaseButton:
		return not (c as BaseButton).disabled
	if c is LineEdit:
		return (c as LineEdit).editable
	return c is Slider or c is SpinBox or c is TextEdit or c.has_meta("foco")


func _juntar(n: Node, rolo: ScrollContainer, lista: Array) -> void:
	for f in n.get_children():
		var c := f as Control
		if c == null:
			if not (f is CanvasLayer or f is Window or f is Viewport):
				_juntar(f, rolo, lista)
			continue
		if not c.visible or c.has_meta("foco_pula"):
			continue
		if c.has_method("foco_pontos"):
			for p in c.call("foco_pontos"):
				lista.append({"c": c, "id": p[0], "r": c.get_global_transform_with_canvas() * (p[1] as Rect2), "rolo": rolo})
			continue
		if _serve(c):
			lista.append({"c": c, "id": null, "r": _ret(c, null), "rolo": rolo})
			if c is SpinBox:
				continue
		_juntar(c, (c as ScrollContainer) if c is ScrollContainer else rolo, lista)


func _alvos(j: Dictionary) -> Array:
	var l: Array = []
	_juntar(j.raiz, null, l)
	return l


## Índice do foco de agora na lista; se o botão sumiu (a janela foi refeita), o mais perto de onde ele estava; -1 se nunca houve.
func _indice(j: Dictionary, lista: Array) -> int:
	var c = j.alvo.get_ref() if j.alvo != null else null
	if c != null:
		for i in lista.size():
			if lista[i].c == c and lista[i].id == j.id:
				return i
	var onde: Rect2 = j.onde
	if not onde.has_area():
		return -1
	var melhor := -1
	var d := INF
	for i in lista.size():
		var e := (lista[i].r as Rect2).get_center().distance_squared_to(onde.get_center())
		if e < d and _a_vista(lista[i]):
			d = e
			melhor = i
	return melhor


func _primeiro(lista: Array) -> int:
	var melhor := -1
	var d := INF
	for i in lista.size():
		var c: Control = lista[i].c
		if c.has_meta("foco_primeiro"):
			return i
		var r: Rect2 = lista[i].r
		var e := r.position.y * 2.0 + r.position.x + (5000.0 if c.has_meta("aba_acesa") else 0.0)
		if e < d and _a_vista(lista[i]):
			d = e
			melhor = i
	return melhor


func _a_vista(a: Dictionary) -> bool:
	if a.rolo == null:
		return true
	return (a.rolo as Control).get_global_rect().intersects((a.c as Control).get_global_transform() * Rect2(Vector2.ZERO, a.c.size)) if a.id == null else true


# ------------------------------------------------------------ mover
func _pousar(j: Dictionary, a: Dictionary) -> void:
	var c: Control = a.c
	j.alvo = weakref(c)
	j.id = a.id
	_mostrar_no_rolo(a)
	j.onde = _ret(c, a.id)
	var dono := get_viewport().gui_get_focus_owner()
	if c is LineEdit and modo != "controle":
		(c as LineEdit).grab_focus()
		(c as LineEdit).caret_column = (c as LineEdit).text.length()
	elif dono != null and j.raiz.is_ancestor_of(dono):
		dono.release_focus()
	if c.has_meta("foco_ao_pousar"):
		(c.get_meta("foco_ao_pousar") as Callable).call()
	if a.id != null and c.has_method("foco_em"):
		c.call("foco_em", a.id)


func _mostrar_no_rolo(a: Dictionary) -> void:
	var r: ScrollContainer = a.rolo
	if r == null:
		return
	var alvo := (a.c as Control).get_global_transform() * (Rect2(Vector2.ZERO, a.c.size) if a.id == null else _ret_local(a.c, a.id))
	var vista := r.get_global_rect().grow(-10.0)
	if alvo.position.y < vista.position.y:
		r.scroll_vertical -= int(ceil(vista.position.y - alvo.position.y))
	elif alvo.end.y > vista.end.y:
		r.scroll_vertical += int(ceil(minf(alvo.end.y - vista.end.y, alvo.position.y - vista.position.y)))
	if alvo.position.x < vista.position.x:
		r.scroll_horizontal -= int(ceil(vista.position.x - alvo.position.x))
	elif alvo.end.x > vista.end.x:
		r.scroll_horizontal += int(ceil(minf(alvo.end.x - vista.end.x, alvo.position.x - vista.position.x)))


func _ret_local(c: Control, id) -> Rect2:
	for p in c.call("foco_pontos"):
		if p[0] == id:
			return p[1]
	return Rect2(Vector2.ZERO, c.size)


func _mover(j: Dictionary, d: Vector2) -> void:
	var lista := _alvos(j)
	if lista.is_empty():
		_rolar(j, d.y * 70.0)
		return
	var i := _indice(j, lista)
	if i < 0 or not _anel.visible:
		i = i if i >= 0 else _primeiro(lista)
		if i >= 0:
			_pousar(j, lista[i])
		return
	var a: Dictionary = lista[i]
	if d.x != 0.0 and a.id == null and _ajustar(a.c, int(d.x)):
		return
	var de: Rect2 = a.r
	var melhor := -1
	var custo := INF
	for k in lista.size():
		if k == i:
			continue
		var b: Dictionary = lista[k]
		var r: Rect2 = b.r
		var fora: bool = b.rolo != a.rolo
		if b.rolo != null and fora:                    # item escondido na rolagem de outra lista não conta
			r = r.intersection((b.rolo as Control).get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.rolo.size))
			if not r.has_area():
				continue
		var vao: float
		var lado: float
		var centro: float
		if d.x != 0.0:
			var meio := 0.5 * minf(de.size.x, r.size.x)
			vao = (r.position.x - de.end.x) if d.x > 0.0 else (de.position.x - r.end.x)
			if vao < -meio:
				continue
			lado = maxf(0.0, maxf(r.position.y - de.end.y, de.position.y - r.end.y))
			centro = absf(r.get_center().y - de.get_center().y)
		else:
			var meio := 0.5 * minf(de.size.y, r.size.y)
			vao = (r.position.y - de.end.y) if d.y > 0.0 else (de.position.y - r.end.y)
			if vao < -meio:
				continue
			lado = maxf(0.0, maxf(r.position.x - de.end.x, de.position.x - r.end.x))
			centro = absf(r.get_center().x - de.get_center().x)
		var e := maxf(vao, 0.0) + lado * 2.4 + centro * 0.12
		if fora and a.rolo != null and d.y != 0.0:
			e += 10000.0
		if e < custo:
			custo = e
			melhor = k
	if melhor >= 0:
		_pousar(j, lista[melhor])
	elif d.y != 0.0:
		_rolar(j, d.y * 70.0)


## Esquerda e direita num controle deslizante, numa lista de opções ou no seletor mudam o valor em vez de andar.
func _ajustar(c: Control, s: int) -> bool:
	if c.has_method("foco_ajustar"):
		return bool(c.call("foco_ajustar", s))
	if c is Slider or c is SpinBox:
		var r := c as Range
		r.value += s * maxf(r.step, (r.max_value - r.min_value) / 20.0 if c is Slider else r.step)
		return true
	if c is OptionButton:
		_opcao(c, s)
		return true
	return false


func _opcao(o: OptionButton, s: int) -> void:
	if o.item_count == 0:
		return
	var i := posmod(o.selected + s, o.item_count)
	o.select(i)
	o.item_selected.emit(i)


func _rolar(j: Dictionary, quanto: float) -> void:
	var r := _rolagem(j)
	if r != null:
		r.scroll_vertical += int(quanto)


func _rolagem(j: Dictionary) -> ScrollContainer:
	var c = j.alvo.get_ref() if j.alvo != null else null
	while c != null and c != j.raiz:
		if c is ScrollContainer:
			return c
		c = c.get_parent()
	var melhor: ScrollContainer = null
	for s in (j.raiz as Control).find_children("*", "ScrollContainer", true, false):
		if s.is_visible_in_tree() and (melhor == null or s.size.x * s.size.y > melhor.size.x * melhor.size.y):
			melhor = s
	return melhor


# ------------------------------------------------------------ confirmar, voltar, abas
func _confirmar(j: Dictionary) -> void:
	var lista := _alvos(j)
	var i := _indice(j, lista)
	if i < 0 or not _anel.visible:
		i = i if i >= 0 else _primeiro(lista)
		if i >= 0:
			_pousar(j, lista[i])
		return
	var c: Control = lista[i].c
	_pousar(j, lista[i])
	_pisca = 1.0
	if j.id != null:
		c.call("foco_usar", j.id)
	elif c is OptionButton:
		_opcao(c, 1)
	elif c.has_meta("foco_clique"):
		_clicar(j.onde.get_center())
	elif c is BaseButton:
		var b := c as BaseButton
		if b.toggle_mode:
			b.button_pressed = true if b.button_group != null else not b.button_pressed
		b.pressed.emit()
	elif c is LineEdit:
		(c as LineEdit).grab_focus()
	elif c.has_method("foco_usar"):
		c.call("foco_usar", null)
	elif c.has_meta("foco"):
		_clicar(j.onde.get_center())


func _clicar(onde: Vector2) -> void:
	for apertado in [true, false]:
		var m := InputEventMouseButton.new()
		m.device = APARELHO
		m.button_index = MOUSE_BUTTON_LEFT
		m.pressed = apertado
		m.position = onde
		m.global_position = onde
		get_viewport().push_input(m, true)


func _voltar(j: Dictionary) -> void:
	var cb: Callable = j.voltar
	if cb.is_valid():
		cb.call()


## Troca a aba da janela; falso se ela não tem abas.
func _aba(j: Dictionary, s: int) -> bool:
	var cb: Callable = j.abas
	if cb.is_valid():
		cb.call(s)
		return true
	for f in (j.raiz as Control).find_children("*", "Container", true, false):
		if f.has_meta("foco_abas") and f.is_visible_in_tree():
			var bs: Array = f.get_children().filter(func(b): return b is BaseButton)
			for i in bs.size():
				if bool(bs[i].get_meta("aba_acesa", false)):
					(bs[posmod(i + s, bs.size())] as BaseButton).pressed.emit()
					return true
	return false


# ------------------------------------------------------------ entrada
func _trocar_modo(m: String) -> void:
	if modo == m:
		return
	modo = m
	mudou.emit()


func _input(ev: InputEvent) -> void:
	if ev.device == APARELHO or Teclas.esperando:
		return
	if ev is InputEventMouseMotion:
		if (ev as InputEventMouseMotion).relative.length() > 1.5 and ev.device != 77:
			_trocar_modo("mouse")
		return
	if ev is InputEventMouseButton:
		if ev.pressed and ev.device != 77:
			_trocar_modo("mouse")
		return
	var j := _escolher()
	if ev is InputEventJoypadMotion or ev is InputEventJoypadButton:
		_controle(ev, j)
		return
	var k := ev as InputEventKey
	if k == null or not k.pressed or j.is_empty():
		return
	if _tecla(k, j):
		get_viewport().set_input_as_handled()


func _tecla(k: InputEventKey, j: Dictionary) -> bool:
	var dono := get_viewport().gui_get_focus_owner()
	var escreve := dono is LineEdit or dono is TextEdit
	if escreve and not j.raiz.is_ancestor_of(dono):
		return false                                   # a pessoa está no bate-papo
	var kc := k.physical_keycode if k.physical_keycode != 0 else k.keycode
	if k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
		return bool(j.prende) and not escreve and ((kc >= KEY_0 and kc <= KEY_9) or (kc >= KEY_KP_1 and kc <= KEY_KP_8) or Teclas.casa(Teclas.do_evento(k)) >= 0)      # Alt + 1 é magia
	var dir := Vector2.ZERO
	if SETAS.has(kc):
		dir = SETAS[kc]
	elif bool(j.prende) and not escreve and LETRAS.has(kc):
		dir = LETRAS[kc]
	if dir != Vector2.ZERO:
		if escreve and dir.x != 0.0 or dono is TextEdit:
			return false                               # anda dentro do texto
		_teclado()
		_mover(j, dir)
		return true
	match kc:
		KEY_TAB:
			_teclado()
			_seguinte(j, -1 if k.shift_pressed else 1)
			return true
		KEY_ESCAPE:
			if k.echo:
				return true
			if escreve and not bool(j.prende):
				dono.release_focus()
				return true
			if escreve:
				dono.release_focus()
			_voltar(j)
			return true
		KEY_ENTER, KEY_KP_ENTER:
			if dono is TextEdit:
				return false
			if escreve:
				if dono.text_submitted.get_connections().is_empty():
					_teclado()
					_mover(j, Vector2.DOWN)
					return true
				return false
			if not bool(j.prende) and not _anel.visible:
				return false                           # janela rápida usada com o mouse: Enter segue abrindo o bate-papo
			if not k.echo:
				_teclado()
				_confirmar(j)
			return true
		KEY_SPACE:
			if escreve or not bool(j.prende):
				return false
			if not k.echo:
				_teclado()
				_confirmar(j)
			return true
		KEY_Q, KEY_E:
			if escreve:
				return false
			if k.echo:
				return bool(j.prende)
			if _aba(j, -1 if kc == KEY_Q else 1):
				_teclado()
				return true
			return bool(j.prende)
		KEY_PAGEUP, KEY_PAGEDOWN:
			var r := _rolagem(j)
			if r != null:
				r.scroll_vertical += int(r.size.y * 0.8) * (-1 if kc == KEY_PAGEUP else 1)
			return true
	if escreve:
		return false
	var cb: Callable = j.teclas
	if cb.is_valid() and not k.echo and bool(cb.call(Teclas.canon(k))):
		return true
	# tela cheia aberta: nenhuma tecla chega ao personagem (magia, poção, esquiva, templo)
	return bool(j.prende) and not (kc in [KEY_F11, KEY_F12] or (kc == KEY_F2 and gm.is_valid() and bool(gm.call())))


## Mexeu no teclado: o anel aparece. A tecla que só faz aparecer não anda (o foco pousa no lugar de sempre).
func _teclado() -> void:
	_trocar_modo("teclado")


func _seguinte(j: Dictionary, s: int) -> void:
	var lista := _alvos(j)
	if lista.is_empty():
		return
	var i := _indice(j, lista)
	_pousar(j, lista[posmod(i + s, lista.size())] if i >= 0 else lista[maxi(0, _primeiro(lista))])


func _controle(ev: InputEvent, j: Dictionary) -> void:
	if ev is InputEventJoypadMotion:
		_eixos[ev.axis] = ev.axis_value
		if j.is_empty():
			return
		if absf(ev.axis_value) > ZONA:
			_trocar_modo("controle")
		if ev.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] and _botao_dir < 0:
			var v := Vector2(float(_eixos.get(JOY_AXIS_LEFT_X, 0.0)), float(_eixos.get(JOY_AXIS_LEFT_Y, 0.0)))
			var d := Vector2.ZERO
			if v.length() > ZONA:
				d = Vector2(signf(v.x), 0.0) if absf(v.x) > absf(v.y) else Vector2(0.0, signf(v.y))
			if d != _segura:
				_segurar(d)
				if d != Vector2.ZERO:
					_mover(j, d)
		get_viewport().set_input_as_handled()
		return
	var b := ev as InputEventJoypadButton
	if j.is_empty():
		return
	if not b.pressed:
		if b.button_index == _botao_dir:
			_botao_dir = -1
			_segurar(Vector2.ZERO)
		get_viewport().set_input_as_handled()
		return
	_trocar_modo("controle")
	if DIRECIONAL.has(b.button_index):
		_botao_dir = b.button_index
		_segurar(DIRECIONAL[b.button_index])
		_mover(j, _segura)
	else:
		match b.button_index:
			JOY_BUTTON_A:
				_confirmar(j)
			JOY_BUTTON_B:
				_voltar(j)
			JOY_BUTTON_LEFT_SHOULDER:
				_aba(j, -1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_aba(j, 1)
			JOY_BUTTON_START:
				if (j.start as Callable).is_valid():
					(j.start as Callable).call()
				elif not bool(j.prende):
					_voltar(j)
			JOY_BUTTON_BACK:
				if not bool(j.prende):
					_voltar(j)
	get_viewport().set_input_as_handled()


func _segurar(d: Vector2) -> void:
	_segura = d
	_segura_t = ESPERA


# ------------------------------------------------------------ o anel
func _process(dt: float) -> void:
	var pai := get_parent()
	if pai != null and get_index() != pai.get_child_count() - 1:       # último da árvore = primeiro a ver as teclas
		pai.move_child.call_deferred(self, -1)
	var j := _escolher()
	_tem = not j.is_empty()
	_prende = _tem and bool(j.prende)
	if j.is_empty():
		_anel.visible = false
		_ordem_vista = -1
		_segura = Vector2.ZERO
		_botao_dir = -1
		return
	if _segura != Vector2.ZERO:
		_segura_t -= dt
		if _segura_t <= 0.0:
			_segura_t = REPETE
			_mover(j, _segura)
	var rola := float(_eixos.get(JOY_AXIS_RIGHT_Y, 0.0))
	if absf(rola) > 0.3:
		_rolar(j, rola * 620.0 * dt)
	if modo == "mouse":
		_anel.visible = false
		return
	var c = j.alvo.get_ref() if j.alvo != null else null
	if c == null or not c.is_inside_tree() or not c.is_visible_in_tree() or (c is BaseButton and c.disabled) or not j.raiz.is_ancestor_of(c):
		var lista := _alvos(j)
		var i := _indice(j, lista)
		if i < 0:
			i = _primeiro(lista)
		if i < 0:
			_anel.visible = false
			return
		_pousar(j, lista[i])
		c = lista[i].c
	var r := _ret(c, j.id)
	j.onde = r
	var alvo := r.grow(FOLGA)
	if not _anel.visible or _ordem_vista != int(j.ordem):
		_anel.position = alvo.position
		_anel.size = alvo.size
		_ordem_vista = int(j.ordem)
	else:
		var f := 1.0 - exp(-dt * 24.0)
		_anel.position = _anel.position.lerp(alvo.position, f)
		_anel.size = _anel.size.lerp(alvo.size, f)
	_anel.visible = true
	_t += dt
	_pisca = maxf(0.0, _pisca - dt * 4.0)
	_anel.modulate = Color(1.0 + _pisca, 1.0 + _pisca, 1.0 + _pisca, 0.80 + 0.20 * sin(_t * 4.2))
