extends GdUnitTestSuite
## Tela de slots (Story 4.1, AC 7): textos pelo tr(), "Página rasgada" e o
## "Usar o backup" só com um .bak legível. Pasta de teste no SaveManager.

const Scene := preload("res://scenes/save_slots/save_slots.tscn")
const DIR := "user://test_saves"

var _real_service: SaveService
var _real_player: PlayerData
var ui: SaveSlotsUI


func before_test() -> void:
	_clear_dir()
	_real_service = SaveManager.service
	_real_player = GameState.player
	SaveManager.service = SaveService.new(DIR)


func after_test() -> void:
	SaveManager.service = _real_service
	GameState.player = _real_player
	_clear_dir()


func _clear_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, file])


func _player(name: String) -> PlayerData:
	var p := PlayerData.new()
	var lobo := CreatureFactory.from_species(&"lobo_negro_do_mar", 4)
	lobo.creature_name = name
	p.inventory.tamed_creatures.append(lobo)
	return p


func _open(load_mode: bool = true) -> void:
	ui = auto_free(Scene.instantiate())
	add_child(ui)
	if load_mode:
		ui.open_for_load()
	else:
		ui.open_for_save(func() -> Vector2: return Vector2(5, 6))


func test_texts_come_from_the_keys() -> void:
	_open()
	assert_str(ui.title_label().text).is_equal("Carregar Jogo")
	assert_str(ui.back_button().text).is_equal("Voltar")
	assert_str(ui.slot_button(1).text).is_equal("Slot 1 — Vazio\n[Carregar]")
	assert_bool(ui.slot_button(1).disabled).is_true()


func test_save_mode_title_and_action() -> void:
	_open(false)
	assert_str(ui.title_label().text).is_equal("Salvar Jogo")
	assert_str(ui.slot_button(3).text).is_equal("Slot 3 — Vazio\n[Salvar]")
	assert_bool(ui.slot_button(3).disabled).is_false()


func test_saved_slot_shows_the_lead_creature() -> void:
	SaveManager.service.write(2, _player("Breu"), Vector2.ZERO)
	_open()
	assert_str(ui.slot_button(2).text).starts_with("Slot 2 — Breu (Nv 4)\n")
	assert_bool(ui.slot_button(2).disabled).is_false()


func test_saving_shows_saved_and_writes_the_slot() -> void:
	GameState.player = _player("Maré")
	_open(false)
	ui.slot_button(1).pressed.emit()
	assert_str(ui.status_label().text).is_equal("Jogo salvo!")
	assert_str(ui.slot_button(1).text).starts_with("Slot 1 — Maré (Nv 4)\n")
	assert_vector(SaveManager.load_slot(1).overworld_position).is_equal(Vector2(5, 6))


func test_torn_slot_without_backup_only_informs() -> void:
	var f := FileAccess.open(DIR + "/slot_1.json", FileAccess.WRITE)
	f.store_string("{ rasgado")
	f.close()
	_open()
	assert_str(ui.slot_button(1).text).is_equal("Slot 1 — Página rasgada\n[Carregar]")
	assert_bool(ui.slot_button(1).disabled).is_true()
	assert_bool(ui.backup_button(1).visible).is_false()


func test_torn_slot_with_backup_offers_and_restores_it() -> void:
	SaveManager.service.write(1, _player("Antes"), Vector2.ZERO)
	SaveManager.service.write(1, _player("Depois"), Vector2.ZERO)
	var f := FileAccess.open(DIR + "/slot_1.json", FileAccess.WRITE)
	f.store_string("{ rasgado")
	f.close()
	_open()
	assert_bool(ui.backup_button(1).visible).is_true()
	assert_str(ui.backup_button(1).text).is_equal("Usar o backup")
	assert_bool(ui.backup_button(2).visible).is_false()
	ui.backup_button(1).pressed.emit()
	assert_str(ui.status_label().text).is_equal("Backup restaurado.")
	assert_str(ui.slot_button(1).text).starts_with("Slot 1 — Antes (Nv 4)\n")
	assert_bool(ui.slot_button(1).disabled).is_false()
	assert_bool(ui.backup_button(1).visible).is_false()
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json.torn")).is_true()


func test_open_releases_focus_from_the_screen_below() -> void:
	var below := Button.new()
	add_child(auto_free(below))
	below.grab_focus()
	_open()
	assert_object(get_viewport().gui_get_focus_owner()).is_not_same(below)


# --- Revisão da 4.1 ---

func _press_escape() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)


func test_slot_text_has_a_real_newline_escape_in_code() -> void:
	## O \n vem do código (escape), não de uma quebra dentro da string: com
	## CRLF no checkout o texto ganharia um \r.
	var source := FileAccess.get_file_as_string("res://scenes/save_slots/save_slots.gd")
	assert_str(source).contains("\"%s\\n[%s]\"")


func test_status_clears_when_reopened() -> void:
	GameState.player = _player("Maré")
	_open(false)
	ui.slot_button(1).pressed.emit()
	assert_str(ui.status_label().text).is_equal("Jogo salvo!")
	ui.open_for_load()
	assert_str(ui.status_label().text).is_equal("")


func test_focus_goes_to_the_first_enabled_slot() -> void:
	SaveManager.service.write(2, _player("Breu"), Vector2.ZERO)
	_open()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(ui.slot_button(2))


func test_focus_goes_to_back_when_no_slot_loads() -> void:
	_open()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(ui.back_button())


func test_escape_closes_the_screen() -> void:
	_open()
	var closed := [false]
	ui.closed.connect(func() -> void: closed[0] = true)
	_press_escape()
	assert_bool(closed[0]).is_true()
	await await_idle_frame()
	assert_bool(is_instance_valid(ui)).is_false()


func test_slots_screen_blocks_the_avatar_while_open() -> void:
	_open(false)
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_true()
	assert_bool(get_tree().get_first_node_in_group(&"blocks_player_movement") != null).is_true()


func test_slots_screen_leaves_the_group_when_closed() -> void:
	_open(false)
	ui.back_button().pressed.emit()
	assert_bool(ui.is_in_group(&"blocks_player_movement")).is_false()
	assert_bool(get_tree().get_first_node_in_group(&"blocks_player_movement") == null).is_true()
