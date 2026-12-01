extends RefCounted
## Dados dos golpes marciais das invocações (data/golpes_summon.json) e a conta de quem é
## atingido. Sem class_name: quem usa faz preload.

static var _dados := {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/golpes_summon.json"))
		_dados = d if d is Dictionary else {"golpes": {}, "estilos": {}, "quem": {}}
	return _dados


static func golpe(nome: String) -> Dictionary:
	return dados().golpes.get(nome, {})


## Segundos desde o começo em que o quadro do contato está na tela.
static func instante(g: Dictionary, u: float) -> float:
	var n := float(g.quadros)
	return (u * (n - 1.0) + 0.5) / n * float(g.dur)


## O alvo está na área do golpe? Distância no chão e abertura à frente.
static func atinge(g: Dictionary, de: Vector2, frente: Vector2, alvo: Vector2, raio_alvo := 0.0) -> bool:
	var a := Iso.to_grid(alvo) - Iso.to_grid(de)
	var d := a.length()
	if d > float(g.alcance) + raio_alvo:
		return false
	if float(g.arco) >= 360.0 or d < 0.35:
		return true
	var f := Iso.to_grid(de + frente.normalized() * 64.0) - Iso.to_grid(de)
	return absf(rad_to_deg(f.angle_to(a))) <= float(g.arco) * 0.5
