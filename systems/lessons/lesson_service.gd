class_name LessonService
extends RefCounted
## Serviço das aulas (Story 4.5, T3): gera a grade da semana no PlayerData, diz
## qual aula vale agora, monta o quiz, aplica o resultado da aula e o evento da
## semana. Só static e sem nó: o tempo passa pelo autoload Calendar, e nada aqui
## avança o relógio (quem chama gasta o período). `data` nulo não quebra.


## Gera a grade e o evento da semana atual, uma vez por semana. false se não há
## jogador ou a semana já tem grade. `rng` nulo usa o Dice.world (a grade não
## mexe no RNG do combate).
static func ensure_schedule(data: PlayerData, rng: RandomNumberGenerator = null) -> bool:
	if data == null:
		return false
	Hatchery.ensure_state(data)
	var calendar := data.calendar
	var week := CalendarRules.week_of(calendar.day)
	if calendar.schedule_week == week:
		return false
	if rng == null:
		rng = Dice.world
	if WarningService.is_detained(calendar):
		## Punição em curso no 1º dia da semana (Story 4.6): só as aulas obrigatórias
		## e nenhum evento. A semana seguinte ao fim da punição volta à grade normal.
		calendar.lessons = [] as Array[ScheduledLesson]
		calendar.week_event = null
		calendar.schedule_week = week
		var week_first := (week - 1) * CalendarRules.DAYS_PER_WEEK + 1
		var week_last := week * CalendarRules.DAYS_PER_WEEK
		add_mandatory_lessons(data, maxi(calendar.day, week_first), mini(week_last, calendar.detention_until), rng)
		Log.info("calendar", "Grade da punição, semana %d: %s" % [week, _describe(calendar.lessons)])
		return true
	var blocked := StoryDirector.blocked_slots(data)
	var lessons := ScheduleGenerator.generate(calendar, ContentDB.lessons(), _teachable_skills(data.student), blocked, rng)
	calendar.lessons = lessons
	calendar.schedule_week = week
	calendar.week_event = ScheduleGenerator.pick_event(calendar, lessons, ContentDB.school_events(), blocked, BalanceConfig.current().school_event_lesson_chance, rng)
	Log.info("calendar", "Grade da semana %d: %s" % [week, _describe(lessons)])
	## No meio da semana faltam vagas naturalmente; só a semana inteira merece aviso.
	var whole_week := CalendarRules.weekday_of(calendar.day) == 0 and calendar.period == CalendarState.Period.MANHA
	if whole_week and lessons.size() < ScheduleGenerator.LESSONS_PER_WEEK:
		Log.warn("calendar", "Semana %d com só %d de %d aulas (sem vagas)" % [week, lessons.size(), ScheduleGenerator.LESSONS_PER_WEEK])
	return true


## Junta à grade da semana as aulas obrigatórias dos dias `first_day` a `last_day`
## (Story 4.6) e mantém a ordem por (dia, período). `rng` nulo usa o Dice.world.
## Devolve as aulas que entraram. Não mexe em dia sem vaga nem fora da grade.
static func add_mandatory_lessons(data: PlayerData, first_day: int, last_day: int, rng: RandomNumberGenerator = null) -> Array[ScheduledLesson]:
	var added: Array[ScheduledLesson] = []
	if data == null or data.calendar == null or first_day > last_day:
		return added
	if rng == null:
		rng = Dice.world
	var calendar := data.calendar
	added = ScheduleGenerator.generate_mandatory(calendar, ContentDB.lessons(), first_day, last_day, StoryDirector.blocked_slots(data), rng)
	calendar.lessons.append_array(added)
	calendar.lessons.sort_custom(func(a: ScheduledLesson, b: ScheduledLesson) -> bool:
		return a.day * CalendarRules.PERIOD_COUNT + a.period < b.day * CalendarRules.PERIOD_COUNT + b.period)
	return added


