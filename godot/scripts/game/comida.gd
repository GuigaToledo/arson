extends RefCounted
## Comida e fome. Comer enche a "saciedade" (segundos): enquanto ela dura o personagem está
## alimentado e recupera vida e mana em dobro. Ela esvazia um ponto por segundo.
## Os alimentos são materiais do saque (data/saque.json, campo "comer" = segundos de saciedade).
## Sem class_name: quem usa faz preload.

const MAXIMO := 1200.0
const REGEN := 2.0
## A padaria da Dona Berta: [id, preço em ouro]
const PADARIA := [["biscoito", 18], ["pao", 30], ["queijo", 45], ["torta", 110], ["ensopado", 220]]
## Quanto cada espécie de monstro deixa cair: [alimento, chance]
const SEM_COMIDA := ["esqueleto", "zumbi", "fantasma", "golem", "boneco", "carnical", "necromante", "mago_sombrio", "druida_sombrio", "cultista"]


static func segundos(id: String) -> int:
	return int(Loot.DATA[id].get("comer", 0)) if Loot.DATA.has(id) else 0


static func eh(id: String) -> bool:
	return segundos(id) > 0


## O que o monstro de tipo "tipo" deixa cair: [id, chance] ou vazio.
static func queda(tipo: String, corpo: String, elite: bool) -> Array:
	if SEM_COMIDA.any(func(s): return tipo.begins_with(s)):
		return []
	var m := 1.6 if elite else 1.0
	if tipo == "rato":
		return ["queijo", 0.35 * m]
	if ["quadrupede", "aranha", "cobra", "morcego"].has(corpo):
		return ["carne", 0.3 * m]
	if corpo == "humano":
		return ["pao" if randf() < 0.6 else "biscoito", 0.12 * m]
	return []
