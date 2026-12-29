class_name LessonFlow
extends Node
## Fluxo das aulas e do evento da semana no hub (Story 4.5, T6 e T7), num nó
## próprio para o school_hub.gd não inchar: atividade (quiz ou luta de treino) ->
## resultado -> subida de nível -> 1 período. O hub injeta `enter_combat` e
## `exit_combat` (o mesmo preparo do main.gd). Enquanto o fluxo roda, `is_busy()`
## é verdadeiro e o hub não abre lugar, bolsa, beat nem outro evento.
## Quando uma tela acabou de fechar (ainda saindo da árvore), a próxima abre no
## fim do quadro (`call_deferred`): o diálogo que fecha ainda está na árvore
## dentro do próprio `chosen`.

## O fluxo terminou (a aula, o evento ou a distribuição de pontos acabou).
signal finished

const Loc := preload("res://common/loc.gd")
const QuizUiScript := preload("res://scenes/lessons/quiz_ui.gd")
const LevelUpUiScript := preload("res://scenes/student/student_level_up_ui.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const TrainingFightScript := preload("res://scenes/common/training_fight.gd")
const WarningServiceScript := preload("res://systems/calendar/warning_service.gd")
const TrialShopScript := preload("res://scenes/trials/trial_shop_ui.gd")

## Preparo do hub para uma luta por cima dele e a volta; vazios = nada a fazer.
var enter_combat := Callable()
var exit_combat := Callable()

var _busy := false
## A tela de gastar pontos nas salas (Story 7.2); nula fechada.
var skill_shop: TrialShopScript
## Depois da tela de pontos, o período passa (aula) ou não (chegada com pontos).
var _spend_after_level_up := false


## Textos das Salas: o título e uma linha por aula da semana, por (dia, período).
static func classrooms_text(calendar: CalendarState) -> String:
	var lines: Array[String] = []
	var lessons: Array[ScheduledLesson] = []
	if calendar != null:
		lessons.assign(calendar.lessons)
	lessons.sort_custom(func(a: ScheduledLesson, b: ScheduledLesson) -> bool:
		return a.day < b.day or (a.day == b.day and a.period < b.period))
	for scheduled in lessons:
		lines.append(TranslationServer.translate("CLASSROOMS.LINE").format({
			"weekday": TranslationServer.translate("CALENDAR.WEEKDAY_%d" % CalendarRules.weekday_of(scheduled.day)),
			"period": TranslationServer.translate("CALENDAR.PERIOD_%d" % scheduled.period),
			"lesson": _lesson_name(scheduled.lesson_id),
			"kind": _kind_text(scheduled),
			"status": TranslationServer.translate("CLASSROOMS.STATUS_%d" % scheduled.status)}))
	if lines.is_empty():
		lines.append(TranslationServer.translate("CLASSROOMS.NONE"))
	return "%s\n\n%s" % [TranslationServer.translate("CLASSROOMS.TITLE"), "\n".join(lines)]


static func _lesson_name(lesson_id: StringName) -> String:
	if not ContentDB.has_lesson(lesson_id):
		return String(lesson_id)
	return TranslationServer.translate(ContentDB.lesson(lesson_id).name_key)


static func _skill_name(skill_id: StringName) -> String:
	if not ContentDB.has_student_skill(skill_id):
		return String(skill_id)
	return TranslationServer.translate(ContentDB.student_skill(skill_id).name_key)


static func _kind_text(scheduled: ScheduledLesson) -> String:
	## A aula da punição (Story 4.6) diz "obrigatória" no lugar de "XP".
	if scheduled.mandatory:
		return TranslationServer.translate("CLASSROOMS.KIND_MANDATORY")
	if scheduled.skill_id == &"":
		return TranslationServer.translate("CLASSROOMS.KIND_XP")
	return TranslationServer.translate("CLASSROOMS.KIND_SKILL").format({"skill": _skill_name(scheduled.skill_id)})


## Quanto custa faltar a estas aulas e onde o contador chegaria: {"cost", "total",
## "limit", "seizes"}. Só as aulas comuns custam (a obrigatória estica a punição) e,
## com a punição em curso, nada soma. O custo nunca passa do que falta até o limite:
## a décima começa a punição e apaga as outras aulas pendentes. `total` para no
## limite; `seizes` diz se o limite seria alcançado, isto é, se a escola recolheria
## as criaturas.
static func absence_cost(calendar: CalendarState, lessons: Array[ScheduledLesson]) -> Dictionary:
	var config := BalanceConfig.current()
	var count := 0
	for lesson in lessons:
		if not lesson.mandatory:
			count += 1
	var current := calendar.warnings if calendar != null else 0
	var cost := 0
	if not WarningServiceScript.is_punished(calendar):
		cost = clampi(count * config.warnings_per_absence, 0, maxi(config.warnings_limit - current, 0))
	var reached := current + cost
	return {"cost": cost, "total": mini(reached, config.warnings_limit), "limit": config.warnings_limit,
			"seizes": cost > 0 and reached >= config.warnings_limit}


## O texto do aviso antes de faltar às `lessons` (pendentes que o tempo vai engolir):
## as comuns dizem o custo e o total, a obrigatória diz que a punição aumenta.
static func skip_warning_text(calendar: CalendarState, lessons: Array[ScheduledLesson]) -> String:
	var normal: Array[ScheduledLesson] = []
	var mandatory: Array[ScheduledLesson] = []
	for lesson in lessons:
		(mandatory if lesson.mandatory else normal).append(lesson)
	var parts: Array[String] = []
	var info := absence_cost(calendar, normal)
	if info["cost"] > 0:
		var plural := "" if info["cost"] == 1 else "_PLURAL"
		var key := ("WARNING.LOSE_LESSON" if normal.size() == 1 else "WARNING.LOSE_LESSONS") + plural
		var text := TranslationServer.translate(key).format({
			"lesson": _lesson_name(normal[0].lesson_id), "n": normal.size(), "lessons": _lesson_names(normal),
			"cost": info["cost"], "total": info["total"], "limit": info["limit"]})
		if info["seizes"]:
			text += " " + TranslationServer.translate("WARNING.SEIZE")
		parts.append(text)
	if not mandatory.is_empty():
		var key := "WARNING.LOSE_MANDATORY" if mandatory.size() == 1 else "WARNING.LOSE_MANDATORY_MANY"
		parts.append(TranslationServer.translate(key).format({
			"lesson": _lesson_name(mandatory[0].lesson_id), "n": mandatory.size(), "lessons": _lesson_names(mandatory)}))
	return " ".join(parts)


static func _lesson_names(lessons: Array[ScheduledLesson]) -> String:
	var names: Array[String] = []
	for lesson in lessons:
		names.append(_lesson_name(lesson.lesson_id))
	return ", ".join(names)


func is_busy() -> bool:
	return _busy


## As Salas: a lista da semana, com "Assistir" quando há aula agora e, depois da
## primeira maestria, a compra de skill com pontos de Provação (no fim, para não
## ficar no caminho de quem veio para a aula).
## `extra_label`/`extra_action` é uma escolha a mais, no fim da lista (o documento
## que está nas salas, Story 10.6).
func open_classrooms(extra_label: String = "", extra_action: Callable = Callable()) -> void:
	if _busy or GameState.player == null:
		return
	var calendar := GameState.player.calendar
	var current := LessonService.current_lesson(calendar)
	var options: Array[String] = [tr("COMMON.OK")]
	if current != null:
		options = [tr("CLASSROOMS.ATTEND"), tr("COMMON.CANCEL")]
	var points_index := -2
	if GameState.player.student != null and TrialPoints.has_record(GameState.player):
		points_index = options.size()
		options.append(tr("TRIAL.BUTTON.POINTS").format({"n": TrialPoints.balance(GameState.player)}))
	var extra_index := -2
	if extra_label != "":
		extra_index = options.size()
		options.append(extra_label)
	OverworldUiScript.open_choice(self, classrooms_text(calendar), options,
			func(index: int) -> void:
				if index == extra_index:
					extra_action.call()
				else:
					_on_classrooms_dialog_chosen(index, current, points_index))


## Começa a aula. Recusa se há outro fluxo, se a aula é nula ou já passou.
func start_lesson(scheduled: ScheduledLesson) -> void:
	if _busy or scheduled == null or scheduled.status != ScheduledLesson.Status.PENDENTE:
		return
	if GameState.player == null or not ContentDB.has_lesson(scheduled.lesson_id):
		return
	_busy = true
	var lesson := ContentDB.lesson(scheduled.lesson_id)
	if lesson.activity == LessonData.Activity.TREINO:
		_start_training(scheduled)
		return
	var quiz: QuizUi = QuizUiScript.new()
	add_child(quiz)
	quiz.finished.connect(_on_quiz_finished.bind(scheduled))
	quiz.open(lesson, Dice.world)


## Chegando no hub com pontos de atributo pendentes: abre a tela de distribuição
## (não gasta período). false se não havia o que abrir ou o fluxo está ocupado.
func open_level_up() -> bool:
	if _busy or GameState.player == null:
		return false
	_spend_after_level_up = false
	if not _open_level_up_screen():
		return false
	_busy = true
	return true


## O período do evento chegou: oferece participar (e, havendo aula agora, escolher
## entre os dois). Qualquer resposta marca o evento como respondido.
func start_event(scheduled: ScheduledEvent) -> void:
	if _busy or scheduled == null or scheduled.done or GameState.player == null:
		return
	## Evento ou item que saiu do conteúdo: não há o que oferecer, então passa em silêncio.
	if not ContentDB.has_school_event(scheduled.event_id) \
			or not ContentDB.has_item(ContentDB.school_event(scheduled.event_id).item_id):
		LessonService.decline_event(scheduled)
		return
	_busy = true
	var event_data := ContentDB.school_event(scheduled.event_id)
	var text := "%s\n\n%s" % [tr(event_data.title_key), tr(event_data.text_key)]
	var ids: Array[StringName] = []
	var labels: Array[String] = []
	var lesson := LessonService.current_lesson(GameState.player.calendar)
	if lesson != null:
		text += "\n\n" + tr("EVENT.ALSO_LESSON").format({"lesson": _lesson_name(lesson.lesson_id)})
		## Ir ao evento é faltar à aula: o custo vem junto da pergunta (Story 4.6).
		var absence := absence_cost(GameState.player.calendar, [lesson] as Array[ScheduledLesson])
		if absence["cost"] > 0:
			var plural := "" if absence["cost"] == 1 else "_PLURAL"
			text += " " + tr("EVENT.ALSO_COST" + plural).format({
				"cost": absence["cost"], "total": absence["total"], "limit": absence["limit"]})
			if absence["seizes"]:
				text += " " + tr("WARNING.SEIZE")
		ids = [&"event", &"lesson", &"neither"]
		labels = [tr("EVENT.GO_EVENT"), tr("EVENT.GO_LESSON"), tr("EVENT.NEITHER")]
	else:
		ids = [&"event", &"neither"]
		labels = [tr("EVENT.JOIN"), tr("EVENT.SKIP")]
	OverworldUiScript.open_choice(self, text, labels, _on_event_dialog_chosen.bind(scheduled, ids))


# --- Aula ---

func _on_classrooms_dialog_chosen(index: int, current: ScheduledLesson, points_index: int) -> void:
	if index == points_index:
		_open_skill_shop.call_deferred()
	elif current != null and index == 0:
		start_lesson.call_deferred(current)


## Comprar skill não gasta período nem conta como aula.
func _open_skill_shop() -> void:
	if _busy or GameState.player == null:
		return
	_busy = true
	skill_shop = TrialShopScript.new()
	add_child(skill_shop)
	skill_shop.closed.connect(_on_skill_shop_closed)
	skill_shop.open_for(GameState.player, TrialShopScript.Mode.SKILLS)


func _on_skill_shop_closed() -> void:
	skill_shop.queue_free()
	skill_shop = null
	_end()


func _on_quiz_finished(correct: int, scheduled: ScheduledLesson) -> void:
	_apply.call_deferred(scheduled, correct, false)


## A luta de treino (TrainingFight): um selvagem do maior nível do time. Sem
## criatura ou sem inimigo possível, não abre luta: conta como não vencida.
func _start_training(scheduled: ScheduledLesson) -> void:
	var team: Array[CreatureData] = GameState.player.inventory.tamed_creatures
	var enemy := _pick_enemy(team)
	if enemy == null:
		_apply(scheduled, 0, false)
		return
	var enemies: Array[CreatureData] = [enemy]
	TrainingFightScript.start(self, enemies, enter_combat, exit_combat, _on_training_ended.bind(scheduled))


## Espécies do pool selvagem de nível de modelo até o MAIOR nível do time (se
## nenhuma, as de menor nível), sorteadas no Dice.world, criadas nesse maior nível.
## O time todo luta, então o inimigo não pode seguir só a 1ª criatura. A fábrica não
## desce abaixo do nível do modelo: um time todo Nv 1 enfrenta o menor modelo (Nv 2).
## null sem criatura no time ou sem espécie válida.
func _pick_enemy(team: Array[CreatureData]) -> CreatureData:
	if team.is_empty():
		return null
	var level := 0
	for creature in team:
		level = maxi(level, creature.level)
	var fitting: Array[StringName] = []
	var lowest: Array[StringName] = []
	var lowest_level := 0
	for id in BalanceConfig.current().wild_species_pool:
		var template := ContentDB.species(id)
		if template == null:
			continue
		if template.level <= level:
			fitting.append(id)
		if lowest.is_empty() or template.level < lowest_level:
			lowest = [id]
			lowest_level = template.level
		elif template.level == lowest_level:
			lowest.append(id)
	var pool := fitting if not fitting.is_empty() else lowest
	if pool.is_empty():
		return null
	return CreatureFactory.from_species(pool[Dice.world.randi_range(0, pool.size() - 1)], level)


func _on_training_ended(won: bool, scheduled: ScheduledLesson) -> void:
	_apply(scheduled, 0, won)


## Aplica o resultado, mostra o texto e segue: subida de nível (se houver) e 1
## período. O tempo só passa no fim.
func _apply(scheduled: ScheduledLesson, correct: int, won: bool) -> void:
	var result := LessonService.complete(GameState.player, scheduled, correct, won, Dice.world)
	var lines := _result_lines(scheduled, result, correct, won)
	OverworldUiScript.open_choice(self, "\n".join(lines), [tr("COMMON.OK")], _on_result_dialog_chosen)


func _result_lines(scheduled: ScheduledLesson, result: Dictionary, correct: int, won: bool) -> Array[String]:
	var lines: Array[String] = []
	var training := ContentDB.has_lesson(scheduled.lesson_id) \
			and ContentDB.lesson(scheduled.lesson_id).activity == LessonData.Activity.TREINO
	var skill_id: StringName = result["skill_id"]
	## XP 0 numa aula de XP: nível máximo (com aluno) ou sem aluno; não diz "Ganhei 0".
	var suffix := "" if result["xp"] > 0 else ("_MAX" if GameState.player.student != null else "_BARE")
	if skill_id != &"":
		var skill := _skill_name(skill_id)
		if result["learned"]:
			lines.append(tr("LESSON_FLOW.SKILL_LEARNED").format({"skill": skill}))
		else:
			var key := "LESSON_FLOW.SKILL_MISSED_TRAINING" if training else "LESSON_FLOW.SKILL_MISSED_QUIZ"
			lines.append(tr(key).format({"skill": skill}))
	elif training:
		var key := "LESSON_FLOW.TRAINING_WON" if won else "LESSON_FLOW.TRAINING_LOST"
		lines.append(tr(key + suffix).format({"xp": result["xp"]}))
	else:
		var key := "LESSON_FLOW.QUIZ_XP" if suffix == "" else "LESSON_FLOW.QUIZ" + suffix
		lines.append(tr(key).format({"correct": correct, "total": LessonData.QUESTION_COUNT, "xp": result["xp"]}))
	if result["levels"] > 0 and GameState.player.student != null:
		lines.append(tr("LESSON_FLOW.LEVEL_UP").format({"n": GameState.player.student.level}))
	return lines


func _on_result_dialog_chosen(_index: int) -> void:
	_after_result.call_deferred()


func _after_result() -> void:
	_spend_after_level_up = true
	if not _open_level_up_screen():
		_spend_period()


## Abre a distribuição de pontos do aluno, se há pontos. false se não abriu.
func _open_level_up_screen() -> bool:
	var student := GameState.player.student if GameState.player != null else null
	if student == null or student.pending_attribute_points <= 0:
		return false
	var screen: StudentLevelUpUi = LevelUpUiScript.new()
	add_child(screen)
	if not screen.open(student):
		screen.queue_free()
		return false
	screen.closed.connect(_on_level_up_ui_closed)
	return true


func _on_level_up_ui_closed() -> void:
	if _spend_after_level_up:
		_spend_period()
	else:
		_end()


func _spend_period() -> void:
	Calendar.advance_period(GameState.player)
	_end()


func _end() -> void:
	_spend_after_level_up = false
	_busy = false
	finished.emit()


# --- Evento ---

## `ids` é paralelo aos botões: &"event" participa, &"lesson" vai à aula, o resto
## (&"neither", ou cancelar) deixa passar sem gastar período.
func _on_event_dialog_chosen(index: int, scheduled: ScheduledEvent, ids: Array[StringName]) -> void:
	var choice: StringName = ids[index] if index >= 0 and index < ids.size() else &"neither"
	match choice:
		&"event":
			_join_event(scheduled)
		&"lesson":
			LessonService.decline_event(scheduled)
			var lesson := LessonService.current_lesson(GameState.player.calendar)
			_end()
			start_lesson.call_deferred(lesson)
		_:
			LessonService.decline_event(scheduled)
			_end()


func _join_event(scheduled: ScheduledEvent) -> void:
	var event_data := ContentDB.school_event(scheduled.event_id)
	## Sem nada a entregar, o evento acaba aqui e o período não passa.
	if not LessonService.take_event(GameState.player, scheduled):
		_end()
		return
	var item := ContentDB.item(event_data.item_id)
	var text := tr("EVENT.REWARD").format({"amount": maxi(1, event_data.item_amount), "item": Loc.t(item.item_name)})
	## O diálogo da escolha ainda está na árvore (estamos dentro do `chosen` dele).
	_open_event_reward.call_deferred(text, ItemIcon.of(item))


func _open_event_reward(text: String, icon: Texture2D) -> void:
	OverworldUiScript.open_choice(self, text, [tr("COMMON.OK")], _on_event_reward_dialog_chosen).show_icons([icon])


func _on_event_reward_dialog_chosen(_index: int) -> void:
	_after_event.call_deferred()


func _after_event() -> void:
	_spend_period()
