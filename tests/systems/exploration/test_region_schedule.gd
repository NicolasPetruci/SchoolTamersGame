extends GdUnitTestSuite
## Regras do fechamento de região (Story 5.7): limites do litoral (último dia 112),
## dias que faltam, o aviso devido e o visto, o cais e o validador.

const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")
const MapData := preload("res://resources/region/region_map_data.gd")


func _litoral() -> RegionMapData:
	return ContentDB.region(&"litoral")


func _calendar(day: int) -> CalendarState:
	var calendar := CalendarState.new()
	calendar.day = day
	return calendar


func test_the_litoral_is_registered_with_its_last_day() -> void:
	assert_int(_litoral().last_open_day).is_equal(112)
	assert_str(_litoral().name_key).is_equal("REGION.NAME.LITORAL")
	assert_bool(ContentDB.has_region(&"litoral")).is_true()
	assert_int(ContentDB.regions().size()).is_equal(1)


func test_open_days_left_and_warning_from_105_to_114() -> void:
	## dia: [aberta, dias que faltam, aviso devido]
	var table := {
		105: [true, 8, 0], 106: [true, 7, 7], 107: [true, 6, 7], 108: [true, 5, 7], 109: [true, 4, 7],
		110: [true, 3, 3], 111: [true, 2, 3], 112: [true, 1, 1], 113: [false, 0, 0], 114: [false, 0, 0],
	}
	for day: int in table:
		var row: Array = table[day]
		assert_bool(RegionScheduleScript.is_open(_litoral(), day)).override_failure_message(str(day)).is_equal(row[0])
		assert_int(RegionScheduleScript.days_left(_litoral(), day)).override_failure_message(str(day)).is_equal(row[1])
		assert_int(RegionScheduleScript.warning_due(_litoral(), day)).override_failure_message(str(day)).is_equal(row[2])


func test_each_warning_is_pending_once() -> void:
	var calendar := _calendar(106)
	var shown: Array[int] = []
	for day in range(105, 115):
		calendar.day = day
		if RegionScheduleScript.is_warning_pending(_litoral(), calendar):
			shown.append(day)
			RegionScheduleScript.mark_warned(calendar, &"litoral", RegionScheduleScript.warning_due(_litoral(), day))
	assert_array(shown).is_equal([106, 110, 112])


func test_skipping_shows_only_the_most_urgent() -> void:
	var calendar := _calendar(111)
	assert_bool(RegionScheduleScript.is_warning_pending(_litoral(), calendar)).is_true()
	RegionScheduleScript.mark_warned(calendar, &"litoral", RegionScheduleScript.warning_due(_litoral(), 111))
	assert_dict(calendar.region_warnings_seen).is_equal({&"litoral": 3})
	assert_bool(RegionScheduleScript.is_warning_pending(_litoral(), calendar)).is_false()
	## Um aviso mais folgado marcado depois não apaga o mais urgente.
	RegionScheduleScript.mark_warned(calendar, &"litoral", 7)
	assert_dict(calendar.region_warnings_seen).is_equal({&"litoral": 3})


func test_closing_between_catches_only_the_crossing() -> void:
	var regions := ContentDB.regions()
	assert_array(RegionScheduleScript.closing_between(regions, 111, 112)).is_empty()
	assert_array(RegionScheduleScript.closing_between(regions, 112, 113)).contains_exactly([_litoral()])
	assert_array(RegionScheduleScript.closing_between(regions, 100, 130)).contains_exactly([_litoral()])
	assert_array(RegionScheduleScript.closing_between(regions, 113, 114)).is_empty()


func test_the_dock_refuses_a_closed_region_before_anything_else() -> void:
	var player := PlayerData.new()
	player.calendar.day = 112
	assert_str(Exploration.leave_error(player)).is_equal(TravelRules.ERR_TEAM_EXHAUSTED)
	player.calendar.day = 113
	player.calendar.detention_until = 120
	assert_str(Exploration.leave_error(player)).is_equal(TravelRules.ERR_REGION_CLOSED)
	var result := Exploration.leave(player)
	assert_bool(result["ok"]).is_false()
	assert_str(result["error"]).is_equal(TravelRules.ERR_REGION_CLOSED)
	assert_int(player.calendar.last_exploration_day).is_equal(0)
	assert_int(player.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_the_validator_accuses_bad_regions() -> void:
	var good := MapData.new()
	good.id = &"a"
	good.name_key = "REGION.NAME.LITORAL"
	good.last_open_day = 1
	assert_array(ContentDB.validate_region_list([good])).is_empty()
	var repeated: RegionMapData = good.duplicate()
	var empty := MapData.new()
	var errors := "\n".join(ContentDB.validate_region_list([good, repeated, empty]))
	assert_str(errors).contains("id de regiao repetido 'a'")
	assert_str(errors).contains("regiao sem id")
	assert_str(errors).contains("sem name_key")
	assert_str(errors).contains("last_open_day 0")


func test_the_real_regions_pass_the_validator() -> void:
	assert_array(ContentDB.validate_regions(ContentDB.REGIONS_DIR)).is_empty()
