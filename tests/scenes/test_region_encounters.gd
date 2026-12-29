extends GdUnitTestSuite
## Encontros escondidos no mato da região (Story 5.2): folga, passo, guardas,
## fim de luta e desmaio. A chance vai a 1 para o passo decidir sozinho.

const RegionScene := preload("res://scenes/region/region.tscn")
const MapData := preload("res://resources/region/region_map_data.gd")
const CombatScript := preload("res://scenes/combat/combat.gd")
const MAP_PATH := "res://data/regions/region_1/litoral.tres"
const HUB_SCENE := "res://scenes/school/school_hub.tscn"
const StubCombat := preload("res://tests/fixtures/scenes/stub_combat.gd")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _previous := {}
var _player: PlayerData
var _calls: Array = []
## Duas células de mato vizinhas: andar é ir de uma à outra.
var _bush: Array[Vector2i] = []
var _next := 0


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	var config := BalanceConfig.current()
	for key: String in ["encounter_chance_per_cell", "encounter_grace_cells", "mixed_group_chance", "litter_chance"]:
		_previous[key] = config.get(key)
	config.encounter_chance_per_cell = 1.0
	config.encounter_grace_cells = 0
	## Sem grupo misto: entre rivais, um vira ajudante e pode vencer o outro antes
	## do 1º turno do jogador, e a luta acaba na própria abertura (Story 10.9).
	config.mixed_group_chance = 0.0
	_calls = []
	_next = 0
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	## Resistente: numa luta de verdade o inimigo pode agir primeiro e vencer na
	## hora, e o teste que só quer ver a luta começar dependeria da sorte.
	var vida: Stat = _player.inventory.tamed_creatures[0].vida
	vida.max_value = 9999
	vida.current_value = 9999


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
	_bush = _neighbor_bushes(region.map)
	return region


func _neighbor_bushes(map: MapData) -> Array[Vector2i]:
	for cell in map.cells_of(MapData.BUSH):
		if map.tile_at(cell + Vector2i.RIGHT) == MapData.BUSH:
			return [cell, cell + Vector2i.RIGHT]
	return []


func _put(region: Node2D, at: Vector2) -> void:
	region.player.position = at
	region._process(0.016)


func _world(cell: Vector2i) -> Vector2:
	return IsoGrid.to_world(cell.x, cell.y)


## Um passo para uma célula de mato diferente da atual.
func _step(region: Node2D) -> void:
	_put(region, _world(_bush[_next % 2]))
	_next += 1


func _combat(region: Node2D) -> CanvasLayer:
	return region.get_node_or_null("Combat")


func _enemies(region: Node2D) -> Array:
	return _combat(region).state.units.filter(func(u: CombatUnit) -> bool: return u.team == CombatState.TEAM_ENEMY)


func _end_fight(region: Node2D, outcome: int) -> void:
	var combat := _combat(region)
	combat.outcome = outcome
	region._on_combat_finished(outcome == CombatScript.Outcome.VITORIA, combat, null)
	combat.name = "Old"


func _dialog_texts() -> Array:
	return get_tree().get_nodes_in_group(OverworldUi.OVERWORLD_DIALOG_GROUP) \
			.filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()) \
			.map(func(n: Node) -> String: return n._label.text)


func test_the_region_has_no_visible_monster_nor_spawn_timer() -> void:
	var region := _region()
	assert_array(region.wild_monsters).is_empty()
	assert_object(region.wild_spawn_timer).is_null()
	for child in region.get_children():
		assert_bool(String(child.name).begins_with("WildMonster")).is_false()


func test_a_step_in_the_bush_starts_the_fight_with_a_species_of_the_period() -> void:
	var region := _region()
	_player.calendar.period = CalendarState.Period.NOITE
	_step(region)
	assert_bool(region.in_combat).is_true()
	var options: Array[StringName] = region.map.ecosystem.species_for(CalendarState.Period.NOITE)
	for enemy: CombatUnit in _enemies(region):
		assert_bool(options.has(enemy.creature.species_id)).is_true()


