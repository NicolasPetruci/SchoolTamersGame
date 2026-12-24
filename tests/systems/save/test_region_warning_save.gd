extends GdUnitTestSuite
## Avisos de região no save (Story 5.7): ida e volta, save antigo e lixo.


func _round_trip(d: Dictionary) -> PlayerData:
	return SaveSerializer.player_from_dict(JSON.parse_string(JSON.stringify(d)))


func test_round_trip_keeps_the_seen_warning_and_the_closed_region_stays_closed() -> void:
	var player := PlayerData.new()
	player.calendar.day = 110
	player.calendar.region_warnings_seen = {&"litoral": 3}
	var loaded := _round_trip(SaveSerializer.player_to_dict(player))
	assert_dict(loaded.calendar.region_warnings_seen).is_equal({&"litoral": 3})


func test_old_save_has_no_seen_warning() -> void:
	var d := SaveSerializer.player_to_dict(PlayerData.new())
	d["calendar"].erase("region_warnings_seen")
	assert_dict(_round_trip(d).calendar.region_warnings_seen).is_empty()


func test_old_save_after_the_date_opens_closed_without_the_signal() -> void:
	var player := PlayerData.new()
	player.calendar.day = 130
	var d := SaveSerializer.player_to_dict(player)
	d["calendar"].erase("region_warnings_seen")
	var heard: Array = []
	var listener := func(id: StringName) -> void: heard.append(id)
	GameEvents.region_closed.connect(listener)
	var loaded := _round_trip(d)
	Calendar.advance_to_next_day(loaded)
	GameEvents.region_closed.disconnect(listener)
	assert_array(heard).is_empty()
	assert_str(Exploration.leave_error(loaded)).is_equal(TravelRules.ERR_REGION_CLOSED)


func test_garbage_is_dropped() -> void:
	var player := PlayerData.new()
	player.calendar.day = 106
	var d := SaveSerializer.player_to_dict(player)
	## Região que não existe, valor que não é aviso, e aviso que o dia 106 ainda não alcançou.
	for raw: Variant in [{"nenhuma": 7}, {"litoral": 5}, {"litoral": "x"}, {"litoral": 0}, {"litoral": 1}, "lixo", [7]]:
		d["calendar"]["region_warnings_seen"] = raw
		assert_dict(_round_trip(d).calendar.region_warnings_seen).override_failure_message(str(raw)).is_empty()
	d["calendar"]["region_warnings_seen"] = {"litoral": 7}
	assert_dict(_round_trip(d).calendar.region_warnings_seen).is_equal({&"litoral": 7})
