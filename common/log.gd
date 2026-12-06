extends Node
## Autoload Log: log central do jogo (console + user://logs/game/latest.log).
##
## Sem class_name de propósito: o nome do autoload ("Log") já é global, e um
## class_name igual conflitaria com ele.
##
## Formato da linha (arquitetura, Cross-cutting Concerns > Logging):
##   [HH:MM:SS.mmm][NÍVEL][categoria] mensagem
## ERROR/WARN sempre; INFO para marcos; DEBUG só em build de debug.
## Nunca chamar em caminho quente (_process, laços da grade).
##
## O Log é o PRIMEIRO autoload do project.godot e abre o arquivo em
## _enter_tree, para que os outros autoloads já consigam registrar no _ready.

## "eggs": chocagem e adornos (Story 3.2/3.3).
const CATEGORIES: Array[String] = ["combat", "net", "save", "story", "calendar", "content", "ui", "audio", "eggs"]
## Subpasta própria: o Godot grava os logs dele (godot*.log) em user://logs,
## e o limite de 5 arquivos vale só para os nossos.
const LOG_DIR := "user://logs/game"
const LATEST_FILE := "latest.log"
## Quantos arquivos ficam no disco contando o latest (latest + log_1..log_4).
const MAX_FILES := 5
const MS_PER_DAY := 86_400_000

var _file: FileAccess


func _enter_tree() -> void:
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var file_name := LATEST_FILE
	if not rotate_files(LOG_DIR, MAX_FILES):
		## Outra instância (ex.: host + cliente no mesmo PC) está com o latest
		## aberto: em vez de truncar o log dela, esta instância usa um arquivo
		## próprio com o id do processo.
		file_name = "latest_%d.log" % OS.get_process_id()
	_file = FileAccess.open(LOG_DIR.path_join(file_name), FileAccess.WRITE)
	if _file == null:
		## Sem arquivo o jogo continua: o log segue só no console.
		push_warning("Log: nao foi possivel abrir %s (erro %d)" % [LOG_DIR.path_join(file_name), FileAccess.get_open_error()])


func _exit_tree() -> void:
	if _file != null:
		_file.flush()
		_file = null


func error(category: String, message: String) -> void:
	push_error("[%s] %s" % [category, message])
	_write("ERROR", category, message)


func warn(category: String, message: String) -> void:
	push_warning("[%s] %s" % [category, message])
	_write("WARN", category, message)


func info(category: String, message: String) -> void:
	_write("INFO", category, message)


func debug(category: String, message: String) -> void:
	if not OS.is_debug_build():
		return
	_write("DEBUG", category, message)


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


## Converte um instante Unix (segundos, com fração) em milissegundos desde a
## meia-noite local. Pura para poder ser testada; bias_minutes é o fuso.
static func ms_since_midnight(unix_seconds: float, bias_minutes: int) -> int:
	var local_ms := int(floor((unix_seconds + bias_minutes * 60.0) * 1000.0))
	return posmod(local_ms, MS_PER_DAY)


## Gira os arquivos de log: latest -> log_1 -> ... -> log_(max-1); o mais
## antigo é apagado. Devolve false se o latest não pôde sair do lugar (por
## exemplo, aberto por outra instância do jogo); as falhas viram aviso.
static func rotate_files(dir_path: String, max_files: int) -> bool:
	var oldest := dir_path.path_join("log_%d.log" % (max_files - 1))
	if FileAccess.file_exists(oldest) and DirAccess.remove_absolute(oldest) != OK:
		push_warning("Log: nao foi possivel apagar %s" % oldest)
	for index in range(max_files - 2, 0, -1):
		var from := dir_path.path_join("log_%d.log" % index)
		if FileAccess.file_exists(from) and DirAccess.rename_absolute(from, dir_path.path_join("log_%d.log" % (index + 1))) != OK:
			push_warning("Log: nao foi possivel girar %s" % from)
	var latest := dir_path.path_join(LATEST_FILE)
	if FileAccess.file_exists(latest) and DirAccess.rename_absolute(latest, dir_path.path_join("log_1.log")) != OK:
		push_warning("Log: %s em uso; usando arquivo proprio desta instancia" % latest)
		return false
	## Rotação normal: arquivos latest_<pid>.log de sessões antigas com duas
	## instâncias não são mais necessários e não podem se acumular.
	for file_name in DirAccess.get_files_at(dir_path):
		if file_name.begins_with("latest_") and file_name.ends_with(".log"):
			DirAccess.remove_absolute(dir_path.path_join(file_name))
	return true


func _write(level: String, category: String, message: String) -> void:
	if not is_valid_category(category):
		## Categoria fora da lista fixa: avisa, mas registra mesmo assim.
		push_warning("Log: categoria desconhecida '%s'" % category)
	var line := format_line(level, category, message, ms_since_midnight(Time.get_unix_time_from_system(), int(Time.get_time_zone_from_system().bias)))
	print(line)
	if _file != null:
		_file.store_line(line)
		## Flush em toda linha: o log não roda em caminho quente, e assim nada
		## se perde num crash.
		_file.flush()
