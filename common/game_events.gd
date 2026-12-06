extends Node
## Autoload GameEvents: sinais entre sistemas (game-architecture.md, Event
## System). Nomes no passado, parâmetros tipados, processamento síncrono.
## Story 3.2: o dia e a chocagem. A Story 4.2 (calendário) passa a emitir o
## mesmo day_advanced.

## Um dia passou; `day` é o dia novo (CalendarState.day).
signal day_advanced(day: int)
## Um ovo chocou e a criatura entrou no time.
signal egg_hatched(egg: EggState, creature: CreatureData)
