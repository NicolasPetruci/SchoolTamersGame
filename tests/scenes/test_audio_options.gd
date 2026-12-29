extends GdUnitTestSuite
## Story 9.7: a aba Opções do Caderno. Os volumes por teclado, controle e mouse,
## com efeito e gravação na hora, o anel de foco e a volta às abas.

const NotebookUiScript := preload("res://scenes/notebook/notebook_ui.gd")
const SettingsScript := preload("res://common/settings.gd")
const TEMP_PATH := "user://test_settings_ui.cfg"

var ui: NotebookUiScript
var _previous_locale := ""
var _saved_tab := 0
var _played: Array[StringName] = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_saved_tab = GameState.notebook_tab
	Settings.path = TEMP_PATH
	Settings.load_file()
	_played = []
	Sfx.reset_limits()
	Sfx.played.connect(_on_played)
	ui = auto_free(NotebookUiScript.new())
	add_child(ui)
	ui.open_on(NotebookUiScript.TAB_OPTIONS)


func after_test() -> void:
	Sfx.played.disconnect(_on_played)
	if FileAccess.file_exists(TEMP_PATH):
		DirAccess.remove_absolute(TEMP_PATH)
	Settings.path = SettingsScript.PATH
	Settings.load_file()
	GameState.notebook_tab = _saved_tab
	TranslationServer.set_locale(_previous_locale)
	## Há casos que terminam no gamepad: o teste seguinte no mesmo processo
	## começa no teclado.
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = true
	Controls.observe(key)


func _on_played(event: StringName) -> void:
	_played.append(event)


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		ui.get_viewport().push_input(event)


func _joy(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		ui.get_viewport().push_input(event)


## O Slider lê o D-pad pelo estado do Input, não só pelo evento: o direcional
## dele tem de entrar pelo Input, como o de um controle de verdade.
func _joy_real(button: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await await_idle_frame()


func _sliders() -> Array[HSlider]:
	return ui.options_page().audio.sliders


func _focused() -> Control:
	return ui.get_viewport().gui_get_focus_owner()


func test_tab_shows_four_volumes_and_no_empty_text() -> void:
	assert_bool(ui.options_page().visible).is_true()
	assert_int(_sliders().size()).is_equal(4)
	assert_str(ui.title_text()).is_equal("Opções")
	assert_int(int(_sliders()[1].value)).is_equal(60)
	assert_str(ui.options_page().audio.value_text(1)).is_equal("60%")


func test_keyboard_changes_the_volume_and_saves_at_once() -> void:
	_key(KEY_RIGHT)
	assert_object(_focused()).is_same(_sliders()[0])
	assert_str(ui.options_page().audio.name_text(0)).is_equal("▸ Geral")
	assert_str(ui.options_page().audio.name_text(1)).is_equal("Música")
	_key(KEY_LEFT)
	assert_int(Settings.volume(&"master")).is_equal(75)
	_key(KEY_DOWN)
	assert_object(_focused()).is_same(_sliders()[1])
	_key(KEY_RIGHT)
	assert_int(Settings.volume(&"music")).is_equal(65)
	var file := ConfigFile.new()
	assert_int(file.load(TEMP_PATH)).is_equal(OK)
	assert_int(file.get_value("audio", "music")).is_equal(65)


func test_gamepad_changes_the_volume_and_plays_a_sample() -> void:
	_joy(JOY_BUTTON_DPAD_RIGHT)
	_joy(JOY_BUTTON_DPAD_DOWN)
	_joy(JOY_BUTTON_DPAD_DOWN)
	Sfx.reset_limits()
	_played = []
	await _joy_real(JOY_BUTTON_DPAD_LEFT)
	assert_object(_focused()).is_same(_sliders()[2])
	assert_int(Settings.volume(&"sfx")).is_equal(75)
	assert_array(_played).contains([&"amostra"])


func test_mouse_value_takes_effect_and_zero_says_mute() -> void:
	_sliders()[3].value = 0
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"UI"))).is_true()
	assert_str(ui.options_page().audio.value_text(3)).is_equal("Mudo")


func test_focus_is_a_vertical_ring_and_cancel_returns_to_the_tab() -> void:
	_key(KEY_RIGHT)
	_key(KEY_UP)
	## Story 9.9: o anel termina no último controle de Acessibilidade.
	assert_object(_focused()).is_same(ui.options_page().panel.ring().back())
	_key(KEY_DOWN)
	assert_object(_focused()).is_same(_sliders()[0])
	_joy(JOY_BUTTON_B)
	assert_bool(ui.is_open()).is_true()
	assert_object(_focused()).is_same(ui.tab_buttons()[NotebookUiScript.TAB_OPTIONS])
	_joy(JOY_BUTTON_B)
	assert_bool(ui.is_open()).is_false()


## Com as explicações (Story 9.9) a página rola: a largura continua cabendo e a
## rolagem leva cada volume inteiro para dentro da página.
func test_the_volumes_fit_the_left_page_in_the_smallest_window() -> void:
	ui.apply_layout(Vector2(640, 360))
	var left: Rect2 = ui.page_rects()[0]
	assert_bool(left.size.x >= ui.options_page().audio.get_combined_minimum_size().x).is_true()
	var view: ScrollContainer = ui.options_page().panel.scrolls()[0]
	for slider in _sliders():
		slider.grab_focus()
		await await_idle_frame()
		await await_idle_frame()
		assert_bool(view.get_global_rect().grow(0.5).encloses(slider.get_global_rect())).is_true()
