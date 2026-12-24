extends GdUnitTestSuite
## O aviso de região na fila do hub e o cais fechado (Story 5.7). Textos em pt-BR.

const HubScene := preload("res://scenes/school/school_hub.tscn")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_beats: Variant = null
var _player: PlayerData
var _calls: Array = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	var no_beats: Array[StoryBeatData] = []
	StoryDirector.beats_override = no_beats
	_calls = []
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_day(106)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats
	SaveManager.pending_load_data = null


## Grade neutra (sem aulas nem evento) no dia dado.
func _day(day: int) -> void:
	_player.calendar.day = day
	_player.calendar.schedule_week = CalendarRules.week_of(day)


func _hub() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(key: String, scene: String) -> void: _calls.append([key, scene])
	add_child(hub)
	return hub


func _dialogs() -> Array:
	return get_tree().get_nodes_in_group(OverworldUi.OVERWORLD_DIALOG_GROUP) \
			.filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame


func _press(label: String) -> void:
	var dialog: ChoiceDialog = _dialogs()[0]
	for button in dialog.buttons():
		if button.text == label:
			button.pressed.emit()
			break
	await _frames()


func test_the_warning_shows_and_only_counts_after_closed() -> void:
	_hub()
	await _frames()
	assert_int(_dialogs().size()).is_equal(1)
	assert_str(_dialogs()[0].text()).is_equal("Litoral da Vila Allegria: faltam 7 dias para fechar. Depois a ilha segue viagem.")
	assert_dict(_player.calendar.region_warnings_seen).is_empty()
	await _press("OK")
	assert_dict(_player.calendar.region_warnings_seen).is_equal({&"litoral": 7})
	assert_int(_dialogs().size()).is_equal(0)


func test_the_last_day_is_singular_and_skipped_warnings_do_not_come_back() -> void:
	_day(112)
	_hub()
	await _frames()
	assert_str(_dialogs()[0].text()).is_equal("Litoral da Vila Allegria: falta 1 dia para fechar. Hoje é a última chance de ir.")
	await _press("OK")
	assert_int(_dialogs().size()).is_equal(0)


func test_no_warning_before_the_window_nor_after_closing() -> void:
	for day: int in [105, 113]:
		_day(day)
		var hub := _hub()
		await _frames()
		assert_int(_dialogs().size()).override_failure_message(str(day)).is_equal(0)
		hub.free()


func test_the_warning_waits_behind_allowance_and_before_the_beat() -> void:
	var beat := StoryBeatData.new()
	beat.id = &"teste"
	beat.title_key = "STORY.CONTINUE"
	beat.text_key = "STORY.CONTINUE"
	var beats: Array[StoryBeatData] = [beat]
	StoryDirector.beats_override = beats
	_player.calendar.pending_beats = [&"teste"]
	Economy.ensure_state(_player).allowance_notice = 10
	_player.calendar.warnings = 1
	_hub()
	await _frames()
	assert_str(_dialogs()[0].text()).contains("Advertências")
	await _press("OK")
	assert_str(_dialogs()[0].text()).contains("mesada")
	await _press("OK")
	assert_str(_dialogs()[0].text()).contains("faltam 7 dias para fechar")
	await _press("OK")
	assert_array(_dialogs()[0].buttons().map(func(b: Button) -> String: return b.text)).is_equal(["Continuar"])
	await _press("Continuar")
	assert_int(_dialogs().size()).is_equal(0)


func test_the_closed_dock_says_why_and_spends_nothing() -> void:
	_day(113)
	var hub := _hub()
	await _frames()
	hub._on_place_open_requested(&"dock")
	assert_str(_dialogs()[0].text()).is_equal("Litoral da Vila Allegria já fechou. A ilha está em viagem e o cais não leva a lugar nenhum por enquanto.")
	await _press("OK")
	assert_int(_calls.size()).is_equal(0)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	assert_int(_player.calendar.last_exploration_day).is_equal(0)


func test_a_yes_given_after_closing_refuses_without_skip_warning() -> void:
	_day(113)
	var lesson := ScheduledLesson.new()
	lesson.day = 113
	lesson.period = CalendarState.Period.MANHA
	lesson.lesson_id = &"alquimia"
	_player.calendar.lessons = [lesson]
	var hub := _hub()
	await _frames()
	hub._on_dock_dialog_chosen(0)
	await _frames()
	assert_int(_dialogs().size()).is_equal(1)
	assert_str(_dialogs()[0].text()).contains("já fechou")
	assert_int(_calls.size()).is_equal(0)
