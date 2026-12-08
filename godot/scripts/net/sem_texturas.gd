extends ResourceFormatLoader
## Servidor dedicado (--servidor): sem tela, o Godot ainda guarda na memória uma cópia de cada
## imagem carregada (1,5 GB no total). Este carregador entra na frente do normal e devolve, no
## lugar de cada textura importada (.ctex), uma textura vazia do mesmo tamanho: tudo que mede
## a imagem continua certo, e nada é lido do disco além do cabeçalho.


func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray(["ctex"])


func _handles_type(tipo: StringName) -> bool:
	return tipo == &"CompressedTexture2D" or tipo == &"Texture2D" or tipo == &"Texture"


func _get_resource_type(path: String) -> String:
	return "CompressedTexture2D" if path.get_extension().to_lower() == "ctex" else ""


func _load(path: String, _original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
	var t := PlaceholderTexture2D.new()
	# cabeçalho do .ctex: "GST2", versão, largura, altura (inteiros de 32 bits)
	var f := FileAccess.open(path, FileAccess.READ)
	if f and f.get_length() >= 16 and f.get_buffer(4).get_string_from_ascii() == "GST2":
		f.get_32()
		var w := f.get_32()
		var h := f.get_32()
		t.size = Vector2(maxi(1, w), maxi(1, h))
	else:
		t.size = Vector2(1, 1)
	return t
