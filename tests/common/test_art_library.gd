extends GdUnitTestSuite
## Story 9.2: o carregador de arte e o padrão de todo arquivo de assets/art/.
## A varredura vale para a arte que chegar depois: nome, tamanho e importação.

const ArtLibrary := preload("res://common/art_library.gd")
const BuildArt := preload("res://tools/art/build_art.gd")
const StudentArt := preload("res://common/student_art.gd")
const VillagerScript := preload("res://scenes/region/region_npc.gd")
const TILE_SET := "res://resources/tilesets/litoral.tres"
const DRAGON := &"dragao_do_fim_filhote"
const PROP_PLACES: Array[String] = ["escola", "litoral", "vila", "arena", "comum"]


func _student(race: StringName, class_id: StringName) -> StudentData:
	var s := StudentData.new()
	s.race_id = race
	s.student_class_id = class_id
	return s


## Os moradores sem ficha (a barraca e a ponte são objetos).
func _villagers() -> Array:
	return VillagerScript.NAME_KEYS.keys().filter(func(id: StringName) -> bool: return not VillagerScript.OBJECT_ART.has(id))


## Missões em que alguém segue o aluno.
func _escorts() -> Array:
	return ContentDB.quests().filter(func(quest: QuestData) -> bool: return quest.companion_name_key != "") \
			.map(func(quest: QuestData) -> StringName: return quest.id)


func _student_items() -> Array:
	return ContentDB.item_ids().filter(func(id: StringName) -> bool:
		var item := ContentDB.item(id)
		return item is EquipmentData and item.wearer == EquipmentData.Wearer.STUDENT)


## Estágios da linha de evolução (1 quando não evolui).
func _stages(species: StringName) -> int:
	var line: EvolutionLineData = ContentDB.species(species).evolution_line
	return 1 if line == null else line.stages.size()


## `<especie>` ou `<especie>_<estagio>`, com o estágio de 1 até o último.
func _is_creature_name(entity: String) -> bool:
	if ContentDB.has_species(StringName(entity)):
		return true
	var cut := entity.rfind("_")
	var stage := entity.substr(cut + 1)
	var species := StringName(entity.left(maxi(cut, 0)))
	return stage.is_valid_int() and ContentDB.has_species(species) and int(stage) >= 1 and int(stage) < _stages(species)


