extends GdUnitTestSuite
## Story 6.6 nos mapas de verdade: o Xamã na vila, a amizade parada com a região
## fechada e a amostra do Prof. Sadal, que não fica presa na praia.

const RegionScene := preload("res://scenes/region/region.tscn")
const NotebookScript := preload("res://scenes/notebook/notebook_ui.gd")
const BoxScript := preload("res://scenes/dialogue/dialogue_box.gd")
const MissionObjectScript := preload("res://scenes/common/mission_object.gd")
const MapData := preload("res://resources/region/region_map_data.gd")
const TOBIAS := &"tobias_brisamar"
const SADAL := &"sadal"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_tab := 0
var _previous_cursors: Dictionary
var _previous_peer: MultiplayerPeer
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_tab = GameState.notebook_tab
	_previous_cursors = GameState.notebook_cursors.duplicate()
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	GameState.notebook_cursors.clear()
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)
	GameState.player = _player


func after_test() -> void:
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.notebook_tab = _previous_tab
	GameState.notebook_cursors = _previous_cursors
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0


func _region() -> Node2D:
	GameState.travel_arrival = TravelArrival.REGION
	var region: Node2D = auto_free(RegionScene.instantiate())
	region.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(region)
	return region


func _lock(id: StringName, level: int) -> void:
	Friendship.meet(id, _player)
	var entry: NpcFriendshipState = _player.friendship.npcs[id]
	entry.level = level
	entry.points = Friendship.threshold_of(level)


func _close_region() -> void:
	_player.calendar.day = ContentDB.region(&"litoral").last_open_day + 1
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)


func _frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame


func _box(map: Node) -> BoxScript:
	for child in map.get_children():
		if child is BoxScript and not child.is_queued_for_deletion():
			return child
	return null


func _dialog(map: Node) -> ChoiceDialog:
	for child in map.get_children():
		if child is ChoiceDialog and not child.is_queued_for_deletion():
			return child
	return null


func _read(map: Node) -> void:
	await _frames()
	var box := _box(map)
	assert_object(box).is_not_null()
	for i in 20:
		if not is_instance_valid(box) or not box.is_open():
			break
		box.advance()
		await get_tree().process_frame
	await _frames()


## O xamã também conduz a Provação (Story 7.1): a primeira escolha é a conversa.
## Beat visto e uma tentativa já gasta nesta semana (7.3), para não ser obrigatória.
func _converse_with_tobias(region: Node2D) -> void:
	_player.calendar.fired_beats = [&"provacao"] as Array[StringName]
	_player.trials.last_attempt_days = {&"vila_allegria": _player.calendar.day}
	region._talk_flow.talk(TOBIAS)
	await _frames()
	_dialog(region).buttons()[0].pressed.emit()
	await _frames()


func test_the_shaman_time_mission_runs_in_the_village() -> void:
	_lock(TOBIAS, 2)
	var region := _region()
	await _converse_with_tobias(region)
	await _read(region)
	assert_bool(Friendship.mission_in_progress(ContentDB.npc(TOBIAS), _player)).is_true()
	await _converse_with_tobias(region)
	assert_str(_dialog(region).text()).contains("Passar o período com Xamã Tobias?")
	_dialog(region).buttons()[0].pressed.emit()
	await _frames()
	assert_int(Friendship.level_of(TOBIAS, _player)).is_equal(3)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)


func test_friends_page_does_not_promise_a_visit_to_a_closed_region() -> void:
	_lock(TOBIAS, 1)
	Friendship.start_mission(ContentDB.npc(TOBIAS), _player)
	_close_region()
	var ui: NotebookScript = auto_free(NotebookScript.new())
	add_child(ui)
	ui.open_on(NotebookScript.TAB_FRIENDS)
	var page = ui.friends_page()
	assert_str(page.detail_text()).contains("não dá mais para visitar Xamã Tobias")
	assert_str(page.detail_text()).not_contains("Águas de coco").not_contains("Tem um pedido esperando")
	assert_float(page.progress()).is_equal(-1.0)


func test_the_sample_waits_on_the_beach_and_can_be_reached_from_the_pier() -> void:
	var sadal := ContentDB.npc(SADAL)
	var mission := sadal.mission_at(2)
	var map: MapData = ContentDB.region(mission.map_id)
	assert_str(map.tile_at(mission.cell)).is_equal(MapData.SAND)
	var solid := {}
	for cell: Vector2i in map.places.values():
		solid[cell] = true
	var seen := {map.arrival_cell: true}
	var queue: Array[Vector2i] = [map.arrival_cell]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if not seen.has(next) and map.is_walkable(next) and not solid.has(next):
				seen[next] = true
				queue.append(next)
	assert_bool(seen.has(mission.cell)).is_true()
	_lock(SADAL, 2)
	Friendship.start_mission(sadal, _player)
	var region := _region()
	var objects := region.get_children().filter(func(n: Node) -> bool: return n is MissionObjectScript)
	assert_int(objects.size()).is_equal(1)
	assert_int(Friendship.mission_status(sadal, _player)).is_equal(Friendship.MissionStatus.WAITING)


func test_a_closed_region_does_not_strand_the_sample() -> void:
	var sadal := ContentDB.npc(SADAL)
	_lock(SADAL, 2)
	Friendship.start_mission(sadal, _player)
	_close_region()
	assert_int(Friendship.mission_status(sadal, _player)).is_equal(Friendship.MissionStatus.READY)
	assert_bool(Friendship.complete_mission(sadal, _player).is_empty()).is_false()
	assert_int(Friendship.level_of(SADAL, _player)).is_equal(3)


## A luta do Prof. Dabih: dois selvagens fracos, medidos para um aluno do primeiro
## mês (nem de graça, nem impossível).
func test_the_tactics_drill_is_two_level_two_beasts() -> void:
	var mission := ContentDB.npc(&"dabih").mission_at(1)
	assert_str(String(mission.species_id)).is_equal("fera_vermelha")
	assert_int(mission.species_level).is_equal(2)
	assert_int(mission.team_size).is_equal(2)