## As aulas pendentes que o aluno perde se deixar `steps` períodos passarem: as do
## período atual e dos `steps - 1` seguintes, virando o dia se for o caso.
static func lessons_at_risk(calendar: CalendarState, steps: int) -> Array[ScheduledLesson]:
	var result: Array[ScheduledLesson] = []
	if calendar == null:
		return result
	var start := calendar.day * CalendarRules.PERIOD_COUNT + calendar.period
	for offset in steps:
		var slot := start + offset
		var lesson := lesson_at(calendar, slot / CalendarRules.PERIOD_COUNT, slot % CalendarRules.PERIOD_COUNT)
		if lesson != null and lesson.status == ScheduledLesson.Status.PENDENTE:
			result.append(lesson)
	return result


## A aula da grade no (dia, período), em qualquer situação; null se não há.
static func lesson_at(calendar: CalendarState, day: int, period: int) -> ScheduledLesson:
	if calendar == null:
		return null
	for lesson in calendar.lessons:
		if lesson.day == day and lesson.period == period:
			return lesson
	return null


## A aula que o aluno pode assistir agora: a PENDENTE do (dia, período) atual.
static func current_lesson(calendar: CalendarState) -> ScheduledLesson:
	if calendar == null:
		return null
	var lesson := lesson_at(calendar, calendar.day, calendar.period)
	if lesson != null and lesson.status == ScheduledLesson.Status.PENDENTE:
		return lesson
	return null


## O evento da semana, se ainda não foi respondido e é do (dia, período) atual.
static func current_event(calendar: CalendarState) -> ScheduledEvent:
	if calendar == null or calendar.week_event == null:
		return null
	var event := calendar.week_event
	if event.done or event.day != calendar.day or event.period != calendar.period:
		return null
	return event


## Há aula na grade neste dia, assistida, perdida ou pendente.
static func has_class_on(calendar: CalendarState, day: int) -> bool:
	if calendar == null:
		return false
	for lesson in calendar.lessons:
		if lesson.day == day:
			return true
	return false


## O período está acabando sem o aluno ter ido: a aula pendente dele vira
## PERDIDA e é devolvida (null se não havia). Quem chama emite o sinal.
static func mark_missed(calendar: CalendarState) -> ScheduledLesson:
	var lesson := current_lesson(calendar)
	if lesson != null:
		lesson.status = ScheduledLesson.Status.PERDIDA
	return lesson


