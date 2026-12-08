extends GdUnitTestSuite
## Chegada de viagem (Story 4.3, T5): a decisão do player.gd entre jogo novo,
## load e "chegando de viagem" (reaproveita o GameState.player). Função pura,
## sem cena.

const E := TravelArrival.Entry


func test_no_arrival_and_no_load_is_a_new_game() -> void:
	assert_int(TravelArrival.entry_for(false, TravelArrival.NONE, false)).is_equal(E.NEW_GAME)


func test_no_arrival_with_a_previous_player_is_still_a_new_game() -> void:
	## O GameState.player sobra de uma partida anterior: sem chegada, é jogo novo.
	assert_int(TravelArrival.entry_for(false, TravelArrival.NONE, true)).is_equal(E.NEW_GAME)


func test_pending_load_wins_over_everything() -> void:
	assert_int(TravelArrival.entry_for(true, TravelArrival.NONE, false)).is_equal(E.LOAD)
	assert_int(TravelArrival.entry_for(true, TravelArrival.SCHOOL_DOCK, true)).is_equal(E.LOAD)


func test_each_known_arrival_with_a_player_is_a_travel() -> void:
	for arrival in [TravelArrival.REGION, TravelArrival.SCHOOL_DOCK, TravelArrival.SCHOOL_DORM]:
		assert_int(TravelArrival.entry_for(false, arrival, true)).is_equal(E.TRAVEL)


func test_arrival_without_a_player_falls_back_to_a_new_game() -> void:
	assert_int(TravelArrival.entry_for(false, TravelArrival.REGION, false)).is_equal(E.NEW_GAME)


func test_unknown_arrival_is_not_a_travel() -> void:
	assert_int(TravelArrival.entry_for(false, &"mars", true)).is_equal(E.NEW_GAME)
	assert_bool(TravelArrival.is_valid(&"mars")).is_false()
	assert_bool(TravelArrival.is_valid(TravelArrival.NONE)).is_false()
	assert_bool(TravelArrival.is_valid(TravelArrival.SCHOOL_DORM)).is_true()
