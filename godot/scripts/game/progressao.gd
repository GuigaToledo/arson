extends RefCounted
## Progressão das magias pelo nível do PERSONAGEM (aprovada em 23/12/2026; tabela em docs/classes-plano.md).
## Todos começam com um ataque e uma cura; uma magia nova a cada 4 níveis até o 120; depois duas melhoram juntas a
## cada 2 níveis até todas chegarem ao 5 (nível 248); do 250 (promoção) ao 400 vêm as primordiais, já completas.
## O nível mágico não libera nada: só aumenta dano e cura. Sem class_name: quem usa faz preload.

const MAX := 5
## Chamado do Abismo (Necromancer): uma magia de 12 níveis: o Ceifador, o grupo dele crescendo, duas vagas de chefe e o Rei (game/necromante.gd).
const CHAMADO := "necro:chamado"
const NIVEIS_CHAMADO := [10, 30, 50, 70, 90, 110, 130, 150, 170, 190, 210, 230]
const NIVEL_PRIMORDIAL := 250
const NUNCA := 9999
## Ordem em que as magias abrem (e melhoram).
const ORDEM := {
	"arcanista": ["fogo:1", "luz:1", "vento:1", "fogo:3", "fogo:4", "vento:2", "luz:3", "fogo:2", "vento:4", "fogo:6", "luz:4",
		"raio:1", "vento:3", "lava:1", "raio:2", "vento:6", "luz:2", "lava:2", "raio:4", "lava:3", "lava:4", "luz:5", "raio:3",
		"raio:6", "lava:6", "luz:6", "fus:7@fogo", "fus:7@vento", "luz:7", "fus:8@fogo", "fus:8@vento", "luz:8"],
	"druida": ["agua:1", "luz:1", "natureza:1", "natureza:3", "agua:4", "natureza:2", "luz:3", "agua:2", "natureza:4", "agua:6", "luz:4",
		"gelo:1", "agua:3", "terra:1", "gelo:2", "natureza:6", "luz:2", "terra:2", "gelo:4", "terra:3", "terra:4", "luz:5", "gelo:3",
		"gelo:6", "terra:6", "luz:6", "fus:7@agua", "fus:7@natureza", "luz:7", "fus:8@agua", "fus:8@natureza", "luz:8"],
	"necromancer": ["necro:osso", "necro:gole", "necro:mortos", "necro:armadura", "necro:espinhos", "necro:garras", "necro:sangria", "necro:medo",
		"necro:lanca", "necro:magos", "necro:transfusao", "necro:corvos", "necro:casulo", "necro:praga", "necro:correntes", "necro:cranios",
		"necro:pacto", "necro:cegueira", "necro:costelas", "necro:manto", "necro:hemorragia", "necro:marca", "necro:muralha", "necro:mare", "necro:olho", "necro:fome",
		"necro:podridao", "necro:cemiterio", "necro:banquete", "necro:ceifa", "necro:procissao", "necro:noite", CHAMADO],
}
## Magias que abrem e melhoram junto com outra (26/12/2026: a tabela do Necromancer já estava cheia).
const JUNTO := {"necro:escudo": "necro:casulo", "necro:provocar": "necro:espinhos"}
const NIVEL_MONTARIA := 50
const NIVEIS_PRIM := [250, 264, 277, 291, 305, 318, 332, 345, 359, 373, 386, 400]
## O Druida tem uma a mais (24/12/2026): a coruja abre com as montarias das outras classes, no 359, e a Fenda vem logo depois.
const NIVEIS_PRIM_DRUIDA := [250, 264, 277, 291, 305, 318, 332, 345, 359, 366, 373, 386, 400]
const PRIMS := {
	"arcanista": ["prim:ruina", "prim:colapso", "prim:refracao", "prim:ruptura", "prim:caos", "prim:morte", "prim:aceleracao",
		"prim:silencio", "prim:voar", "prim:renasc", "prim:lanca", "prim:cata"],
	"druida": ["prim:eco", "prim:singularidade", "prim:refracao", "prim:transposicao", "prim:materia", "prim:morte", "prim:genese",
		"prim:silencio", "prim:coruja", "prim:fenda", "prim:escudo", "prim:renasc", "prim:cata"],
	"necromancer": ["prim:ascensao", "prim:dizimo", "prim:lua", "prim:exercito", "prim:avatar", "prim:coracao", "prim:eclipse",
		"prim:julgamento", "prim:dragao", "prim:fusao", "prim:trono", "prim:cata"],
}
## Invocações de elemento (24/12/2026: voltaram do Necromancer para os braços de cada classe). Abrem já completas.
const INVOCACOES := {
	"arcanista": {"fogo:5": 30, "vento:5": 60, "lava:5": 90, "raio:5": 120, "fus:5@fogo": 170, "fus:5@vento": 210},
	"druida": {"natureza:5": 30, "agua:5": 60, "terra:5": 90, "gelo:5": 120, "fus:5@natureza": 170, "fus:5@agua": 210},
}


