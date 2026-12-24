extends GdUnitTestSuite
## Story 8.2: as ligas e o ranking no save.


func test_order_and_distance() -> void:
	assert_array(RankedRules.LEAGUES).is_equal([&"ferro", &"prata", &"ouro", &"esmeralda", &"diamante", &"infinito"])
	assert_int(RankedRules.distance(&"ferro", &"infinito")).is_equal(5)
	assert_int(RankedRules.distance(&"ouro", &"prata")).is_equal(1)
	assert_int(RankedRules.distance(&"ouro", &"lata")).is_equal(-1)
	assert_str(RankedRules.name_key(&"ouro")).is_equal("LEAGUE.OURO")
	assert_str(RankedRules.name_key(&"lata")).is_equal("LEAGUE.FERRO")


func test_every_league_has_a_name() -> void:
	for league in RankedRules.LEAGUES:
		assert_str(tr(RankedRules.name_key(league))).is_not_equal(RankedRules.name_key(league))


func test_save_round_trip() -> void:
	var player := PlayerData.new()
	player.ranked.league = &"diamante"
	player.ranked.points = 77
	player.ranked.streak = 3
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveSerializer.player_to_dict(player)))
	var back := SaveSerializer.player_from_dict(saved)
	assert_str(String(back.ranked.league)).is_equal("diamante")
	assert_int(back.ranked.points).is_equal(77)
	assert_int(back.ranked.streak).is_equal(3)


func test_save_without_the_key_opens_as_iron() -> void:
	var saved := SaveSerializer.player_to_dict(PlayerData.new())
	saved.erase("ranked")
	var ranked := SaveSerializer.player_from_dict(saved).ranked
	assert_str(String(ranked.league)).is_equal("ferro")
	assert_int(ranked.points).is_equal(0)
	assert_int(ranked.streak).is_equal(0)


func test_bad_values_become_default_or_the_nearest_limit() -> void:
	for raw: Variant in [null, 3, "ouro", []]:
		assert_str(String(RankedRules.from_dict(raw).league)).is_equal("ferro")
	var state := RankedRules.from_dict({"league": 4, "points": -10, "streak": "3"})
	assert_str(String(state.league)).is_equal("ferro")
	assert_int(state.points).is_equal(0)
	assert_int(state.streak).is_equal(0)
	state = RankedRules.from_dict({"league": "ouro", "points": 1e30, "streak": NAN})
	assert_str(String(state.league)).is_equal("ouro")
	assert_int(state.points).is_equal(RankedRules.MAX_POINTS)
	assert_int(state.streak).is_equal(0)
