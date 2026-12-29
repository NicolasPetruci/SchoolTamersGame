extends GdUnitTestSuite
## Story 9.10: a luz do mapa por período e a lanterna do aluno. Os valores ficam
## no map_light.gd; aqui se prova o que se vê em cada período, a virada, o load,
## a volta da luta, a lanterna com e sem o item e a arte dela.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const RegionScene := preload("res://scenes/region/region.tscn")
const MainScene := preload("res://scenes/main/main.tscn")
const MapLight := preload("res://scenes/common/map_light.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const LitReceiver := preload("res://common/lit_receiver.gd")
const PlayerScript := preload("res://scenes/player/player.gd")

const MORNING := CalendarState.Period.MANHA
const EVENING := CalendarState.Period.TARDE
const NIGHT := CalendarState.Period.NOITE

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_beats: Variant = null
var _previous_peer: MultiplayerPeer
var _player: PlayerData


func before_test() -> void:
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	var no_beats: Array[StoryBeatData] = []
	StoryDirector.beats_override = no_beats
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_player.inventory.add_item(ContentDB.item(&"tocha"))
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)


func after_test() -> void:
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats
	SaveManager.pending_load_data = null


func _map(scene: PackedScene, period: int, arrival: StringName = TravelArrival.SCHOOL_DOCK) -> Node2D:
	_player.calendar.period = period
	GameState.player = _player
	GameState.travel_arrival = arrival
	var map: Node2D = auto_free(scene.instantiate())
	map.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(map)
	return map


func _light(map: Node) -> MapLight:
	return map.find_children("*", "Node2D", false, false).filter(func(node: Node) -> bool: return node is MapLight)[0]


func _glow(map: Node) -> LitPointLight2D:
	var found: Array = map.player.get_children().filter(func(node: Node) -> bool: return node is LitPointLight2D)
	return null if found.is_empty() else found[0]


func _lit(map: Node) -> bool:
	return _glow(map) != null and _glow(map).enabled


func _expect_period(map: Node, period: int) -> void:
	var wanted := MapLight.profile(period)
	assert_that(_light(map).color).is_equal(wanted["ambient"])
	assert_that(map.player.self_modulate).is_equal(wanted["sprite"])
	assert_bool(_lit(map)).is_equal(float(wanted["light_energy"]) > 0.0)
	if _lit(map):
		assert_float(_glow(map).energy).is_equal_approx(wanted["light_energy"], 0.001)
		assert_float(_glow(map).range).is_equal_approx(wanted["light_range"], 0.001)
	var art: Texture2D = map.player.lantern_art(ArtLibrary.IDLE)
	assert_object(art).is_same(ArtLibrary.lantern(wanted["lantern"], ArtLibrary.IDLE))


func test_each_period_has_its_look() -> void:
	var morning := MapLight.profile(MORNING)
	var evening := MapLight.profile(EVENING)
	var night := MapLight.profile(NIGHT)
	## Manhã: os desenhos como foram pintados e o aluno sem luz, lanterna apagada.
	assert_that(morning["ambient"]).is_equal(Color.WHITE)
	assert_float(morning["light_energy"]).is_equal(0.0)
	assert_bool(morning["lantern"]).is_false()
	## Tarde: quente e um pouco mais escura, luz fraca.
	assert_float(evening["ambient"].r).is_greater(evening["ambient"].b)
	assert_float(evening["ambient"].get_luminance()).is_less(morning["ambient"].get_luminance())
	assert_float(evening["light_energy"]).is_greater(0.0).is_less(night["light_energy"])
	assert_bool(evening["lantern"]).is_true()
	## Noite: azulada, escura mas não preta, com a luz forte e larga.
	assert_float(night["ambient"].b).is_greater(night["ambient"].r)
	assert_float(night["ambient"].get_luminance()).is_greater(0.2).is_less(evening["ambient"].get_luminance())
	assert_float(night["light_range"]).is_greater(evening["light_range"])
	assert_bool(night["lantern"]).is_true()


func test_a_map_can_adjust_one_value() -> void:
	var changed := MapLight.profile(NIGHT, {NIGHT: {"light_range": 90.0}})
	assert_float(changed["light_range"]).is_equal(90.0)
	assert_that(changed["ambient"]).is_equal(MapLight.profile(NIGHT)["ambient"])
	assert_float(MapLight.profile(NIGHT)["light_range"]).is_not_equal(90.0)


func test_every_map_opens_in_the_period_of_the_save() -> void:
	for scene: PackedScene in [HubScene, RegionScene, MainScene]:
		for period: int in [MORNING, EVENING, NIGHT]:
			var map := _map(scene, period)
			_expect_period(map, period)
			map.free()


func test_loading_a_night_save_opens_at_night() -> void:
	var loaded := SaveGameData.new()
	loaded.player_data = _player
	_player.calendar.period = NIGHT
	GameState.player = null
	SaveManager.pending_load_data = loaded
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	_expect_period(hub, NIGHT)


