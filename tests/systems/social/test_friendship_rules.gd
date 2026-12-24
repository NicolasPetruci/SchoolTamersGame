extends GdUnitTestSuite
## Regras de amizade (Story 6.2): cada linha da tabela do GDD nos 3 tons, as
## atitudes do aluno contra o NPC, a conversão do tom e o limite por período.

const NEG := FriendshipRules.TIER_NEGATIVE
const NEU := FriendshipRules.TIER_NEUTRAL
const POS := FriendshipRules.TIER_POSITIVE


func _row(aversions: int, affinities: int) -> Array:
	return [NEG, NEU, POS].map(func(tier: int) -> int: return FriendshipRules.points_for(tier, aversions, affinities))


func test_row_without_attitudes() -> void:
	assert_array(_row(0, 0)).contains_exactly([-1, 0, 1])


func test_row_one_aversion() -> void:
	assert_array(_row(1, 0)).contains_exactly([-2, -1, 1])


func test_row_one_affinity() -> void:
	assert_array(_row(0, 1)).contains_exactly([-1, 1, 2])


func test_row_two_aversions() -> void:
	assert_array(_row(2, 0)).contains_exactly([-4, -2, 1])


func test_row_two_affinities() -> void:
	assert_array(_row(0, 2)).contains_exactly([-1, 2, 4])


func test_aversion_and_affinity_cancel_out() -> void:
	assert_array(_row(1, 1)).contains_exactly([-1, 0, 1])


func test_balance_tres_writes_the_table() -> void:
	var text := FileAccess.get_file_as_string(BalanceConfig.DEFAULT_PATH)
	for key in ["friendship_points", "friendship_talks_night", "friendship_talks_day", "friendship_aversion_fade_level"]:
		assert_str(text).contains(key)
	assert_array(BalanceConfig.current().friendship_points).is_equal(BalanceConfig.new().friendship_points)


func test_tier_of_each_tone() -> void:
	assert_int(FriendshipRules.tier_of(&"negativa")).is_equal(NEG)
	assert_int(FriendshipRules.tier_of(&"neutra")).is_equal(NEU)
	assert_int(FriendshipRules.tier_of(&"positiva")).is_equal(POS)
	assert_int(FriendshipRules.tier_of(&"")).is_equal(-1)
	assert_int(FriendshipRules.points_for(-1, 0, 0)).is_equal(0)


func _npc() -> NpcData:
	var npc := NpcData.new()
	npc.race_affinities = [&"anao"]
	npc.race_aversions = [&"elfo"]
	npc.ambition_affinities = [StudentData.Ambition.MILITAR]
	npc.ambition_aversions = [StudentData.Ambition.MAIOR_DOMADOR]
	return npc


func _student(race: StringName, ambition: StudentData.Ambition) -> StudentData:
	var student := StudentData.new()
	student.race_id = race
	student.ambition = ambition
	return student


func test_attitudes_count_race_and_ambition() -> void:
	var npc := _npc()
	## x = aversões, y = afinidades.
	assert_vector(FriendshipRules.attitudes(_student(&"anao", StudentData.Ambition.MILITAR), npc, 1)).is_equal(Vector2i(0, 2))
	assert_vector(FriendshipRules.attitudes(_student(&"elfo", StudentData.Ambition.MAIOR_DOMADOR), npc, 1)).is_equal(Vector2i(2, 0))
	assert_vector(FriendshipRules.attitudes(_student(&"elfo", StudentData.Ambition.MILITAR), npc, 1)).is_equal(Vector2i(1, 1))
	assert_vector(FriendshipRules.attitudes(_student(&"orc", StudentData.Ambition.ESTUDANTE_COMUM), npc, 1)).is_equal(Vector2i.ZERO)
	assert_vector(FriendshipRules.attitudes(null, npc, 1)).is_equal(Vector2i.ZERO)


func test_race_aversion_fades_at_level_five_but_ambition_stays() -> void:
	var student := _student(&"elfo", StudentData.Ambition.MAIOR_DOMADOR)
	assert_vector(FriendshipRules.attitudes(student, _npc(), 4)).is_equal(Vector2i(2, 0))
	assert_vector(FriendshipRules.attitudes(student, _npc(), 5)).is_equal(Vector2i(1, 0))
	assert_vector(FriendshipRules.attitudes(student, _npc(), 7)).is_equal(Vector2i(1, 0))


func test_talk_limit_by_period() -> void:
	assert_int(FriendshipRules.talk_limit(CalendarState.Period.MANHA)).is_equal(1)
	assert_int(FriendshipRules.talk_limit(CalendarState.Period.TARDE)).is_equal(1)
	assert_int(FriendshipRules.talk_limit(CalendarState.Period.NOITE)).is_equal(3)
