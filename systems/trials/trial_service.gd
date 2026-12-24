class_name TrialService
extends RefCounted
## Regra da Provação (Story 7.1, FR57), sem UI e sem estado próprio: se o xamã
## pode oferecer, quem ele põe em campo e o que sai do resultado. A luta e as
## telas são da cena (scenes/common/trial_flow.gd).

const TrialScript := preload("res://resources/trial/trial_data.gd")
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")


## A Provação conduzida por `npc_id`; null se ele não conduz nenhuma.
static func trial_of(npc_id: StringName) -> TrialScript:
	for trial: TrialScript in ContentDB.trials():
		if trial.shaman_id == npc_id:
			return trial
	return null


## Com a região aberta e alguma criatura no time. Pode repetir à vontade.
static func can_offer(player: PlayerData, trial: TrialScript) -> bool:
	if trial == null or player == null or player.calendar == null or player.inventory == null:
		return false
	if not ContentDB.has_region(trial.region_id):
		return false
	return not player.inventory.tamed_creatures.is_empty() \
			and RegionScheduleScript.is_open(ContentDB.region(trial.region_id), player.calendar.day)


## O time do xamã, criaturas novas: a alfa primeiro, depois os acompanhantes.
static func enemies(trial: TrialScript) -> Array[CreatureData]:
	var team: Array[CreatureData] = []
	var alpha := CreatureFactory.from_species(trial.alpha_species, trial.alpha_level)
	## Sem a alfa não há Provação.
	if alpha == null:
		return team
	team.append(alpha)
	for companion in trial.companions:
		var creature := CreatureFactory.from_species(companion["species"], companion["level"])
		if creature != null:
			team.append(creature)
	return team


## A fala do xamã para o resultado. `won` = o aluno venceu (fuga não é vitória).
static func result_key(trial: TrialScript, won: bool) -> String:
	return trial.won_key if won else trial.lost_key
