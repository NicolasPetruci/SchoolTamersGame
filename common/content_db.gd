extends Node
## Autoload ContentDB (D7, Story 1.11): registro do conteúdo por id estável.
## Por enquanto só espécies: os modelos de criatura em res://data/species/,
## id = nome do arquivo sem extensão (snake_case ASCII). O modelo é somente
## leitura; quem precisa de uma criatura usa CreatureFactory.from_species.
##
## Sem class_name de propósito: o nome do autoload já é global.

const SPECIES_DIR := "res://data/species/"
## snake_case ASCII: começa com letra, só minúsculas, dígitos e "_".
const ID_PATTERN := "^[a-z][a-z0-9_]*$"

var _species: Dictionary = {}  ## StringName -> CreatureData


func _ready() -> void:
	load_species(SPECIES_DIR)
	## Conteúdo quebrado aparece no log já no boot (o validador completo roda
	## no editor e no teste).
	for error in validate():
		Log.error("content", error)


## (Re)carrega as espécies de `dir` (busca recursiva). Arquivo que não é
## CreatureData fica de fora (o validador acusa).
func load_species(dir: String) -> void:
	_species.clear()
	for path in _resource_paths(dir):
		var res := load(path)
		if res is CreatureData:
			var id := StringName(_id_of(path))
			if _species.has(id):
				var message := "Especie '%s' repetida: %s substitui a anterior" % [id, path]
				## Fora da árvore (validador do editor) não há autoload Log.
				if is_inside_tree():
					Log.warn("content", message)
				else:
					push_warning(message)
			_species[id] = res


## Modelo da espécie (não alterar: usar CreatureFactory). Id desconhecido:
## null com erro no log.
func species(id: StringName) -> CreatureData:
	if not _species.has(id):
		Log.error("content", "Especie desconhecida: '%s'" % id)
		return null
	return _species[id]


func has_species(id: StringName) -> bool:
	return _species.has(id)


## Ids carregados, em ordem alfabética (determinístico).
func species_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id in _species.keys():
		ids.append(id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


## Erros do conteúdo em `dir`: id fora do padrão, id repetido (mesmo nome em
## subpastas) e arquivo que não é CreatureData. Vazio = tudo certo.
func validate(dir: String = SPECIES_DIR) -> PackedStringArray:
	var errors := PackedStringArray()
	var seen := {}
	var pattern := RegEx.create_from_string(ID_PATTERN)
	for path in _resource_paths(dir):
		var id := _id_of(path)
		if pattern.search(id) == null:
			errors.append("id invalido '%s' (%s): use snake_case ASCII" % [id, path])
		if seen.has(id):
			errors.append("id duplicado '%s': %s e %s" % [id, seen[id], path])
		else:
			seen[id] = path
		if not load(path) is CreatureData:
			errors.append("'%s' nao e' uma especie (CreatureData)" % path)
	return errors


## Erros para ids referenciados em outro lugar (pool selvagem, debug) que não
## existem no registro.
func validate_ids(ids: Array, where: String = "") -> PackedStringArray:
	var errors := PackedStringArray()
	for id in ids:
		if not _species.has(StringName(id)):
			errors.append("especie '%s' nao existe%s" % [id, (" (" + where + ")") if where != "" else ""])
	return errors


## Caminhos dos .tres em `dir` e subpastas, em ordem (no export o arquivo
## vira .tres.remap: o load continua pelo caminho .tres).
static func _resource_paths(dir: String) -> PackedStringArray:
	var paths := PackedStringArray()
	var access := DirAccess.open(dir)
	if access == null:
		return paths
	var subdirs := Array(access.get_directories())
	subdirs.sort()
	var files := Array(access.get_files())
	files.sort()
	for file: String in files:
		if file.ends_with(".tres.remap"):
			file = file.trim_suffix(".remap")
		if file.ends_with(".tres") and not paths.has(dir.path_join(file)):
			paths.append(dir.path_join(file))
	for sub: String in subdirs:
		paths.append_array(_resource_paths(dir.path_join(sub)))
	return paths


static func _id_of(path: String) -> String:
	return path.get_file().trim_suffix(".tres")
