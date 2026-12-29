extends GdUnitTestSuite
## SaveService (Story 4.1, AC 1/4/6/7/8): o arquivo do slot, o .bak, o .tmp,
## a página rasgada e a importação do .tres. Sempre na pasta de teste.

const DIR := "user://test_saves"

var _service: SaveService


func before_test() -> void:
	_clear_dir()
	_service = SaveService.new(DIR)


func after_test() -> void:
	_clear_dir()


func _clear_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, file])


func _player(name: String = "Lia") -> PlayerData:
	var p := PlayerData.new()
	p.player_name = name
	var lobo := CreatureFactory.from_species(&"lobo_negro_do_mar", 4)
	lobo.creature_name = "Breu"
	p.inventory.tamed_creatures.append(lobo)
	p.inventory.add_item(ContentDB.item(&"pocao_pequena"), 2)
	p.calendar.day = 3
	return p


func _write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


# --- Gravar e ler ---

func test_write_then_read_round_trip() -> void:
	assert_bool(_service.write(1, _player(), Vector2(120, -48))).is_true()
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json")).is_true()
	var result := _service.read(1)
	assert_bool(result.ok).is_true()
	var data: SaveGameData = result.value
	assert_str(data.player_data.player_name).is_equal("Lia")
	assert_str(data.player_data.inventory.tamed_creatures[0].creature_name).is_equal("Breu")
	assert_int(data.player_data.calendar.day).is_equal(3)
	assert_vector(data.overworld_position).is_equal(Vector2(120, -48))
	assert_int(data.saved_at_unix).is_greater(0)


func test_file_has_envelope_and_no_resource_paths() -> void:
	_service.write(2, _player(), Vector2.ZERO)
	var text := _read_text(DIR + "/slot_2.json")
	assert_str(text).not_contains("res://")
	var d: Dictionary = JSON.parse_string(text)
	assert_int(int(d["save_version"])).is_equal(SaveMigrator.CURRENT_VERSION)
	assert_bool(d.has("saved_at")).is_true()
	assert_bool(d.has("player")).is_true()
	assert_bool(d.has("overworld_position")).is_true()


func test_empty_slot_is_not_found() -> void:
	var result := _service.read(3)
	assert_bool(result.ok).is_false()
	assert_str(result.error).is_equal(SaveService.ERR_NOT_FOUND)
	assert_str(_service.slot_info(3).state).is_equal(SaveService.STATE_EMPTY)


func test_bad_slot_number_is_refused() -> void:
	assert_bool(_service.write(0, _player(), Vector2.ZERO)).is_false()
	assert_bool(_service.write(4, _player(), Vector2.ZERO)).is_false()


# --- .bak e .tmp ---

func test_second_save_keeps_the_previous_as_bak() -> void:
	_service.write(1, _player("Primeiro"), Vector2.ZERO)
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json.bak")).is_false()
	_service.write(1, _player("Segundo"), Vector2.ZERO)
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json.bak")).is_true()
	assert_str(_read_text(DIR + "/slot_1.json.bak")).contains("Primeiro")
	assert_str(_read_text(DIR + "/slot_1.json")).contains("Segundo")


func test_no_tmp_is_left_behind() -> void:
	_service.write(1, _player(), Vector2.ZERO)
	_service.write(1, _player(), Vector2.ZERO)
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json.tmp")).is_false()


func test_saving_over_a_torn_file_keeps_the_good_bak() -> void:
	_service.write(1, _player("Bom"), Vector2.ZERO)
	_service.write(1, _player("Bom de novo"), Vector2.ZERO)
	_write_text(DIR + "/slot_1.json", "{ rasgado")
	_service.write(1, _player("Novo"), Vector2.ZERO)
	assert_str(_read_text(DIR + "/slot_1.json.bak")).contains("Bom")
	assert_str(_read_text(DIR + "/slot_1.json.torn")).is_equal("{ rasgado")


# --- Página rasgada ---

