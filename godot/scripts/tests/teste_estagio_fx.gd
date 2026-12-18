extends SceneTree
## Teste simples de estagio visual por nivel (B2). Sem janela.

func _init() -> void:
	var E = load("res://scripts/world/estagio_fx.gd")
	var ok := true
	var casos := [
		[0, 1], [1, 1], [99, 1],
		[100, 2], [249, 2],
		[250, 3], [499, 3],
		[500, 4], [999, 4],
		[1000, 5], [1500, 5],
	]
	for c in casos:
		var got: int = int(E.estagio(int(c[0])))
		if got != int(c[1]):
			print("B2 FAIL nivel=", c[0], " esperado=", c[1], " got=", got)
			ok = false
	var fus := [
		[120, 300, 2],
		[600, 120, 2],
		[1000, 1000, 5],
		[1, 100, 1],
	]
	for c in fus:
		var gotf: int = int(E.estagio_fusao(int(c[0]), int(c[1])))
		if gotf != int(c[2]):
			print("B2 FAIL fusao=", c, " got=", gotf)
			ok = false
	print("B2 nomes=", E.nome_nivel(1), ",", E.nome_nivel(100), ",", E.nome_nivel(250), ",", E.nome_nivel(500), ",", E.nome_nivel(1000))
	print("B2 OK" if ok else "B2 FALHOU")
	quit(0 if ok else 1)
