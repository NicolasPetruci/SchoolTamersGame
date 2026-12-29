extends GdUnitTestSuite
## A Semana 2 (Story 10.2): a primeira saída, a chegada à vila, o pedido da
## Agatha em cada estado da missão, o segundo ovo (uma vez só, marcado antes e
## depois de chocar, no save) e a noite com o Prof. Sadal. Sem esperas reais.

const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const AccessState := preload("res://common/access_state.gd")
const HubScene := preload("res://scenes/school/school_hub.tscn")
const RegionScene := preload("res://scenes/region/region.tscn")

const AGATHA := &"agatha_segundo_ovo"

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
	GameState.travel_arrival = TravelArrival.NONE
	GameState.set_at_school(false)
	StoryDirector.beats_override = _previous_beats
	TranslationServer.set_locale(_previous_locale)
	AccessState.auto_dialogue = _previous_auto


func _data(day: int, period: int) -> PlayerData:
	var student := StudentData.new()
	student.student_name = "Lia"
	student.race_id = &"elfo"
	student.student_class_id = &"mago"
	student.ambition = StudentData.Ambition.MILITAR
	var data := PlayerData.new()
	data.student = student
	data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	data.calendar.day = day
	data.calendar.period = period
	data.calendar.schedule_week = CalendarRules.week_of(day)
	data.calendar.fired_beats = [&"embarque", &"ovo_inicial", &"primeira_aula"]
	Hatchery.ensure_state(data)
	return data


func _hub(data: PlayerData) -> Node2D:
	GameState.player = data
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame


func _scene_of(node: Node) -> Node:
	for child in node.get_children():
		if child.has_method("skip") and child.is_running():
			return child
	return null


## Vê a cena inteira, respondendo com `pick`; devolve as falas mostradas.
func _watch(player: Node, pick: int = 0) -> Array[String]:
	player.auto_process = false
	var seen: Array[String] = []
	var limit := 2000
	while player.is_running() and limit > 0:
		limit -= 1
		if player.box().is_choosing():
			seen.append(player.box().text())
			player.box().choose(mini(pick, player.box()._buttons.size() - 1))
		elif player.box().is_waiting_line():
			seen.append(player.box().text())
			player.box().advance()
		else:
			player.advance_time(0.5)
	assert_int(limit).override_failure_message("a cena não termina").is_greater(0)
	return seen


## A cena na fila do hub para o dia: põe o beat e devolve o executor.
func _beat_scene(data: PlayerData, beat: StringName) -> Node:
	data.calendar.pending_beats.append(beat)
	var hub := _hub(data)
	await _frames()
	return _scene_of(hub)


func _played(id: StringName, flags: Array) -> Array[String]:
	var player: Node = auto_free(CutscenePlayer.new())
	player.auto_process = false
	add_child(player)
	player.play(ContentDB.cutscene(id), {"student": _data(8, 0).student, "flags": flags})
	return _watch(player)


func _round_trip(data: PlayerData) -> PlayerData:
	return SaveSerializer.player_from_dict(SaveSerializer.player_to_dict(data))


func test_the_beats_have_fixed_dates() -> void:
	var expected := {&"primeira_saida": [8, CalendarState.Period.MANHA],
			&"pedido_agatha": [9, CalendarState.Period.TARDE], &"noite_sadal": [11, CalendarState.Period.NOITE]}
	for id: StringName in expected:
		var beat := StoryDirector.beat_data(id)
		assert_array([beat.day, beat.period]).is_equal(expected[id])
		assert_bool(ContentDB.cutscene(beat.cutscene_id) != null).is_true()


func test_the_first_outing_changes_with_the_map_and_the_trip() -> void:
	for case: Array in [[[], "N1"], [[&"tem_mapa"], "M1"], [[&"ja_saiu"], "S1"], [[&"ja_saiu", &"tem_mapa"], "V1"]]:
		var seen := "\n".join(_played(&"primeira_saida", case[0]))
		for line: String in ["N1", "M1", "S1", "V1"]:
			var text := tr("CUTSCENE.SAIDA." + line).replace("{preco_mapa}", "10")
			assert_bool(seen.contains(text)).override_failure_message("%s %s" % [case, line]).is_equal(line == case[1])
		assert_str(seen).not_contains("{")


func test_the_map_and_the_trip_reach_the_scene_from_the_game() -> void:
	var data := _data(8, CalendarState.Period.MANHA)
	data.revealed_areas.append(&"litoral")
	data.calendar.last_exploration_day = 3
	var scene: Node = await _beat_scene(data, &"primeira_saida")
	assert_str("\n".join(_watch(scene))).contains(tr("CUTSCENE.SAIDA.V1"))
	await _frames()
	assert_array(data.calendar.fired_beats).contains([&"primeira_saida"])
	assert_array(data.calendar.pending_beats).is_empty()