func test_invalid_json_is_torn() -> void:
	_write_text(DIR + "/slot_1.json", "{ isto não é json")
	var result := _service.read(1)
	assert_bool(result.ok).is_false()
	assert_str(result.error).is_equal(SaveService.ERR_CORRUPTED)
	assert_str(_service.slot_info(1).state).is_equal(SaveService.STATE_TORN)


func test_root_that_is_not_a_dictionary_is_torn() -> void:
	_write_text(DIR + "/slot_1.json", "[1, 2, 3]")
	assert_str(_service.slot_info(1).state).is_equal(SaveService.STATE_TORN)


func test_missing_player_is_torn() -> void:
	_write_text(DIR + "/slot_1.json", JSON.stringify({"save_version": 1, "saved_at": 10}))
	assert_str(_service.slot_info(1).state).is_equal(SaveService.STATE_TORN)


func test_future_version_is_torn() -> void:
	_service.write(1, _player(), Vector2.ZERO)
	var d: Dictionary = JSON.parse_string(_read_text(DIR + "/slot_1.json"))
	d["save_version"] = SaveMigrator.CURRENT_VERSION + 1
	_write_text(DIR + "/slot_1.json", JSON.stringify(d))
	var result := _service.read(1)
	assert_bool(result.ok).is_false()
	assert_str(result.error).is_equal(SaveMigrator.ERR_FUTURE_VERSION)
	assert_str(_service.slot_info(1).state).is_equal(SaveService.STATE_TORN)


func test_torn_without_valid_bak_offers_no_backup() -> void:
	_write_text(DIR + "/slot_1.json", "{ rasgado")
	assert_bool(_service.slot_info(1).has_backup).is_false()
	_write_text(DIR + "/slot_1.json.bak", "também rasgado")
	assert_bool(_service.slot_info(1).has_backup).is_false()
	assert_bool(_service.restore_backup(1)).is_false()
	assert_str(_read_text(DIR + "/slot_1.json")).is_equal("{ rasgado")


func test_restore_backup_keeps_the_torn_file() -> void:
	_service.write(1, _player("Antes"), Vector2.ZERO)
	_service.write(1, _player("Depois"), Vector2.ZERO)
	_write_text(DIR + "/slot_1.json", "{ rasgado")
	var info := _service.slot_info(1)
	assert_str(info.state).is_equal(SaveService.STATE_TORN)
	assert_bool(info.has_backup).is_true()
	assert_bool(_service.restore_backup(1)).is_true()
	assert_str(_read_text(DIR + "/slot_1.json.torn")).is_equal("{ rasgado")
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json.bak")).is_false()
	var result := _service.read(1)
	assert_bool(result.ok).is_true()
	assert_str(result.value.player_data.player_name).is_equal("Antes")


func test_ok_slot_info_has_the_summary_data() -> void:
	_service.write(2, _player(), Vector2.ZERO)
	var info := _service.slot_info(2)
	assert_str(info.state).is_equal(SaveService.STATE_OK)
	assert_str(info.lead_name).is_equal("Breu")
	assert_int(info.lead_level).is_equal(4)
	assert_int(info.saved_at).is_greater(0)


# --- Importação do .tres do protótipo (AC 8) ---

func _write_legacy(index: int, player: PlayerData) -> void:
	var data := SaveGameData.new()
	data.player_data = player
	data.overworld_position = Vector2(10, 20)
	data.saved_at_unix = 1700000000
	assert_int(ResourceSaver.save(data, "%s/slot_%d.tres" % [DIR, index])).is_equal(OK)