func test_the_mixed_group_of_a_hidden_encounter_stays_in_the_period() -> void:
	BalanceConfig.current().mixed_group_chance = 1.0
	BalanceConfig.current().litter_chance = 0.0
	var region := _region()
	_player.calendar.period = CalendarState.Period.TARDE
	_step(region)
	var options: Array[StringName] = region.map.ecosystem.species_for(CalendarState.Period.TARDE)
	## As espécies da tarde são rivais entre si (Story 5.4): antes do 1º turno uma
	## delas pode virar ajudante, e o grupo sorteado continua sendo os dois.
	var group: Array = _combat(region).state.units.filter(
			func(u: CombatUnit) -> bool: return u.team == CombatState.TEAM_ENEMY or u.is_helper)
	assert_int(group.size()).is_greater(1)
	for unit: CombatUnit in group:
		assert_bool(options.has(unit.creature.species_id)).is_true()


func test_the_grace_counts_bush_cells_on_arrival() -> void:
	BalanceConfig.current().encounter_grace_cells = 4
	var region := _region()
	for i in 4:
		_step(region)
		assert_bool(region.in_combat).override_failure_message(str(i)).is_false()
	_step(region)
	assert_bool(region.in_combat).is_true()


func test_standing_still_or_trembling_inside_the_cell_never_starts() -> void:
	BalanceConfig.current().encounter_grace_cells = 1
	var region := _region()
	_step(region)
	var at: Vector2 = region.player.position
	for i in 30:
		_put(region, at + Vector2(3 if i % 2 == 0 else -3, 0))
	assert_bool(region.in_combat).is_false()


func test_going_back_and_forth_counts_as_steps() -> void:
	BalanceConfig.current().encounter_grace_cells = 2
	var region := _region()
	_step(region)
	_step(region)
	assert_bool(region.in_combat).is_false()
	_step(region)
	assert_bool(region.in_combat).is_true()


func test_outside_the_bush_there_is_no_encounter() -> void:
	var region := _region()
	for cell: Vector2i in [Vector2i(15, 24), Vector2i(13, 15), Vector2i(16, 16), Vector2i(5, 23)]:
		assert_str(region.map.tile_at(cell)).is_not_equal(MapData.BUSH)
		_put(region, _world(cell))
	assert_bool(region.in_combat).is_false()


func test_chance_zero_walks_in_peace() -> void:
	BalanceConfig.current().encounter_chance_per_cell = 0.0
	var region := _region()
	for i in 30:
		_step(region)
	assert_bool(region.in_combat).is_false()


func test_a_revealed_region_still_has_encounters() -> void:
	_player.revealed_areas.append(&"litoral")
	var region := _region()
	_step(region)
	assert_bool(region.in_combat).is_true()


func test_no_encounter_with_a_conversation_open() -> void:
	var region := _region()
	region._on_villager_open_requested(&"bridge")
	_step(region)
	assert_bool(region.in_combat).is_false()
	OverworldUi.cancel_dialogs(get_tree())
	_step(region)
	assert_bool(region.in_combat).is_true()


func test_no_encounter_with_the_notebook_open() -> void:
	var region := _region()
	region.notebook_ui.open()
	_step(region)
	assert_bool(region.in_combat).is_false()
	region.notebook_ui.close()
	_step(region)
	assert_bool(region.in_combat).is_true()


func test_no_encounter_with_the_bag_open() -> void:
	var region := _region()
	region.bag_ui.open()
	_step(region)
	assert_bool(region.in_combat).is_false()
	region.bag_ui.close()
	_step(region)
	assert_bool(region.in_combat).is_true()


func test_no_encounter_with_another_blocking_screen() -> void:
	var region := _region()
	var screen: Node = auto_free(Node.new())
	add_child(screen)
	screen.add_to_group(&"blocks_player_movement")
	_step(region)
	assert_bool(region.in_combat).is_false()
	screen.remove_from_group(&"blocks_player_movement")
	_step(region)
	assert_bool(region.in_combat).is_true()


func test_no_encounter_while_traveling() -> void:
	var region := _region()
	region._on_return_dialog_chosen(0)
	_step(region)
	assert_bool(region.in_combat).is_false()


func test_no_second_fight_during_a_fight() -> void:
	var region := _region()
	_step(region)
	var first := _combat(region)
	_step(region)
	_step(region)
	assert_object(_combat(region)).is_same(first)
	assert_int(region.get_children().filter(func(n: Node) -> bool: return n is CombatScript).size()).is_equal(1)


