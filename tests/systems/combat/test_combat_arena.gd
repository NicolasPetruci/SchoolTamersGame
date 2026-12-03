extends GdUnitTestSuite
## CombatArena (Story 1.7, FR1/FR9): forma, conectividade, spawn, terreno e
## visão. Inclui o teste de seed da Story 1.2 (mesma arena com o mesmo seed),
## que antes chamava as funções da cena.


func _arena(combat_seed: int) -> CombatState:
	var state := CombatState.new()
	Dice.begin_combat(combat_seed)
	CombatArena.generate_shape(state)
	return state


func _generate(combat_seed: int) -> Dictionary:
	var state := _arena(combat_seed)
	var spawns: Array = CombatArena.spawn_positions(state, 0, 1) + CombatArena.spawn_positions(state, state.grid_size.x - 1, 2)
	CombatArena.generate_terrain(state, spawns)
	var cells: Array = state.valid_cells.keys()
	cells.sort()
	var obstacles: Array = state.terrain_obstacles.keys()
	obstacles.sort()
	var tree_hp := []
	for pos in obstacles:
		if state.trees.has(pos):
			tree_hp.append(state.trees[pos]["hp"])
	return {
		"grid": state.grid_size,
		"cells": cells,
		"spawns": spawns,
		"obstacles": obstacles.map(func(p): return [p, state.terrain_obstacles[p]]),
		"tree_hp": tree_hp,
		## A próxima rolagem mostra que a sequência inteira ficou alinhada.
		"next_roll": Dice.roll(1000),
	}


# --- seed ---

func test_same_seed_generates_same_arena_and_terrain() -> void:
	var first := _generate(2024)
	Dice.world.randf()  # rolagens do overworld no meio não mudam nada
	assert_dict(_generate(2024)).is_equal(first)


func test_different_seeds_change_the_arena() -> void:
	assert_dict(_generate(1)).is_not_equal(_generate(2))


# --- 100 arenas ---

func test_hundred_arenas_are_connected_and_within_limits() -> void:
	var balance := BalanceConfig.current()
	for s in range(1, 101):
		var state := _arena(s)
		assert_bool(CombatArena.is_arena_connected(state.valid_cells)).override_failure_message("seed %d desconectada" % s).is_true()
		assert_int(state.grid_size.x).is_between(balance.arena_min_width, balance.arena_max_width)
		assert_int(state.grid_size.y).is_between(balance.arena_min_height, balance.arena_max_height)
		assert_bool(state.valid_cells.is_empty()).is_false()


func test_corner_cut_goes_at_most_max_depth() -> void:
	# Cada canto, sozinho e na profundidade máxima, corta só as células a menos
	# de "depth" passos (distância de Manhattan) dele.
	var depth := BalanceConfig.current().arena_max_corner_cut
	assert_int(depth).is_equal(4)  # FR1: cantos de 0 a 4
	var size := Vector2i(20, 20)
	for corner in 4:
		var cuts := [0, 0, 0, 0]
		cuts[corner] = depth
		var origin: Vector2i = [Vector2i(0, 0), Vector2i(19, 0), Vector2i(0, 19), Vector2i(19, 19)][corner]
		for y in size.y:
			for x in size.x:
				var dist := absi(x - origin.x) + absi(y - origin.y)
				assert_bool(CombatArena.is_corner_cut(size, x, y, cuts[0], cuts[1], cuts[2], cuts[3])).is_equal(dist < depth)


func test_holes_never_exceed_the_ratio() -> void:
	var balance := BalanceConfig.current()
	var total_target := 0
	var total_holes := 0
	for s in range(1, 101):
		Dice.begin_combat(s)
		var state := CombatState.new()
		CombatArena.generate_shape(state)
		# Refaz a forma sem buracos com o mesmo seed para contar as células antes.
		Dice.begin_combat(s)
		var full := CombatState.new()
		full.grid_size = Vector2i(Dice.range_i(balance.arena_min_width, balance.arena_max_width), Dice.range_i(balance.arena_min_height, balance.arena_max_height))
		var cuts := [Dice.range_i(0, balance.arena_max_corner_cut), Dice.range_i(0, balance.arena_max_corner_cut), Dice.range_i(0, balance.arena_max_corner_cut), Dice.range_i(0, balance.arena_max_corner_cut)]
		var before := 0
		for y in full.grid_size.y:
			for x in full.grid_size.x:
				if not CombatArena.is_corner_cut(full.grid_size, x, y, cuts[0], cuts[1], cuts[2], cuts[3]):
					before += 1
		var holes := before - state.valid_cells.size()
		assert_int(holes).is_between(0, int(before * balance.arena_hole_ratio))
		total_target += int(before * balance.arena_hole_ratio)
		total_holes += holes
	# Limite de baixo: no conjunto, a geração chega perto da fração pedida (~14%).
	assert_float(float(total_holes) / total_target).is_greater(0.8)


