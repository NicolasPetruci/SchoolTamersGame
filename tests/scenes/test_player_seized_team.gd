extends GdUnitTestSuite
## Avatar com o time confiscado (Story 4.6, revisão): o `player.gd` só dá a criatura
## inicial no jogo novo. No load e na viagem o time vazio continua vazio, senão
## carregar o save ou voltar da região furaria o confisco.

const PlayerScene := preload("res://scenes/player/player.tscn")

var _previous_player: PlayerData
var _previous_pending_student: StudentData
var _previous_load: SaveGameData


func before_test() -> void:
	_previous_player = GameState.player
	_previous_pending_student = GameState.pending_student
	_previous_load = SaveManager.pending_load_data
	GameState.pending_student = null
	SaveManager.pending_load_data = null
	GameState.travel_arrival = TravelArrival.NONE


func after_test() -> void:
	GameState.player = _previous_player
	GameState.pending_student = _previous_pending_student
	GameState.travel_arrival = TravelArrival.NONE
	SaveManager.pending_load_data = _previous_load


func _punished_player() -> PlayerData:
	var data := PlayerData.new()
	data.inventory.seized_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar", 2))
	data.calendar.warnings = 10
	data.calendar.detention_until = 11
	return data


func _spawn_player() -> Node:
	var avatar: Node = auto_free(PlayerScene.instantiate())
	add_child(avatar)
	return avatar


func test_travel_arrival_keeps_the_empty_team_and_the_seized_creatures() -> void:
	for arrival: StringName in [TravelArrival.SCHOOL_DOCK, TravelArrival.REGION, TravelArrival.SCHOOL_DORM]:
		var data := _punished_player()
		GameState.player = data
		GameState.travel_arrival = arrival
		_spawn_player()
		assert_object(GameState.player).is_same(data)
		assert_array(data.inventory.tamed_creatures).is_empty()
		assert_int(data.inventory.seized_creatures.size()).is_equal(1)


func test_load_keeps_the_empty_team_and_the_seized_creatures() -> void:
	var data := _punished_player()
	var loaded := SaveGameData.new()
	loaded.player_data = data
	SaveManager.pending_load_data = loaded
	GameState.player = null
	_spawn_player()
	assert_object(GameState.player).is_same(data)
	assert_array(data.inventory.tamed_creatures).is_empty()
	assert_int(data.inventory.seized_creatures.size()).is_equal(1)
	assert_object(SaveManager.pending_load_data).is_null()


## Contraste: o jogo novo com time vazio recebe a criatura inicial.
func test_new_game_with_an_empty_team_still_gets_the_starter() -> void:
	GameState.player = null
	var avatar := _spawn_player()
	assert_int(GameState.player.inventory.tamed_creatures.size()).is_equal(1)
	assert_object(avatar).is_not_null()
