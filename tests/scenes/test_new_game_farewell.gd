extends GdUnitTestSuite
## O embarque no avatar (Story 4.10, AC 1): só o jogo novo com aluno recebe o bilhete
## e os pães; load, viagem e jogo sem aluno (multiplayer, fumaças) não.

const PlayerScene := preload("res://scenes/player/player.tscn")

var _previous_player: PlayerData
var _previous_pending_student: StudentData
var _previous_load: SaveGameData


func before_test() -> void:
	_previous_player = GameState.player
	_previous_pending_student = GameState.pending_student
	_previous_load = SaveManager.pending_load_data
	GameState.player = null
	GameState.pending_student = null
	SaveManager.pending_load_data = null
	GameState.travel_arrival = TravelArrival.NONE


func after_test() -> void:
	GameState.player = _previous_player
	GameState.pending_student = _previous_pending_student
	GameState.travel_arrival = TravelArrival.NONE
	SaveManager.pending_load_data = _previous_load


func _spawn() -> Node:
	var avatar: Node = auto_free(PlayerScene.instantiate())
	add_child(avatar)
	return avatar


func _student() -> StudentData:
	var student := StudentData.new()
	student.student_name = "Lia"
	return student


func test_new_game_gets_the_note_and_three_breads_once_and_keeps_the_potions() -> void:
	GameState.pending_student = _student()
	_spawn()
	var data := GameState.player
	assert_int(data.mail.letters.size()).is_equal(1)
	assert_int(data.inventory.count_of(ContentDB.item(&"pao_caseiro"))).is_equal(3)
	assert_int(data.inventory.count_of(ContentDB.item(&"pocao_pequena"))).is_equal(3)
	## A viagem recria o avatar: nada de novo.
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	_spawn()
	assert_int(data.mail.letters.size()).is_equal(1)
	assert_int(data.inventory.count_of(ContentDB.item(&"pao_caseiro"))).is_equal(3)


func test_without_a_student_there_is_no_note() -> void:
	_spawn()
	assert_array(GameState.player.mail.letters).is_empty()
	assert_int(GameState.player.inventory.count_of(ContentDB.item(&"pao_caseiro"))).is_equal(0)


func test_load_does_not_deliver_the_note() -> void:
	var loaded := SaveGameData.new()
	loaded.player_data = PlayerData.new()
	SaveManager.pending_load_data = loaded
	_spawn()
	assert_array(GameState.player.mail.letters).is_empty()
