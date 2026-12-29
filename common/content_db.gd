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
##   beats da história (Story 4.4): res://data/story/beats/ → StoryBeatData
##   aulas da escola (Story 4.5):  res://data/lessons/ → LessonData
##   eventos da escola (Story 4.5): res://data/school_events/ → SchoolEventData
##   ecossistemas (Story 5.2):     res://data/regions/ → EcosystemData (só o
##     validador lê: cada região aponta o dela pelo RegionMapData)
##   lojas de região (Story 5.5):  res://data/regions/ → RegionShopData (idem)
##   regiões (Story 5.7):          res://data/regions/ → RegionMapData (os outros
##     .tres da pasta ficam de fora do registro)
##   NPCs (Story 6.1):              res://data/npcs/     → NpcData (as conversas
##     ficam em res://data/dialogue/npcs/<id>.dialogue)
##   missões (Story 6.4):           res://data/quests/   → QuestData
##   Provações (Story 7.1):        res://data/trials/   → TrialData
##   documentos (Story 10.6):      res://data/documents/ → LoreDocumentData
##
## Sem class_name de propósito: o nome do autoload já é global.

const EcosystemScript := preload("res://resources/region/ecosystem_data.gd")
const EquipmentScript := preload("res://resources/equipment/equipment_data.gd")
const RegionShopScript := preload("res://resources/region/region_shop_data.gd")
const RegionMapScript := preload("res://resources/region/region_map_data.gd")
const SchoolLayout := preload("res://resources/school/school_layout.gd")
const TrialScript := preload("res://resources/trial/trial_data.gd")
const ScrollScript := preload("res://resources/knowledge_scroll/knowledge_scroll_data.gd")
const MissionScript := preload("res://resources/npc/grade_mission_data.gd")
const DocumentScript := preload("res://resources/document/lore_document_data.gd")
const DOCUMENTS_DIR := "res://data/documents/"
## A tabela "Found Documents" da narrativa.
const DOCUMENT_COUNT := 10
const SPECIES_DIR := "res://data/species/"
const REGIONS_DIR := "res://data/regions/"
## Chocagem de 1 a 10 dias (FR28); 0 = espécie sem ovo.
const MAX_HATCH_DAYS := 10
## Faixa da chance de uma fêmea deixar ovo (FR27); 0 = não solta.
const MIN_EGG_DROP_CHANCE := 10
const MAX_EGG_DROP_CHANCE := 25
const RACES_DIR := "res://data/races/"
const CLASSES_DIR := "res://data/classes/"
const SKILLS_DIR := "res://data/skills/"
const ADORNMENTS_DIR := "res://data/adornments/"
const ITEMS_DIR := "res://data/items/"
const STORY_BEATS_DIR := "res://data/story/beats/"
const LESSONS_DIR := "res://data/lessons/"
const SCHOOL_EVENTS_DIR := "res://data/school_events/"
const NPCS_DIR := "res://data/npcs/"
const QUESTS_DIR := "res://data/quests/"
const TRIALS_DIR := "res://data/trials/"
## Roteiros das cenas e quem só existe nelas (Story 10.1).
const CUTSCENES_DIR := "res://data/story/cutscenes/"
const CUTSCENE_CHARACTERS_DIR := "res://data/story/characters/"
const CutsceneRules := preload("res://resources/story/cutscene_rules.gd")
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
var _beats: Dictionary = {}  ## StringName -> StoryBeatData
var _lessons: Dictionary = {}  ## StringName -> LessonData
var _school_events: Dictionary = {}  ## StringName -> SchoolEventData
var _regions: Dictionary = {}  ## StringName -> RegionMapData
var _npcs: Dictionary = {}  ## StringName -> NpcData
var _quests: Dictionary = {}  ## StringName -> QuestData
var _trials: Dictionary = {}  ## StringName -> TrialData
var _documents: Dictionary = {}  ## StringName -> LoreDocumentData
## Os documentos na ordem da tabela (o hub e a Biblioteca consultam).
var _document_list: Array[DocumentScript] = []
var _cutscenes: Dictionary = {}  ## StringName -> CutsceneData
var _cutscene_characters: Dictionary = {}  ## StringName -> NpcData (sem lugar no mapa)
## As Provações em ordem de id (consultadas a cada conversa).
var _trial_list: Array[TrialScript] = []
## As missões em ordem de id; refeita quando o registro muda (os eventos consultam).
var _quest_list: Array[QuestData] = []
## As regiões em ordem de id, montadas no load: a fila do hub consulta por quadro
## e não pode alocar e ordenar a cada vez.
var _region_list: Array[RegionMapData] = []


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
	_beats = _load_kind(STORY_BEATS_DIR, "StoryBeatData")
	_lessons = _load_kind(LESSONS_DIR, "LessonData")
	_school_events = _load_kind(SCHOOL_EVENTS_DIR, "SchoolEventData")
	_regions = _load_kind(REGIONS_DIR, "RegionMapData")
	_npcs = _load_kind(NPCS_DIR, "NpcData")
	_quests = _load_kind(QUESTS_DIR, "QuestData")
	_quest_list = []
	for id in _sorted_ids(_quests):
		_quest_list.append(_quests[id])
	_cutscenes = _load_kind(CUTSCENES_DIR, "CutsceneData")
	_cutscene_characters = _load_kind(CUTSCENE_CHARACTERS_DIR, "NpcData")
	_trials = _load_kind(TRIALS_DIR, "TrialData")
	_trial_list = []
	for id in _sorted_ids(_trials):
		_trial_list.append(_trials[id])
	_documents = _load_kind(DOCUMENTS_DIR, "LoreDocumentData")
	_document_list = []
	for id in _sorted_ids(_documents):
		_document_list.append(_documents[id])
	_document_list.sort_custom(func(a: DocumentScript, b: DocumentScript) -> bool: return a.number < b.number)
	_region_list = []
	for id in _sorted_ids(_regions):
		_region_list.append(_regions[id])


## (Re)carrega as espécies de `dir` (busca recursiva). Arquivo que não é
## CreatureData fica de fora (o validador acusa).
func load_species(dir: String) -> void:
	_species = _load_kind(dir, "CreatureData")


# --- Documentos de lore (Story 10.6) ---

func lore_document(id: StringName) -> DocumentScript:
	return _lookup(_documents, id, "Documento")


func has_lore_document(id: StringName) -> bool:
	return _documents.has(id)


## Os documentos na ordem da tabela. A lista é do registro: não alterar.
func lore_documents() -> Array[DocumentScript]:
	return _document_list


