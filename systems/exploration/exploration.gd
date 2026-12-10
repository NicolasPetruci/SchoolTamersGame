class_name Exploration
extends RefCounted
## Serviço da exploração (Story 4.3, T1): sair, voltar e desmaiar sobre um
## PlayerData. Só static e sem nó: o tempo passa pelo autoload Calendar (que
## emite os sinais) e a cura pelo Stable. Data null não faz nada e não quebra.

const ERR_NO_PLAYER := "travel.no_player"


## Sai para a região no período atual (sair não mexe no relógio). Devolve
## {ok, error}: recusa se já explorou hoje (ERR_ALREADY_EXPLORED) ou se o time
## está todo caído (ERR_TEAM_EXHAUSTED); só se ok marca o dia como explorado.
static func leave(data: PlayerData) -> Dictionary:
	if data == null:
		return {"ok": false, "error": ERR_NO_PLAYER}
	Hatchery.ensure_state(data)
	var result := TravelRules.can_leave(data.calendar)
	if result["ok"] and not TravelRules.has_living_team(data.inventory):
		result = {"ok": false, "error": TravelRules.ERR_TEAM_EXHAUSTED}
	if result["ok"]:
		TravelRules.mark_left(data.calendar)
	return result


## Volta ao hub: avança os períodos da viagem (TravelRules.return_steps). Cada
## passo passa pelo Calendar, então a virada de dia conta os ovos uma vez. O dia
## da chegada passa a ser o da última exploração (TravelRules.mark_returned).
static func come_back(data: PlayerData) -> void:
	if data == null:
		return
	Hatchery.ensure_state(data)
	for i in TravelRules.return_steps(data.calendar):
		Calendar.advance_period(data)
	TravelRules.mark_returned(data.calendar)


## Desmaio na região: acorda na manhã do dia seguinte, no dormitório, com o
## time, o estábulo e o aluno curados (dormiu na escola).
static func faint(data: PlayerData) -> void:
	if data == null:
		return
	Hatchery.ensure_state(data)
	Calendar.advance_to_next_day(data)
	Stable.heal_all(data.inventory)
	StudentProgression.restore(data.student)
