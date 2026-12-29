extends GdUnitTestSuite
## Story 9.8: o mapa de controles. Varredura (nenhuma ação sem teclado ou sem
## controle, nenhum texto com tecla fixa), glifos por dispositivo, remapeamento
## com conflito e restauração, vibração, segurar para confirmar e a gravação da
## tela cheia.

const SettingsScript := preload("res://common/settings.gd")
const ControlsScript := preload("res://common/controls.gd")
const GlyphArt := preload("res://common/glyph_art.gd")
const InputGlyph := preload("res://scenes/ui/input_glyph.gd")
const HoldButton := preload("res://scenes/ui/hold_button.gd")
const ControlsScreen := preload("res://scenes/ui/controls_screen.gd")
const Rumble := preload("res://common/rumble.gd")
const ScreenKeyboard := preload("res://scenes/ui/screen_keyboard.gd")
const TEMP_PATH := "user://test_settings_controls.cfg"

## Textos que citam uma tecla fixa de propósito: a rede de segurança (Esc, setas,
## Enter não se remapeiam) e o nome da tecla de espaço do teclado na tela.
const FIXED_ON_PURPOSE: Array[String] = ["CONTROLS.HINT", "CONTROLS.PRESS_KEY", "KEYBOARD.SPACE"]

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	Settings.path = TEMP_PATH
	_delete()
	Settings.load_file()
	_use_keyboard()


func after_test() -> void:
	_delete()
	Settings.path = SettingsScript.PATH
	Settings.load_file()
	_use_keyboard()
	TranslationServer.set_locale(_previous_locale)


func _delete() -> void:
	if FileAccess.file_exists(TEMP_PATH):
		DirAccess.remove_absolute(TEMP_PATH)


func _key(keycode: Key, pressed := true) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	return event


