extends GdUnitTestSuite
## Story 9.3: com a arte no lugar, nenhum desenho de cenário feito por código
## continua ativo, e o mapa fica em pixel inteiro.

const ArtLibrary := preload("res://common/art_library.gd")
const ArenaScenery := preload("res://scenes/combat/arena_scenery.gd")
const RegionTileset := preload("res://scenes/region/region_tileset.gd")
const SchoolPlace := preload("res://scenes/school/school_place.gd")
const RegionHouse := preload("res://scenes/region/region_house.gd")
const PlayerScript := preload("res://scenes/player/player.gd")

## Cenas de cenário que só podem desenhar textura (as placas vêm do WorldLabel).
const SCENERY_SCRIPTS: Array[String] = [
	"res://scenes/main/scenery_prop.gd",
	"res://scenes/main/incubator_station.gd",
	"res://scenes/main/stable_station.gd",
	"res://scenes/school/school_place.gd",
	"res://scenes/school/school_ground.gd",
	"res://scenes/region/region_house.gd",
	"res://scenes/region/region_nest.gd",
	"res://scenes/region/region_tileset.gd",
	"res://scenes/common/mission_object.gd",
]


func test_scenery_scripts_draw_no_shapes() -> void:
	var shape := RegEx.create_from_string("\\bdraw_(rect|circle|line|polyline|polygon|colored_polygon|arc|multiline|primitive)\\b")
	for path in SCENERY_SCRIPTS:
		var source := FileAccess.get_file_as_string(path)
		assert_str(source).is_not_empty()
		assert_object(shape.search(source)).override_failure_message("%s ainda desenha formas por código" % path).is_null()


func test_every_scenery_name_has_its_png() -> void:
	var props: Array = SchoolPlace.PLACE_ART.values()
	props.append_array(RegionHouse.ARTS)
	props.append_array([SchoolPlace.DEFAULT_ART, &"litoral_arvore", &"litoral_pedra", &"litoral_ninho_cheio",
			&"litoral_ninho_vazio", &"vila_barraca", &"vila_barreira", &"comum_embrulho",
			&"arena_pedra", &"arena_arvore_caida", &"arena_tronco", SchoolPlace.GLINT_ART])
	for name: StringName in props:
		assert_object(ArtLibrary.prop(name)).override_failure_message("falta o objeto %s" % name).is_not_null()
	for theme: Array in ArenaScenery.THEMES.values():
		for name: String in [theme[0], theme[1], theme[3]]:
			assert_object(ArtLibrary.tile(StringName(name))).override_failure_message("falta o tile %s" % name).is_not_null()
	for name: String in RegionTileset.TILE_NAMES:
		assert_object(ArtLibrary.tile(StringName(name))).override_failure_message("falta o tile %s" % name).is_not_null()


func test_maps_have_no_polygon_ground() -> void:
	for scene: String in ["res://scenes/school/school_hub.tscn", "res://scenes/region/region.tscn", "res://scenes/main/main.tscn"]:
		var map: Node = load(scene).instantiate()
		add_child(map)
		assert_array(map.find_children("*", "Polygon2D", true, false)).override_failure_message(
				"%s ainda tem chão desenhado por código" % scene).is_empty()
		assert_array(map.find_children("Ground", "TileMapLayer", true, false)).is_not_empty()
		map.free()


func test_interior_holes_ignore_the_cut_corners() -> void:
	var valid := {}
	for x in 4:
		for y in 4:
			valid[Vector2i(x, y)] = true
	valid.erase(Vector2i(0, 0))
	valid.erase(Vector2i(2, 2))
	assert_array(ArenaScenery.interior_holes(valid, Vector2i(4, 4))).contains_exactly([Vector2i(2, 2)])


func test_each_terrain_has_its_own_shape() -> void:
	var seen := {}
	for case: Array in [["pedra", false], ["arvore", false], ["arvore", true], ["arvore_caida", false]]:
		var names := ArenaScenery.art_for(case[0], case[1])
		seen["%s|%s" % [names[0], names[1]]] = true
	assert_int(seen.size()).is_equal(4)
	assert_array(ArenaScenery.art_for("", false)).contains_exactly([&"", &""])


func test_camera_stays_on_whole_art_pixels() -> void:
	for view: Vector2 in [Vector2(640, 360), Vector2(641, 361)]:
		var target := PlayerScript.camera_position(Vector2(100.7, 33.2), view)
		var corner := target - view / 2.0
		assert_vector(corner).is_equal(corner.round())
