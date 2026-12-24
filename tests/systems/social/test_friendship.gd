extends GdUnitTestSuite
## Autoload Friendship (Story 6.2): saldo, limite por dia e por período, sinal,
## rodízio e a ida e volta no save, também com dados estragados.

const TEO := &"teo_malaquias"

var _data: PlayerData
var _previous_player: PlayerData
var _signals: Array = []


func before_test() -> void:
	_previous_player = GameState.player
	_data = PlayerData.new()
	_signals = []
	GameEvents.friendship_points_changed.connect(_on_points)


func after_test() -> void:
	GameEvents.friendship_points_changed.disconnect(_on_points)
	GameState.player = _previous_player


func _on_points(id: StringName, points: int) -> void:
	_signals.append([id, points])


func _npc(id: StringName = TEO) -> NpcData:
	var npc := ContentDB.npc(TEO).duplicate() as NpcData
	npc.id = id
	return npc


func _student(race: StringName, ambition: StudentData.Ambition) -> void:
	_data.student = StudentData.new()
	_data.student.race_id = race
	_data.student.ambition = ambition


func test_new_npc_is_level_one_without_points() -> void:
	assert_int(Friendship.level_of(TEO, _data)).is_equal(1)
	assert_int(Friendship.points_of(TEO, _data)).is_equal(0)
	assert_int(Friendship.turn_of(TEO, _data)).is_equal(0)
	assert_bool(Friendship.can_earn(TEO, _data)).is_true()
	assert_dict(_data.friendship.npcs).is_empty()


func test_answer_applies_the_table_with_the_attitudes() -> void:
	_student(&"amaldicoado", StudentData.Ambition.ESTUDANTE_COMUM)
	assert_int(Friendship.answer(_npc(), &"positiva", _data)).is_equal(4)
	assert_int(Friendship.points_of(TEO, _data)).is_equal(4)
	assert_int(Friendship.turn_of(TEO, _data)).is_equal(1)
	assert_array(_signals).is_equal([[TEO, 4]])


## O saldo não passa de 0, mas o valor devolvido é o da tabela (o ícone desce).
func test_points_never_go_below_zero() -> void:
	assert_int(Friendship.answer(_npc(), &"negativa", _data)).is_equal(-1)
	assert_int(Friendship.points_of(TEO, _data)).is_equal(0)
	assert_array(_signals).is_equal([[TEO, 0]])


func test_one_scoring_conversation_per_npc_per_day() -> void:
	_data.calendar.period = CalendarState.Period.NOITE
	Friendship.answer(_npc(), &"positiva", _data)
	assert_bool(Friendship.can_earn(TEO, _data)).is_false()
	assert_int(Friendship.answer(_npc(), &"positiva", _data)).is_equal(0)
	assert_int(Friendship.points_of(TEO, _data)).is_equal(1)
	assert_int(Friendship.turn_of(TEO, _data)).is_equal(1)
	assert_int(_signals.size()).is_equal(1)
	_data.calendar.day += 1
	_data.calendar.period = CalendarState.Period.MANHA
	assert_bool(Friendship.can_earn(TEO, _data)).is_true()


func test_day_periods_allow_one_npc_and_night_allows_three() -> void:
	for period in [CalendarState.Period.MANHA, CalendarState.Period.TARDE]:
		_data.calendar.period = period
		var id := StringName("npc_%d" % period)
		assert_int(Friendship.answer(_npc(id), &"positiva", _data)).is_equal(1)
		assert_bool(Friendship.can_earn(&"outro", _data)).is_false()
	_data.calendar.period = CalendarState.Period.NOITE
	for i in 3:
		assert_int(Friendship.answer(_npc(StringName("noite_%d" % i)), &"positiva", _data)).is_equal(1)
	assert_bool(Friendship.can_earn(&"quarto", _data)).is_false()
	assert_int(Friendship.answer(_npc(&"quarto"), &"positiva", _data)).is_equal(0)
	_data.calendar.day += 1
	assert_bool(Friendship.can_earn(&"quarto", _data)).is_true()


