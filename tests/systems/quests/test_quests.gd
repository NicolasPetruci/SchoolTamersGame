extends GdUnitTestSuite
## Story 6.4: estados, progresso, prazo, expiração, indenização, save e o
## validador das missões, com as sete missões dos moradores e a da Agatha.

const NET := &"pescador_rede"
const WATER := &"pescador_sede"
const NEST := &"menino_ninho"
const ROCK := &"menino_pedra"
const WALK := &"moradora_passeio"
const QUIZ := &"moradora_perguntas"
const ERRAND := &"barraca_recado"
const ALL: Array[StringName] = [ERRAND, NEST, ROCK, WALK, QUIZ, NET, WATER]
const MAP := &"litoral"
const WOLF := &"lobo_negro_do_mar"

var _player: PlayerData
var _previous_player: PlayerData
var _states: Array = []


func before_test() -> void:
	_previous_player = GameState.player
	_player = PlayerData.new()
	GameState.player = _player
	Economy.ensure_state(_player).coins = 200
	_states = []
	GameEvents.quest_state_changed.connect(_on_state)


func after_test() -> void:
	GameEvents.quest_state_changed.disconnect(_on_state)
	GameState.player = _previous_player


func _on_state(id: StringName, state: int) -> void:
	_states.append([id, state])


func _state(id: StringName) -> QuestState.State:
	return Quests.state_of(id)


func _quest(id: StringName) -> QuestData:
	return ContentDB.quest(id)


func _close_region() -> void:
	_player.calendar.day = ContentDB.region(MAP).last_open_day + 1
	GameEvents.day_advanced.emit(_player.calendar.day)
	GameEvents.region_closed.emit(MAP)


func _next_day(days: int = 1) -> void:
	for i in days:
		_player.calendar.day += 1
		GameEvents.day_advanced.emit(_player.calendar.day)


func _water(amount: int) -> void:
	_player.inventory.add_item(ContentDB.item(&"agua_de_coco"), amount)


func _water_count() -> int:
	return _player.inventory.count_of(ContentDB.item(&"agua_de_coco"))


# --- Conteúdo ---

func test_the_village_has_one_quest_of_each_type() -> void:
	var kinds: Array = []
	for quest in ContentDB.quests():
		## A da Agatha é de quem estuda na escola (test_agatha_quest.gd).
		if quest.giver_id == &"agatha_belvedere":
			continue
		assert_str(String(quest.region_id)).is_equal(String(MAP))
		assert_str(String(quest.giver_id)).is_not_equal("tobias_brisamar")
		kinds.append(quest.kind)
	assert_array(kinds).contains_exactly_in_any_order(QuestData.Kind.values())


func test_the_real_quests_pass_the_validator() -> void:
	assert_array(Array(ContentDB.validate_quests(ContentDB.QUESTS_DIR))).is_empty()


func test_rewards_beat_the_allowance_and_indemnity_is_smaller() -> void:
	var allowance := BalanceConfig.current().monthly_allowance
	for quest in ContentDB.quests():
		assert_int(quest.reward_coins).is_between(210, 300)
		assert_int(quest.reward_coins).is_greater(allowance)
		assert_int(quest.indemnity).is_less(quest.reward_coins)


func test_validator_catches_broken_quests() -> void:
	var broken := _quest(WALK).duplicate() as QuestData
	broken.reward_coins = 100
	broken.cell = Vector2i(0, 31)
	broken.giver_id = &"ninguem"
	broken.title_key = "QUEST.NAO.EXISTE"
	var errors := "\n".join(ContentDB.validate_quest(broken))
	assert_str(errors).contains("recompensa").contains("onde nao se anda").contains("ninguem").contains("QUEST.NAO.EXISTE")
	var free := _quest(NET).duplicate() as QuestData
	free.indemnity = 10
	free.species_id = &"dragao_de_pano"
	errors = "\n".join(ContentDB.validate_quest(free))
	assert_str(errors).contains("indenizacao").contains("dragao_de_pano")


func test_validator_finds_missing_and_circular_requirements() -> void:
	var a := QuestData.new()
	var b := QuestData.new()
	a.requires = [&"b"]
	b.requires = [&"a", &"sumida"]
	var errors := "\n".join(ContentDB.validate_quest_requirements({&"a": a, &"b": b}))
	assert_str(errors).contains("ciclo").contains("sumida")


# --- Estados ---

func test_no_entry_means_available_and_offered() -> void:
	assert_int(_state(NET)).is_equal(QuestState.State.AVAILABLE)
	var found := Quests.interaction(&"fisher")
	assert_int(found["kind"]).is_equal(Quests.Interaction.OFFER)
	assert_str(String(found["quest"].id)).is_equal(String(NET))
	assert_int(Quests.mark_for(&"fisher")).is_equal(Quests.Interaction.OFFER)
	assert_int(Quests.mark_for(&"tobias_brisamar")).is_equal(Quests.Interaction.NONE)


