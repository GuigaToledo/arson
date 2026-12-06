class_name Ajustes
## Números que o editor do jogo pode mudar (data/ajustes.json). Só guarda o que foi alterado:
## o que não está no arquivo continua com o valor escrito no código.

static var arquivo := "res://data/ajustes.json"
static var _d := {}
static var _lido := false

## Valores de fábrica das regras gerais.
const GERAL := {"xp": 1.0, "ouro": 1.0, "vida_monstros": 1.0, "dano_monstros": 1.0, "respawn": 1.0, "monstros_no_mapa": 1.0,
	"chance_elite": 0.07, "elite_vida": 2.6, "elite_dano": 1.45, "elite_xp": 3.0, "drop_equip_comum": 0.1, "drop_equip_elite": 0.25,
	"conjunto_chefe": 0.35, "conjunto_bau": 0.3, "conjunto_elite": 0.04, "preco_pocao": 20.0, "perda_morte": 0.08,
	"mult_vida_ilha": 5.0, "mult_vida_ilha_elite": 20.0, "mult_vida_ilha_chefe": 200.0, "cc_recarga": 10.0}
## Valores de fábrica de cada classe de personagem.
const CLASSE := {"vida_base": 100.0, "vida_nivel": 10.0, "mana_base": 100.0, "mana_nivel": 15.0, "dano": 1.0, "cura": 1.0,
	"defesa": 1.0, "velocidade": 1.0, "mana_seg": 4.0, "vida_seg": 1.0}


static func tudo() -> Dictionary:
	if not _lido:
		_lido = true
		var j = JSON.parse_string(FileAccess.get_file_as_string(arquivo))
		_d = j if j is Dictionary else {}
	return _d


## O editor troca os dados em memória (para as telas mostrarem o que está sendo editado).
static func usar(dados: Dictionary) -> void:
	_d = dados
	_lido = true


static func secao(nome: String) -> Dictionary:
	var s = tudo().get(nome, {})
	return s if s is Dictionary else {}


static func geral(chave: String) -> float:
	return float(secao("geral").get(chave, GERAL[chave]))


static func classe(nome: String, chave: String) -> float:
	var c = secao("classes").get(nome, {})
	return float(c.get(chave, CLASSE[chave])) if c is Dictionary else float(CLASSE[chave])


## Cópia de "base" com o que foi alterado em ajustes[secao][chave].
static func sobre(nome: String, chave: String, base: Dictionary) -> Dictionary:
	var o = secao(nome).get(chave)
	if not o is Dictionary or o.is_empty():
		return base
	var r := base.duplicate(true)
	for k in o:
		r[k] = o[k]
	return r
