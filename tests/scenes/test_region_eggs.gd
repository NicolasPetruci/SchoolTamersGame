extends GdUnitTestSuite
## Ninhos, sexo e drop na região e no combate de verdade (Story 5.3). Textos em
## pt-BR fixos.

const RegionScene := preload("res://scenes/region/region.tscn")
const MapData := preload("res://resources/region/region_map_data.gd")
const NestScript := preload("res://scenes/region/region_nest.gd")
const CombatScript := preload("res://scenes/combat/combat.gd")
const MAP_PATH := "res://data/regions/region_1/litoral.tres"
const NEST := &"litoral_ninho_1"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _previous := {}
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	var config := BalanceConfig.current()
	for key: String in ["encounter_chance_per_cell", "encounter_grace_cells", "mixed_group_chance", "litter_chance", "wild_female_chance"]:
		_previous[key] = config.get(key)
	config.encounter_chance_per_cell = 1.0
	config.encounter_grace_cells = 0
	config.mixed_group_chance = 0.0
	config.litter_chance = 0.0
	config.wild_female_chance = 1.0
	_player = PlayerData.new()
	var wolf := CreatureFactory.from_species(&"lobo_negro_do_mar")
	## Vida de sobra: um crítico do selvagem na abertura não pode acabar a luta
	## antes de o teste agir.
	wolf.vida.max_value = 999
	wolf.vida.current_value = 999
	_player.inventory.tamed_creatures.append(wolf)


func after_test() -> void:
	for key: String in _previous:
		BalanceConfig.current().set(key, _previous[key])
	OverworldUi.cancel_dialogs(get_tree())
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
	region.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(region)
	return region


func _map() -> MapData:
	return load(MAP_PATH)


func _nest(region: Node2D, id: StringName = NEST) -> Node2D:
	for child in region.get_children():
		if child is NestScript and child.place_id == id:
			return child
	return null


func _dialog_texts() -> Array:
	return get_tree().get_nodes_in_group(OverworldUi.OVERWORLD_DIALOG_GROUP) \
			.filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()) \
			.map(func(n: Node) -> String: return n._label.text)


func _world(cell: Vector2i) -> Vector2:
	return IsoGrid.to_world(cell.x, cell.y)


## Tira as rivalidades das espécies (os .tres ficam em cache) e devolve o que tirou.
func _take_rivals() -> Dictionary:
	var taken := {}
	for file in DirAccess.get_files_at("res://data/species/litoral"):
		var species := ContentDB.species(StringName(file.get_basename()))
		if species != null:
			taken[species] = species.rivals.duplicate()
			species.rivals.clear()
	return taken


func _give_back_rivals(taken: Dictionary) -> void:
	for species: CreatureData in taken:
		species.rivals.assign(taken[species])


## Começa o encontro escondido pisando em duas células de mato vizinhas.
func _encounter(region: Node2D) -> CanvasLayer:
	for cell in region.map.cells_of(MapData.BUSH):
		if region.map.tile_at(cell + Vector2i.RIGHT) == MapData.BUSH:
			for at: Vector2i in [cell, cell + Vector2i.RIGHT]:
				if not region.in_combat:
					region.player.position = _world(at)
					region._process(0.016)
			break
	var combat: CanvasLayer = region.get_node("Combat")
	combat.egg_roll_seconds = 0.01
	return combat


func _enemies(combat: CanvasLayer) -> Array:
	return combat.state.units.filter(func(u: CombatUnit) -> bool: return u.team == CombatState.TEAM_ENEMY)


func _kill_enemies(combat: CanvasLayer) -> void:
	for u: CombatUnit in _enemies(combat):
		u.creature.vida.current_value = 0


func _screen_texts(node: Node, out: Array[String]) -> Array[String]:
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		if child is Label or child is Button:
			out.append(child.text)
			out.append(child.tooltip_text)
		_screen_texts(child, out)
	return out


func _assert_no_sex_words(texts: Array) -> void:
	var regex := RegEx.create_from_string("(?i)\\b(f[eê]mea|macho|female|male|sexo)s?\\b")
	for text: String in texts:
		assert_object(regex.search(text)).override_failure_message(text).is_null()


# --- Ninhos ---