## "fus:7" e "fus:7@terra" viram a forma da tabela ("fus:7@natureza").
static func _chave(id: String, kit: String) -> String:
	if not id.begins_with("fus:"):
		return id
	var pilar := id.get_slice("@", 1) if id.contains("@") else kit
	return "%s@%s" % [id.get_slice("@", 0), "natureza" if pilar == "terra" else pilar]


## Nível do personagem em que a magia chega ao nível `n` (1 = abre). NUNCA se não é desta classe.
## Sem classe (Mago antigo e modos de teste) vale a tabela em que ela aparece mais cedo.
static func nivel(id: String, vocacao: String, kit := "", n := 1) -> int:
	if not ORDEM.has(vocacao):
		var menor := NUNCA
		for v: String in ORDEM:
			menor = mini(menor, nivel(id, v, kit, n))
		return menor
	if id == CHAMADO:
		return int(NIVEIS_CHAMADO[clampi(n, 1, 12) - 1]) if vocacao == "necromancer" else NUNCA
	if id == "prim:cata":
		return 400
	if id.begins_with("mont:"):
		return NIVEL_MONTARIA if str(Pilares.MONTARIAS.get(vocacao, "")) == id else NUNCA
	if id.begins_with("prim:"):
		var k: int = (PRIMS[vocacao] as Array).find(id)
		return int((NIVEIS_PRIM_DRUIDA if vocacao == "druida" else NIVEIS_PRIM)[k]) if k >= 0 else NUNCA
	if INVOCACOES.get(vocacao, {}).has(_chave(id, kit)):
		return int(INVOCACOES[vocacao][_chave(id, kit)])
	var p: int = (ORDEM[vocacao] as Array).find(_chave(JUNTO.get(id, id), kit))
	if p < 0:
		return NUNCA
	if n <= 1:
		return maxi(1, 4 * (p - 1))
	return 122 + 32 * (n - 2) + 2 * (p / 2)


## Até que nível a magia vai.
static func maximo(id: String) -> int:
	return NIVEIS_CHAMADO.size() if id == CHAMADO else MAX


## Nível da magia (0 = fechada) para um personagem deste nível.
static func grau(id: String, vocacao: String, kit: String, nivel_pl: int) -> int:
	if nivel_pl < nivel(id, vocacao, kit):
		return 0
	if id.begins_with("prim:") or id.begins_with("mont:") or id.get_slice("@", 0).ends_with(":5") and not id.begins_with("luz"):
		return MAX
	var g := 1
	while g < maximo(id) and nivel_pl >= nivel(id, vocacao, kit, g + 1):
		g += 1
	return g


## O que muda ao passar do nível `de` para o `ate`: [{id, grau}], na ordem.
static func novidades(vocacao: String, de: int, ate: int) -> Array:
	var out := []
	for id: String in da_classe(vocacao):
		var g := grau(id, vocacao, "", ate)
		if g > grau(id, vocacao, "", de):
			out.append({"id": id, "grau": g})
	return out


## Magias da classe que cabem na barra, na ordem em que abrem.
static func da_classe(vocacao: String) -> Array:
	return ORDEM.get(vocacao, []) + (JUNTO.keys() if vocacao == "necromancer" else []) + INVOCACOES.get(vocacao, {}).keys() + ([Pilares.MONTARIAS[vocacao]] if Pilares.MONTARIAS.has(vocacao) else []) + PRIMS.get(vocacao, [])


## Próximo nível em que esta magia melhora (0 se já está completa).
static func proximo(id: String, vocacao: String, kit: String, nivel_pl: int) -> int:
	var g := grau(id, vocacao, kit, nivel_pl)
	return 0 if g >= maximo(id) else nivel(id, vocacao, kit, g + 1)
