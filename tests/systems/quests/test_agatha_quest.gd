extends GdUnitTestSuite
## Story 6.7: a missão do segundo ovo (beat 7): o primeiro dia em que é
## oferecida, quem precisa ouvir, o ovo da recompensa e o validador.

const ID := &"agatha_segundo_ovo"
const AGATHA := &"agatha_belvedere"
const MAP := &"litoral"
const VILLAGERS: Array[StringName] = [&"fisher", &"resident", &"tobias_brisamar"]

var _player: PlayerData
var _previous_player: PlayerData
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_player = PlayerData.new()
	_player.calendar.day = 8
	GameState.player = _player


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player


func _quest() -> QuestData:
	return ContentDB.quest(ID)


func test_it_is_offered_from_the_second_week_on() -> void:
	_player.calendar.day = 7
	assert_bool(Quests.can_offer(_quest())).is_false()
	assert_int(Quests.mark_for(AGATHA)).is_equal(Quests.Interaction.NONE)
	assert_bool(Quests.accept(ID)).is_false()
	_player.calendar.day = 8
	assert_int(Quests.mark_for(AGATHA)).is_equal(Quests.Interaction.OFFER)


func test_a_closed_region_is_never_offered() -> void:
	_player.calendar.day = ContentDB.region(MAP).last_open_day + 1
	assert_bool(Quests.can_offer(_quest())).is_false()


func test_hearing_the_three_and_coming_back_gives_coins_and_one_egg() -> void:
	assert_bool(Quests.accept(ID)).is_true()
	for target in VILLAGERS:
		assert_bool(Quests.complete(ID)).is_false()
		assert_int(Quests.report_talk(target).size()).is_equal(1)
	assert_int(Quests.mark_for(AGATHA)).is_equal(Quests.Interaction.READY)
	var coins := Economy.coins(_player)
	assert_bool(Quests.complete(ID)).is_true()
	assert_int(Economy.coins(_player)).is_equal(coins + 210)
	assert_int(_player.hatchery.eggs.size()).is_equal(1)
	var egg := _player.hatchery.eggs[0]
	assert_str(String(egg.species_id)).is_equal("litoral_qualquer_1")
	## Sem incubadora, o ovo espera sem contar dias e não se perde.
	assert_int(egg.incubator_type).is_equal(EggState.NO_INCUBATOR)
	assert_bool(Hatchery.is_counting(_player.hatchery, egg)).is_false()
	assert_bool(Quests.complete(ID)).is_false()
	assert_int(_player.hatchery.eggs.size()).is_equal(1)


func test_it_expires_and_never_fails() -> void:
	assert_bool(_quest().can_fail()).is_false()
	Quests.accept(ID)
	Quests.expire_region(MAP)
	assert_int(Quests.state_of(ID)).is_equal(QuestState.State.EXPIRED)


func test_the_texts_send_the_player_to_the_village() -> void:
	assert_str(tr(_quest().objective_key)).contains("Vila Allegria")
	assert_str(tr(_quest().done_key)).contains("incubadora")


func test_the_validator_checks_the_first_day() -> void:
	var quest := _quest().duplicate() as QuestData
	assert_array(Array(ContentDB.validate_quest(quest))).is_empty()
	quest.offer_from_day = 0
	assert_str("\n".join(ContentDB.validate_quest(quest))).contains("primeiro dia 0")
	quest.offer_from_day = ContentDB.region(MAP).last_open_day + 1
	assert_str("\n".join(ContentDB.validate_quest(quest))).contains("primeiro dia")
