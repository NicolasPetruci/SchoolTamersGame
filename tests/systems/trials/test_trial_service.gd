extends GdUnitTestSuite
## Provação (Story 7.1, FR57): o TrialService, a alfa fora do resto do jogo e o
## validador.

const ContentDBScript := preload("res://common/content_db.gd")
const TrialScript := preload("res://resources/trial/trial_data.gd")
const Service := preload("res://systems/trials/trial_service.gd")
const TOBIAS := &"tobias_brisamar"
const ALPHA := &"tubarao_alfa"


func _trial() -> TrialScript:
	return Service.trial_of(TOBIAS)


func _player(creatures: int = 1) -> PlayerData:
	var player := PlayerData.new()
	for i in creatures:
		player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	player.calendar.fired_beats.append(&"provacao")
	return player


## Jogador no dia dado, com o beat visto.
func _on_day(day: int) -> PlayerData:
	var player := _player()
	player.calendar.day = day
	return player


func test_only_the_shaman_leads_a_trial() -> void:
	assert_str(_trial().region_id).is_equal("litoral")
	assert_object(Service.trial_of(&"teo")).is_null()


func test_offer_needs_a_team_and_the_open_region() -> void:
	var player := _player()
	assert_bool(Service.can_offer(player, _trial())).is_true()
	assert_bool(Service.can_offer(_player(0), _trial())).is_false()
	assert_bool(Service.can_offer(player, null)).is_false()
	player.calendar.day = ContentDB.region(&"litoral").last_open_day + 1
	assert_bool(Service.can_offer(player, _trial())).is_false()


func test_enemies_are_new_creatures_with_the_alpha_first() -> void:
	var trial := _trial()
	var team := Service.enemies(trial)
	assert_int(team.size()).is_equal(1 + trial.companions.size())
	assert_bool(team[0].is_alpha).is_true()
	assert_int(team[0].level).is_equal(trial.alpha_level)
	assert_int(team[0].vida.current_value).is_equal(team[0].vida.max_value)
	assert_bool(team[1].is_alpha).is_false()
	assert_object(Service.enemies(trial)[0]).is_not_same(team[0])


func test_result_line_follows_the_outcome() -> void:
	assert_str(Service.result_key(_trial(), true)).is_equal(_trial().won_key)
	assert_str(Service.result_key(_trial(), false)).is_equal(_trial().lost_key)


func test_shaman_lines_are_short_and_translated() -> void:
	var previous := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	for key: String in [_trial().offer_key, _trial().won_key, _trial().lost_key, _trial().first_key,
			_trial().retry_key, _trial().wait_key, _trial().last_key, "STORY.PROVACAO_TEXT"]:
		var line := tr(key)
		assert_str(line).is_not_equal(key).not_contains("—").not_contains("–")
		assert_int(line.split(" ", false).size()).override_failure_message(line).is_less_equal(12)
	TranslationServer.set_locale(previous)


func test_alpha_is_nowhere_but_the_trial() -> void:
	var alpha := ContentDB.species(ALPHA)
	assert_bool(alpha.is_alpha).is_true()
	assert_int(alpha.hatch_days).is_equal(0)
	assert_int(alpha.egg_drop_chance).is_equal(0)
	var config := BalanceConfig.current()
	assert_array(config.wild_species_pool).not_contains([ALPHA])
	assert_array(config.coop_player_species).not_contains([ALPHA])
	for region_id: StringName in [&"litoral"]:
		var region := ContentDB.region(region_id)
		assert_array(region.ecosystem.all_species()).not_contains([ALPHA])
	for id in ContentDB.species_ids():
		if id != ALPHA:
			assert_bool(ContentDB.species(id).is_alpha).is_false()


func test_alpha_attacks_are_exclusive_one_area_one_single() -> void:
	var attacks := ContentDB.species(ALPHA).attacks
	assert_int(attacks.size()).is_equal(2)
	assert_bool(attacks[0].is_area_effect == attacks[1].is_area_effect).is_false()
	for attack in attacks:
		assert_str(attack.description).is_not_empty()
		for id in ContentDB.species_ids():
			if id == ALPHA:
				continue
			for other in ContentDB.species(id).attacks:
				assert_str(other.attack_name).is_not_equal(attack.attack_name)


