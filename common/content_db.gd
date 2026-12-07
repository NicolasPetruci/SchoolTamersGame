extends Node
## Autoload ContentDB (D7): registro do conteúdo por id estável.
## Id = nome do arquivo sem extensão (snake_case ASCII). O conteúdo é somente
## leitura em tempo de jogo; criaturas novas saem da CreatureFactory.
##
## Tipos registrados (pasta → classe):
##   espécies (Story 1.11):        res://data/species/ → CreatureData
##   raças do aluno (Story 2.1):   res://data/races/   → RaceData
##   classes do aluno (Story 2.1): res://data/classes/ → StudentClassData
##   skills do aluno (Story 2.4):  res://data/skills/  → StudentSkillData
##   adornos de ovo (Story 3.3):   res://data/adornments/ → AdornmentData
##   itens da bolsa (Story 4.1):   res://data/items/      → ItemData (e filhos)
##
## Sem class_name de propósito: o nome do autoload já é global.

const SPECIES_DIR := "res://data/species/"
## Chocagem de 1 a 10 dias (FR28); 0 = espécie sem ovo.
const MAX_HATCH_DAYS := 10
const RACES_DIR := "res://data/races/"
const CLASSES_DIR := "res://data/classes/"
const SKILLS_DIR := "res://data/skills/"
const ADORNMENTS_DIR := "res://data/adornments/"
const ITEMS_DIR := "res://data/items/"
## Dados reais do jogo (nunca 1d3): dado de dano de skill.
const VALID_DICE: Array[int] = [2, 4, 6, 8, 10, 12, 20]
## snake_case ASCII: começa com letra, só minúsculas, dígitos e "_".
const ID_PATTERN := "^[a-z][a-z0-9_]*$"
## Toda raça soma +3 e −1 (GDD, Character System).
const RACE_TOTAL_PLUS := 3
const RACE_TOTAL_MINUS := 1

var _species: Dictionary = {}  ## StringName -> CreatureData
var _races: Dictionary = {}  ## StringName -> RaceData
var _classes: Dictionary = {}  ## StringName -> StudentClassData
var _skills: Dictionary = {}  ## StringName -> StudentSkillData
var _adornments: Dictionary = {}  ## StringName -> AdornmentData
var _items: Dictionary = {}  ## StringName -> ItemData (sem os adornos)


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
	_skills = _load_kind(SKILLS_DIR, "StudentSkillData")
	_adornments = _load_kind(ADORNMENTS_DIR, "AdornmentData")
	_items = _load_kind(ITEMS_DIR, "ItemData")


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


# --- Skills do aluno (Story 2.4) ---

func student_skill(id: StringName) -> StudentSkillData:
	return _lookup(_skills, id, "Skill")


func has_student_skill(id: StringName) -> bool:
	return _skills.has(id)


func student_skill_ids() -> Array[StringName]:
	return _sorted_ids(_skills)


# --- Adornos de ovo (Story 3.3) ---

## O adorno do ContentDB (a mesma instância sempre: a bolsa empilha por
## referência). Id desconhecido: null com erro no log.
func adornment(id: StringName) -> AdornmentData:
	return _lookup(_adornments, id, "Adorno")


func has_adornment(id: StringName) -> bool:
	return _adornments.has(id)


func adornment_ids() -> Array[StringName]:
	return _sorted_ids(_adornments)


# --- Itens da bolsa (Story 4.1) ---

## Item da bolsa pelo id (o save guarda só o id). Procura em data/items/ e
## nos adornos, que também são itens da bolsa. Sempre a mesma instância: a
## bolsa empilha por referência. Id desconhecido: null com erro no log.
func item(id: StringName) -> ItemData:
	if _adornments.has(id):
		return _adornments[id]
	return _lookup(_items, id, "Item")


func has_item(id: StringName) -> bool:
	return _items.has(id) or _adornments.has(id)


## Ids de data/items/ (sem os adornos), em ordem alfabética.
func item_ids() -> Array[StringName]:
	return _sorted_ids(_items)


# --- Validação ---