func test_disconnected_cells_are_detected() -> void:
	var islands := {Vector2i(0, 0): true, Vector2i(1, 0): true, Vector2i(3, 0): true}
	assert_bool(CombatArena.is_arena_connected(islands)).is_false()
	islands[Vector2i(2, 0)] = true
	assert_bool(CombatArena.is_arena_connected(islands)).is_true()


func test_network_arena_is_plain_rectangle() -> void:
	var state := CombatState.new()
	CombatArena.default_rectangle(state)
	assert_object(state.grid_size).is_equal(Vector2i(8, 6))
	assert_int(state.valid_cells.size()).is_equal(48)


# --- spawn e terreno ---

func test_spawns_are_distinct_arena_cells() -> void:
	for s in range(1, 51):
		var state := _arena(s)
		var player := CombatArena.spawn_positions(state, 0, 1)
		var enemies := CombatArena.spawn_positions(state, state.grid_size.x - 1, 3)
		for pos in player + enemies:
			assert_bool(state.valid_cells.has(pos)).is_true()
		var unique := {}
		for pos in enemies:
			unique[pos] = true
		assert_int(unique.size()).is_equal(3)


func test_terrain_respects_spawns_arena_and_limits() -> void:
	var balance := BalanceConfig.current()
	for s in range(1, 51):
		var state := _arena(s)
		var spawns: Array = CombatArena.spawn_positions(state, 0, 1) + CombatArena.spawn_positions(state, state.grid_size.x - 1, 2)
		CombatArena.generate_terrain(state, spawns)
		for pos in state.terrain_obstacles.keys():
			assert_bool(state.valid_cells.has(pos)).is_true()
			assert_bool(spawns.has(pos)).is_false()
			match state.terrain_obstacles[pos]:
				"pedra":
					assert_int(state.height_at(pos)).is_equal(balance.rock_height)
					assert_bool(state.is_movement_blocked(pos)).is_false()
				"arvore":
					assert_int(state.trees[pos].hp).is_between(balance.tree_min_hp, balance.tree_max_hp)
					assert_bool(state.is_movement_blocked(pos)).is_true()


func test_hole_and_fallen_trunk_block_movement() -> void:
	var state := CombatState.new()
	state.valid_cells = {Vector2i(0, 0): true, Vector2i(1, 0): true}
	assert_bool(state.is_movement_blocked(Vector2i(2, 0))).is_true()  # buraco / fora da arena
	state.terrain_obstacles[Vector2i(1, 0)] = "arvore_caida"
	assert_bool(state.is_movement_blocked(Vector2i(1, 0))).is_true()


# --- visão ---

func test_torch_vision_bands() -> void:
	var state := CombatState.new()
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.vida = Stat.new(10)
	u.team = CombatState.TEAM_PLAYER
	state.units.assign([u])
	assert_float(CombatArena.vision_factor(state, Vector2i(4, 0))).is_equal(1.0)
	assert_float(CombatArena.vision_factor(state, Vector2i(5, 0))).is_equal(CombatArena.VISION_FACTOR_DIM)
	assert_float(CombatArena.vision_factor(state, Vector2i(6, 0))).is_equal(CombatArena.VISION_FACTOR_DIM)
	assert_float(CombatArena.vision_factor(state, Vector2i(7, 0))).is_equal(CombatArena.VISION_FACTOR_DARK)
	assert_float(CombatArena.vision_factor(state, Vector2i(8, 0))).is_equal(CombatArena.VISION_FACTOR_HIDDEN)
