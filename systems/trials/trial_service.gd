class_name TrialService
extends RefCounted
## Regra da Provação (Story 7.1, FR57), sem UI e sem estado próprio: se o xamã
## pode oferecer (e quando, Story 7.3), quem ele põe em campo e o que sai do resultado, inclusive a
## maestria (Story 7.2) e o Pergaminho da alfa (7.4). A luta e as telas são da cena
## (scenes/common/trial_flow.gd); os gastos dos pontos, do TrialPoints.

const TrialScript := preload("res://resources/trial/trial_data.gd")
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")
const ScrollScript := preload("res://resources/knowledge_scroll/knowledge_scroll_data.gd")

## Em que pé está a Provação para o jogador. É o único lugar que decide: o NPC,
## o Caderno, o hub e a vila perguntam aqui.
enum Status { NOT_OPEN, AVAILABLE, WAIT_WEEK, MASTERED, CLOSED }


## A Provação conduzida por `npc_id`; null se ele não conduz nenhuma.
static func trial_of(npc_id: StringName) -> TrialScript:
	for trial: TrialScript in ContentDB.trials():
		if trial.shaman_id == npc_id:
			return trial
	return null


## A Provação anunciada por `beat_id`; null se o beat não abre nenhuma.
static func opened_by(beat_id: StringName) -> TrialScript:
	for trial: TrialScript in ContentDB.trials():
		if trial.opens_beat == beat_id:
			return trial
	return null


## A ordem importa: a maestria e o fechamento da região valem mesmo sem o beat.
## Quem já tem a maestria não repete (renderia pontos sem fim). Sem ela há uma
## tentativa por semana do calendário.
static func status(player: PlayerData, trial: TrialScript) -> Status:
	if trial == null or player == null or player.calendar == null:
		return Status.NOT_OPEN
	if is_mastered(player, trial):
		return Status.MASTERED
	var day := player.calendar.day
	if not ContentDB.has_region(trial.region_id) \
			or not RegionScheduleScript.is_open(ContentDB.region(trial.region_id), day):
		return Status.CLOSED
	if not _is_announced(player.calendar, trial.opens_beat):
		return Status.NOT_OPEN
	var last := last_attempt_day(player, trial)
	if last > 0 and CalendarRules.week_of(last) >= CalendarRules.week_of(day):
		return Status.WAIT_WEEK
	return Status.AVAILABLE


## O beat visto abre a Provação. Um save de antes dela pode já ter passado do
## dia do beat, que nunca mais dispararia: aí ela abre sem obrigar. Na fila, o
## beat ainda não foi visto.
static func _is_announced(calendar: CalendarState, beat_id: StringName) -> bool:
	if calendar.fired_beats.has(beat_id):
		return true
	var beat := StoryDirector.beat_data(beat_id)
	if beat == null or calendar.pending_beats.has(beat_id):
		return false
	var now := calendar.day * CalendarRules.PERIOD_COUNT + calendar.period
	return now > StoryRules.day_of(beat, calendar) * CalendarRules.PERIOD_COUNT + beat.period


static func has_team(player: PlayerData) -> bool:
	return player != null and player.inventory != null and not player.inventory.tamed_creatures.is_empty()


## A luta pode começar agora: disponível e com alguma criatura no time.
static func can_offer(player: PlayerData, trial: TrialScript) -> bool:
	return status(player, trial) == Status.AVAILABLE and has_team(player)


## O beat foi visto e a primeira luta ainda não começou. Não há estado próprio
## para a obrigação: ela sai daqui, então salvar e carregar não a perde nem a
## repete. Sem time, ela espera.
static func awaits_first(player: PlayerData, trial: TrialScript) -> bool:
	return status(player, trial) == Status.AVAILABLE and last_attempt_day(player, trial) == 0 \
			and player.calendar.fired_beats.has(trial.opens_beat)


## A primeira tentativa, que o aluno não pode recusar.
static func is_mandatory(player: PlayerData, trial: TrialScript) -> bool:
	return awaits_first(player, trial) and has_team(player)


## O dia em que a última luta começou; 0 se nunca.
static func last_attempt_day(player: PlayerData, trial: TrialScript) -> int:
	if player == null or trial == null:
		return 0
	return int(TrialPoints.state_of(player).last_attempt_days.get(trial.id, 0))


## Gasta a tentativa da semana. Chamado quando a luta começa: fugir, perder ou
## fechar o jogo no meio não a devolvem.
static func register_attempt(player: PlayerData, trial: TrialScript) -> void:
	if player == null or player.calendar == null or trial == null:
		return
	TrialPoints.state_of(player).last_attempt_days[trial.id] = player.calendar.day


## A região fecha antes de a semana que vem começar.
static func is_last_week(player: PlayerData, trial: TrialScript) -> bool:
	if player == null or player.calendar == null or trial == null or not ContentDB.has_region(trial.region_id):
		return false
	var next_week := CalendarRules.week_of(player.calendar.day) * CalendarRules.DAYS_PER_WEEK + 1
	return next_week > ContentDB.region(trial.region_id).last_open_day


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


## O Pergaminho de Conhecimento da alfa desta Provação; null se ela não tem um.
static func scroll_of(trial: TrialScript) -> ScrollScript:
	for id in ContentDB.item_ids():
		var scroll := ContentDB.item(id) as ScrollScript
		if scroll != null and trial != null and scroll.alpha_species == trial.alpha_species:
			return scroll
	return null


## A rolagem do Pergaminho (Story 7.4, FR60): vale com a alfa caída, qualquer que
## seja o resultado da luta. Ganho, o item entra na Bolsa aqui (sem limite de
## pilha, como nas outras recompensas). `rng` nulo usa o Dice.world. Devolve
## {rolled, chance, won}, ou vazio se não houve rolagem.
static func claim_scroll(player: PlayerData, trial: TrialScript, fought: Array[CreatureData],
		rng: RandomNumberGenerator = null) -> Dictionary:
	var scroll := scroll_of(trial)
	if scroll == null or player == null or player.inventory == null:
		return {}
	var fallen := fought.any(func(c: CreatureData) -> bool: return c != null and c.is_alpha and not c.is_alive())
	if not fallen:
		return {}
	if rng == null:
		rng = Dice.world
	var chance := clampi(BalanceConfig.current().trial_scroll_chance_percent, 0, 100)
	var rolled := rng.randi_range(1, 100)
	var won := rolled <= chance
	if won:
		player.inventory.add_item(scroll, 1)
		GameEvents.inventory_changed.emit()
	return {"rolled": rolled, "chance": chance, "won": won}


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
