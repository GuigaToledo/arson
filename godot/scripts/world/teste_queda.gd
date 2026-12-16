extends Node
## Teste da queda própria de um monstro posto no editor (--teste-queda): spawns.json pode trazer
## "saque" e "itens" que trocam o que aquele monstro deixa cair. Sem class_name: a ilha cria este nó.

var isl: Node2D
var player: Player


func _ready() -> void:
	isl = get_parent()
	_rodar.call_deferred()


func _matar(proprio: bool) -> void:
	var m := Monster.new().configure("esqueleto", player.global_position + Vector2(40, 0), false, 999, 5)
	if proprio:
		m.saque_fixo = [["cranio", 1.0]]
		m.itens_fixo = []
	isl.entities.add_child(m)
	await get_tree().process_frame
	m.take_damage(9999999, player)
	await get_tree().process_frame


func _rodar() -> void:
	for i in 40:
		await get_tree().process_frame
	player = isl.player
	player.global_position = Iso.to_screen(isl.CAMPO_TESTE)  # fora da cidade, onde se pode lutar
	await get_tree().process_frame
	player.loot = {}
	for i in 30:
		await _matar(true)
	var cranio_a := int(player.loot.get("cranio", 0))
	var osso_a := int(player.loot.get("osso", 0))
	player.loot = {}
	for i in 40:
		await _matar(false)
	var osso_b := int(player.loot.get("osso", 0))
	var ok := cranio_a >= 25 and osso_a == 0 and osso_b > 0
	print("QUEDA propria: cranio=", cranio_a, " osso=", osso_a, " | do tipo: osso=", osso_b)
	# a plantação e o criadouro vão para onde o editor mandou (cidade.json)
	var Of = load("res://scripts/world/oficina.gd")
	CityData.tudo().erase("plantacao")
	var sem: Vector2 = Of._lugar("plantacao", Vector2(1, 1))
	CityData.tudo()["plantacao"] = [310.5, 390.5]
	var com: Vector2 = Of._lugar("plantacao", Vector2(1, 1))
	CityData.tudo().erase("plantacao")
	var lugar_ok: bool = sem == Vector2(1, 1) and com == Vector2(310.5, 390.5)
	print("QUEDA estacoes seguem o editor=", lugar_ok)
	ok = ok and lugar_ok
	print("QUEDA OK" if ok else "QUEDA FALHOU")
	get_tree().quit()