func _is_layer_name(entity: String) -> bool:
	var kind := entity.get_slice("_", 0)
	var id := StringName(entity.substr(kind.length() + 1))
	match kind:
		"corpo", "tracos":
			return ContentDB.race_ids().has(id)
		"roupa", "arma", "mao2":
			return ContentDB.student_class_ids().has(id)
		"equip":
			return _student_items().has(id)
		## A lanterna do mapa (Story 9.10): só as duas versões.
		"lanterna":
			return id == &"acesa" or id == &"apagada"
	return false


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
	## Ícones de objeto (Story 9.6): um desenho só, 24x24, nome = id do item.
	if folder == ArtLibrary.ITEMS_DIR:
		if size != Vector2i(24, 24):
			return "ícone de objeto fora de 24x24"
		return "" if file == file.to_lower() and not file.contains(" ") and not file.contains("-") else "nome fora do snake_case"
	## Interface: quadros quadrados lado a lado.
	if folder == ArtLibrary.UI_DIR:
		if size.y <= 0 or size.x % size.y != 0:
			return "folha de interface precisa de quadros quadrados"
		return "" if file == file.to_lower() and not file.contains(" ") and not file.contains("-") else "nome fora do snake_case"
	## Ilustrações das cenas (Story 10.1): 320×180, que o jogo amplia 2×.
	if folder == "res://assets/art/illustrations/":
		return "" if size == Vector2i(320, 180) and file == file.to_lower() else "ilustração fora de 320x180"
	var sheets := [ArtLibrary.CREATURES_DIR, ArtLibrary.STUDENTS_DIR, ArtLibrary.LAYERS_DIR, ArtLibrary.NPCS_DIR]
	if not sheets.has(folder):
		return "pasta sem padrão definido"
	var state := StringName(file.get_slice("_", file.get_slice_count("_") - 1))
	if not ArtLibrary.STATES.has(state):
		return "estado não é idle nem walk"
	var entity := file.trim_suffix("_" + String(state))
	## O NPC parado não precisa das costas: 1 ou 2 linhas.
	var one_row := folder == ArtLibrary.NPCS_DIR and size.y == ArtLibrary.FRAME
	if size.x % ArtLibrary.FRAME != 0 or (size.y != ArtLibrary.FRAME * 2 and not one_row):
		return "folha precisa de quadros 16x16 em 2 linhas"
	if folder == ArtLibrary.CREATURES_DIR:
		return "" if _is_creature_name(entity) else "espécie ou estágio não existe"
	if folder == ArtLibrary.LAYERS_DIR:
		return "" if _is_layer_name(entity) else "camada de raça, classe ou peça que não existe"
	if folder == ArtLibrary.NPCS_DIR:
		var id := StringName(entity)
		return "" if ContentDB.has_npc(id) or ContentDB.cutscene_character_ids().has(id) or _villagers().has(id) or _escorts().has(id) else "NPC não existe"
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
	assert_str(_problem(ArtLibrary.CREATURES_DIR + "lobo_negro_do_mar_2_idle.png", sheet)).is_empty()
	assert_str(_problem(ArtLibrary.CREATURES_DIR + "lobo_negro_do_mar_3_idle.png", sheet)).is_not_empty()
	assert_str(_problem(ArtLibrary.CREATURES_DIR + "slime_1_idle.png", sheet)).is_not_empty()
	assert_str(_problem(ArtLibrary.LAYERS_DIR + "equip_broquel_de_concha_walk.png", sheet)).is_empty()
	assert_str(_problem(ArtLibrary.LAYERS_DIR + "equip_garras_de_coral_idle.png", sheet)).is_not_empty()
	assert_str(_problem(ArtLibrary.LAYERS_DIR + "corpo_gnomo_idle.png", sheet)).is_not_empty()
	assert_str(_problem(ArtLibrary.NPCS_DIR + "fisher_idle.png", Vector2i(32, 16))).is_empty()
	assert_str(_problem(ArtLibrary.NPCS_DIR + "ninguem_idle.png", sheet)).is_not_empty()
	assert_str(_problem(ArtLibrary.UI_DIR + "dado_d20.png", Vector2i(192, 32))).is_empty()
	assert_str(_problem(ArtLibrary.UI_DIR + "dado_d20.png", Vector2i(100, 32))).is_not_empty()
	assert_str(_problem("res://assets/art/illustrations/embarque.png", Vector2i(320, 180))).is_empty()
	assert_str(_problem("res://assets/art/illustrations/embarque.png", Vector2i(640, 360))).is_not_empty()


## Espécie, estágio, raça, classe, peça ou NPC novo nos dados sem desenho
## reprova aqui.
func test_everything_in_the_data_has_a_drawing() -> void:
	var wanted: Array[String] = []
	for id in ContentDB.species_ids():
		wanted.append(ArtLibrary.CREATURES_DIR + "%s_idle" % id)
		for stage in range(1, _stages(id)):
			wanted.append(ArtLibrary.CREATURES_DIR + "%s_%d_idle" % [id, stage])
	for state: StringName in ArtLibrary.STATES:
		for id in ContentDB.race_ids():
			wanted.append(ArtLibrary.LAYERS_DIR + "corpo_%s_%s" % [id, state])
		for id in ContentDB.student_class_ids():
			wanted.append(ArtLibrary.LAYERS_DIR + "roupa_%s_%s" % [id, state])
		for id: StringName in _student_items():
			wanted.append(ArtLibrary.LAYERS_DIR + "equip_%s_%s" % [id, state])
	for id in ContentDB.npc_ids() + ContentDB.cutscene_character_ids() + _villagers() + _escorts():
		wanted.append(ArtLibrary.NPCS_DIR + "%s_idle" % id)
	assert_int(wanted.size()).is_greater(60)
	for path in wanted:
		assert_bool(ResourceLoader.exists(path + ".png")).override_failure_message("falta %s.png" % path).is_true()


## Em preto, a 16 px: nenhum desenho de criatura repete a forma de outro, e a
## fêmea difere do macho pela forma.
func test_every_creature_has_its_own_silhouette() -> void:
	var shapes: Dictionary = {}
	for path in _pngs(ArtLibrary.CREATURES_DIR.trim_suffix("/")):
		var image := (load(path) as Texture2D).get_image()
		var male := _alpha(image, 0)
		var female := _alpha(image, 1)
		assert_int(_difference(male, female)).override_failure_message(path).is_greater_equal(6)
		for other: String in shapes:
			assert_int(_difference(male, shapes[other])).override_failure_message("%s igual a %s" % [path, other]).is_greater_equal(10)
		shapes[path] = male


