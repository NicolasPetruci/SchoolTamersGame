extends GdUnitTestSuite
## Story 9.2: o carregador de arte e o padrão de todo arquivo de assets/art/.
## A varredura vale para a arte que chegar depois: nome, tamanho e importação.

const ArtLibrary := preload("res://common/art_library.gd")
const BuildArt := preload("res://tools/art/build_art.gd")
const TILE_SET := "res://resources/tilesets/litoral.tres"
const DRAGON := &"dragao_do_fim_filhote"
const PROP_PLACES: Array[String] = ["escola", "litoral", "vila", "arena", "comum"]


func _student(race: StringName, class_id: StringName) -> StudentData:
	var s := StudentData.new()
	s.race_id = race
	s.student_class_id = class_id
	return s


func _pngs(dir: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == "png":
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		found.append_array(_pngs(dir.path_join(sub)))
	return found


## "" se o arquivo segue o padrão; senão o motivo.
func _problem(path: String, size: Vector2i) -> String:
	var folder := path.get_base_dir() + "/"
	var file := path.get_file().get_basename()
	if folder == ArtLibrary.TILES_DIR:
		if size.x % ArtLibrary.TILE.x != 0 or size.y % ArtLibrary.TILE.y != 0:
			return "tile fora de 32x16"
		return "" if file.to_snake_case() == file else "nome fora do snake_case"
	if folder == ArtLibrary.PROPS_DIR:
		if not PROP_PLACES.has(file.get_slice("_", 0)):
			return "objeto sem o lugar no começo do nome"
		if size.x % 2 != 0 or size.y % 2 != 0:
			return "objeto com largura ou altura ímpar"
		return "" if file.to_snake_case() == file else "nome fora do snake_case"
	if folder != ArtLibrary.CREATURES_DIR and folder != ArtLibrary.STUDENTS_DIR:
		return "pasta sem padrão definido"
	var state := StringName(file.get_slice("_", file.get_slice_count("_") - 1))
	if not ArtLibrary.STATES.has(state):
		return "estado não é idle nem walk"
	var entity := file.trim_suffix("_" + String(state))
	if size.x % ArtLibrary.FRAME != 0 or size.y != ArtLibrary.FRAME * 2:
		return "folha precisa de quadros 16x16 em 2 linhas"
	if folder == ArtLibrary.CREATURES_DIR:
		return "" if ContentDB.has_species(StringName(entity)) else "espécie não existe"
	for race in ContentDB.race_ids():
		for class_id in ContentDB.student_class_ids():
			if entity == "%s_%s" % [race, class_id]:
				return ""
	return "raça_classe não existe"


func test_every_art_file_follows_the_pattern() -> void:
	var files := _pngs(ArtLibrary.ROOT.trim_suffix("/"))
	assert_int(files.size()).is_greater_equal(4)
	for path in files:
		var texture := load(path) as Texture2D
		assert_str(_problem(path, Vector2i(texture.get_size()))).override_failure_message(
				"%s: %s" % [path, _problem(path, Vector2i(texture.get_size()))]).is_empty()


func test_the_pattern_check_refuses_bad_files() -> void:
	var sheet := Vector2i(32, 32)
	assert_str(_problem(ArtLibrary.CREATURES_DIR + "slime_idle.png", sheet)).is_empty()
	assert_str(_problem(ArtLibrary.STUDENTS_DIR + "semi_criatura_mago_walk.png", sheet)).is_empty()
	assert_str(_problem(ArtLibrary.CREATURES_DIR + "slime_parado.png", sheet)).is_not_empty()
	assert_str(_problem(ArtLibrary.CREATURES_DIR + "unicornio_idle.png", sheet)).is_not_empty()
	assert_str(_problem(ArtLibrary.STUDENTS_DIR + "humano_bardo_idle.png", sheet)).is_not_empty()
	assert_str(_problem(ArtLibrary.CREATURES_DIR + "slime_idle.png", Vector2i(30, 32))).is_not_empty()
	assert_str(_problem(ArtLibrary.CREATURES_DIR + "slime_idle.png", Vector2i(32, 16))).is_not_empty()
	assert_str(_problem(ArtLibrary.TILES_DIR + "litoral_areia.png", Vector2i(64, 20))).is_not_empty()
	assert_str(_problem(ArtLibrary.PROPS_DIR + "vila_casa_1.png", Vector2i(64, 56))).is_empty()
	assert_str(_problem(ArtLibrary.PROPS_DIR + "casa_1.png", Vector2i(64, 56))).is_not_empty()
	assert_str(_problem(ArtLibrary.PROPS_DIR + "vila_casa.png", Vector2i(31, 56))).is_not_empty()


func test_import_is_lossless_without_mipmaps_and_drawn_nearest() -> void:
	for path in _pngs(ArtLibrary.ROOT.trim_suffix("/")):
		var config := ConfigFile.new()
		assert_int(config.load(path + ".import")).is_equal(OK)
		assert_int(config.get_value("params", "compress/mode")).override_failure_message(path).is_equal(0)
		assert_bool(config.get_value("params", "mipmaps/generate")).override_failure_message(path).is_false()
	## O filtro é do projeto: 0 = nearest.
	assert_int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter")).is_equal(0)


func test_loader_finds_by_name_and_returns_null_without_art() -> void:
	assert_object(ArtLibrary.creature(DRAGON)).is_not_null()
	assert_object(ArtLibrary.creature(&"slime")).is_null()
	assert_object(ArtLibrary.creature(&"")).is_null()
	assert_object(ArtLibrary.student(null)).is_null()
	assert_object(ArtLibrary.student(_student(&"humano", &"espadachim"))).is_not_null()
	assert_object(ArtLibrary.student(_student(&"orc", &"mago"))).is_null()
	assert_object(ArtLibrary.creature_icon(CreatureFactory.from_species(&"slime"))).is_null()


## Sem dono, a textura seria liberada depois do `_draw` (quadrado branco).
func test_loaded_sheet_stays_alive_without_an_owner() -> void:
	var id := ArtLibrary.creature(DRAGON).get_instance_id()
	assert_bool(is_instance_id_valid(id)).is_true()


func test_missing_walk_uses_the_idle_sheet() -> void:
	assert_object(ArtLibrary.creature(DRAGON, ArtLibrary.WALK)).is_same(ArtLibrary.creature(DRAGON))
	var student := _student(&"humano", &"espadachim")
	assert_object(ArtLibrary.student(student, ArtLibrary.WALK)).is_not_same(ArtLibrary.student(student))


func test_frames_come_from_the_width_and_rows_from_the_sex() -> void:
	var sheet := ArtLibrary.creature(DRAGON)
	var count := sheet.get_width() / 16
	assert_int(ArtLibrary.frame_count(sheet)).is_equal(count)
	assert_int(ArtLibrary.frame_at(sheet, count / 3.0 + 0.01, ArtLibrary.IDLE)).is_equal(0)
	assert_int(ArtLibrary.row_for_sex(CreatureData.Sex.NONE)).is_equal(0)
	assert_int(ArtLibrary.row_for_sex(CreatureData.Sex.MALE)).is_equal(0)
	assert_int(ArtLibrary.row_for_sex(CreatureData.Sex.FEMALE)).is_equal(1)
	assert_that(ArtLibrary.region(sheet, 1, 1)).is_equal(Rect2(16, 16, 16, 16))
	assert_that(Vector2i(ArtLibrary.icon(sheet, 1, 3).get_size())).is_equal(Vector2i(48, 48))


## A forma, e não só a cor, separa macho e fêmea.
func test_example_creature_differs_by_shape() -> void:
	var image := ArtLibrary.creature(DRAGON).get_image()
	var differences := 0
	for y in 16:
		for x in 16:
			if (image.get_pixel(x, y).a > 0.0) != (image.get_pixel(x, y + 16).a > 0.0):
				differences += 1
	assert_int(differences).is_greater(30)


func test_tiles_fill_the_diamond_exactly_and_tessellate() -> void:
	## Cada pixel do plano pertence a um losango só: sem fresta nem sobreposição.
	for y in range(16, 32):
		for x in range(32, 64):
			var owners := 0
			for i in range(-1, 6):
				for j in range(-1, 6):
					var local := Vector2i(x - (i - j) * 16 - 32, y - (i + j) * 8)
					if local.x >= 0 and local.x < 32 and local.y >= 0 and local.y < 16 and BuildArt.in_diamond(local.x, local.y):
						owners += 1
			assert_int(owners).is_equal(1)
	var sand := (load(ArtLibrary.TILES_DIR + "litoral_areia.png") as Texture2D).get_image()
	for variant in sand.get_width() / 32:
		for y in 16:
			for x in 32:
				assert_bool(sand.get_pixel(variant * 32 + x, y).a == 1.0).is_equal(BuildArt.in_diamond(x, y))


func test_example_tileset_is_isometric_32x16_with_every_variant() -> void:
	var tile_set := load(TILE_SET) as TileSet
	assert_int(tile_set.tile_shape).is_equal(TileSet.TILE_SHAPE_ISOMETRIC)
	assert_that(tile_set.tile_size).is_equal(ArtLibrary.TILE)
	var source := tile_set.get_source(0) as TileSetAtlasSource
	assert_str(source.texture.resource_path).is_equal(ArtLibrary.TILES_DIR + "litoral_areia.png")
	assert_int(source.get_tiles_count()).is_equal(source.texture.get_width() / 32)
	assert_int(source.get_tiles_count()).is_equal(3)
