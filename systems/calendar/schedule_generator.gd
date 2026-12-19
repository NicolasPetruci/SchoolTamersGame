class_name ScheduleGenerator
extends RefCounted
## Grade da semana e evento da semana (Story 4.5, FR34). Só static e puro: recebe
## o calendário, as disciplinas, as skills a ensinar, os períodos bloqueados e o
## RNG, sem ler ContentDB nem GameState (quem chama é o LessonService). Todo
## sorteio usa o RNG recebido, nunca o global nem o Dice do combate, para a mesma
## seed dar a mesma grade.

## Aulas por semana: 1 de treino (tarde) e 3 de quiz (manhã).
const LESSONS_PER_WEEK := 4
## O Dia 1 é o começo do jogo e nunca tem aula nem evento.
const FIRST_SCHOOL_DAY := 2


## Sorteia as disciplinas e as encaixa nos dias que ainda restam da semana do
## `calendar.day`. Devolve as aulas ordenadas por (dia, período); se não couberem
## as 4, as que couberem (quem chama registra o aviso). Põe em
## `calendar.seen_disciplines` os quizzes de XP que entraram na grade.
static func generate(calendar: CalendarState, disciplines: Array[LessonData], teachable: Array[StringName], blocked: Dictionary, rng: RandomNumberGenerator) -> Array[ScheduledLesson]:
	var picks := _pick_disciplines(calendar, disciplines, teachable, rng)
	var skill_lesson_id := &""
	for pick in picks:
		if pick["skill_id"] != &"":
			var skill_lesson: LessonData = pick["lesson"]
			skill_lesson_id = skill_lesson.id
	var days := _week_days(calendar)
	shuffle_in_place(days, rng)
	var fits: Array[Dictionary] = []
	for pick in picks:
		var lesson: LessonData = pick["lesson"]
		var period := _period_of(lesson)
		var valid := {}
		for day: int in days:
			if _is_slot_open(calendar, blocked, day, period):
				valid[day] = true
		fits.append({"days": valid})
	var best := {"count": 0, "days": []}
	var current: Array[int] = []
	current.resize(picks.size())
	current.fill(0)
	_search(fits, 0, days, {}, current, best)
	var result: Array[ScheduledLesson] = []
	var new_cycle_ids: Array[StringName] = []
	for i in picks.size():
		var day: int = best["days"][i] if best["days"].size() > i else 0
		if day == 0:
			continue
		var lesson: LessonData = picks[i]["lesson"]
		var scheduled := ScheduledLesson.new()
		scheduled.day = day
		scheduled.period = _period_of(lesson)
		scheduled.lesson_id = lesson.id
		scheduled.skill_id = picks[i]["skill_id"]
		result.append(scheduled)
		if scheduled.skill_id == &"" and lesson.activity == LessonData.Activity.QUIZ:
			if picks[i].get("new_cycle", false):
				new_cycle_ids.append(lesson.id)
			elif not calendar.seen_disciplines.has(lesson.id):
				calendar.seen_disciplines.append(lesson.id)
	## As inéditas que couberam fecharam o ciclo velho? Então o ciclo novo começa só
	## com as que vieram dele. Se alguma inédita ficou de fora, o ciclo segue aberto
	## e ela continua inédita (prioridade na próxima semana).
	if not new_cycle_ids.is_empty() and _cycle_complete(calendar, disciplines, skill_lesson_id):
		calendar.seen_disciplines.clear()
		calendar.seen_disciplines.append_array(new_cycle_ids)
	result.sort_custom(func(a: ScheduledLesson, b: ScheduledLesson) -> bool:
		return a.day * CalendarRules.PERIOD_COUNT + a.period < b.day * CalendarRules.PERIOD_COUNT + b.period)
	return result


## Sorteia o evento da semana e o (dia, período) dele: com probabilidade `chance`
## em cima de uma aula da grade, senão numa manhã ou tarde sem aula. Os períodos
## bloqueados, passados e do Dia 1 ficam de fora. Se um dos dois grupos de vagas
## está vazio usa o outro; sem eventos ou sem vaga nenhuma, devolve null.
static func pick_event(calendar: CalendarState, lessons: Array[ScheduledLesson], events: Array[SchoolEventData], blocked: Dictionary, chance: float, rng: RandomNumberGenerator) -> ScheduledEvent:
	if events.is_empty():
		return null
	var on_lesson: Array[Vector2i] = []
	for lesson in lessons:
		on_lesson.append(Vector2i(lesson.day, lesson.period))
	var free: Array[Vector2i] = []
	for day in _week_days(calendar):
		for period in [CalendarState.Period.MANHA, CalendarState.Period.TARDE]:
			var slot := Vector2i(day, period)
			if _is_slot_open(calendar, blocked, day, period) and not on_lesson.has(slot):
				free.append(slot)
	var event_data := events[rng.randi_range(0, events.size() - 1)]
	var use_lesson := rng.randf() < chance
	var pool := on_lesson if use_lesson else free
	if pool.is_empty():
		pool = free if use_lesson else on_lesson
	if pool.is_empty():
		return null
	var slot := pool[rng.randi_range(0, pool.size() - 1)]
	var event := ScheduledEvent.new()
	event.day = slot.x
	event.period = slot.y
	event.event_id = event_data.id
	return event


