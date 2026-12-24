class_name CombatText
extends RefCounted
## Números de dano, cura e experiência que sobem sobre os personagens.
## Ficam numa lista; o HUD desenha (assim não escurecem com a luz da cena).

static var items: Array = []


## Intervalo entre mensagens do mesmo lugar: aparecem em cascata, uma depois da outra.
const CASCATA := 0.22
## Tempo em que os golpes no mesmo lugar somam num número só, e o tamanho desse "lugar".
const JANELA := 1.0
const JUNTA_X := 70.0
const JUNTA_Y := 60.0
## Avisos que se repetem a cada golpe: um por lugar a cada segundo basta.
const REPETIVEIS := ["esquivou!", "errou", "imune"]


## `grupo` junta golpes de cores diferentes no mesmo total (o dano nos monstros: normal, crítico
## e resistido). Sem grupo, só soma com números da mesma cor.
static func add(world_pos: Vector2, text: String, color: Color, big := false, grupo := "") -> void:
	if RemotePlayer.leve:
		return  # servidor sem tela
	var m := _numero(text)
	if m != null and not big:
		_somar(world_pos, m, color, grupo if grupo != "" else color.to_html(false))
		return
	# quem já está subindo (ou esperando a vez) perto daqui: a nova entra depois dele
	var numero := m != null
	var espera := 0.0
	if not numero:
		var repetivel := text in REPETIVEIS
		for it in items:
			if it.num or absf(it.p.x - world_pos.x) >= 90.0 or absf(it.p.y - world_pos.y) >= 110.0:
				continue
			if repetivel and it.text == text and float(it.t) < JANELA:
				return  # "esquivou!" dez vezes por segundo não diz mais que uma
			espera = maxf(espera, -float(it.t) + CASCATA if float(it.t) < CASCATA else 0.0)
	_novo({"p": world_pos + Vector2(randf_range(-3, 3), 0), "text": text, "c": color, "t": -minf(espera, 2.5),
		"big": big, "num": numero, "vida": 1.6 if big else 1.0})


## Um só número por lugar a cada segundo: os golpes que chegam nesse tempo entram no total.
static func _somar(world_pos: Vector2, m: RegExMatch, color: Color, chave: String) -> void:
	var tipo := "escudo -" if m.get_string(1) != "" else ("+" if m.get_string(2) == "+" else m.get_string(2))
	var valor := int(m.get_string(3))
	var critico := m.get_string(4) != ""
	var resiste := m.get_string(5) != ""
	for it in items:
		if it.num and it.get("chave", "") == chave and it.tipo == tipo and float(it.t) < JANELA \
				and absf(it.p.x - world_pos.x) < JUNTA_X and absf(it.p.y - world_pos.y) < JUNTA_Y:
			it.soma += valor
			# a cor do total: amarelo se houve crítico, cinza só se todos foram resistidos
			if critico or (it.resiste and not resiste and not it.critico):
				it.c = color
			it.critico = it.critico or critico
			it.resiste = it.resiste and resiste
			it.text = _texto(it)
			return
	var novo := {"p": world_pos + Vector2(randf_range(-3, 3), 0), "c": color, "t": 0.0, "big": false, "num": true,
		"vida": JANELA + 0.4, "chave": chave, "tipo": tipo, "soma": valor, "critico": critico, "resiste": resiste}
	novo["text"] = _texto(novo)
	_novo(novo)


static func _texto(it: Dictionary) -> String:
	return "%s%s%s%s" % [it.tipo, curto(it.soma), "!" if it.critico else "", " (resiste)" if it.resiste else ""]


## 999, 1,2k, 50k, 125k, 1,3M.
static func curto(n: int) -> String:
	if n < 1000:
		return str(n)
	if n < 9950:
		return ("%.1f" % (n / 1000.0)).replace(".0", "").replace(".", ",") + "k"
	if n < 999500:
		return "%dk" % roundi(n / 1000.0)
	return ("%.1f" % (n / 1000000.0)).replace(".0", "").replace(".", ",") + "M"


static func _novo(it: Dictionary) -> void:
	items.append(it)
	if items.size() > 80:
		items.remove_at(0)


static var _re_numero: RegEx


## "123", "123!", "123 (resiste)", "escudo -123" e "+123" (dano, cura e escudo).
static func _numero(t: String) -> RegExMatch:
	if _re_numero == null:
		_re_numero = RegEx.create_from_string("^(escudo )?([+-])?([0-9]+)(!)?( [(]resiste[)])?$")
	return _re_numero.search(t)


static func step(delta: float) -> void:
	for i in range(items.size() - 1, -1, -1):
		items[i].t += delta
		if items[i].t > items[i].vida:
			items.remove_at(i)
