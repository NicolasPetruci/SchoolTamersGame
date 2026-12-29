extends GdUnitTestSuite
## A cena da região fechada (Story 5.7): sem encontro, ninho nem barraca, também
## quando o dia vira com o aluno lá, e a volta à escola continua funcionando.

const RegionScene := preload("res://scenes/region/region.tscn")
const MapData := preload("res://resources/region/region_map_data.gd")
const NestScript := preload("res://scenes/region/region_nest.gd")
const HUB_SCENE := "res://scenes/school/school_hub.tscn"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _previous := {}
var _player: PlayerData
var _calls: Array = []


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	var config := BalanceConfig.current()
	for key: String in ["encounter_chance_per_cell", "encounter_grace_cells", "mixed_group_chance"]:
		_previous[key] = config.get(key)
	config.encounter_chance_per_cell = 1.0
	config.encounter_grace_cells = 0
	## Sem grupo misto: rivais podem acabar a luta na abertura (Story 10.9).
	config.mixed_group_chance = 0.0
	_calls = []
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	## A barraca sem assunto de missão (Story 6.4) abre direto a loja.
	var errand := QuestState.new()
	errand.state = QuestState.State.COMPLETED
	_player.quests[&"barraca_recado"] = errand
	## Resistente: se uma luta começar por engano, ela não acaba sozinha.
	var vida: Stat = _player.inventory.tamed_creatures[0].vida
	vida.max_value = 9999
	vida.current_value = 9999
	_player.calendar.day = 113


func after_test() -> void:
	for key: String in _previous:
		BalanceConfig.current().set(key, _previous[key])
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


func _nests(region: Node2D) -> Array:
	return region.get_children().filter(func(n: Node) -> bool: return n is NestScript and not n.is_queued_for_deletion())


func _walk_in_the_bush(region: Node2D) -> void:
	for cell in region.map.cells_of(MapData.BUSH).slice(0, 4):
		region.player.position = IsoGrid.to_world(cell.x, cell.y)
		region._process(0.016)


func _dialog_texts() -> Array:
	return get_tree().get_nodes_in_group(OverworldUi.OVERWORLD_DIALOG_GROUP) \
			.filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()) \
			.map(func(n: Node) -> String: return n._label.text)


func test_a_closed_region_has_no_encounter_nest_or_shop() -> void:
	var region := _region()
	assert_array(_nests(region)).is_empty()
	_walk_in_the_bush(region)
	assert_bool(region.in_combat).is_false()
	region._on_villager_open_requested(&"stall")
	assert_bool(region.shop_ui.is_open()).is_false()
	assert_array(_dialog_texts()).is_equal(["A barraca está fechada: a ilha já seguiu viagem."])


func test_the_last_day_is_still_open() -> void:
	_player.calendar.day = 112
	var region := _region()
	assert_int(_nests(region).size()).is_equal(4)
	_walk_in_the_bush(region)
	assert_bool(region.in_combat).is_true()


func test_closing_with_the_student_there_removes_nests_and_shop() -> void:
	_player.calendar.day = 112
	_player.calendar.period = CalendarState.Period.NOITE
	var region := _region()
	region._on_villager_open_requested(&"stall")
	assert_bool(region.shop_ui.is_open()).is_true()
	Calendar.advance_period(_player)
	assert_bool(region.shop_ui.is_open()).is_false()
	assert_array(_nests(region)).is_empty()
	_walk_in_the_bush(region)
	assert_bool(region.in_combat).is_false()


func test_returning_across_the_closing_works() -> void:
	_player.calendar.day = 112
	_player.calendar.period = CalendarState.Period.NOITE
	var region := _region()
	region._on_return_dialog_chosen(0)
	assert_array(_calls).is_equal([["TRAVEL.ARRIVING", HUB_SCENE]])
	assert_int(_player.calendar.day).is_equal(113)


func test_fainting_across_the_closing_works() -> void:
	_player.calendar.day = 112
	var region := _region()
	region._faint()
	assert_int(_calls.size()).is_equal(1)
	assert_int(_player.calendar.day).is_equal(113)
	assert_bool(GameState.travel_arrival == TravelArrival.SCHOOL_DORM).is_true()
