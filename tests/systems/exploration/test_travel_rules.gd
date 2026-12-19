extends GdUnitTestSuite
## TravelRules (Story 4.3, T1): uma exploração por dia (can_leave e mark_left)
## e quantos períodos a volta gasta (return_steps: 1 + 1 se o dia não tem aula).

var calendar: CalendarState


func before_test() -> void:
	calendar = CalendarState.new()


func test_can_leave_on_a_fresh_calendar() -> void:
	var result := TravelRules.can_leave(calendar)
	assert_bool(result["ok"]).is_true()
	assert_str(result["error"]).is_empty()


func test_cannot_leave_twice_the_same_day() -> void:
	TravelRules.mark_left(calendar)
	var result := TravelRules.can_leave(calendar)
	assert_bool(result["ok"]).is_false()
	assert_str(result["error"]).is_equal(TravelRules.ERR_ALREADY_EXPLORED)


func test_can_leave_again_on_the_next_day() -> void:
	TravelRules.mark_left(calendar)
	calendar.day = 2
	assert_bool(TravelRules.can_leave(calendar)["ok"]).is_true()


func test_mark_left_records_the_day() -> void:
	calendar.day = 4
	TravelRules.mark_left(calendar)
	assert_int(calendar.last_exploration_day).is_equal(4)


func test_return_steps_is_two_without_class() -> void:
	assert_bool(TravelRules.has_class_today(calendar)).is_false()
	assert_int(TravelRules.return_steps(calendar)).is_equal(2)


func test_return_steps_is_one_on_a_class_day() -> void:
	calendar.day = 3
	var lesson := ScheduledLesson.new()
	lesson.day = 3
	lesson.lesson_id = &"historia"
	calendar.lessons.append(lesson)
	assert_bool(TravelRules.has_class_today(calendar)).is_true()
	assert_int(TravelRules.return_steps(calendar)).is_equal(1)
	lesson.status = ScheduledLesson.Status.PERDIDA
	assert_int(TravelRules.return_steps(calendar)).is_equal(1)
	calendar.day = 4
	assert_int(TravelRules.return_steps(calendar)).is_equal(2)


func test_has_class_today_with_null_calendar_is_false() -> void:
	assert_bool(TravelRules.has_class_today(null)).is_false()


func test_mark_returned_records_the_arrival_day() -> void:
	calendar.day = 2
	TravelRules.mark_returned(calendar)
	assert_int(calendar.last_exploration_day).is_equal(2)
	assert_bool(TravelRules.can_leave(calendar)["ok"]).is_false()


func test_has_living_team() -> void:
	var inventory := InventoryData.new()
	assert_bool(TravelRules.has_living_team(inventory)).is_false()
	var creature := CreatureFactory.from_species(&"lobo_negro_do_mar")
	inventory.tamed_creatures.append(creature)
	assert_bool(TravelRules.has_living_team(inventory)).is_true()
	creature.vida.current_value = 0
	assert_bool(TravelRules.has_living_team(inventory)).is_false()
	assert_bool(TravelRules.has_living_team(null)).is_false()


func test_detained_error_key_is_stable() -> void:
	assert_str(TravelRules.ERR_DETAINED).is_equal("travel.detained")
