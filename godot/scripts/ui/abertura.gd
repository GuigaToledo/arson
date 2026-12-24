extends Control
## Abertura do jogo: cena pintada em 3D (ferramentas/sprites3d/abertura_*.py) em camadas com profundidade.
## Na primeira vez passa o filme inteiro; depois, só a batida do nome. Qualquer tecla ou clique pula.
## Sem class_name: quem usa é title_screen_p1.gd.

signal pronto          # o filme acabou (ou foi pulado): hora de mostrar o menu

const PASTA := "res://assets/abertura/"
const SOMBRA := preload("res://shaders/abertura_ceu.gdshader")
## Cenas do filme: [começo, câmera de, câmera até, zoom de, zoom até]. Medidas num quadro de 1600 x 900, com o zero no meio.
const CENAS := [
	[0.0, Vector2(10, 78), Vector2(0, 66), 2.15, 2.75],
	[4.6, Vector2(0, -130), Vector2(0, -165), 1.95, 1.62],
	[9.4, Vector2(110, 150), Vector2(0, 0), 1.70, 1.06],
]
const FALAS := [
	[0.7, 4.3, "O fogo nunca se apagou. Ele só aprendeu a ter fome."],
	[5.0, 9.0, "Debaixo da cidadela, o Rei do Abismo abriu os olhos."],
	[9.8, 13.2, "Restam os que aceitaram queimar com ele."],
]
const CLAROES := [5.3, 6.5, 6.75, 8.2, 9.4, 11.3]
const T_NOME := 13.6      # o nome bate
const T_MENU := 15.6
const T_CURTO := 12.9     # onde começa quando o filme já foi visto
const HEROIS := [["necro", -178.0, 0.0], ["arcano", 0.0, 0.33], ["druida", 172.0, 0.6]]

var _t := 0.0
var _rel := 0.0           # relógio que nunca para (animação das camadas)
var _filme := true
var _pagina := false
var _bateu := false
var _tremor := 0.0
var _clarao := 0.0
var _escuro := 1.0
var _cam := Vector2.ZERO
var _zoom := 1.0
var _mouse := Vector2.ZERO
var _prox_raio := 3.0
var _voo := -1.0
var _dados := {}
var _camadas: Array = []      # [nó, profundidade, posição, escala]
var _mats: Array = []
var _ceu: ColorRect
var _rei: Sprite2D
var _raio: Sprite2D
var _dragao: Sprite2D
var _herois: Array = []
var _pedra: Sprite2D
var _logo: ColorRect
var _fala: Label
var _pula: Label
var _veu: ColorRect
var _luz: ColorRect
var _faixas: Array = []


func montar(curto: bool) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_t = T_CURTO if curto else 0.0
	_dados = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "abertura.json"))
	_ceu = _placa(SOMBRA)
	_ceu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raio = _pinta("raios", 0.30, Vector2(0, -250), 0.8)
	_raio.hframes = 3
	_raio.modulate.a = 0.0
	var se := _pinta("serras", 0.55, Vector2(0, 20), 0.86, "abertura_vale")
	(se.material as ShaderMaterial).set_shader_parameter("sombra", 1.0)
	_rei = _pinta("rei", 0.68, Vector2(-62, -92), 0.66, "abertura_rei")
	(_rei.material as ShaderMaterial).set_shader_parameter("meio", float(_dados.rei_meio))
	_nevoa(0.74, Rect2(-1000, -150, 2000, 420), 0.85, 0.05, 1.0)
	_pinta("vale", 0.85, Vector2(0, 20), 0.86, "abertura_vale")
	_dragao = _pinta("dragao", 0.9, Vector2(-1400, -190), 0.62)
	_dragao.hframes = 4
	_dragao.vframes = 2
	_nevoa(0.95, Rect2(-1100, 40, 2200, 430), 0.55, -0.07, 7.0)
	_fagulhas(1.05, 90, 1.0)
	_pedra = _pinta("penhasco", 1.25, Vector2(0, 282), 0.80)
	for h in HEROIS:
		var s := _pinta(str(h[0]), 1.25, Vector2(float(h[1]), 0), 0.60)
		var d: Array = _dados[h[0]]
		s.hframes = 8
		s.centered = false
		s.offset = Vector2(-float(d[2]), -float(d[1]) + 4.0)
		s.set_meta("fase", float(h[2]))
		_herois.append(s)
		for c in _camadas:
			if c[0] == s:
				c[2] = Vector2(float(h[1]), 358.0 + absf(float(h[1])) * 0.03)
	_nevoa(1.4, Rect2(-1200, 300, 2400, 300), 0.6, 0.10, 13.0, Color(0.20, 0.03, 0.015))
	_fagulhas(1.7, 46, 2.1)
	_veu = _cor(Color(0.012, 0.004, 0.006, 1.0))
	_logo = _placa(preload("res://shaders/abertura_logo.gdshader"))
	(_logo.material as ShaderMaterial).set_shader_parameter("nome", load(PASTA + "logo.webp"))
	_logo.visible = false
	_luz = _cor(Color(1.0, 0.86, 0.7, 0.0))
	for i in 2:
		_faixas.append(_cor(Color.BLACK))
	_fala = _texto(21, Color(0.95, 0.83, 0.68))
	_pula = _texto(12, Color(0.72, 0.6, 0.5))
	_pula.text = "Qualquer tecla para pular"
	_process(0.0)


