class_name FolhaHD
extends RefCounted
## Folhas de monstro em alta (<anim>.fhd = imagem WebP): pequenas no disco e compactadas pela placa de vídeo ao carregar
## (um quarto da memória, com as versões reduzidas para o zoom distante). Tudo em segundo plano: `pegar` devolve na hora uma
## textura transparente, que ganha o desenho sozinha quando ficar pronta.

static var _fio: Thread = null
static var _sinal := Semaphore.new()
static var _tranca := Mutex.new()
static var _fila: Array = []
static var _acaba := false
static var _fracas := {}      # arquivo -> WeakRef da textura (enquanto alguém usa, é a mesma)
static var _seguras := {}     # arquivo -> textura pedida antes da hora, até o corpo ser montado
static var _porteiro: Node = null


## Fecha a linha de trabalho junto com o jogo.
class Porteiro extends Node:
	func _exit_tree() -> void:
		FolhaHD.fechar()


## A textura da folha (com `tam` pontos). Se ainda não está pronta, começa a preparar.
static func pegar(arq: String, tam: Vector2i, segura := false) -> ImageTexture:
	var tex: ImageTexture = (_fracas[arq] as WeakRef).get_ref() if _fracas.has(arq) else null
	if tex == null:
		tex = ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))
		tex.set_size_override(tam)
		tex.set_meta("hd", false)      # vira true quando o desenho chega
		_fracas[arq] = weakref(tex)
		_pede(arq, weakref(tex))
	if segura:
		_seguras[arq] = tex
	else:
		_seguras.erase(arq)
	return tex


## Ainda há folha pedida (e em uso) sem o desenho?
static func ocupada() -> bool:
	for a: String in _fracas:
		var t: Texture2D = (_fracas[a] as WeakRef).get_ref()
		if t != null and not pronta(t):
			return true
	return false


static func pronta(tex: Texture2D) -> bool:
	return tex != null and bool(tex.get_meta("hd", true))


## Solta as folhas pedidas de uma pasta que ninguém chegou a usar.
static func soltar(pasta: String) -> void:
	for a: String in _seguras.keys():
		if a.begins_with(pasta):
			_seguras.erase(a)


static func _pede(arq: String, quem: WeakRef) -> void:
	_tranca.lock()
	_fila.append([arq, quem])
	_tranca.unlock()
	if _fio == null:
		_acaba = false
		_fio = Thread.new()
		_fio.start(_trabalha, Thread.PRIORITY_LOW)
		if _porteiro == null and Engine.get_main_loop() is SceneTree:
			_porteiro = Porteiro.new()
			(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_porteiro)
	_sinal.post()


## Fim do jogo: espera a folha atual e fecha a linha.
static func fechar() -> void:
	_porteiro = null
	if _fio == null:
		return
	_acaba = true
	_sinal.post()
	_fio.wait_to_finish()
	_fio = null
	# nada de textura guardada depois que a tela se desmonta (derrubava o jogo ao fechar)
	_fila.clear()
	_seguras.clear()
	_fracas.clear()


static func _trabalha() -> void:
	var rd: RenderingDevice = null
	var sh := RID()
	var pipe := RID()
	if DisplayServer.get_name() != "headless":
		rd = RenderingServer.create_local_rendering_device()
	if rd != null:
		var f: RDShaderSPIRV = load("res://shaders/bc7_spirv.res")      # compilado de ferramentas/ia3d/bc7.glsl (o instalador não compila)
		sh = rd.shader_create_from_spirv(f) if f != null else RID()
		if sh.is_valid():
			pipe = rd.compute_pipeline_create(sh)
	while true:
		_sinal.wait()
		if _acaba:
			break
		_tranca.lock()
		var t = _fila.pop_front()
		_tranca.unlock()
		if t == null or (t[1] as WeakRef).get_ref() == null:
			continue      # ninguém mais quer esta folha
		var im := Image.new()
		var b := FileAccess.get_file_as_bytes(t[0])
		if b.is_empty() or im.load_webp_from_buffer(b) != OK:
			push_warning("folha em alta ruim: %s" % t[0])
			_entrega.call_deferred(t[1], null, Vector2i.ZERO)
			continue
		var tam := im.get_size()
		var c: Image = _compacta(rd, sh, pipe, im) if pipe.is_valid() else null
		if c == null:      # sem Vulkan: metade do tamanho, sem compactar
			im.shrink_x2()
			c = im
		_entrega.call_deferred(t[1], c, tam)
	if rd != null:
		if pipe.is_valid():
			rd.free_rid(pipe)
		if sh.is_valid():
			rd.free_rid(sh)
		rd.free()


static func _entrega(quem: WeakRef, im: Image, tam: Vector2i) -> void:
	var tex: ImageTexture = quem.get_ref()
	if tex == null:
		return
	if im != null:
		tex.set_image(im)
		tex.set_size_override(tam)      # a versão pela metade continua com as medidas da folha
	tex.set_meta("hd", true)


## BC7 com todas as reduções (cada uma pela metade da anterior), feito pela placa.
static func _compacta(rd: RenderingDevice, sh: RID, pipe: RID, im: Image) -> Image:
	im.convert(Image.FORMAT_RGBA8)
	var w := im.get_width()
	var h := im.get_height()
	if w % 4 != 0 or h % 4 != 0:
		return null
	var d := im.get_data()
	var niveis := []
	var blocos := 0
	var l := 0
	while true:
		var lw := maxi(1, w >> l)
		var lh := maxi(1, h >> l)
		niveis.append([lw, lh, blocos])
		blocos += ((lw + 3) >> 2) * ((lh + 3) >> 2)
		if lw == 1 and lh == 1:
			break
		l += 1
	var e := rd.storage_buffer_create(d.size(), d)
	var s := rd.storage_buffer_create(blocos * 16)
	if not e.is_valid() or not s.is_valid():
		for x: RID in [e, s]:
			if x.is_valid():
				rd.free_rid(x)
		return null
	var us: Array[RDUniform] = []
	for k in 2:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = k
		u.add_id(e if k == 0 else s)
		us.append(u)
	var conj := rd.uniform_set_create(us, sh, 0)
	var lista := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(lista, pipe)
	rd.compute_list_bind_uniform_set(lista, conj, 0)
	for i in niveis.size():
		var n: Array = niveis[i]
		var bl: int = (n[0] + 3) >> 2
		var pc := PackedInt32Array([w, h, bl, n[2], n[0], n[1], i, 0]).to_byte_array()
		rd.compute_list_set_push_constant(lista, pc, pc.size())
		rd.compute_list_dispatch(lista, (bl + 7) >> 3, (((n[1] + 3) >> 2) + 7) >> 3, 1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
	var r := rd.buffer_get_data(s)
	for x: RID in [conj, e, s]:
		rd.free_rid(x)
	return Image.create_from_data(w, h, true, Image.FORMAT_BPTC_RGBA, r)
