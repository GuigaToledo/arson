extends "res://scripts/gm/aliado.gd"
## Morto-vivo do Necromancer: um monstro derrotado que volta como corpo de sombra e luta ao lado do dono.
## A entrada (mãos da cova) é de world/cova_fx.gd. Por enquanto só o painel do GM chama; a classe vem depois.
## Sem class_name: quem usa faz preload.

const Cova := preload("res://scripts/world/cova_fx.gd")
const COR := Color(0.62, 0.35, 1.0)


## O corpo ainda está no chão, perto do dono, e o nível dele é até o do dono?
static func pode(dono: Player, m, alcance: float) -> bool:
	return m is Monster and m.dead and m.visible and m.nocaute_t <= 0.0 and not m.has_meta("levantado") and m.level <= dono.level \
		and str(m.body_path).ends_with(".json") and Rules.gdist(dono.global_position, m.global_position) <= alcance


static func levantar(dono: Player, m: Monster, pronto := Callable()) -> bool:
	# volta com a força do nível que tinha (sem o reforço de vida das ilhas, que é só para quem é caçado)
	var bicho: Dictionary = m.info.duplicate()
	bicho["hp"] = m.max_hp / maxf(0.01, m.vida_mult)
	bicho["nivel"] = m.level
	if not levantar_tipo(dono, m.mtype, m.global_position, m.facing, pronto, m.visual.scale.x, bicho):
		return false
	# o corpo agora é da cova: some daqui e o monstro renasce no tempo normal dele
	m.set_meta("levantado", true)
	m.visible = false
	return true


## pronto(aliado) é chamado quando a sombra fica de pé (null se o dono morreu antes).
static func levantar_tipo(dono: Player, t: String, pe: Vector2, dir: String, pronto := Callable(), tamanho := 0.0, bicho := {}) -> bool:
	if not Monster.TYPES.has(t) or not str(Monster.TYPES[t].get("sprite", "")).ends_with(".json"):
		return false
	var info: Dictionary = Monster.TYPES[t]
	var k := tamanho if tamanho > 0.0 else float(info.get("scale", 1.0))
	var palco := Cova.levantar(dono.get_parent(), pe, str(info.sprite), dir, k, bool(info.get("chefe", false)))
	if palco == null:
		return false
	palco.nasceu.connect(func():
		if not is_instance_valid(dono) or dono.dead:
			if pronto.is_valid():
				pronto.call(null)
			return
		var a = _montar(load("res://scripts/game/morto_vivo.gd").new(), dono, t, bicho)
		a.quieto = true
		a.display_name = "%s (sombra)" % str(info.name)
		a.color = COR
		a.tamanho = k
		a.facing = dir
		a.position = palco.position
		dono.get_parent().add_child(a)
		if pronto.is_valid():
			pronto.call(a))
	return true


func _ready() -> void:
	super()
	if visual.layers.has(-1):
		Cova.vestir(visual.layers[-1]._sprite)


## Os golpes dela não levam o elemento do dono: ela tem os poderes que o monstro já tinha (gm/aliado.gd).
func efeitos() -> Array:
	return []


## Um mais forte tomou o lugar (ou o mestre dela caiu): some em fumaça, sem contar como morte.
func sumir() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	if not is_inside_tree():
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(visual, "modulate", Color(0.6, 0.4, 1.0, 0.0), 0.7)
	tw.tween_callback(queue_free)
