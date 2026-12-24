extends GdUnitTestSuite
## Região (region.tscn, Story 5.1): o mapa fixo, o chão no lugar do IsoGrid, as
## colisões, a vila, a ponte, os monstros no mato e a névoa. Textos em pt-BR fixos.

const RegionScene := preload("res://scenes/region/region.tscn")
const MapData := preload("res://resources/region/region_map_data.gd")
const HouseScript := preload("res://scenes/region/region_house.gd")
const HUB_SCENE := "res://scenes/school/school_hub.tscn"
const MAP_PATH := "res://data/regions/region_1/litoral.tres"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _player: PlayerData
var _calls: Array = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	_calls = []
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))


func after_test() -> void:
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0


func _region() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.REGION
	var region: Node2D = auto_free(RegionScene.instantiate())
	region.travel_runner = func(key: String, scene: String) -> void: _calls.append([key, scene])
	add_child(region)
	return region


func _map() -> MapData:
	return load(MAP_PATH)


func _world(cell: Vector2i) -> Vector2:
	return IsoGrid.to_world(cell.x, cell.y)


func _npc(region: Node2D, id: StringName) -> Node2D:
	for child in region.get_children():
		if child is StaticBody2D and child.get("place_id") == id:
			return child
	return null


func _dialog_text(region: Node2D) -> String:
	for node in get_tree().get_nodes_in_group(OverworldUi.OVERWORLD_DIALOG_GROUP):
		if not node.is_queued_for_deletion():
			return node._label.text
	return ""


