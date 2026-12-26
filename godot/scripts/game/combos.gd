class_name Combos
## Combos: uma magia (ou a esquiva) prepara a próxima. Vale por alguns segundos e é gasto
## na primeira magia do tipo certo.

const JANELA := 6.0
## Quem prepara -> {alvo: tipos beneficiados, nome, dano: multiplicador, raio: multiplicador, texto}
const LISTA := {
	"shield": {"alvo": ["single", "chain"], "nome": "Descarga do Escudo", "dano": 2.0, "raio": 1.0,
		"texto": "o próximo alvo único causa o dobro de dano"},
	"armadura": {"alvo": ["single", "chain"], "nome": "Descarga da Armadura", "dano": 2.0, "raio": 1.0,
		"texto": "o próximo alvo único causa o dobro de dano"},
	"cc": {"alvo": ["cone", "line"], "nome": "Caminho Aberto", "dano": 1.5, "raio": 1.0,
		"texto": "o próximo cone ou linha causa +50% de dano"},
	"cone": {"alvo": ["area"], "nome": "Cataclismo", "dano": 1.25, "raio": 1.3,
		"texto": "a próxima área fica 30% maior e causa +25% de dano"},
	"line": {"alvo": ["area"], "nome": "Cataclismo", "dano": 1.25, "raio": 1.3,
		"texto": "a próxima área fica 30% maior e causa +25% de dano"},
	"esquiva": {"alvo": ["single", "chain"], "nome": "Contra-ataque", "dano": 1.4, "raio": 1.0,
		"texto": "o próximo alvo único causa +40% de dano"},
}


static func dados(origem: String) -> Dictionary:
	return Ajustes.sobre("combos", origem, LISTA[origem])


## Frase do grimório para uma magia do tipo dado ("" = não prepara nada).
static func descricao(tipo: String) -> String:
	if not LISTA.has(tipo):
		return ""
	return "Combo %s: depois desta, %s." % [LISTA[tipo].nome, LISTA[tipo].texto]
