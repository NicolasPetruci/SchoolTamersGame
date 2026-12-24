extends GdUnitTestSuite
## NPCs no hub (Story 6.1, T4): onde ficam, o que a conversa segura, o rodízio e
## a fila de avisos que volta depois.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const HubScript := preload("res://scenes/school/school_hub.gd")
const ActorScript := preload("res://scenes/common/npc_actor.gd")
const BoxScript := preload("res://scenes/dialogue/dialogue_box.gd")
const StationScript := preload("res://scenes/main/incubator_station.gd")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _player: PlayerData
var _previous_beats: Variant = null


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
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


func _hub() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _actors(hub: Node) -> Array:
	return hub.get_children().filter(func(n: Node) -> bool: return n is ActorScript)


func _box(hub: Node) -> BoxScript:
	for child in hub.get_children():
		if child is BoxScript and not child.is_queued_for_deletion():
			return child
	return null


func _finish(box: BoxScript) -> void:
	for i in 10:
		if box.is_choosing():
			box.choose(1)
		elif box.is_open():
			box.advance()


func test_school_npcs_keep_distance_and_fit_the_grid() -> void:
	var points: Array[Vector2i] = []
	points.assign(HubScript.PLACES.values())
	for npc in ContentDB.npcs():
		if npc.map_id != NpcData.MAP_SCHOOL:
			continue
		assert_bool(npc.cell.x >= 0 and npc.cell.x < HubScript.GRID_SIZE and npc.cell.y >= 0 and npc.cell.y < HubScript.GRID_SIZE).is_true()
		for other in points:
			assert_float(HubScript.cell_to_iso(npc.cell).distance_to(HubScript.cell_to_iso(other))).is_greater(StationScript.INTERACT_DISTANCE * 2.0)
		points.append(npc.cell)


func test_teo_stands_near_the_shop_and_opens_with_interact() -> void:
	var hub := _hub()
	assert_int(_actors(hub).size()).is_equal(1)
	var teo: ActorScript = _actors(hub)[0]
	assert_str(teo.place_name()).is_equal("Teo Malaquias")
	var shop: Vector2 = HubScript.cell_to_iso(HubScript.PLACES[&"shop"])
	assert_float(teo.position.distance_to(shop)).is_less(200.0)
	hub.player.position = teo.position + Vector2(0, 20)
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	hub.get_viewport().push_input(press)
	var box := _box(hub)
	assert_object(box).is_not_null()
	## O próprio E que abriu não pulou a primeira fala.
	assert_str(box.text()).contains("Cara de quem quer só estudar")
	box.close()


func test_talking_holds_everything_and_rotates() -> void:
	var hub := _hub()
	var seen: Array = []
	for i in 4:
		hub._on_npc_talk_requested(&"teo_malaquias")
		var box := _box(hub)
		assert_object(box).is_not_null()
		seen.append(box.text())
		assert_bool(hub._can_open_place()).is_false()
		assert_bool(hub._can_open_notebook()).is_false()
		assert_bool(hub._can_toggle_bag()).is_false()
		assert_bool(get_tree().get_first_node_in_group(&"blocks_player_movement") != null).is_true()
		## Pedir de novo com a caixa aberta não abre outra.
		hub._on_npc_talk_requested(&"teo_malaquias")
		assert_int(_player.talk_rotation[&"teo_malaquias"]).is_equal(i + 1)
		_finish(box)
		assert_bool(box.is_open()).is_false()
		await await_idle_frame()
	assert_str(seen[3]).is_equal(seen[0])
	assert_str(seen[1]).is_not_equal(seen[0])
	assert_bool(hub._can_open_place()).is_true()


func test_queue_waits_for_the_conversation_and_comes_back() -> void:
	var hub := _hub()
	hub._on_npc_talk_requested(&"teo_malaquias")
	var box := _box(hub)
	_player.economy = EconomyState.new()
	_player.economy.allowance_notice = 50
	for i in 3:
		await await_idle_frame()
	assert_bool(hub.get_children().any(func(n: Node) -> bool: return n is ChoiceDialog)).is_false()
	_finish(box)
	for i in 3:
		await await_idle_frame()
	assert_bool(hub.get_children().any(func(n: Node) -> bool: return n is ChoiceDialog)).is_true()


func test_combat_setup_closes_the_conversation() -> void:
	var hub := _hub()
	hub._on_npc_talk_requested(&"teo_malaquias")
	var box := _box(hub)
	OverworldUi.cancel_dialogs(get_tree())
	assert_bool(box.is_open()).is_false()