func test_legacy_tres_is_imported_once_to_the_next_slot() -> void:
	var old := _player("Do protótipo")
	old.inventory.tamed_creatures[0].species_id = &""
	_write_legacy(0, old)
	var info := _service.slot_info(1)
	assert_str(info.state).is_equal(SaveService.STATE_OK)
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json")).is_true()
	assert_bool(FileAccess.file_exists(DIR + "/slot_0.tres")).is_false()
	assert_bool(FileAccess.file_exists(DIR + "/slot_0.tres.old")).is_true()
	var data: SaveGameData = _service.read(1).value
	assert_str(data.player_data.player_name).is_equal("Do protótipo")
	assert_str(String(data.player_data.inventory.tamed_creatures[0].species_id)).is_equal("lobo_negro_do_mar")
	assert_vector(data.overworld_position).is_equal(Vector2(10, 20))
	assert_int(data.saved_at_unix).is_equal(1700000000)
	assert_int(data.player_data.inventory.healing_items[0].quantity).is_equal(2)


func test_legacy_tres_does_not_overwrite_an_existing_json() -> void:
	_service.write(2, _player("JSON"), Vector2.ZERO)
	_write_legacy(1, _player("Protótipo"))
	_service.slot_info(2)
	assert_str(_service.read(2).value.player_data.player_name).is_equal("JSON")
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.tres")).is_true()


func test_broken_legacy_tres_is_torn_without_backup() -> void:
	_write_text(DIR + "/slot_2.tres", "isto não é um recurso")
	var info := _service.slot_info(3)
	assert_str(info.state).is_equal(SaveService.STATE_TORN)
	assert_bool(info.has_backup).is_false()
	assert_bool(FileAccess.file_exists(DIR + "/slot_3.json")).is_false()


# --- Revisão da 4.1 ---

const PROTOTYPE_FIXTURE := "res://tests/fixtures/saves/slot_0_prototipo.tres"


func _log_text() -> String:
	return FileAccess.get_file_as_string(Log._file.get_path_absolute())


## Save do protótipo de verdade: itens nos caminhos velhos (tocha, chave e
## poção mudaram para data/items na 4.1), sem species_id e com o dragão
## chocado com o Amuleto Dracônico (habilidade embutida, sem birth_adornment_id).
func test_prototype_fixture_with_old_item_paths_is_imported() -> void:
	DirAccess.copy_absolute(PROTOTYPE_FIXTURE, DIR + "/slot_0.tres")
	var info := _service.slot_info(1)
	assert_str(info.state).is_equal(SaveService.STATE_OK)
	assert_bool(FileAccess.file_exists(DIR + "/slot_0.tres.old")).is_true()
	var data: SaveGameData = _service.read(1).value
	var inv := data.player_data.inventory
	assert_object(inv.healing_items[0].item).is_same(ContentDB.item(&"pocao_pequena"))
	assert_int(inv.healing_items[0].quantity).is_equal(3)
	assert_object(inv.key_items[0].item).is_same(ContentDB.item(&"tocha"))
	assert_object(inv.key_items[1].item).is_same(ContentDB.item(&"chave_antiga"))
	assert_vector(data.overworld_position).is_equal(Vector2(64, 32))
	var dragao: CreatureData = inv.tamed_creatures[0]
	assert_str(String(dragao.species_id)).is_equal("dragao_do_fim_filhote")
	assert_str(String(dragao.birth_adornment_id)).is_equal("amuleto_draconico")
	assert_str(dragao.special_ability.ability_name).is_equal("Sopro Quente")


func test_missing_json_with_valid_bak_offers_the_backup() -> void:
	_service.write(1, _player("Antes"), Vector2.ZERO)
	_service.write(1, _player("Depois"), Vector2.ZERO)
	## Queda entre as duas renomeações: sobrou só o .bak.
	DirAccess.remove_absolute(DIR + "/slot_1.json")
	var info := _service.slot_info(1)
	assert_str(info.state).is_equal(SaveService.STATE_TORN)
	assert_bool(info.has_backup).is_true()
	assert_bool(_service.restore_backup(1)).is_true()
	assert_str(_service.read(1).value.player_data.player_name).is_equal("Antes")


func test_torn_files_are_numbered_not_overwritten() -> void:
	_service.write(1, _player(), Vector2.ZERO)
	_write_text(DIR + "/slot_1.json", "{ primeiro")
	_service.write(1, _player(), Vector2.ZERO)
	_write_text(DIR + "/slot_1.json", "{ segundo")
	_service.write(1, _player(), Vector2.ZERO)
	assert_str(_read_text(DIR + "/slot_1.json.torn")).is_equal("{ primeiro")
	assert_str(_read_text(DIR + "/slot_1.json.torn.1")).is_equal("{ segundo")


