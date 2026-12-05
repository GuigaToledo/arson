extends RefCounted
## Névoa do mapa: só aparece o que o personagem já percorreu. Guarda um bit por tile em um
## arquivo por personagem. Usado com preload (sem class_name).

## Raio revelado em volta do jogador, em tiles (mais ou menos o que cabe na tela).
const RAIO := 15
const ESCURO := Color(0.035, 0.03, 0.035, 1.0)

var textura: ImageTexture
var _base: Image
var _vista: Image
var _bits := PackedByteArray()
var _w := 0
var _h := 0
var _slot := 0
var _mudou := false
var _t_salvo := 0
var _ultimo := Vector2i(-999, -999)


static func arquivo(slot: int) -> String:
	return "user://arson_mapa_p%d.bin" % slot


func montar(base: Image, slot: int) -> void:
	_base = base
	_w = base.get_width()
	_h = base.get_height()
	_slot = slot
	_bits = PackedByteArray()
	_bits.resize((_w * _h + 7) / 8)
	var f := FileAccess.open(arquivo(slot), FileAccess.READ)
	if f:
		var w := f.get_32()
		var h := f.get_32()
		var dados := f.get_buffer(f.get_length() - 8).decompress_dynamic(1 << 22, FileAccess.COMPRESSION_DEFLATE)
		if w == _w and h == _h and dados.size() == _bits.size():
			_bits = dados
		elif h == _h and w < _w and dados.size() == (w * h + 7) / 8:
			# o mapa ficou mais largo (ilhas): mantém o que o personagem já tinha percorrido
			for y in h:
				for x in w:
					var de := y * w + x
					if dados[de >> 3] & (1 << (de & 7)):
						var para := y * _w + x
						_bits[para >> 3] |= 1 << (para & 7)
	_vista = Image.create(_w, _h, false, Image.FORMAT_RGBA8)
	_vista.fill(ESCURO)
	for y in _h:
		for x in _w:
			var i := y * _w + x
			if _bits[i >> 3] & (1 << (i & 7)):
				_vista.set_pixel(x, y, _base.get_pixel(x, y))
	textura = ImageTexture.create_from_image(_vista)


func visto(g: Vector2) -> bool:
	var x := int(floorf(g.x))
	var y := int(floorf(g.y))
	if x < 0 or y < 0 or x >= _w or y >= _h:
		return false
	var i := y * _w + x
	return (_bits[i >> 3] & (1 << (i & 7))) != 0


## Revela em volta de onde o jogador está.
func revelar(g: Vector2) -> void:
	var c := Vector2i(floori(g.x), floori(g.y))
	if c == _ultimo or _vista == null:
		return
	_ultimo = c
	var novo := false
	for y in range(maxi(0, c.y - RAIO), mini(_h, c.y + RAIO + 1)):
		for x in range(maxi(0, c.x - RAIO), mini(_w, c.x + RAIO + 1)):
			if (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y) > RAIO * RAIO:
				continue
			var i := y * _w + x
			var bit := 1 << (i & 7)
			if _bits[i >> 3] & bit:
				continue
			_bits[i >> 3] |= bit
			_vista.set_pixel(x, y, _base.get_pixel(x, y))
			novo = true
	if novo:
		textura.update(_vista)
		_mudou = true
	if _mudou and Time.get_ticks_msec() - _t_salvo > 15000:
		salvar()


func salvar() -> void:
	if not _mudou:
		return
	var f := FileAccess.open(arquivo(_slot), FileAccess.WRITE)
	if f == null:
		return
	f.store_32(_w)
	f.store_32(_h)
	f.store_buffer(_bits.compress(FileAccess.COMPRESSION_DEFLATE))
	_mudou = false
	_t_salvo = Time.get_ticks_msec()
