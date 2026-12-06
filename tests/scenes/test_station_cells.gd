extends GdUnitTestSuite
## Revisão da 3.4: as estações do mapa (incubadora, estábulo) e o curandeiro
## ficam longe o bastante para o E perto de uma não abrir a outra.

const MainScript := preload("res://scenes/main/main.gd")
const Station := preload("res://scenes/main/incubator_station.gd")


func test_stable_station_is_out_of_reach_of_the_incubator_and_healer() -> void:
	var main: Node2D = auto_free(MainScript.new())
	var stable: Vector2 = main._grid_to_iso(main._stable_cell().x, main._stable_cell().y)
	var incubator: Vector2 = main._grid_to_iso(main._incubator_cell().x, main._incubator_cell().y)
	var healer: Vector2 = main._grid_to_iso(main.grid_size - 3, 3)
	assert_float(stable.distance_to(incubator)).is_greater(Station.INTERACT_DISTANCE * 2.0)
	assert_float(stable.distance_to(healer)).is_greater(Station.INTERACT_DISTANCE * 2.0)


func test_stable_cell_is_inside_the_grid() -> void:
	var main: Node2D = auto_free(MainScript.new())
	var cell: Vector2i = main._stable_cell()
	assert_bool(cell.x >= 0 and cell.x < main.grid_size and cell.y >= 0 and cell.y < main.grid_size).is_true()