func _button(index: JoyButton, pressed := true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = pressed
	return event


func _use_keyboard() -> void:
	Controls.observe(_key(KEY_SHIFT))


func _use_pad() -> void:
	Controls.observe(_button(JOY_BUTTON_Y))


func _push(event: InputEvent) -> void:
	get_viewport().push_input(event)


func test_every_action_has_a_keyboard_and_a_pad_binding() -> void:
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("ui_") or String(action).begins_with("debug_"):
			continue
		assert_bool(ControlsScript.ACTIONS.has(action)).override_failure_message("ação fora do mapa: %s" % action).is_true()
	for action: StringName in ControlsScript.ACTIONS:
		assert_str(Controls.primary_code(action, ControlsScript.KEYBOARD)) \
				.override_failure_message("%s sem tecla" % action).is_not_empty()
		if not ControlsScript.KEYBOARD_ONLY.has(action):
			assert_str(Controls.primary_code(action, ControlsScript.PAD)) \
					.override_failure_message("%s sem botão do controle" % action).is_not_empty()


func test_no_two_default_actions_fight_for_a_button() -> void:
	for which: StringName in [ControlsScript.KEYBOARD, ControlsScript.PAD]:
		for action: StringName in Controls.actions_for(which):
			for code in Controls.codes_of(action, which):
				assert_array(Controls.conflicts(action, which, code)) \
						.override_failure_message("%s e outra em %s" % [action, code]).is_empty()


func test_no_text_names_a_fixed_key() -> void:
	var pattern := RegEx.create_from_string(
			"\\b(F11|Tab|Esc|Enter|Espaço|LB|RB|LT|RT|Ctrl|Shift)\\b|\\([A-Z]\\)|\\b[A-Z] ?/ ?[A-Z]\\b|[Tt]ecla [A-Z]\\b")
	for path: String in ["res://data/localization/ui.csv", "res://data/localization/dialogue.csv"]:
		var file := FileAccess.open(path, FileAccess.READ)
		assert_object(file).is_not_null()
		file.get_csv_line()
		while not file.eof_reached():
			var line := file.get_csv_line()
			if line.size() < 2 or FIXED_ON_PURPOSE.has(line[0]):
				continue
			assert_object(pattern.search(line[1])) \
					.override_failure_message("tecla fixa em %s: %s" % [line[0], line[1]]).is_null()


func test_small_stick_and_mouse_nudges_do_not_switch_device() -> void:
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 0.3
	Controls.observe(stick)
	assert_bool(Controls.is_pad()).is_false()
	stick.axis_value = 0.9
	Controls.observe(stick)
	assert_bool(Controls.is_pad()).is_true()
	var mouse := InputEventMouseMotion.new()
	mouse.relative = Vector2(2, 1)
	Controls.observe(mouse)
	assert_bool(Controls.is_pad()).is_true()
	mouse.relative = Vector2(20, 0)
	Controls.observe(mouse)
	assert_bool(Controls.is_pad()).is_false()


func test_the_glyph_follows_the_device_and_the_new_binding() -> void:
	var glyph: InputGlyph = auto_free(InputGlyph.new(&"student_intervene"))
	add_child(glyph)
	assert_str(glyph.code()).is_equal("k:82")
	assert_object(glyph.texture).is_same(GlyphArt.texture("k:82", &"xbox"))
	_use_pad()
	assert_str(glyph.code()).is_equal("b:3")
	assert_object(glyph.texture).is_same(GlyphArt.texture("b:3", &"xbox"))
	Controls.swap(&"student_intervene", "b:7")
	assert_str(glyph.code()).is_equal("b:7")
	assert_str(String(ControlsScript.family_of("Sony DualSense Wireless Controller"))).is_equal("ps")
	assert_str(String(ControlsScript.family_of("Xbox 360 Controller"))).is_equal("xbox")


## Todo botão e tecla dos padrões tem desenho próprio (nada cai no "?").
func test_every_default_binding_has_a_glyph() -> void:
	for action: StringName in ControlsScript.ACTIONS:
		for which: StringName in [ControlsScript.KEYBOARD, ControlsScript.PAD]:
			var code := Controls.primary_code(action, which)
			if code == "":
				continue
			if code.begins_with("k:"):
				assert_str(GlyphArt.key_label(code.substr(2).to_int())).is_not_equal("?")
			else:
				assert_int(GlyphArt.image(code, &"ps").get_height()).is_equal(GlyphArt.HEIGHT)


func test_rebinding_saves_and_reloads() -> void:
	assert_bool(Controls.rebind(&"interact", "k:%d" % KEY_T)).is_true()
	assert_bool(_key(KEY_T).is_action(&"interact")).is_true()
	assert_bool(_key(KEY_E).is_action(&"interact")).is_false()
	Settings.load_file()
	assert_str(Controls.primary_code(&"interact", ControlsScript.KEYBOARD)).is_equal("k:%d" % KEY_T)
	## O controle não mudou.
	assert_str(Controls.primary_code(&"interact", ControlsScript.PAD)).is_equal("b:0")


func test_reserved_keys_cannot_be_taken_and_safety_net_stays() -> void:
	assert_bool(Controls.rebind(&"interact", "k:%d" % KEY_ESCAPE)).is_false()
	assert_bool(Controls.rebind(&"ui_accept", "k:%d" % KEY_J)).is_true()
	assert_bool(_key(KEY_ENTER).is_action(&"ui_accept")).is_true()
	assert_bool(_key(KEY_J).is_action(&"ui_accept")).is_true()
	assert_bool(Controls.rebind(&"ui_cancel", "b:7")).is_true()
	assert_bool(_key(KEY_ESCAPE).is_action(&"ui_cancel")).is_true()


func test_conflict_swaps_or_is_left_alone() -> void:
	var intervene := "b:3"
	assert_array(Controls.conflicts(&"combat_log", ControlsScript.PAD, intervene)).contains_exactly([&"student_intervene"])
	assert_bool(Controls.swap(&"combat_log", intervene)).is_true()
	assert_str(Controls.primary_code(&"combat_log", ControlsScript.PAD)).is_equal(intervene)
	assert_str(Controls.primary_code(&"student_intervene", ControlsScript.PAD)).is_equal("b:4")


func test_restore_brings_back_only_that_scheme() -> void:
	Controls.rebind(&"interact", "k:%d" % KEY_T)
	Controls.rebind(&"interact", "b:7")
	Controls.restore_defaults(ControlsScript.PAD)
	assert_str(Controls.primary_code(&"interact", ControlsScript.PAD)).is_equal("b:0")
	assert_str(Controls.primary_code(&"interact", ControlsScript.KEYBOARD)).is_equal("k:%d" % KEY_T)


func test_broken_values_and_broken_file_fall_back_to_the_default() -> void:
	for raw: Variant in ["banana", "k:abc", "b:999", "a:2:7", 12, ["k:1"], "b:1"]:
		Settings.set_value("controls", "kb.interact", raw)
		Controls.apply_all()
		assert_str(Controls.primary_code(&"interact", ControlsScript.KEYBOARD)) \
				.override_failure_message("valor %s" % [raw]).is_equal("k:69")
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	file.store_string("[controls\nkb.interact==@@@")
	file.close()
	Settings.load_file()
	assert_str(Controls.primary_code(&"interact", ControlsScript.KEYBOARD)).is_equal("k:69")


func test_remap_screen_listens_asks_and_leaves() -> void:
	var screen: ControlsScreen = auto_free(ControlsScreen.new())
	add_child(screen)
	_use_pad()
	screen.open()
	assert_str(String(screen.scheme)).is_equal("pad")
	screen.listen(&"combat_log")
	_push(_button(JOY_BUTTON_Y))
	_push(_button(JOY_BUTTON_Y, false))
	assert_bool(screen.has_conflict()).is_true()
	screen.cancel_conflict()
	assert_str(Controls.primary_code(&"combat_log", &"pad")).is_equal("b:4")
	screen.listen(&"combat_log")
	_push(_button(JOY_BUTTON_Y))
	_push(_button(JOY_BUTTON_Y, false))
	screen.confirm_swap()
	assert_str(Controls.primary_code(&"combat_log", &"pad")).is_equal("b:3")
	## Segurar cancela a espera sem trocar nada.
	screen.listen(&"interact")
	_push(_button(JOY_BUTTON_Y))
	screen._process(HoldButton.HOLD_SECONDS + 0.1)
	assert_bool(screen.is_listening()).is_false()
	assert_str(Controls.primary_code(&"interact", &"pad")).is_equal("b:0")
	## E a espera acaba sozinha; o voltar do controle sai da tela.
	screen.listen(&"interact")
	screen._process(ControlsScreen.LISTEN_SECONDS + 0.1)
	assert_bool(screen.is_listening()).is_false()
	_push(_button(JOY_BUTTON_B))
	assert_bool(screen.is_open()).is_false()


func test_hold_button_fills_cancels_and_fires() -> void:
	var button: HoldButton = auto_free(HoldButton.new())
	button.size = Vector2(80, 20)
	add_child(button)
	button.grab_focus()
	var count := [0]
	button.pressed.connect(func() -> void: count[0] += 1)
	for event: Array in [[_button(JOY_BUTTON_A), _button(JOY_BUTTON_A, false)],
			[_key(KEY_ENTER), _key(KEY_ENTER, false)]]:
		_push(event[0])
		button._process(HoldButton.HOLD_SECONDS * 0.5)
		assert_float(button.progress()).is_equal_approx(0.5, 0.05)
		_push(event[1])
		assert_bool(button.is_holding()).is_false()
		button._process(HoldButton.HOLD_SECONDS)
		assert_int(count[0]).is_equal(0)
	_push(_button(JOY_BUTTON_A))
	button._process(HoldButton.HOLD_SECONDS + 0.01)
	_push(_button(JOY_BUTTON_A, false))
	assert_int(count[0]).is_equal(1)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	button._gui_input(click)
	button._process(HoldButton.HOLD_SECONDS + 0.01)
	assert_int(count[0]).is_equal(2)
	## Sem segurar é um botão comum.
	button.hold_required = false
	_push(_button(JOY_BUTTON_A))
	_push(_button(JOY_BUTTON_A, false))
	assert_int(count[0]).is_equal(3)


func test_vibration_levels_by_side_and_option() -> void:
	var mine: CombatUnit = CombatUnit.new()
	mine.team = 0
	var foe: CombatUnit = CombatUnit.new()
	foe.team = 1
	var hit := {"kind": &"attack", "actor": mine, "target": foe, "natural": 14, "outcome": &"hit"}
	assert_int(Rumble.level_for(hit, 0)).is_equal(Rumble.Level.LIGHT)
	assert_int(Rumble.level_for(hit, 1)).is_equal(Rumble.Level.NONE)
	var crit := {"kind": &"attack", "actor": foe, "target": mine, "natural": 20, "outcome": &"critical"}
	assert_int(Rumble.level_for(crit, 0)).is_equal(Rumble.Level.MEDIUM)
	assert_int(Rumble.level_for(crit, 1)).is_equal(Rumble.Level.STRONG)
	## O golpe do aluno não traz unidade: é dele quando o alvo é do outro lado.
	var student := {"kind": &"student", "actor": null, "target": foe, "natural": 12, "outcome": &"hit"}
	assert_int(Rumble.level_for(student, 0)).is_equal(Rumble.Level.LIGHT)
	var rumble := Rumble.new()
	rumble.on_roll(hit, 0)
	assert_int(rumble.last).is_equal(Rumble.Level.NONE)
	_use_pad()
	Controls.set_vibration_enabled(false)
	rumble.on_roll(hit, 0)
	assert_int(rumble.last).is_equal(Rumble.Level.NONE)
	Controls.set_vibration_enabled(true)
	rumble.on_roll(hit, 0)
	assert_int(rumble.last).is_equal(Rumble.Level.LIGHT)


func test_fullscreen_choice_is_read_back_and_broken_value_ignored() -> void:
	assert_bool(WindowSetup.saved_fullscreen(true)).is_true()
	Settings.set_value("window", "fullscreen", false)
	assert_bool(WindowSetup.saved_fullscreen(true)).is_false()
	Settings.set_value("window", "fullscreen", "talvez")
	assert_bool(WindowSetup.saved_fullscreen(true)).is_true()


func test_a_name_can_be_written_with_the_pad_only() -> void:
	var edit: LineEdit = auto_free(LineEdit.new())
	edit.max_length = 4
	edit.size = Vector2(120, 20)
	add_child(edit)
	ScreenKeyboard.attach(edit)
	edit.grab_focus()
	_push(_button(JOY_BUTTON_A))
	_push(_button(JOY_BUTTON_A, false))
	var found := edit.get_children(true).filter(func(c: Node) -> bool: return c is CanvasLayer)
	assert_int(found.size()).is_equal(1)
	var keyboard: ScreenKeyboard = found[0]
	var written := [""]
	edit.text_changed.connect(func(text: String) -> void: written[0] = text)
	for i in 2:
		_push(_button(JOY_BUTTON_A))
		_push(_button(JOY_BUTTON_A, false))
		_push(_button(JOY_BUTTON_DPAD_RIGHT))
		_push(_button(JOY_BUTTON_DPAD_RIGHT, false))
	_push(_button(JOY_BUTTON_X))
	_push(_button(JOY_BUTTON_START))
	assert_str(edit.text).is_equal("A")
	assert_str(written[0]).is_equal("A")
	assert_bool(keyboard.is_open()).is_false()


func test_disconnecting_an_idle_second_pad_does_not_pause() -> void:
	_use_pad()
	ControllerPause._on_joy_connection_changed(3, false)
	assert_bool(ControllerPause.is_showing()).is_false()
