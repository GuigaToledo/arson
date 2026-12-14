extends RefCounted
## Ícones dos conjuntos: o desenho 3D da peça repintado com as cores do material (sombras no tom
## do corpo, luzes no tom do detalhe) e um selo com o enfeite da família. Sem class_name.

const Series := preload("res://scripts/equipment/item_series.gd")
const Aura := preload("res://scripts/character/aura_serie.gd")

static var _cache := {}


## {tex, forma, cor} para um item de conjunto, ou vazio para os outros. `base` = ícone da forma.
static func de(item: EquipmentItem, base: Texture2D) -> Dictionary:
	var id := String(item.id)
	var p := Series.partes(id)
	var corpo: Color
	var luz: Color
	var forma: String
	if not p.is_empty():
		var mat: Array = Series.MATERIAIS[int(p[0]) - 1]
		corpo = (mat[1] as Color).lerp(Series.CLASSE[p[1]].cor, 0.14)
		luz = mat[2]
		forma = Aura.FAMILIAS[int(p[0]) - 1]
	elif ItemSets.de(id) != "":
		var k := ItemSets.de(id)
		corpo = (ItemSets.dados(k).cor as Color).darkened(0.35)
		luz = (ItemSets.dados(k).cor as Color).lightened(0.45)
		forma = str(Aura.NOMEADOS.get(k, "faiscas"))
	else:
		return {}
	# cajados e grimórios com modelo próprio já têm as cores deles
	var tex := base if item.has_meta("modelo") else _repintar(base, corpo, luz)
	return {"tex": tex, "forma": forma, "cor": luz}


static func _repintar(base: Texture2D, corpo: Color, luz: Color) -> Texture2D:
	var chave := "%s|%s|%s" % [base.resource_path, corpo.to_html(false), luz.to_html(false)]
	if _cache.has(chave):
		return _cache[chave]
	var img := base.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() > 96:  # o espaço é pequeno: menos pixels para repintar
		img.resize(96, 96 * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
	# material quase preto continua legível
	if corpo.get_luminance() < 0.22:
		corpo = corpo.lerp(Color(0.42, 0.42, 0.5), 0.45)
	var tabela := PackedByteArray()
	tabela.resize(256 * 3)
	for i in 256:
		var l := i / 255.0
		var c := (corpo.darkened(0.8).lerp(corpo, l / 0.38) if l < 0.38
			else (corpo.lerp(luz, (l - 0.38) / 0.4) if l < 0.78 else luz.lerp(Color.WHITE, (l - 0.78) / 0.22)))
		tabela[i * 3] = c.r8
		tabela[i * 3 + 1] = c.g8
		tabela[i * 3 + 2] = c.b8
	var d := img.get_data()
	for i in range(0, d.size(), 4):
		if d[i + 3] == 0:
			continue
		var j := ((d[i] * 77 + d[i + 1] * 150 + d[i + 2] * 29) >> 8) * 3
		d[i] = (d[i] * 56 + tabela[j] * 200) >> 8
		d[i + 1] = (d[i + 1] * 56 + tabela[j + 1] * 200) >> 8
		d[i + 2] = (d[i + 2] * 56 + tabela[j + 2] * 200) >> 8
	var t := ImageTexture.create_from_image(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d))
	_cache[chave] = t
	return t
