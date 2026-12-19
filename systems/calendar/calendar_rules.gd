class_name CalendarRules
extends RefCounted
## Regras puras do calendário (Story 4.2, T1). Sem autoload e sem sinal: quem
## chama é que emite. Dia é 1-based e o Dia 1 é Segunda. A semana tem 7 dias
## e o mês 28 (4 semanas exatas), para a mesada e a carta dos pais caírem em
## dias fixos (dia 29, 57…) sem conta de calendário real.

const DAYS_PER_WEEK := 7
const DAYS_PER_MONTH := 28
const PERIOD_COUNT := 3
## O ano letivo tem 12 meses (3 quadrimestres de 4 meses), e as advertências zeram a cada ano.
const MONTHS_PER_SCHOOL_YEAR := 12


## Semana 1 = dias 1 a 7, semana 2 = dias 8 a 14, e assim por diante.
static func week_of(day: int) -> int:
	return (day - 1) / DAYS_PER_WEEK + 1


## 0 = Seg … 6 = Dom. Dia 8 volta para Seg.
static func weekday_of(day: int) -> int:
	return (day - 1) % DAYS_PER_WEEK


## Mês 1 = dias 1 a 28, mês 2 = dias 29 a 56, e assim por diante.
static func month_of(day: int) -> int:
	return (day - 1) / DAYS_PER_MONTH + 1


## Ano letivo 1 = meses 1 a 12 (dias 1 a 336), ano 2 = meses 13 a 24, e assim por diante.
static func school_year_of(day: int) -> int:
	return (month_of(day) - 1) / MONTHS_PER_SCHOOL_YEAR + 1


## Dia dentro do mês, de 1 a 28 (o dia 29 é o dia 1 do mês 2).
static func day_of_month(day: int) -> int:
	return (day - 1) % DAYS_PER_MONTH + 1


## Começo de semana: 8, 15, 22, 29… O dia 1 não conta, porque é o começo do
## jogo e não uma semana nova (o banner não deve tocar no jogo novo).
static func is_week_start(day: int) -> bool:
	return day > 1 and (day - 1) % DAYS_PER_WEEK == 0


## Um passo de período: manhã → tarde → noite → manhã do dia seguinte.
## Muta o estado e devolve o que mudou, para quem chama emitir os sinais.
static func advance_period(calendar: CalendarState) -> Dictionary:
	var day_changed := false
	match calendar.period:
		CalendarState.Period.MANHA:
			calendar.period = CalendarState.Period.TARDE
		CalendarState.Period.TARDE:
			calendar.period = CalendarState.Period.NOITE
		_:
			## A regra de virar o dia (dia + 1, manhã) mora no DayClock.
			DayClock.advance(calendar)
			day_changed = true
	return {
		"day_changed": day_changed,
		"week_started": day_changed and is_week_start(calendar.day),
	}
