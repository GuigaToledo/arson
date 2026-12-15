extends Node
## Hora do site (cabeçalho Date de version.json), para o que cresce com o jogo fechado. O relógio
## do aparelho não entra: o que vale é a hora do servidor mais o tempo medido desde a resposta.
## Sem internet, agora() devolve 0. Sem class_name: quem usa faz preload.

const URL := "https://guigatoledo.github.io/arson/version.json"
const MESES := {"Jan": 1, "Feb": 2, "Mar": 3, "Apr": 4, "May": 5, "Jun": 6, "Jul": 7, "Aug": 8, "Sep": 9, "Oct": 10, "Nov": 11, "Dec": 12}

static var _base := 0.0   # hora do servidor quando respondeu (segundos unix)
static var _tick := 0
static var _maior := 0.0  # a hora nunca volta


static func agora() -> float:
	if _base <= 0.0:
		return 0.0
	_maior = maxf(_maior, _base + float(Time.get_ticks_msec() - _tick) / 1000.0)
	return _maior


static var _ticks := {}


## Segundos a creditar a um estado salvo ("visto" = última hora do site vista): com a hora do site
## vale o tempo fora até o limite; sem ela, só o tempo com o jogo aberto.
static func credito(estado: Dictionary, chave: String, limite: float) -> float:
	var tick := Time.get_ticks_msec()
	var aberto := 0.0 if not _ticks.has(chave) else float(tick - int(_ticks[chave])) / 1000.0
	_ticks[chave] = tick
	var hora := agora()
	var visto := float(estado.get("visto", 0.0))
	if hora <= 0.0:
		if visto > 0.0:
			estado["visto"] = visto + aberto
		return aberto
	estado["visto"] = maxf(hora, visto)
	return aberto if visto <= 0.0 else clampf(hora - visto, 0.0, maxf(limite, aberto))


static func definir(segundos: float) -> void:
	_base = segundos
	_tick = Time.get_ticks_msec()


## "Tue, 15 Dec 2026 12:34:56 GMT" -> segundos unix (0 se não entender).
static func de_cabecalho(data: String) -> float:
	var p := data.replace(",", "").split(" ", false)
	if p.size() < 5 or not MESES.has(p[2]):
		return 0.0
	var h := p[4].split(":")
	if h.size() != 3:
		return 0.0
	return float(Time.get_unix_time_from_datetime_dict({"year": int(p[3]), "month": MESES[p[2]], "day": int(p[1]),
		"hour": int(h[0]), "minute": int(h[1]), "second": int(h[2])}))


func _ready() -> void:
	_pedir()
	var t := Timer.new()
	t.wait_time = 300.0
	t.autostart = true
	t.timeout.connect(_pedir)
	add_child(t)


func _pedir() -> void:
	# nos testes não se usa a rede
	if " ".join(OS.get_cmdline_user_args()).contains("--teste"):
		return
	var r := HTTPRequest.new()
	r.timeout = 10.0
	add_child(r)
	r.request_completed.connect(func(res: int, _cod: int, cab: PackedStringArray, _corpo: PackedByteArray):
		if res == HTTPRequest.RESULT_SUCCESS:
			for c in cab:
				if c.to_lower().begins_with("date:"):
					var s := de_cabecalho(c.substr(5).strip_edges())
					if s > 0.0:
						definir(s)
		r.queue_free())
	r.request("%s?t=%d" % [URL, Time.get_ticks_msec()])
