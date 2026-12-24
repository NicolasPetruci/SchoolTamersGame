extends GdUnitTestSuite
## Story 8.3: o que passa pelo fio — saneamento do pedido do cliente, ida e
## volta do estado e das rolagens, times, vencedor e a arena por seed.

const Bridge := preload("res://systems/net/combat_net_bridge.gd")


func after_test() -> void:
	Dice.world.randomize()


func _creature(species: StringName = &"lobo_sombrio") -> CreatureData:
	return CreatureFactory.from_species(species)


func _unit(team: int, pos: Vector2i) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = _creature()
	u.team = team
	u.grid_pos = pos
	return u


## Arena 5x5 com um lutador de cada lado; a vez é de `current`.
func _state(current: int = 1) -> CombatState:
	var state := CombatState.new()
	state.grid_size = Vector2i(5, 5)
	for x in 5:
		for y in 5:
			state.valid_cells[Vector2i(x, y)] = true
	state.units.append(_unit(0, Vector2i(0, 0)))
	state.units.append(_unit(1, Vector2i(4, 4)))
	state.current_unit = state.units[current]
	return state


func test_valid_request_becomes_command_with_host_actor() -> void:
	var raw := {"type": "move", "cell": [3, 3], "actor": 0, "ai_reason": &"fuga", "lixo": 1}
	var command := Bridge.sanitize_command(raw, _state(), 1)
	assert_dict(command).is_equal(CombatController.command(&"move", 1, {"cell": Vector2i(3, 3)}))


func test_area_attack_keeps_only_the_index() -> void:
	var command := Bridge.sanitize_command({"type": "area_attack", "attack_index": 1, "cell": [1, 1]}, _state(), 1)
	assert_dict(command).is_equal(CombatController.command(&"area_attack", 1, {"attack_index": 1}))


func test_request_out_of_turn_is_refused() -> void:
	assert_dict(Bridge.sanitize_command({"type": "defend"}, _state(0), 1)).is_empty()
	assert_dict(Bridge.sanitize_command({"type": "defend"}, _state(1), 0)).is_empty()


func test_malformed_requests_are_refused() -> void:
	var bad: Array = [
		null, 7, "defend", ["defend"], {}, {"type": 3}, {"type": "pass"}, {"type": "use_item"}, {"type": "swap"},
		{"type": "move"}, {"type": "move", "cell": "1,1"}, {"type": "move", "cell": [1]}, {"type": "move", "cell": [1, 1, 1]},
		{"type": "move", "cell": [1.0, 1]}, {"type": "move", "cell": [-1, 0]}, {"type": "move", "cell": [5, 0]},
		{"type": "move", "cell": [999999999999, 0]}, {"type": "basic_attack"},
		{"type": "technique", "cell": [0, 0]}, {"type": "technique", "cell": [0, 0], "attack_index": 99},
		{"type": "technique", "cell": [0, 0], "attack_index": -1}, {"type": "technique", "cell": [0, 0], "attack_index": "0"},
		{"type": "area_attack"},
		## Técnica em si mesmo.
		{"type": "technique", "cell": [4, 4], "attack_index": 0},
	]
	var state := _state()
	for raw: Variant in bad:
		assert_dict(Bridge.sanitize_command(raw, state, 1)).override_failure_message("aceitou %s" % [raw]).is_empty()


func test_state_round_trip() -> void:
	var host := _state()
	var client := _state(0)
	var unit := host.units[0]
	unit.grid_pos = Vector2i(2, 1)
	unit.creature.vida.current_value = 3
	unit.creature.vigor.current_value = 1
	unit.creature.energia.mana.current_value = 0
	unit.is_defending = true
	unit.has_fled = false
	unit.add_guard(0, 2, 3)
	unit.active_negative_effect = {"kind": 1, "turns_left": 2, "magnitude": 4, "source": host.units[1]}
	host.terrain_obstacles[Vector2i(1, 1)] = "arvore_caida"
	host.trees[Vector2i(1, 1)] = {"hp": 0, "max_hp": 8, "fallen": true}
	host.movement_used_this_turn = 2
	host.turn_start_pos = Vector2i(4, 4)
	host.round_number = 3
	var log: Array[String] = ["a", "b"]
	var snapshot := Bridge.serialize_state(host, log, true, -1)

	Bridge.apply_state(client, snapshot)

	assert_dict(Bridge.serialize_state(client, log, true, -1)).is_equal(snapshot)
	assert_object(client.current_unit).is_same(client.units[1])
	assert_int(client.units[0].effective_movement()).is_equal(unit.effective_movement())