func test_declined_offers_take_turns() -> void:
	Quests.mark_heard(NET)
	assert_str(String(Quests.interaction(&"fisher")["quest"].id)).is_equal(String(WATER))
	Quests.mark_heard(WATER)
	assert_str(String(Quests.interaction(&"fisher")["quest"].id)).is_equal(String(NET))


func test_a_giver_has_one_active_quest_at_a_time() -> void:
	assert_bool(Quests.accept(NET)).is_true()
	assert_bool(Quests.accept(NET)).is_false()
	assert_bool(Quests.accept(WATER)).is_false()
	assert_int(Quests.interaction(&"fisher")["kind"]).is_equal(Quests.Interaction.REMIND)
	assert_int(Quests.mark_for(&"fisher")).is_equal(Quests.Interaction.NONE)
	assert_array(_states).is_equal([[NET, QuestState.State.ACTIVE]])


func test_nothing_counts_before_accepting() -> void:
	Quests.report_defeated(MAP, [WOLF, WOLF, WOLF])
	Quests.report_nest(MAP)
	Quests.report_cell(MAP, _quest(ROCK).cell)
	assert_array(Quests.report_talk(&"fisher")).is_empty()
	Quests.accept(NET)
	Quests.accept(NEST)
	assert_int(Quests.progress_of(_quest(NET))).is_equal(0)
	assert_int(Quests.progress_of(_quest(NEST))).is_equal(0)


func test_defeat_counts_wild_creatures_of_the_region_and_pays_once() -> void:
	Quests.accept(NET)
	Quests.report_defeated(&"outra", [WOLF, WOLF, WOLF])
	Quests.report_defeated(MAP, [WOLF, WOLF])
	assert_int(Quests.progress_of(_quest(NET))).is_equal(2)
	assert_bool(Quests.complete(NET)).is_false()
	Quests.report_defeated(MAP, [WOLF, WOLF])
	assert_int(Quests.progress_of(_quest(NET))).is_equal(3)
	assert_int(Quests.mark_for(&"fisher")).is_equal(Quests.Interaction.READY)
	assert_bool(Quests.complete(NET)).is_true()
	assert_int(Economy.coins()).is_equal(450)
	assert_bool(Quests.complete(NET)).is_false()
	assert_bool(Quests.fail(NET)).is_false()
	assert_bool(Quests.accept(NET)).is_false()
	Quests.expire_region(MAP)
	assert_int(_state(NET)).is_equal(QuestState.State.COMPLETED)
	assert_int(Economy.coins()).is_equal(450)


func test_species_filter_only_counts_that_species() -> void:
	var quest := _quest(NET).duplicate() as QuestData
	quest.species_id = WOLF
	Quests.accept(NET)
	var original := _quest(NET).species_id
	_quest(NET).species_id = WOLF
	Quests.report_defeated(MAP, [&"outro", WOLF])
	_quest(NET).species_id = original
	assert_int(Quests.progress_of(_quest(NET))).is_equal(1)


func test_delivery_takes_all_or_nothing() -> void:
	Quests.accept(WATER)
	_water(2)
	assert_bool(Quests.complete(WATER)).is_false()
	assert_int(_water_count()).is_equal(2)
	_water(2)
	assert_int(Quests.interaction(&"fisher")["kind"]).is_equal(Quests.Interaction.READY)
	assert_bool(Quests.complete(WATER)).is_true()
	assert_int(_water_count()).is_equal(1)
	assert_int(Economy.coins()).is_equal(440)


func test_nest_and_item_reward_that_does_not_fit_is_kept() -> void:
	var fish := ContentDB.item(&"peixe_na_brasa")
	_player.inventory.add_item(fish, fish.max_stack - 1)
	Quests.accept(NEST)
	Quests.report_nest(MAP)
	assert_bool(Quests.complete(NEST)).is_true()
	assert_int(_player.inventory.count_of(fish)).is_equal(fish.max_stack)
	assert_int(Quests.entry_of(NEST).pending_items[&"peixe_na_brasa"]).is_equal(1)
	assert_dict(Quests.deliver_pending(NEST)).is_empty()
	_player.inventory.remove_item(fish)
	assert_dict(Quests.deliver_pending(NEST)).is_equal({&"peixe_na_brasa": 1})
	assert_dict(Quests.entry_of(NEST).pending_items).is_empty()


