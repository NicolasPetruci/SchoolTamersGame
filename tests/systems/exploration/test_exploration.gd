extends GdUnitTestSuite
## Exploration (Story 4.3, T1): sair (uma vez por dia), voltar (avança os
## períodos da viagem) e desmaiar (acorda na manhã seguinte, com o time e o
## estábulo curados). Usa um PlayerData próprio, sem mexer no GameState.player.

const T := CreatureType.Type
const P := CalendarState.Period

var data: PlayerData


func before_test() -> void:
	data = PlayerData.new()
	## Sair exige ao menos uma criatura do time com vida (revisão da 4.3).
	data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))


func test_leave_on_a_new_day_is_ok_and_marks_the_day() -> void:
	var result := Exploration.leave(data)
	assert_bool(result["ok"]).is_true()
	assert_int(data.calendar.last_exploration_day).is_equal(data.calendar.day)


func test_second_leave_the_same_day_is_refused_and_changes_nothing() -> void:
	Exploration.leave(data)
	data.calendar.period = P.TARDE
	var before := data.calendar.last_exploration_day
	var result := Exploration.leave(data)
	assert_bool(result["ok"]).is_false()
	assert_str(result["error"]).is_equal(TravelRules.ERR_ALREADY_EXPLORED)
	assert_int(data.calendar.last_exploration_day).is_equal(before)
	assert_int(data.calendar.period).is_equal(P.TARDE)
	assert_int(data.calendar.day).is_equal(1)


func test_leave_does_not_change_the_clock() -> void:
	data.calendar.period = P.TARDE
	Exploration.leave(data)
	assert_int(data.calendar.day).is_equal(1)
	assert_int(data.calendar.period).is_equal(P.TARDE)


func test_leave_in_the_morning_and_come_back_is_the_night_of_the_same_day() -> void:
	Exploration.leave(data)
	Exploration.come_back(data)
	assert_int(data.calendar.day).is_equal(1)
	assert_int(data.calendar.period).is_equal(P.NOITE)


func test_come_back_on_a_class_day_spends_one_period() -> void:
	data.calendar.day = 3
	var lesson := ScheduledLesson.new()
	lesson.day = 3
	lesson.period = P.TARDE
	lesson.lesson_id = &"historia"
	data.calendar.lessons.append(lesson)
	Exploration.leave(data)
	Exploration.come_back(data)
	assert_int(data.calendar.day).is_equal(3)
	assert_int(data.calendar.period).is_equal(P.TARDE)


func test_leave_at_night_and_come_back_is_the_afternoon_of_the_next_day() -> void:
	data.calendar.period = P.NOITE
	Exploration.leave(data)
	Exploration.come_back(data)
	assert_int(data.calendar.day).is_equal(2)
	assert_int(data.calendar.period).is_equal(P.TARDE)


func test_come_back_counts_the_arrival_day_as_explored() -> void:
	## Sai à noite do dia 1 e volta na tarde do dia 2: o dia 2 já conta como
	## explorado, então só se sai de novo no dia 3 (revisão da 4.3).
	data.calendar.period = P.NOITE
	Exploration.leave(data)
	Exploration.come_back(data)
	assert_int(data.calendar.day).is_equal(2)
	assert_int(data.calendar.last_exploration_day).is_equal(2)
	var same_day := Exploration.leave(data)
	assert_bool(same_day["ok"]).is_false()
	assert_str(same_day["error"]).is_equal(TravelRules.ERR_ALREADY_EXPLORED)
	Calendar.advance_to_next_day(data)
	assert_int(data.calendar.day).is_equal(3)
	assert_bool(Exploration.leave(data)["ok"]).is_true()


func test_leave_with_the_whole_team_fallen_is_refused_without_marking_the_day() -> void:
	data.inventory.tamed_creatures[0].vida.current_value = 0
	var result := Exploration.leave(data)
	assert_bool(result["ok"]).is_false()
	assert_str(result["error"]).is_equal(TravelRules.ERR_TEAM_EXHAUSTED)
	assert_int(data.calendar.last_exploration_day).is_equal(0)


func test_leave_without_any_creature_is_refused() -> void:
	data.inventory.tamed_creatures.clear()
	var result := Exploration.leave(data)
	assert_str(result["error"]).is_equal(TravelRules.ERR_TEAM_EXHAUSTED)


func test_one_living_creature_is_enough_to_leave() -> void:
	data.inventory.tamed_creatures[0].vida.current_value = 0
	data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"serpente_basilisco"))
	assert_bool(Exploration.leave(data)["ok"]).is_true()


