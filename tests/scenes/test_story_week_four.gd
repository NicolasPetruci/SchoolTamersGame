extends GdUnitTestSuite
## A Semana 4 (Story 10.4): os relatos, a incubadora arrombada, o ovo que some
## nos quatro estados do segundo ovo, a devolução que a 10.5 vai usar, o save, as
## pistas e o que o Caderno e a incubadora explicam. Sem esperas reais.

const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const AccessState := preload("res://common/access_state.gd")
const CalendarPageScript := preload("res://scenes/notebook/calendar_page.gd")
const IncubatorScene := preload("res://scenes/incubator/incubator_ui.tscn")
const LoreDocuments := preload("res://systems/lore/lore_documents.gd")
const T := preload("res://resources/ui/ui_tokens.gd")

const EGG := &"litoral_qualquer_1"
const CLUES: Array[StringName] = [&"pista_shaula", &"pista_icaro", &"pista_guto"]

var _previous_player: PlayerData
var _previous_beats: Variant = null
var _previous_locale := ""
var _previous_auto := false


func before_test() -> void:
	_previous_player = GameState.player
	_previous_beats = StoryDirector.beats_override
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_auto = AccessState.auto_dialogue
	AccessState.auto_dialogue = false
	StoryDirector.beats_override = null


func after_test() -> void:
	GameState.player = _previous_player
	StoryDirector.beats_override = _previous_beats
	TranslationServer.set_locale(_previous_locale)
	AccessState.auto_dialogue = _previous_auto


func _data(day: int = 23, period: int = CalendarState.Period.NOITE) -> PlayerData:
	var data := PlayerData.new()
	data.student = StudentData.new()
	data.student.student_name = "Lia"
	data.student.race_id = &"elfo"
	data.student.student_class_id = &"mago"
	data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	data.calendar.day = day
	data.calendar.period = period
	data.calendar.schedule_week = CalendarRules.week_of(day)
	data.calendar.fired_beats = [&"embarque", &"ovo_inicial", &"primeira_aula"]
	Hatchery.ensure_state(data)
	Economy.ensure_state(data)
	return data


func _egg(data: PlayerData, days: int, story: StringName = &"", incubator: int = EggState.NO_INCUBATOR) -> EggState:
	var egg := EggFactory.from_species(EGG)
	egg.days_left = days
	egg.story_id = story
	egg.incubator_type = incubator
	Hatchery.add_egg(data.hatchery, egg)
	return egg


## O segundo ovo na incubadora alugada, com um adorno, ao lado de um ovo igual.
func _with_second_egg(data: PlayerData, days: int = 3, inside: bool = true) -> EggState:
	var type := EggFactory.incubator_type_for(EGG)
	data.hatchery.rented_incubators.append(type)
	_egg(data, days)
	var second := _egg(data, days, StoryRules.SECOND_EGG, type if inside else EggState.NO_INCUBATOR)
	second.adornment_id = &"adorno_qualquer"
	_egg(data, days)
	return second


func _round_trip(data: PlayerData) -> PlayerData:
	var text := JSON.stringify(SaveSerializer.player_to_dict(data))
	return SaveSerializer.player_from_dict(JSON.parse_string(text))


## Tudo o que é do jogador, menos o registro do roubo.
func _belongings(data: PlayerData) -> Dictionary:
	var d := SaveSerializer.player_to_dict(data)
	d["hatchery"].erase("theft")
	return {"inventory": d["inventory"], "hatchery": d["hatchery"], "economy": d.get("economy")}