## Aulas obrigatórias da punição (Story 4.6): 1 quiz de XP por dia, de `first_day`
## a `last_day`, de manhã ou, com a manhã bloqueada ou já passada, à tarde. Sem
## vaga o dia fica sem aula. Usa o mesmo ciclo de disciplinas do `generate`
## (`calendar.seen_disciplines`) e não repete disciplina na mesma semana, contando
## as que já estão em `calendar.lessons` (se a semana esgotar as disciplinas de quiz,
## repete uma em vez de pular o dia). Devolve só as aulas novas, ordenadas por
## (dia, período); quem chama as junta à grade.
static func generate_mandatory(calendar: CalendarState, disciplines: Array[LessonData], first_day: int, last_day: int, blocked: Dictionary, rng: RandomNumberGenerator) -> Array[ScheduledLesson]:
	var result: Array[ScheduledLesson] = []
	var quizzes: Array[LessonData] = []
	for lesson in disciplines:
		if lesson.activity == LessonData.Activity.QUIZ:
			quizzes.append(lesson)
	if quizzes.is_empty():
		return result
	for day in range(first_day, last_day + 1):
		var period := -1
		for candidate in [CalendarState.Period.MANHA, CalendarState.Period.TARDE]:
			if _is_slot_open(calendar, blocked, day, candidate):
				period = candidate
				break
		if period < 0:
			continue
		var week := CalendarRules.week_of(day)
		var used: Array[StringName] = []
		for lesson in calendar.lessons + result:
			if CalendarRules.week_of(lesson.day) == week:
				used.append(lesson.lesson_id)
		## Mesma regra do `generate`: o ciclo só recomeça quando todas já passaram.
		if _cycle_complete(calendar, disciplines):
			calendar.seen_disciplines.clear()
		var pool: Array[LessonData] = []
		for lesson in quizzes:
			if not used.has(lesson.id) and not calendar.seen_disciplines.has(lesson.id):
				pool.append(lesson)
		if pool.is_empty():
			## As inéditas já estão nesta semana: o resto vem das vistas, sem repetir na semana.
			for lesson in quizzes:
				if not used.has(lesson.id):
					pool.append(lesson)
		if pool.is_empty():
			## Poucas disciplinas de quiz: repete uma em vez de deixar o dia da punição sem aula.
			pool.assign(quizzes)
		var pick := pool[rng.randi_range(0, pool.size() - 1)]
		var scheduled := ScheduledLesson.new()
		scheduled.day = day
		scheduled.period = period
		scheduled.lesson_id = pick.id
		scheduled.skill_id = &""
		scheduled.mandatory = true
		result.append(scheduled)
		if not calendar.seen_disciplines.has(pick.id):
			calendar.seen_disciplines.append(pick.id)
	return result


