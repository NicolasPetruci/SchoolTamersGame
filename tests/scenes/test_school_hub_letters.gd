extends GdUnitTestSuite
## A carta na fila do hub (Story 4.10, AC 2/5): depois da mesada, antes dos beats, uma
## por vez, inclusive quando o mês vira na volta da região.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const LetterUiScript := preload("res://scenes/mail/letter_ui.gd")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_beats: Variant = null
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	var no_beats: Array[StoryBeatData] = []
	StoryDirector.beats_override = no_beats
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats
	SaveManager.pending_load_data = null


func _hub() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _dialogs(hub: Node) -> Array[ChoiceDialog]:
	var out: Array[ChoiceDialog] = []
	for child in hub.get_children():
		if child is ChoiceDialog and not child.is_queued_for_deletion():
			out.append(child)
	return out


func _letter_screens(hub: Node) -> Array:
	return hub.get_children().filter(func(n: Node) -> bool: return n is LetterUiScript and not n.is_queued_for_deletion())


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _keep(hub: Node) -> void:
	_letter_screens(hub)[0].buttons()[0].pressed.emit()
	await _frames(3)


func test_letters_open_one_at_a_time_in_order() -> void:
	ParentsMail.deliver_farewell(_player)
	ParentsMail.on_month_ended(_player, 1)
	var hub := _hub()
	assert_int(_letter_screens(hub).size()).is_equal(1)
	assert_str(_letter_screens(hub)[0].title_text()).is_equal("Bilhete dos pais")
	assert_bool(hub._can_open_notebook()).is_false()
	await _keep(hub)
	assert_int(_letter_screens(hub).size()).is_equal(1)
	assert_str(_letter_screens(hub)[0].title_text()).is_equal("Carta do mês 1")
	await _keep(hub)
	assert_int(_letter_screens(hub).size()).is_equal(0)
	assert_object(ParentsMail.next_unread(_player)).is_null()


func test_month_turning_on_the_way_back_shows_allowance_then_letter() -> void:
	_player.calendar.day = CalendarRules.DAYS_PER_MONTH
	_player.calendar.period = CalendarState.Period.NOITE
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)
	Exploration.come_back(_player)
	_player.calendar.warnings = 0
	_player.calendar.lessons.clear()
	_player.calendar.week_event = null
	var hub := _hub()
	var dialogs := _dialogs(hub)
	assert_int(dialogs.size()).is_equal(1)
	assert_str(dialogs[0].text()).contains("mesada")
	assert_int(_letter_screens(hub).size()).is_equal(0)
	dialogs[0].buttons()[0].pressed.emit()
	await _frames(3)
	assert_int(_letter_screens(hub).size()).is_equal(1)
	assert_str(_letter_screens(hub)[0].title_text()).is_equal("Carta do mês 1")


func test_letter_comes_before_the_beat() -> void:
	var beat := StoryBeatData.new()
	beat.id = &"teste"
	beat.title_key = "STORY.CONTINUE"
	beat.text_key = "STORY.CONTINUE"
	var beats: Array[StoryBeatData] = [beat]
	StoryDirector.beats_override = beats
	_player.calendar.pending_beats = [&"teste"]
	ParentsMail.on_month_ended(_player, 1)
	var hub := _hub()
	assert_int(_letter_screens(hub).size()).is_equal(1)
	assert_int(_dialogs(hub).size()).is_equal(0)
	await _keep(hub)
	assert_int(_dialogs(hub).size()).is_equal(1)


func test_asking_letter_stays_until_answered() -> void:
	ParentsMail.on_month_ended(_player, 2)
	var hub := _hub()
	var screen: LetterUiScript = _letter_screens(hub)[0]
	screen._on_cancel()
	await _frames(3)
	assert_bool(screen.is_open()).is_true()
	assert_int(_letter_screens(hub).size()).is_equal(1)