func test_the_second_egg_leaves_whole_and_nothing_else_changes() -> void:
	var data := _data()
	var second := _with_second_egg(data)
	var others: Array[EggState] = [data.hatchery.eggs[0], data.hatchery.eggs[2]]
	var coins := Economy.coins(data)
	var bag := SaveSerializer.player_to_dict(data)["inventory"] as Dictionary
	assert_that(EggTheft.apply(data)).is_equal(EggTheft.OWN)
	## Os ovos iguais (mesma espécie e dias) ficam: só o marcado vai.
	assert_int(data.hatchery.eggs.size()).is_equal(2)
	assert_object(data.hatchery.eggs[0]).is_same(others[0])
	assert_object(data.hatchery.eggs[1]).is_same(others[1])
	assert_object(data.hatchery.stolen).is_same(second)
	assert_int(second.days_left).is_equal(3)
	assert_that(second.adornment_id).is_equal(&"adorno_qualquer")
	assert_int(second.incubator_type).is_equal(EggState.NO_INCUBATOR)
	## A incubadora continua alugada e livre.
	var type := EggFactory.incubator_type_for(EGG)
	assert_bool(data.hatchery.rented_incubators.has(type)).is_true()
	assert_object(Hatchery.occupant(data.hatchery, type)).is_null()
	assert_int(Economy.coins(data)).is_equal(coins)
	assert_dict(SaveSerializer.player_to_dict(data)["inventory"]).is_equal(bag)
	assert_that(StoryRules.second_egg(data)["state"]).is_equal(StoryRules.EGG_STOLEN)
	## Aplicar de novo não leva mais nada.
	assert_that(EggTheft.apply(data)).is_equal(EggTheft.OWN)
	assert_int(data.hatchery.eggs.size()).is_equal(2)


func test_without_an_unhatched_second_egg_only_agathas_goes() -> void:
	## Nunca existiu; já chocou; missão feita antes da marca (desconhecido).
	for case in ["nenhum", "criatura", "desconhecido"]:
		var data := _data()
		_egg(data, 2)
		if case == "criatura":
			var creature := CreatureFactory.from_species(EGG)
			creature.story_id = StoryRules.SECOND_EGG
			data.inventory.tamed_creatures.append(creature)
		elif case == "desconhecido":
			var quest := QuestState.new()
			quest.state = QuestState.State.COMPLETED
			data.quests[StoryRules.SECOND_EGG_QUEST] = quest
		assert_that(StoryRules.second_egg(data)["state"]).is_equal(StringName(case))
		var before := _belongings(data)
		assert_that(EggTheft.apply(data)).override_failure_message(case).is_equal(EggTheft.AGATHA)
		assert_dict(_belongings(data)).override_failure_message(case).is_equal(before)
		assert_object(data.hatchery.stolen).is_null()
		assert_bool(EggTheft.is_missing(data)).is_true()
		assert_bool(EggTheft.give_back(data)).is_true()
		assert_bool(EggTheft.give_back(data)).is_false()
		assert_dict(_belongings(data)).is_equal(before)


func test_a_stolen_egg_does_not_hatch_or_count_days() -> void:
	## Pronto na mesma manhã ou a um dia disso, dentro ou fora da incubadora.
	for days: int in [0, 1]:
		for inside: bool in [true, false]:
			var data := _data()
			var second := _with_second_egg(data, days, inside)
			GameState.player = data
			Calendar.advance_period(data)
			assert_int(data.calendar.day).is_equal(24)
			assert_object(data.hatchery.stolen).is_same(second)
			assert_bool(data.hatchery.eggs.has(second)).is_false()
			assert_str(Hatchery.hatch_error(data.hatchery, second, "Maré", data.inventory)).is_equal(Hatchery.ERR_NO_EGG)
			assert_str(Hatchery.place(data.hatchery, second, EggFactory.incubator_type_for(EGG))).is_equal(Hatchery.ERR_NO_EGG)
			var left := second.days_left
			Calendar.advance_to_next_day(data)
			Calendar.advance_to_next_day(data)
			assert_int(second.days_left).is_equal(left)


func test_the_theft_happens_during_a_punishment_too() -> void:
	var data := _data()
	data.calendar.detention_until = 30
	var second := _with_second_egg(data)
	GameState.player = data
	Calendar.advance_period(data)
	assert_object(data.hatchery.stolen).is_same(second)
	assert_bool(data.calendar.pending_beats.has(&"arrombamento")).is_true()