func test_kept_items_arrive_after_the_region_closes() -> void:
	var fish := ContentDB.item(&"peixe_na_brasa")
	_player.inventory.add_item(fish, fish.max_stack)
	Quests.accept(NEST)
	Quests.report_nest(MAP)
	Quests.complete(NEST)
	_player.inventory.remove_item(fish)
	_player.inventory.remove_item(fish)
	_close_region()
	_next_day()
	assert_int(_player.inventory.count_of(fish)).is_equal(fish.max_stack)
	assert_dict(Quests.entry_of(NEST).pending_items).is_empty()


func test_egg_reward_goes_to_the_hatchery() -> void:
	var quest := _quest(ROCK)
	quest.reward_egg = &"litoral_qualquer_1"
	Quests.accept(ROCK)
	Quests.report_cell(MAP, quest.cell)
	Quests.complete(ROCK)
	quest.reward_egg = &""
	assert_int(_player.hatchery.eggs.size()).is_equal(1)
	assert_str(String(_player.hatchery.eggs[0].species_id)).is_equal("litoral_qualquer_1")


func test_place_counts_within_the_radius() -> void:
	Quests.accept(ROCK)
	var quest := _quest(ROCK)
	Quests.report_cell(MAP, quest.cell + Vector2i(quest.radius + 1, 0))
	assert_int(Quests.progress_of(quest)).is_equal(0)
	Quests.report_cell(MAP, quest.cell + Vector2i(-quest.radius, quest.radius))
	assert_int(Quests.progress_of(quest)).is_equal(1)
	assert_int(Quests.mark_for(&"boy")).is_equal(Quests.Interaction.READY)


func test_escort_completes_on_arrival_with_a_notice() -> void:
	Quests.accept(WALK)
	Quests.report_cell(MAP, _quest(WALK).cell)
	assert_int(_state(WALK)).is_equal(QuestState.State.COMPLETED)
	assert_int(Economy.coins()).is_equal(480)
	assert_str(String(Quests.next_notice().id)).is_equal(String(WALK))
	Quests.clear_notice(WALK)
	assert_object(Quests.next_notice()).is_null()


func test_escort_fails_on_leaving_and_the_balance_goes_negative_once() -> void:
	Economy.ensure_state(_player).coins = 30
	Quests.accept(WALK)
	Quests.report_left(MAP)
	Quests.report_left(MAP)
	assert_int(_state(WALK)).is_equal(QuestState.State.FAILED)
	assert_int(Economy.coins()).is_equal(-70)
	assert_bool(Economy.can_afford(1)).is_false()
	assert_bool(Economy.spend(1)).is_false()
	assert_bool(Quests.accept(WALK)).is_false()
	assert_str(String(Quests.next_notice().id)).is_equal(String(WALK))
	## A recompensa abate a dívida.
	Economy.add_coins(100)
	assert_int(Economy.coins()).is_equal(30)


func test_quiz_passes_at_the_minimum_and_fails_below() -> void:
	Quests.accept(QUIZ)
	assert_bool(Quests.complete(QUIZ)).is_false()
	assert_bool(Quests.answer_quiz(QUIZ, _quest(QUIZ).min_correct)).is_true()
	assert_int(_state(QUIZ)).is_equal(QuestState.State.COMPLETED)
	assert_int(Economy.coins()).is_equal(430)
	_player.quests.clear()
	Quests.accept(QUIZ)
	assert_bool(Quests.answer_quiz(QUIZ, _quest(QUIZ).min_correct - 1)).is_false()
	assert_int(_state(QUIZ)).is_equal(QuestState.State.FAILED)
	assert_int(Economy.coins()).is_equal(350)


func test_talking_counts_each_person_once() -> void:
	Quests.accept(ERRAND)
	assert_int(Quests.report_talk(&"fisher").size()).is_equal(1)
	assert_int(Quests.report_talk(&"fisher").size()).is_equal(0)
	Quests.report_talk(&"tobias_brisamar")
	assert_int(Quests.progress_of(_quest(ERRAND))).is_equal(1)
	Quests.report_talk(&"resident")
	Quests.report_talk(&"boy")
	assert_int(Quests.mark_for(&"stall")).is_equal(Quests.Interaction.READY)
	assert_bool(Quests.complete(ERRAND)).is_true()


func test_requirements_hide_the_quest_until_completed() -> void:
	var quest := _quest(NET)
	quest.requires = [ROCK]
	assert_str(String(Quests.interaction(&"fisher")["quest"].id)).is_equal(String(WATER))
	Quests.accept(ROCK)
	Quests.report_cell(MAP, _quest(ROCK).cell)
	Quests.complete(ROCK)
	assert_bool(Quests.can_offer(quest)).is_true()
	quest.requires = []


# --- Prazo e fim da região ---

