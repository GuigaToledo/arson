extends RefCounted
## Atalho da área de trabalho: ele mostra o arson.ico da pasta do jogo, que só o instalador gravava.
## A atualização automática troca só o pacote; por isso o próprio jogo regrava o arquivo quando o ícone muda.

const TAMANHOS := [256, 128, 64, 48, 32, 16]


## Só no jogo instalado no Windows. Se der errado, fica o ícone antigo.
static func atualizar() -> void:
	if not OS.has_feature("windows") or not OS.has_feature("template") or DisplayServer.get_name() == "headless":
		return
	if gravar(OS.get_executable_path().get_base_dir()):
		OS.create_process("ie4uinit.exe", ["-show"])  # pede ao Windows para reler os ícones


## Regrava o arson.ico que já existe na pasta; devolve true se mudou.
static func gravar(pasta: String) -> bool:
	var arq := pasta.path_join("arson.ico")
	if not FileAccess.file_exists(arq):
		return false
	var novo := montar()
	if novo.is_empty() or novo == FileAccess.get_file_as_bytes(arq):
		return false
	var f := FileAccess.open(arq, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(novo)
	f.close()
	return true


## Arquivo .ico com o icon.png em todos os tamanhos (cada um guardado em PNG).
static func montar() -> PackedByteArray:
	var tex := load("res://icon.png") as Texture2D
	var img: Image = tex.get_image() if tex != null else null
	if img == null or img.is_empty():
		return PackedByteArray()
	if img.is_compressed() and img.decompress() != OK:
		return PackedByteArray()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var cab := StreamPeerBuffer.new()
	cab.put_u16(0)
	cab.put_u16(1)
	cab.put_u16(TAMANHOS.size())
	var corpo := PackedByteArray()
	for t: int in TAMANHOS:
		var q: Image = img.duplicate()
		q.resize(t, t, Image.INTERPOLATE_LANCZOS)
		var png := q.save_png_to_buffer()
		cab.put_u8(t % 256)
		cab.put_u8(t % 256)
		cab.put_u16(0)
		cab.put_u16(1)
		cab.put_u16(32)
		cab.put_u32(png.size())
		cab.put_u32(6 + 16 * TAMANHOS.size() + corpo.size())
		corpo.append_array(png)
	return cab.data_array + corpo