## Erros do conteúdo. Sem `dir`: valida as pastas (espécies, raças, classes,
## skills) e se a skill inicial de cada classe existe. Com `dir`: valida a pasta como espécies (fixtures do teste).
## Acusa id fora do padrão, id repetido (mesmo nome em subpastas), arquivo do
## tipo errado e, por tipo, raça que não soma +3/−1 e classe sem skill
## inicial. Vazio = tudo certo.
func validate(dir: String = "") -> PackedStringArray:
	if dir != "":
		return validate_kind(dir, "CreatureData")
	var errors := validate_kind(SPECIES_DIR, "CreatureData")
	errors.append_array(validate_kind(RACES_DIR, "RaceData"))
	errors.append_array(validate_kind(CLASSES_DIR, "StudentClassData"))
	errors.append_array(validate_kind(SKILLS_DIR, "StudentSkillData"))
	errors.append_array(validate_kind(ADORNMENTS_DIR, "AdornmentData"))
	errors.append_array(validate_kind(ITEMS_DIR, "ItemData"))
	errors.append_array(validate_shared_ids(ITEMS_DIR, ADORNMENTS_DIR))
	errors.append_array(validate_class_skills(CLASSES_DIR))
	return errors


## Itens e adornos dividem o item(id) e o save da bolsa: o mesmo id nas duas
## pastas faria o adorno esconder o item (revisão da 4.1).
func validate_shared_ids(items_dir: String, adornments_dir: String) -> PackedStringArray:
	var errors := PackedStringArray()
	var adornment_ids := {}
	for path in _resource_paths(adornments_dir):
		adornment_ids[_id_of(path)] = path
	for path in _resource_paths(items_dir):
		var id := _id_of(path)
		if adornment_ids.has(id):
			errors.append("id '%s' e' de item (%s) e de adorno (%s)" % [id, path, adornment_ids[id]])
	return errors


## Classes de `dir` cuja skill inicial não está no registro de skills (a
## classe sem skill já é acusada pelo validate_kind).
func validate_class_skills(dir: String) -> PackedStringArray:
	var errors := PackedStringArray()
	for path in _resource_paths(dir):
		var res := load(path)
		if res is StudentClassData and res.initial_skill != &"" and not _skills.has(res.initial_skill):
			errors.append("classe '%s' usa a skill inicial '%s', que nao existe" % [_id_of(path), res.initial_skill])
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
		if (res is RaceData or res is StudentClassData or res is StudentSkillData or res is ItemData) and res.id != StringName(id):
			errors.append("'%s' tem id '%s' diferente do nome do arquivo" % [path, res.id])
		if res is CreatureData and (res.hatch_days < 0 or res.hatch_days > MAX_HATCH_DAYS):
			errors.append("especie '%s' com hatch_days %d fora de 0..%d" % [id, res.hatch_days, MAX_HATCH_DAYS])
		## Story 3.2: ainda não existe clima; até existir, só -1 (só incubadora).
		if res is CreatureData and res.hatch_climate != -1:
			errors.append("especie '%s' com hatch_climate %d, mas o jogo ainda nao tem clima" % [id, res.hatch_climate])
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
		elif res is StudentSkillData:
			errors.append_array(_skill_errors(id, res))
		elif res is AdornmentData:
			errors.append_array(_adornment_errors(id, res))
	return errors


## Adorno: tipo de criatura válido e o campo do efeito preenchido.
func _adornment_errors(id: String, adornment: AdornmentData) -> PackedStringArray:
	var errors := PackedStringArray()
	if not CreatureType.Type.values().has(adornment.creature_type):
		errors.append("adorno '%s' com tipo de criatura invalido %d" % [id, adornment.creature_type])
	match adornment.kind:
		AdornmentData.Kind.ATRIBUTO:
			if not CombatAttributes.AttributeType.values().has(adornment.attribute):
				errors.append("adorno '%s' com atributo invalido %d" % [id, adornment.attribute])
			if adornment.attribute_bonus < 1:
				errors.append("adorno '%s' de atributo sem bonus positivo" % id)
		AdornmentData.Kind.SKILL:
			if adornment.ability == null:
				errors.append("adorno '%s' de skill sem habilidade" % id)
		AdornmentData.Kind.CHOCAR:
			if adornment.hatch_days_cut < 1:
				errors.append("adorno '%s' de chocar sem dias de corte" % id)
		_:
			errors.append("adorno '%s' com tipo de efeito invalido %d" % [id, adornment.kind])
	return errors


