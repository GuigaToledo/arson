class_name Camp
extends Node2D
## Acampamento de monstros: um grupo fixo em volta de um líder, com um baú no meio.
## O baú abre quando o líder está morto e um jogador chega perto (o saque é de cada jogador);
## fecha de novo quando o líder volta.

## Segundos até o grupo (e o baú) voltarem depois de derrotados.
const VOLTA := 240.0
const ALCANCE := 1.7  # tiles

var nome := ""
var nivel := 1
var lider: Monster
var player: Player
var aberto := false
var bau: Prop
var _t := 0.0
var _scan := 0.0
var _luz: PointLight2D


func setup(n: String, lv: int, chefe: Monster, bau_prop: Prop) -> Camp:
	nome = n
	nivel = lv
	lider = chefe
	bau = bau_prop
	return self


func _ready() -> void:
	add_to_group("baus")
	z_index = 2
	_luz = LightKit.make(Color(1.0, 0.8, 0.35), 0.0, 0.5, false, 0.1)
	_luz.position = Vector2(0, -18)
	add_child(_luz)


## Baú esperando alguém abrir.
func pronto() -> bool:
	return not aberto and lider != null and is_instance_valid(lider) and lider.dead


func _process(delta: float) -> void:
	_t += delta
	_scan -= delta
	if _scan > 0.0:
		if pronto():
			queue_redraw()
		return
	_scan = 0.2
	if aberto and lider != null and is_instance_valid(lider) and not lider.dead:
		aberto = false
		if bau:
			bau.modulate = Color.WHITE
	var p := pronto()
	_luz.energy = 0.7 if p else 0.0
	_luz.base_energy = _luz.energy
	queue_redraw()
	if p and player != null and not player.dead and Rules.gdist(global_position, player.global_position) <= ALCANCE:
		abrir()


## Saque do baú: ouro, materiais do líder, poções e, muitas vezes, um cajado único.
func abrir() -> void:
	aberto = true
	_luz.energy = 0.0
	_luz.base_energy = 0.0
	if bau:
		bau.modulate = Color(0.55, 0.5, 0.45)
	var ouro := randi_range(40, 70) + nivel * 8
	player.gold += ouro
	CombatText.add(global_position + Vector2(0, -90), "Baú de %s: +%d ouro" % [nome, ouro], Color(1, 0.85, 0.35), true)
	var mt: Dictionary = Monster.TYPES.get(lider.mtype, {})
	for par in mt.get("saque", []):
		player.add_loot(str(par[0]), randi_range(2, 4))
	var pots := randi_range(1, 3)
	player.hp_pot += pots
	player.mp_pot += pots
	CombatText.add(global_position + Vector2(0, -112), "+%d poções de cada" % pots, Color(0.8, 0.95, 1.0))
	_dar_materiais()
	player.save()


## O baú agora dá materiais do nível do acampamento: minério, tora e fragmentos de runa.
func _dar_materiais() -> void:
	var Ferr = load("res://scripts/game/ferraria.gd")
	var Marc = load("res://scripts/game/marcenaria.gd")
	var Run = load("res://scripts/game/runas.gd")
	var ordem: int = maxi(1, player.Series.ordem_para(nivel, player.level))
	player.add_loot("min_" + Ferr.metal_do_conjunto(ordem), randi_range(3, 8))
	player.add_loot("tora_" + Marc.madeira_do_conjunto(ordem), randi_range(2, 5))
	player.add_loot(Run.frag(Run.ELEMENTOS[randi() % Run.ELEMENTOS.size()], Run.grau_do_nivel(ordem * 10)), randi_range(1, 3))


func _dar_item() -> void:
	var da_serie: String = player.Series.sortear(player.bag, player.Series.ordem_para(nivel, player.level), player.conjuntos_da_classe().pick_random())
	var da_classe: String = ItemDB.Classe.sortear(player.bag, mini(nivel + 4, player.level + 5), player.vocacao)
	if ItemDB.Classe.ESTILOS.has(player.vocacao):
		player.give_item(da_classe if da_classe != "" else player.Aneis.copia(player.Series.ordem_para(nivel, player.level)), true)
		return
	if da_serie != "" and randf() < 0.5:
		player.give_item(ItemVariants.sortear(da_serie), true)
		return
	var armas := []
	var outros := []
	for id in ItemDB.items:
		var s := String(id)
		if s.contains("#") or s.begins_with("chefe_") or s.begins_with("serie.") or s.begins_with("classe."):
			continue
		var it: EquipmentItem = ItemDB.items[id]
		if it.level_req > maxi(7, nivel + 3):
			continue
		if ItemVariants.pode_variar(it):
			armas.append(it)
		elif it.level_req > 1 and not player.bag.has(s):
			outros.append(s)
	if not armas.is_empty() and (outros.is_empty() or randf() < 0.65):
		# prefere as armas mais fortes que o nível do acampamento permite
		armas.sort_custom(func(a, b): return a.level_req > b.level_req)
		var base: EquipmentItem = armas[randi() % mini(5, armas.size())]
		player.give_item(ItemVariants.sortear(String(base.id)), true)
	elif not outros.is_empty():
		player.give_item(outros[randi() % outros.size()], true)


func _draw() -> void:
	if not pronto():
		return
	var a := 0.55 + 0.25 * sin(_t * 4.0)
	PlaceholderPainter.ellipse(self, Vector2(0, 2), 30.0, 13.0, Color(1.0, 0.8, 0.3, 0.22 * a))
	for i in 6:
		var f := fmod(_t * 0.6 + i / 6.0, 1.0)
		var p := Vector2(sin(i * 2.4 + _t) * 18.0, -8.0 - f * 42.0)
		ElemArt.circle(self, p, 2.2 * (1.0 - f) + 0.6, Color(1.0, 0.88, 0.45, 1.0 - f))