func test_no_encounter_with_the_week_banner_on_screen() -> void:
	var region := _region()
	region._overworld_ui._on_game_events_week_started(2)
	_step(region)
	assert_bool(region.in_combat).is_false()
	region._overworld_ui._week_banner.free()
	_step(region)
	assert_bool(region.in_combat).is_true()


func test_a_team_without_strength_is_warned_once_per_visit() -> void:
	_player.inventory.tamed_creatures[0].vida.current_value = 0
	var region := _region()
	_step(region)
	assert_bool(region.in_combat).is_false()
	assert_array(_dialog_texts()).is_equal(["Meus monstros estão sem forças. Só o dormitório da escola cura."])
	OverworldUi.cancel_dialogs(get_tree())
	_step(region)
	assert_bool(region.in_combat).is_false()
	assert_array(_dialog_texts()).is_empty()


func test_after_a_victory_the_grace_restarts_and_the_cell_counts_as_stepped() -> void:
	var region := _region()
	_step(region)
	BalanceConfig.current().encounter_grace_cells = 2
	_end_fight(region, CombatScript.Outcome.VITORIA)
	assert_bool(region.in_combat).is_false()
	assert_array(_calls).is_empty()
	region._process(0.016)
	_step(region)
	_step(region)
	assert_bool(region.in_combat).is_false()
	_step(region)
	assert_bool(region.in_combat).is_true()


func test_fleeing_does_not_faint_and_gives_the_grace() -> void:
	var region := _region()
	_step(region)
	BalanceConfig.current().encounter_grace_cells = 4
	_end_fight(region, CombatScript.Outcome.FUGA)
	assert_array(_calls).is_empty()
	_step(region)
	assert_bool(region.in_combat).is_false()


func test_losing_a_hidden_encounter_faints() -> void:
	var region := _region()
	_step(region)
	_end_fight(region, CombatScript.Outcome.DERROTA)
	assert_array(_calls).is_equal([["TRAVEL.WAKING", HUB_SCENE]])
	assert_bool(GameState.travel_arrival == TravelArrival.SCHOOL_DORM).is_true()


func test_the_debug_fight_still_works_and_losing_it_does_not_faint() -> void:
	var region := _region()
	region.combat_scene = _stub_combat()
	region._start_debug_combat()
	assert_bool(region.in_combat).is_true()
	var combat: CanvasLayer = region.get_children().filter(func(n: Node) -> bool: return n is CombatScript)[0]
	combat.outcome = CombatScript.Outcome.DERROTA
	region._on_combat_finished(false, combat, null)
	assert_bool(region.in_combat).is_false()
	assert_array(_calls).is_empty()


## Story 5.4: só o encontro com selvagens aceita ajudante; a luta de debug não.
func test_only_the_wild_encounter_accepts_a_helper() -> void:
	var region := _region()
	region.combat_scene = _stub_combat()
	_step(region)
	assert_bool(_combat(region).wild_fight).is_true()
	_end_fight(region, CombatScript.Outcome.FUGA)
	region._start_debug_combat()
	var debug: CanvasLayer = region.get_children().filter(func(n: Node) -> bool: return n is CombatScript and n.name != "Old")[0]
	assert_bool(debug.wild_fight).is_false()


## Cena de luta de teste: parada, ou que acaba na hora com `outcome`.
func _stub_combat(outcome: int = -1) -> PackedScene:
	var combat: CanvasLayer = auto_free(StubCombat.new())
	combat.instant_outcome = outcome
	var scene := PackedScene.new()
	scene.pack(combat)
	return scene


func test_a_defeat_inside_the_start_of_the_fight_still_faints() -> void:
	var region := _region()
	region.combat_scene = _stub_combat(CombatScript.Outcome.DERROTA)
	_step(region)
	assert_bool(region.in_combat).is_false()
	assert_array(_calls).has_size(1)


func test_an_instant_debug_defeat_does_not_faint() -> void:
	var region := _region()
	region.combat_scene = _stub_combat(CombatScript.Outcome.DERROTA)
	region._start_debug_combat()
	assert_bool(region.in_combat).is_false()
	assert_array(_calls).is_empty()
