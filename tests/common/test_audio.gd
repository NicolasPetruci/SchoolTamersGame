extends GdUnitTestSuite
## Story 9.7: os arquivos batem com a tabela de sons (nada falta, nada sobra,
## nomes certos), os barramentos, o limite de vozes, o silêncio sem arquivo e o
## settings.cfg.

const Catalog := preload("res://common/sound_catalog.gd")
const DicePopupScript := preload("res://scenes/combat/dice_popup.gd")
const SettingsScript := preload("res://common/settings.gd")
const FOLDERS := ["music", "sfx", "ui"]
const CODE_DIRS := ["res://common", "res://scenes"]
const TEMP_PATH := "user://test_settings.cfg"

var _played: Array[StringName] = []


func before_test() -> void:
	_played = []
	Sfx.reset_limits()
	Sfx.played.connect(_on_played)


func after_test() -> void:
	Sfx.played.disconnect(_on_played)
	Sfx.base_dir = Catalog.BASE_DIR
	Settings.path = SettingsScript.PATH
	if FileAccess.file_exists(TEMP_PATH):
		DirAccess.remove_absolute(TEMP_PATH)
	Settings.load_file()


func _on_played(event: StringName) -> void:
	_played.append(event)


func _expected_files() -> Array[String]:
	var out: Array[String] = []
	for context: StringName in Catalog.MUSIC:
		out.append(Catalog.music_path(context))
	for event: StringName in Catalog.EVENTS:
		out.append(Catalog.sfx_path(event))
	return out


# --- Arquivos ---

func test_every_context_and_event_has_its_file() -> void:
	var missing: Array[String] = []
	for path in _expected_files():
		if Catalog.load_stream(path) == null:
			missing.append(path)
	assert_array(missing).is_empty()


func test_no_audio_file_is_misnamed_or_unused() -> void:
	var expected := _expected_files()
	var extra: Array[String] = []
	var found := 0
	for folder: String in FOLDERS:
		var dir := "%s/%s" % [Catalog.BASE_DIR, folder]
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".import"):
				continue
			found += 1
			if not expected.has("%s/%s" % [dir, file]):
				extra.append("%s/%s" % [folder, file])
	assert_array(extra).is_empty()
	assert_int(found).is_equal(expected.size())
	assert_array(Array(DirAccess.get_directories_at(Catalog.BASE_DIR))).contains_exactly_in_any_order(FOLDERS)


## Um evento que ninguém toca é arquivo sobrando.
func test_every_event_is_used_by_the_code() -> void:
	var code := ""
	for dir: String in CODE_DIRS:
		code += _sources(dir)
	var unused: Array[StringName] = []
	for event: StringName in Catalog.EVENTS:
		if not Catalog.VOICES.has(event) and not code.contains("&\"%s\"" % event):
			unused.append(event)
	assert_array(unused).is_empty()
	for voice in Catalog.VOICES:
		assert_bool(Catalog.EVENTS.has(voice)).is_true()


