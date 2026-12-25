class_name TeamValidator
extends RefCounted
## O time de PvP (Story 8.2): {"student": Dictionary, "creatures": Array,
## "items": Array}, nos mesmos dicionários do save (a bolsa é a do
## CombatNetBridge.pack_items, Story 8.4; sem a chave = bolsa vazia), e a conferência do que chega pela rede. Critério:
## um save legítimo sempre passa; o impossível pelas regras não passa. Por isso
## os tetos saem do conteúdo e do BalanceConfig, e na dúvida valem os folgados.
## Puro: a entrada pode ser hostil, então todo valor tem o tipo conferido antes
## de ser usado. `check` devolve "" ou a chave do motivo.

const EquipmentScript := preload("res://systems/progression/equipment_service.gd")

const ERR_SHAPE := "TEAM.ERR_SHAPE"
const ERR_SPECIES := "TEAM.ERR_SPECIES"
const ERR_LEVEL := "TEAM.ERR_LEVEL"
const ERR_ATTRIBUTES := "TEAM.ERR_ATTRIBUTES"
const ERR_RESOURCES := "TEAM.ERR_RESOURCES"
const ERR_EQUIPMENT := "TEAM.ERR_EQUIPMENT"
const ERR_ATTACKS := "TEAM.ERR_ATTACKS"
const ERR_STUDENT := "TEAM.ERR_STUDENT"
const ERR_SKILLS := "TEAM.ERR_SKILLS"
const ERR_ITEMS := "TEAM.ERR_ITEMS"
const ERRORS: Array[String] = [ERR_SHAPE, ERR_SPECIES, ERR_LEVEL, ERR_ATTRIBUTES, ERR_RESOURCES,
		ERR_EQUIPMENT, ERR_ATTACKS, ERR_STUDENT, ERR_SKILLS, ERR_ITEMS]

## Antes da Story 3.5 a espécie tinha o próprio ganho de Vida por nível, e só o
## slime passava do atual: um save daquela época guarda essa Vida.
const LEGACY_VIDA_PER_LEVEL := {&"slime": 3}
## Nenhum dicionário do save chega a tantas chaves, nem texto a tanto.
const MAX_KEYS := 32
const MAX_TEXT := 256
const MAX_NUMBER := 1000000000
## Bem acima do número de itens de cura que o catálogo tem.
const MAX_ITEM_TYPES := 64


static func pack(player: PlayerData) -> Dictionary:
	if player == null or player.inventory == null or player.inventory.tamed_creatures.is_empty():
		return {}
	return {
		"student": {} if player.student == null else SaveSerializer.student_to_dict(player.student),
		"creatures": CombatNetBridge.pack_team(player.inventory.tamed_creatures),
		"items": CombatNetBridge.pack_items(player.inventory.healing_items),
	}


## O aluno de um time já conferido; null num save sem aluno.
static func read_student(team: Dictionary) -> StudentData:
	var raw: Dictionary = team.get("student", {})
	return null if raw.is_empty() else SaveSerializer.student_from_dict(raw)


static func check(raw: Variant) -> String:
	if not _is_dict(raw):
		return ERR_SHAPE
	var creatures: Variant = raw.get("creatures")
	var student: Variant = raw.get("student")
	if not creatures is Array or not _is_dict(student):
		return ERR_SHAPE
	if creatures.is_empty() or creatures.size() > InventoryData.MAX_TAMED_CREATURES:
		return ERR_SHAPE
	for entry: Variant in creatures:
		var problem := _check_creature(entry)
		if problem != "":
			return problem
	if not _items_fit(raw.get("items", [])):
		return ERR_ITEMS
	return "" if student.is_empty() else _check_student(student)


static func _items_fit(raw: Variant) -> bool:
	if not raw is Array or raw.size() > MAX_ITEM_TYPES:
		return false
	var seen: Array[StringName] = []
	for entry: Variant in raw:
		if not _is_dict(entry) or not _is_text(entry.get("id")) or not _within(entry.get("quantity"), 1, CombatNetBridge.MAX_ITEM_QUANTITY):
			return false
		var id := StringName(entry["id"])
		if seen.has(id) or not ContentDB.has_item(id) or not ContentDB.item(id) is HealingItemData:
			return false
		seen.append(id)
	return true


