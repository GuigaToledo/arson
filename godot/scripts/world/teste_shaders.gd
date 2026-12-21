extends SceneTree
## Teste de compilação de shaders: carrega todo res://shaders/**/*.gdshader, desenha cada um num
## ColorRect e espera os quadros passarem. Um shader que não compila vira um quadrado branco-acinzentado
## no jogo (e milhares de erros no log). Precisa de janela (o --headless não compila shader).
## Uso: godot --path godot -s res://scripts/world/teste_shaders.gd   -> procure "SHADER ERROR" na saída.


func _initialize() -> void:
	var arquivos: Array = []
	_listar("res://shaders", arquivos)
	var raiz := Control.new()
	root.add_child(raiz)
	var n := 0
	for f in arquivos:
		var sh = load(f)
		if not (sh is Shader):
			print("SHADERS falhou ao carregar ", f)
			continue
		var r := ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = sh
		r.material = m
		r.size = Vector2(32, 32)
		r.position = Vector2((n % 30) * 34, (n / 30) * 34)
		raiz.add_child(r)
		n += 1
	for i in 40:
		await process_frame
	print("SHADERS ok %d" % n)
	quit()


func _listar(pasta: String, saida: Array) -> void:
	for d in DirAccess.get_directories_at(pasta):
		_listar(pasta + "/" + d, saida)
	for f in DirAccess.get_files_at(pasta):
		if f.ends_with(".gdshader"):
			saida.append(pasta + "/" + f)
