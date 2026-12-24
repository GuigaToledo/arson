extends Summon
## Criatura aliada (GM): um monstro do jogo lutando ao lado do jogador. Usa a mesma cabeça das
## invocações (segue o dono, ataca o que ele mira, apanha dos monstros), com o corpo, o nome e a
## força do monstro escolhido. Não ocupa vaga de invocação e existe só neste jogo.
## Sem class_name: quem usa faz preload.

var tipo := ""
var vida_total := 100.0
var forca := 10.0
var tamanho := 1.0


## null se o tipo não existe ou não tem desenho próprio.
static func criar(dono: Player, t: String) -> Summon:
	if not Monster.TYPES.has(t):
		return null
	var info: Dictionary = Monster.TYPES[t]
	var corpo := str(info.get("sprite", ""))
	if corpo == "" or not FileAccess.file_exists(corpo) or info.get("dummy", false):
		return null
	return _montar(load("res://scripts/gm/aliado.gd").new(), dono, t)


static func _montar(a, dono: Player, t: String) -> Summon:
	var info: Dictionary = Monster.TYPES[t]
	var corpo := str(info.get("sprite", ""))
	a.tipo = t
	a.owner_p = dono
	a.els = [dono.elem_a()]
	a.display_name = "%s aliado" % str(info.name)
	a.color = Color(0.55, 1.0, 0.65)
	a.body_path = corpo
	a.body_colors = (info.get("colors", {}) as Dictionary).duplicate()
	a.vida_total = maxf(200.0, float(info.hp) * 2.0)
	a.forca = maxf(20.0, float(info.atk) * 4.0)
	a.tamanho = float(info.get("scale", 1.0))
	a.walk_speed = 165.0
	a.run_speed = 330.0
	return a


func _recalc() -> void:
	var antes := max_hp
	max_hp = vida_total
	if antes > 0.0 and antes != max_hp:
		hp = hp * max_hp / antes


func power() -> float:
	return forca


func _ready() -> void:
	super()
	visual.scale = Vector2.ONE * tamanho
	if _aura != null:
		_aura.queue_free()
		_aura = null
