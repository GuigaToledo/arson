class_name Chars
extends RefCounted
## Até 4 personagens por navegador, cada um com o seu arquivo de progresso.

const MAX := 4
const OLD_PATH := "user://arson_jogador.cfg"
## Versão do mundo. Progresso de um mundo anterior recomeça do nível 1 (mapa novo de 14/12/2026).
const MUNDO := 2

## Vaga em uso (1 a 4) e nome do personagem dela.
static var slot := 1
static var nome := ""
## Pasta dos arquivos. Sem conta é user://; com conta, user://contas/<usuário>/.
static var raiz := "user://"


static func path(n := -1) -> String:
	return raiz + "arson_p%d.cfg" % (slot if n < 0 else n)


static func mapa(n := -1) -> String:
	return raiz + "arson_mapa_p%d.bin" % (slot if n < 0 else n)


## Personagem salvo num mundo anterior volta ao nível 1, sem itens nem ouro: ficam o nome e a
## classe. O arquivo antigo é guardado ao lado (.antes_mundo2).
static func ajustar_mundo(n: int) -> void:
	var c := ConfigFile.new()
	if c.load(path(n)) != OK or int(c.get_value("jogador", "mundo", 1)) >= MUNDO:
		return
	var copia := path(n) + ".antes_mundo2"
	if not FileAccess.file_exists(copia):
		DirAccess.copy_absolute(path(n), copia)
	create(n, str(c.get_value("jogador", "classe", "fogo")), str(c.get_value("jogador", "nome", "Personagem %d" % n)), str(c.get_value("jogador", "vocacao", "")))


## O progresso de antes das vagas vira o personagem 1.
static func migrate() -> void:
	_migrar_antigo()
	for n in range(1, MAX + 1):
		ajustar_mundo(n)


static func _migrar_antigo() -> void:
	if FileAccess.file_exists(OLD_PATH) and not FileAccess.file_exists(path(1)):
		DirAccess.copy_absolute(OLD_PATH, path(1))
		DirAccess.remove_absolute(OLD_PATH)


static func info(n: int) -> Dictionary:
	var c := ConfigFile.new()
	if c.load(path(n)) != OK:
		return {"existe": false}
	var cl := str(c.get_value("jogador", "classe", "fogo"))
	return {
		"existe": true,
		"classe": cl if MageClass.valid(cl) else "fogo",
		"vocacao": str(c.get_value("jogador", "vocacao", "")),
		"nome": str(c.get_value("jogador", "nome", "Personagem %d" % n)),
		"nivel": Rules.level_for(int(c.get_value("jogador", "xp", 0))),
		"aparencia": Aparencia.valida(c.get_value("jogador", "aparencia", {})),
	}


static func create(n: int, classe: String, nm: String, vocacao := "", aparencia := {}, na_vila := false) -> void:
	var c := ConfigFile.new()
	if na_vila:      # treinamento na Vila do Cais Velho (game/vila.gd)
		c.set_value("jogador", "cidade", {"vila": {"p": 0}})
	c.set_value("jogador", "aparencia", Aparencia.valida(aparencia))
	if vocacao != "":
		c.set_value("jogador", "vocacao", vocacao)
	c.set_value("jogador", "classe", classe)
	c.set_value("jogador", "nome", nm)
	c.set_value("jogador", "xp", 0)
	c.set_value("jogador", "mundo", MUNDO)
	c.save(path(n))
	_apagar_mapa(n)


## O Mago antigo escolhe a classe: ficam nível, itens e ouro. Os níveis que ele já tinha em cada elemento são
## gravados como estavam (os da outra classe ficam guardados, sem uso). O arquivo anterior fica ao lado.
static func escolher_vocacao(n: int, vocacao: String) -> bool:
	var c := ConfigFile.new()
	if not Pilares.VOCACOES.has(vocacao) or c.load(path(n)) != OK:
		return false
	var copia := path(n) + ".antes_classes"
	if not FileAccess.file_exists(copia) and DirAccess.copy_absolute(path(n), copia) != OK:
		return false
	var antiga := str(c.get_value("jogador", "classe", "fogo"))
	var par := Spellbook.elements_of(antiga)
	var sk = c.get_value("jogador", "habilidades", {})
	var nivel_de := func(k: String) -> int: return int(sk[k][0]) if sk is Dictionary and sk.get(k) is Array and not sk[k].is_empty() else 0
	var mg: int = maxi(1, maxi(nivel_de.call("magia"), maxi(nivel_de.call("luz"), maxi(nivel_de.call(par[0]), 30 + int(nivel_de.call(par[1])) if int(nivel_de.call(par[1])) > 0 else 0))))
	var ne = c.get_value("jogador", "niveis_el", {})
	var niveis: Dictionary = ne.duplicate(true) if ne is Dictionary else {}
	for pid in Pilares.PILARES:
		var base := str(Pilares.PILARES[pid].base)
		if not niveis.has(base):
			niveis[base] = [mg if base == par[0] or base == par[1] or base == "luz" else 1, 0.0]
		var evo := str(Pilares.PILARES[pid].evolucao)
		if evo != "" and not niveis.has(evo) and int(niveis[base][0]) >= Pilares.DESPERTA_EVOLUCAO:
			niveis[evo] = [maxi(1, mg - 30) if par.has(evo) else 1, 0.0]
	c.set_value("jogador", "niveis_el", niveis)
	c.set_value("jogador", "vocacao", vocacao)
	c.set_value("jogador", "classe", str(Pilares.VOCACOES[vocacao].kit))
	return c.save(path(n)) == OK


static func delete(n: int) -> void:
	if FileAccess.file_exists(path(n)):
		DirAccess.remove_absolute(path(n))
	_apagar_mapa(n)


static func _apagar_mapa(n: int) -> void:
	var m := mapa(n)
	if FileAccess.file_exists(m):
		DirAccess.remove_absolute(m)


## Escolhe a vaga para jogar.
static func use(n: int) -> void:
	slot = n
	nome = str(info(n).get("nome", ""))


## Equipamento vestido salvo do personagem da vaga ({espaço: id}); vazio se ainda não salvou.
static func equip_ids(n: int) -> Dictionary:
	var c := ConfigFile.new()
	if c.load(path(n)) != OK:
		return {}
	var eq = c.get_value("jogador", "equip", {})
	return eq if eq is Dictionary else {}