static func _check_creature(d: Variant) -> String:
	if not _is_dict(d) or not _is_text(d.get("creature_name")) or not _is_text(d.get("birth_adornment_id", "")):
		return ERR_SHAPE
	var raw_id: Variant = d.get("species_id")
	if not _is_text(raw_id) or not ContentDB.has_species(StringName(raw_id)):
		return ERR_SPECIES
	var id := StringName(raw_id)
	var template: CreatureData = ContentDB.species(id)
	## A alfa só existe na Provação: ninguém a doma.
	if template.is_alpha:
		return ERR_SPECIES
	if not _within(d.get("level"), 1, CreatureData.MAX_LEVEL):
		return ERR_LEVEL
	var level := int(d["level"])
	## XP que já paga o nível seguinte faria a criatura subir ao ser montada,
	## depois de conferida.
	var top_xp := MAX_NUMBER if level >= CreatureData.MAX_LEVEL else XpCurve.total_for_level(level + 1) - 1
	if not _within(d.get("current_xp"), 0, top_xp):
		return ERR_LEVEL
	var reference := CreatureFactory.from_species(id, level)
	var bonus_levels := CreatureData.ATTRIBUTE_BONUS_LEVELS.filter(func(at: int) -> bool: return at <= level).size()
	if not _within(d.get("pending_attribute_points"), 0, bonus_levels):
		return ERR_ATTRIBUTES
	if not _attributes_fit(d.get("attributes")):
		return ERR_ATTRIBUTES
	var spent := int(d["pending_attribute_points"])
	for key in SaveSerializer.ATTRIBUTE_KEYS:
		spent += maxi(0, int(d["attributes"].get(key, reference.attributes.get(key))) - int(reference.attributes.get(key)))
	## Folga do adorno de nascimento: save antigo tem o bônus sem o id dele.
	if spent > bonus_levels + _adornment_slack():
		return ERR_ATTRIBUTES
	var config := BalanceConfig.current()
	var legacy: int = maxi(0, int(LEGACY_VIDA_PER_LEVEL.get(id, 0)) - config.creature_vida_per_level)
	var vida_top := reference.vida.max_value + legacy * maxi(0, level - template.level)
	if not _stat_fits(d.get("vida"), 1, vida_top) or not _stat_fits(d.get("vigor"), 0, reference.vigor.max_value):
		return ERR_RESOURCES
	var energy: Variant = d.get("energia")
	if not _is_dict(energy):
		return ERR_RESOURCES
	for key in SaveSerializer.ENERGY_KEYS:
		var stat: Stat = reference.energia.get(key)
		if not _stat_fits(energy.get(key), 0, stat.max_value):
			return ERR_RESOURCES
	if not _equipment_fits(d.get("equipment", {}), EquipmentScript.CREATURE_SLOTS):
		return ERR_EQUIPMENT
	return "" if _attacks_fit(d, template) else ERR_ATTACKS


## Ataques = os da espécie, menos os esquecidos, mais os de Pergaminho (de uma
## alfa), sem repetir e até o limite.
static func _attacks_fit(d: Dictionary, template: CreatureData) -> bool:
	var learned: Variant = d.get("learned_attacks", [])
	var forgotten: Variant = d.get("forgotten_attacks", [])
	if not learned is Array or not forgotten is Array or learned.size() > CreatureData.MAX_ATTACKS or forgotten.size() > template.attacks.size():
		return false
	var names: Array = template.attacks.map(func(attack: AttackData) -> String: return attack.attack_name)
	var total := names.size()
	var seen: Array[String] = []
	for value: Variant in forgotten:
		if not _is_text(value) or not names.has(String(value)) or seen.has(String(value)):
			return false
		seen.append(String(value))
		total -= 1
	seen.clear()
	for entry: Variant in learned:
		if not _is_dict(entry) or not _is_text(entry.get("species")) or not _is_text(entry.get("attack")):
			return false
		var species_id := StringName(entry["species"])
		var attack_name := String(entry["attack"])
		if names.has(attack_name) or seen.has(attack_name) or not ContentDB.has_species(species_id):
			return false
		var source: CreatureData = ContentDB.species(species_id)
		if not source.is_alpha or not source.attacks.any(func(attack: AttackData) -> bool: return attack.attack_name == attack_name):
			return false
		seen.append(attack_name)
		total += 1
	## Há espécie sem ataque próprio (luta com o básico): só a que tem não pode
	## chegar sem nenhum.
	return total >= mini(1, names.size()) and total <= CreatureData.MAX_ATTACKS