func test_giving_back_returns_the_same_egg_once() -> void:
	var data := _data()
	assert_bool(EggTheft.give_back(data)).is_false()
	var second := _with_second_egg(data)
	EggTheft.apply(data)
	assert_bool(EggTheft.give_back(data)).is_true()
	assert_bool(EggTheft.give_back(data)).is_false()
	assert_int(data.hatchery.eggs.size()).is_equal(3)
	assert_object(data.hatchery.eggs[2]).is_same(second)
	assert_object(data.hatchery.stolen).is_null()
	assert_bool(EggTheft.happened(data)).is_true()
	assert_bool(EggTheft.is_missing(data)).is_false()
	assert_str(EggTheft.note(data)).is_empty()
	## Roubado e devolvido não se repete.
	EggTheft.apply(data)
	assert_int(data.hatchery.eggs.size()).is_equal(3)


func test_the_stolen_egg_survives_saving_and_an_old_save_has_none() -> void:
	var data := _data()
	assert_bool(SaveSerializer.player_to_dict(data)["hatchery"].has("theft")).is_false()
	assert_bool(EggTheft.happened(_round_trip(data))).is_false()
	_with_second_egg(data)
	## Com a missão feita, carregar não pode marcar outro ovo igual no lugar.
	var quest := QuestState.new()
	quest.state = QuestState.State.COMPLETED
	data.quests[StoryRules.SECOND_EGG_QUEST] = quest
	data.hatchery.eggs[1].adornment_id = &""
	EggTheft.apply(data)
	var back := _round_trip(data)
	assert_that(back.hatchery.theft).is_equal(EggTheft.OWN)
	assert_that(back.hatchery.theft_species).is_equal(EGG)
	assert_that(back.hatchery.stolen.story_id).is_equal(StoryRules.SECOND_EGG)
	assert_int(back.hatchery.stolen.days_left).is_equal(3)
	assert_int(back.hatchery.eggs.size()).is_equal(2)
	for egg in back.hatchery.eggs:
		assert_that(egg.story_id).is_equal(&"")
	assert_bool(EggTheft.give_back(back)).is_true()
	var again := _round_trip(back)
	assert_bool(EggTheft.is_missing(again)).is_false()
	assert_bool(EggTheft.give_back(again)).is_false()
	assert_int(again.hatchery.eggs.size()).is_equal(3)
	assert_that(StoryRules.second_egg(again)["state"]).is_equal(StoryRules.EGG_UNHATCHED)


func test_the_week_runs_in_order_and_each_beat_comes_once() -> void:
	var data := _data(21, CalendarState.Period.NOITE)
	GameState.player = data
	var expected := {22: [&"sumicos"], 24: [&"arrombamento"], 25: [&"pista_shaula", &"pista_icaro"], 26: [&"pista_guto"]}
	var seen := {}
	while data.calendar.day < 29:
		Calendar.advance_period(data)
		for id: StringName in data.calendar.pending_beats.duplicate():
			if id == &"sumicos" or id == &"arrombamento" or CLUES.has(id):
				var day: Array = seen.get_or_add(data.calendar.day, [])
				day.append(id)
			StoryDirector.mark_seen(data, id)
	assert_dict(seen).is_equal(expected)


func test_clues_never_come_without_the_break_in() -> void:
	## Save que já passou do Dia 24: nem arrombamento, nem pista.
	var data := _data(24, CalendarState.Period.NOITE)
	GameState.player = data
	for i in 9:
		Calendar.advance_period(data)
		for id: StringName in CLUES:
			assert_bool(data.calendar.pending_beats.has(id)).is_false()
	assert_bool(EggTheft.happened(data)).is_false()


func _context(data: PlayerData) -> Dictionary:
	var flags: Array = []
	if EggTheft.happened(data):
		flags.append(&"ovo_proprio" if data.hatchery.theft == EggTheft.OWN else &"ovo_agatha")
	return {"student": data.student, "flags": flags, "especie": EggTheft.species_name(data), "tint": Color.RED}


