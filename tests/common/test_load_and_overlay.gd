extends GdUnitTestSuite
## Story 10.8: o painel do F3 (tempo de quadro) e o registro dos tempos de
## espera. Textos comparados com literais em pt_BR.

const LoadTimer := preload("res://common/load_timer.gd")
const Overlay := preload("res://scenes/debug/debug_overlay.gd")

var overlay


func before_test() -> void:
	overlay = auto_free(Overlay.new())
	add_child(overlay)


func _press_f3() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_F3
	key.physical_keycode = KEY_F3
	key.pressed = true
	overlay._input(key)


func test_f3_shows_and_hides_the_panel_on_the_debug_layer() -> void:
	assert_int(overlay.layer).is_equal(40)
	assert_bool(overlay.visible).is_false()
	assert_bool(overlay.is_processing()).is_false()
	_press_f3()
	assert_bool(overlay.visible).is_true()
	assert_bool(overlay.is_processing()).is_true()
	_press_f3()
	assert_bool(overlay.visible).is_false()
	assert_bool(overlay.is_processing()).is_false()


func test_the_panel_shows_the_frame_time_and_the_last_combat_seed() -> void:
	var text: String = overlay.text_for(12.5, 40.0)
	assert_str(text).contains("quadro 12.5 ms (pior 40.0 ms)")
	assert_str(text).contains("CPU ")
	assert_str(text).contains("seed do último combate: %d" % Dice.last_combat_seed)


func test_the_wait_record_says_what_and_how_long() -> void:
	assert_str(LoadTimer.message("Slot 2 carregado", 1234)) \
			.is_equal("Slot 2 carregado: o jogador pode agir em 1234 ms")