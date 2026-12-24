class_name WarningService
extends RefCounted
## Advertências, cota e confisco (Story 4.6, FR37 e FR38). Só static e sem nó: opera
## no CalendarState e no InventoryData do PlayerData recebido e nunca avança o
## tempo. `data` nulo não quebra.
##
## Desenho dos sinais: as regras que mudam o contador (`on_lesson_missed` e
## `add_quota_warning`) NÃO emitem nada. Devolvem o que mudou, num Dictionary
## {"warnings_changed": bool, "detention_started": bool, "detention_extended": bool}, e
## quem chama emite pelo `announce`, com o estado já pronto. O Calendar faz isso
## logo depois do `lesson_missed`; quem chamar `add_quota_warning` de fora do
## Calendar faz o mesmo. O `detention_ended` é a exceção: sai de dentro de
## `choose_creature` e de `finish_without_choice`, que encerram a punição.


## Resultado de uma regra que não mudou nada.
static func _no_change() -> Dictionary:
	return {"warnings_changed": false, "detention_started": false, "detention_extended": false}


## A aula `lesson` acabou de virar perdida, com o calendário ainda no (dia, período)
## dela. Aula obrigatória estica a punição em 1 dia, sem advertência; as outras
## somam `warnings_per_absence`. Durante a punição não soma nem começa outra.
## `rng` nulo usa o Dice.world (sorteia a aula dos dias novos).
static func on_lesson_missed(data: PlayerData, lesson: ScheduledLesson, rng: RandomNumberGenerator = null) -> Dictionary:
	if data == null or data.calendar == null or lesson == null:
		return _no_change()
	if lesson.mandatory:
		return _extend_detention(data, rng)
	return _add_warnings(data, BalanceConfig.current().warnings_per_absence, rng)


## Soma `warnings_per_quota` pela atividade obrigatória que não é aula e foi perdida
## (FR37). Nada no jogo a chama ainda. Devolve o mesmo que `on_lesson_missed`;
## quem chama emite os sinais com `announce`.
static func add_quota_warning(data: PlayerData, rng: RandomNumberGenerator = null) -> Dictionary:
	if data == null or data.calendar == null:
		return _no_change()
	return _add_warnings(data, BalanceConfig.current().warnings_per_quota, rng)


## Emite os sinais do que `changes` (devolvido pelas regras acima) diz que mudou:
## `warnings_changed(count)` e, se a punição começou, `detention_started(until_day)`.
static func announce(data: PlayerData, changes: Dictionary) -> void:
	if data == null or data.calendar == null:
		return
	if changes.get("warnings_changed", false):
		GameEvents.warnings_changed.emit(data.calendar.warnings)
	if changes.get("detention_started", false):
		GameEvents.detention_started.emit(data.calendar.detention_until)


## Punição em curso: do dia seguinte à décima advertência até `detention_until`.
static func is_detained(calendar: CalendarState) -> bool:
	return calendar != null and calendar.detention_until > 0 and calendar.day <= calendar.detention_until


## Dias de punição que faltam (Story 4.6; o hub e o Caderno leem daqui). A punição
## começa no dia seguinte à décima advertência, então `detention_until - day` já conta os dias futuros; hoje entra
## com +1 só se já é dia de punição, o que se vê pela aula obrigatória na grade
## (cada dia de punição tem uma). Sem calendário ou sem punição, 0.
static func detention_days_left(calendar: CalendarState) -> int:
	if calendar == null or calendar.detention_until <= 0:
		return 0
	var left := calendar.detention_until - calendar.day
	for lesson in calendar.lessons:
		if lesson.mandatory and lesson.day == calendar.day:
			left += 1
			break
	return maxi(left, 0)


## A punição acabou e falta o jogador escolher a criatura que volta.
static func must_choose_creature(calendar: CalendarState) -> bool:
	return calendar != null and calendar.detention_until > 0 and calendar.day > calendar.detention_until


## Um dos dois: em punição ou esperando a escolha. É a guarda do cais e da chocadeira.
static func is_punished(calendar: CalendarState) -> bool:
	return calendar != null and calendar.detention_until > 0


## O jogador escolhe a criatura confiscada que volta: ela é curada e entra no time
## (que está vazio). As outras continuam confiscadas. Zera advertências e punição
## e emite `detention_ended`. false se não há escolha pendente ou a criatura não
## está entre as confiscadas.
static func choose_creature(data: PlayerData, creature: CreatureData) -> bool:
	if data == null or data.calendar == null or data.inventory == null or creature == null:
		return false
	if not must_choose_creature(data.calendar) or not data.inventory.seized_creatures.has(creature):
		return false
	data.inventory.seized_creatures.erase(creature)
	Stable.heal(creature)
	Stable.receive(data.inventory, creature)
	_end_detention(data.calendar)
	return true


