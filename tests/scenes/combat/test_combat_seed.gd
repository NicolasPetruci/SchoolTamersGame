extends GdUnitTestSuite
## Integração (Story 1.2, AC1/AC2/AC6): com o mesmo seed, o combate gera a
## mesma arena (formato e buracos), o mesmo terreno e as mesmas rolagens
## seguintes. Usa o script do combate sem abrir a cena.

const CombatScript := preload("res://scenes/combat/combat.gd")


func _generate(combat_seed: int) -> Dictionary:
	var combat: Node = auto_free(CombatScript.new())
	combat.network_mode = "local"
	Dice.begin_combat(combat_seed)
	combat._generate_arena_shape()
	var spawns: Array = combat._find_spawn_positions(0, 1) + combat._find_spawn_positions(combat.grid_size.x - 1, 2)
	combat._generate_terrain(spawns)
	var cells: Array = combat.valid_cells.keys()
	cells.sort()
	var obstacles: Array = combat.terrain_obstacles.keys()
	obstacles.sort()
	var tree_hp := []
	for pos in obstacles:
		if combat.trees.has(pos):
			tree_hp.append(combat.trees[pos]["hp"])
	return {
		"grid": combat.grid_size,
		"cells": cells,
		"spawns": spawns,
		"obstacles": obstacles.map(func(p): return [p, combat.terrain_obstacles[p]]),
		"tree_hp": tree_hp,
		## A próxima rolagem mostra que a sequência inteira ficou alinhada.
		"next_roll": Dice.roll(1000),
	}


func test_same_seed_generates_same_arena_and_terrain() -> void:
	var first := _generate(2024)
	# Rolagens do overworld no meio não podem mudar nada.
	Dice.world.randf()
	var second := _generate(2024)
	assert_dict(second).is_equal(first)


func test_different_seeds_change_the_arena() -> void:
	assert_dict(_generate(1)).is_not_equal(_generate(2))

