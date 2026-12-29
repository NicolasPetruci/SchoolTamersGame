extends RefCounted
## Os estados mais cheios das telas modais (Story 9.9, AC 3), montados com o
## conteúdo mais longo que há nos dados. Serve ao teste de layout e às capturas.
## Cada estado é [nome, Callable(viewport) -> Node].

const Incubator := preload("res://scenes/incubator/incubator_ui.tscn")
const Stable := preload("res://scenes/stable/stable_ui.tscn")
const Letter := preload("res://scenes/mail/letter_ui.gd")
const TrialShop := preload("res://scenes/trials/trial_shop_ui.gd")
const LevelUp := preload("res://scenes/student/student_level_up_ui.gd")
const Repertoire := preload("res://scenes/repertoire/repertoire_ui.gd")
const PvpResult := preload("res://scenes/pvp/pvp_result_screen.gd")
const GROUPS: Array[StringName] = [&"incubadora", &"estabulo", &"quiz", &"carta", &"tenda", &"nivel", &"repertorio", &"pvp"]
const LONG_NAME := "Abcdefghijklmnop"


static func states(group: StringName) -> Array:
	match group:
		&"incubadora":
			return _incubator()
		&"estabulo":
			return _stable()
		&"quiz":
			return _quiz()
		&"carta":
			return _letter()
		&"tenda":
			return _trial_shop()
		&"nivel":
			return _level_up()
		&"repertorio":
			return _repertoire()
		&"pvp":
			return _pvp()
	return []


static func _creature(species: StringName, index: int) -> CreatureData:
	var creature := CreatureFactory.from_species(species, 30)
	creature.creature_name = "%s%02d" % [LONG_NAME.left(14), index]
	creature.vida.max_value = 999
	creature.vida.current_value = 999
	return creature


## As espécies, da de nome mais longo para a mais curta.
static func _species() -> Array[StringName]:
	var ids := ContentDB.species_ids().duplicate()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return ContentDB.species(a).species.length() > ContentDB.species(b).species.length())
	return ids


static func _player() -> PlayerData:
	var data := PlayerData.new()
	data.student = StudentData.new()
	data.student.student_name = LONG_NAME
	data.student.student_class_id = ContentDB.student_class_ids()[0]
	return data


static func _incubator_data() -> PlayerData:
	var data := _player()
	Hatchery.ensure_state(data)
	var adornments := ContentDB.adornment_ids()
	for round_index in 2:
		for species: StringName in StarterEggs.EGG_SPECIES:
			var egg := EggFactory.from_species(species)
			if round_index == 1:
				egg.days_left = 0
				egg.adornment_id = adornments[0]
			Hatchery.add_egg(data.hatchery, egg)
	for id in adornments:
		data.inventory.add_item(ContentDB.adornment(id), 1)
	return data


static func _open_incubator(viewport: Node, data: PlayerData) -> Node:
	var ui = Incubator.instantiate()
	ui.animate = false
	viewport.add_child(ui)
	ui.open(data)
	return ui


static func _incubator() -> Array:
	var result: Array = []
	result.append(["lista", func(v: Node) -> Node: return _open_incubator(v, _incubator_data())])
	result.append(["lista_vazia", func(v: Node) -> Node: return _open_incubator(v, _player())])
	for i in StarterEggs.EGG_SPECIES.size():
		result.append(["incubadoras_%d" % i, func(v: Node) -> Node:
			var ui := _open_incubator(v, _incubator_data())
			ui.select_egg(ui._data.hatchery.eggs[i])
			return ui])
		result.append(["adorno_%d" % i, func(v: Node) -> Node:
			var data := _incubator_data()
			var ui := _open_incubator(v, data)
			var egg: EggState = data.hatchery.eggs[i]
			var type := EggFactory.incubator_type_for(egg.species_id)
			ui.select_egg(egg)
			data.hatchery.rented_incubators.append(type)
			ui.choose_incubator(type)
			return ui])
		result.append(["nome_%d" % i, func(v: Node) -> Node:
			var data := _incubator_data()
			var ui := _open_incubator(v, data)
			ui.select_egg(data.hatchery.eggs[StarterEggs.EGG_SPECIES.size() + i])
			ui.set_creature_name(LONG_NAME)
			return ui])
	return result


static func _stable_data(team: int, stored: int) -> PlayerData:
	var data := _player()
	var species := _species()
	for i in team:
		data.inventory.tamed_creatures.append(_creature(species[i % species.size()], i))
	for i in stored:
		data.inventory.stable_creatures.append(_creature(species[i % species.size()], 10 + i))
	for i in 2:
		data.inventory.seized_creatures.append(_creature(species[i], 40 + i))
	data.trials.points = 3
	return data


static func _open_stable(viewport: Node, data: PlayerData) -> Node:
	var ui = Stable.instantiate()
	viewport.add_child(ui)
	ui.open(data)
	return ui