## Encerra a punição quando a escolha está pendente mas não há criatura confiscada
## (save com a lista perdida, por exemplo): zera tudo e emite `detention_ended`.
## false se não há escolha pendente ou ainda há o que escolher.
static func finish_without_choice(data: PlayerData) -> bool:
	if data == null or data.calendar == null or data.inventory == null:
		return false
	if not must_choose_creature(data.calendar) or not data.inventory.seized_creatures.is_empty():
		return false
	_end_detention(data.calendar)
	return true


## O ano letivo mudou entre `old_day` e o dia atual: zera as advertências, a menos
## que haja punição em curso (o contador fica travado até a escolha). true se
## havia advertências e zerou, para quem chama emitir `warnings_changed(0)`.
static func reset_school_year(calendar: CalendarState, old_day: int) -> bool:
	if calendar == null or is_punished(calendar):
		return false
	if CalendarRules.school_year_of(calendar.day) == CalendarRules.school_year_of(old_day):
		return false
	var had_warnings := calendar.warnings > 0
	calendar.warnings = 0
	calendar.warnings_seen = 0
	return had_warnings


static func _add_warnings(data: PlayerData, amount: int, rng: RandomNumberGenerator) -> Dictionary:
	var calendar := data.calendar
	var result := _no_change()
	if is_punished(calendar) or amount <= 0:
		return result
	var limit := BalanceConfig.current().warnings_limit
	var before := calendar.warnings
	calendar.warnings = mini(before + amount, limit)
	result["warnings_changed"] = calendar.warnings != before
	if calendar.warnings >= limit:
		_start_detention(data, rng)
		result["detention_started"] = true
	return result


## A décima advertência, com o calendário ainda no (dia D, período P) que acaba:
## a punição vai de D+1 a D+`detention_days`, a escola recolhe time e estábulo
## (time primeiro), as aulas pendentes e o evento da semana saem e as aulas
## obrigatórias da semana corrente entram.
static func _start_detention(data: PlayerData, rng: RandomNumberGenerator) -> void:
	var calendar := data.calendar
	calendar.detention_until = calendar.day + BalanceConfig.current().detention_days
	calendar.detention_announced = false
	if data.inventory != null:
		var inventory := data.inventory
		for list in [inventory.tamed_creatures, inventory.stable_creatures]:
			for creature: CreatureData in list:
				if creature != null and not inventory.seized_creatures.has(creature):
					inventory.seized_creatures.append(creature)
		## Os mesmos Arrays, esvaziados: quem guardou a referência não fica com a lista velha.
		inventory.tamed_creatures.clear()
		inventory.stable_creatures.clear()
	for i in range(calendar.lessons.size() - 1, -1, -1):
		if calendar.lessons[i].status == ScheduledLesson.Status.PENDENTE:
			calendar.lessons.remove_at(i)
	if calendar.week_event != null and not calendar.week_event.done:
		calendar.week_event = null
	var week := CalendarRules.week_of(calendar.day)
	if calendar.schedule_week == week:
		var week_last := week * CalendarRules.DAYS_PER_WEEK
		LessonService.add_mandatory_lessons(data, calendar.day + 1, mini(week_last, calendar.detention_until), rng)
	Log.info("calendar", "Punição começou: até o dia %d" % calendar.detention_until)


## Faltar à aula obrigatória: a punição ganha 1 dia, e o novo último dia ganha a
## aula dele já se cair na semana da grade; senão ela entra quando a semana virar.
static func _extend_detention(data: PlayerData, rng: RandomNumberGenerator) -> Dictionary:
	var calendar := data.calendar
	var result := _no_change()
	if calendar.detention_until <= 0:
		return result
	calendar.detention_until += 1
	result["detention_extended"] = true
	var new_last := calendar.detention_until
	if CalendarRules.week_of(new_last) == calendar.schedule_week:
		var has_lesson := false
		for lesson in calendar.lessons:
			if lesson.day == new_last:
				has_lesson = true
		if not has_lesson:
			LessonService.add_mandatory_lessons(data, new_last, new_last, rng)
	return result


static func _end_detention(calendar: CalendarState) -> void:
	calendar.warnings = 0
	calendar.warnings_seen = 0
	calendar.detention_until = 0
	calendar.detention_announced = false
	GameEvents.detention_ended.emit()