func _placa(sh: Shader) -> ColorRect:
	var r := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	_mats.append(m)
	return r


func _cor(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(r)
	return r


func _pinta(nome: String, fundo: float, onde: Vector2, escala: float, sh := "") -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(PASTA + nome + ".webp")
	if sh != "":
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % sh)
		s.material = m
		_mats.append(m)
	add_child(s)
	_camadas.append([s, fundo, onde, escala])
	return s


func _nevoa(fundo: float, r: Rect2, forca: float, corre: float, semente: float, tom := Color(0.45, 0.07, 0.025)) -> void:
	var n := _placa(preload("res://shaders/abertura_nevoa.gdshader"))
	var m := n.material as ShaderMaterial
	m.set_shader_parameter("forca", forca)
	m.set_shader_parameter("corre", corre)
	m.set_shader_parameter("semente", semente)
	m.set_shader_parameter("tom", tom)
	n.size = r.size
	_camadas.append([n, fundo, r.position, 1.0])


## Brasas e cinzas que sobem com o vento.
func _fagulhas(fundo: float, quantas: int, tam: float) -> void:
	for tipo in ["brasas", "cinzas"]:
		var g := GPUParticles2D.new()
		g.texture = load(PASTA + str(tipo) + ".webp")
		var cm := CanvasItemMaterial.new()
		cm.particles_animation = true
		cm.particles_anim_h_frames = 8
		cm.particles_anim_v_frames = 1
		if tipo == "brasas":
			cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = cm
		g.amount = quantas if tipo == "brasas" else quantas / 2
		g.lifetime = 7.0
		g.preprocess = 7.0
		g.visibility_rect = Rect2(-1400, -900, 2800, 1800)
		var p := ParticleProcessMaterial.new()
		p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(1000, 260, 0)
		p.direction = Vector3(0.35, -1, 0)
		p.spread = 24.0
		p.initial_velocity_min = 40.0
		p.initial_velocity_max = 130.0
		p.gravity = Vector3(9, -9, 0)
		p.turbulence_enabled = true
		p.turbulence_noise_strength = 2.2
		p.turbulence_noise_scale = 2.4
		p.turbulence_influence_min = 0.04
		p.turbulence_influence_max = 0.12
		p.scale_min = 0.16 * tam
		p.scale_max = 0.46 * tam
		p.anim_offset_min = 0.0
		p.anim_offset_max = 1.0
		if tipo == "cinzas":
			p.angular_velocity_min = -90.0
			p.angular_velocity_max = 90.0
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.12, 0.7, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 0.7, 0.6, 0.8), Color(1, 0.4, 0.3, 0)])
		var gt := GradientTexture1D.new()
		gt.gradient = gr
		p.color_ramp = gt
		g.process_material = p
		add_child(g)
		_camadas.append([g, fundo, Vector2(0, 330), 1.0])


func _texto(tam: int, cor: Color) -> Label:
	var l := Label.new()
	var f := FontVariation.new()
	f.spacing_glyph = 1
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.0, 0.0))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Escurece a cena para uma janela ficar legível por cima (vagas, criação, atualizações).
func pagina(aberta: bool) -> void:
	_pagina = aberta
	if _filme:
		_filme = false
		_t = T_MENU
		_bateu = true


func rever() -> void:
	_t = 0.0
	_filme = true
	_bateu = false
	_pagina = false
	_voo = -1.0
	_escuro = 1.0


func pular() -> void:
	if _filme and _t < T_NOME:
		_t = T_NOME - 0.12
		_voo = -1.0


func _input(ev: InputEvent) -> void:
	if not _filme or _t >= T_NOME:
		return
	var foi: bool = (ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventMouseButton and ev.pressed)
	if foi and _rel > 0.4:
		pular()
		get_viewport().set_input_as_handled()


