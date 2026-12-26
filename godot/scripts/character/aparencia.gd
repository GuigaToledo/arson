class_name Aparencia
extends RefCounted
## Raça, pele, cabelo, barba e olhos do personagem (dados em data/aparencia.json). O corpo é o mesmo para todas as raças:
## as armaduras servem sem mudar de tamanho. Fica guardada no arquivo do personagem ("jogador"/"aparencia") e vai pela rede
## como um código curto.

const CAMPOS := ["raca", "pele", "cabelo", "cor_cabelo", "barba", "olhos", "elmo"]
## Peças que o jogador pode esconder uma a uma (o elmo tem campo próprio, "elmo"); ficam em "ocultas", um bit por espaço.
const OCULTAVEIS := [EquipSlot.Slot.HEAD, EquipSlot.Slot.CHEST, EquipSlot.Slot.SHOULDERS, EquipSlot.Slot.HANDS, EquipSlot.Slot.LEGS, EquipSlot.Slot.FEET,
	EquipSlot.Slot.CAPE, EquipSlot.Slot.MAIN_HAND, EquipSlot.Slot.OFF_HAND, EquipSlot.Slot.BACKPACK]
static var _d := {}


## Esta peça está escondida? Os atributos dela continuam valendo.
static func escondida(a: Dictionary, slot: int) -> bool:
	if slot == EquipSlot.Slot.HEAD:
		return str(a.get("elmo", "")) == "esconder"
	return slot >= 0 and (int(a.get("ocultas", 0)) >> slot) & 1 == 1


## A aparência com esta peça mostrada ou escondida.
static func esconder(a: Dictionary, slot: int, sim: bool) -> Dictionary:
	var out := valida(a)
	if slot == EquipSlot.Slot.HEAD:
		out.elmo = "esconder" if sim else "mostrar"
	elif slot in OCULTAVEIS:
		out.ocultas = (int(out.ocultas) | (1 << slot)) if sim else (int(out.ocultas) & ~(1 << slot))
	return out


static func dados() -> Dictionary:
	if _d.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/aparencia.json"))
		_d = j if j is Dictionary else {}
	return _d


## Igual ao corpo de sempre: quem já tinha personagem não muda de cara.
static func padrao() -> Dictionary:
	return {"raca": "humano", "pele": "parda", "cabelo": "nenhum", "cor_cabelo": "castanho", "barba": "nenhuma", "olhos": "castanho", "elmo": "mostrar", "ocultas": 0}


## Opções de um campo, na ordem da tela: [{"id", "nome", "cor"?, "desc"?}]. A pele depende da raça.
static func opcoes(campo: String, raca := "humano") -> Array:
	var d := dados()
	match campo:
		"raca": return d.racas
		"cabelo": return d.cabelos
		"barba": return d.barbas
		"elmo": return d.elmos
		"cor_cabelo": return _cores(d.cores_cabelo, d.cores_cabelo.keys())
		"olhos": return _cores(d.olhos, d.olhos.keys())
		"pele":
			for r in d.racas:
				if r.id == raca:
					return _cores(d.peles, r.peles)
	return []


static func _cores(tabela: Dictionary, ids: Array) -> Array:
	return ids.map(func(k): return {"id": str(k), "nome": str({"ambar": "Âmbar", "palida": "Pálida", "carvao": "Carvão"}.get(str(k), str(k).capitalize())), "cor": Color(str(tabela[k]))})


## Troca o que for desconhecido pelo padrão (arquivo antigo, dado da rede).
static func valida(a) -> Dictionary:
	var out := padrao()
	if not a is Dictionary:
		return out
	for campo in CAMPOS:
		var lista := opcoes(campo, str(out.raca))
		var quer := str(a.get(campo, out[campo]))
		if lista.any(func(o): return str(o.id) == quer):
			out[campo] = quer
		elif not lista.any(func(o): return str(o.id) == str(out[campo])):
			out[campo] = str(lista[0].id)
	var bits := int(a.get("ocultas", 0)) if (a.get("ocultas", 0) is int or a.get("ocultas", 0) is float) else 0
	for s: int in OCULTAVEIS:
		if s != EquipSlot.Slot.HEAD:
			out.ocultas = int(out.ocultas) | (bits & (1 << s))
	return out


## Código curto para a rede (a posição de cada escolha na sua lista) e a volta.
static func codigo(a: Dictionary) -> String:
	var v := valida(a)
	return ".".join(CAMPOS.map(func(c): return str(opcoes(c, str(v.raca)).map(func(o): return str(o.id)).find(str(v[c]))))) + "." + str(int(v.ocultas))


static func ler(cod: String) -> Dictionary:
	var p := cod.split(".")
	var out := {}
	for i in mini(p.size(), CAMPOS.size()):
		var lista := opcoes(CAMPOS[i], str(out.get("raca", "humano")))
		var n := int(p[i]) if p[i].is_valid_int() else -1
		if n >= 0 and n < lista.size():
			out[CAMPOS[i]] = str(lista[n].id)
	if p.size() > CAMPOS.size() and p[CAMPOS.size()].is_valid_int():
		out["ocultas"] = int(p[CAMPOS.size()])
	return valida(out)


## Veste a aparência num personagem já montado.
static func aplicar(visual: CharacterVisual, a: Dictionary) -> void:
	if visual == null or visual.so_corpo or visual.body_item == null:
		return
	if visual.aparencia == null:
		if valida(a) == padrao():
			return      # o corpo de sempre: nada a desenhar por cima
		visual.aparencia = load("res://scripts/character/aparencia_camada.gd").new(visual)
	visual.aparencia.vestir(a)
	visual._ajustar_escudo()      # troca o corpo se a raça tem um próprio
	visual.refazer()
