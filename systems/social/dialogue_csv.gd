class_name DialogueCsv
extends RefCounted
## O CSV de tradução das falas (Story 6.1): uma linha por fala e resposta de
## todos os .dialogue, na ordem dos arquivos e das linhas. Usado pela ferramenta
## tools/export_dialogue_csv.gd e pelo teste que acusa CSV desatualizado.

const DIALOGUE_DIR := "res://data/dialogue/"
const CSV_PATH := "res://data/localization/dialogue.csv"
const HEADER: Array[String] = ["keys", "pt_BR", "en", "it"]


## As linhas do CSV, com o cabeçalho. `existing` são as linhas do CSV atual: o
## que já foi traduzido (e colunas a mais) se mantém pela chave. Chave que saiu
## dos diálogos sai do CSV.
static func build_rows(dir: String = DIALOGUE_DIR, existing: Array = []) -> Array:
	var header := PackedStringArray(HEADER)
	var old := {}  ## chave -> {coluna -> texto}
	if not existing.is_empty():
		var old_header: PackedStringArray = existing[0]
		for column in old_header:
			if not header.has(column):
				header.append(column)
		for i in range(1, existing.size()):
			var row: PackedStringArray = existing[i]
			var values := {}
			for j in mini(row.size(), old_header.size()):
				values[old_header[j]] = row[j]
			old[row[0]] = values
	var rows: Array = [header]
	for path in _files(dir):
		var lines := DMCompiler.compile_string(FileAccess.get_file_as_string(path), path).lines
		var keys: Array = lines.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return a.to_int() < b.to_int())
		for key: String in keys:
			var data: Dictionary = lines[key]
			if not data.type in [DMConstants.TYPE_DIALOGUE, DMConstants.TYPE_RESPONSE]:
				continue
			var id: String = data.get(&"static_id", "")
			if id.is_empty():
				continue
			var row := PackedStringArray()
			row.resize(header.size())
			row[0] = id
			row[1] = data.text
			for j in range(2, header.size()):
				row[j] = old.get(id, {}).get(header[j], "")
			rows.append(row)
	return rows


## As linhas de um CSV no disco; [] se o arquivo não existe.
static func read_rows(path: String = CSV_PATH) -> Array:
	var rows: Array = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return rows
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() == 1 and row[0].is_empty():
			continue
		rows.append(row)
	return rows


static func write_rows(rows: Array, path: String = CSV_PATH) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	for row: PackedStringArray in rows:
		file.store_csv_line(row)
	file.close()
	return OK


static func _files(dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	var files := Array(DirAccess.get_files_at(dir))
	files.sort()
	for file: String in files:
		if file.ends_with(".dialogue"):
			found.append(dir.path_join(file))
	var subdirs := Array(DirAccess.get_directories_at(dir))
	subdirs.sort()
	for sub: String in subdirs:
		found.append_array(_files(dir.path_join(sub)))
	return found
