class_name TrialService
extends RefCounted
## Regra da Provação (Story 7.1, FR57), sem UI e sem estado próprio: se o xamã
## pode oferecer, quem ele põe em campo e o que sai do resultado, inclusive a
## maestria (Story 7.2). A luta e as telas são da cena
## (scenes/common/trial_flow.gd); os gastos dos pontos, do TrialPoints.

const TrialScript := preload("res://resources/trial/trial_data.gd")
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")


## A Provação conduzida por `npc_id`; null se ele não conduz nenhuma.
static func trial_of(npc_id: StringName) -> TrialScript:
	for trial: TrialScript in ContentDB.trials():
		if trial.shaman_id == npc_id:
			return trial
	return null


## Com a região aberta, alguma criatura no time e ainda sem maestria nesta
## Provação (quem já a tem não repete: renderia pontos sem fim).
static func can_offer(player: PlayerData, trial: TrialScript) -> bool:
	if trial == null or player == null or player.calendar == null or player.inventory == null:
		return false
	if is_mastered(player, trial):
		return false
	if not ContentDB.has_region(trial.region_id):
		return false
	return not player.inventory.tamed_creatures.is_empty() \
			and RegionScheduleScript.is_open(ContentDB.region(trial.region_id), player.calendar.day)


static func is_mastered(player: PlayerData, trial: TrialScript) -> bool:
	return player != null and trial != null and TrialPoints.state_of(player).mastered.has(trial.id)


## Registra a maestria de uma Provação vencida e soma os pontos rolados
## (`rng` nulo usa o Dice.world, para não mexer nas seeds das lutas). Exige todo
## o time do xamã caído: inimigo que saiu da luta de pé não conta. Devolve os
## pontos ganhos, ou 0 se não houve maestria nova.
static func claim_mastery(player: PlayerData, trial: TrialScript, fought: Array[CreatureData],
		rng: RandomNumberGenerator = null) -> int:
	if player == null or trial == null or fought.is_empty() or is_mastered(player, trial):
		return 0
	for creature in fought:
		if creature == null or creature.is_alive():
			return 0
	if rng == null:
		rng = Dice.world
	var rolled := rng.randi_range(1, maxi(1, BalanceConfig.current().trial_mastery_die))
	var state := TrialPoints.state_of(player)
	state.mastered.append(trial.id)
	state.points += rolled
	return rolled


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