func test_the_four_nests_are_reachable_on_foot_and_away_from_people() -> void:
	var map := _map()
	assert_array(map.nests.keys()).contains_exactly_in_any_order([&"litoral_ninho_1", &"litoral_ninho_2", &"litoral_ninho_3", &"litoral_ninho_4"])
	var cells: Array = map.nests.values()
	## As pedras, árvores e casas não são andáveis; os moradores e os ninhos
	## também ocupam a célula.
	var blocked := {}
	for cell: Vector2i in map.places.values() + cells:
		blocked[cell] = true
	blocked.erase(map.arrival_cell)
	var reached := {map.arrival_cell: true}
	var queue: Array[Vector2i] = [map.arrival_cell]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_front()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + step
			if not reached.has(next) and map.is_walkable(next) and not blocked.has(next):
				reached[next] = true
				queue.append(next)
	for cell: Vector2i in cells:
		assert_bool(map.is_walkable(cell)).override_failure_message(str(cell)).is_true()
		assert_bool([Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(
				func(s: Vector2i) -> bool: return reached.has(cell + s))).override_failure_message(str(cell)).is_true()
		for other: Vector2i in map.places.values():
			assert_float(Vector2(cell - other).length()).is_greater(6.0)
		for other: Vector2i in cells:
			if other != cell:
				assert_float(Vector2(cell - other).length()).is_greater(10.0)
	## Nenhum ninho fecha o caminho até alguém.
	for place: Vector2i in map.places.values():
		if place == map.places[&"bridge"]:
			continue
		assert_bool([Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(
				func(s: Vector2i) -> bool: return reached.has(place + s))).override_failure_message(str(place)).is_true()


func test_opening_and_reopening_a_nest() -> void:
	var region := _region()
	var nest := _nest(region)
	assert_bool(nest.full).is_true()
	assert_str(nest.place_name()).is_equal("")
	region._on_nest_open_requested(nest)
	assert_int(_player.hatchery.eggs.size()).is_equal(1)
	var species: String = ContentDB.species(_player.hatchery.eggs[0].species_id).species
	assert_array(_dialog_texts()).is_equal(["Você pegou um ovo de %s. Ele foi registrado na incubadora da escola." % species])
	assert_bool(nest.full).is_false()
	OverworldUi.cancel_dialogs(get_tree())
	region._on_nest_open_requested(nest)
	assert_array(_dialog_texts()).is_equal(["O ninho está vazio. Volte em 7 dias: leve só o que ele pode dar."])
	OverworldUi.cancel_dialogs(get_tree())
	_player.calendar.day += 6
	region._on_nest_open_requested(nest)
	assert_array(_dialog_texts()).is_equal(["O ninho está vazio. Volte em 1 dia: leve só o que ele pode dar."])
	assert_int(_player.hatchery.eggs.size()).is_equal(1)


func test_a_taken_nest_comes_back_empty_and_a_day_refills_it() -> void:
	_player.nests_taken[NEST] = 1
	var region := _region()
	assert_bool(_nest(region).full).is_false()
	assert_bool(_nest(region, &"litoral_ninho_2").full).is_true()
	_player.calendar.day = 8
	GameEvents.day_advanced.emit(8)
	assert_bool(_nest(region).full).is_true()


func test_interacting_with_a_nest_in_the_bush_does_not_start_a_fight() -> void:
	BalanceConfig.current().encounter_chance_per_cell = 0.0
	var region := _region()
	var nest := _nest(region)
	region.player.position = nest.position + Vector2(40, 0)
	region._process(0.016)
	BalanceConfig.current().encounter_chance_per_cell = 1.0
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	get_viewport().push_input(event)
	region._process(0.016)
	assert_int(_player.hatchery.eggs.size()).is_equal(1)
	assert_bool(region.in_combat).is_false()


# --- Sexo ---

func test_hidden_encounter_creatures_have_a_sex_and_the_drawing_shows_it() -> void:
	var region := _region()
	var combat := _encounter(region)
	var unit: CombatUnit = _enemies(combat)[0]
	assert_int(unit.creature.sex).is_equal(CreatureData.Sex.FEMALE)
	combat._refresh_grid_ui()
	var female: PackedVector2Array = combat.cell_markers[unit.grid_pos].polygon
	unit.creature.sex = CreatureData.Sex.MALE
	combat._refresh_grid_ui()
	var male: PackedVector2Array = combat.cell_markers[unit.grid_pos].polygon
	unit.creature.sex = CreatureData.Sex.NONE
	combat._refresh_grid_ui()
	var plain: PackedVector2Array = combat.cell_markers[unit.grid_pos].polygon
	assert_array(female).is_not_equal(male)
	assert_array(plain).is_equal(combat._marker_shape_points("square"))
	assert_array(female).is_not_equal(plain)
	assert_array(male).is_not_equal(plain)
	## Polígonos simples: o Polygon2D consegue triangular.
	for shape: String in ["crest", "tail"]:
		assert_array(Geometry2D.triangulate_polygon(combat._marker_shape_points(shape))).is_not_empty()


func test_player_and_debug_creatures_have_no_sex() -> void:
	var region := _region()
	region._start_debug_combat()
	var combat: CanvasLayer = region.get_children().filter(func(n: Node) -> bool: return n is CombatScript)[0]
	for u: CombatUnit in combat.state.units:
		assert_int(u.creature.sex).is_equal(CreatureData.Sex.NONE)


# --- Drop ---

func test_victory_rolls_each_female_and_grants_the_egg_once() -> void:
	BalanceConfig.current().litter_chance = 1.0
	var previous_die: int = BalanceConfig.current().litter_die
	BalanceConfig.current().litter_die = 1
	BalanceConfig.current().mixed_group_chance = 1.0
	var region := _region()
	## A rivalidade (Story 5.4) passa um dos dois para o lado do jogador antes do
	## primeiro turno, conforme o sorteio do misto: aqui os dois têm de ficar.
	var rivals := _take_rivals()
	var combat := _encounter(region)
	_give_back_rivals(rivals)
	BalanceConfig.current().litter_die = previous_die
	var enemies := _enemies(combat)
	assert_int(enemies.size()).is_greater(1)
	for u: CombatUnit in enemies:
		u.creature.egg_drop_chance = 100
	var rolls: Array = []
	combat.events.roll_made.connect(func(r: Dictionary) -> void:
		if r.kind == &"egg_drop":
			rolls.append(r))
	var finished: Array = []
	combat.finished.connect(func(v: bool) -> void: finished.append(v))
	_kill_enemies(combat)
	assert_bool(combat._check_victory()).is_true()
	## A luta espera os popups; conferir o fim de novo não rola outra vez.
	assert_array(finished).is_empty()
	assert_bool(combat._check_victory()).is_true()
	assert_object(combat.get_node_or_null("VictoryBlocker")).is_not_null()
	var popup: DicePopup = combat._dice_popup
	var texts := _screen_texts(combat, [] as Array[String])
	_screen_texts(popup, texts)
	texts.append_array(popup.history)
	texts.append_array(combat.log_lines)
	await get_tree().create_timer(0.3).timeout
	## O XP de três pode subir de nível: o banner segura o fim.
	if is_instance_valid(combat) and combat.level_up_banner != null:
		combat.level_up_banner.close()
	assert_array(finished).is_equal([true])
	assert_int(rolls.size()).is_equal(enemies.size())
	for i in enemies.size():
		assert_object(rolls[i].actor).is_same(enemies[i])
	assert_array(_dialog_texts()).is_equal(["%d ovos ficaram para trás depois da luta. Eles foram registrados na incubadora da escola." % enemies.size()])
	assert_int(_player.hatchery.eggs.size()).is_equal(enemies.size())
	texts.append_array(_dialog_texts())
	_assert_no_sex_words(texts)


func test_a_failed_roll_gives_nothing_and_says_so() -> void:
	var region := _region()
	var combat := _encounter(region)
	_enemies(combat)[0].creature.egg_drop_chance = 1
	## Um seed em que o 1d100 não dá 1.
	Dice.set_seed(1)
	var popup: DicePopup = combat._dice_popup
	_kill_enemies(combat)
	combat._check_victory()
	assert_str(popup.history[0]).contains("1d100 = ").contains("(até 1) — nenhum ovo.")
	await get_tree().create_timer(0.2).timeout
	assert_array(_player.hatchery.eggs).is_empty()
	assert_array(_dialog_texts()).is_empty()


func test_a_single_egg_and_the_level_up_banner() -> void:
	var region := _region()
	var combat := _encounter(region)
	_enemies(combat)[0].creature.egg_drop_chance = 100
	var mine: CreatureData = _player.inventory.tamed_creatures[0]
	mine.current_xp = XpCurve.total_for_level(mine.level + 1) - 1
	_kill_enemies(combat)
	combat._check_victory()
	assert_object(combat.level_up_banner).is_null()
	await get_tree().create_timer(0.2).timeout
	assert_object(combat.level_up_banner).is_not_null()
	combat.level_up_banner.close()
	combat.level_up_banner.close()
	assert_int(_player.hatchery.eggs.size()).is_equal(1)
	assert_array(_dialog_texts()).is_equal(["Um ovo ficou para trás depois da luta. Ele foi registrado na incubadora da escola."])


func test_males_flee_and_defeat_roll_nothing() -> void:
	BalanceConfig.current().wild_female_chance = 0.0
	var region := _region()
	var combat := _encounter(region)
	_enemies(combat)[0].creature.egg_drop_chance = 100
	var finished: Array = []
	combat.finished.connect(func(v: bool) -> void: finished.append(v))
	_kill_enemies(combat)
	combat._check_victory()
	assert_array(finished).is_equal([true])
	assert_array(_player.hatchery.eggs).is_empty()


func test_fleeing_and_losing_give_no_egg() -> void:
	for outcome: int in [CombatScript.Outcome.FUGA, CombatScript.Outcome.DERROTA]:
		var region := _region()
		var combat := _encounter(region)
		combat.outcome = outcome
		## Mesmo que algo tivesse sobrado na lista, só a vitória entrega.
		combat.egg_drops = [&"litoral_manha_1"] as Array[StringName]
		region._on_combat_finished(false, combat, null)
		assert_array(_player.hatchery.eggs).is_empty()