func _sources(dir: String) -> String:
	var out := ""
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd") and file != "sound_catalog.gd":
			out += FileAccess.get_file_as_string(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		out += _sources(dir.path_join(sub))
	return out


func test_audio_stays_small() -> void:
	var total := 0
	for path in _expected_files():
		total += FileAccess.get_file_as_bytes(path).size()
	assert_int(total).is_less(12 * 1024 * 1024)


func test_important_sounds_have_a_caption_text() -> void:
	var captions := 0
	for event: StringName in Catalog.EVENTS:
		var data: Dictionary = Catalog.EVENTS[event]
		if data.has("caption"):
			captions += 1
			assert_str(tr(data["caption"])).is_not_equal(data["caption"])
	assert_int(captions).is_greater(8)


# --- Barramentos e toque ---

func test_the_four_buses_exist_and_send_to_master() -> void:
	assert_int(AudioServer.get_bus_index("Master")).is_equal(0)
	for bus: StringName in [Catalog.BUS_MUSIC, Catalog.BUS_SFX, Catalog.BUS_UI]:
		var index := AudioServer.get_bus_index(bus)
		assert_int(index).is_greater(0)
		assert_str(String(AudioServer.get_bus_send(index))).is_equal("Master")


func test_each_sound_goes_through_its_bus() -> void:
	for event: StringName in Catalog.EVENTS:
		Sfx.reset_limits()
		assert_bool(Sfx.play(event)).is_true()
		assert_str(String(Sfx.player_of(event).bus)).is_equal(String(Catalog.EVENTS[event]["bus"]))


func test_same_event_together_uses_one_voice() -> void:
	assert_bool(Sfx.play(&"acerto")).is_true()
	assert_bool(Sfx.play(&"acerto")).is_false()
	assert_array(_played).contains_exactly([&"acerto"])
	assert_int(Sfx.player_of(&"acerto").max_polyphony).is_equal(1)


func test_important_sound_is_announced_with_its_caption() -> void:
	var heard: Array = []
	var listen := func(event: StringName, key: String) -> void: heard.append([event, key])
	Sfx.important_sound.connect(listen)
	Sfx.play(&"nascimento")
	Sfx.play(&"dado")
	Sfx.important_sound.disconnect(listen)
	assert_array(heard).is_equal([[&"nascimento", "SOUND.CAPTION.HATCH"]])


func test_missing_file_is_silence() -> void:
	Sfx.base_dir = "res://assets/nao_existe"
	for event: StringName in Catalog.EVENTS:
		assert_bool(Sfx.play(event)).is_false()
	assert_array(_played).is_empty()


func test_period_change_rings() -> void:
	GameEvents.period_changed.emit(2, 1)
	assert_array(_played).contains_exactly([&"periodo"])


func test_menu_sound_only_follows_the_player() -> void:
	var first: Button = auto_free(Button.new())
	var second: Button = auto_free(Button.new())
	add_child(first)
	add_child(second)
	## Uma entrada antiga: o foco posto pelo jogo não faz barulho.
	await await_millis(Sfx.INPUT_WINDOW_MSEC + 60)
	Sfx.reset_limits()
	first.grab_focus()
	assert_array(_played).is_empty()
	Sfx.note_input()
	second.grab_focus()
	assert_array(_played).contains_exactly([&"menu"])
	Sfx.reset_limits()
	first.pressed.emit()
	assert_array(_played).contains_exactly([&"menu", &"menu"])


func test_voice_is_stable_per_character() -> void:
	assert_str(String(Catalog.voice_of(&"tessalia_ceres"))).is_equal(String(Catalog.voice_of(&"tessalia_ceres")))
	var used := {}
	for id: StringName in [&"teo_malaquias", &"aurelio_montclair", &"marina_lume", &"tessalia_ceres", &"dabih",
			&"sadal", &"shaula", &"tobias_brisamar", &"agatha_belvedere", &"cassio_valmont", &"guto_pedreira", &"icaro_penna"]:
		used[Catalog.voice_of(id)] = true
	assert_int(used.size()).is_greater(2)


func test_roll_results_pick_the_sound() -> void:
	var cases := [
		[{"kind": &"hit", "natural": 12, "outcome": &"hit"}, &"acerto"],
		[{"kind": &"hit", "natural": 3, "outcome": &"miss"}, &"erro"],
		[{"kind": &"hit", "natural": 20, "outcome": &"critical"}, &"critico"],
		[{"kind": &"hit", "natural": 1, "outcome": &"fumble"}, &"falha_critica"],
		[{"kind": &"opposed", "natural": 9, "outcome": &"nullified"}, &"erro"],
		[{"kind": &"initiative", "natural": 9, "outcome": &"initiative"}, &""],
		[{"kind": &"egg_drop", "natural": 1, "outcome": &"egg"}, &"acerto"],
		[{"kind": &"trial_points", "natural": 20}, &""],
	]
	for case in cases:
		assert_str(String(DicePopupScript.result_sound(case[0]))).is_equal(String(case[1]))


func test_the_dice_popup_is_heard() -> void:
	var popup: CanvasLayer = auto_free(DicePopupScript.new())
	add_child(popup)
	popup.show_roll({"kind": &"trial_points", "natural": 5}, 0.1)
	assert_array(_played).contains_exactly([&"dado"])


# --- settings.cfg ---

func _use_temp(content: String = "") -> void:
	Settings.path = TEMP_PATH
	if content != "":
		var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
		file.store_string(content)
		file.close()
	Settings.load_file()


func _db(bus: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


func test_without_file_the_defaults_apply_with_music_below_effects() -> void:
	_use_temp()
	for key in Settings.AUDIO_KEYS:
		assert_int(Settings.volume(key)).is_equal(Settings.VOLUME_DEFAULTS[key])
	assert_float(_db(&"Music")).is_less(_db(&"SFX"))


func test_volume_is_saved_applied_and_read_back() -> void:
	_use_temp()
	Settings.set_volume(&"music", 50)
	assert_float(_db(&"Music")).is_equal_approx(linear_to_db(0.25), 0.01)
	var other: Node = auto_free(SettingsScript.new())
	other.path = TEMP_PATH
	other.load_file()
	assert_int(other.volume(&"music")).is_equal(50)


func test_zero_is_mute_and_the_curve_grows() -> void:
	_use_temp()
	Settings.set_volume(&"sfx", 0)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX"))).is_true()
	Settings.set_volume(&"sfx", 5)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX"))).is_false()
	assert_float(SettingsScript.volume_to_db(100)).is_equal_approx(0.0, 0.001)
	assert_float(SettingsScript.volume_to_db(50)).is_equal_approx(-12.04, 0.01)
	assert_float(SettingsScript.volume_to_db(10)).is_less(SettingsScript.volume_to_db(20))


func test_corrupt_file_falls_back_to_the_defaults() -> void:
	_use_temp("[audio\nmaster=\n\u0001lixo{{{")
	for key in Settings.AUDIO_KEYS:
		assert_int(Settings.volume(key)).is_equal(Settings.VOLUME_DEFAULTS[key])


func test_wrong_values_fall_back_or_are_clamped() -> void:
	_use_temp("[audio]\nmaster=\"alto\"\nmusic=900\nsfx=-3\nui=nan\n")
	assert_int(Settings.volume(&"master")).is_equal(80)
	assert_int(Settings.volume(&"music")).is_equal(100)
	assert_int(Settings.volume(&"sfx")).is_equal(0)
	assert_int(Settings.volume(&"ui")).is_equal(60)


## A 9.8 e a 9.9 guardam as suas seções no mesmo arquivo.
func test_other_sections_survive() -> void:
	_use_temp("[video]\nfullscreen=true\n")
	Settings.set_volume(&"master", 40)
	Settings.load_file()
	assert_bool(Settings.get_value("video", "fullscreen", false)).is_true()
	assert_int(Settings.volume(&"master")).is_equal(40)
