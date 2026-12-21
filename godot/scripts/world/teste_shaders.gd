extends SceneTree
## Teste de compilação de shaders: carrega todo res://shaders/**/*.gdshader e desenha cada um num
## ColorRect, um de cada vez, imprimindo "SHADER_TESTE <arquivo>" antes (assim o erro que vier depois
## mostra de quem é). Um shader que não compila vira um quadrado cinza/branco no jogo.
## Precisa de janela (o --headless não compila shader) e do MESMO driver do jogo (Vulkan): o GLSL do
## Vulkan recusa coisas que o OpenGL aceita (ex.: parâmetro de função com o nome de um uniform).
## Uso: godot --path godot --rendering-driver vulkan -s res://scripts/world/teste_shaders.gd
## Falhas: linhas "SHADER ERROR" ou "Error compiling" na saída; o fim traz "SHADERS ok N".


func _initialize() -> void:
	var arquivos: Array = []
	_listar("res://shaders", arquivos)
	var raiz := Control.new()
	root.add_child(raiz)
	var n := 0
	for f in arquivos:
		var sh = load(f)
		if not (sh is Shader):
			print("SHADER ERROR falhou ao carregar ", f)
			continue
		print("SHADER_TESTE ", f)
		var r := ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = sh
		r.material = m
		r.size = Vector2(32, 32)
		r.position = Vector2((n % 30) * 34, (n / 30) * 34)
		raiz.add_child(r)
		n += 1
		for i in 4:
			await process_frame
	for i in 20:
		await process_frame
	print("SHADERS ok %d" % n)
	quit()


func _listar(pasta: String, saida: Array) -> void:
	for d in DirAccess.get_directories_at(pasta):
		_listar(pasta + "/" + d, saida)
	for f in DirAccess.get_files_at(pasta):
		if f.ends_with(".gdshader"):
			saida.append(pasta + "/" + f)
