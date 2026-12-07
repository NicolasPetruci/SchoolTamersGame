class_name DayClock
extends RefCounted
## Regra pura de virar o dia (Story 3.2, 4.2): dia + 1 e volta para a manhã,
## porque o dia novo começa de manhã. Usada pelo CalendarRules; quem emite os
## sinais e conta os ovos é o autoload Calendar.


## Soma 1 ao dia, põe o período na manhã e devolve o dia novo.
static func advance(calendar: CalendarState) -> int:
	calendar.day += 1
	calendar.period = CalendarState.Period.MANHA
	return calendar.day
