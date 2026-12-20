extends RefCounted
## Texturas da Luz guardadas em memória: carregada dentro de um _draw, a textura era solta em
## seguida e o desenho saía como um quadrado branco. Sem class_name: use preload.

static var _cache: Dictionary = {}


static func tex(nome: String) -> Texture2D:
	if not _cache.has(nome):
		_cache[nome] = load("res://assets/vf/magia/luz/" + nome + ".png")
	return _cache[nome]
