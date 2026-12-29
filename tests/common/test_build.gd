extends GdUnitTestSuite
## Story 10.10: o que a build de venda desliga (teclas e botões de teste) e o
## que o preset de exportação promete. Os testes rodam em debug, então o lado
## "de venda" é ligado por BuildFlags.debug_tools.

const Overlay := preload("res://scenes/debug/debug_overlay.gd")
const RepertoireUI := preload("res://scenes/repertoire/repertoire_ui.gd")
const HubScene := preload("res://scenes/school/school_hub.tscn")
const MainScene := preload("res://scenes/main/main.tscn")
const MenuScene := preload("res://scenes/multiplayer_menu/multiplayer_menu.tscn")

const PRESETS := "res://export_presets.cfg"

var _debug_tools := false
var _previous_player: PlayerData
var _previous_at_school := false
var _previous_peer: MultiplayerPeer


func before_test() -> void:
	_debug_tools = BuildFlags.debug_tools
	BuildFlags.debug_tools = false
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	## O padrão do Godot é um OfflineMultiplayerPeer, que o main.gd leria como multiplayer.
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null


func after_test() -> void:
	BuildFlags.debug_tools = _debug_tools
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0


func _player() -> PlayerData:
	var data := PlayerData.new()
	data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	data.calendar.schedule_week = CalendarRules.week_of(data.calendar.day)
	return data


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func test_the_flag_follows_the_engine_build() -> void:
	assert_bool(_debug_tools).is_equal(OS.is_debug_build())


func test_hub_test_keys_do_nothing_in_a_sale_build() -> void:
	GameState.player = _player()
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	var day := GameState.player.calendar.day
	var period := GameState.player.calendar.period
	var bag := var_to_str(GameState.player.inventory)
	var creatures := GameState.player.inventory.tamed_creatures.size()
	for action: StringName in [&"debug_day_next", &"debug_period_next", &"debug_give_egg", &"debug_give_adornment"]:
		hub.get_viewport().push_unhandled_input(_action(action))
	assert_int(GameState.player.calendar.day).is_equal(day)
	assert_int(GameState.player.calendar.period).is_equal(period)
	assert_int(GameState.player.inventory.tamed_creatures.size()).is_equal(creatures)
	assert_str(var_to_str(GameState.player.inventory)).is_equal(bag)


func test_the_test_fight_key_does_nothing_in_a_sale_build() -> void:
	GameState.player = _player()
	GameState.travel_arrival = TravelArrival.REGION
	var main: Node2D = auto_free(MainScene.instantiate())
	main.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(main)
	main.get_viewport().push_unhandled_input(_action(&"debug_combat"))
	assert_bool(main.in_combat).is_false()


func test_f3_does_nothing_in_a_sale_build() -> void:
	var overlay: CanvasLayer = auto_free(Overlay.new())
	add_child(overlay)
	overlay._input(_action(&"debug_overlay"))
	overlay.set_shown(true)
	assert_bool(overlay.visible).is_false()
	assert_bool(overlay.is_processing()).is_false()
	assert_str(overlay.text()).is_empty()


func test_learn_all_is_hidden_and_unwired_in_a_sale_build() -> void:
	var ui: CanvasLayer = auto_free(RepertoireUI.new())
	add_child(ui)
	var student := StudentData.new()
	ui.open(student)
	assert_bool(ui.debug_button().visible).is_false()
	ui.debug_button().pressed.emit()
	assert_array(student.known_skills).is_empty()
	ui.cancel()


func test_the_local_match_tools_do_not_exist_in_a_sale_build() -> void:
	var menu: Control = auto_free(MenuScene.instantiate())
	assert_bool(menu.local_tools).is_false()
	assert_bool(NetworkManager.host_game(18932)).is_false()
	assert_bool(NetworkManager.join_game("127.0.0.1", 18932)).is_false()


## A tela de teclas e as dicas só conhecem as ações remapeáveis.
func test_the_controls_screen_never_lists_a_test_key() -> void:
	for action: StringName in Controls.ACTIONS:
		assert_bool(String(action).begins_with("debug_")).is_false()


# --- Preset ---

func _presets() -> ConfigFile:
	var cfg := ConfigFile.new()
	assert_int(cfg.load(PRESETS)).is_equal(OK)
	return cfg


func test_the_preset_is_windows_x86_64_without_development_files() -> void:
	var cfg := _presets()
	assert_str(cfg.get_value("preset.0", "name")).is_equal("Windows Desktop")
	assert_str(cfg.get_value("preset.0.options", "binary_format/architecture")).is_equal("x86_64")
	var excluded: String = cfg.get_value("preset.0", "exclude_filter")
	for part in ["addons/gdUnit4/*", "tests/*", "tools/*", "docs/*", "_bmad/*", "_bmad-output/*", "steam_appid.txt"]:
		assert_str(excluded).contains(part)
	## Arquivo que não é recurso só entra se o preset pedir.
	assert_str(cfg.get_value("preset.0", "include_filter")).contains("lit_precompile.cfg")


func test_the_preset_holds_no_secret() -> void:
	var cfg := _presets()
	for section in cfg.get_sections():
		for key in cfg.get_section_keys(section):
			if key.contains("password") or key.contains("identity") or key.contains("encryption") or key.contains("ssh_remote_deploy/host"):
				assert_str(str(cfg.get_value(section, key))).is_empty()


## Convertidos para binário, os .tres perdiam os sub-recursos que vêm do padrão
## do script (as energias das espécies vinham Nil na build).
func test_text_resources_stay_text_in_the_export() -> void:
	assert_bool(ProjectSettings.get_setting("editor/export/convert_text_resources_to_binary")).is_false()


## Se um dia o pacote voltar a ter .remap, a listagem de conteúdo continua achando.
func test_content_listing_understands_remapped_files() -> void:
	var dir := "user://test_build_remap"
	DirAccess.make_dir_recursive_absolute(dir)
	for file: String in ["a.tres.remap", "b.tres", "c.txt"]:
		FileAccess.open(dir.path_join(file), FileAccess.WRITE).close()
	var found: PackedStringArray = ContentDB._resource_paths(dir)
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
	assert_array(found).contains_exactly([dir.path_join("a.tres"), dir.path_join("b.tres")])


func test_the_icon_has_every_windows_size() -> void:
	var ico := FileAccess.get_file_as_bytes(ProjectSettings.get_setting("application/config/windows_native_icon"))
	var sizes: Array[int] = []
	for i in ico.decode_u16(4):
		var side := ico.decode_u8(6 + 16 * i)
		sizes.append(256 if side == 0 else side)
	assert_array(sizes).contains_exactly([16, 32, 48, 64, 128, 256])