static func _check_student(d: Dictionary) -> String:
	var config := BalanceConfig.current()
	for key: String in ["student_name", "race_id", "student_class_id", "energy_resource_key"]:
		if not _is_text(d.get(key)):
			return ERR_STUDENT
	var race_id := StringName(d["race_id"])
	var class_id := StringName(d["student_class_id"])
	if (race_id != &"" and not ContentDB.race_ids().has(race_id)) or (class_id != &"" and not ContentDB.student_class_ids().has(class_id)):
		return ERR_STUDENT
	if not _within(d.get("level"), 1, config.student_max_level) or not _within(d.get("current_xp"), 0, MAX_NUMBER) \
			or not _within(d.get("appearance_index"), 0, StudentData.APPEARANCE_COUNT - 1) or not _within(d.get("ambition"), 0, StudentData.Ambition.size() - 1):
		return ERR_STUDENT
	var level := int(d["level"])
	## Um dado de pontos na criação e um a cada nível.
	var rolled := config.student_attribute_die * level
	if not _within(d.get("pending_attribute_points"), 0, rolled) or not _attributes_fit(d.get("attributes")):
		return ERR_ATTRIBUTES
	var total := int(d["pending_attribute_points"])
	for key in SaveSerializer.ATTRIBUTE_KEYS:
		total += int(d["attributes"].get(key, 0))
	if total > rolled + _race_total(race_id):
		return ERR_ATTRIBUTES
	var tops := _class_tops(class_id, level - 1, config)
	for key: String in ["vida", "vigor", "energia"]:
		if d.has(key) and not _stat_fits(d[key], 0, tops[key]):
			return ERR_RESOURCES
	var known: Variant = d.get("known_skills")
	var active: Variant = d.get("active_skills")
	if not _skills_fit(known, StudentData.MAX_KNOWN_SKILLS) or not _skills_fit(active, StudentData.ACTIVE_SKILL_SLOTS):
		return ERR_SKILLS
	for value: Variant in active:
		if not known.any(func(other: Variant) -> bool: return String(other) == String(value)):
			return ERR_SKILLS
	return "" if _equipment_fits(d.get("equipment", {}), EquipmentScript.STUDENT_SLOTS) else ERR_EQUIPMENT


static func _skills_fit(raw: Variant, limit: int) -> bool:
	if not raw is Array or raw.size() > limit:
		return false
	var seen: Array[StringName] = []
	for value: Variant in raw:
		if not _is_text(value) or not ContentDB.has_student_skill(StringName(value)) or seen.has(StringName(value)):
			return false
		seen.append(StringName(value))
	return true


## Saldo dos bônus da raça; sem raça (save antigo), o maior que existe.
static func _race_total(race_id: StringName) -> int:
	var ids: Array[StringName] = ContentDB.race_ids()
	if race_id != &"":
		ids = [race_id]
	var best := 0
	for id in ids:
		var race: RaceData = ContentDB.race(id)
		var total := race.choice_plus_count - race.choice_minus_count
		for attr: Variant in race.fixed_bonuses:
			total += int(race.fixed_bonuses[attr])
		for attr: Variant in race.fixed_penalties:
			total -= int(race.fixed_penalties[attr])
		best = maxi(best, total)
	return best


static func _class_tops(class_id: StringName, levels_up: int, config: BalanceConfig) -> Dictionary:
	var ids: Array[StringName] = ContentDB.student_class_ids()
	if class_id != &"":
		ids = [class_id]
	var tops := {"vida": 0, "vigor": 0, "energia": 0}
	for id in ids:
		var student_class: StudentClassData = ContentDB.student_class(id)
		tops.vida = maxi(tops.vida, student_class.base_vida + levels_up * config.student_vida_per_level)
		tops.vigor = maxi(tops.vigor, student_class.base_vigor + levels_up * config.student_vigor_per_level)
		tops.energia = maxi(tops.energia, student_class.base_energy + levels_up * config.student_energy_per_level)
	return tops


static func _equipment_fits(raw: Variant, slots: Array[StringName]) -> bool:
	if not _is_dict(raw) or raw.size() > slots.size():
		return false
	var wearer := EquipmentScript.wearer_of_slots(slots)
	for key: Variant in raw:
		if not _is_text(key) or not _is_text(raw[key]) or not slots.has(StringName(key)) or not ContentDB.has_item(StringName(raw[key])):
			return false
		if not EquipmentScript.fits(ContentDB.item(StringName(raw[key])), wearer, StringName(key)):
			return false
	return true


static func _attributes_fit(raw: Variant) -> bool:
	if not _is_dict(raw):
		return false
	for key in SaveSerializer.ATTRIBUTE_KEYS:
		if raw.has(key) and not _within(raw[key], CombatAttributes.MIN_VALUE, CombatAttributes.MAX_VALUE):
			return false
	return true


static func _stat_fits(raw: Variant, lowest: int, highest: int) -> bool:
	return _is_dict(raw) and _within(raw.get("max"), lowest, highest) and _within(raw.get("current"), 0, MAX_NUMBER)


static func _adornment_slack() -> int:
	var slack := 0
	for id in ContentDB.adornment_ids():
		var adornment: AdornmentData = ContentDB.adornment(id)
		if adornment.kind == AdornmentData.Kind.ATRIBUTO:
			slack = maxi(slack, adornment.attribute_bonus)
	return slack


## Número inteiro na faixa. Float só vale se for inteiro (o JSON devolve float).
static func _within(value: Variant, lowest: int, highest: int) -> bool:
	if value is int:
		return value >= lowest and value <= highest
	if value is float:
		return is_finite(value) and value == floorf(value) and value >= lowest and value <= highest
	return false


static func _is_text(value: Variant) -> bool:
	return (value is String or value is StringName) and value.length() <= MAX_TEXT


static func _is_dict(value: Variant) -> bool:
	return value is Dictionary and value.size() <= MAX_KEYS
