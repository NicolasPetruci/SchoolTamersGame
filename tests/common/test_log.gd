extends GdUnitTestSuite
## Testes das partes puras do autoload Log (formatação, horário, categorias, rotação).

const LogScript := preload("res://common/log.gd")
const TEST_DIR := "user://test_logs"


func before_test() -> void:
	## Limpa antes também: uma execução interrompida não pode sujar a próxima.
	_clear_dir(TEST_DIR)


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


func test_ms_since_midnight_uses_a_single_clock_reading() -> void:
	# 1970-01-02 00:00:01.999 UTC, sem fuso: 1.999 s depois da meia-noite
	assert_int(LogScript.ms_since_midnight(86401.999, 0)).is_equal(1999)


func test_ms_since_midnight_applies_negative_timezone() -> void:
	# 03:00 UTC em Brasília (UTC-3, bias -180 min) = meia-noite local
	assert_int(LogScript.ms_since_midnight(3 * 3600.0, -180)).is_equal(0)
	# 01:00 UTC em UTC-3 = 22:00 do dia anterior
	assert_int(LogScript.ms_since_midnight(3600.0, -180)).is_equal(22 * 3600 * 1000)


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
		assert_bool(LogScript.rotate_files(TEST_DIR, 5)).is_true()
		var f := FileAccess.open(TEST_DIR.path_join(LogScript.LATEST_FILE), FileAccess.WRITE)
		f.store_line("run %d" % run)
		f.close()
	var files := DirAccess.get_files_at(TEST_DIR)
	assert_int(files.size()).is_equal(5)
	assert_str(FileAccess.get_file_as_string(TEST_DIR.path_join(LogScript.LATEST_FILE)).strip_edges()) \
		.is_equal("run 5")
	assert_str(FileAccess.get_file_as_string(TEST_DIR.path_join("log_1.log")).strip_edges()) \
		.is_equal("run 4")


func test_rotation_on_empty_dir_succeeds() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	assert_bool(LogScript.rotate_files(TEST_DIR, 5)).is_true()
	assert_int(DirAccess.get_files_at(TEST_DIR).size()).is_equal(0)


func test_rotation_removes_stale_instance_files() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	var stale := FileAccess.open(TEST_DIR.path_join("latest_1234.log"), FileAccess.WRITE)
	stale.store_line("instancia antiga")
	stale.close()
	assert_bool(LogScript.rotate_files(TEST_DIR, 5)).is_true()
	assert_bool(FileAccess.file_exists(TEST_DIR.path_join("latest_1234.log"))).is_false()


func test_log_dir_is_separate_from_godot_logs() -> void:
	assert_str(LogScript.LOG_DIR).is_equal("user://logs/game")


func _clear_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file_name in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file_name))
	DirAccess.remove_absolute(path)