func test_deadline_fails_the_day_after_the_last_one() -> void:
	Quests.accept(WATER)
	_next_day(7)
	assert_int(_state(WATER)).is_equal(QuestState.State.ACTIVE)
	_next_day()
	assert_int(_state(WATER)).is_equal(QuestState.State.FAILED)
	assert_int(Economy.coins()).is_equal(140)
	_next_day()
	assert_int(Economy.coins()).is_equal(140)


func test_a_deadline_past_the_region_end_expires_without_charging() -> void:
	_player.calendar.day = ContentDB.region(MAP).last_open_day - 2
	Quests.accept(WATER)
	_close_region()
	assert_int(_state(WATER)).is_equal(QuestState.State.EXPIRED)
	assert_int(Economy.coins()).is_equal(200)


func test_region_closing_expires_active_and_available_wherever_the_player_is() -> void:
	Quests.accept(NET)
	Quests.accept(WALK)
	Quests.mark_heard(NEST)
	_close_region()
	for id in ALL:
		assert_int(_state(id)).override_failure_message(id).is_equal(QuestState.State.EXPIRED)
	## Só o que estava aceito vira aviso.
	var noticed := ALL.filter(func(id: StringName) -> bool: return Quests.entry_of(id).notice)
	assert_array(noticed).contains_exactly_in_any_order([NET, WALK])
	assert_int(Economy.coins()).is_equal(200)
	assert_bool(Quests.accept(ERRAND)).is_false()
	assert_int(Quests.mark_for(&"stall")).is_equal(Quests.Interaction.NONE)
	var count := _states.size()
	GameEvents.region_closed.emit(MAP)
	assert_int(_states.size()).is_equal(count)


# --- Save ---

func test_save_keeps_states_progress_and_debt() -> void:
	Economy.ensure_state(_player).coins = 10
	Quests.accept(NET)
	Quests.report_defeated(MAP, [WOLF])
	Quests.accept(ERRAND)
	Quests.report_talk(&"boy")
	Quests.accept(WALK)
	Quests.report_left(MAP)
	Quests.mark_heard(ROCK)
	Quests.entry_of(NET).pending_items[&"agua_de_coco"] = 2
	var json := JSON.stringify(SaveSerializer.player_to_dict(_player))
	var loaded := SaveSerializer.player_from_dict(JSON.parse_string(json))
	assert_int(loaded.economy.coins).is_equal(-90)
	assert_int(Quests.state_of(NET, loaded)).is_equal(QuestState.State.ACTIVE)
	assert_int(Quests.progress_of(_quest(NET), loaded)).is_equal(1)
	assert_int(Quests.entry_of(NET, loaded).pending_items[&"agua_de_coco"]).is_equal(2)
	assert_array(Quests.entry_of(ERRAND, loaded).talked).is_equal([&"boy"])
	assert_int(Quests.state_of(WALK, loaded)).is_equal(QuestState.State.FAILED)
	assert_bool(Quests.entry_of(WALK, loaded).notice).is_true()
	assert_int(Quests.entry_of(ROCK, loaded).heard).is_greater(0)


func test_old_and_broken_saves_open_with_defaults() -> void:
	var old := SaveSerializer.player_to_dict(_player)
	old.erase("quests")
	assert_dict(SaveSerializer.player_from_dict(old).quests).is_empty()
	old["quests"] = "lixo"
	assert_dict(SaveSerializer.player_from_dict(old).quests).is_empty()
	old["quests"] = {"sumiu": {"state": 1}, String(NET): {"state": 99}, String(WATER): 4,
			String(NEST): {"state": 1, "progress": 500, "accepted_day": 9999, "heard": -3, "talked": [1, "boy"],
			"notice": "sim", "pending_items": {"nada": 3, "agua_de_coco": -1}},
			String(WALK): {"state": 1}}
	var loaded := SaveSerializer.player_from_dict(old)
	assert_array(loaded.quests.keys()).contains_exactly_in_any_order([NEST, WALK])
	var entry := Quests.entry_of(NEST, loaded)
	assert_int(entry.progress).is_equal(1)
	assert_int(entry.accepted_day).is_equal(1)
	assert_int(entry.heard).is_equal(0)
	assert_bool(entry.notice).is_false()
	assert_dict(entry.pending_items).is_empty()
	assert_int(Quests.state_of(WALK, loaded)).is_equal(QuestState.State.AVAILABLE)


func test_loading_with_the_region_closed_expires_the_active_ones() -> void:
	Quests.accept(NET)
	_player.calendar.day = ContentDB.region(MAP).last_open_day + 1
	var loaded := SaveSerializer.player_from_dict(SaveSerializer.player_to_dict(_player))
	assert_int(Quests.state_of(NET, loaded)).is_equal(QuestState.State.EXPIRED)