func test_the_period_turn_is_gradual() -> void:
	var map := _map(HubScene, MORNING)
	var light := _light(map)
	light.set_process(false)
	Calendar.advance_period(_player)
	var morning := MapLight.profile(MORNING)
	var evening := MapLight.profile(EVENING)
	assert_that(light.color).is_equal(morning["ambient"])
	light.advance(MapLight.DURATION / 2.0)
	assert_that(light.color).is_equal((morning["ambient"] as Color).lerp(evening["ambient"], 0.5))
	assert_float(_glow(map).energy).is_equal_approx(float(evening["light_energy"]) / 2.0, 0.001)
	light.advance(MapLight.DURATION)
	_expect_period(map, EVENING)
	assert_float(MapLight.DURATION).is_equal(1.5)


func test_after_a_fight_the_map_shows_the_right_light() -> void:
	var map := _map(HubScene, EVENING)
	var light := _light(map)
	light.set_process(false)
	map._enter_combat()
	assert_bool(_lit(map)).is_false()
	## O período vira durante a luta: o mapa não escreve ambiente por cima do do
	## combate (só a propriedade `color` publica nos globais).
	var before := light.color
	Calendar.advance_period(_player)
	light.advance(MapLight.DURATION)
	assert_that(light.color).is_equal(before)
	assert_bool(_lit(map)).is_false()
	map._exit_combat()
	_expect_period(map, NIGHT)


func test_the_shine_is_off_on_the_maps_and_back_in_the_fight() -> void:
	var map := _map(HubScene, NIGHT)
	var material := LitReceiver.shared_material()
	assert_that(material.get_shader_parameter(&"specular_strength")).is_equal(0.0)
	map._enter_combat()
	assert_that(material.get_shader_parameter(&"specular_strength")).is_null()
	map._exit_combat()
	assert_that(material.get_shader_parameter(&"specular_strength")).is_equal(0.0)
	map.free()
	assert_that(material.get_shader_parameter(&"specular_strength")).is_null()


func test_without_the_item_there_is_no_lantern_nor_light() -> void:
	_player.inventory.key_items.clear()
	var map := _map(HubScene, NIGHT)
	assert_object(_glow(map)).is_null()
	assert_object(map.player.lantern_art(ArtLibrary.WALK)).is_null()
	## Ganhar o item com o mapa aberto acende na hora.
	_player.inventory.add_item(ContentDB.item(&"tocha"))
	GameEvents.inventory_changed.emit()
	assert_bool(_lit(map)).is_true()
	assert_object(map.player.lantern_art(ArtLibrary.WALK)).is_not_null()


func test_the_light_leaves_from_the_lantern() -> void:
	var map := _map(HubScene, NIGHT)
	var glass := PlayerScript.LANTERN_GLASS
	## De frente olhando para a direita, do lado esquerdo; de costas ou
	## espelhado, do outro.
	for case: Array in [[Vector2(1, 1), glass.x], [Vector2(-1, 1), -glass.x], [Vector2(1, -1), -glass.x], [Vector2(-1, -1), glass.x]]:
		map.player.facing = case[0]
		map.player._place_light()
		assert_that(_glow(map).position).is_equal(Vector2(case[1], glass.y))


func test_the_lantern_art_covers_every_state_and_never_leaves_the_frame() -> void:
	for lit: bool in [true, false]:
		for state: StringName in ArtLibrary.STATES:
			var texture := ArtLibrary.lantern(lit, state)
			var frames := 2 if state == ArtLibrary.IDLE else 4
			assert_that(Vector2i(texture.get_size())).is_equal(Vector2i(16 * frames, 32))
			var image := texture.get_image()
			for row in 2:
				for frame in frames:
					var used := image.get_region(Rect2i(frame * 16, row * 16, 16, 16)).get_used_rect()
					assert_bool(used.size.x >= 5 and used.size.y >= 7).override_failure_message(
							"lanterna cortada: %s linha %d quadro %d" % [state, row, frame]).is_true()
	## Acesa e apagada se distinguem.
	assert_bool(ArtLibrary.lantern(true).get_image().get_data() == ArtLibrary.lantern(false).get_image().get_data()).is_false()


func test_the_item_is_now_a_lantern() -> void:
	var item := ContentDB.item(&"tocha")
	assert_str(item.item_name).is_equal("Lanterna")
	assert_str(item.description).not_contains("tocha")


func test_names_and_balloons_are_outside_the_map_light() -> void:
	var map := _map(HubScene, NIGHT)
	var places: Array = map.get_children().filter(func(node: Node) -> bool: return node is SchoolPlace)
	assert_int(places.size()).is_greater(5)
	for place: Node in places:
		var overlays: Array = place.get_children().filter(func(node: Node) -> bool:
			return node is Node2D and node.get_script() == preload("res://scenes/common/map_overlay.gd"))
		assert_int(overlays.size()).is_equal(1)
		assert_object((overlays[0] as CanvasItem).material).is_null()
		assert_bool((overlays[0] as CanvasItem).use_parent_material).is_false()