## Embaralha no lugar (Fisher-Yates) com o RNG recebido. Não usa Array.shuffle
## (RNG global) nem Dice.shuffle (RNG do combate).
static func shuffle_in_place(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp


## Escolhe as disciplinas da semana, ainda sem dia: [{lesson, skill_id}]. A de
## skill vem primeiro (se houver), depois o treino de XP (se a de skill não for
## treino) e os quizzes de XP, preferindo os que ainda não passaram no ciclo.
static func _pick_disciplines(calendar: CalendarState, disciplines: Array[LessonData], teachable: Array[StringName], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var picks: Array[Dictionary] = []
	var taken: Array[StringName] = []
	var has_training := false
	var skill_lesson_id := &""
	if not teachable.is_empty():
		var skill_id := teachable[rng.randi_range(0, teachable.size() - 1)]
		for lesson in disciplines:
			if lesson.skill_id == skill_id:
				picks.append({"lesson": lesson, "skill_id": skill_id})
				taken.append(lesson.id)
				skill_lesson_id = lesson.id
				has_training = lesson.activity == LessonData.Activity.TREINO
				break
	if not has_training:
		var trainings: Array[LessonData] = []
		for lesson in disciplines:
			if lesson.activity == LessonData.Activity.TREINO and not taken.has(lesson.id):
				trainings.append(lesson)
		if not trainings.is_empty():
			var training := trainings[rng.randi_range(0, trainings.size() - 1)]
			picks.append({"lesson": training, "skill_id": &""})
			taken.append(training.id)
	var quizzes: Array[LessonData] = []
	for lesson in disciplines:
		if lesson.activity == LessonData.Activity.QUIZ and not taken.has(lesson.id):
			quizzes.append(lesson)
	## O ciclo só recomeça quando TODAS as disciplinas de quiz já entraram numa grade
	## (a da skill da semana não conta).
	if _cycle_complete(calendar, disciplines, skill_lesson_id):
		calendar.seen_disciplines.clear()
	var unseen: Array[LessonData] = []
	for lesson in quizzes:
		if not calendar.seen_disciplines.has(lesson.id):
			unseen.append(lesson)
	shuffle_in_place(unseen, rng)
	var needed := LESSONS_PER_WEEK - picks.size()
	for lesson in unseen.slice(0, needed):
		picks.append({"lesson": lesson, "skill_id": &"", "new_cycle": false})
		taken.append(lesson.id)
	needed = LESSONS_PER_WEEK - picks.size()
	if needed > 0 and not quizzes.is_empty():
		## Faltam vagas e as inéditas acabaram: o resto vem do ciclo novo (sem repetir
		## nesta semana). O ciclo velho só fecha em `generate`, depois de ver quais
		## inéditas couberam.
		var rest: Array[LessonData] = []
		for lesson in quizzes:
			if not taken.has(lesson.id):
				rest.append(lesson)
		shuffle_in_place(rest, rng)
		for lesson in rest.slice(0, needed):
			picks.append({"lesson": lesson, "skill_id": &"", "new_cycle": true})
	return picks


## Todas as disciplinas de quiz já entraram numa grade do ciclo atual, exceto a da
## skill da semana (`skill_lesson_id`): ela nunca entra em seen_disciplines, então
## contá-la seguraria o ciclo para sempre.
static func _cycle_complete(calendar: CalendarState, disciplines: Array[LessonData], skill_lesson_id: StringName = &"") -> bool:
	for lesson in disciplines:
		if lesson.id == skill_lesson_id:
			continue
		if lesson.activity == LessonData.Activity.QUIZ and not calendar.seen_disciplines.has(lesson.id):
			return false
	return true


## Quiz de manhã, treino à tarde.
static func _period_of(lesson: LessonData) -> int:
	if lesson.activity == LessonData.Activity.TREINO:
		return CalendarState.Period.TARDE
	return CalendarState.Period.MANHA


## Os dias da semana do calendário, do Dia 2 em diante e a partir de hoje.
static func _week_days(calendar: CalendarState) -> Array[int]:
	var first := (CalendarRules.week_of(calendar.day) - 1) * CalendarRules.DAYS_PER_WEEK + 1
	var days: Array[int] = []
	for day in range(maxi(first, FIRST_SCHOOL_DAY), first + CalendarRules.DAYS_PER_WEEK):
		if day >= calendar.day:
			days.append(day)
	return days


## O (dia, período) está livre: não é passado (o atual vale) nem bloqueado.
static func _is_slot_open(calendar: CalendarState, blocked: Dictionary, day: int, period: int) -> bool:
	if day == calendar.day and period < calendar.period:
		return false
	return not blocked.has(Vector2i(day, period))


## Retrocesso: tenta cada dia livre para a aula `index` ou pula a aula, e guarda
## em `best` o encaixe com mais aulas. Para assim que todas cabem.
static func _search(fits: Array[Dictionary], index: int, days: Array[int], taken: Dictionary, current: Array[int], best: Dictionary) -> void:
	if best["count"] == fits.size():
		return
	if index == fits.size():
		var count := current.filter(func(day: int) -> bool: return day != 0).size()
		if count > best["count"]:
			best["count"] = count
			best["days"] = current.duplicate()
		return
	for day in days:
		if taken.has(day) or not fits[index]["days"].has(day):
			continue
		taken[day] = true
		current[index] = day
		_search(fits, index + 1, days, taken, current, best)
		taken.erase(day)
		current[index] = 0
		if best["count"] == fits.size():
			return
	current[index] = 0
	_search(fits, index + 1, days, taken, current, best)
