class_name Exploration
extends RefCounted
## Serviço da exploração (Story 4.3, T1): sair, voltar e desmaiar sobre um
## PlayerData. Só static e sem nó: o tempo passa pelo autoload Calendar (que
## emite os sinais) e a cura pelo Stable. Data null não faz nada e não quebra.

const ERR_NO_PLAYER := "travel.no_player"
## A única região a que o cais leva por enquanto.
const DESTINATION := &"litoral"


## Por que o aluno não pode sair agora: a chave do erro, ou "" se pode. Só confere,
## sem efeito: o hub usa para decidir se vale avisar da aula em risco antes de sair.
## Ordem: sem jogador, região fechada (vale para sempre, então vem antes dos
## motivos passageiros), punição (ERR_DETAINED), já explorou hoje, time caído.
static func leave_error(data: PlayerData) -> String:
	if data == null:
		return ERR_NO_PLAYER
	var closed := TravelRules.destination_error(ContentDB.region(DESTINATION), data.calendar)
	if closed != "":
		return closed
	## Punição (Story 4.6): o cais fica fechado, e a recusa não gasta o dia.
	if WarningService.is_punished(data.calendar):
		return TravelRules.ERR_DETAINED
	var result := TravelRules.can_leave(data.calendar)
	if not result["ok"]:
		return result["error"]
	if not TravelRules.has_living_team(data.inventory):
		return TravelRules.ERR_TEAM_EXHAUSTED
	return ""


## Sai para a região no período atual (sair não mexe no relógio). Devolve
## {ok, error}: recusa pelo `leave_error` (punição antes das outras checagens, já
## explorou hoje, time todo caído); só se ok marca o dia como explorado.
static func leave(data: PlayerData) -> Dictionary:
	if data == null:
		return {"ok": false, "error": ERR_NO_PLAYER}
	Hatchery.ensure_state(data)
	var error := leave_error(data)
	if error != "":
		return {"ok": false, "error": error}
	## Story 10.2: quem já tinha saído antes da cena de chegada existir não a vê.
	if data.calendar.last_exploration_day > 0:
		StoryRules.mark_fired(data.calendar, StoryRules.VILLAGE_ARRIVAL)
	TravelRules.mark_left(data.calendar)
	return {"ok": true, "error": ""}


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
## time, o estábulo e o aluno curados (dormiu na escola). A cura vem ANTES de o
## tempo passar: a falta que o desmaio causa pode ser a décima advertência, e a
## escola recolheria as criaturas ainda caídas.
static func faint(data: PlayerData) -> void:
	if data == null:
		return
	Hatchery.ensure_state(data)
	Stable.heal_all(data.inventory)
	StudentProgression.restore(data.student)
	Calendar.advance_to_next_day(data)
