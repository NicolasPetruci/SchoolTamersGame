extends GdUnitTestSuite
## Calendar (Story 4.2): o serviço avança o período, emite os sinais na ordem
## fixa day_advanced -> week_started -> period_changed e conta os ovos uma vez
## por virada de dia. Usa um PlayerData próprio (não mexe no GameState.player).

const T := CreatureType.Type
const P := CalendarState.Period

var data: PlayerData
## Sequência de eventos na ordem em que chegaram ("day:2", "week:2", "period:2:0").
var events: Array = []
var _saved_player: PlayerData


func before_test() -> void:
	_saved_player = GameState.player
	data = PlayerData.new()
	events = []
	GameEvents.day_advanced.connect(_on_day)
	GameEvents.week_started.connect(_on_week)
	GameEvents.period_changed.connect(_on_period)


func after_test() -> void:
	GameState.player = _saved_player
	GameEvents.day_advanced.disconnect(_on_day)
	GameEvents.week_started.disconnect(_on_week)
	GameEvents.period_changed.disconnect(_on_period)


func _on_day(day: int) -> void:
	events.append("day:%d" % day)


func _on_week(week: int) -> void:
	events.append("week:%d" % week)


func _on_period(day: int, period: int) -> void:
	events.append("period:%d:%d" % [day, period])


func test_one_step_emits_only_period_changed() -> void:
	Calendar.advance_period(data)
	assert_int(data.calendar.period).is_equal(P.TARDE)
	assert_int(data.calendar.day).is_equal(1)
	assert_array(events).is_equal(["period:1:%d" % P.TARDE])


func test_night_to_morning_emits_day_then_period() -> void:
	data.calendar.period = P.NOITE
	Calendar.advance_period(data)
	assert_int(data.calendar.day).is_equal(2)
	assert_int(data.calendar.period).is_equal(P.MANHA)
	assert_array(events).is_equal(["day:2", "period:2:%d" % P.MANHA])


func test_week_start_comes_between_day_and_period() -> void:
	data.calendar.day = 7
	data.calendar.period = P.NOITE
	Calendar.advance_period(data)
	assert_array(events).is_equal(["day:8", "week:2", "period:8:%d" % P.MANHA])


func test_new_game_day_one_does_not_emit_week_started() -> void:
	Calendar.advance_period(data)
	assert_array(events.filter(func(e: String) -> bool: return e.begins_with("week"))).is_empty()


func test_advance_to_next_day_from_morning_goes_through_all_periods() -> void:
	var day := Calendar.advance_to_next_day(data)
	assert_int(day).is_equal(2)
	assert_array(events).is_equal([
		"period:1:%d" % P.TARDE,
		"period:1:%d" % P.NOITE,
		"day:2",
		"period:2:%d" % P.MANHA,
	])


func test_advance_to_next_day_from_night_is_one_step() -> void:
	data.calendar.period = P.NOITE
	assert_int(Calendar.advance_to_next_day(data)).is_equal(2)
	assert_array(events).is_equal(["day:2", "period:2:%d" % P.MANHA])


func test_incubated_egg_counts_one_day_per_turn() -> void:
	var egg := EggFactory.from_species(&"lobo_negro_do_mar")
	Hatchery.add_egg(data.hatchery, egg)
	Hatchery.rent(data.hatchery, T.BESTAS)
	Hatchery.place(data.hatchery, egg, T.BESTAS)
	var before := egg.days_left
	Calendar.advance_period(data)
	Calendar.advance_period(data)
	assert_int(egg.days_left).is_equal(before)
	Calendar.advance_period(data)
	assert_int(egg.days_left).is_equal(before - 1)
	## O dia inteiro (da manhã do dia 2 até a manhã do dia 3) também conta só 1.
	Calendar.advance_to_next_day(data)
	assert_int(egg.days_left).is_equal(before - 2)


func test_null_data_without_player_does_nothing() -> void:
	GameState.player = null
	Calendar.advance_period()
	assert_int(Calendar.advance_to_next_day()).is_equal(0)
	assert_int(Calendar.day()).is_equal(0)
	assert_array(events).is_empty()


func test_readers_match_calendar_rules() -> void:
	data.calendar.day = 10
	data.calendar.period = P.NOITE
	assert_int(Calendar.day(data)).is_equal(10)
	assert_int(Calendar.period(data)).is_equal(P.NOITE)
	assert_int(Calendar.week(data)).is_equal(CalendarRules.week_of(10))
	assert_int(Calendar.weekday(data)).is_equal(CalendarRules.weekday_of(10))
	assert_int(Calendar.month(data)).is_equal(CalendarRules.month_of(10))
	assert_int(Calendar.day_of_month(data)).is_equal(CalendarRules.day_of_month(10))


func test_period_name_is_localized() -> void:
	Calendar.advance_period(data)
	assert_str(Calendar.period_name(data)).is_equal("Tarde")
	data.calendar.period = P.MANHA
	assert_str(Calendar.period_name(data)).is_equal("Manhã")
	data.calendar.period = P.NOITE
	assert_str(Calendar.period_name(data)).is_equal("Noite")
