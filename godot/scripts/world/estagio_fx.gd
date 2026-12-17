class_name EstagioFx
extends RefCounted
## Estágio visual da magia (1 a 5) pelo nível do elemento.
## Fusões usam o menor nível entre os dois elementos.

const NOMES := ["", "Fraco", "Médio", "Forte", "Absurdo", "Lendário"]


static func estagio(nivel: int) -> int:
	var n := maxi(0, nivel)
	if n >= 1000:
		return 5
	if n >= 500:
		return 4
	if n >= 250:
		return 3
	if n >= 100:
		return 2
	return 1


static func nome(indice: int) -> String:
	if indice < 0 or indice >= NOMES.size():
		return ""
	return NOMES[indice]


static func nome_nivel(nivel: int) -> String:
	return nome(estagio(nivel))


static func estagio_fusao(nivel_a: int, nivel_b: int) -> int:
	return estagio(mini(maxi(0, nivel_a), maxi(0, nivel_b)))
