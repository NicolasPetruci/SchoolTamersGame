extends GdUnitTestSuite
## CalendarRules (Story 4.2, T1): dia/semana/mês e o avanço de período, puros.
## Dia 1 é Segunda; semana de 7 dias; mês de 28 (4 semanas exatas).


func test_week_of_days() -> void:
	assert_int(CalendarRules.week_of(1)).is_equal(1)
	assert_int(CalendarRules.week_of(7)).is_equal(1)
	assert_int(CalendarRules.week_of(8)).is_equal(2)
	assert_int(CalendarRules.week_of(14)).is_equal(2)
	assert_int(CalendarRules.week_of(15)).is_equal(3)


func test_weekday_of_days_0_is_monday() -> void:
	assert_int(CalendarRules.weekday_of(1)).is_equal(0)
	assert_int(CalendarRules.weekday_of(7)).is_equal(6)
	assert_int(CalendarRules.weekday_of(8)).is_equal(0)
	assert_int(CalendarRules.weekday_of(57)).is_equal(0)


func test_month_of_days() -> void:
	assert_int(CalendarRules.month_of(1)).is_equal(1)
	assert_int(CalendarRules.month_of(28)).is_equal(1)
	assert_int(CalendarRules.month_of(29)).is_equal(2)
	assert_int(CalendarRules.month_of(57)).is_equal(3)


func test_day_of_month_days() -> void:
	assert_int(CalendarRules.day_of_month(1)).is_equal(1)
	assert_int(CalendarRules.day_of_month(28)).is_equal(28)
	assert_int(CalendarRules.day_of_month(29)).is_equal(1)
	assert_int(CalendarRules.day_of_month(57)).is_equal(1)


func test_is_week_start_is_true_on_8_15_22_29() -> void:
	assert_bool(CalendarRules.is_week_start(8)).is_true()
	assert_bool(CalendarRules.is_week_start(15)).is_true()
	assert_bool(CalendarRules.is_week_start(22)).is_true()
	assert_bool(CalendarRules.is_week_start(29)).is_true()


func test_is_week_start_is_false_on_day_1_and_other_days() -> void:
	## O dia 1 é o começo do jogo, não uma "nova semana" (o banner não toca).
	assert_bool(CalendarRules.is_week_start(1)).is_false()
	assert_bool(CalendarRules.is_week_start(2)).is_false()
	assert_bool(CalendarRules.is_week_start(7)).is_false()


func test_constants_match_the_calendar() -> void:
	assert_int(CalendarRules.DAYS_PER_WEEK).is_equal(7)
	assert_int(CalendarRules.DAYS_PER_MONTH).is_equal(28)
	assert_int(CalendarRules.PERIOD_COUNT).is_equal(3)


func test_new_calendar_starts_at_morning() -> void:
	var calendar := CalendarState.new()
	assert_int(calendar.period).is_equal(CalendarState.Period.MANHA)


func test_advance_period_manha_to_tarde_is_not_a_day_change() -> void:
	var calendar := CalendarState.new()
	var result: Dictionary = CalendarRules.advance_period(calendar)
	assert_int(calendar.period).is_equal(CalendarState.Period.TARDE)
	assert_int(calendar.day).is_equal(1)
	assert_bool(result["day_changed"]).is_false()
	assert_bool(result["week_started"]).is_false()


func test_advance_period_full_cycle_of_three_steps() -> void:
	var calendar := CalendarState.new()
	CalendarRules.advance_period(calendar)
	assert_int(calendar.period).is_equal(CalendarState.Period.TARDE)
	CalendarRules.advance_period(calendar)
	assert_int(calendar.period).is_equal(CalendarState.Period.NOITE)
	assert_int(calendar.day).is_equal(1)
	var result: Dictionary = CalendarRules.advance_period(calendar)
	assert_int(calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(calendar.day).is_equal(2)
	assert_bool(result["day_changed"]).is_true()
	assert_bool(result["week_started"]).is_false()


func test_advance_period_from_day_7_night_starts_week_2() -> void:
	var calendar := CalendarState.new()
	calendar.day = 7
	calendar.period = CalendarState.Period.NOITE
	var result: Dictionary = CalendarRules.advance_period(calendar)
	assert_int(calendar.day).is_equal(8)
	assert_int(calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_bool(result["day_changed"]).is_true()
	assert_bool(result["week_started"]).is_true()


func test_advance_period_from_day_1_night_does_not_start_a_week() -> void:
	var calendar := CalendarState.new()
	calendar.period = CalendarState.Period.NOITE
	var result: Dictionary = CalendarRules.advance_period(calendar)
	assert_int(calendar.day).is_equal(2)
	assert_bool(result["day_changed"]).is_true()
	assert_bool(result["week_started"]).is_false()


func test_day_clock_advance_puts_period_back_to_morning() -> void:
	var calendar := CalendarState.new()
	calendar.period = CalendarState.Period.TARDE
	assert_int(DayClock.advance(calendar)).is_equal(2)
	assert_int(calendar.period).is_equal(CalendarState.Period.MANHA)


func test_school_year_has_twelve_months_of_28_days() -> void:
	assert_int(CalendarRules.MONTHS_PER_SCHOOL_YEAR).is_equal(12)
	assert_int(CalendarRules.school_year_of(1)).is_equal(1)
	assert_int(CalendarRules.school_year_of(336)).is_equal(1)
	assert_int(CalendarRules.school_year_of(337)).is_equal(2)
	assert_int(CalendarRules.school_year_of(672)).is_equal(2)
	assert_int(CalendarRules.school_year_of(673)).is_equal(3)
