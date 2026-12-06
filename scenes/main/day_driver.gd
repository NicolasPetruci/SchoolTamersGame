class_name DayDriver
extends RefCounted
## Liga o dia à chocagem no overworld (Story 3.2). O main.gd (só no solo)
## chama next_day pela tecla de debug N, give_egg pela G, e apply_day ao
## receber GameEvents.day_advanced. A Story 4.2 (calendário) passa a emitir o
## day_advanced; o apply_day continua igual.


## Passa um dia: avança o CalendarState e emite GameEvents.day_advanced.
static func next_day(data: PlayerData) -> int:
	Hatchery.ensure_state(data)
	var day := DayClock.advance(data.calendar)
	GameEvents.day_advanced.emit(day)
	return day


## Conta um dia nos ovos do jogador. climate -1: ainda não há clima no jogo.
static func apply_day(data: PlayerData, climate: int = -1) -> Array[EggState]:
	if data == null or data.hatchery == null:
		return []
	return Hatchery.on_day_advanced(data.hatchery, climate)


## Ovo de debug (fonte de ovos até os ninhos e drops do Epic 5): a espécie
## `index` (em ciclo) entre as que têm ovo.
static func give_egg(data: PlayerData, index: int) -> EggState:
	Hatchery.ensure_state(data)
	var ids := StarterEggs.EGG_SPECIES
	var egg := EggFactory.from_species(ids[posmod(index, ids.size())])
	Hatchery.add_egg(data.hatchery, egg)
	return egg
