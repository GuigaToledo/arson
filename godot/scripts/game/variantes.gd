class_name Variantes
## Variantes de magia: a partir da melhoria 3, cada magia de ataque ou escudo pode ser
## usada de um jeito diferente. "" é a versão normal. Cada variante multiplica os números
## da magia; "dupla", "tripla" e "explosivo" ainda mudam o que ela faz.

const MELHORIA := 3
const POR_TIPO := {
	"single": ["dupla", "concentrada"],
	"cc": ["ampla", "pesada"],
	"cone": ["aberta", "focada"],
	"line": ["longa", "focada"],
	"area": ["tripla", "colossal"],
	"shield": ["reforcado", "explosivo"],
}
const LISTA := {
	"dupla": {"nome": "Dupla", "texto": "Atinge também um segundo inimigo próximo; cada um leva 75% do dano.", "dano": 0.75, "mana": 1.15},
	"concentrada": {"nome": "Concentrada", "texto": "+60% de dano, mas recarrega mais devagar e gasta mais mana.", "dano": 1.6, "cd": 1.8, "mana": 1.3},
	"ampla": {"nome": "Ampla", "texto": "Área 50% maior com 20% menos dano.", "raio": 1.5, "dano": 0.8},
	"pesada": {"nome": "Pesada", "texto": "Área menor, com 70% mais dano.", "raio": 0.7, "dano": 1.7},
	"aberta": {"nome": "Aberta", "texto": "Cone mais largo e longo, com 15% menos dano.", "alcance": 1.25, "angulo": 1.4, "dano": 0.85},
	"longa": {"nome": "Longa", "texto": "Linha 35% mais comprida, com 15% menos dano.", "alcance": 1.35, "dano": 0.85},
	"focada": {"nome": "Focada", "texto": "Mais curta e estreita, com 45% mais dano.", "alcance": 0.8, "angulo": 0.65, "dano": 1.45},
	"tripla": {"nome": "Tripla", "texto": "Três explosões menores lado a lado; cada uma com 55% do dano.", "raio": 0.65, "dano": 0.55, "mana": 1.15},
	"colossal": {"nome": "Colossal", "texto": "Uma só, 45% maior e com +25% de dano; custa mais mana e recarga.", "raio": 1.45, "dano": 1.25, "mana": 1.4, "cd": 1.5},
	"reforcado": {"nome": "Reforçado", "texto": "O escudo aguenta 70% da sua vida (em vez de 50%) e custa mais mana.", "mana": 1.5},
	"explosivo": {"nome": "Explosivo", "texto": "Quando quebra, o escudo explode e fere os inimigos em volta.", "mana": 1.2},
}


static func opcoes(tipo: String) -> Array:
	return POR_TIPO.get(tipo, [])


## A magia com os números da variante (cópia). Variante que não serve para o tipo é ignorada.
static func aplicar(s: Dictionary, v: String) -> Dictionary:
	if v == "" or s.is_empty() or not opcoes(str(s.get("type", ""))).has(v):
		return s
	var d: Dictionary = dados(v)
	var r := s.duplicate()
	r["var"] = v
	r["mana"] = int(round(float(s.mana) * float(d.get("mana", 1.0))))
	r["cd"] = float(s.cd) * float(d.get("cd", 1.0))
	if s.has("radius"):
		r["radius"] = float(s.radius) * float(d.get("raio", 1.0))
	# em cone e linha "range" é o tamanho do golpe; nas outras é a distância de mira
	if s.type == "cone" or s.type == "line":
		r["range"] = float(s.range) * float(d.get("alcance", 1.0))
	if s.has("ang"):
		r["ang"] = float(s.ang) * float(d.get("angulo", 1.0))
	return r


static func dados(v: String) -> Dictionary:
	return Ajustes.sobre("variantes", v, LISTA[v]) if LISTA.has(v) else {}


static func dano(v: String) -> float:
	return float(dados(v).get("dano", 1.0))
