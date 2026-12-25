extends RefCounted
## Teste (--teste-conta-rede=http://127.0.0.1:PORTA, com o servidor de contas rodando neste computador): dois
## computadores de mentira usam a mesma conta. Imprime "CONTAREDE ok" ou o que falhou.

const A := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
const B := "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
static var _f: Array = []


static func _ok(nome: String, certo: bool, mais = "") -> void:
	print("CONTAREDE %s | %s | %s" % ["ok" if certo else "FALHOU", nome, str(mais).left(150)])
	if not certo:
		_f.append(nome)


static func _limpar(pasta: String) -> void:
	for a in DirAccess.get_files_at(pasta):
		DirAccess.remove_absolute(pasta + a)


static func _ouro(vaga: int) -> int:
	var c := ConfigFile.new()
	return int(c.get_value("jogador", "ouro", 0)) if c.load(Chars.path(vaga)) == OK else -1


static func _por_ouro(vaga: int, n: int) -> void:
	var c := ConfigFile.new()
	c.load(Chars.path(vaga))
	c.set_value("jogador", "ouro", n)
	c.save(Chars.path(vaga))


static func run(tree: SceneTree, api: String) -> void:
	if not api.begins_with("http://127.0.0.1:"):
		print("CONTAREDE FALHOU: só roda com um servidor deste computador")
		tree.quit(1)
		return
	Conta.api = api
	PlayerIdentity._id = A
	var u := "Ana_%d" % (Time.get_ticks_usec() % 100000)
	var senha := "Lua cheia 77"
	Chars.create(1, "fogo", "Zed", "arcanista")
	_por_ouro(1, 111)
	Chars.create(2, "natureza", "zed", "druida")
	HouseStore.carregar()
	HouseStore.ouro = 500
	HouseStore.salvar()

	var t0 := Time.get_ticks_msec()
	var r: Dictionary = await Conta.criar(u, senha)
	_ok("criar a conta", r.get("ok", false) and str(r.get("recuperacao", "")).length() == 19, "%d ms %s" % [Time.get_ticks_msec() - t0, r.get("erro")])
	var codigo := str(r.get("recuperacao", ""))
	r = await Conta.criar(u.to_upper(), senha)
	_ok("usuário repetido é recusado", not r.get("ok", false), r.get("erro"))
	Conta.restaurar()
	r = await Conta.importar_deste_computador()
	_ok("levar os personagens", r.get("ok", false) and str(Chars.info(1).get("nome")) == "Zed" and str(Chars.info(2).get("nome")) == "zed 2", r)
	_ok("os originais saíram (sem duplicar)", not FileAccess.file_exists("user://arson_p1.cfg") and FileAccess.file_exists(Conta.LEVADOS + "arson_p1.cfg") and not FileAccess.file_exists("user://arson_casa.cfg"))
	r = await Conta.preparar(1)
	_ok("abrir o personagem no primeiro computador", r.get("ok", false), r.get("erro"))
	var pasta := Chars.raiz
	var token_a := Conta._token

	# segundo computador: outra instalação, sem nenhum arquivo
	PlayerIdentity._id = B
	Conta._esquecer()
	_limpar(pasta)
	r = await Conta.entrar(u, "Lua cheia 78")
	_ok("senha errada não entra", not r.get("ok", false) and not Conta.logado(), r.get("erro"))
	r = await Conta.entrar("ninguem_aqui", "Lua cheia 78")
	_ok("usuário que não existe tem a mesma resposta", str(r.get("erro")) == "Usuário ou senha não confere.", r.get("erro"))
	r = await Conta.entrar(u, senha)
	_ok("entrar no segundo computador", r.get("ok", false) and r.get("personagens", []).size() == 2, r.get("erro"))
	r = await Conta.sincronizar()
	_ok("os personagens chegaram", r.get("ok", false) and str(Chars.info(1).get("nome")) == "Zed" and _ouro(1) == 111 and str(Chars.info(2).get("vocacao")) == "druida", r.get("erro"))
	r = await Conta.preparar(2)
	_ok("a conta não abre em dois computadores", not r.get("ok", false) and str(r.get("codigo")) == "ocupada", r.get("erro"))
	var token_b := Conta._token
	PlayerIdentity._id = A
	Conta._token = token_a
	await Conta.soltar(1)
	PlayerIdentity._id = B
	Conta._token = token_b
	r = await Conta.preparar(1)
	HouseStore.carregar()
	_ok("depois de sair de um, abre no outro, com o baú", r.get("ok", false) and HouseStore.ouro == 500, "%s baú %d" % [r.get("erro"), HouseStore.ouro])
	_por_ouro(1, 222)
	Medidor.max_dps = 4321
	r = await Conta.guardar(1)
	_ok("guardar o progresso", r.get("ok", false) and int(r.get("revisao", 0)) == 2, r)
	r = await Conta.guardar(1)
	_ok("sem mudança, só avisa que está aqui", r.get("ok", false) and int(r.get("revisao", 0)) == 2 and not r.has("casa"), r)
	PlayerIdentity._id = A
	Conta._token = token_a
	_por_ouro(1, 999999)
	r = await Conta.guardar(1, true)
	_ok("o outro computador não grava por cima", not r.get("ok", false), r.get("erro"))
	PlayerIdentity._id = B
	Conta._token = token_b
	await Conta.soltar(1)
	_limpar(pasta)
	r = await Conta.sincronizar()
	_ok("vale o último progresso", _ouro(1) == 222, _ouro(1))

	r = await Conta.nome_livre("Zed")
	_ok("o próprio nome é meu", r.get("livre", false), r.get("erro"))
	r = await Conta.nome_livre("GM Ana")
	_ok("nome da equipe é recusado", not r.get("livre", true), r.get("erro"))
	r = await Conta.ranking("dano")
	_ok("Top Rank de dano", r.get("ok", false) and r.get("lista", []).any(func(x): return str(x.nome) == "Zed" and int(x.valor) == 4321), r.get("lista", []).size())
	r = await Conta.ranking("nivel")
	_ok("Top Rank de nível", r.get("lista", []).size() >= 2, r.get("lista", []).size())

	r = await Conta.trocar_senha("errada demais", "Sol nascente 5")
	_ok("trocar a senha exige a atual", not r.get("ok", false), r.get("erro"))
	r = await Conta.trocar_senha(senha, "Sol nascente 5")
	_ok("trocar a senha", r.get("ok", false), r.get("erro"))
	Conta._token = token_a
	r = await Conta.sincronizar()
	_ok("quem estava conectado em outro lugar sai", Conta.venceu and not Conta.logado(), r.get("erro"))
	r = await Conta.recuperar(u, "AAAA-BBBB-CCCC-DDDD", "Mar aberto 11")
	_ok("código errado não troca a senha", not r.get("ok", false), r.get("erro"))
	r = await Conta.recuperar(u, codigo.to_lower(), "Mar aberto 11")
	_ok("recuperar com o código", r.get("ok", false) and str(r.get("recuperacao")) != codigo, r.get("erro"))
	r = await Conta.recuperar(u, codigo, "Mar aberto 12")
	_ok("o código só vale uma vez", not r.get("ok", false), r.get("erro"))

	var u2 := u + "b"
	r = await Conta.criar(u2, "Outra senha 9")
	r = await Conta.nome_livre("ZED")
	_ok("nome de outra pessoa está ocupado", r.get("ok", false) and not r.get("livre", true), r.get("erro"))
	Chars.create(1, "fogo", "Zed", "arcanista")
	r = await Conta.guardar(1, true)
	_ok("nem forçando", not r.get("ok", false) and str(r.get("codigo")) == "nome", r.get("erro"))
	Conta._esquecer()
	r = await Conta.entrar(u, "Mar aberto 11")
	r = await Conta.apagar(1)
	Chars.delete(1)
	r = await Conta.sincronizar()
	var livre: Dictionary = await Conta.nome_livre("Zed")
	Chars.create(1, "fogo", "Zed", "arcanista")
	r = await Conta.guardar(1, true)
	_ok("apagar e criar de novo na mesma vaga", livre.get("livre", false) and r.get("ok", false), r)
	Conta._esquecer()
	for i in 8:
		r = await Conta.entrar(u, "chute numero %d" % i)
	r = await Conta.entrar(u, "Mar aberto 11")
	_ok("oito erros travam", str(r.get("erro", "")).begins_with("Muitas"), r.get("erro"))
	r = await Conta.entrar(u2, "Outra senha 9")
	_ok("a outra conta segue normal", r.get("ok", false), r.get("erro"))
	print("CONTAREDE usuario=" + u2)
	print("CONTAREDE " + ("ok" if _f.is_empty() else "FALHOU " + str(_f)))
	tree.quit(0 if _f.is_empty() else 1)


## Fotos das telas de conta (--teste-conta-telas): grava em user://conta_*.jpg.
static func telas(ts) -> void:
	var tree: SceneTree = ts.get_tree()
	await tree.create_timer(2.0).timeout
	for p in [["menu", ts._show_menu], ["entrar", ts._show_conta_fora], ["codigo", ts._show_codigo.bind("ABCD-EFGH-JKLM-NPQR")], ["levar", ts._show_importar], ["recuperar", ts._show_recuperar], ["rank", ts._show_rank]]:
		p[1].call()
		await tree.create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		ts.get_viewport().get_texture().get_image().save_jpg("user://conta_%s.jpg" % p[0], 0.85)
	print("CONTATELAS ok")
	tree.quit()