func test_listing_slots_does_not_log_a_load() -> void:
	_service.write(2, _player("Listado"), Vector2.ZERO)
	var before := _log_text().count("Slot 2 carregado")
	_service.slot_info(2)
	_service.read(2)
	assert_int(_log_text().count("Slot 2 carregado")).is_equal(before)


# --- Queda entre as duas renomeações (Story 10.9) ---

## O slot como a queda deixa: o anterior no .bak, o novo no .tmp e sem .json.
func _fall_between_renames() -> void:
	_service.write(1, _player("Antes"), Vector2.ZERO)
	_service.write(1, _player("Depois"), Vector2.ZERO)
	DirAccess.rename_absolute(DIR + "/slot_1.json", DIR + "/slot_1.json.tmp")


func test_a_whole_tmp_without_json_takes_the_slot_and_keeps_the_bak() -> void:
	_fall_between_renames()
	var bak := _read_text(DIR + "/slot_1.json.bak")
	var result := _service.read(1)
	assert_bool(result.ok).is_true()
	assert_str(result.value.player_data.player_name).is_equal("Depois")
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json")).is_true()
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json.tmp")).is_false()
	assert_str(_read_text(DIR + "/slot_1.json.bak")).is_equal(bak)


func test_listing_the_slots_already_promotes_the_tmp() -> void:
	_fall_between_renames()
	var info := _service.slot_info(1)
	assert_str(info.state).is_equal(SaveService.STATE_OK)
	assert_str(info.player_name).is_equal("Depois")
	assert_bool(FileAccess.file_exists(DIR + "/slot_1.json")).is_true()


func test_the_first_save_of_a_slot_left_in_the_tmp_opens() -> void:
	_service.write(1, _player("Primeiro"), Vector2.ZERO)
	DirAccess.rename_absolute(DIR + "/slot_1.json", DIR + "/slot_1.json.tmp")
	assert_str(_service.read(1).value.player_data.player_name).is_equal("Primeiro")


func test_a_half_written_or_invalid_tmp_still_offers_the_backup() -> void:
	for broken: String in ["{ \"save_version\": 1, \"player\": {", "{\"save_version\": 1}",
			"{\"save_version\": 999, \"player\": {}}", ""]:
		_clear_dir()
		_fall_between_renames()
		_write_text(DIR + "/slot_1.json.tmp", broken)
		var info := _service.slot_info(1)
		assert_str(info.state).override_failure_message(broken).is_equal(SaveService.STATE_TORN)
		assert_bool(info.has_backup).is_true()
		assert_bool(FileAccess.file_exists(DIR + "/slot_1.json")).is_false()
		assert_str(_read_text(DIR + "/slot_1.json.tmp")).is_equal(broken)
		assert_bool(_service.restore_backup(1)).is_true()
		assert_str(_service.read(1).value.player_data.player_name).is_equal("Antes")


func test_a_half_written_first_save_leaves_the_slot_empty() -> void:
	_write_text(DIR + "/slot_1.json.tmp", "{ \"save_version\": 1")
	assert_str(_service.slot_info(1).state).is_equal(SaveService.STATE_EMPTY)


func test_an_old_tmp_never_replaces_a_good_json() -> void:
	_service.write(1, _player("Velho"), Vector2.ZERO)
	var old := _read_text(DIR + "/slot_1.json")
	_service.write(1, _player("Atual"), Vector2.ZERO)
	_write_text(DIR + "/slot_1.json.tmp", old)
	assert_str(_service.read(1).value.player_data.player_name).is_equal("Atual")
	assert_str(_service.slot_info(1).player_name).is_equal("Atual")
	assert_str(_read_text(DIR + "/slot_1.json.tmp")).is_equal(old)