## As 3 perguntas da disciplina em ordem embaralhada. Cada uma é
## {"question": chave, "answers": 3 chaves em ordem embaralhada, "right": índice
## da certa em "answers"}. A certa é sempre a "A" no ui.csv.
static func quiz(lesson: LessonData, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var numbers: Array[int] = []
	for number in range(1, LessonData.QUESTION_COUNT + 1):
		numbers.append(number)
	ScheduleGenerator.shuffle_in_place(numbers, rng)
	var result: Array[Dictionary] = []
	for number in numbers:
		var suffixes := LessonData.ANSWER_SUFFIXES.duplicate()
		ScheduleGenerator.shuffle_in_place(suffixes, rng)
		var answers: Array[String] = []
		for suffix: String in suffixes:
			answers.append(lesson.answer_key(number, suffix))
		result.append({
			"question": lesson.question_key(number),
			"answers": answers,
			"right": suffixes.find("A"),
		})
	return result


## Aplica o resultado da aula e a marca como ASSISTIDA. Só age em aula PENDENTE
## e com jogador; senão devolve zeros. `correct` são os acertos do quiz; `won`,
## a vitória do treino. Devolve {"xp", "levels", "points", "skill_id", "learned"}; `xp` é o
## que o aluno ganhou de fato (0 sem aluno ou no nível máximo). Aula de
## skill que o aluno ainda não conhece ensina só se passou e não dá XP; aula de
## XP, ou de skill já conhecida, dá XP. Não avança o tempo.
static func complete(data: PlayerData, scheduled: ScheduledLesson, correct: int, won: bool, rng: RandomNumberGenerator = null) -> Dictionary:
	var result := {"xp": 0, "levels": 0, "points": 0, "skill_id": &"", "learned": false}
	if data == null or scheduled == null or scheduled.status != ScheduledLesson.Status.PENDENTE:
		return result
	var student := data.student
	var config := BalanceConfig.current()
	var is_training := ContentDB.has_lesson(scheduled.lesson_id) and ContentDB.lesson(scheduled.lesson_id).activity == LessonData.Activity.TREINO
	var hits := clampi(correct, 0, LessonData.QUESTION_COUNT)
	var passed := won if is_training else hits >= LessonData.QUESTION_COUNT
	if scheduled.skill_id != &"" and student != null and not student.known_skills.has(scheduled.skill_id):
		result["skill_id"] = scheduled.skill_id
		if passed:
			result["learned"] = student.learn_skill(scheduled.skill_id)
	else:
		var xp := config.lesson_xp_attend
		if is_training:
			xp = config.lesson_xp_training_win if won else config.lesson_xp_attend
		else:
			## A aula obrigatória da punição não paga bônus: senão renderia mais que a rotina.
			if not scheduled.mandatory:
				xp += config.lesson_xp_per_correct * hits
		if student != null:
			if rng == null:
				rng = Dice.world
			## O que vale é o que o aluno ganhou de fato: no nível máximo o XP trava, e a
			## tela não pode dizer "Ganhei 40 de XP" sem ganhar.
			var before := student.current_xp
			var gained := StudentProgression.add_xp(student, xp, rng, config)
			result["xp"] = student.current_xp - before
			result["levels"] = gained["levels"]
			result["points"] = gained["points"]
	scheduled.status = ScheduledLesson.Status.ASSISTIDA
	GameEvents.lesson_attended.emit(scheduled.lesson_id)
	return result


## O jogador participa do evento: marca como respondido e põe o item na bolsa.
## false se já foi respondido, sem jogador ou se o item saiu do conteúdo.
static func take_event(data: PlayerData, scheduled: ScheduledEvent) -> bool:
	if data == null or scheduled == null or scheduled.done:
		return false
	scheduled.done = true
	if not ContentDB.has_school_event(scheduled.event_id):
		Log.warn("calendar", "Evento %s sem dado: nada a receber" % scheduled.event_id)
		return false
	var event_data := ContentDB.school_event(scheduled.event_id)
	if not ContentDB.has_item(event_data.item_id):
		Log.warn("calendar", "Evento %s com item %s desconhecido" % [event_data.id, event_data.item_id])
		return false
	data.inventory.add_item(ContentDB.item(event_data.item_id), maxi(1, event_data.item_amount))
	return true


## O jogador deixa o evento passar: só marca como respondido.
static func decline_event(scheduled: ScheduledEvent) -> void:
	if scheduled != null:
		scheduled.done = true


## Skills que alguma disciplina ensina e o aluno ainda não conhece. Sem aluno, ou
## com o repertório cheio, nenhuma.
static func _teachable_skills(student: StudentData) -> Array[StringName]:
	var result: Array[StringName] = []
	if student == null or student.known_skills.size() >= StudentData.MAX_KNOWN_SKILLS:
		return result
	var taught := {}
	for lesson in ContentDB.lessons():
		if lesson.skill_id != &"":
			taught[lesson.skill_id] = true
	for skill_id in ContentDB.student_skill_ids():
		if taught.has(skill_id) and not student.known_skills.has(skill_id):
			result.append(skill_id)
	return result


static func _describe(lessons: Array[ScheduledLesson]) -> String:
	if lessons.is_empty():
		return "nenhuma aula"
	var parts: PackedStringArray = []
	for lesson in lessons:
		var text := "dia %d %s" % [lesson.day, "manhã" if lesson.period == CalendarState.Period.MANHA else "tarde"]
		parts.append("%s %s%s" % [text, lesson.lesson_id, " (skill %s)" % lesson.skill_id if lesson.skill_id != &"" else ""])
	return ", ".join(parts)