func _process(d: float) -> void:
	d = minf(d, 0.1)
	_rel += d
	var antes := _t
	_t += d
	var tela := size if size.x > 10.0 else get_viewport_rect().size
	var k := maxf(tela.x / 1600.0, tela.y / 900.0)
	var alvo_mouse := (get_viewport().get_mouse_position() / tela - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_mouse = _mouse.lerp(alvo_mouse, 1.0 - exp(-3.0 * d))
	if _filme:
		_filmar(antes)
	else:
		_cam = _cam.lerp(Vector2(-38, 4), 1.0 - exp(-1.6 * d))
		_zoom = lerpf(_zoom, 1.04 + 0.012 * sin(_rel * 0.22), 1.0 - exp(-1.6 * d))
		_prox_raio -= d
		if _prox_raio <= 0.0:
			_prox_raio = randf_range(4.0, 9.0)
			_relampago(randf_range(0.35, 0.75))
			if _voo < 0.0 and randf() < 0.5:
				_voo = 0.0
	_clarao = maxf(0.0, _clarao - d * 2.6)
	_tremor = maxf(0.0, _tremor - d * 1.5)
	var treme := Vector2(sin(_rel * 71.0) + sin(_rel * 43.0), cos(_rel * 63.0) + sin(_rel * 37.0)) * 7.0 * _tremor * _tremor
	var meio := tela * 0.5
	for c in _camadas:
		var f: float = c[1]
		var z := lerpf(1.0, _zoom, minf(f, 1.0)) * (1.0 + maxf(0.0, f - 1.0) * (_zoom - 1.0) * 0.6)
		var o := -(_cam * f) - _mouse * 46.0 * f + treme * f
		var no = c[0]
		no.position = meio + ((c[2] as Vector2) + o) * z * k
		no.scale = Vector2.ONE * float(c[3]) * z * k
	var ru := _rel
	for m in _mats:
		m.set_shader_parameter("t", ru)
		m.set_shader_parameter("clarao", _clarao)
	var cm := _ceu.material as ShaderMaterial
	cm.set_shader_parameter("aspecto", tela.x / tela.y)
	cm.set_shader_parameter("zoom_c", lerpf(1.0, _zoom, 0.45))
	cm.set_shader_parameter("olho", (_cam * 0.35 + _mouse * 12.0) / 450.0)
	_raio.modulate.a = clampf(_clarao * 1.5 - 0.25, 0.0, 1.0)
	_animar(d, tela, k)


func _relampago(forca: float, x := INF) -> void:
	_clarao = maxf(_clarao, forca)
	var px: float = x if x != INF else [-1.0, 1.0].pick_random() * randf_range(260, 620)
	_raio.frame = randi() % 3
	_raio.flip_h = randf() < 0.5
	for c in _camadas:
		if c[0] == _raio:
			c[2] = Vector2(px, -230 + randf_range(-40, 30))
	(_ceu.material as ShaderMaterial).set_shader_parameter("claro_x", px / 450.0)


func _passou(antes: float, q: float) -> bool:
	return antes < q and _t >= q


func _filmar(antes: float) -> void:
	var i := CENAS.size() - 1
	while i > 0 and _t < float(CENAS[i][0]):
		i -= 1
	var fim: float = float(CENAS[i + 1][0]) if i + 1 < CENAS.size() else T_NOME
	var u := clampf((_t - float(CENAS[i][0])) / (fim - float(CENAS[i][0])), 0.0, 1.0)
	var s := u * u * (3.0 - 2.0 * u) if i == 2 else u
	_cam = (CENAS[i][1] as Vector2).lerp(CENAS[i][2], s)
	_zoom = lerpf(CENAS[i][3], CENAS[i][4], s)
	for q in CLAROES:
		if _passou(antes, q):
			_relampago(1.0, [-420.0, 380.0, 460.0, -300.0, 520.0, -560.0][CLAROES.find(q)])
			_tremor = maxf(_tremor, 0.55)
	if _passou(antes, 9.7):
		_voo = 0.0
	if _passou(antes, T_NOME):
		_bateu = true
		_tremor = 1.0
		_relampago(1.2)
		_luz.color.a = 0.85
	if _t >= T_MENU:
		_filme = false
		pronto.emit()


func _animar(d: float, tela: Vector2, k: float) -> void:
	# o Rei sobe de trás da cidadela
	var sobe := 1.0 if not _filme else clampf((_t - 5.2) / 3.4, 0.0, 1.0)
	sobe = 1.0 - pow(1.0 - sobe, 2.2)
	_rei.visible = sobe > 0.0
	_rei.position.y += (1.0 - sobe) * 560.0 * k * _zoom
	if _filme and _t > 5.2 and _t < 8.4:
		_tremor = maxf(_tremor, 0.34)
	(_rei.material as ShaderMaterial).set_shader_parameter("vivo", clampf((_t - 7.0) / 2.0, 0.0, 1.0) if _filme else 1.0)
	(_ceu.material as ShaderMaterial).set_shader_parameter("furia", clampf((_t - 4.6) / 1.5, 0.0, 1.0) if _filme else 1.0)
	var perto := not _filme or _t >= 9.4      # de longe, nas duas primeiras cenas, não há ninguém no penhasco
	_pedra.visible = perto
	for h in _herois:
		h.visible = perto
		h.frame = int(fposmod(_rel * 0.62 + float(h.get_meta("fase")), 1.0) * 8.0) % 8
	_dragao.visible = _voo >= 0.0
	if _voo >= 0.0:
		_voo += d / 6.5
		_dragao.frame = int(_rel * 9.0) % 8
		_dragao.position += Vector2(2800.0 * _voo, -170.0 * sin(_voo * PI)) * k * _zoom
		_dragao.modulate = Color(0.72, 0.60, 0.60).lerp(Color.WHITE, _clarao)
		if _voo > 1.0:
			_voo = -1.0
	# nome
	_logo.visible = _bateu
	if _bateu:
		var dt := _t - T_NOME
		var m := _logo.material as ShaderMaterial
		var mar := Vector2(0.08, 0.40)
		var asp: float = _dados.logo[0] / _dados.logo[1]
		var ida := 1.0 if not _filme else clampf((dt - 1.35) / 0.65, 0.0, 1.0)
		ida = ida * ida * (3.0 - 2.0 * ida)
		var larg := lerpf(tela.x * 0.60, minf(tela.x * 0.36, 430.0), ida)
		larg *= 1.0 + 1.6 * pow(clampf(1.0 - (dt + 0.02) / 0.16, 0.0, 1.0), 2.0) + 0.02 * exp(-dt * 6.0) * sin(dt * 60.0)
		var tam := Vector2(larg, larg / asp)
		var centro := (tela * Vector2(0.5, 0.42)).lerp(Vector2(34.0 + minf(tela.x * 0.36, 430.0) * 0.5, 30.0 + tam.y * 0.78), ida)
		_logo.size = Vector2(tam.x * (1.0 + 2.0 * mar.x), tam.y * (1.0 + mar.y + 0.12))
		_logo.position = centro - Vector2(tam.x * (0.5 + mar.x), tam.y * (0.5 + mar.y))
		m.set_shader_parameter("margem", mar)
		m.set_shader_parameter("quente", exp(-dt * 1.7))
		m.set_shader_parameter("chamas", 1.0 + 0.5 * exp(-dt * 1.2))
		var op: float = m.get_shader_parameter("opaco") if m.get_shader_parameter("opaco") != null else 1.0
		m.set_shader_parameter("opaco", move_toward(op, 0.0 if _pagina else 1.0, d * 5.0))
	_luz.color.a = maxf(0.0, _luz.color.a - d * 2.4)
	# escuro: entra do preto, corta entre as cenas e fecha atrás das janelas
	var alvo := 0.62 if _pagina else 0.0
	if _filme:
		for c in CENAS:
			alvo = maxf(alvo, 1.0 - absf(_t - float(c[0])) / 0.32)
		if _t < 1.2:
			alvo = maxf(alvo, 1.0 - _t / 1.2)
		_escuro = clampf(alvo, 0.0, 1.0) if _t < T_CURTO else move_toward(_escuro, 0.0, d * 2.0)
	else:
		_escuro = move_toward(_escuro, alvo, d * 2.6)
	_veu.color.a = _escuro
	# faixas de cinema, fala e aviso
	var fx := 1.0 if _filme and _t < T_NOME else 0.0
	var alt := tela.y * 0.105
	for i in 2:
		var f: ColorRect = _faixas[i]
		var cresce := move_toward(float(f.get_meta("a", 1.0 if _filme and _t < T_CURTO else 0.0)), fx, d * 3.0)
		f.set_meta("a", cresce)
		f.set_anchors_preset(Control.PRESET_TOP_LEFT)
		f.size = Vector2(tela.x, alt)
		f.position = Vector2(0, -alt * (1.0 - cresce)) if i == 0 else Vector2(0, tela.y - alt * cresce)
	_fala.text = ""
	if _filme:
		for x in FALAS:
			if _t > float(x[0]) and _t < float(x[1]) and _t < T_CURTO:
				_fala.text = x[2]
				_fala.modulate.a = clampf(minf((_t - float(x[0])) / 0.7, (float(x[1]) - _t) / 0.5), 0.0, 1.0)
	_fala.size = Vector2(tela.x, alt)
	_fala.position = Vector2(0, tela.y - alt)
	_pula.visible = _filme and _t < T_CURTO - 0.6
	_pula.modulate.a = 0.75
	_pula.size = Vector2(200, alt)
	_pula.position = Vector2(tela.x - 214, 0)