func test_a_scene_saved_in_the_middle_replays() -> void:
	var data := _data(9, CalendarState.Period.TARDE)
	var scene: Node = await _beat_scene(data, &"pedido_agatha")
	assert_object(scene).is_not_null()
	var back := _round_trip(data)
	assert_array(back.calendar.pending_beats).contains([&"pedido_agatha"])
	assert_array(back.calendar.fired_beats).not_contains([&"pedido_agatha"])
	assert_bool(back.quests.has(AGATHA)).is_false()


func test_accepting_in_the_scene_starts_the_quest_without_friendship() -> void:
	var data := _data(9, CalendarState.Period.TARDE)
	var scene: Node = await _beat_scene(data, &"pedido_agatha")
	assert_str("\n".join(_watch(scene, 0))).contains(tr("CUTSCENE.AGATHA.N4"))
	await _frames()
	assert_int(Quests.state_of(AGATHA, data)).is_equal(QuestState.State.ACTIVE)
	assert_array(data.calendar.fired_beats).contains([&"pedido_agatha"])


func test_skipping_still_asks_and_later_keeps_the_offer_open() -> void:
	var data := _data(9, CalendarState.Period.TARDE)
	var scene: Node = await _beat_scene(data, &"pedido_agatha")
	scene.skip()
	assert_bool(scene.box().is_choosing()).is_true()
	assert_array(data.calendar.fired_beats).not_contains([&"pedido_agatha"])
	scene.box().choose(1)
	scene.skip()
	await _frames()
	assert_int(Quests.state_of(AGATHA, data)).is_equal(QuestState.State.AVAILABLE)
	assert_int(Quests.entry_of(AGATHA, data).heard).is_greater(0)
	assert_int(Quests.interaction(&"agatha_belvedere", data)["kind"]).is_equal(Quests.Interaction.OFFER)


func test_each_state_of_the_quest_has_its_scene_or_none() -> void:
	var beat := StoryDirector.beat_data(&"pedido_agatha")
	var data := _data(9, CalendarState.Period.TARDE)
	GameState.player = data
	assert_bool(StoryRules.condition_met(beat, data)).is_true()
	## Deixada para depois numa conversa: fala de convite de pé.
	Quests.mark_heard(AGATHA)
	assert_bool(StoryRules.condition_met(beat, data)).is_true()
	var later := "\n".join(_played(&"pedido_agatha", [&"agatha_ouvida"]))
	assert_str(later).contains(tr("CUTSCENE.AGATHA.O1").replace("{nome}", "Lia"))
	## Aceita pela conversa (amizade ou não): sem nova pergunta.
	assert_bool(Quests.accept(AGATHA)).is_true()
	assert_bool(StoryRules.condition_met(beat, data)).is_true()
	var active := _played(&"pedido_agatha", [&"agatha_ativa"])
	assert_array(active).not_contains([tr("CUTSCENE.AGATHA.ESC")])
	assert_array(active).contains([tr("CUTSCENE.AGATHA.A2")])
	var ready := _played(&"pedido_agatha", [&"agatha_pronta"])
	assert_array(ready).contains([tr("CUTSCENE.AGATHA.P2")])
	for state: int in [QuestState.State.COMPLETED, QuestState.State.FAILED, QuestState.State.EXPIRED]:
		data.quests[AGATHA].state = state
		assert_bool(StoryRules.condition_met(beat, data)).override_failure_message(str(state)).is_false()


## Missão feita antes do dia 9: a cena sai da fila sem tocar.
func test_a_quest_already_done_drops_the_beat() -> void:
	var data := _data(9, CalendarState.Period.TARDE)
	var entry := QuestState.new()
	entry.state = QuestState.State.COMPLETED
	data.quests[AGATHA] = entry
	var scene: Node = await _beat_scene(data, &"pedido_agatha")
	assert_object(scene).is_null()
	assert_array(data.calendar.pending_beats).is_empty()


func _finish_quest(data: PlayerData) -> void:
	GameState.player = data
	assert_bool(Quests.accept(AGATHA)).is_true()
	for target: StringName in ContentDB.quest(AGATHA).talk_targets:
		Quests.report_talk(target)
	assert_bool(Quests.complete(AGATHA)).is_true()


