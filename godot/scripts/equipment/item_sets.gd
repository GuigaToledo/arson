class_name ItemSets
## Conjuntos de equipamento. Cada peça é um item com id "base#set.conjunto" (usa o desenho do
## item base). Com 2 peças vestidas vem um bônus de atributos; com as 4, uma magia (ou a
## esquiva) passa a funcionar de outro jeito. Caem de chefes, acampamentos e elites e
## aparecem nas recompensas de missões.

const LISTA := {
	"andarilho": {"nome": "Andarilho dos Ventos", "nivel": 10, "cor": Color(0.55, 0.95, 0.75),
		"pecas": [["capuz_aprendiz", "Capuz"], ["peitoral_couro", "Peitoral"], ["botas_couro", "Botas"], ["capa_viagem", "Capa"]],
		"atributos": {"vida": 20, "defesa": 2, "velocidade": 2}, "dois": {"velocidade": 6},
		"quatro": "A esquiva recarrega na metade do tempo e solta uma explosão do seu elemento no ponto de partida."},
	"arcanista": {"nome": "Arcanista", "nivel": 15, "cor": Color(0.55, 0.7, 1.0),
		"pecas": [["chapeu_feiticeiro", "Chapéu"], ["manto_estudioso", "Manto"], ["luvas_couro", "Luvas"], ["capa_estelar", "Capa"]],
		"atributos": {"mana": 35, "magia": 3, "defesa": 1}, "dois": {"magia": 3},
		"quatro": "Magias de alvo único ricocheteiam em até dois inimigos próximos, com metade do dano."},
	"guardiao": {"nome": "Guardião", "nivel": 20, "cor": Color(1.0, 0.85, 0.45),
		"pecas": [["elmo_ferro", "Elmo"], ["ombreiras_ferro", "Ombreiras"], ["calca_tecido", "Grevas"], ["botas_ligeiras", "Botas"]],
		"atributos": {"vida": 55, "defesa": 6, "magia": 1}, "dois": {"vida": 90, "defesa": 5},
		"quatro": "Erguer o escudo solta uma onda que fere e controla os inimigos em volta."},
	"cataclismo": {"nome": "Cataclismo", "nivel": 30, "cor": Color(1.0, 0.45, 0.3),
		"pecas": [["diadema_arcano", "Diadema"], ["manto_mistico", "Manto"], ["ombreiras_pedra", "Ombreiras"], ["saia_lobo_infernal", "Saia"]],
		"atributos": {"mana": 40, "magia": 5, "vida": 35, "defesa": 3}, "dois": {"magia": 4},
		"quatro": "Magias em área ecoam: explodem de novo um instante depois, com metade do dano."},
}
const Curva := preload("res://scripts/equipment/item_curva.gd")
## Quantas peças fazem o conjunto completo.
const COMPLETO := 4


static func dados(k: String) -> Dictionary:
	return Ajustes.sobre("conjuntos", k, LISTA[k])


static func peca_id(chave: String, i: int) -> String:
	return "%s#set.%s" % [LISTA[chave].pecas[i][0], chave]


## Conjunto de um id ("" se não é peça de conjunto).
static func de(id: String) -> String:
	if not id.contains("#set."):
		return ""
	var k := id.get_slice("#set.", 1)
	return k if LISTA.has(k) else ""


static func montar(base: EquipmentItem, id: String) -> EquipmentItem:
	var k := de(id)
	if base == null or k == "":
		return null
	var c: Dictionary = dados(k)
	var nome := ""
	for p in c.pecas:
		if str(p[0]) == String(base.id):
			nome = "%s do %s" % [p[1], c.nome] if k != "andarilho" else "%s do Andarilho" % p[1]
	if nome == "":
		return null
	var it: EquipmentItem = base.duplicate()
	it.id = StringName(id)
	it.display_name = nome
	it.level_req = int(c.nivel)
	if not base.stats.is_empty():
		it.stats = Curva.atributos(base.slot, int(c.nivel) + Curva.EXTRA_CHEFE, Curva.elementos_de(base.stats))
	it.placeholder_accent = c.cor
	it.detalhes = "Conjunto %s" % c.nome
	return it


## Quantas peças de cada conjunto estão vestidas: {conjunto: n}.
static func contar(eq: EquipmentComponent) -> Dictionary:
	var out := {}
	if eq == null:
		return out
	for it: EquipmentItem in eq.all().values():
		var k := de(String(it.id))
		if k != "":
			out[k] = int(out.get(k, 0)) + 1
	return out


## Atributos extras dos conjuntos com 2 ou mais peças.
static func bonus(eq: EquipmentComponent) -> Dictionary:
	var out := {}
	var n := contar(eq)
	for k in n:
		if int(n[k]) >= 2:
			var dois: Dictionary = dados(k).dois
			for a in dois:
				out[a] = out.get(a, 0) + dois[a]
	return out


static func texto(id: String, eq: EquipmentComponent) -> String:
	var k := de(id)
	if k == "":
		return ""
	var c: Dictionary = dados(k)
	var n := int(contar(eq).get(k, 0))
	var partes := PackedStringArray()
	for a in c.dois:
		partes.append("+%d %s" % [int(c.dois[a]), "magias" if a == "magia" else a])
	return "Conjunto %s (%d/%d vestidas)\n%s2 peças: %s\n%s4 peças: %s" % [c.nome, n, COMPLETO,
		"✔ " if n >= 2 else "", ", ".join(partes), "✔ " if n >= COMPLETO else "", c.quatro]


## Uma peça que o jogador ainda não tem, de um conjunto que o nível dele já alcança ("" = nenhuma).
static func sortear(p: Player, folga := 5) -> String:
	var pool := []
	for k in LISTA:
		if int(dados(k).nivel) > p.level + folga:
			continue
		for i in LISTA[k].pecas.size():
			var id := peca_id(k, i)
			if not p.bag.has(id):
				pool.append(id)
	return "" if pool.is_empty() else str(pool[randi() % pool.size()])
