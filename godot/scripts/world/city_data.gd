class_name CityData
## O que há dentro da cidade murada (data/cidade.json): portões, lampiões, objetos, guardas,
## moradores, bonecos de treino e a praça. Muda-se pelo editor de mapa.

static var _d := {}


static func tudo() -> Dictionary:
	if _d.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/cidade.json"))
		_d = j if j is Dictionary else {}
	return _d


static func lista(chave: String) -> Array:
	var v = tudo().get(chave, [])
	return v if v is Array else []


## [x, y] -> Vector2 (em tiles).
static func v(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


static func pontos(a: Array) -> Array:
	return a.map(func(p): return v(p))


static func praca() -> Vector2:
	return v(tudo().get("praca", {}).get("centro", [28.0, 128.0]))


## Caminho da avenida até a praça.
static func caminho_praca() -> Array:
	return pontos(tudo().get("praca", {}).get("caminho", []))


static func avenida() -> float:
	return float(tudo().get("praca", {}).get("avenida", 28.0))


static func casa_de(nome: String) -> String:
	return str(tudo().get("dorme", {}).get(nome, ""))
