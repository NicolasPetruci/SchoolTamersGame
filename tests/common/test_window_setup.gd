extends GdUnitTestSuite
## Janela na abertura e atalhos de tela cheia: as decisões puras do
## window_setup.gd (a janela em si não existe no headless).

const WindowSetupScript := preload("res://common/window_setup.gd")

const DOUBLE := Vector2i(1280, 720)
const TITLE_BAR := Vector2i(16, 39)


func _key(keycode: Key, alt: bool = false, pressed: bool = true, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.alt_pressed = alt
	event.pressed = pressed
	event.echo = echo
	return event


func test_window_that_does_not_fit_starts_fullscreen() -> void:
	## Monitor 1360×768, área útil 1360×720: os 720 cabem, a barra de título não.
	assert_bool(WindowSetupScript.starts_fullscreen(Vector2i(1360, 720), DOUBLE, TITLE_BAR)).is_true()
	assert_bool(WindowSetupScript.starts_fullscreen(Vector2i(1280, 1000), DOUBLE, TITLE_BAR)).is_true()


func test_window_that_fits_stays_windowed() -> void:
	assert_bool(WindowSetupScript.starts_fullscreen(Vector2i(1920, 1032), DOUBLE, TITLE_BAR)).is_false()
	## Justo no limite ainda cabe.
	assert_bool(WindowSetupScript.starts_fullscreen(DOUBLE + TITLE_BAR, DOUBLE, TITLE_BAR)).is_false()


func test_unknown_usable_area_changes_nothing() -> void:
	assert_bool(WindowSetupScript.starts_fullscreen(Vector2i.ZERO, DOUBLE, TITLE_BAR)).is_false()


func test_windowed_size_is_the_largest_that_fits() -> void:
	assert_vector(WindowSetupScript.windowed_size(Vector2i(1920, 1032), TITLE_BAR)).is_equal(DOUBLE)
	assert_vector(WindowSetupScript.windowed_size(Vector2i(1360, 720), TITLE_BAR)).is_equal(Vector2i(640, 360))


## A escala continua inteira e a sobra vira área visível, sem faixa preta.
func test_content_size_fills_the_window() -> void:
	assert_vector(WindowSetupScript.content_size(Vector2i(1360, 768))).is_equal(Vector2i(680, 384))
	assert_vector(WindowSetupScript.content_size(DOUBLE)).is_equal(Vector2i(640, 360))
	assert_vector(WindowSetupScript.content_size(Vector2i(1920, 1080))).is_equal(Vector2i(640, 360))
	assert_vector(WindowSetupScript.content_size(Vector2i(640, 360))).is_equal(Vector2i(640, 360))
	assert_vector(WindowSetupScript.content_size(Vector2i(1200, 700))).is_equal(Vector2i(1200, 700))
	## Minimizada: nunca abaixo da base.
	assert_vector(WindowSetupScript.content_size(Vector2i.ZERO)).is_equal(Vector2i(640, 360))


func test_f11_and_alt_enter_toggle() -> void:
	assert_bool(WindowSetupScript.is_toggle_event(_key(KEY_F11))).is_true()
	assert_bool(WindowSetupScript.is_toggle_event(_key(KEY_ENTER, true))).is_true()
	assert_bool(WindowSetupScript.is_toggle_event(_key(KEY_KP_ENTER, true))).is_true()


func test_other_keys_do_not_toggle() -> void:
	assert_bool(WindowSetupScript.is_toggle_event(_key(KEY_ENTER))).is_false()
	assert_bool(WindowSetupScript.is_toggle_event(_key(KEY_F11, false, false))).is_false()
	assert_bool(WindowSetupScript.is_toggle_event(_key(KEY_F11, false, true, true))).is_false()
	assert_bool(WindowSetupScript.is_toggle_event(InputEventAction.new())).is_false()


func test_headless_window_is_left_alone() -> void:
	assert_bool(WindowSetup.can_manage_window()).is_false()


func test_fullscreen_modes() -> void:
	assert_bool(WindowSetupScript.is_fullscreen_mode(Window.MODE_FULLSCREEN)).is_true()
	assert_bool(WindowSetupScript.is_fullscreen_mode(Window.MODE_EXCLUSIVE_FULLSCREEN)).is_true()
	assert_bool(WindowSetupScript.is_fullscreen_mode(Window.MODE_WINDOWED)).is_false()
