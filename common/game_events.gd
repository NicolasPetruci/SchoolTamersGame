extends Node
## Autoload GameEvents: sinais entre sistemas (game-architecture.md, Event
## System). Nomes no passado, parâmetros tipados, processamento síncrono.
## Story 3.2: o dia e a chocagem. Story 4.2: o autoload Calendar emite o
## day_advanced, o week_started e o period_changed (nessa ordem).

## Um dia passou; `day` é o dia novo (CalendarState.day).
signal day_advanced(day: int)
## Uma semana nova começou (dias 8, 15, 22…; o Dia 1 não conta); `week` é a nova.
signal week_started(week: int)
## O período avançou; `day` e `period` (CalendarState.Period) são os novos.
signal period_changed(day: int, period: int)
## Um ovo chocou e a criatura entrou no time.
signal egg_hatched(egg: EggState, creature: CreatureData)
