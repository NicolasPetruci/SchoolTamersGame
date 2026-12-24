extends GdUnitTestSuite
## Maestria e pontos de Provação (Story 7.2, FR58): a rolagem uma vez só, o
## resgate de confiscada, a compra de skill e o save.

const Service := preload("res://systems/trials/trial_service.gd")
const TOBIAS := &"tobias_brisamar"


func _player(points: int = 0) -> PlayerData:
	var player := PlayerData.new()
	player.inventory.tamed_creatures.append(_creature())
	player.student = StudentData.new()
	player.student.learn_skill(&"ataque_rapido")
	player.trials.points = points
	## Beat da Provação visto (Story 7.3).
	player.calendar.fired_beats.append(&"provacao")
	return player


func _creature() -> CreatureData:
	return CreatureFactory.from_species(&"lobo_negro_do_mar")


func _fallen() -> Array[CreatureData]:
	var team := Service.enemies(Service.trial_of(TOBIAS))
	for creature in team:
		creature.vida.current_value = 0
	return team


func _seize(player: PlayerData) -> CreatureData:
	var creature := _creature()
	creature.vida.current_value = 0
	player.inventory.seized_creatures.append(creature)
	return creature


func _rng(value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng


func test_mastery_rolls_the_die_once_and_closes_the_offer() -> void:
	var player := _player(3)
	var trial := Service.trial_of(TOBIAS)
	var expected := _rng(11).randi_range(1, BalanceConfig.current().trial_mastery_die)
	assert_int(Service.claim_mastery(player, trial, _fallen(), _rng(11))).is_equal(expected)
	assert_int(player.trials.points).is_equal(3 + expected)
	assert_array(player.trials.mastered).is_equal([trial.id])
	assert_bool(Service.can_offer(player, trial)).is_false()
	assert_int(Service.claim_mastery(player, trial, _fallen(), _rng(11))).is_equal(0)
	assert_int(player.trials.points).is_equal(3 + expected)


func test_mastery_needs_every_shaman_creature_down() -> void:
	var player := _player()
	var trial := Service.trial_of(TOBIAS)
	var team := _fallen()
	team[1].vida.current_value = 1
	assert_int(Service.claim_mastery(player, trial, team, _rng(1))).is_equal(0)
	assert_int(Service.claim_mastery(player, trial, [] as Array[CreatureData], _rng(1))).is_equal(0)
	assert_array(player.trials.mastered).is_empty()
	assert_bool(Service.can_offer(player, trial)).is_true()


func test_redeem_heals_and_goes_to_the_team_or_the_stable() -> void:
	var player := _player(25)
	var first := _seize(player)
	assert_str(TrialPoints.redeem(player, first)).is_empty()
	assert_array(player.inventory.tamed_creatures).contains([first])
	assert_int(first.vida.current_value).is_equal(first.vida.max_value)
	assert_int(player.trials.points).is_equal(15)
	while player.inventory.tamed_creatures.size() < InventoryData.MAX_TAMED_CREATURES:
		player.inventory.tamed_creatures.append(_creature())
	var second := _seize(player)
	assert_str(TrialPoints.redeem(player, second)).is_empty()
	assert_array(player.inventory.stable_creatures).contains([second])
	assert_array(player.inventory.seized_creatures).is_empty()
	assert_int(player.trials.points).is_equal(5)


func test_redeem_refusals_charge_nothing() -> void:
	var player := _player(9)
	var creature := _seize(player)
	assert_str(TrialPoints.redeem(player, creature)).is_equal(TrialPoints.ERR_POINTS)
	assert_int(TrialPoints.missing(player, TrialPoints.creature_price())).is_equal(1)
	player.trials.points = 50
	assert_str(TrialPoints.redeem(player, _creature())).is_equal(TrialPoints.ERR_GONE)
	assert_str(TrialPoints.redeem(player, null)).is_equal(TrialPoints.ERR_GONE)
	player.calendar.detention_until = player.calendar.day + 3
	assert_str(TrialPoints.redeem(player, creature)).is_equal(TrialPoints.ERR_PUNISHED)
	player.calendar.detention_until = 0
	player.inventory.stable_creatures.append(creature)
	assert_str(TrialPoints.redeem(player, creature)).is_equal(TrialPoints.ERR_GONE)
	assert_int(player.trials.points).is_equal(50)
	assert_array(player.inventory.seized_creatures).contains([creature])


func test_buying_a_skill_learns_it_and_charges_once() -> void:
	var player := _player(20)
	var offered := TrialPoints.purchasable_skills(player)
	assert_array(offered).contains([&"atrapalhar", &"apaziguar"]).not_contains([&"ataque_rapido"])
	assert_str(TrialPoints.buy_skill(player, &"apaziguar")).is_empty()
	assert_array(player.student.known_skills).contains([&"apaziguar"])
	assert_int(player.trials.points).is_equal(5)
	assert_str(TrialPoints.buy_skill(player, &"apaziguar")).is_equal(TrialPoints.ERR_GONE)
	assert_str(TrialPoints.buy_skill(player, &"atrapalhar")).is_equal(TrialPoints.ERR_POINTS)
	assert_int(player.trials.points).is_equal(5)


func test_skill_refusals_charge_nothing() -> void:
	var player := _player(40)
	assert_str(TrialPoints.buy_skill(player, &"nao_existe")).is_equal(TrialPoints.ERR_GONE)
	player.calendar.detention_until = player.calendar.day + 3
	assert_str(TrialPoints.buy_skill(player, &"apaziguar")).is_equal(TrialPoints.ERR_PUNISHED)
	player.calendar.detention_until = 0
	while player.student.known_skills.size() < StudentData.MAX_KNOWN_SKILLS:
		player.student.known_skills.append(StringName("extra_%d" % player.student.known_skills.size()))
	assert_str(TrialPoints.buy_skill(player, &"apaziguar")).is_equal(TrialPoints.ERR_REPERTOIRE_FULL)
	player.student = null
	assert_str(TrialPoints.buy_skill(player, &"apaziguar")).is_equal(TrialPoints.ERR_GONE)
	assert_int(player.trials.points).is_equal(40)


func test_record_appears_with_points_or_mastery() -> void:
	var player := _player()
	assert_bool(TrialPoints.has_record(player)).is_false()
	player.trials.mastered.append(&"vila_allegria")
	assert_bool(TrialPoints.has_record(player)).is_true()
	player.trials = null
	assert_int(TrialPoints.balance(player)).is_equal(0)


func test_save_round_trip_and_old_or_bad_saves() -> void:
	var player := _player(12)
	player.trials.mastered.append(&"vila_allegria")
	var raw: Dictionary = JSON.parse_string(JSON.stringify(SaveSerializer.player_to_dict(player)))
	var loaded := SaveSerializer.player_from_dict(raw)
	assert_int(loaded.trials.points).is_equal(12)
	assert_array(loaded.trials.mastered).is_equal([&"vila_allegria"])
	raw.erase("trials")
	var old := SaveSerializer.player_from_dict(raw)
	assert_int(old.trials.points).is_equal(0)
	assert_array(old.trials.mastered).is_empty()
	for bad: Variant in [{"points": -4, "mastered": ["lua", 3, null]}, {"points": "10", "mastered": "vila_allegria"}, 7]:
		raw["trials"] = bad
		var state := SaveSerializer.player_from_dict(raw).trials
		assert_int(state.points).is_equal(0)
		assert_array(state.mastered).is_empty()
	raw["trials"] = {"points": 2, "mastered": ["vila_allegria", "vila_allegria"]}
	assert_array(SaveSerializer.player_from_dict(raw).trials.mastered).is_equal([&"vila_allegria"])
