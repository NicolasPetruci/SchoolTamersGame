extends GdUnitTestSuite
## IsoMap (Story 4.3, revisão): o chão iso comum ao hub e à região.

const IsoMapScript := preload("res://scenes/common/iso_map.gd")


func test_build_ground_makes_one_diamond_per_cell_with_the_given_color() -> void:
	var parent: Node2D = auto_free(Node2D.new())
	var ground: Node2D = IsoMapScript.build_ground(parent, 3, Vector2(64.0, 32.0), \
			func(col: int, row: int) -> Color: return Color.RED if col == row else Color.BLUE)
	assert_str(ground.name).is_equal("Ground")
	assert_int(ground.z_index).is_equal(-100)
	assert_object(ground.get_parent()).is_same(parent)
	assert_int(ground.get_child_count()).is_equal(9)
	var tiles: Array[Node] = ground.get_children()
	## Ordem: linha por linha, coluna por coluna.
	assert_vector((tiles[0] as Polygon2D).position).is_equal(IsoGrid.to_world(0, 0))
	assert_vector((tiles[1] as Polygon2D).position).is_equal(IsoGrid.to_world(1, 0))
	assert_vector((tiles[3] as Polygon2D).position).is_equal(IsoGrid.to_world(0, 1))
	assert_object((tiles[0] as Polygon2D).color).is_equal(Color.RED)
	assert_object((tiles[1] as Polygon2D).color).is_equal(Color.BLUE)
	assert_int((tiles[4] as Polygon2D).polygon.size()).is_equal(4)
