extends SceneTree

# Test script para validar fórmulas de balanceamento
# Executar com: godot --headless --script test_balanceamento.gd

# Preload dos recursos do projeto
const Balanceamento := preload("res://scripts/game/balanceamento.gd")
const Rules := preload("res://scripts/game/rules.gd")
const ItemCurva := preload("res://scripts/equipment/item_curva.gd")

func _init() -> void:
	print("=== Testes de Balanceamento ===")
	var passed := 0
	var failed := 0

	# Teste 1: XP até nível 250 (fórmula original)
	var xp_100: int = Balanceamento.xp_para_level(100)
	var expected_100: int = int(round(120.0 * pow(99, 2.5)))
	if xp_100 == expected_100:
		print("✅ XP nível 100: %d (esperado: %d)" % [xp_100, expected_100])
		passed += 1
	else:
		print("❌ XP nível 100: %d (esperado: %d)" % [xp_100, expected_100])
		failed += 1

	# Teste 2: XP para nível 250 (limite da fórmula antiga)
	var xp_250: int = Balanceamento.xp_para_level(250)
	var expected_250: int = int(round(120.0 * pow(249, 2.5)))
	if xp_250 == expected_250:
		print("✅ XP nível 250: %d (esperado: %d)" % [xp_250, expected_250])
		passed += 1
	else:
		print("❌ XP nível 250: %d (esperado: %d)" % [xp_250, expected_250])
		failed += 1

	# Teste 3: a curva é uma só até o nível 500
	var xp_251: int = Balanceamento.xp_para_level(251)
	var xp_500: int = Balanceamento.xp_para_level(500)
	if xp_251 == int(round(120.0 * pow(250, 2.5))) and xp_500 == int(round(120.0 * pow(499, 2.5))) and xp_500 > 600000000:
		print("✅ XP nível 251: %d, nível 500: %d" % [xp_251, xp_500])
		passed += 1
	else:
		print("❌ XP nível 251/500: %d / %d" % [xp_251, xp_500])
		failed += 1

	# Teste 5: Defesa híbrida (habilidade Defesa reduz o golpe)
	var sem_hab: int = Balanceamento.mitigar(1000.0, 300, 300.0, 0, false, 1.0)
	var com_hab: int = Balanceamento.mitigar(1000.0, 300, 300.0, 300, false, 1.0)
	if com_hab < sem_hab and com_hab >= 100:
		print("✅ Defesa: %d sem habilidade, %d com" % [sem_hab, com_hab])
		passed += 1
	else:
		print("❌ Defesa: %d sem habilidade, %d com" % [sem_hab, com_hab])
		failed += 1

	# Teste 6: monstro 10 níveis acima bate mais e apanha menos
	var in_acima: float = Balanceamento.dano_recebido(10)
	var out_acima: float = Balanceamento.dano_causado(10)
	if in_acima > 1.0 and abs(out_acima - 1.0 / 1.35) < 0.01:
		print("✅ Nível +10: recebe x%.2f, causa x%.2f" % [in_acima, out_acima])
		passed += 1
	else:
		print("❌ Nível +10: recebe x%.2f, causa x%.2f" % [in_acima, out_acima])
		failed += 1

	# Teste 7: monstro muito abaixo dá a experiência normal e não reduz o seu dano
	if Balanceamento.xp_mult(-40) == 1.0 and Balanceamento.dano_causado(-10) == 1.0:
		print("✅ Nível -40 com experiência normal; -10 com dano cheio")
		passed += 1
	else:
		print("❌ Nível abaixo: xp %.2f, dano %.2f" % [Balanceamento.xp_mult(-40), Balanceamento.dano_causado(-10)])
		failed += 1

	# Teste 8: Verificar regras.gd usa balanceamento
	var xp_rules: int = Rules.xp_to_reach(300)
	var xp_bal: int = Balanceamento.xp_para_level(300)
	if xp_rules == xp_bal:
		print("✅ Rules.xp_to_reach(300) = Balanceamento.xp_para_level(300)")
		passed += 1
	else:
		print("❌ Inconsistência entre Rules e Balanceamento: %d vs %d" % [xp_rules, xp_bal])
		failed += 1

	# Teste 9: Vida formula estendida (30 + 6L + 0.002L²) - verifica via atributos de equipamento
	# Slot 1 (peito) tem VIDA[1] = 0.38
	var stats_500: Dictionary = ItemCurva.atributos(1, 500)  # peito = slot 1
	# Vida total em nível 500: 30 + 6*500 + 0.002*500*500 = 3530
	# No peito: 3530 * 0.38 = 1341.4 -> 1341
	var expected_hp_500: float = 1341.0
	if stats_500.has("vida") and abs(stats_500.vida - expected_hp_500) < 1.0:
		print("✅ Vida nivel 500 (peito): %.1f (esperado: %.1f)" % [stats_500.vida, expected_hp_500])
		passed += 1
	else:
		print("❌ Vida nivel 500 (peito): %s (esperado: %.1f)" % [stats_500.get("vida", 0), expected_hp_500])
		failed += 1

	# Resumo
	print("\n=== RESUMO ===")
	print("Passou: %d" % passed)
	print("Falhou: %d" % failed)
	print("Total: %d" % (passed + failed))

	if failed == 0:
		print("\n✅ TODOS OS TESTES PASSARAM!")
	else:
		print("\n❌ ALGUNS TESTES FALHARAM")

	# Exit
	var exit_code: int = 0
	if failed > 0:
		exit_code = 1
	quit(exit_code)