func test_validator_accepts_the_real_data_and_reports_bad_trials() -> void:
	var db: Node = auto_free(ContentDBScript.new())
	db.load_all()
	assert_array(db.validate_trials("res://data/trials/")).is_empty()
	assert_array(db.validate_alpha_attacks("res://data/species/")).is_empty()

	var bad := _trial().duplicate() as TrialScript
	bad.region_id = &"lua"
	bad.alpha_species = &"slime"
	bad.alpha_level = 0
	bad.companions = [{"species": ALPHA, "level": 0}] as Array[Dictionary]
	bad.offer_key = ""
	bad.opens_beat = &"nada"
	var text := "\n".join(db.validate_trial(bad))
	assert_str(text).contains("regiao 'lua'").contains("nao mora na regiao") \
			.contains("nao e' uma especie alfa").contains("nivel da alfa") \
			.contains("nao existe ou e' alfa").contains("sem nivel").contains("beat 'nada' nao existe")

	bad.companions = [] as Array[Dictionary]
	assert_str("\n".join(db.validate_trial(bad))).contains("acompanhantes")


func test_the_beat_opens_the_trial_and_a_queued_one_does_not() -> void:
	var player := PlayerData.new()
	player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	var beat := ContentDB.story_beat(&"provacao")
	assert_int(CalendarRules.week_of(beat.day)).is_equal(3)
	assert_bool(beat.blocks_period).is_true()
	player.calendar.day = beat.day - 1
	assert_int(Service.status(player, _trial())).is_equal(Service.Status.NOT_OPEN)
	player.calendar.day = beat.day
	player.calendar.pending_beats.append(&"provacao")
	assert_int(Service.status(player, _trial())).is_equal(Service.Status.NOT_OPEN)
	player.calendar.pending_beats.clear()
	player.calendar.fired_beats.append(&"provacao")
	assert_int(Service.status(player, _trial())).is_equal(Service.Status.AVAILABLE)
	assert_bool(Service.is_mandatory(player, _trial())).is_true()


func test_an_old_save_past_the_beat_gets_an_optional_trial() -> void:
	var player := _on_day(30)
	player.calendar.fired_beats.clear()
	assert_int(Service.status(player, _trial())).is_equal(Service.Status.AVAILABLE)
	assert_bool(Service.is_mandatory(player, _trial())).is_false()


func test_one_attempt_per_calendar_week() -> void:
	var player := _on_day(17)
	Service.register_attempt(player, _trial())
	assert_int(Service.last_attempt_day(player, _trial())).is_equal(17)
	for day: int in [17, 21]:
		player.calendar.day = day
		assert_int(Service.status(player, _trial())).is_equal(Service.Status.WAIT_WEEK)
		assert_bool(Service.can_offer(player, _trial())).is_false()
	player.calendar.day = 22
	assert_int(Service.status(player, _trial())).is_equal(Service.Status.AVAILABLE)
	assert_bool(Service.can_offer(player, _trial())).is_true()
	assert_bool(Service.is_mandatory(player, _trial())).is_false()


func test_mastery_and_closed_region_end_the_trial() -> void:
	var player := _on_day(20)
	player.trials.mastered.append(&"vila_allegria")
	assert_int(Service.status(player, _trial())).is_equal(Service.Status.MASTERED)
	player = _on_day(113)
	assert_int(Service.status(player, _trial())).is_equal(Service.Status.CLOSED)


func test_last_week_of_the_region() -> void:
	assert_bool(Service.is_last_week(_on_day(105), _trial())).is_false()
	assert_bool(Service.is_last_week(_on_day(106), _trial())).is_true()
	assert_bool(Service.is_last_week(_on_day(112), _trial())).is_true()


func test_without_a_team_the_first_attempt_waits() -> void:
	var player := _on_day(17)
	player.inventory.tamed_creatures.clear()
	assert_bool(Service.awaits_first(player, _trial())).is_true()
	assert_bool(Service.is_mandatory(player, _trial())).is_false()
