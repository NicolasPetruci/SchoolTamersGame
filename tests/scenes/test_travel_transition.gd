extends GdUnitTestSuite
## Transição diegética da viagem (Story 4.3, T5): cobre a tela com o papel do
## caderno, troca a cena no meio (aqui, um callable injetado) e se libera sozinha.

const TransitionScript := preload("res://scenes/common/travel_transition.gd")

var transition: CanvasLayer
var swaps: int = 0
var _previous_locale := ""


func before_test() -> void:
	swaps = 0
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	if is_instance_valid(transition):
		transition.queue_free()


func _start(time_scale: float = 1.0) -> void:
	transition = TransitionScript.new()
	add_child(transition)
	transition.start("TRAVEL.DEPARTING", func() -> void: swaps += 1, time_scale)


func test_layer_is_28() -> void:
	_start()
	assert_int(transition.layer).is_equal(28)


func test_background_is_paper_and_blocks_the_mouse() -> void:
	_start()
	var background: Control = transition.background()
	assert_int(background.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_bool(transition.find_children("*", "ProgressBar", true, false).is_empty()).is_true()


func test_text_is_the_pt_br_literal() -> void:
	_start()
	assert_str(transition.text()).is_equal("A ilha plana até a região…")


func test_blocks_player_movement_while_it_lives() -> void:
	_start()
	assert_bool(transition.is_in_group(&"blocks_player_movement")).is_true()
	assert_bool(transition.is_in_group(&"travel_transition")).is_true()


func test_total_duration_is_about_one_second() -> void:
	assert_float(TransitionScript.TOTAL_DURATION).is_between(0.8, 1.2)


func test_swaps_once_and_frees_itself() -> void:
	_start(20.0)
	await await_millis(600)
	assert_int(swaps).is_equal(1)
	assert_bool(is_instance_valid(transition)).is_false()
