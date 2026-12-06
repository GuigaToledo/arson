## Parte 4 de 4 de trade_panel.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/ui/trade_panel_p3.gd"


# ------------------------------------------------------------ testes (--teste-troca)
func _rodar_teste() -> void:
	_gravar = true
	player.spells_migrated = false
	var bak := "user://troca_teste_bak.cfg"
	if FileAccess.file_exists(bak):
		DirAccess.remove_absolute(bak)
	DirAccess.copy_absolute(Chars.path(), bak)
	_falso = RemotePlayer.new()
	_falso.uid = "falso"
	_falso.display_name = "Fulano"
	_falso.position = player.position
	player.get_parent().add_child(_falso)
	_falso.global_position = player.global_position
	var ok := _testes()
	_gravar = false
	_papel = ""
	if is_instance_valid(_falso):
		_falso.queue_free()
		_falso = null
	_saindo = true
	convite_de = ""
	convite_para = ""
	_fechar_sessao()
	_saindo = false
	NpcDialog.talking = false
	player.spells_migrated = false
	player._save_t = 100000.0
	if FileAccess.file_exists(bak):
		DirAccess.remove_absolute(Chars.path())
		DirAccess.copy_absolute(bak, Chars.path())
		DirAccess.remove_absolute(bak)
	print("TROCA OK" if ok else "TROCA FALHOU")
	get_tree().quit()


func _passo_dupla(meu: int, dele: int) -> void:
	if not aberta and convite_para == "" and convite_de == "":
		if _papel == "a" and mais_perto() != null:
			pedir()
		return
	if not aberta or fase != "":
		return
	if not eu_pronto:
		if int(minha["ouro"]) != meu:
			oferecer_ouro(meu)
		elif deles_rev > 0 and int(deles["ouro"]) == dele:
			marcar_pronto()
	elif ele_pronto and not eu_confirmei:
		confirmar()


func _rodar_dupla(papel: String) -> void:
	_papel = papel
	player.gold = 200
	player.spells_migrated = false
	var ok := false
	for _i in 70:
		await get_tree().create_timer(0.5).timeout
		if papel == "a":
			_passo_dupla(30, 20)
		else:
			_passo_dupla(20, 30)
		if concluiu:
			ok = true
			break
	await get_tree().create_timer(2.0).timeout
	var esperado := 190 if papel == "a" else 210
	ok = ok and player.gold == esperado
	print("TROCA dupla ", papel, " ouro=", player.gold, " concluida=", concluiu, " fase=", fase, " aberta=", aberta)
	print("TROCA OK" if ok else "TROCA FALHOU")
	get_tree().quit()