## Há um corpo físico no ponto.
func _solid_at(region: Node2D, point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	return not region.get_world_2d().direct_space_state.intersect_point(query).is_empty()


func _physics_settle() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame


# --- Dados ---

func test_map_is_square_with_only_known_letters() -> void:
	var map := _map()
	assert_int(map.size()).is_equal(32)
	for row in map.rows:
		assert_int(row.length()).is_equal(map.size())
		for letter in row:
			assert_bool(MapData.LEGEND.has(letter)).override_failure_message(letter).is_true()
	for kind: String in [MapData.SEA, MapData.SAND, MapData.BUSH, MapData.PATH, MapData.PLAZA, MapData.HOUSE]:
		assert_bool(map.cells_of(kind).is_empty()).override_failure_message(kind).is_false()


func test_houses_are_whole_two_by_two_blocks() -> void:
	var map := _map()
	var taken := {}
	for cell in map.cells_of(MapData.HOUSE):
		if taken.has(cell):
			continue
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			assert_str(map.tile_at(cell + offset)).is_equal(MapData.HOUSE)
			assert_bool(taken.has(cell + offset)).is_false()
			taken[cell + offset] = true


func test_every_place_is_walkable_and_reachable_from_the_pier() -> void:
	var map := _map()
	assert_array(map.places.keys()).contains([&"dock_return", &"xama", &"fisher", &"resident", &"boy", &"stall", &"bridge"])
	assert_bool(map.is_walkable(map.arrival_cell)).is_true()
	## Lugares são sólidos: o caminho não passa por dentro deles.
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
	for id: StringName in map.places:
		var cell: Vector2i = map.places[id]
		assert_bool(map.is_walkable(cell)).override_failure_message(String(id)).is_true()
		var beside := false
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			beside = beside or seen.has(cell + step)
		assert_bool(beside).override_failure_message(String(id)).is_true()
	## O outro lado da ponte fica fora do alcance.
	assert_bool(seen.has(Vector2i(15, 0))).is_false()


func test_places_are_far_enough_apart_and_the_arrival_is_by_the_pier() -> void:
	var map := _map()
	var ids: Array = map.places.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var distance := _world(map.places[ids[i]]).distance_to(_world(map.places[ids[j]]))
			assert_float(distance).override_failure_message("%s %s" % [ids[i], ids[j]]) \
					.is_greater(2.0 * IncubatorStation.INTERACT_DISTANCE)
	assert_vector(Vector2(map.places[&"dock_return"])).is_equal(Vector2(map.return_cell))
	assert_float(_world(map.arrival_cell).distance_to(_world(map.return_cell))) \
			.is_less_equal(IncubatorStation.INTERACT_DISTANCE)


# --- Cena ---

func test_ground_cells_sit_exactly_on_the_iso_grid() -> void:
	var region := _region()
	var map := _map()
	var ground: TileMapLayer = region.ground
	for row in map.size():
		for col in map.size():
			var cell := Vector2i(col, row)
			var at := ground.position + ground.map_to_local(cell)
			assert_vector(at).is_equal(IsoGrid.to_world(col, row))
			assert_vector(Vector2(ground.local_to_map(IsoGrid.to_world(col, row) - ground.position))).is_equal(Vector2(cell))
	## Os cantos do losango do mapa.
	assert_vector(ground.position + ground.map_to_local(Vector2i(31, 0))).is_equal(Vector2(992, 496))
	assert_vector(ground.position + ground.map_to_local(Vector2i(0, 31))).is_equal(Vector2(-992, 496))
	assert_vector(ground.position + ground.map_to_local(Vector2i(31, 31))).is_equal(Vector2(0, 992))


func test_sea_canyon_bridge_and_houses_are_solid_and_the_path_is_not() -> void:
	var region := _region()
	await _physics_settle()
	var map := _map()
	for kind: String in [MapData.SEA, MapData.CANYON, MapData.BRIDGE, MapData.HOUSE]:
		for cell in map.cells_of(kind):
			assert_bool(_solid_at(region, _world(cell))).override_failure_message("%s %s" % [kind, cell]).is_true()
	for cell: Vector2i in [Vector2i(15, 24), Vector2i(15, 10), Vector2i(15, 27), Vector2i(16, 16), Vector2i(5, 9)]:
		assert_bool(_solid_at(region, _world(cell))).override_failure_message(str(cell)).is_false()


func test_the_player_cannot_step_into_the_sea_from_the_pier() -> void:
	var region := _region()
	await _physics_settle()
	var player: CharacterBody2D = region.player
	player.position = _world(Vector2i(15, 27))
	## Para a esquerda do cais (col menor) é mar.
	assert_bool(player.test_move(player.global_transform, _world(Vector2i(12, 27)) - player.position)).is_true()


func test_bounds_follow_the_map_and_go_back_on_leaving() -> void:
	var region := _region()
	assert_int(IsoGrid.bounds_size).is_equal(32)
	assert_vector(region.player.position).is_equal(_world(_map().arrival_cell))
	assert_bool(GameState.at_school()).is_false()
	assert_bool(GameState.travel_arrival == TravelArrival.NONE).is_true()
	remove_child(region)
	assert_int(IsoGrid.bounds_size).is_equal(IsoGrid.GRID_SIZE)


func test_return_and_faint_still_ask_for_the_hub() -> void:
	var region := _region()
	region._on_return_dialog_chosen(0)
	assert_array(_calls[0]).is_equal(["TRAVEL.ARRIVING", HUB_SCENE])
	assert_bool(GameState.travel_arrival == TravelArrival.SCHOOL_DOCK).is_true()
	region._traveling = false
	region._faint()
	assert_array(_calls[1]).is_equal(["TRAVEL.WAKING", HUB_SCENE])
	assert_bool(GameState.travel_arrival == TravelArrival.SCHOOL_DORM).is_true()


func test_bumping_a_monster_still_starts_the_fight() -> void:
	var region := _region()
	region._on_wild_monster_bumped(region.wild_monsters[0])
	assert_bool(region.in_combat).is_true()
	assert_object(region.get_node_or_null("Combat")).is_not_null()


func test_bump_with_a_villager_talking_gives_the_cooldown_instead() -> void:
	var region := _region()
	var monster: CharacterBody2D = region.wild_monsters[0]
	region._on_villager_open_requested(&"xama")
	monster._triggered = true
	region._on_wild_monster_bumped(monster)
	assert_bool(region.in_combat).is_false()
	assert_bool(monster._triggered).is_false()


# --- Monstros ---

func test_monsters_are_born_only_in_the_bush_and_away_from_the_pier() -> void:
	var region := _region()
	var first: CharacterBody2D = region.wild_monsters[0]
	assert_bool(region.is_bush_position(first.position)).is_true()
	assert_float(first.position.distance_to(region.player.position)).is_greater_equal(500.0)
	for i in 60:
		var at: Vector2 = region._find_wild_spawn_position()
		assert_bool(region.is_bush_position(at)).is_true()
		assert_float(at.distance_to(region.player.position)).is_greater_equal(region.MIN_SPAWN_DISTANCE_FROM_PLAYER)
	region._on_wild_spawn_timer_timeout()
	assert_int(region.wild_monsters.size()).is_equal(2)
	assert_bool(region.is_bush_position(region.wild_monsters[1].position)).is_true()


func test_a_wandering_monster_never_leaves_the_bush() -> void:
	var region := _region()
	var monster: CharacterBody2D = region.wild_monsters[0]
	monster._direction = Vector2.RIGHT
	monster.speed = 2000.0
	for i in 40:
		monster._wander_timer = 10.0
		monster._physics_process(0.05)
		assert_bool(region.is_bush_position(monster.position)).is_true()


# --- Vila e ponte ---

func test_village_has_the_shaman_three_residents_the_stall_and_the_bridge() -> void:
	var region := _region()
	var map := _map()
	for id: StringName in [&"xama", &"fisher", &"resident", &"boy", &"stall", &"bridge"]:
		var npc := _npc(region, id)
		assert_object(npc).override_failure_message(String(id)).is_not_null()
		assert_vector(npc.position).is_equal(_world(map.places[id]))
	assert_str(_npc(region, &"xama").place_name()).is_equal("Xamã Tobias")
	assert_str(_npc(region, &"boy").place_name()).is_equal("Menino da praia")
	assert_object(_npc(region, &"dock_return")).is_not_null()


func test_villager_lines_rotate_during_the_visit() -> void:
	var region := _region()
	var heard: Array[String] = []
	for i in 4:
		region._on_villager_open_requested(&"xama")
		heard.append(_dialog_text(region))
		OverworldUi.cancel_dialogs(get_tree())
	assert_str(heard[0]).starts_with("Xamã Tobias\n\n")
	assert_bool(heard[0] != heard[1] and heard[1] != heard[2]).is_true()
	assert_str(heard[3]).is_equal(heard[0])


func test_stall_is_closed_and_the_bridge_says_why() -> void:
	var region := _region()
	region._on_villager_open_requested(&"stall")
	assert_str(_dialog_text(region)).starts_with("Barraca fechada.")
	OverworldUi.cancel_dialogs(get_tree())
	region._on_villager_open_requested(&"bridge")
	assert_str(_dialog_text(region)).contains("Ponte interditada").contains("primeiro mês")


func test_interact_opens_a_villager_only_from_close_by() -> void:
	var region := _region()
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	var npc := _npc(region, &"fisher")
	region.player.position = npc.position + Vector2(300, 0)
	npc._unhandled_input(press)
	assert_bool(OverworldUi.dialog_open(get_tree())).is_false()
	region.player.position = npc.position + Vector2(40, 0)
	npc._unhandled_input(press)
	assert_str(_dialog_text(region)).starts_with("Pescador")


# --- Névoa ---

func test_fog_starts_closed_and_opens_around_the_player() -> void:
	var region := _region()
	var map := _map()
	assert_bool(region.is_fogged(map.arrival_cell)).is_false()
	assert_bool(region.is_fogged(map.places[&"xama"])).is_true()
	assert_bool(region.fog.collision_enabled).is_false()
	assert_int(region.fog.tile_set.get_physics_layers_count()).is_equal(0)
	assert_int(region.fog.z_index).is_greater(int(_world(Vector2i(31, 31)).y))


func test_fog_opens_when_the_player_changes_cell_and_stays_open() -> void:
	var region := _region()
	var map := _map()
	region.player.position = _world(Vector2i(13, 14))
	region._process(0.016)
	assert_bool(region.is_fogged(map.places[&"xama"])).is_false()
	region.player.position = _world(map.arrival_cell)
	region._process(0.016)
	assert_bool(region.is_fogged(map.places[&"xama"])).is_false()
	assert_bool(region.is_fogged(map.places[&"bridge"])).is_true()


func test_any_place_within_reach_is_out_of_the_fog() -> void:
	var region := _region()
	var map := _map()
	for id: StringName in map.places:
		region._build_fog()
		var cell: Vector2i = map.places[id]
		for offset: Vector2 in [Vector2(80, 0), Vector2(0, 80), Vector2(-80, 0), Vector2(0, -80)]:
			region._fog_cell = Vector2i(-9999, -9999)
			region.player.position = _world(cell) + offset
			region._update_fog()
			assert_bool(region.is_fogged(cell)).override_failure_message(String(id)).is_false()
		region.fog.free()
		region.fog = null


func test_using_the_map_here_clears_the_fog_at_once() -> void:
	var region := _region()
	_player.inventory.add_item(ContentDB.item(&"mapa_vila_allegria"))
	assert_bool(AreaMap.use(_player, ContentDB.item(&"mapa_vila_allegria"))).is_true()
	assert_int(region.fog.get_used_cells().size()).is_equal(0)


func test_an_already_revealed_region_arrives_without_fog() -> void:
	_player.revealed_areas.append(&"litoral")
	var region := _region()
	assert_int(region.fog.get_used_cells().size()).is_equal(0)
