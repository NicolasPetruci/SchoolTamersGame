class_name StoryRules
extends RefCounted
## Regras puras dos beats (Story 4.4, T1): qual beat é devido em (dia, período),
## fila de pendentes e reagendamento. Só funções static. O estado fica no
## CalendarState, porque são campos do save; quem enfileira é o StoryDirector.
## `pending_beats` é a fila dos beats ainda não vistos; `fired_beats`, os vistos.


## Cenas do começo do jogo (Story 10.1). Não têm data no calendário: rodam na
## criação do aluno e entram em `fired_beats` quando o jogo novo nasce. Save
## antigo não as tem, e nunca as toca.
const INTRO: Array[StringName] = [&"embarque", &"ovo_inicial"]
## O nascimento segue o ovo, não o calendário (beat 5).
const BIRTH := &"nascimento"
## Condições que um beat pode pedir além da data.
const EGG_WAITING := &"ovo_fora_da_incubadora"
## A Agatha ainda tem o que dizer sobre o segundo ovo (Story 10.2).
const AGATHA_WAITING := &"agatha_com_assunto"
## A Provação anunciada pelo beat ainda não foi tentada nem vencida (Story 10.3).
const TRIAL_PENDING := &"provacao_por_fazer"
const CONDITIONS: Array[StringName] = [EGG_WAITING, AGATHA_WAITING, TRIAL_PENDING]
## A cena da primeira chegada à vila (beat 6): segue a viagem, não a data.
const VILLAGE_ARRIVAL := &"chegada_vila"
## O segundo ovo da história (beat 7): quem o dá e a marca dele.
const SECOND_EGG_QUEST := &"agatha_segundo_ovo"
const SECOND_EGG := &"segundo_ovo"
## Onde o segundo ovo está (`second_egg`).
const EGG_NONE := &"nenhum"
const EGG_UNHATCHED := &"ovo"
const EGG_HATCHED := &"criatura"
## A missão foi cumprida antes da marca existir e o ovo já chocou.
const EGG_UNKNOWN := &"desconhecido"
## Roubado no arrombamento (Story 10.4) e ainda não devolvido.
const EGG_STOLEN := &"roubado"


## A Story 10.4 pergunta aqui: {"state": EGG_*, "egg": EggState ou null,
## "creature": CreatureData ou null}. Procura no time, no estábulo e nas
## recolhidas pela punição.
static func second_egg(data: PlayerData) -> Dictionary:
	var found := {"state": EGG_NONE, "egg": null, "creature": null}
	if data == null:
		return found
	if data.hatchery != null:
		for egg in data.hatchery.eggs:
			if egg.story_id == SECOND_EGG:
				return {"state": EGG_UNHATCHED, "egg": egg, "creature": null}
		if data.hatchery.stolen != null and data.hatchery.stolen.story_id == SECOND_EGG:
			return {"state": EGG_STOLEN, "egg": data.hatchery.stolen, "creature": null}
	if data.inventory != null:
		for list: Array in [data.inventory.tamed_creatures, data.inventory.stable_creatures, data.inventory.seized_creatures]:
			for creature: CreatureData in list:
				if creature.story_id == SECOND_EGG:
					return {"state": EGG_HATCHED, "egg": null, "creature": creature}
	var quest := data.quests.get(SECOND_EGG_QUEST) as QuestState
	if quest != null and quest.state == QuestState.State.COMPLETED:
		found["state"] = EGG_UNKNOWN
	return found


## O primeiro nascimento na incubadora de um jogo que começou pela história.
static func birth_scene_due(data: PlayerData) -> bool:
	return data != null and data.calendar != null and data.calendar.fired_beats.has(INTRO[1]) \
			and not data.calendar.fired_beats.has(BIRTH)


static func condition_met(beat: StoryBeatData, data: PlayerData) -> bool:
	if beat.condition == &"":
		return true
	if data == null or data.calendar == null:
		return false
	match beat.condition:
		EGG_WAITING:
			## Há ovo e nenhum está na incubadora, antes do primeiro nascimento.
			return birth_scene_due(data) and data.hatchery != null and not data.hatchery.eggs.is_empty() \
					and data.hatchery.eggs.all(func(egg: EggState) -> bool: return egg.incubator_type == EggState.NO_INCUBATOR)
		TRIAL_PENDING:
			var trial := TrialService.opened_by(beat.id)
			if trial == null or TrialService.is_mastered(data, trial) or TrialService.last_attempt_day(data, trial) > 0:
				return false
			## Com a região fechada o recado não chama ninguém.
			return ContentDB.has_region(trial.region_id) and data.calendar != null \
					and RegionSchedule.is_open(ContentDB.region(trial.region_id), data.calendar.day)
		AGATHA_WAITING:
			## Missão já feita, falhada ou expirada, ou a vila fechada: não toca.
			var quest := data.quests.get(SECOND_EGG_QUEST) as QuestState
			if quest != null and quest.state == QuestState.State.ACTIVE:
				return true
			return (quest == null or quest.state == QuestState.State.AVAILABLE) \
					and Quests.can_offer(ContentDB.quest(SECOND_EGG_QUEST), data)
	return false