static func _stable() -> Array:
	return [
		["lista", func(v: Node) -> Node: return _open_stable(v, _stable_data(3, 12))],
		["lista_vazia", func(v: Node) -> Node: return _open_stable(v, _stable_data(0, 0))],
		["do_time", func(v: Node) -> Node:
			var ui := _open_stable(v, _stable_data(3, 2))
			ui.select_creature(ui._data.inventory.tamed_creatures[1])
			return ui],
		["ultima", func(v: Node) -> Node:
			var ui := _open_stable(v, _stable_data(1, 2))
			ui.select_creature(ui._data.inventory.tamed_creatures[0])
			return ui],
		["trocar", func(v: Node) -> Node:
			var ui := _open_stable(v, _stable_data(3, 2))
			ui.select_creature(ui._data.inventory.stable_creatures[0])
			return ui],
		["depois_da_troca", func(v: Node) -> Node:
			var ui := _open_stable(v, _stable_data(3, 12))
			ui.select_creature(ui._data.inventory.stable_creatures[11])
			ui.swap_chosen_with(ui._data.inventory.tamed_creatures[0])
			return ui],
	]


static func _open_quiz(viewport: Node, header: String, question: Dictionary) -> Node:
	var ui := QuizUi.new()
	viewport.add_child(ui)
	ui.open_questions(header, [question] as Array[Dictionary])
	return ui


## A pergunta mais comprida de cada disciplina e de cada missão, antes e depois
## de responder errado.
static func _quiz() -> Array:
	var all: Array = []
	for id in ContentDB.lesson_ids():
		var lesson := ContentDB.lesson(id)
		## A aula de treino é uma luta: não tem perguntas.
		if lesson.activity != LessonData.Activity.QUIZ:
			continue
		var header := String(TranslationServer.translate("LESSON_UI.HEADER")).format({"lesson": TranslationServer.translate(lesson.name_key), "teacher": TranslationServer.translate(lesson.teacher_key)})
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		for question in LessonService.quiz(lesson, rng):
			all.append([String(id), header, question])
	for quest in ContentDB.quests():
		for source: Dictionary in quest.questions:
			all.append([String(quest.id), String(TranslationServer.translate(quest.title_key)), {"question": source["question"], "answers": source["answers"], "right": 0}])
	var size := func(entry: Array) -> int:
		var total := String(entry[1]).length() + String(TranslationServer.translate(entry[2]["question"])).length()
		for key: String in entry[2]["answers"]:
			total += String(TranslationServer.translate(key)).length()
		return total
	all.sort_custom(func(a: Array, b: Array) -> bool: return size.call(a) > size.call(b))
	var result: Array = []
	for i in mini(6, all.size()):
		var entry: Array = all[i]
		result.append(["pergunta_%d" % i, func(v: Node) -> Node: return _open_quiz(v, entry[1], entry[2])])
		result.append(["resposta_%d" % i, func(v: Node) -> Node:
			var ui := _open_quiz(v, entry[1], entry[2])
			ui.answer((ui.right_index() + 1) % 3)
			return ui])
	return result


static func _longest_item() -> StringName:
	var best: StringName = &""
	var length := -1
	for id in ContentDB.item_ids():
		if ContentDB.item(id).item_name.length() > length:
			length = ContentDB.item(id).item_name.length()
			best = id
	return best


static func _open_letter(viewport: Node, month: int) -> Node:
	var letter := LetterState.new()
	if month == 0:
		letter.kind = LetterState.FAREWELL
	letter.month = month
	letter.coins = 9999
	letter.gift_id = _longest_item()
	letter.gift_amount = 99
	var ui := Letter.new()
	viewport.add_child(ui)
	ui.open_for(letter)
	return ui


static func _letter() -> Array:
	var result: Array = []
	for month: int in [0, 1, 2, 3, 4, 6]:
		result.append(["mes_%d" % month, func(v: Node) -> Node: return _open_letter(v, month)])
	var typed := 0
	var options := ParentsMail.options()
	for i in options.size():
		if options[i]["needs_type"]:
			typed = i
	result.append(["tipo", func(v: Node) -> Node:
		var ui := _open_letter(v, 2)
		ui.buttons()[typed].pressed.emit()
		return ui])
	result.append(["confirma", func(v: Node) -> Node:
		var ui := _open_letter(v, 2)
		ui.buttons()[typed].pressed.emit()
		ui.buttons()[0].pressed.emit()
		return ui])
	result.append(["confirma_nada", func(v: Node) -> Node:
		var ui := _open_letter(v, 2)
		ui.buttons()[-1].pressed.emit()
		return ui])
	return result


static func _open_shop(viewport: Node, mode: int, points: int, seized: int) -> Node:
	var data := _player()
	data.trials.points = points
	var species := _species()
	for i in seized:
		data.inventory.seized_creatures.append(_creature(species[i % species.size()], i))
	var ui := TrialShop.new()
	viewport.add_child(ui)
	ui.open_for(data, mode)
	return ui


