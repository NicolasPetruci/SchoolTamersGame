extends Node
## Autoload Log: log central do jogo (console + user://logs/latest.log).
##
## Sem class_name de propósito: o nome do autoload ("Log") já é global, e um
## class_name igual conflitaria com ele.
##
## Formato da linha (arquitetura, Cross-cutting Concerns > Logging):
##   [HH:MM:SS.mmm][NÍVEL][categoria] mensagem
## ERROR/WARN sempre; INFO para marcos; DEBUG só em build de debug.
## Nunca chamar em caminho quente (_process, laços da grade).

const CATEGORIES: Array[String] = ["combat", "net", "save", "story", "calendar", "content", "ui", "audio"]
const LOG_DIR := "user://logs"
const LATEST_FILE := "latest.log"
## Quantos arquivos ficam no disco contando o latest (latest + log_1..log_4).
const MAX_FILES := 5

var _file: FileAccess


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	rotate_files(LOG_DIR, MAX_FILES)
	_file = FileAccess.open(LOG_DIR.path_join(LATEST_FILE), FileAccess.WRITE)
	if _file == null:
		## Sem arquivo o jogo continua: o log segue só no console.
		push_warning("Log: nao foi possivel abrir %s (erro %d)" % [LOG_DIR.path_join(LATEST_FILE), FileAccess.get_open_error()])


func _exit_tree() -> void:
	if _file != null:
		_file.flush()
		_file = null


func error(category: String, message: String) -> void:
	push_error("[%s] %s" % [category, message])
	_write("ERROR", category, message, true)


func warn(category: String, message: String) -> void:
	push_warning("[%s] %s" % [category, message])
	_write("WARN", category, message, true)


func info(category: String, message: String) -> void:
	_write("INFO", category, message, false)


func debug(category: String, message: String) -> void:
	if not OS.is_debug_build():
		return
	_write("DEBUG", category, message, false)


## Monta a linha de log. Pura para poder ser testada.
## time_ms = milissegundos desde a meia-noite (hora local).
static func format_line(level: String, category: String, message: String, time_ms: int) -> String:
	var total_seconds := time_ms / 1000
	var hours := (total_seconds / 3600) % 24
	var minutes := (total_seconds / 60) % 60
	var seconds := total_seconds % 60
	return "[%02d:%02d:%02d.%03d][%s][%s] %s" % [hours, minutes, seconds, time_ms % 1000, level, category, message]


static func is_valid_category(category: String) -> bool:
	return CATEGORIES.has(category)


## Gira os arquivos de log: latest -> log_1 -> ... -> log_(max-1); o mais
## antigo é apagado. Depois disso o latest não existe mais e pode ser criado.
static func rotate_files(dir_path: String, max_files: int) -> void:
	var oldest := dir_path.path_join("log_%d.log" % (max_files - 1))
	if FileAccess.file_exists(oldest):
		DirAccess.remove_absolute(oldest)
	for index in range(max_files - 2, 0, -1):
		var from := dir_path.path_join("log_%d.log" % index)
		if FileAccess.file_exists(from):
			DirAccess.rename_absolute(from, dir_path.path_join("log_%d.log" % (index + 1)))
	var latest := dir_path.path_join(LATEST_FILE)
	if FileAccess.file_exists(latest):
		DirAccess.rename_absolute(latest, dir_path.path_join("log_1.log"))


func _write(level: String, category: String, message: String, flush_now: bool) -> void:
	if not is_valid_category(category):
		## Categoria fora da lista fixa: avisa, mas registra mesmo assim.
		push_warning("Log: categoria desconhecida '%s'" % category)
	var line := format_line(level, category, message, _local_ms_since_midnight())
	print(line)
	if _file != null:
		_file.store_line(line)
		if flush_now:
			_file.flush()


static func _local_ms_since_midnight() -> int:
	var t := Time.get_time_dict_from_system()
	var ms := int(Time.get_unix_time_from_system() * 1000.0) % 1000
	return ((int(t.hour) * 60 + int(t.minute)) * 60 + int(t.second)) * 1000 + ms
