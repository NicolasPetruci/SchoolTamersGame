extends GdUnitTestSuite
## Story 8.6: gravar só o ranking, sem mudar mais nada do arquivo.

const DIR := "user://test_saves_ranked"
const PATH := DIR + "/slot_1.json"
const Splice := preload("res://systems/save/json_splice.gd")

var saves: SaveService


func before_test() -> void:
	_clear_dir()
	saves = SaveService.new(DIR)


func after_test() -> void:
	_clear_dir()


func _clear_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, file])
	for folder in DirAccess.get_directories_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, folder])


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _ranked(league: StringName, points: int, streak: int) -> RankedState:
	var state := RankedState.new()
	state.league = league
	state.points = points
	state.streak = streak
	return state


func _save_game() -> String:
	var player := PlayerData.new()
	player.player_name = "Nome com \"aspas\", {chaves} e ranked"
	player.inventory.add_creature(CreatureFactory.from_species(&"slime"))
	saves.write(1, player, Vector2(12.5, 7.0), 1700000000)
	return FileAccess.get_file_as_string(PATH)


func test_only_the_ranking_changes() -> void:
	var before := _save_game()
	assert_bool(saves.write_ranked(1, _ranked(&"prata", 7, 3))).is_true()
	var after := FileAccess.get_file_as_string(PATH)
	var old_value := "\"ranked\": {\n\t\t\t\"league\": \"ferro\",\n\t\t\t\"points\": 0,\n\t\t\t\"streak\": 0\n\t\t}"
	assert_str(before).contains(old_value)
	assert_str(after).is_equal(before.replace(old_value,
			"\"ranked\": {\n\t\t\t\"league\": \"prata\",\n\t\t\t\"points\": 7,\n\t\t\t\"streak\": 3\n\t\t}"))
	## Backup como o de um save normal, e sem sobra da gravação.
	assert_str(FileAccess.get_file_as_string(PATH + ".bak")).is_equal(before)
	assert_bool(FileAccess.file_exists(PATH + ".tmp")).is_false()
	## O jogo carregado depois lê o valor novo.
	var loaded: SaveGameData = saves.read(1).value
	assert_str(String(loaded.player_data.ranked.league)).is_equal("prata")
	assert_int(loaded.player_data.ranked.points).is_equal(7)
	assert_int(loaded.saved_at_unix).is_equal(1700000000)


func test_old_save_that_still_migrates_keeps_its_text() -> void:
	## Sem save_version (v0), sem ranking, número com casa e espaçamento próprio.
	var old := "{ \"saved_at\": 5,\n  \"player\": {\"player_name\": \"Antigo\", \"inventory\": {}, \"extra\": 3, \"x\": 1.50}\n}\n"
	_write_text(PATH, old)
	assert_bool(saves.write_ranked(1, _ranked(&"ferro", 8, 1))).is_true()
	var after := FileAccess.get_file_as_string(PATH)
	var added := ", \"ranked\": {\n\t\t\t\"league\": \"ferro\",\n\t\t\t\"points\": 8,\n\t\t\t\"streak\": 1\n\t\t}"
	assert_str(after).is_equal(old.replace("\"x\": 1.50", "\"x\": 1.50" + added))
	assert_int(saves.read_ranked(1).points).is_equal(8)
	assert_int(saves.read(1).value.player_data.ranked.points).is_equal(8)


func test_failed_write_keeps_the_file_and_says_so() -> void:
	var before := _save_game()
	## Uma pasta no lugar do .tmp: a gravação não abre.
	DirAccess.make_dir_absolute(PATH + ".tmp")
	assert_bool(saves.write_ranked(1, _ranked(&"prata", 7, 3))).is_false()
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(before)


func test_empty_or_torn_slot_is_not_written() -> void:
	assert_object(saves.read_ranked(1)).is_null()
	assert_bool(saves.write_ranked(1, _ranked(&"prata", 1, 1))).is_false()
	assert_bool(FileAccess.file_exists(PATH)).is_false()
	_write_text(PATH, "{ rasgado")
	assert_bool(saves.write_ranked(1, _ranked(&"prata", 1, 1))).is_false()
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal("{ rasgado")
	assert_bool(saves.write_ranked(9, _ranked(&"prata", 1, 1))).is_false()


func test_splice_keeps_the_rest_and_takes_the_last_duplicate() -> void:
	var path: Array[String] = ["a", "b"]
	assert_str(Splice.set_value("{\"a\":{\"b\":[1,\"}\"],\"c\":1}}", path, "2")).is_equal("{\"a\":{\"b\":2,\"c\":1}}")
	assert_str(Splice.set_value("{\"a\":{}}", path, "2")).is_equal("{\"a\":{\"b\": 2}}")
	assert_str(Splice.set_value("{\"a\":{\"b\":1,\"b\":3}}", path, "2")).is_equal("{\"a\":{\"b\":1,\"b\":2}}")
	assert_str(Splice.set_value("{\"a\":5}", path, "2")).is_equal("")
