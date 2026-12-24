extends GdUnitTestSuite
## Mapa do main.tscn (multiplayer e fumaças) sem escola (Story 4.3, T6): as células reservadas do
## cenário e dos selvagens continuam as mesmas de antes, mesmo sem a incubadora,
## o estábulo e o curandeiro. Mexer nelas muda o sorteio do Dice.world e o hash
## das fumaças. As constantes valem para o grid_size DA CENA (12), então o
## teste instancia o main.tscn (sem pôr na árvore) em vez do script cru.

const MainScript := preload("res://scenes/main/main.gd")
const MainScene := preload("res://scenes/main/main.tscn")


func _main() -> Node2D:
	return auto_free(MainScene.instantiate())


func test_scene_grid_size_is_the_one_the_reserved_cells_assume() -> void:
	assert_int(_main().grid_size).is_equal(12)


func test_reserved_cells_match_the_old_layout() -> void:
	var main := _main()
	var size: int = main.grid_size
	assert_vector(Vector2(MainScript.RESERVED_CENTER)).is_equal(Vector2(size / 2, size / 2))
	assert_vector(Vector2(MainScript.RESERVED_WILD_START)).is_equal(Vector2(2, size - 2))
	assert_vector(Vector2(MainScript.RESERVED_RETURN_POINT)).is_equal(Vector2(size - 3, 3))
	assert_vector(Vector2(MainScript.RESERVED_ARRIVAL)).is_equal(Vector2(size - 4, 3))
	assert_vector(Vector2(MainScript.RESERVED_OLD_INCUBATOR)).is_equal(Vector2(size - 3, 6))
	assert_vector(Vector2(MainScript.RESERVED_OLD_STABLE)).is_equal(Vector2(size - 6, size - 2))


func test_return_point_cell_is_the_old_healer_cell() -> void:
	assert_vector(Vector2(MainScript.RESERVED_RETURN_POINT)).is_equal(Vector2(_main().grid_size - 3, 3))