## Os 10 números da tabela, sem repetir; lugar que existe (só nos de lugar) e
## todo texto no ui.csv.
func validate_documents(dir: String) -> PackedStringArray:
	var errors := validate_kind(dir, "LoreDocumentData")
	var table := TranslationServer.get_translation_object("pt_BR")
	var numbers := {}
	for path in _resource_paths(dir):
		var res := load(path)
		if not res is DocumentScript:
			continue
		var doc := res as DocumentScript
		var where := "documento '%s'" % _id_of(path)
		if doc.number < 1 or doc.number > DOCUMENT_COUNT or numbers.has(doc.number):
			errors.append("%s: numero %d repetido ou fora de 1..%d" % [where, doc.number, DOCUMENT_COUNT])
		numbers[doc.number] = true
		if not DocumentScript.Style.values().has(doc.style) or not DocumentScript.Source.values().has(doc.source):
			errors.append("%s: aparencia ou origem desconhecida" % where)
		var keys: Array[String] = []
		var at_place := doc.source == DocumentScript.Source.PLACE
		if at_place:
			if not SchoolLayout.PLACES.has(doc.place):
				errors.append("%s: lugar '%s' nao existe" % [where, doc.place])
			keys.append_array([doc.title_key, doc.text_key, doc.action_key])
			## Loja e salas têm tela própria; nos outros a frase apresenta o achado.
			if doc.place != &"shop" and doc.place != &"classrooms":
				keys.append(doc.offer_key)
		elif doc.place != &"":
			errors.append("%s: lugar so' vale para quem se acha num lugar" % where)
		if doc.source == DocumentScript.Source.STORY:
			keys.append_array([doc.title_key, doc.text_key])
		for key in keys:
			if key == "" or table == null or table.get_message(key) == &"":
				errors.append("%s: texto '%s' nao existe no ui.csv" % [where, key])
	if numbers.size() != DOCUMENT_COUNT:
		errors.append("documentos: %d numeros (use %d)" % [numbers.size(), DOCUMENT_COUNT])
	return errors


# --- Cenas (Story 10.1) ---

func cutscene(id: StringName) -> CutsceneData:
	return _lookup(_cutscenes, id, "Cena")


func has_cutscene(id: StringName) -> bool:
	return _cutscenes.has(id)


func cutscene_ids() -> Array[StringName]:
	return _sorted_ids(_cutscenes)


## Quem fala ou aparece numa cena: o NPC do id, ou o personagem só de cena.
func cutscene_character(id: StringName) -> NpcData:
	if _npcs.has(id):
		return _npcs[id]
	return _lookup(_cutscene_characters, id, "Personagem")


func cutscene_character_ids() -> Array[StringName]:
	return _sorted_ids(_cutscene_characters)


## Roteiros de `dir` (CutsceneRules): texto, personagem, arte e som têm de existir.
func validate_cutscenes(dir: String) -> PackedStringArray:
	var errors := validate_kind(dir, "CutsceneData")
	## Uma espécie no elenco é a criatura em cena (Story 10.3).
	var characters: Array = _npcs.keys() + _cutscene_characters.keys() + _species.keys()
	var table := TranslationServer.get_translation_object("pt_BR")
	var has_text := func(key: String) -> bool: return table != null and table.get_message(key) != &""
	for path in _resource_paths(dir):
		var res := load(path)
		if res is CutsceneData:
			errors.append_array(CutsceneRules.errors(res, characters, has_text))
	return errors


# --- Regiões ---

func region(id: StringName) -> RegionMapData:
	return _lookup(_regions, id, "Regiao")


func has_region(id: StringName) -> bool:
	return _regions.has(id)


## Todas as regiões, em ordem de id. A lista é do registro: não alterar.
func regions() -> Array[RegionMapData]:
	return _region_list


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


# --- Beats da história (Story 4.4) ---

## Beat pelo id. Id desconhecido: null com erro no log.
func story_beat(id: StringName) -> StoryBeatData:
	return _lookup(_beats, id, "Beat")


func has_story_beat(id: StringName) -> bool:
	return _beats.has(id)


func story_beat_ids() -> Array[StringName]:
	return _sorted_ids(_beats)


## Os beats em ordem de id (o mesmo critério dos outros tipos).
func story_beats() -> Array[StoryBeatData]:
	var beats: Array[StoryBeatData] = []
	for id in story_beat_ids():
		beats.append(_beats[id])
	return beats


# --- Aulas e eventos da escola (Story 4.5) ---

## Aula (disciplina) pelo id. Id desconhecido: null com erro no log.
func lesson(id: StringName) -> LessonData:
	return _lookup(_lessons, id, "Aula")


func has_lesson(id: StringName) -> bool:
	return _lessons.has(id)


func lesson_ids() -> Array[StringName]:
	return _sorted_ids(_lessons)


## As aulas em ordem de id (o mesmo critério dos outros tipos).
func lessons() -> Array[LessonData]:
	var result: Array[LessonData] = []
	for id in lesson_ids():
		result.append(_lessons[id])
	return result


## Evento da escola pelo id. Id desconhecido: null com erro no log.
func school_event(id: StringName) -> SchoolEventData:
	return _lookup(_school_events, id, "Evento")


func has_school_event(id: StringName) -> bool:
	return _school_events.has(id)


func school_event_ids() -> Array[StringName]:
	return _sorted_ids(_school_events)


## Os eventos em ordem de id.
func school_events() -> Array[SchoolEventData]:
	var result: Array[SchoolEventData] = []
	for id in school_event_ids():
		result.append(_school_events[id])
	return result


# --- NPCs (Story 6.1) ---

## NPC pelo id. Id desconhecido: null com erro no log.
func npc(id: StringName) -> NpcData:
	return _lookup(_npcs, id, "NPC")


func has_npc(id: StringName) -> bool:
	return _npcs.has(id)


func npc_ids() -> Array[StringName]:
	return _sorted_ids(_npcs)


## Os NPCs em ordem de id.
func npcs() -> Array[NpcData]:
	var result: Array[NpcData] = []
	for id in npc_ids():
		result.append(_npcs[id])
	return result


# --- Missões (Story 6.4) ---

## Missão pelo id. Id desconhecido: null com erro no log.
func quest(id: StringName) -> QuestData:
	return _lookup(_quests, id, "Missao")


func has_quest(id: StringName) -> bool:
	return _quests.has(id)


## Todas as missões, em ordem de id. A lista é do registro: não alterar.
func quests() -> Array[QuestData]:
	return _quest_list


# --- Provações (Story 7.1) ---

## Todas as Provações, em ordem de id. A lista é do registro: não alterar.
func trials() -> Array[TrialScript]:
	return _trial_list


# --- Validação ---