func test_the_second_egg_comes_once_and_is_known_before_and_after_hatching() -> void:
	var data := _data(9, CalendarState.Period.TARDE)
	## Ovos que já estavam na incubadora não se confundem com ele.
	var other := EggFactory.from_species(&"tartaruga_de_cristal")
	other.incubator_type = 0
	Hatchery.add_egg(data.hatchery, other)
	assert_that(StoryRules.second_egg(data)["state"]).is_equal(StoryRules.EGG_NONE)
	_finish_quest(data)
	assert_bool(Quests.complete(AGATHA)).is_false()
	assert_bool(Quests.accept(AGATHA)).is_false()
	assert_int(data.hatchery.eggs.size()).is_equal(2)
	var found := StoryRules.second_egg(data)
	assert_that(found["state"]).is_equal(StoryRules.EGG_UNHATCHED)
	assert_object(found["egg"]).is_same(data.hatchery.eggs[1])

	var back := _round_trip(data)
	assert_that(StoryRules.second_egg(back)["state"]).is_equal(StoryRules.EGG_UNHATCHED)
	assert_that(back.hatchery.eggs[0].story_id).is_equal(&"")

	var egg: EggState = back.hatchery.eggs[1]
	egg.incubator_type = 0
	egg.days_left = 0
	var creature := Hatchery.hatch(back.hatchery, egg, "Maré", back.inventory)
	assert_object(creature).is_not_null()
	found = StoryRules.second_egg(back)
	assert_that(found["state"]).is_equal(StoryRules.EGG_HATCHED)
	assert_object(found["creature"]).is_same(creature)

	var again := _round_trip(back)
	assert_str(StoryRules.second_egg(again)["creature"].creature_name).is_equal("Maré")
	## Recolhida pela punição continua sendo ela.
	again.inventory.seized_creatures.append(StoryRules.second_egg(again)["creature"])
	again.inventory.tamed_creatures.erase(again.inventory.seized_creatures[0])
	again.inventory.stable_creatures.erase(again.inventory.seized_creatures[0])
	assert_that(StoryRules.second_egg(again)["state"]).is_equal(StoryRules.EGG_HATCHED)


func test_an_old_save_marks_the_unhatched_egg_and_admits_what_it_cannot_know() -> void:
	var data := _data(20, CalendarState.Period.MANHA)
	_finish_quest(data)
	data.hatchery.eggs[0].story_id = &""
	var back := _round_trip(data)
	assert_that(StoryRules.second_egg(back)["state"]).is_equal(StoryRules.EGG_UNHATCHED)
	data.hatchery.eggs.clear()
	back = _round_trip(data)
	assert_that(StoryRules.second_egg(back)["state"]).is_equal(StoryRules.EGG_UNKNOWN)


func test_the_night_with_sadal_keeps_the_period_and_the_answers_cost_nothing() -> void:
	for pick in 3:
		var data := _data(11, CalendarState.Period.NOITE)
		var scene: Node = await _beat_scene(data, &"noite_sadal")
		var seen := "\n".join(_watch(scene, pick))
		assert_str(seen).contains(tr("CUTSCENE.SADAL.AMB_1"))
		assert_str(seen).contains(tr("CUTSCENE.SADAL.S6"))
		await _frames()
		assert_array([data.calendar.day, data.calendar.period]).is_equal([11, CalendarState.Period.NOITE])
		assert_array(data.calendar.fired_beats).contains([&"noite_sadal"])
		assert_bool(data.friendship.npcs.has(&"sadal")).is_false()
		assert_int(data.friendship.period_talks).is_equal(0)


# --- A chegada à vila ---

func _region(data: PlayerData) -> Node2D:
	GameState.player = data
	GameState.travel_arrival = TravelArrival.REGION
	var region: Node2D = auto_free(RegionScene.instantiate())
	region.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(region)
	return region


func test_the_village_arrival_plays_on_the_first_trip_only() -> void:
	var data := _data(8, CalendarState.Period.MANHA)
	GameState.player = data
	assert_bool(Exploration.leave(data)["ok"]).is_true()
	assert_array(data.calendar.fired_beats).not_contains([StoryRules.VILLAGE_ARRIVAL])
	var region := _region(data)
	await _frames()
	var scene := _scene_of(region)
	assert_object(scene).is_not_null()
	assert_array(data.calendar.fired_beats).not_contains([StoryRules.VILLAGE_ARRIVAL])
	_watch(scene)
	await _frames()
	assert_array(data.calendar.fired_beats).contains([StoryRules.VILLAGE_ARRIVAL])
	assert_object(_scene_of(region)).is_null()


func test_who_already_went_never_sees_the_arrival() -> void:
	var data := _data(20, CalendarState.Period.MANHA)
	data.calendar.last_exploration_day = 4
	GameState.player = data
	assert_bool(Exploration.leave(data)["ok"]).is_true()
	var region := _region(data)
	await _frames()
	assert_object(_scene_of(region)).is_null()