class_name TravelRules
extends RefCounted
## Regras puras da viagem à região (Story 4.3, T1). Sem cena e sem sinal: quem
## chama é que troca de tela e emite. Uma exploração por dia: o dia da última
## exploração (a saída e, ao voltar, o dia da chegada) fica no CalendarState
## (`last_exploration_day`, 0 = nunca saiu).

const ERR_ALREADY_EXPLORED := "travel.already_explored"
const ERR_TEAM_EXHAUSTED := "travel.team_exhausted"
## O cais está fechado pela punição (Story 4.6): em curso, ou esperando a criatura.
const ERR_DETAINED := "travel.detained"
## A região do cais já fechou (Story 5.7).
const ERR_REGION_CLOSED := "travel.region_closed"
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")


## Há aula hoje na grade da semana, em qualquer situação (assistida, perdida ou
## pendente). Em dia de aula a volta gasta 1 período a MENOS (só a exploração),
## porque a viagem de volta já cabe na aula.
static func has_class_today(calendar: CalendarState) -> bool:
	return calendar != null and LessonService.has_class_on(calendar, calendar.day)


## {ok, error}: o jogador só sai uma vez por dia. Erro é a chave
## ERR_ALREADY_EXPLORED; "" quando pode sair.
static func can_leave(calendar: CalendarState) -> Dictionary:
	if calendar.last_exploration_day == calendar.day:
		return {"ok": false, "error": ERR_ALREADY_EXPLORED}
	return {"ok": true, "error": ""}


## A chave do erro se `region` já fechou no dia do calendário; "" se recebe visita.
static func destination_error(region: RegionMapData, calendar: CalendarState) -> String:
	return "" if RegionScheduleScript.is_open(region, calendar.day) else ERR_REGION_CLOSED


## Grava que a exploração do dia já aconteceu.
static func mark_left(calendar: CalendarState) -> void:
	calendar.last_exploration_day = calendar.day


## Ao voltar, o dia da chegada também conta como explorado: quem sai à noite do
## dia N e volta na tarde de N+1 só sai de novo em N+2.
static func mark_returned(calendar: CalendarState) -> void:
	calendar.last_exploration_day = calendar.day


## Há ao menos uma criatura do time (as domadas, não o estábulo) com vida. Sem
## nenhuma o aluno não pode sair para a região.
static func has_living_team(inventory: InventoryData) -> bool:
	if inventory == null:
		return false
	for creature: CreatureData in inventory.tamed_creatures:
		if creature.is_alive():
			return true
	return false


## Quantos períodos a volta avança: a exploração (1) e, em dia sem aula, a
## viagem de volta (mais 1).
static func return_steps(calendar: CalendarState) -> int:
	return 1 + (0 if has_class_today(calendar) else 1)