func _play(id: StringName, context: Dictionary) -> Node:
	var player: Node = auto_free(CutscenePlayer.new())
	add_child(player)
	player.auto_process = false
	player.play(ContentDB.cutscene(id), context)
	return player


## As falas até o fim, com a cor de cada uma.
func _lines(player: Node) -> Array:
	var lines: Array = []
	var limit := 2000
	while player.is_running() and limit > 0:
		limit -= 1
		if player.box().is_waiting_line():
			var label: Label = player.box()._text
			lines.append([label.text, label.get_theme_color("font_color")])
			if player.box().is_choosing():
				player.box().choose(0)
			else:
				player.box().advance()
		else:
			player.advance_time(0.5)
	assert_int(limit).is_greater(0)
	return lines


func test_the_break_in_shows_the_note_once_in_the_villain_color_and_delivers_it() -> void:
	for own: bool in [true, false]:
		var data := _data()
		if own:
			_with_second_egg(data)
		EggTheft.apply(data)
		GameState.player = data
		var player := _play(&"arrombamento", _context(data))
		assert_that(MusicDirector.current_context()).is_equal(&"")
		var red := 0
		var text := ""
		for line: Array in _lines(player):
			text += line[0] + "\n"
			if line[1] == T.SERPENT_RED:
				red += 1
				assert_str(line[0]).contains("Os do Fim valem o dobro.")
		assert_int(red).is_equal(1)
		assert_str(text).contains("Biblioteca do Caderno")
		assert_str(text).contains("O seu ninho" if own else "a Agatha deixou com você")
		assert_str(text).not_contains("{")
		assert_array(player.documents).is_equal([&"bilhete_amassado"])
		assert_bool(LoreDocuments.is_found(data, &"bilhete_amassado")).is_true()


func test_skipping_the_break_in_delivers_the_note_all_the_same() -> void:
	var data := _data()
	EggTheft.apply(data)
	GameState.player = data
	var player := _play(&"arrombamento", _context(data))
	var ends: Array = []
	player.finished.connect(func(skipped: bool) -> void: ends.append(skipped))
	player.skip()
	assert_array(ends).is_equal([true])
	assert_array(player.documents).is_equal([&"bilhete_amassado"])
	assert_bool(LoreDocuments.is_found(data, &"bilhete_amassado")).is_true()


func test_every_clue_plays_for_both_eggs() -> void:
	for own: bool in [true, false]:
		var data := _data()
		if own:
			_with_second_egg(data)
		EggTheft.apply(data)
		for id: StringName in CLUES:
			var lines := _lines(_play(id, _context(data)))
			assert_int(lines.size()).is_greater(4)
			for line: Array in lines:
				assert_str(line[0]).not_contains("{")


func test_the_notebook_and_the_incubator_say_why_the_egg_is_missing() -> void:
	var data := _data(24, CalendarState.Period.MANHA)
	var page: Control = auto_free(CalendarPageScript.new())
	add_child(page)
	page.layout(Rect2(20, 52, 300, 250), Rect2(340, 52, 300, 250))
	page.refresh(data)
	assert_str(page.missing_line()).is_empty()
	_with_second_egg(data)
	EggTheft.apply(data)
	page.refresh(data)
	assert_str(page.missing_line()).contains(EggTheft.species_name(data))
	var ui: Node = auto_free(IncubatorScene.instantiate())
	add_child(ui)
	ui.open(data)
	var note: Label = ui.find_child("Missing", true, false)
	assert_str(note.text).is_equal(page.missing_line())
	ui.close()
	EggTheft.give_back(data)
	page.refresh(data)
	assert_str(page.missing_line()).is_empty()
	ui.open(data)
	await get_tree().process_frame
	assert_object(ui.find_child("Missing", true, false)).is_null()
