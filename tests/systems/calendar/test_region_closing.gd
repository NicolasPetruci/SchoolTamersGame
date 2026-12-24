extends GdUnitTestSuite
## O fechamento da região pelo Calendar (Story 5.7): o sinal sai uma vez, na
## ordem, com o estado já pronto, e o que é do jogador fica.

var data: PlayerData
var events: Array = []
## Ninhos vistos por quem ouve cada sinal do dia.
var nests_heard: Array = []


func before_test() -> void:
	data = PlayerData.new()
	events = []
	nests_heard = []
	GameEvents.day_advanced.connect(_on_day)
	GameEvents.region_closed.connect(_on_region)
	GameEvents.week_started.connect(_on_week)
	GameEvents.period_changed.connect(_on_period)


func after_test() -> void:
	GameEvents.day_advanced.disconnect(_on_day)
	GameEvents.region_closed.disconnect(_on_region)
	GameEvents.week_started.disconnect(_on_week)
	GameEvents.period_changed.disconnect(_on_period)


func _on_day(day: int) -> void:
	nests_heard.append(data.nests_taken.size())
	events.append("day:%d" % day)


func _on_region(region_id: StringName) -> void:
	events.append("closed:%s" % region_id)


func _on_week(week: int) -> void:
	events.append("week:%d" % week)


func _on_period(day: int, _period: int) -> void:
	events.append("period:%d" % day)


func _night_of(day: int) -> void:
	data.calendar.day = day
	data.calendar.period = CalendarState.Period.NOITE
	data.calendar.schedule_week = CalendarRules.week_of(day)


func test_the_signal_comes_right_after_the_day_and_before_the_week() -> void:
	_night_of(112)
	Calendar.advance_period(data)
	assert_array(events).is_equal(["day:113", "closed:litoral", "week:17", "period:113"])


func test_no_signal_before_nor_after_the_closing_turn() -> void:
	_night_of(111)
	Calendar.advance_period(data)
	assert_array(events).is_equal(["day:112", "period:112"])
	_night_of(113)
	events = []
	Calendar.advance_period(data)
	assert_array(events).is_equal(["day:114", "period:114"])


func test_advancing_many_days_emits_once() -> void:
	data.calendar.day = 109
	for i in 8:
		Calendar.advance_to_next_day(data)
	assert_int(events.filter(func(e: String) -> bool: return e == "closed:litoral").size()).is_equal(1)


func test_only_the_closed_regions_nests_are_dropped_before_any_signal() -> void:
	_night_of(112)
	data.nests_taken = {&"litoral_ninho_1": 111, &"litoral_ninho_4": 112, &"outra_ninho_1": 112}
	Calendar.advance_period(data)
	assert_dict(data.nests_taken).is_equal({&"outra_ninho_1": 112})
	assert_array(nests_heard).is_equal([1])


func test_creatures_eggs_and_items_stay() -> void:
	_night_of(112)
	data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	data.inventory.add_item(ContentDB.item(&"anel_da_mare"))
	Hatchery.ensure_state(data)
	Hatchery.add_egg(data.hatchery, EggFactory.from_species(&"lobo_negro_do_mar"))
	var eggs := data.hatchery.eggs.size()
	var items := data.inventory.general_items.size() + data.inventory.key_items.size() + data.inventory.healing_items.size()
	Calendar.advance_period(data)
	assert_int(data.inventory.tamed_creatures.size()).is_equal(1)
	assert_int(data.hatchery.eggs.size()).is_equal(eggs)
	assert_int(data.inventory.general_items.size() + data.inventory.key_items.size() + data.inventory.healing_items.size()).is_equal(items)
