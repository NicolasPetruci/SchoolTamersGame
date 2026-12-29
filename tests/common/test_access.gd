extends GdUnitTestSuite
## Story 9.9: cada opção de acessibilidade vale na hora, fica gravada no
## settings.cfg e, com o arquivo estragado, volta ao padrão.

const AccessState := preload("res://common/access_state.gd")
const SettingsScript := preload("res://common/settings.gd")
const HoldButton := preload("res://scenes/ui/hold_button.gd")
const BoxScript := preload("res://scenes/dialogue/dialogue_box.gd")
const MapLight := preload("res://scenes/common/map_light.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const TEMP_PATH := "user://test_settings_access.cfg"

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	Settings.path = TEMP_PATH
	DirAccess.remove_absolute(TEMP_PATH)
	Settings.load_file()


func after_test() -> void:
	DirAccess.remove_absolute(TEMP_PATH)
	Settings.path = SettingsScript.PATH
	Settings.load_file()
	TranslationServer.set_locale(_previous_locale)


func _stored(key: String) -> Variant:
	var file := ConfigFile.new()
	assert_int(file.load(TEMP_PATH)).is_equal(OK)
	return file.get_value("accessibility", key)


func _assert_defaults() -> void:
	for key: StringName in Access.CHOICES:
		assert_int(Access.value(key)).is_equal(Access.DEFAULTS.get(key, 0))
	for key: StringName in Access.TOGGLES:
		assert_bool(Access.value(key)).is_false()


func test_every_option_takes_effect_is_saved_and_survives_a_reload() -> void:
	_assert_defaults()
	for key: StringName in Access.CHOICES:
		Access.set_value(key, Access.CHOICES[key] - 1)
		assert_int(Access.value(key)).is_equal(Access.CHOICES[key] - 1)
		assert_int(_stored(key)).is_equal(Access.CHOICES[key] - 1)
	for key: StringName in Access.TOGGLES:
		Access.set_value(key, true)
		assert_bool(Access.value(key)).is_true()
		assert_bool(_stored(key)).is_true()
	Settings.load_file()
	assert_int(AccessState.colorblind).is_equal(AccessState.Colorblind.TRITANOPIA)
	assert_int(AccessState.text_size).is_equal(AccessState.TextSize.LARGE)
	assert_int(AccessState.dice_speed).is_equal(AccessState.DiceSpeed.INSTANT)
	for key: StringName in Access.TOGGLES:
		assert_bool(Access.value(key)).is_true()


func test_wrong_values_and_a_broken_file_fall_back_to_the_defaults() -> void:
	var file := ConfigFile.new()
	file.set_value("accessibility", "colorblind", 9)
	file.set_value("accessibility", "text_size", "grande")
	file.set_value("accessibility", "dice_speed", -1)
	file.set_value("accessibility", "captions", 1)
	file.save(TEMP_PATH)
	Settings.load_file()
	_assert_defaults()
	FileAccess.open(TEMP_PATH, FileAccess.WRITE).store_string("[[[ isto não é um cfg")
	Settings.load_file()
	_assert_defaults()
	Access.set_value(&"text_size", 7)
	Access.set_value(&"captions", "sim")
	_assert_defaults()


func test_text_size_grows_the_text_at_once_and_normal_is_the_usual_font() -> void:
	var label: Label = auto_free(Label.new())
	label.theme = load(UiTheme.NIGHT_PATH)
	label.text = "Tartaruga"
	add_child(label)
	await get_tree().process_frame
	var normal := label.get_minimum_size()
	Access.set_value(&"text_size", AccessState.TextSize.MEDIUM)
	await get_tree().process_frame
	var medium := label.get_minimum_size()
	assert_float(medium.y).is_greater(normal.y)
	assert_float(medium.x).is_equal(normal.x)
	Access.set_value(&"text_size", AccessState.TextSize.LARGE)
	await get_tree().process_frame
	assert_float(label.get_minimum_size().x).is_greater(medium.x)
	Access.set_value(&"text_size", AccessState.TextSize.NORMAL)
	await get_tree().process_frame
	assert_vector(label.get_minimum_size()).is_equal(normal)


func test_colorblind_mode_recolors_the_bars_at_once() -> void:
	var theme := load(UiTheme.NIGHT_PATH) as Theme
	var fill := theme.get_stylebox("fill", UiTheme.BAR_HEALTH) as StyleBoxFlat
	var usual := fill.bg_color
	Access.set_value(&"colorblind", AccessState.Colorblind.DEUTERANOPIA)
	assert_that(fill.bg_color).is_not_equal(usual)
	assert_that(fill.bg_color).is_equal(AccessState.color(&"health"))
	Access.set_value(&"colorblind", AccessState.Colorblind.OFF)
	assert_that(fill.bg_color).is_equal(usual)


func test_captions_show_only_when_on_one_at_a_time_with_a_short_queue() -> void:
	var captions = Access.captions_layer
	captions.on_sound(&"batida", "SOUND.CAPTION.A")
	assert_str(captions.text()).is_empty()
	Access.set_value(&"captions", true)
	for key: String in ["SOUND.CAPTION.A", "SOUND.CAPTION.B", "SOUND.CAPTION.C", "SOUND.CAPTION.D", "SOUND.CAPTION.D"]:
		captions.on_sound(&"batida", key)
	assert_str(captions.text()).is_equal("SOUND.CAPTION.A")
	assert_array(captions.queued()).contains_exactly(["SOUND.CAPTION.C", "SOUND.CAPTION.D"])
	captions.advance(10.0)
	assert_str(captions.text()).is_equal("SOUND.CAPTION.C")
	Access.set_value(&"captions", false)
	assert_str(captions.text()).is_empty()
	assert_array(captions.queued()).is_empty()


func _accept(button: Button, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"ui_accept"
	event.pressed = pressed
	button._gui_input(event)


func test_toggle_mode_starts_with_one_tap_and_gives_up_with_another() -> void:
	var button: HoldButton = auto_free(HoldButton.new())
	add_child(button)
	var done: Array = []
	button.pressed.connect(func() -> void: done.append(true))
	Access.set_value(&"hold_toggle", true)
	_accept(button, true)
	_accept(button, false)
	assert_bool(button.is_holding()).is_true()
	_accept(button, true)
	assert_bool(button.is_holding()).is_false()
	_accept(button, false)
	_accept(button, true)
	button._process(HoldButton.TOGGLE_SECONDS)
	assert_int(done.size()).is_equal(1)
	Access.set_value(&"hold_toggle", false)
	_accept(button, true)
	_accept(button, false)
	assert_bool(button.is_holding()).is_false()


func test_auto_dialogue_advances_but_never_answers() -> void:
	var box: BoxScript = auto_free(BoxScript.new())
	add_child(box)
	var data := PlayerData.new()
	assert_bool(box.open_conversation(ContentDB.npc(&"teo_malaquias"), "n1_1", DialogueContext.from_player(data))).is_true()
	await get_tree().process_frame
	var first: String = box._text.text
	box._process(60.0)
	assert_str(box._text.text).is_equal(first)
	Access.set_value(&"auto_dialogue", true)
	var answers: Array = []
	box.answered.connect(func(id: StringName, _tone: StringName) -> void: answers.append(id))
	for i in 40:
		if not box.is_open() or box.is_choosing():
			break
		box._process(BoxScript.auto_seconds(box._text.text))
		await get_tree().process_frame
	assert_bool(box.is_choosing()).is_true()
	box._process(600.0)
	assert_bool(box.is_choosing()).is_true()
	assert_array(answers).is_empty()


func test_reduced_effects_calm_the_map_light() -> void:
	var usual: float = MapLight.duration()
	Access.set_value(&"reduce_effects", true)
	assert_float(MapLight.duration()).is_greater(usual)


func test_dice_speed_only_shortens_what_is_shown() -> void:
	assert_float(AccessState.dice_factor()).is_equal(1.0)
	Access.set_value(&"dice_speed", AccessState.DiceSpeed.FAST)
	assert_float(AccessState.dice_factor()).is_less(1.0)
	var popup: DicePopup = auto_free(DicePopup.new())
	add_child(popup)
	Access.set_value(&"dice_speed", AccessState.DiceSpeed.INSTANT)
	Access.set_value(&"reduce_effects", true)
	popup.show_roll({"kind": &"hit", "actor": null, "actor_name": "Lia", "target": null, "natural": 20,
			"terms": [], "total": 20, "against": {}, "outcome": &"critical"})
	assert_str(popup._die_attacker.number.text).is_equal("20")
	assert_bool(popup._flash.visible).is_false()
