extends GdUnitTestSuite
## IsoMap (Story 9.3): o chão iso em TileMapLayer, comum à escola, à região,
## ao mapa antigo e à arena.


func _tile(col: int, row: int) -> String:
	return "escola_pedra" if col == row else "escola_madeira"


func test_build_ground_makes_one_cell_per_grid_position_with_the_given_tile() -> void:
	var parent: Node2D = auto_free(Node2D.new())
	var ground := IsoMap.build_ground(parent, 3, _tile)
	assert_str(ground.name).is_equal("Ground")
	assert_int(ground.z_index).is_equal(-100)
	assert_object(ground.get_parent()).is_same(parent)
	assert_int(ground.get_used_cells().size()).is_equal(9)
	assert_int(ground.get_child_count()).is_equal(0)
	assert_int(ground.get_cell_source_id(Vector2i(1, 1))).is_not_equal(ground.get_cell_source_id(Vector2i(1, 0)))


func test_cell_centers_match_the_game_grid_at_whole_scale() -> void:
	var parent: Node2D = auto_free(Node2D.new())
	var ground := IsoMap.build_ground(parent, 4, _tile)
	assert_vector(ground.scale).is_equal(Vector2(2, 2))
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(2, 1)]:
		assert_vector(ground.position + ground.map_to_local(cell) * ground.scale).is_equal(IsoGrid.to_world(cell.x, cell.y))


func test_variant_is_stable_and_uses_the_three_drawings() -> void:
	var seen := {}
	for x in 12:
		for y in 12:
			var variant := IsoMap.variant_for(Vector2i(x, y))
			assert_int(variant).is_equal(IsoMap.variant_for(Vector2i(x, y)))
			seen[variant] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([0, 1, 2])
