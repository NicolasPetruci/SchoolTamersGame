extends GdUnitTestSuite
## Testes das partes puras do autoload Log (formatação, categorias, rotação).

const LogScript := preload("res://common/log.gd")
const TEST_DIR := "user://test_logs"


func after_test() -> void:
	_clear_dir(TEST_DIR)


func test_format_line_uses_architecture_layout() -> void:
	# 13:05:09.042 = 13h 5min 9s 42ms desde a meia-noite
	var ms := ((13 * 60 + 5) * 60 + 9) * 1000 + 42
	assert_str(LogScript.format_line("INFO", "combat", "Turno 3", ms)) \
		.is_equal("[13:05:09.042][INFO][combat] Turno 3")


func test_format_line_pads_small_values() -> void:
	assert_str(LogScript.format_line("ERROR", "save", "x", 7)) \
		.is_equal("[00:00:00.007][ERROR][save] x")


func test_known_categories_are_valid() -> void:
	for cat in ["combat", "net", "save", "story", "calendar", "content", "ui", "audio"]:
		assert_bool(LogScript.is_valid_category(cat)).is_true()


func test_unknown_category_is_invalid() -> void:
	assert_bool(LogScript.is_valid_category("battle")).is_false()
	assert_bool(LogScript.is_valid_category("")).is_false()


func test_rotation_keeps_at_most_max_files() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	# 6 execuções seguidas: cada uma gira e cria um latest novo
	for run in 6:
		LogScript.rotate_files(TEST_DIR, 5)
		var f := FileAccess.open(TEST_DIR.path_join(LogScript.LATEST_FILE), FileAccess.WRITE)
		f.store_line("run %d" % run)
		f.close()
	var files := DirAccess.get_files_at(TEST_DIR)
	assert_int(files.size()).is_equal(5)
	assert_str(FileAccess.get_file_as_string(TEST_DIR.path_join(LogScript.LATEST_FILE)).strip_edges()) \
		.is_equal("run 5")
	assert_str(FileAccess.get_file_as_string(TEST_DIR.path_join("log_1.log")).strip_edges()) \
		.is_equal("run 4")


func _clear_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file_name in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file_name))
	DirAccess.remove_absolute(path)
