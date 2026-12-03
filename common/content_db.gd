extends Node
## Autoload ContentDB (D7): registro do conteúdo por id estável.
## Id = nome do arquivo sem extensão (snake_case ASCII). O conteúdo é somente
## leitura em tempo de jogo; criaturas novas saem da CreatureFactory.
##
## Tipos registrados (pasta → classe):
##   espécies (Story 1.11):        res://data/species/ → CreatureData
##   raças do aluno (Story 2.1):   res://data/races/   → RaceData
##   classes do aluno (Story 2.1): res://data/classes/ → StudentClassData
##
## Sem class_name de propósito: o nome do autoload já é global.

const SPECIES_DIR := "res://data/species/"
const RACES_DIR := "res://data/races/"
const CLASSES_DIR := "res://data/classes/"
## snake_case ASCII: começa com letra, só minúsculas, dígitos e "_".
const ID_PATTERN := "^[a-z][a-z0-9_]*$"
## Toda raça soma +3 e −1 (GDD, Character System).
const RACE_TOTAL_PLUS := 3
const RACE_TOTAL_MINUS := 1

var _species: Dictionary = {}  ## StringName -> CreatureData
var _races: Dictionary = {}  ## StringName -> RaceData
var _classes: Dictionary = {}  ## StringName -> StudentClassData


func _ready() -> void:
	load_all()
	## Conteúdo quebrado aparece no log já no boot (o validador completo roda
	## no editor e no teste).
	for error in validate():
		Log.error("content", error)


## (Re)carrega todos os tipos das pastas padrão.
func load_all() -> void:
	load_species(SPECIES_DIR)
	_races = _load_kind(RACES_DIR, "RaceData")
	_classes = _load_kind(CLASSES_DIR, "StudentClassData")


## (Re)carrega as espécies de `dir` (busca recursiva). Arquivo que não é
## CreatureData fica de fora (o validador acusa).
func load_species(dir: String) -> void:
	_species = _load_kind(dir, "CreatureData")


# --- Espécies ---

## Modelo da espécie (não alterar: usar CreatureFactory). Id desconhecido:
## null com erro no log.
func species(id: StringName) -> CreatureData:
	return _lookup(_species, id, "Especie")


func has_species(id: StringName) -> bool:
	return _species.has(id)


## Ids carregados, em ordem alfabética (determinístico).
func species_ids() -> Array[StringName]:
	return _sorted_ids(_species)


# --- Raças e classes do aluno ---

func race(id: StringName) -> RaceData:
	return _lookup(_races, id, "Raca")


func race_ids() -> Array[StringName]:
	return _sorted_ids(_races)


func student_class(id: StringName) -> StudentClassData:
	return _lookup(_classes, id, "Classe")


func student_class_ids() -> Array[StringName]:
	return _sorted_ids(_classes)


# --- Validação ---

## Erros do conteúdo. Sem `dir`: valida as três pastas (espécies, raças,
## classes). Com `dir`: valida a pasta como espécies (fixtures do teste).
## Acusa id fora do padrão, id repetido (mesmo nome em subpastas), arquivo do
## tipo errado e, por tipo, raça que não soma +3/−1 e classe sem skill
## inicial. Vazio = tudo certo.
func validate(dir: String = "") -> PackedStringArray:
	if dir != "":
		return validate_kind(dir, "CreatureData")
	var errors := validate_kind(SPECIES_DIR, "CreatureData")
	errors.append_array(validate_kind(RACES_DIR, "RaceData"))
	errors.append_array(validate_kind(CLASSES_DIR, "StudentClassData"))
	return errors


func validate_kind(dir: String, type_name: String) -> PackedStringArray:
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
		var res := load(path)
		if not _is_type(res, type_name):
			errors.append("'%s' nao e' %s (%s)" % [path, _kind_label(type_name), type_name])
			continue
		if (res is RaceData or res is StudentClassData) and res.id != StringName(id):
			errors.append("'%s' tem id '%s' diferente do nome do arquivo" % [path, res.id])
		if res is RaceData:
			errors.append_array(_race_errors(id, res))
		elif res is StudentClassData:
			if res.initial_skill == &"":
				errors.append("classe '%s' sem skill inicial" % id)
			if res.base_vida <= 0 or res.base_vigor <= 0 or res.base_energy <= 0 or res.energy_resource_key == "":
				errors.append("classe '%s' sem recursos base (vida, vigor, energia e tipo)" % id)
			var valid := CombatAttributes.AttributeType.values()
			if res.suggested_attributes.is_empty() or res.suggested_attributes.any(func(a: int) -> bool: return not valid.has(a)):
				errors.append("classe '%s' com sugestao de atributos vazia ou invalida" % id)
	return errors


## Raça: chaves só entre os 8 atributos, valores positivos, soma +3/−1.
func _race_errors(id: String, race: RaceData) -> PackedStringArray:
	var errors := PackedStringArray()
	var valid := CombatAttributes.AttributeType.values()
	for table in [race.fixed_bonuses, race.fixed_penalties]:
		for attr in table:
			if not valid.has(attr):
				errors.append("raca '%s' usa atributo invalido %s" % [id, attr])
			elif int(table[attr]) <= 0:
				errors.append("raca '%s' tem valor nao positivo em %s" % [id, attr])
	if race.total_plus() != RACE_TOTAL_PLUS or race.total_minus() != RACE_TOTAL_MINUS:
		errors.append("raca '%s' soma +%d/-%d (esperado +%d/-%d)" % [id, race.total_plus(), race.total_minus(), RACE_TOTAL_PLUS, RACE_TOTAL_MINUS])
	return errors


## Erros para ids de espécie referenciados em outro lugar (pool selvagem,
## debug) que não existem no registro.
func validate_ids(ids: Array, where: String = "") -> PackedStringArray:
	var errors := PackedStringArray()
	for id in ids:
		if not _species.has(StringName(id)):
			errors.append("especie '%s' nao existe%s" % [id, (" (" + where + ")") if where != "" else ""])
	return errors


# --- Interno ---

func _load_kind(dir: String, type_name: String) -> Dictionary:
	var registry := {}
	for path in _resource_paths(dir):
		var res := load(path)
		if not _is_type(res, type_name):
			continue
		var id := StringName(_id_of(path))
		if registry.has(id):
			_warn("%s '%s' repetido: %s substitui o anterior" % [type_name, id, path])
		registry[id] = res
	return registry


func _lookup(registry: Dictionary, id: StringName, label: String) -> Resource:
	if not registry.has(id):
		_error("%s desconhecida: '%s'" % [label, id])
		return null
	return registry[id]


static func _sorted_ids(registry: Dictionary) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id in registry.keys():
		ids.append(id)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


static func _is_type(res: Resource, type_name: String) -> bool:
	match type_name:
		"CreatureData": return res is CreatureData
		"RaceData": return res is RaceData
		"StudentClassData": return res is StudentClassData
	return false


static func _kind_label(type_name: String) -> String:
	match type_name:
		"CreatureData": return "uma especie"
		"RaceData": return "uma raca"
		"StudentClassData": return "uma classe"
	return "do tipo esperado"


## Fora da árvore (validador do editor) não há autoload Log.
func _warn(message: String) -> void:
	if is_inside_tree():
		Log.warn("content", message)
	else:
		push_warning(message)


func _error(message: String) -> void:
	if is_inside_tree():
		Log.error("content", message)
	else:
		push_error(message)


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