## Dia em que o beat vale: o do reagendamento, se houver, senão o do dado.
static func day_of(beat: StoryBeatData, calendar: CalendarState) -> int:
	return int(calendar.beat_retry_days.get(beat.id, beat.day))


## Devido = dia e período batem (beat com `retry_next_day` também depois do dia:
## quem perdeu tarde não fica sem a revanche), não está visto nem na fila e todos os requisitos
## já aconteceram: estão em `fired_beats` (vistos) ou em `pending_beats` (na fila,
## o dependente entra logo depois deles). Requisito que nunca aconteceu deixa o
## beat de fora, e o dia passa: ele não volta.
static func is_due(beat: StoryBeatData, calendar: CalendarState, day: int, period: int) -> bool:
	return _is_candidate(beat, calendar, day, period) and _requirements_met(beat, calendar, [])


## Os beats devidos, na ordem em que entram na fila. Candidatos ordenados por id
## (não depende da ordem dos arquivos), mas um beat só entra depois dos requisitos
## do mesmo período: repete passadas aceitando quem já tem todos os requisitos
## vistos, na fila ou aceitos nesta chamada, e para quando uma passada não aceita
## ninguém (requisito que nunca vem, ou ciclo: os restantes ficam de fora).
static func due_beats(beats: Array[StoryBeatData], calendar: CalendarState, day: int, period: int) -> Array[StoryBeatData]:
	var candidates: Array[StoryBeatData] = []
	for beat in beats:
		if _is_candidate(beat, calendar, day, period):
			candidates.append(beat)
	candidates.sort_custom(func(a: StoryBeatData, b: StoryBeatData) -> bool: return String(a.id) < String(b.id))
	var accepted: Array[StoryBeatData] = []
	var accepted_ids: Array[StringName] = []
	var accepted_any := true
	while accepted_any and not candidates.is_empty():
		accepted_any = false
		for beat in candidates.duplicate():
			if _requirements_met(beat, calendar, accepted_ids):
				accepted.append(beat)
				accepted_ids.append(beat.id)
				candidates.erase(beat)
				accepted_any = true
	return accepted


## Dia e período batem e o beat ainda não foi visto nem está na fila.
static func _is_candidate(beat: StoryBeatData, calendar: CalendarState, day: int, period: int) -> bool:
	var due_day := day_of(beat, calendar)
	if (day < due_day if beat.retry_next_day else day != due_day) or beat.period != period:
		return false
	return not calendar.fired_beats.has(beat.id) and not calendar.pending_beats.has(beat.id)


## Cada requisito está visto, na fila ou entre os já aceitos na chamada.
static func _requirements_met(beat: StoryBeatData, calendar: CalendarState, accepted_ids: Array[StringName]) -> bool:
	for required in beat.requires_beats:
		if not (calendar.fired_beats.has(required) or calendar.pending_beats.has(required) or accepted_ids.has(required)):
			return false
	return true


## Marca como visto. Tira da fila de pendentes (o beat visto não volta a ser
## mostrado) e não duplica, para o save não crescer a cada beat.
static func mark_fired(calendar: CalendarState, id: StringName) -> void:
	if not calendar.fired_beats.has(id):
		calendar.fired_beats.append(id)
	calendar.pending_beats.erase(id)


## Põe o beat no fim da fila de pendentes, sem duplicar.
static func mark_pending(calendar: CalendarState, id: StringName) -> void:
	if not calendar.pending_beats.has(id):
		calendar.pending_beats.append(id)


## Tira o beat dos vistos e da fila e o põe em `retry_day` (o dia do beat + 1,
## calculado por quem chama: o dia de hoje pode já ser outro, como depois de um
## desmaio). O período é o do dado.
static func reschedule(calendar: CalendarState, beat: StoryBeatData, retry_day: int) -> void:
	calendar.fired_beats.erase(beat.id)
	calendar.pending_beats.erase(beat.id)
	calendar.beat_retry_days[beat.id] = retry_day


## Os (dia, período) tomados por beats com `blocks_period` que ainda não foram
## vistos: chaves Vector2i(dia, período) -> true. O dia respeita o reagendamento.
## O ScheduleGenerator não põe aula nem evento nesses períodos.
static func blocked_slots(beats: Array[StoryBeatData], calendar: CalendarState) -> Dictionary:
	var blocked := {}
	for beat in beats:
		if beat.blocks_period and not calendar.fired_beats.has(beat.id):
			blocked[Vector2i(day_of(beat, calendar), beat.period)] = true
	return blocked
