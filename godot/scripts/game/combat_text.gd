class_name CombatText
extends RefCounted
## Números de dano, cura e experiência que sobem sobre os personagens.
## Ficam numa lista; o HUD desenha (assim não escurecem com a luz da cena).

static var items: Array = []


## Intervalo entre mensagens do mesmo lugar: aparecem em cascata, uma depois da outra.
const CASCATA := 0.22


static func add(world_pos: Vector2, text: String, color: Color, big := false) -> void:
	# quem já está subindo (ou esperando a vez) perto daqui: a nova entra depois dele
	# dano e cura (números) podem se sobrepor; as demais mensagens (itens, XP, avisos) não
	var numero := _eh_numero(text)
	var espera := 0.0
	if not numero:
		for it in items:
			if not it.num and absf(it.p.x - world_pos.x) < 90.0 and absf(it.p.y - world_pos.y) < 110.0:
				espera = maxf(espera, -float(it.t) + CASCATA if float(it.t) < CASCATA else 0.0)
	items.append({"p": world_pos + Vector2(randf_range(-3, 3), 0), "text": text, "c": color, "t": -minf(espera, 2.5), "big": big, "num": numero})
	if items.size() > 80:
		items.remove_at(0)


static var _re_numero: RegEx


## "123", "123!", "123 (resiste)", "escudo -123" e "+123" (dano, cura e escudo).
static func _eh_numero(t: String) -> bool:
	if _re_numero == null:
		_re_numero = RegEx.create_from_string("^(escudo )?[+-]?[0-9]+!?( [(]resiste[)])?$")
	return _re_numero.search(t) != null


static func step(delta: float) -> void:
	for i in range(items.size() - 1, -1, -1):
		items[i].t += delta
		if items[i].t > (1.6 if items[i].big else 1.0):
			items.remove_at(i)