func test_bad_answer_and_missing_player_change_nothing() -> void:
	assert_int(Friendship.answer(null, &"positiva", _data)).is_equal(0)
	assert_int(Friendship.answer(_npc(), &"talvez", _data)).is_equal(0)
	GameState.player = null
	assert_int(Friendship.answer(_npc(), &"positiva")).is_equal(0)
	assert_bool(Friendship.can_earn(TEO)).is_false()
	assert_int(Friendship.level_of(TEO)).is_equal(1)
	assert_array(_signals).is_empty()


func test_omitted_data_uses_the_game_player_and_state_is_recreated() -> void:
	_data.friendship = null
	GameState.player = _data
	assert_int(Friendship.answer(_npc(), &"positiva")).is_equal(1)
	assert_int(_data.friendship.npcs.size()).is_equal(1)


# --- Save ---

func _through_json(d: Dictionary) -> PlayerData:
	return SaveSerializer.player_from_dict(JSON.parse_string(JSON.stringify(d)))


func test_save_keeps_points_day_limit_and_rotation() -> void:
	_data.calendar.day = 3
	Friendship.answer(_npc(), &"positiva", _data)
	var back := _through_json(SaveSerializer.player_to_dict(_data))
	assert_int(Friendship.points_of(TEO, back)).is_equal(1)
	assert_int(Friendship.turn_of(TEO, back)).is_equal(1)
	assert_bool(Friendship.can_earn(TEO, back)).is_false()
	## O limite do período também continua.
	assert_bool(Friendship.can_earn(&"outro", back)).is_false()
	assert_dict(SaveSerializer.player_to_dict(back)["friendship"]).is_equal(SaveSerializer.player_to_dict(_data)["friendship"])


func test_old_save_opens_without_friendships() -> void:
	var d := SaveSerializer.player_to_dict(_data)
	d.erase("friendship")
	var back := _through_json(d)
	assert_dict(back.friendship.npcs).is_empty()
	assert_bool(Friendship.can_earn(TEO, back)).is_true()


func test_damaged_data_falls_back_to_the_default() -> void:
	_data.calendar.day = 5
	var d := SaveSerializer.player_to_dict(_data)
	for junk: Variant in [null, "x", 3, [], {"npcs": "x", "period_day": "y"}, {"npcs": {"teo_malaquias": 7}}]:
		d["friendship"] = junk
		assert_dict(SaveSerializer.player_from_dict(d).friendship.npcs).is_empty()
	d["friendship"] = {
		"npcs": {
			"fantasma": {"points": 9},
			"teo_malaquias": {"level": 99, "points": -5, "last_talk_day": 80, "rotation": INF},
		},
		"period_day": 80, "period": 1, "period_talks": 3,
	}
	var back := SaveSerializer.player_from_dict(d)
	assert_array(back.friendship.npcs.keys()).contains_exactly([TEO])
	assert_int(Friendship.level_of(TEO, back)).is_equal(FriendshipRules.MAX_LEVEL)
	assert_int(Friendship.points_of(TEO, back)).is_equal(0)
	assert_int(Friendship.turn_of(TEO, back)).is_equal(0)
	assert_int(back.friendship.period_talks).is_equal(0)
	assert_bool(Friendship.can_earn(TEO, back)).is_true()
	d["friendship"] = {"npcs": {"teo_malaquias": {"level": "2", "points": NAN, "last_talk_day": -1, "rotation": null}},
			"period_day": 5, "period": 9, "period_talks": -2}
	back = SaveSerializer.player_from_dict(d)
	assert_int(Friendship.level_of(TEO, back)).is_equal(1)
	assert_int(Friendship.points_of(TEO, back)).is_equal(0)
	assert_int(back.friendship.period_day).is_equal(0)
