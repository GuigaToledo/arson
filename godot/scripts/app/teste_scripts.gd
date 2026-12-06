class_name TesteScripts
extends RefCounted
## Teste (--teste-scripts): carrega todos os scripts do jogo e do editor e avisa os que não compilam.


static func rodar() -> void:
	var falhas := 0
	var total := 0
	var pilha := ["res://scripts", "res://editor"]
	while not pilha.is_empty():
		var d: String = pilha.pop_back()
		var dir := DirAccess.open(d)
		if dir == null:
			continue
		for s in dir.get_directories():
			pilha.append(d + "/" + s)
		for f in dir.get_files():
			if not f.ends_with(".gd"):
				continue
			total += 1
			var sc = ResourceLoader.load(d + "/" + f, "", ResourceLoader.CACHE_MODE_REUSE)
			if sc == null or not (sc is GDScript) or not sc.can_instantiate():
				falhas += 1
				print("SCRIPTS FALHA ", d, "/", f)
	print("SCRIPTS total=", total, " falhas=", falhas, " OK" if falhas == 0 else " FALHOU")
