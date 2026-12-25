extends RefCounted
## O que a ilha precisa montar para a Vila do Cais Velho: oficinas, moradores e a chegada de quem está no treinamento.
## Os lugares vêm de data/cidade.json, chave "vila" (ferramentas/vila_inicial.py). Sem class_name: use load().

const Vila := preload("res://scripts/game/vila.gd")
const LIVRE := Vector2(-1, -1)


static func oficinas(isl) -> void:
	if not Vila.existe():
		return
	var Of = load("res://scripts/world/oficina.gd")
	var p: Dictionary = isl.predios
	if p.has("vila_ferraria"):
		Of.montar(isl, p["vila_ferraria"])
	for x: Array in [["vila_joalheiro", "joalheria", "mov_joalheria", 0], ["vila_escola", "livraria", "mov_prensa", 0], ["vila_escola", "uniao", "mov_mesa_trabalho", 4],
			["vila_tecelagem", "tear", "mov_tear", 0], ["vila_tecelagem", "corte", "mov_corte", 1], ["vila_tecelagem", "curtume", "mov_curtume", 2], ["vila_serraria", "marcenaria", "mov_serra", 0]]:
		if p.has(x[0]):
			Of.bancada(isl, p[x[0]], false, x[1], x[2], LIVRE, x[3])
	# as mesmas aranhas e plantas do primeiro criadouro e da primeira plantação da cidade
	Of.sitio_em(isl, "criadouro", 0, Vila.ponto("criadouro"))
	Of.sitio_em(isl, "plantacao", 0, Vila.ponto("plantacao"))


static func gente(isl) -> void:
	for g: Dictionary in Vila.dados().get("gente", []):
		var pts: Array = CityData.pontos(g.rota) if g.has("rota") else [CityData.v(g.pos) if g.has("pos") else isl._spot(str(g.casa))]
		isl._morador(str(g.nome), str(g.modelo), pts, not g.has("rota"))
		var n: Npc = isl.entities.get_child(isl.entities.get_child_count() - 1)
		if str(g.nome).begins_with("Mestre Tomé"):
			n.set_meta("vila", "chefe")
		elif str(g.nome).begins_with("Raul"):
			n.set_meta("vila", "barco")
		else:
			continue
		n.role = "morador"
		n.add_to_group("npcs")


## Personagem em treinamento nasce (e volta, se cair) na vila.
static func chegar(isl) -> void:
	var pl = isl.player
	if not Vila.ativa(pl):
		return
	pl.spawn_pos = Iso.to_screen(Vila.ponto("chegada"))
	if not Vila.na_ilha(Iso.to_grid(pl.global_position)):
		pl.global_position = pl.spawn_pos
