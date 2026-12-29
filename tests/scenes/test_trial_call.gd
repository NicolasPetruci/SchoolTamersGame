extends GdUnitTestSuite
## Story 7.3: o beat da Provação no hub, a ida obrigatória, a oferta sem recusa na
## vila e a espera pela semana seguinte. Textos em pt-BR.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const RegionScene := preload("res://scenes/region/region.tscn")
const CombatScript := preload("res://scenes/combat/combat.gd")
const Service := preload("res://systems/trials/trial_service.gd")
const TOBIAS := &"tobias_brisamar"
const BEAT := &"provacao"
const WAITS := "O Xamã me espera na Vila Allegria. Vou quando puder."

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_beats: Variant = null
var _previous_peer: MultiplayerPeer
var _player: PlayerData
var _calls: Array = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	StoryDirector.beats_override = null
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	_calls = []
	_player = PlayerData.new()
	var creature := CreatureFactory.from_species(&"lobo_negro_do_mar")
	## Vida de sobra: se a alfa agir primeiro, a luta não acaba dentro do start.
	creature.vida.max_value = 500
	creature.vida.current_value = 500
	_player.inventory.tamed_creatures.append(creature)
	_player.student = StudentData.new()
	_player.student.student_name = "Lia"
	_player.calendar.day = 17
	## Grade vazia: sem aula nem evento.
	_player.calendar.schedule_week = 3
	GameState.player = _player


func after_test() -> void:
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats
	SaveManager.pending_load_data = null


func _hub() -> Node2D:
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(key: String, scene: String) -> void: _calls.append([key, scene])
	add_child(hub)
	return hub


func _region() -> Node2D:
	GameState.travel_arrival = TravelArrival.REGION
	var region: Node2D = auto_free(RegionScene.instantiate())
	region.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(region)
	return region


func _frames(count: int = 4) -> void:
	for i in count:
		await get_tree().process_frame


func _dialog() -> ChoiceDialog:
	var found := get_tree().get_nodes_in_group(OverworldUi.OVERWORLD_DIALOG_GROUP) \
			.filter(func(n: Node) -> bool: return n is ChoiceDialog and not n.is_queued_for_deletion())
	return found[0] if not found.is_empty() else null


func _labels() -> Array:
	return _dialog().buttons().map(func(b: Button) -> String: return b.text)


func _press(index: int) -> void:
	_dialog().buttons()[index].pressed.emit()
	await _frames()


func _see_the_beat_in_the_hub() -> Node2D:
	_player.calendar.pending_beats.append(BEAT)
	var hub := _hub()
	await _frames()
	var scene := _scene_of(hub)
	assert_object(scene).is_not_null()
	assert_array(_player.calendar.fired_beats).not_contains([BEAT])
	scene.skip()
	await _frames()
	return hub


func _scene_of(node: Node) -> Node:
	for child in node.get_children():
		if child.has_method("skip") and child.is_running():
			return child
	return null


func _departure() -> Array:
	return [["TRAVEL.DEPARTING", "res://scenes/region/region.tscn"]]


func test_the_beat_takes_the_student_to_the_village() -> void:
	var hub := await _see_the_beat_in_the_hub()
	assert_array(_calls).is_equal(_departure())
	assert_int(_player.calendar.last_exploration_day).is_equal(17)
	assert_bool(hub._traveling).is_true()
	assert_object(_dialog()).is_null()


func test_without_a_way_to_go_the_shaman_waits() -> void:
	for case: String in ["night", "no_team", "exhausted", "explored", "punished", "lesson"]:
		_calls = []
		before_test_case(case)
		var hub := await _see_the_beat_in_the_hub()
		assert_array(_calls).override_failure_message(case).is_empty()
		assert_str(_dialog().text()).override_failure_message(case).is_equal(WAITS)
		await _press(0)
		assert_object(_dialog()).override_failure_message(case).is_null()
		assert_int(Service.last_attempt_day(_player, Service.trial_of(TOBIAS))).is_equal(0)
		hub.free()


func before_test_case(case: String) -> void:
	_player.calendar.fired_beats.clear()
	_player.calendar.period = CalendarState.Period.MANHA
	_player.calendar.last_exploration_day = 0
	_player.calendar.detention_until = 0
	_player.calendar.lessons = [] as Array[ScheduledLesson]
	if _player.inventory.tamed_creatures.is_empty():
		_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	var creature: CreatureData = _player.inventory.tamed_creatures[0]
	creature.vida.current_value = creature.vida.max_value
	match case:
		"night":
			_player.calendar.period = CalendarState.Period.NOITE
		"no_team":
			_player.inventory.tamed_creatures.clear()
		"exhausted":
			creature.vida.current_value = 0
		"explored":
			_player.calendar.last_exploration_day = 17
		"punished":
			_player.calendar.detention_until = 25
			_player.calendar.detention_announced = true
		"lesson":
			_player.calendar.period = CalendarState.Period.TARDE
			var lesson := ScheduledLesson.new()
			lesson.day = 17
			lesson.period = CalendarState.Period.TARDE
			lesson.lesson_id = &"alquimia"
			_player.calendar.lessons = [lesson] as Array[ScheduledLesson]