static func _trial_shop() -> Array:
	var creatures := TrialShop.Mode.CREATURES
	var skills := TrialShop.Mode.SKILLS
	return [
		["criaturas", func(v: Node) -> Node: return _open_shop(v, creatures, 999, 8)],
		["criaturas_sem_pontos", func(v: Node) -> Node:
			var ui := _open_shop(v, creatures, 0, 8)
			ui.pick(0)
			return ui],
		["criaturas_vazia", func(v: Node) -> Node: return _open_shop(v, creatures, 0, 0)],
		["criatura_confirma", func(v: Node) -> Node:
			var ui := _open_shop(v, creatures, 999, 8)
			ui.pick(0)
			return ui],
		["skills", func(v: Node) -> Node: return _open_shop(v, skills, 999, 0)],
		["skills_sem_pontos", func(v: Node) -> Node:
			var ui := _open_shop(v, skills, 0, 0)
			ui.pick(0)
			return ui],
		["skill_confirma", func(v: Node) -> Node:
			var ui := _open_shop(v, skills, 999, 0)
			ui.pick(0)
			return ui],
		["skill_comprada", func(v: Node) -> Node:
			var ui := _open_shop(v, skills, 999, 0)
			ui.pick(0)
			ui.confirm()
			return ui],
	]


static func _level_up() -> Array:
	var open_student := func(v: Node, class_id: StringName) -> Node:
		var student := StudentData.new()
		student.student_class_id = class_id
		student.level = 30
		student.pending_attribute_points = 4
		var ui := LevelUp.new()
		v.add_child(ui)
		ui.open(student)
		return ui
	return [
		["aluno", func(v: Node) -> Node: return open_student.call(v, ContentDB.student_class_ids()[0])],
		["aluno_sugestao", func(v: Node) -> Node:
			var ui: Node = open_student.call(v, ContentDB.student_class_ids()[0])
			ui.apply_suggestion()
			return ui],
		["criaturas", func(v: Node) -> Node:
			var species := _species()
			var events: Array = []
			for i in 3:
				events.append({"name": "%s%02d" % [LONG_NAME.left(14), i], "level": 30, "evolutions": [
					{"species": ContentDB.species(species[i]).species, "stage": 2},
					{"species": ContentDB.species(species[i]).species, "stage": 3}]})
			var ui := LevelUpBanner.new()
			v.add_child(ui)
			ui.setup(events)
			return ui],
	]


static func _repertoire() -> Array:
	var open_with := func(v: Node, count: int, active: int) -> Node:
		var ids := ContentDB.student_skill_ids().duplicate()
		ids.sort_custom(func(a: StringName, b: StringName) -> bool: return _skill_length(a) > _skill_length(b))
		var student := StudentData.new()
		student.student_class_id = &"mago"
		student.energy_resource_key = "RESOURCE.ENERGY"
		for i in mini(count, ids.size()):
			student.known_skills.append(ids[i])
		for i in mini(active, student.known_skills.size()):
			student.active_skills.append(student.known_skills[i])
		var ui := Repertoire.new()
		v.add_child(ui)
		ui.open(student)
		return ui
	return [
		["cheio", func(v: Node) -> Node: return open_with.call(v, StudentData.MAX_KNOWN_SKILLS, 4)],
		["recusa", func(v: Node) -> Node:
			var ui: Node = open_with.call(v, StudentData.MAX_KNOWN_SKILLS, 4)
			ui.toggle(5)
			return ui],
		["vazio", func(v: Node) -> Node: return open_with.call(v, 0, 0)],
	]


static func _skill_length(id: StringName) -> int:
	var skill := ContentDB.student_skill(id)
	return String(TranslationServer.translate(skill.effect_key)).length() + String(TranslationServer.translate(skill.name_key)).length()


static func _pvp_result(viewport: Node, won: bool, points: int, streak: int, roll: int, counted: bool, saved: bool) -> Node:
	var before := RankedState.new()
	before.league = &"esmeralda"
	before.points = points
	before.streak = streak
	var result := RankedRules.apply_result(before, won, roll)
	result["rival_roll"] = 20
	result["rival_sides"] = 20
	result["counted"] = counted
	result["saved"] = saved
	var ui := PvpResult.new()
	viewport.add_child(ui)
	ui.show_result(result, LONG_NAME)
	ui.skip()
	return ui


static func _pvp() -> Array:
	return [
		["promocao", func(v: Node) -> Node: return _pvp_result(v, true, 999990, 9998, 20, true, false)],
		["vitoria_local", func(v: Node) -> Node: return _pvp_result(v, true, 0, 0, 20, false, true)],
		["derrota_piso", func(v: Node) -> Node: return _pvp_result(v, false, 5, 0, 20, true, false)],
		["derrota", func(v: Node) -> Node: return _pvp_result(v, false, 9000, 3, 20, false, true)],
	]
