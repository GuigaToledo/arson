extends RefCounted
## Criadouros e plantações que o jogador ergue onde quiser: o kit sai da serraria, é usado da mochila e vira mais um lugar,
## com as próprias vagas. Os da cidade (4 de cada, fora do portão sul) são de todos e não se desmontam.
## Os extras ficam no save: fazenda.extras / plantio.extras = [{"x", "y", ...o mesmo do primeiro}]. Sem class_name: quem usa faz preload.

const Aranhas := preload("res://scripts/game/aranhas.gd")
const Posses := preload("res://scripts/game/posses.gd")
const Livros := preload("res://scripts/game/livros.gd")
const Couro := preload("res://scripts/game/couro.gd")
const KITS := {
	"criadouro": {"id": "kit_fazenda", "nome": "Kit de criadouro", "toras": 12, "couro": 4, "meia": 2.5, "prof": "criacao", "dado": "fazenda"},
	"plantacao": {"id": "kit_plantacao", "nome": "Kit de plantação", "toras": 10, "couro": 2, "meia": 3.5, "prof": "cultivo", "dado": "plantio"},
}


static func tipo_do_kit(id: String) -> String:
	for t: String in KITS:
		if KITS[t].id == id:
			return t
	return ""


## Quantos dá para erguer, além dos da cidade: 1 no começo, mais um a cada 50 níveis, até 5.
static func maximo(pl, tipo: String) -> int:
	return mini(5, 1 + pl.nivel_de(str(KITS[tipo].prof)) / 50)


static func extras(pl, tipo: String) -> Array:
	var d: Dictionary = pl.get(str(KITS[tipo].dado))
	var l = d.get("extras", [])
	return l if l is Array else []


static func toras(pl) -> int:
	var n := 0
	for k: String in Posses.materiais(pl):
		if k.begins_with("tora_"):
			n += Posses.quantos(pl, k)
	return n


static func falta_kit(pl, tipo: String) -> String:
	var k: Dictionary = KITS[tipo]
	if toras(pl) < int(k.toras):
		return "%d toras de qualquer madeira (tem %d)" % [k.toras, toras(pl)]
	if Couro.total(pl) < int(k.couro):
		return "%d couros curtidos de qualquer tipo (tem %d)" % [k.couro, Couro.total(pl)]
	return ""


static func fazer_kit(pl, tipo: String) -> String:
	var por_que := falta_kit(pl, tipo)
	if por_que != "":
		return "Falta: %s." % por_que
	var k: Dictionary = KITS[tipo]
	var minhas: Array = Posses.materiais(pl).filter(func(x): return str(x).begins_with("tora_"))
	minhas.sort_custom(func(a, b): return Loot.preco(a) < Loot.preco(b))  # a madeira mais simples primeiro
	var gasta := Posses.juntar(pl, minhas, int(k.toras))
	gasta.merge(Couro.separar(pl, int(k.couro)))
	if not Posses.trocar(pl, 0, gasta, func(): return pl.add_loot(str(k.id))):
		return "Sem espaço na mochila."
	pl.ganhar_profissao("marcenaria", "Marcenaria", 60)
	pl.save()
	return "Você montou: %s. Use da mochila para escolher o lugar." % k.nome


## Por que não dá para erguer com o centro em `g` ("" = dá). `ilha` responde pelo chão; vale a área toda, com uma folga.
static func recusa(pl, ilha, tipo: String, g: Vector2) -> String:
	var k: Dictionary = KITS[tipo]
	if Posses.quantos(pl, str(k.id)) < 1:
		return "Você não tem o %s" % str(k.nome).to_lower()
	if extras(pl, tipo).size() >= maximo(pl, tipo):
		return "Você já tem %d. O nível %d de %s libera mais um" % [maximo(pl, tipo), maximo(pl, tipo) * 50, "criação" if tipo == "criadouro" else "cultivo"] if maximo(pl, tipo) < 5 else "Você já tem o máximo de 6"
	var m := float(k.meia) + 0.4
	if Rules.gdist(pl.global_position, Iso.to_screen(g)) > 14.0:
		return "Longe demais: chegue mais perto"
	if ilha.CIDADE.grow(2).intersects(Rect2i(Vector2i((g - Vector2(m, m)).floor()), Vector2i(ceili(m * 2.0), ceili(m * 2.0)))):
		return "Dentro da cidade não pode"
	var y := -m
	while y <= m + 0.01:
		var x := -m
		while x <= m + 0.01:
			if not ilha.map.walkable_grid(g + Vector2(x, y)):
				return "O chão precisa ser livre: há água, parede ou pedra"
			x += m / ceilf(m)
		y += m / ceilf(m)
	for grupo in ["oficinas", "rochas", "colmeias", "npcs", "sitios"]:
		for n in ilha.get_tree().get_nodes_in_group(grupo):
			if not (n is Node2D) or (grupo == "rochas" and n.prop != null):
				continue
			var d: Vector2 = (Iso.to_grid(n.global_position) - g).abs()
			var folga: float = m + (float(n.meia) + 0.5 if grupo == "sitios" else 0.8)
			if d.x < folga and d.y < folga:
				return "Muito perto de outra coisa"
	return ""


## Ergue: gasta o kit e guarda o lugar. Devolve o índice (1 em diante).
static func erguer(pl, tipo: String, g: Vector2) -> int:
	var k: Dictionary = KITS[tipo]
	if not Posses.gastar(pl, str(k.id), 1):
		return -1
	var d: Dictionary = pl.get(str(k.dado))
	if not d.get("extras") is Array:
		d["extras"] = []
	var novo := {"x": snappedf(g.x, 0.01), "y": snappedf(g.y, 0.01)}
	d.extras.append(novo)
	if tipo == "criadouro":
		Aranhas._fazenda(pl, d.extras.size())
	else:
		Livros._plantio(pl, d.extras.size())
	pl.save()
	return d.extras.size()


## Desmonta um extra: o que está lá volta para você e o kit também. Devolve a mensagem ("Não..." = ficou de pé).
static func desmontar(pl, tipo: String, lugar: int) -> String:
	var l := extras(pl, tipo)
	if lugar < 1 or lugar > l.size():
		return "Não dá: este é o lugar da cidade."
	var f: Dictionary = l[lugar - 1]
	if tipo == "criadouro":
		Aranhas.colher(pl, lugar)
		if Aranhas.teias_prontas(pl, lugar) > 0:
			return "Não deu: sem espaço na mochila para as teias."
		var livres := 0
		for i: int in Aranhas.lugares(pl):
			if i != lugar:
				livres += maxi(0, Aranhas.vagas(pl) - Aranhas._fazenda(pl, i).aranhas.size())
		if livres < f.aranhas.size():
			return "Não deu: as outras %d aranhas não cabem nos seus outros criadouros. Solte algumas antes." % (f.aranhas.size() - livres)
		if not pl.add_loot(str(KITS[tipo].id)):
			return "Não deu: sem espaço na mochila."
		for a in f.aranhas:
			for i: int in Aranhas.lugares(pl):
				if i != lugar and Aranhas._fazenda(pl, i).aranhas.size() < Aranhas.vagas(pl):
					Aranhas._fazenda(pl, i).aranhas.append(a)
					break
		for c in f.colmeias:
			pl.add_loot("colmeia_%d" % int(c))
	else:
		if not pl.add_loot(str(KITS[tipo].id)):
			return "Não deu: sem espaço na mochila."
		Livros.colher(pl, lugar)
	l.remove_at(lugar - 1)
	pl.save()
	return "Desmontado. O kit voltou para a mochila."