func test_arriving_at_the_village_the_first_attempt_cannot_be_refused() -> void:
	for cancel: bool in [false, true]:
		_player.calendar.fired_beats = [BEAT] as Array[StringName]
		_player.trials.last_attempt_days = {}
		var region := _region()
		await _frames()
		## Story 10.3: a cena faz a chamada; o diálogo traz só as regras.
		_scene_of(region).skip()
		await _frames()
		assert_str(_dialog().text()).is_equal(tr("TRIAL.RULES"))
		assert_array(_labels()).is_equal(["Encarar"])
		if cancel:
			_dialog().cancel()
			await _frames()
		else:
			await _press(0)
		var combat: CanvasLayer = region._talk_flow.trial_flow.get_node_or_null("Combat")
		assert_object(combat).is_not_null()
		## A tentativa já conta com a luta aberta.
		assert_int(Service.last_attempt_day(_player, Service.trial_of(TOBIAS))).is_equal(17)
		combat.outcome = CombatScript.Outcome.FUGA
		combat.finished.emit(false)
		await _frames()
		## A cena do resultado no lugar da fala; fugindo não há prêmio a mostrar.
		_scene_of(region).skip()
		await _frames()
		assert_bool(region._talk_flow.is_busy()).is_false()
		assert_object(_dialog()).is_null()
		region.free()


func test_the_obligation_survives_a_save_and_load() -> void:
	_player.calendar.fired_beats.append(BEAT)
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveSerializer.player_to_dict(_player)))
	GameState.player = SaveSerializer.player_from_dict(data)
	assert_bool(Service.is_mandatory(GameState.player, Service.trial_of(TOBIAS))).is_true()


func test_after_losing_the_shaman_says_when_to_come_back() -> void:
	_player.calendar.fired_beats.append(BEAT)
	_player.trials.last_attempt_days = {&"vila_allegria": 17}
	var trial := Service.trial_of(TOBIAS)
	for case: Array in [[19, trial.wait_key], [108, trial.last_key]]:
		_player.calendar.day = case[0]
		if case[0] == 108:
			_player.trials.last_attempt_days = {&"vila_allegria": 106}
		var region := _region()
		await _frames()
		assert_object(_dialog()).is_null()
		region._talk_flow.talk(TOBIAS)
		await _frames()
		assert_array(_labels()).is_equal(["Conversar", "Provação", "Agora não"])
		await _press(1)
		assert_str(_dialog().text()).contains(tr(case[1]))
		assert_object(region._talk_flow.trial_flow.get_node_or_null("Combat")).is_null()
		await _press(0)
		assert_bool(region._talk_flow.is_busy()).is_false()
		region.free()


func test_next_week_brings_the_offer_back() -> void:
	_player.calendar.fired_beats.append(BEAT)
	_player.trials.last_attempt_days = {&"vila_allegria": 17}
	_player.calendar.day = 22
	var region := _region()
	await _frames()
	assert_object(_dialog()).is_null()
	region._talk_flow.talk(TOBIAS)
	await _frames()
	assert_str(_dialog().text()).contains(tr(Service.trial_of(TOBIAS).retry_key))
	await _press(1)
	assert_str(_dialog().text()).is_equal(tr("TRIAL.RULES"))


func test_before_the_beat_the_shaman_only_talks() -> void:
	_player.calendar.day = 16
	var region := _region()
	await _frames()
	assert_object(_dialog()).is_null()
	region._talk_flow.talk(TOBIAS)
	await _frames()
	var dialog := _dialog()
	if dialog != null:
		assert_array(_labels()).not_contains(["Provação"])


func test_the_beat_takes_no_lesson_from_its_week() -> void:
	_player.calendar.day = 15
	_player.calendar.schedule_week = 0
	var rng := RandomNumberGenerator.new()
	for seed_value in 20:
		rng.seed = seed_value
		_player.calendar.schedule_week = 0
		assert_bool(LessonService.ensure_schedule(_player, rng)).is_true()
		assert_int(_player.calendar.lessons.size()).is_equal(ScheduleGenerator.LESSONS_PER_WEEK)
		assert_object(LessonService.lesson_at(_player.calendar, 17, CalendarState.Period.MANHA)).is_null()