## Erros do conteúdo. Sem `dir`: valida as pastas (espécies, raças, classes,
## skills) e se a skill inicial de cada classe existe. Com `dir`: valida a pasta como espécies (fixtures do teste).
## Acusa id fora do padrão, id repetido (mesmo nome em subpastas), arquivo do
## tipo errado e, por tipo, raça que não soma +3/−1 e classe sem skill
## inicial. Vazio = tudo certo.
func validate(dir: String = "") -> PackedStringArray:
	if dir != "":
		var dir_errors := validate_kind(dir, "CreatureData")
		dir_errors.append_array(validate_rivals(dir))
		return dir_errors
	var errors := validate_kind(SPECIES_DIR, "CreatureData")
	errors.append_array(validate_kind(RACES_DIR, "RaceData"))
	errors.append_array(validate_kind(CLASSES_DIR, "StudentClassData"))
	errors.append_array(validate_kind(SKILLS_DIR, "StudentSkillData"))
	errors.append_array(validate_kind(ADORNMENTS_DIR, "AdornmentData"))
	errors.append_array(validate_kind(ITEMS_DIR, "ItemData"))
	errors.append_array(validate_kind(STORY_BEATS_DIR, "StoryBeatData"))
	errors.append_array(validate_cutscenes(CUTSCENES_DIR))
	errors.append_array(validate_kind(LESSONS_DIR, "LessonData"))
	errors.append_array(validate_kind(SCHOOL_EVENTS_DIR, "SchoolEventData"))
	errors.append_array(validate_lesson_skills(LESSONS_DIR))
	errors.append_array(validate_rivals(SPECIES_DIR))
	errors.append_array(validate_shared_ids(ITEMS_DIR, ADORNMENTS_DIR))
	errors.append_array(validate_class_skills(CLASSES_DIR))
	errors.append_array(validate_ecosystems(REGIONS_DIR))
	errors.append_array(validate_region_shops(REGIONS_DIR))
	errors.append_array(validate_regions(REGIONS_DIR))
	errors.append_array(validate_npcs(NPCS_DIR))
	errors.append_array(validate_quests(QUESTS_DIR))
	errors.append_array(validate_alpha_attacks(SPECIES_DIR))
	errors.append_array(validate_trials(TRIALS_DIR))
	errors.append_array(validate_documents(DOCUMENTS_DIR))
	errors.append_array(validate_friendship(BalanceConfig.current()))
	return errors


## Balança da amizade (Story 6.2): a tabela tem uma linha por saldo de atitudes,
## os limites são de 1 para cima e o nível da aversão existe. Só lê propriedades.
func validate_friendship(config: BalanceConfig) -> PackedStringArray:
	var errors := PackedStringArray()
	var rows := FriendshipRules.MAX_NET * 2 + 1
	if config.friendship_points.size() != rows:
		errors.append("friendship_points com %d linhas (use %d)" % [config.friendship_points.size(), rows])
	if config.friendship_talks_night < 1 or config.friendship_talks_day < 1:
		errors.append("limite de conversas por periodo menor que 1")
	if config.friendship_aversion_fade_level < 1 or config.friendship_aversion_fade_level > FriendshipRules.MAX_LEVEL:
		errors.append("friendship_aversion_fade_level %d fora de 1..%d" % [config.friendship_aversion_fade_level, FriendshipRules.MAX_LEVEL])
	if config.friendship_thresholds.size() != FriendshipRules.MAX_LEVEL - 1:
		errors.append("friendship_thresholds com %d valores (use %d)" % [config.friendship_thresholds.size(), FriendshipRules.MAX_LEVEL - 1])
	if config.friendship_thresholds.any(func(value: int) -> bool: return value < 1):
		errors.append("friendship_thresholds com limiar menor que 1")
	if config.friendship_shop_discount_percent < 0 or config.friendship_shop_discount_percent > 99:
		errors.append("friendship_shop_discount_percent %d fora de 0..99" % config.friendship_shop_discount_percent)
	return errors


## Ataques das criaturas alfa (Story 7.1): pelo menos um em área e um de alvo
## único, e o nome de cada um não se repete em nenhuma outra criatura de `dir`.
func validate_alpha_attacks(dir: String) -> PackedStringArray:
	var errors := PackedStringArray()
	var found := {}  ## id -> CreatureData
	for path in _resource_paths(dir):
		var res := load(path)
		if res is CreatureData:
			found[_id_of(path)] = res
	var uses := {}  ## nome do ataque -> quantas vezes aparece
	for id: String in found:
		for attack: AttackData in found[id].attacks:
			var key := attack.attack_name.to_lower()
			uses[key] = int(uses.get(key, 0)) + 1
	for id: String in found:
		var creature: CreatureData = found[id]
		if not creature.is_alpha:
			continue
		var area := false
		var single := false
		for attack in creature.attacks:
			area = area or attack.is_area_effect
			single = single or not attack.is_area_effect
			if uses[attack.attack_name.to_lower()] > 1:
				errors.append("ataque '%s' da alfa '%s' nao e' exclusivo" % [attack.attack_name, id])
		if not area or not single:
			errors.append("alfa '%s' precisa de um ataque em area e um de alvo unico" % id)
	return errors


## Provações de `dir` (Story 7.1): cada uma (validate_trial) e um xamã por vez.
func validate_trials(dir: String) -> PackedStringArray:
	var errors := validate_kind(dir, "TrialData")
	var shamans := {}
	for path in _resource_paths(dir):
		var res := load(path)
		if not res is TrialScript:
			continue
		errors.append_array(validate_trial(res))
		if shamans.has(res.shaman_id):
			errors.append("xama '%s' com duas Provacoes" % res.shaman_id)
		shamans[res.shaman_id] = true
	return errors


func validate_trial(data: TrialScript) -> PackedStringArray:
	var errors := PackedStringArray()
	var where := "provacao '%s'" % data.id
	if not _regions.has(data.region_id):
		errors.append("%s: regiao '%s' nao existe" % [where, data.region_id])
	if not _npcs.has(data.shaman_id) or (_npcs[data.shaman_id] as NpcData).map_id != data.region_id:
		errors.append("%s: xama '%s' nao mora na regiao" % [where, data.shaman_id])
	if not _species.has(data.alpha_species) or not _species[data.alpha_species].is_alpha:
		errors.append("%s: '%s' nao e' uma especie alfa" % [where, data.alpha_species])
	if data.alpha_level < 1:
		errors.append("%s: nivel da alfa menor que 1" % where)
	for companion: Dictionary in data.companions:
		var id: StringName = companion.get("species", &"")
		if not _species.has(id) or _species[id].is_alpha:
			errors.append("%s: acompanhante '%s' nao existe ou e' alfa" % [where, id])
		if int(companion.get("level", 0)) < 1:
			errors.append("%s: acompanhante '%s' sem nivel" % [where, id])
	## A maestria (7.2) pede mais que a alfa; o teto é o da grade.
	var limit := BalanceConfig.current().max_wild_enemies
	if data.companions.is_empty() or data.companions.size() >= limit:
		errors.append("%s: de 1 a %d acompanhantes" % [where, limit - 1])
	if not _beats.has(data.opens_beat):
		errors.append("%s: beat '%s' nao existe" % [where, data.opens_beat])
	errors.append_array(_quest_text_errors(where, [data.place_key, data.offer_key, data.won_key, data.lost_key,
			data.first_key, data.retry_key, data.wait_key, data.last_key]))
	return errors