## Skill: reação precisa de gatilho; ativa e reação precisam de efeito; dado de dano só
## dos reais.
func _skill_errors(id: String, skill: StudentSkillData) -> PackedStringArray:
	var errors := PackedStringArray()
	if skill.kind == StudentSkillData.Kind.REACAO and skill.trigger == &"":
		errors.append("skill '%s' de reacao sem gatilho" % id)
	if skill.kind == StudentSkillData.Kind.ATIVA and skill.effect == StudentSkillData.Effect.NENHUM:
		errors.append("skill '%s' ativa sem efeito" % id)
	if skill.damage_die != 0 and not VALID_DICE.has(skill.damage_die):
		errors.append("skill '%s' com dado de dano %d (use d2, d4, d6, d8, d10, d12 ou d20)" % [id, skill.damage_die])
	var uses_attribute := skill.effect == StudentSkillData.Effect.ATAQUE or skill.effect == StudentSkillData.Effect.DEFESA_OPOSTA
	if uses_attribute and not CombatAttributes.AttributeType.values().has(skill.attack_attribute):
		errors.append("skill '%s' com atributo de ataque invalido %d" % [id, skill.attack_attribute])
	## Story 2.5: a penalidade de acerto rola um dado real.
	if skill.effect == StudentSkillData.Effect.PENALIDADE_ACERTO and not VALID_DICE.has(skill.penalty_die):
		errors.append("skill '%s' de penalidade com dado %d (use d2, d4, d6, d8, d10, d12 ou d20)" % [id, skill.penalty_die])
	if skill.kind == StudentSkillData.Kind.REACAO and skill.effect == StudentSkillData.Effect.NENHUM:
		errors.append("skill '%s' de reacao sem efeito" % id)
	## Efeito que só faz sentido com o gatilho certo (revisão da 2.5): o ataque
	## de reação mira quem errou; a defesa precisa abrir antes do golpe; a
	## penalidade e a defesa não saem pelo Intervir.
	var reaction_only := skill.effect == StudentSkillData.Effect.DEFESA_OPOSTA or skill.effect == StudentSkillData.Effect.PENALIDADE_ACERTO
	if reaction_only and skill.kind != StudentSkillData.Kind.REACAO:
		errors.append("skill '%s' com efeito de reacao numa skill ativa" % id)
	if skill.kind == StudentSkillData.Kind.REACAO and skill.effect == StudentSkillData.Effect.ATAQUE and skill.trigger != &"attack_missed":
		errors.append("skill '%s' de ataque de reacao exige o gatilho attack_missed" % id)
	if skill.kind == StudentSkillData.Kind.REACAO and skill.effect == StudentSkillData.Effect.DEFESA_OPOSTA and skill.trigger != &"technique_used":
		errors.append("skill '%s' de defesa de reacao exige o gatilho technique_used" % id)
	if skill.kind == StudentSkillData.Kind.REACAO and skill.effect == StudentSkillData.Effect.CURA_PERCENTUAL:
		errors.append("skill '%s' de cura como reacao (nao implementado)" % id)
	if skill.effect == StudentSkillData.Effect.CURA_PERCENTUAL and skill.heal_percent <= 0.0:
		errors.append("skill '%s' de cura sem heal_percent positivo" % id)
	if skill.cost_amount < 0:
		errors.append("skill '%s' com custo negativo %d" % [id, skill.cost_amount])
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
		"StudentSkillData": return res is StudentSkillData
		"AdornmentData": return res is AdornmentData
		"ItemData": return res is ItemData
	return false


static func _kind_label(type_name: String) -> String:
	match type_name:
		"CreatureData": return "uma especie"
		"RaceData": return "uma raca"
		"StudentClassData": return "uma classe"
		"StudentSkillData": return "uma skill"
		"AdornmentData": return "um adorno"
		"ItemData": return "um item"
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