func _alpha(image: Image, row: int) -> PackedByteArray:
	var shape := PackedByteArray()
	for y in 16:
		for x in 16:
			shape.append(1 if image.get_pixel(x, row * 16 + y).a > 0.0 else 0)
	return shape


func _difference(a: PackedByteArray, b: PackedByteArray) -> int:
	var count := 0
	for i in a.size():
		count += int(a[i] != b[i])
	return count


func test_the_sprite_follows_the_evolution_stage() -> void:
	var creature := CreatureFactory.from_species(DRAGON)
	var young := ArtLibrary.of_creature(creature)
	while creature.level < 9:
		creature.level_up()
	var grown := ArtLibrary.of_creature(creature)
	assert_object(grown).is_not_same(young)
	while creature.level < 16:
		creature.level_up()
	assert_object(ArtLibrary.of_creature(creature)).is_not_same(grown)
	## Estágio que a linha não tem (dado da rede): o último desenho que existe.
	var alpha := ArtLibrary.of_creature(creature)
	creature.evolution_stage_index = 99
	assert_object(ArtLibrary.of_creature(creature)).is_same(alpha)
	creature.evolution_stage_index = -1
	assert_object(ArtLibrary.of_creature(creature)).is_same(young)
	creature.species_id = &"criatura_de_outra_versao"
	assert_object(ArtLibrary.of_creature(creature)).is_null()


func test_student_layers_follow_equipment_and_appearance() -> void:
	var student := _student(&"orc", &"mago")
	var bare := ArtLibrary.student(student)
	assert_object(bare).is_not_null()
	assert_object(ArtLibrary.student(student)).is_same(bare)
	for item: StringName in _student_items():
		var slot: StringName = [&"armor", &"main_weapon", &"secondary_weapon", &"accessory"][ContentDB.item(item).slot]
		student.equipment = {slot: item}
		assert_bool(ArtLibrary.student(student).get_image().get_data() == bare.get_image().get_data()) \
				.override_failure_message("%s não aparece" % item).is_false()
	student.equipment = {}
	assert_bool(ArtLibrary.student(student).get_image().get_data() == bare.get_image().get_data()).is_true()
	student.appearance_index = 2
	assert_bool(ArtLibrary.student(student).get_image().get_data() == bare.get_image().get_data()).is_false()


## Todas as montagens têm os mesmos quadros, a cor-chave some e os pés ficam na
## base.
func test_every_race_and_class_composes_with_feet_at_the_base() -> void:
	for race in ContentDB.race_ids():
		for class_id in ContentDB.student_class_ids():
			for state: StringName in ArtLibrary.STATES:
				var image := ArtLibrary.student(_student(race, class_id), state).get_image()
				var label := "%s %s %s" % [race, class_id, state]
				assert_that(image.get_size()).is_equal(Vector2i(32 if state == ArtLibrary.IDLE else 64, 32))
				assert_bool(image.get_used_rect().end.y == 32).override_failure_message(label).is_true()
				for y in image.get_height():
					for x in image.get_width():
						var pixel := image.get_pixel(x, y)
						if pixel.a > 0.0 and (pixel == StudentArt.KEY_LIGHT or pixel == StudentArt.KEY_DARK):
							fail("cor-chave sem pintar: " + label)
	assert_int(StudentArt.cache_size()).is_less_equal(StudentArt.CACHE_LIMIT)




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
	assert_object(ArtLibrary.creature(&"sem_arte")).is_null()
	assert_object(ArtLibrary.creature(&"")).is_null()
	assert_object(ArtLibrary.student(null)).is_null()
	assert_object(ArtLibrary.student(_student(&"humano", &"espadachim"))).is_not_null()
	assert_object(ArtLibrary.student(_student(&"gnomo", &"mago"))).is_null()
	assert_object(ArtLibrary.student(_student(&"orc", &"bardo"))).is_null()
	assert_object(ArtLibrary.npc(&"ninguem")).is_null()
	var unknown := CreatureFactory.from_species(&"slime")
	unknown.species_id = &"sem_arte"
	assert_object(ArtLibrary.creature_icon(unknown)).is_null()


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