## NPCs de `dir` (Story 6.1): os campos de cada um, o diálogo e os ids de fala,
## que não podem se repetir entre NPCs (são as chaves de tradução).
func validate_npcs(dir: String) -> PackedStringArray:
	var errors := validate_kind(dir, "NpcData")
	var owners := {}  ## id de fala -> id do NPC
	for path in _resource_paths(dir):
		var res := load(path)
		if not res is NpcData or res.dialogue == null:
			continue
		var id := _id_of(path)
		for line_id in DialogueCatalog.static_ids(res.dialogue.lines):
			if owners.has(line_id) and owners[line_id] != id:
				errors.append("id de fala '%s' repetido nos NPCs '%s' e '%s'" % [line_id, owners[line_id], id])
			owners[line_id] = id
	var found: Array[NpcData] = []
	for path in _resource_paths(dir):
		var res := load(path)
		if res is NpcData:
			found.append(res)
	errors.append_array(validate_npc_points(found))
	return errors


## Células dos NPCs e dos objetos de missão (Story 6.3): num mapa que existe,
## onde se anda e longe de todo outro ponto de interação dele.
func validate_npc_points(found: Array[NpcData]) -> PackedStringArray:
	var errors := PackedStringArray()
	var taken := {}  ## mapa -> Array de [célula, dono, é objeto]
	var points: Array = []  ## [mapa, célula, dono, rótulo, é objeto]
	for data in found:
		points.append([data.map_id, data.cell, data.id, "NPC '%s'" % data.id, false])
		for mission in data.grade_missions:
			if mission != null and mission.kind == MissionScript.Kind.PEGAR:
				points.append([mission.map_id, mission.cell, data.id, "objeto do nivel %d do NPC '%s'" % [mission.level, data.id], true])
	for point: Array in points:
		var map_id: StringName = point[0]
		var cell: Vector2i = point[1]
		var label: String = point[3]
		if not taken.has(map_id):
			var fixed: Array = []
			if map_id == NpcData.MAP_SCHOOL:
				for place: Vector2i in SchoolLayout.PLACES.values():
					fixed.append([place, &"", false])
			elif _regions.has(map_id):
				var region: RegionMapData = _regions[map_id]
				for place: Vector2i in region.places.values() + region.nests.values() + [region.return_cell]:
					fixed.append([place, &"", false])
			else:
				errors.append("%s num mapa que nao existe: '%s'" % [label, map_id])
				continue
			taken[map_id] = fixed
		var walkable := false
		if map_id == NpcData.MAP_SCHOOL:
			walkable = cell.x >= 0 and cell.y >= 0 and cell.x < SchoolLayout.GRID_SIZE and cell.y < SchoolLayout.GRID_SIZE
		else:
			walkable = (_regions[map_id] as RegionMapData).is_walkable(cell)
		if not walkable:
			errors.append("%s em celula fora do mapa ou onde nao se anda: %s" % [label, cell])
		var is_object: bool = point[4]
		for other: Array in taken[map_id]:
			## Os objetos de um mesmo NPC são de níveis diferentes: nunca estão juntos.
			if is_object and other[2] and other[1] == point[2]:
				continue
			if IsoGrid.to_world(cell.x, cell.y).distance_to(IsoGrid.to_world(other[0].x, other[0].y)) <= SchoolLayout.MIN_POINT_DISTANCE:
				errors.append("%s perto demais de outro ponto: %s e %s" % [label, cell, other[0]])
				break
		taken[map_id].append([cell, point[2], is_object])
	return errors


## Missões de `dir` (Story 6.4): cada uma (validate_quest) e, juntas, as
## exigências entre elas.
func validate_quests(dir: String) -> PackedStringArray:
	var errors := validate_kind(dir, "QuestData")
	var found := {}  ## StringName -> QuestData
	for path in _resource_paths(dir):
		var res := load(path)
		if res is QuestData:
			found[StringName(_id_of(path))] = res
	for id: StringName in found:
		errors.append_array(validate_quest(found[id]))
	errors.append_array(validate_quest_requirements(found))
	return errors