func test_come_back_counts_an_incubated_egg_once() -> void:
	data.calendar.period = P.NOITE
	var egg := EggFactory.from_species(&"lobo_negro_do_mar")
	Hatchery.add_egg(data.hatchery, egg)
	Hatchery.rent(data.hatchery, T.BESTAS)
	Hatchery.place(data.hatchery, egg, T.BESTAS)
	var before := egg.days_left
	Exploration.leave(data)
	Exploration.come_back(data)
	assert_int(egg.days_left).is_equal(before - 1)


func test_faint_wakes_up_next_morning_with_team_and_stable_healed() -> void:
	data.calendar.day = 3
	data.calendar.period = P.TARDE
	var fallen := CreatureFactory.from_species(&"lobo_negro_do_mar")
	fallen.vida.current_value = 0
	var stored := CreatureFactory.from_species(&"serpente_basilisco")
	stored.vida.current_value = 0
	data.inventory.tamed_creatures.append(fallen)
	data.inventory.stable_creatures.append(stored)
	Exploration.faint(data)
	assert_int(data.calendar.day).is_equal(4)
	assert_int(data.calendar.period).is_equal(P.MANHA)
	assert_int(fallen.vida.current_value).is_equal(fallen.vida.max_value)
	assert_int(stored.vida.current_value).is_equal(stored.vida.max_value)


## A décima advertência vem do tempo que o desmaio faz passar: a escola recolhe quem
## já está curado, não quem caiu na região.
func test_faint_that_starts_the_detention_seizes_the_creatures_already_healed() -> void:
	data.calendar.day = 3
	data.calendar.period = P.TARDE
	data.calendar.schedule_week = CalendarRules.week_of(3)
	data.calendar.warnings = 9
	var lesson := ScheduledLesson.new()
	lesson.day = 3
	lesson.period = P.TARDE
	lesson.lesson_id = &"alquimia"
	data.calendar.lessons.append(lesson)
	var fallen := data.inventory.tamed_creatures[0]
	fallen.vida.current_value = 0
	var stored := CreatureFactory.from_species(&"serpente_basilisco")
	stored.vida.current_value = 0
	data.inventory.stable_creatures.append(stored)
	data.student = StudentData.new()
	data.student.vida = Stat.new(20, 3)
	data.student.vigor = Stat.new(10, 1)
	data.student.energia = Stat.new(8, 0)
	Exploration.faint(data)
	assert_int(data.calendar.detention_until).is_greater(0)
	assert_array(data.inventory.tamed_creatures).is_empty()
	assert_int(data.inventory.seized_creatures.size()).is_equal(2)
	assert_int(fallen.vida.current_value).is_equal(fallen.vida.max_value)
	assert_int(stored.vida.current_value).is_equal(stored.vida.max_value)
	assert_int(data.student.vida.current_value).is_equal(20)


func test_faint_restores_the_student_resources() -> void:
	data.student = StudentData.new()
	data.student.vida = Stat.new(20, 3)
	data.student.vigor = Stat.new(10, 1)
	data.student.energia = Stat.new(8, 0)
	Exploration.faint(data)
	assert_int(data.student.vida.current_value).is_equal(20)
	assert_int(data.student.vigor.current_value).is_equal(10)
	assert_int(data.student.energia.current_value).is_equal(8)


func test_faint_with_null_student_is_safe() -> void:
	data.student = null
	Exploration.faint(data)
	assert_bool(true).is_true()


func test_null_data_is_safe() -> void:
	var result := Exploration.leave(null)
	assert_bool(result["ok"]).is_false()
	Exploration.come_back(null)
	Exploration.faint(null)
	assert_bool(true).is_true()


## Punição em curso (Story 4.6): o cais recusa antes das outras checagens e não marca o dia.
func test_leave_while_detained_is_refused_without_marking_the_day() -> void:
	data.calendar.detention_until = data.calendar.day + 3
	var result := Exploration.leave(data)
	assert_bool(result["ok"]).is_false()
	assert_str(result["error"]).is_equal(TravelRules.ERR_DETAINED)
	assert_int(data.calendar.last_exploration_day).is_equal(0)


func test_leave_while_waiting_for_the_creature_is_refused() -> void:
	data.calendar.day = 5
	data.calendar.detention_until = 4
	var result := Exploration.leave(data)
	assert_str(result["error"]).is_equal(TravelRules.ERR_DETAINED)
	assert_int(data.calendar.last_exploration_day).is_equal(0)


func test_detention_is_checked_before_the_other_refusals() -> void:
	data.calendar.last_exploration_day = data.calendar.day
	data.calendar.detention_until = data.calendar.day + 3
	data.inventory.tamed_creatures[0].vida.current_value = 0
	var result := Exploration.leave(data)
	assert_str(result["error"]).is_equal(TravelRules.ERR_DETAINED)


func test_leave_works_again_when_the_detention_is_over() -> void:
	data.calendar.detention_until = 0
	assert_bool(Exploration.leave(data)["ok"]).is_true()
