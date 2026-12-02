class_name WorldTime
extends RefCounted
## Relógio mundial: a ÚNICA fonte da hora, do calendário e da estação do ano. Usa o relógio do
## sistema (UTC), então todos os jogadores online veem o mesmo horário, dia e estação sem trocar
## mensagens. Tudo aqui é configurável pelas constantes abaixo (e pelos ajustes de administrador).

## Duração (em minutos reais) do dia e da noite. O ciclo completo dura a soma dos dois.
static var DIA_MIN := 16.0
static var NOITE_MIN := 8.0
## Horário em que o sol nasce e se põe no relógio de 24 h do jogo.
const HORA_AMANHECER := 6.0
const HORA_ANOITECER := 21.0
## Calendário: dias por estação e por mês (o ano tem 4 meses, um por estação, e não precisa ter 365 dias).
const DIAS_POR_ESTACAO := 7
const DIAS_POR_MES := 7
const ESTACOES := ["Primavera", "Verão", "Outono", "Inverno"]
const MESES := ["Broto", "Sol Alto", "Colheita", "Geada"]

## Teste: fase forçada do dia (-1 = relógio) e estação forçada (-1 = calendário).
static var force := -1.0
static var estacao_forcada := -1
## Administrador: segundos somados ao relógio (avançar/retroceder o tempo).
static var deslocamento := 0.0


static func ciclo() -> float:
	return (DIA_MIN + NOITE_MIN) * 60.0


## Fração do ciclo ocupada pelo dia (0..1).
static func fracao_dia() -> float:
	return DIA_MIN / (DIA_MIN + NOITE_MIN)


static func agora() -> float:
	return Time.get_unix_time_from_system() + deslocamento


## 0..1 no ciclo (0 = nascer do sol).
static func fase() -> float:
	if force >= 0.0:
		return force
	return fmod(agora(), ciclo()) / ciclo()


## Quantos dias inteiros já passaram desde o início do calendário.
static func dia_total() -> int:
	return int(floor(agora() / ciclo()))


static func estacao() -> int:
	if estacao_forcada >= 0:
		return estacao_forcada
	return (dia_total() / DIAS_POR_ESTACAO) % 4


static func nome_estacao() -> String:
	return ESTACOES[estacao()]


static func dia_do_mes() -> int:
	return dia_total() % DIAS_POR_MES + 1


static func mes() -> int:
	return (dia_total() / DIAS_POR_MES) % 4


static func ano() -> int:
	return dia_total() / (DIAS_POR_ESTACAO * 4) + 1


## Hora do relógio de 24 h (06:00 = nascer do sol, 21:00 = começo da noite).
static func hora() -> float:
	var p := fase()
	var d := fracao_dia()
	var h_dia := HORA_ANOITECER - HORA_AMANHECER
	if p < d:
		return HORA_AMANHECER + p / d * h_dia
	return fmod(HORA_ANOITECER + (p - d) / (1.0 - d) * (24.0 - h_dia), 24.0)


static func relogio() -> String:
	var h := hora()
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]


static func data_texto() -> String:
	return "Dia %d de %s, ano %d (%s)" % [dia_do_mes(), MESES[mes()], ano(), nome_estacao()]
