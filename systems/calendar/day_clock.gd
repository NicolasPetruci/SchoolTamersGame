class_name DayClock
extends RefCounted
## Passagem de dia, pura (Story 3.2). Quem chama emite GameEvents.day_advanced
## com o dia devolvido (o teste não depende do autoload).


## Soma 1 ao dia e devolve o dia novo.
static func advance(calendar: CalendarState) -> int:
	calendar.day += 1
	return calendar.day
