extends GdUnitTestSuite
## Estação do estábulo no overworld (Story 3.4): mesmo comportamento da
## estação da incubadora (ação `interact` ou clique, só de perto, sem menu
## aberto e com o `can_open` do main.gd), com outro desenho.

const Station := preload("res://scenes/main/stable_station.gd")
const IncubatorStation := preload("res://scenes/main/incubator_station.gd")

var station
var fake_player: Node2D
var opened: int = 0


func before_test() -> void:
	opened = 0
	fake_player = auto_free(Node2D.new())
	fake_player.add_to_group("player")
	add_child(fake_player)
	station = auto_free(Station.new())
	station.open_requested.connect(func() -> void: opened += 1)
	add_child(station)


func _interact() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	return event


func test_reuses_the_incubator_station_behaviour() -> void:
	assert_bool(station is IncubatorStation).is_true()


func test_interact_near_opens() -> void:
	fake_player.global_position = station.global_position + Vector2(30, 0)
	station._unhandled_input(_interact())
	assert_int(opened).is_equal(1)


func test_interact_far_does_nothing() -> void:
	fake_player.global_position = station.global_position + Vector2(500, 0)
	station._unhandled_input(_interact())
	assert_int(opened).is_equal(0)


func test_can_open_false_blocks_key_and_click() -> void:
	station.can_open = func() -> bool: return false
	fake_player.global_position = station.global_position
	station._unhandled_input(_interact())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	station._on_input_event(null, click, 0)
	assert_int(opened).is_equal(0)


func test_interact_ignored_while_a_menu_blocks_movement() -> void:
	fake_player.global_position = station.global_position
	var menu: Node = auto_free(Node.new())
	menu.add_to_group(&"blocks_player_movement")
	add_child(menu)
	station._unhandled_input(_interact())
	assert_int(opened).is_equal(0)