func test_snapshot_has_only_primitives_and_no_dice_seed() -> void:
	Dice.begin_combat(987654321)
	var state := _state()
	var log: Array[String] = []
	var snapshot := Bridge.serialize_state(state, log, true, -1)
	var text := var_to_str(snapshot)
	assert_str(text).not_contains("Object")
	assert_str(text).not_contains("Resource")
	assert_str(text).not_contains("987654321")
	assert_str(var_to_str(Bridge.pack_team([_creature()]))).not_contains("987654321")


func test_roll_round_trip_uses_unit_indices() -> void:
	var state := _state()
	var roll := {"kind": &"attack", "actor": state.units[1], "target": state.units[0], "natural": 12, "terms": [], "total": 12,
			"against": {"label": &"defense", "actor": state.units[0], "natural": 3, "terms": [], "total": 3}, "outcome": &"hit"}
	var data := Bridge.pack_roll(roll, state)
	assert_str(var_to_str(data)).not_contains("Object")
	assert_dict(Bridge.unpack_roll(data, state)).is_equal(roll)
	var initiative := {"kind": &"initiative", "actor": state.units[0], "target": null, "against": {}}
	assert_object(Bridge.unpack_roll(Bridge.pack_roll(initiative, state), state).target).is_null()


func test_team_arrives_full_and_broken_team_is_refused() -> void:
	var creature := _creature()
	creature.vida.current_value = 1
	creature.creature_name = "x".repeat(200)
	var team := Bridge.read_team(Bridge.pack_team([creature]))
	assert_int(team.size()).is_equal(1)
	assert_int(team[0].vida.current_value).is_equal(team[0].vida.max_value)
	assert_int(team[0].creature_name.length()).is_equal(Bridge.MAX_NAME_LENGTH)
	assert_int(creature.vida.current_value).is_equal(1)
	var good: Dictionary = Bridge.pack_team([_creature()])[0]
	for raw: Variant in [null, "time", [], [7], [{}], [good, {"species_id": "nao_existe"}], [good, good, good, good]]:
		assert_array(Bridge.read_team(raw)).is_empty()


func test_winner_flee_counts_as_defeat() -> void:
	var state := _state()
	assert_int(Bridge.winner_side(state)).is_equal(-1)
	state.units[1].has_fled = true
	assert_int(Bridge.winner_side(state)).is_equal(0)
	state.units[1].has_fled = false
	state.units[0].creature.vida.current_value = 0
	assert_int(Bridge.winner_side(state)).is_equal(1)
	## Os dois caem na mesma ação: vence quem agiu.
	state.units[1].creature.vida.current_value = 0
	assert_int(Bridge.winner_side(state)).is_equal(1)


func test_arena_is_the_same_by_seed_and_keeps_the_fight_rng() -> void:
	Dice.begin_combat(42)
	var saved := Dice.save_state()
	var expected: Array = [Dice.roll(1000), Dice.roll(1000), Dice.roll(1000)]
	Dice.restore_state(saved)
	var first := CombatState.new()
	CombatArena.generate_seeded(first, 1234)
	assert_array([Dice.roll(1000), Dice.roll(1000), Dice.roll(1000)]).is_equal(expected)
	Dice.set_seed(999)
	var second := CombatState.new()
	CombatArena.generate_seeded(second, 1234)
	assert_object(second.grid_size).is_equal(first.grid_size)
	assert_dict(second.valid_cells).is_equal(first.valid_cells)
	assert_dict(second.terrain_heights).is_equal(first.terrain_heights)
	assert_dict(second.terrain_obstacles).is_equal(first.terrain_obstacles)
	assert_dict(second.trees).is_equal(first.trees)