## Missão exigida que não existe, a própria missão ou um ciclo.
func validate_quest_requirements(found: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for id: StringName in found:
		for required: StringName in found[id].requires:
			if not found.has(required):
				errors.append("missao '%s' exige '%s', que nao existe" % [id, required])
		var seen := {}
		var stack: Array = Array(found[id].requires)
		while not stack.is_empty():
			var current: StringName = stack.pop_back()
			if current == id:
				errors.append("missao '%s' esta' num ciclo de exigencias" % id)
				break
			if seen.has(current) or not found.has(current):
				continue
			seen[current] = true
			stack.append_array(found[current].requires)
	return errors


## Uma missão: região, quem dá, recompensa, objetivo, indenização e textos.
func validate_quest(data: QuestData) -> PackedStringArray:
	var errors := PackedStringArray()
	var where := "missao '%s'" % data.id
	var map: RegionMapData = _regions.get(data.region_id)
	if map == null:
		errors.append("%s: regiao '%s' nao existe" % [where, data.region_id])
		return errors
	## Quem dá pode estar na escola (Story 6.7): a missão se cumpre na região.
	if not _is_quest_person(data.giver_id, map) and not _is_school_npc(data.giver_id):
		errors.append("%s: quem da' ('%s') nao esta' na regiao" % [where, data.giver_id])
	## Recompensa maior que a mesada, ou em itens ou ovo (FR50).
	if data.reward_coins <= BalanceConfig.current().monthly_allowance and data.reward_items.is_empty() and data.reward_egg == &"":
		errors.append("%s: recompensa nao passa da mesada e nao tem item nem ovo" % where)
	if data.reward_coins < 0:
		errors.append("%s: recompensa negativa" % where)
	for key in data.reward_items:
		errors.append_array(_amount_errors(where, StringName(key), int(data.reward_items[key])))
	if data.reward_egg != &"" and (not _species.has(data.reward_egg) or _species[data.reward_egg].hatch_days <= 0):
		errors.append("%s: ovo da especie '%s', que nao existe ou nao choca" % [where, data.reward_egg])
	if data.offer_from_day < 1 or data.offer_from_day > map.last_open_day:
		errors.append("%s: primeiro dia %d fora de 1..%d" % [where, data.offer_from_day, map.last_open_day])
	if data.deadline_days < 0:
		errors.append("%s: prazo negativo" % where)
	if data.indemnity < 0 or (data.indemnity > 0 and not data.can_fail()):
		errors.append("%s: indenizacao so' em missao que pode falhar, e nunca negativa" % where)
	if data.amount < 1:
		errors.append("%s: quantidade menor que 1" % where)
	match data.kind:
		QuestData.Kind.DEFEAT:
			if data.species_id != &"" and not _species.has(data.species_id):
				errors.append("%s: especie '%s' nao existe" % [where, data.species_id])
		QuestData.Kind.DELIVER:
			errors.append_array(_amount_errors(where, data.item_id, data.amount))
		QuestData.Kind.ESCORT, QuestData.Kind.PLACE:
			if not map.is_walkable(data.cell):
				errors.append("%s: celula %s onde nao se anda" % [where, data.cell])
			elif not _is_reachable(map, data.cell):
				errors.append("%s: celula %s sem caminho desde a chegada" % [where, data.cell])
			if data.radius < 0:
				errors.append("%s: raio negativo" % where)
			if data.kind == QuestData.Kind.ESCORT:
				errors.append_array(_quest_text_errors(where, [data.companion_name_key]))
		QuestData.Kind.QUIZ:
			if data.questions.is_empty() or data.min_correct < 1 or data.min_correct > data.questions.size():
				errors.append("%s: minimo de acertos %d para %d perguntas" % [where, data.min_correct, data.questions.size()])
			for question: Dictionary in data.questions:
				var answers: Array = question.get("answers", [])
				if answers.size() != QuestData.ANSWERS_PER_QUESTION:
					errors.append("%s: pergunta sem %d respostas" % [where, QuestData.ANSWERS_PER_QUESTION])
				errors.append_array(_quest_text_errors(where, [str(question.get("question", ""))] + answers))
		QuestData.Kind.TALK:
			if data.talk_targets.is_empty() or data.talk_targets.size() != data.talk_line_keys.size():
				errors.append("%s: falar pede uma fala por pessoa" % where)
			for i in data.talk_targets.size():
				var target := data.talk_targets[i]
				if not _is_quest_person(target, map) or target == data.giver_id or data.talk_targets.find(target) != i:
					errors.append("%s: pessoa '%s' repetida, fora da regiao ou quem deu" % [where, target])
			errors.append_array(_quest_text_errors(where, data.talk_line_keys))
		QuestData.Kind.NEST:
			if map.nests.is_empty():
				errors.append("%s: regiao sem ninho" % where)
		_:
			errors.append("%s: tipo %d desconhecido" % [where, data.kind])
	var texts := [data.title_key, data.offer_key, data.objective_key, data.reminder_key, data.done_key]
	if data.can_fail():
		texts.append(data.fail_key)
	errors.append_array(_quest_text_errors(where, texts))
	return errors


## Morador do mapa (a ponte é uma placa, não gente) ou NPC daquela região.
func _is_quest_person(id: StringName, map: RegionMapData) -> bool:
	if _npcs.has(id):
		return (_npcs[id] as NpcData).map_id == map.id
	return map.places.has(id) and id != &"bridge" and id != &"dock_return"


## NPC que fica na ilha-escola.
func _is_school_npc(id: StringName) -> bool:
	return _npcs.has(id) and (_npcs[id] as NpcData).map_id == NpcData.MAP_SCHOOL


## Há caminho a pé da chegada até a célula (4 direções).
func _is_reachable(map: RegionMapData, target: Vector2i) -> bool:
	var seen := {map.arrival_cell: true}
	var open: Array[Vector2i] = [map.arrival_cell]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		if cell == target:
			return true
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if not seen.has(next) and map.is_walkable(next):
				seen[next] = true
				open.append(next)
	return false


## Chave preenchida e presente no texto em português.
func _quest_text_errors(where: String, keys: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	var translation := TranslationServer.get_translation_object("pt_BR")
	for key: String in keys:
		if key.strip_edges().is_empty():
			errors.append("%s: chave de texto vazia" % where)
		elif translation != null and String(translation.get_message(key)).is_empty():
			errors.append("%s: texto '%s' nao existe no ui.csv" % [where, key])
	return errors


## Um NPC: nome, diálogo, raça e atitudes. Só lê propriedades.
func validate_npc(id: String, data: NpcData) -> PackedStringArray:
	var errors := PackedStringArray()
	if data.name_key.strip_edges().is_empty():
		errors.append("NPC '%s' sem name_key" % id)
	if not _races.has(data.race_id):
		errors.append("NPC '%s' com raca '%s', que nao existe" % [id, data.race_id])
	if data.map_id == &"":
		errors.append("NPC '%s' sem mapa" % id)
	for race_id in data.race_affinities + data.race_aversions:
		if not _races.has(race_id):
			errors.append("NPC '%s' com atitude sobre a raca '%s', que nao existe" % [id, race_id])
	for ambition in data.ambition_affinities + data.ambition_aversions:
		if not StudentData.Ambition.values().has(ambition):
			errors.append("NPC '%s' com atitude sobre a ambicao %d, que nao existe" % [id, ambition])
	for beat in data.unlock_beats:
		if not _beats.has(beat) and not NpcData.PLANNED_BEATS.has(beat):
			errors.append("NPC '%s' abre no beat '%s', que nao existe nem esta' planejado" % [id, beat])
	if not data.unlock_beats.is_empty() and data.dialogue != null \
			and DialogueCatalog.closed_cues(data.dialogue).size() < 2:
		errors.append("NPC '%s' trancado precisa de pelo menos 2 cues fechado_<n>" % id)
	errors.append_array(_attitude_errors(id, "raca", data.race_affinities, data.race_aversions))
	errors.append_array(_attitude_errors(id, "ambicao", data.ambition_affinities, data.ambition_aversions))
	for i in data.marks.size():
		if not NpcData.MARKS.has(data.marks[i]):
			errors.append("NPC '%s' com traco '%s', que nao existe" % [id, data.marks[i]])
		elif data.marks.find(data.marks[i]) != i:
			errors.append("NPC '%s' com traco repetido: %s" % [id, data.marks[i]])
	if not NpcData.EXPRESSIONS.has(data.expression):
		errors.append("NPC '%s' com expressao '%s', que nao existe" % [id, data.expression])
	if data.dialogue == null:
		errors.append("NPC '%s' sem dialogo" % id)
	else:
		errors.append_array(DialogueCatalog.validate_dialogue(StringName(id), data.dialogue))
	errors.append_array(_mission_errors(id, data))
	errors.append_array(_reward_errors(id, data))
	return errors


## Missões de grau (Story 6.3): nível, o que cada tipo pede e as falas.
func _mission_errors(id: String, data: NpcData) -> PackedStringArray:
	var errors := PackedStringArray()
	var levels := {}
	for mission in data.grade_missions:
		if mission == null:
			errors.append("NPC '%s' com missao vazia" % id)
			continue
		var where := "NPC '%s', missao do nivel %d" % [id, mission.level]
		if mission.level < 1 or mission.level >= FriendshipRules.MAX_LEVEL:
			errors.append("%s: nivel fora de 1..%d" % [where, FriendshipRules.MAX_LEVEL - 1])
		if levels.has(mission.level):
			errors.append("%s: nivel repetido" % where)
		levels[mission.level] = true
		if mission.summary_key.strip_edges().is_empty():
			errors.append("%s: sem summary_key" % where)
		match mission.kind:
			MissionScript.Kind.PRESENTE:
				errors.append_array(_amount_errors(where, mission.item_id, mission.amount))
			MissionScript.Kind.PEGAR:
				if mission.object_name_key.strip_edges().is_empty():
					errors.append("%s: sem object_name_key" % where)
			MissionScript.Kind.LUTAR:
				if _species.has(mission.species_id) and _species[mission.species_id].is_alpha:
					errors.append("%s: especie alfa '%s' so' na Provacao" % [where, mission.species_id])
				if not _species.has(mission.species_id):
					errors.append("%s: especie '%s' nao existe" % [where, mission.species_id])
				if mission.species_level < 1:
					errors.append("%s: nivel da especie menor que 1" % where)
				if mission.team_size < 1 or mission.team_size > BalanceConfig.current().max_wild_enemies:
					errors.append("%s: time de %d fora de 1..%d" % [where, mission.team_size, BalanceConfig.current().max_wild_enemies])
			MissionScript.Kind.TEMPO:
				pass
			_:
				errors.append("%s: tipo %d desconhecido" % [where, mission.kind])
	if data.dialogue == null:
		return errors
	for level: int in levels:
		for stage in DialogueCatalog.MISSION_STAGES:
			var cue := DialogueCatalog.mission_cue(level, stage)
			if not data.dialogue.cues.has(cue):
				errors.append("dialogo de '%s' sem o cue ~ %s da missao" % [id, cue])
	for level in DialogueCatalog.mission_levels(data.dialogue):
		if not levels.has(level):
			errors.append("dialogo de '%s' com cues g%d_ sem missao no nivel %d" % [id, level, level])
	return errors


## Recompensas: nível alcançável, itens, habilidade e serviço conhecidos.
func _reward_errors(id: String, data: NpcData) -> PackedStringArray:
	var errors := PackedStringArray()
	var levels := {}
	for reward in data.friendship_rewards:
		if reward == null:
			errors.append("NPC '%s' com recompensa vazia" % id)
			continue
		var where := "NPC '%s', recompensa do nivel %d" % [id, reward.level]
		if reward.level < 2 or reward.level > FriendshipRules.MAX_LEVEL:
			errors.append("%s: nivel fora de 2..%d" % [where, FriendshipRules.MAX_LEVEL])
		elif data.mission_at(reward.level - 1) == null:
			errors.append("%s: sem a missao do nivel %d, nunca e' alcancada" % [where, reward.level - 1])
		if levels.has(reward.level):
			errors.append("%s: nivel repetido" % where)
		levels[reward.level] = true
		if reward.description_key.strip_edges().is_empty():
			errors.append("%s: sem description_key" % where)
		for key in reward.items:
			errors.append_array(_amount_errors(where, StringName(key), int(reward.items[key])))
		if reward.skill_id != &"" and not _skills.has(reward.skill_id):
			errors.append("%s: habilidade '%s' nao existe" % [where, reward.skill_id])
		if reward.service_id != &"" and not FriendshipRules.SERVICES.has(reward.service_id):
			errors.append("%s: servico '%s' desconhecido" % [where, reward.service_id])
	return errors


func _amount_errors(where: String, item_id: StringName, amount: int) -> PackedStringArray:
	if not has_item(item_id):
		return PackedStringArray(["%s: item '%s' nao existe" % [where, item_id]])
	var limit: int = item(item_id).max_stack
	if amount < 1 or amount > limit:
		return PackedStringArray(["%s: quantidade %d de '%s' fora de 1..%d" % [where, amount, item_id, limit]])
	return PackedStringArray()


## Sem repetição numa lista e sem a mesma coisa como afinidade e aversão.
static func _attitude_errors(id: String, what: String, affinities: Array, aversions: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	for list: Array in [affinities, aversions]:
		for i in list.size():
			if list.find(list[i]) != i:
				errors.append("NPC '%s' com %s repetida: %s" % [id, what, list[i]])
	for value in affinities:
		if aversions.has(value):
			errors.append("NPC '%s' com %s em afinidade e aversao ao mesmo tempo: %s" % [id, what, value])
	return errors


## Rivalidade (Story 5.4): o rival existe na pasta, não é a própria espécie, não
## se repete e também aponta de volta (senão a troca de lado dependeria de qual
## das duas foi olhada). Precisa da pasta inteira, por isso fica fora do
## validate_kind.
func validate_rivals(dir: String) -> PackedStringArray:
	var errors := PackedStringArray()
	var found := {}  ## StringName -> CreatureData
	for path in _resource_paths(dir):
		var res := load(path)
		if res is CreatureData:
			found[StringName(_id_of(path))] = res
	for id: StringName in found:
		var seen := {}
		for rival: StringName in found[id].rivals:
			if seen.has(rival):
				errors.append("especie '%s' com rival '%s' repetido" % [id, rival])
				continue
			seen[rival] = true
			if rival == id:
				errors.append("especie '%s' e' rival de si mesma" % id)
			elif not found.has(rival):
				errors.append("especie '%s' com rival '%s' que nao existe" % [id, rival])
			elif not found[rival].rivals.has(id):
				errors.append("especie '%s' com rival '%s', que nao a tem como rival" % [id, rival])
	return errors


## Uma skill só é ensinada por uma disciplina: duas aulas com a mesma skill
## dariam a mesma skill duas vezes no sorteio da semana.
func validate_lesson_skills(dir: String) -> PackedStringArray:
	var errors := PackedStringArray()
	var taught := {}  ## StringName -> id da aula que já ensina a skill
	for path in _resource_paths(dir):
		var res := load(path)
		if res is LessonData and res.skill_id != &"":
			var id := _id_of(path)
			if taught.has(res.skill_id):
				errors.append("skill '%s' ensinada por mais de uma aula: '%s' e '%s'" % [res.skill_id, taught[res.skill_id], id])
			else:
				taught[res.skill_id] = id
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


## Todo ecossistema dentro de `dir` (as regiões guardam mapas e ecossistemas
## juntos).
func validate_ecosystems(dir: String) -> PackedStringArray:
	var errors := PackedStringArray()
	for path in _resource_paths(dir):
		var res := load(path)
		if res is EcosystemScript:
			errors.append_array(validate_ecosystem(res, _id_of(path)))
	return errors


## Ecossistema: 4 espécies por grupo, todas existentes e nenhuma repetida. Só lê
## propriedades: no validador do editor o recurso não roda métodos.
func validate_ecosystem(ecosystem: EcosystemScript, where: String = "") -> PackedStringArray:
	var errors := PackedStringArray()
	var seen := {}
	for group: String in ["morning", "afternoon", "night", "any_time"]:
		var ids: Array = ecosystem.get(group)
		if ids.size() != EcosystemScript.GROUP_SIZE:
			errors.append("ecossistema '%s' com %d especies em %s (esperado %d)" % [where, ids.size(), group, EcosystemScript.GROUP_SIZE])
		for id: StringName in ids:
			if not _species.has(id):
				errors.append("ecossistema '%s' usa a especie '%s', que nao existe" % [where, id])
			## Story 5.3: toda espécie que aparece escondida põe ovo (ninho e drop).
			elif _species[id].hatch_days <= 0 or _species[id].egg_drop_chance <= 0:
				errors.append("ecossistema '%s' usa a especie '%s', que nao poe ovo" % [where, id])
			if seen.has(id):
				errors.append("ecossistema '%s' repete a especie '%s'" % [where, id])
			seen[id] = true
	return errors


## Toda região dentro de `dir` (Story 5.7): o id é o nome do arquivo, como o
## registro a encontra, e as regras da lista (validate_region_list).
func validate_regions(dir: String) -> PackedStringArray:
	var errors := PackedStringArray()
	var found: Array = []
	for path in _resource_paths(dir):
		var res := load(path)
		if not res is RegionMapScript:
			continue
		found.append(res)
		if res.id != &"" and res.id != StringName(_id_of(path)):
			errors.append("'%s' tem id '%s' diferente do nome do arquivo" % [path, res.id])
	errors.append_array(validate_region_list(found))
	return errors


## Id preenchido e sem repetição, nome preenchido e último dia a partir do 1
## (sem ele a região nasceria fechada). Só lê propriedades.
func validate_region_list(found: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	var seen := {}
	for map in found:
		var id: StringName = map.id
		if id == &"":
			errors.append("regiao sem id (%s)" % map.resource_path)
		elif seen.has(id):
			errors.append("id de regiao repetido '%s'" % id)
		seen[id] = true
		if String(map.name_key).strip_edges().is_empty():
			errors.append("regiao '%s' sem name_key" % id)
		if int(map.last_open_day) < 1:
			errors.append("regiao '%s' com last_open_day %d (use 1 ou mais)" % [id, map.last_open_day])
	return errors


## Toda loja de região dentro de `dir` (Story 5.5).
func validate_region_shops(dir: String) -> PackedStringArray:
	var errors := PackedStringArray()
	for path in _resource_paths(dir):
		var res := load(path)
		if res is RegionShopScript:
			errors.append_array(validate_region_shop(res, _id_of(path)))
	return errors


## Loja de região: cada item existe, aparece uma vez, tem preço de 1 para cima e
## não é vendido pelo Teo; cada ovo é de uma espécie que choca. Só lê
## propriedades, como o validate_ecosystem.
func validate_region_shop(shop: RegionShopScript, where: String = "") -> PackedStringArray:
	var errors := PackedStringArray()
	var config := BalanceConfig.current()
	var seen := {}
	if shop.title_key.strip_edges().is_empty():
		errors.append("loja '%s' sem title_key" % where)
	for section: Dictionary in shop.sections:
		if str(section.get("title_key", "")).strip_edges().is_empty():
			errors.append("loja '%s' com secao sem title_key" % where)
		var prices: Dictionary = section.get("prices", {})
		for key in prices:
			var id := StringName(key)
			if seen.has(id):
				errors.append("loja '%s' repete o item '%s'" % [where, id])
			seen[id] = true
			if not has_item(id):
				errors.append("loja '%s' vende o item '%s', que nao existe" % [where, id])
			if int(prices[key]) < 1:
				errors.append("loja '%s' com preco %d em '%s' (use 1 ou mais)" % [where, int(prices[key]), id])
			if config.shop_prices.has(id) or config.shop_adornments.has(id):
				errors.append("loja '%s' vende '%s', que a loja do Teo tambem vende" % [where, id])
	for key in shop.egg_prices:
		var id := StringName(key)
		if not _species.has(id):
			errors.append("loja '%s' vende ovo da especie '%s', que nao existe" % [where, id])
		elif _species[id].hatch_days <= 0:
			errors.append("loja '%s' vende ovo da especie '%s', que nao choca" % [where, id])
		if int(shop.egg_prices[key]) < 1:
			errors.append("loja '%s' com preco %d no ovo '%s' (use 1 ou mais)" % [where, int(shop.egg_prices[key]), id])
	return errors


## Equipamento (Story 5.5): algum bônus, todos positivos e em atributo que existe,
## e um espaço que quem usa tem.
func _equipment_errors(id: String, equipment: EquipmentScript) -> PackedStringArray:
	var errors := PackedStringArray()
	if not EquipmentScript.Wearer.values().has(equipment.wearer):
		errors.append("equipamento '%s' com quem usa invalido %d" % [id, equipment.wearer])
	elif not EquipmentScript.Slot.values().has(equipment.slot) \
			or (equipment.wearer == EquipmentScript.Wearer.CREATURE and equipment.slot == EquipmentScript.Slot.SECONDARY_WEAPON):
		errors.append("equipamento '%s' com espaco impossivel %d" % [id, equipment.slot])
	if equipment.bonuses.is_empty():
		errors.append("equipamento '%s' sem bonus" % id)
	for attr in equipment.bonuses:
		if not CombatAttributes.AttributeType.values().has(attr):
			errors.append("equipamento '%s' com atributo invalido %s" % [id, attr])
		elif int(equipment.bonuses[attr]) < 1:
			errors.append("equipamento '%s' sem bonus positivo no atributo %s" % [id, attr])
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
	## Os requisitos de beat são conferidos contra os beats da própria pasta.
	var known_beats := _beats_in(dir) if type_name == "StoryBeatData" else {}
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
		if (res is RaceData or res is StudentClassData or res is StudentSkillData or res is ItemData or res is StoryBeatData or res is LessonData or res is SchoolEventData or res is NpcData or res is QuestData or res is TrialScript or res is CutsceneData or res is DocumentScript) and res.id != StringName(id):
			errors.append("'%s' tem id '%s' diferente do nome do arquivo" % [path, res.id])
		if res is CreatureData and (res.hatch_days < 0 or res.hatch_days > MAX_HATCH_DAYS):
			errors.append("especie '%s' com hatch_days %d fora de 0..%d" % [id, res.hatch_days, MAX_HATCH_DAYS])
		## Story 5.3: chance de drop 0 (não solta) ou de 10 a 25%, e quem solta ovo
		## precisa de dias de choco para ele nascer.
		if res is CreatureData:
			var chance: int = res.egg_drop_chance
			if chance != 0 and (chance < MIN_EGG_DROP_CHANCE or chance > MAX_EGG_DROP_CHANCE):
				errors.append("especie '%s' com egg_drop_chance %d (esperado 0 ou %d..%d)" % [id, chance, MIN_EGG_DROP_CHANCE, MAX_EGG_DROP_CHANCE])
			if chance > 0 and res.hatch_days <= 0:
				errors.append("especie '%s' solta ovo (egg_drop_chance %d) sem hatch_days" % [id, chance])
		## Story 7.1: a alfa só existe na Provação.
		if res is CreatureData and res.is_alpha and (res.hatch_days != 0 or res.egg_drop_chance != 0 or not res.rivals.is_empty()):
			errors.append("especie alfa '%s' com ovo ou rival" % id)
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
		elif res is EquipmentScript:
			errors.append_array(_equipment_errors(id, res))
		elif res is ScrollScript:
			## Story 7.4: o Pergaminho ensina os ataques de uma alfa que existe.
			if not _species.has(res.alpha_species) or not _species[res.alpha_species].is_alpha:
				errors.append("pergaminho '%s': '%s' nao e' uma especie alfa" % [id, res.alpha_species])
		elif res is StoryBeatData:
			errors.append_array(_beat_errors(id, res, known_beats))
		elif res is LessonData:
			errors.append_array(_lesson_errors(id, res))
		elif res is SchoolEventData:
			errors.append_array(_school_event_errors(id, res))
		elif res is NpcData and dir != CUTSCENE_CHARACTERS_DIR:
			errors.append_array(validate_npc(id, res))
	return errors


## Aula: grupo e atividade dentro dos enums, chaves de nome e professor
## preenchidas e skill (se houver) existente. Skill repetida entre aulas é
## conferida em validate_lesson_skills, que vê a pasta inteira.
func _lesson_errors(id: String, lesson: LessonData) -> PackedStringArray:
	var errors := PackedStringArray()
	if not LessonData.Group.values().has(lesson.group):
		errors.append("aula '%s' com grupo invalido %d" % [id, lesson.group])
	if not LessonData.Activity.values().has(lesson.activity):
		errors.append("aula '%s' com atividade invalida %d" % [id, lesson.activity])
	if lesson.name_key.strip_edges().is_empty():
		errors.append("aula '%s' sem name_key" % id)
	if lesson.teacher_key.strip_edges().is_empty():
		errors.append("aula '%s' sem teacher_key" % id)
	if lesson.skill_id != &"" and not _skills.has(lesson.skill_id):
		errors.append("aula '%s' ensina a skill '%s', que nao existe" % [id, lesson.skill_id])
	return errors


## Evento da escola: título e texto são chaves do ui.csv; o item tem de existir
## na bolsa e a quantidade é de pelo menos 1 (senão o evento não dá nada).
func _school_event_errors(id: String, event: SchoolEventData) -> PackedStringArray:
	var errors := PackedStringArray()
	if event.title_key.strip_edges().is_empty():
		errors.append("evento '%s' sem title_key" % id)
	if event.text_key.strip_edges().is_empty():
		errors.append("evento '%s' sem text_key" % id)
	if not has_item(event.item_id):
		errors.append("evento '%s' com item '%s', que nao existe" % [id, event.item_id])
	if event.item_amount < 1:
		errors.append("evento '%s' com quantidade %d (use 1 ou mais)" % [id, event.item_amount])
	return errors


## Os beats de `dir` por id de arquivo: só conta o arquivo que carrega como
## StoryBeatData. Outro tipo de recurso não vale como requisito (o validador já
## acusa o arquivo errado), senão um requisito "fantasma" passaria.
static func _beats_in(dir: String) -> Dictionary:
	var beats := {}
	for path in _resource_paths(dir):
		var res := load(path)
		if res is StoryBeatData:
			beats[StringName(_id_of(path))] = res
	return beats


## Beat: dia 1 ou mais; período manhã (0), tarde (1) ou noite (2). Dia 1 de
## manhã é proibido: o jogo começa ali sem period_changed, então o beat nunca
## dispararia. Requisitos têm de existir na pasta, não ser o próprio beat, não
## formar ciclo e não estar agendados DEPOIS do dependente (dia maior, ou mesmo
## dia e período maior): o requisito nunca teria acontecido a tempo. No mesmo
## (dia, período) vale: o dependente entra na fila logo depois. Título e texto são
## chaves do ui.csv: vazias, a tela mostra o id no lugar do texto.
func _beat_errors(id: String, beat: StoryBeatData, known_beats: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if beat.day < 1:
		errors.append("beat '%s' com dia %d (use 1 ou mais)" % [id, beat.day])
	if beat.period < CalendarState.Period.MANHA or beat.period > CalendarState.Period.NOITE:
		errors.append("beat '%s' com periodo %d (use 0 a 2)" % [id, beat.period])
	if beat.day == 1 and beat.period == CalendarState.Period.MANHA:
		errors.append("beat '%s' e' o Dia 1 de manha: o jogo comeca ali sem period_changed, o beat nunca dispara" % id)
	for required in beat.requires_beats:
		if required == StringName(id):
			errors.append("beat '%s' pede a si mesmo" % id)
		elif not known_beats.has(required):
			errors.append("beat '%s' pede o beat '%s', que nao existe" % [id, required])
		else:
			var other: StoryBeatData = known_beats[required]
			if other.day > beat.day or (other.day == beat.day and other.period > beat.period):
				errors.append("beat '%s' pede o beat '%s', agendado depois dele" % [id, required])
	if _in_requirement_cycle(StringName(id), known_beats):
		errors.append("beat '%s' esta' num ciclo de requisitos" % id)
	## Story 10.1: a cena e a condição do beat têm de existir.
	if beat.cutscene_id != &"" and not ResourceLoader.exists("%s%s.tres" % [CUTSCENES_DIR, beat.cutscene_id]):
		errors.append("beat '%s' com cena '%s', que nao existe" % [id, beat.cutscene_id])
	if beat.condition != &"" and not StoryRules.CONDITIONS.has(beat.condition):
		errors.append("beat '%s' com condicao '%s' desconhecida" % [id, beat.condition])
	if beat.title_key.strip_edges().is_empty():
		errors.append("beat '%s' sem title_key" % id)
	if beat.text_key.strip_edges().is_empty():
		errors.append("beat '%s' sem text_key" % id)
	return errors


## O beat se alcança seguindo os requisitos (A pede B, B pede A). O auto-requisito
## é acusado à parte e não conta aqui; requisito que não existe não leva a lugar
## nenhum.
static func _in_requirement_cycle(start: StringName, known_beats: Dictionary) -> bool:
	if not known_beats.has(start):
		return false
	var visited := {}
	var stack: Array[StringName] = []
	for required in (known_beats[start] as StoryBeatData).requires_beats:
		if required != start:
			stack.append(required)
	while not stack.is_empty():
		var current: StringName = stack.pop_back()
		if current == start:
			return true
		if visited.has(current) or not known_beats.has(current):
			continue
		visited[current] = true
		for required in (known_beats[current] as StoryBeatData).requires_beats:
			stack.append(required)
	return false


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
	var uses_attribute := skill.effect == StudentSkillData.Effect.ATAQUE or skill.effect == StudentSkillData.Effect.DEFESA_OPOSTA or skill.effect == StudentSkillData.Effect.AUXILIO
	## Story 5.4: o auxílio é pedido pelo Intervir; como reação não há gatilho.
	if skill.effect == StudentSkillData.Effect.AUXILIO and skill.kind == StudentSkillData.Kind.REACAO:
		errors.append("skill '%s' de auxilio como reacao (nao implementado)" % id)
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
		"StoryBeatData": return res is StoryBeatData
		"LessonData": return res is LessonData
		"SchoolEventData": return res is SchoolEventData
		"RegionMapData": return res is RegionMapScript
		"NpcData": return res is NpcData
		"QuestData": return res is QuestData
		"TrialData": return res is TrialScript
		"CutsceneData": return res is CutsceneData
		"LoreDocumentData": return res is DocumentScript
	return false


static func _kind_label(type_name: String) -> String:
	match type_name:
		"CreatureData": return "uma especie"
		"RaceData": return "uma raca"
		"StudentClassData": return "uma classe"
		"StudentSkillData": return "uma skill"
		"AdornmentData": return "um adorno"
		"ItemData": return "um item"
		"StoryBeatData": return "um beat"
		"LessonData": return "uma aula"
		"SchoolEventData": return "um evento da escola"
		"NpcData": return "um NPC"
		"QuestData": return "uma missao"
		"TrialData": return "uma Provacao"
		"CutsceneData": return "uma cena"
		"LoreDocumentData": return "um documento"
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
