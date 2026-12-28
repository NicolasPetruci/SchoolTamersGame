extends GdUnitTestSuite
## Story 9.1: os tokens batem com a tabela do DESIGN.md, os temas salvos batem com a
## receita, a resolução é a da AC e nenhuma cena de UI volta a ter cor hexadecimal solta.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")

const DESIGN_PATH := "res://_bmad-output/planning-artifacts/ux-designs/ux-school-tamers-2026-11-29/DESIGN.md"
## Arte do mundo desenhada por código: as cores são da figura, não da interface.
const WORLD_ART := [
	"res://scenes/common/mission_object.gd",
	"res://scenes/common/npc_figure.gd",
	"res://scenes/common/quest_mark.gd",
	"res://scenes/common/student_look.gd",
	"res://scenes/dialogue/npc_portrait.gd",
	"res://scenes/main/incubator_station.gd",
	"res://scenes/main/stable_station.gd",
	"res://scenes/region/escort_companion.gd",
	"res://scenes/region/region_house.gd",
	"res://scenes/region/region_nest.gd",
	"res://scenes/region/region_npc.gd",
	"res://scenes/region/region_tileset.gd",
	"res://scenes/school/school_place.gd",
]


## O trecho entre `---` do DESIGN.md, como {"grupo.chave": valor}.
func _design() -> Dictionary:
	var front := FileAccess.get_file_as_string(DESIGN_PATH).replace("\r", "").get_slice("---\n", 1)
	var values := {}
	var path: Array[String] = []
	for line in front.split("\n", false):
		var depth := (line.length() - line.lstrip(" ").length()) / 2
		var key := line.strip_edges().get_slice(":", 0).trim_prefix("'").trim_suffix("'")
		var value := line.substr(line.find(":") + 1).strip_edges().trim_prefix("'").trim_suffix("'")
		path.resize(depth)
		path.append(key)
		if value != "":
			values[".".join(path)] = value
	return values


func test_color_tokens_match_the_design_table() -> void:
	var design := _design()
	var constants: Dictionary = (T as GDScript).get_script_constant_map()
	var checked := 0
	for key: String in design:
		if not key.begins_with("colors."):
			continue
		var token := key.trim_prefix("colors.").to_upper().replace("-", "_")
		assert_bool(constants.has(token)).override_failure_message("sem token " + token).is_true()
		assert_object(constants.get(token)).override_failure_message(token).is_equal(Color(design[key]))
		checked += 1
	assert_int(checked).is_equal(19)


func test_type_spacing_and_radius_tokens_match_the_design_table() -> void:
	var design := _design()
	var sizes := {"body": T.FONT_BODY, "label": T.FONT_LABEL, "title": T.FONT_TITLE, "numeric": T.FONT_NUMERIC, "dice": T.FONT_DICE}
	## Onde a fonte pixel não fecha no tamanho do DESIGN.md: [tabela, usado].
	var deviations := {"label": [9, 11], "title": [16, 22], "dice": [24, 22]}
	for role: String in sizes:
		var wanted: Array = deviations.get(role, [sizes[role], sizes[role]])
		assert_str(design["typography.%s.fontSize" % role]).is_equal("%dpx" % wanted[0])
		assert_int(sizes[role]).is_equal(wanted[1])
		assert_int(sizes[role] % 11).is_equal(0)
	var spaces := [T.SPACE_1, T.SPACE_2, T.SPACE_3, T.SPACE_4, T.SPACE_5]
	for i in spaces.size():
		assert_str("%dpx" % spaces[i]).is_equal(design["spacing.%d" % (i + 1)])
	assert_str("%dpx" % T.SAFE_MARGIN).is_equal(design["spacing.safe-margin"])
	assert_str("%dpx" % T.RADIUS).is_equal(design["rounded.sm"])


func test_project_theme_has_the_roles_and_surfaces() -> void:
	assert_str(ProjectSettings.get_setting("gui/theme/custom")).is_equal(UiTheme.NIGHT_PATH)
	var theme := load(UiTheme.NIGHT_PATH) as Theme
	assert_int(theme.default_font_size).is_equal(T.FONT_BODY)
	assert_int(theme.get_font_size("font_size", UiTheme.LABEL_HINT)).is_equal(T.FONT_LABEL)
	assert_int(theme.get_font_size("font_size", UiTheme.LABEL_TITLE)).is_equal(T.FONT_TITLE)
	assert_int(theme.get_font_size("font_size", UiTheme.LABEL_NUMERIC)).is_equal(T.FONT_NUMERIC)
	assert_int(theme.get_font_size("font_size", UiTheme.LABEL_DICE)).is_equal(T.FONT_DICE)
	var focus := theme.get_stylebox("focus", &"Button") as StyleBoxFlat
	assert_object(focus.border_color).is_equal(T.STAR_GOLD)
	assert_int(focus.border_width_left).is_equal(T.FOCUS_WIDTH)
	var night := theme.get_stylebox("panel", &"PanelContainer") as StyleBoxFlat
	assert_object(night.bg_color).is_equal(T.NIGHT_700)
	assert_object(night.border_color).is_equal(T.NIGHT_500)
	var paper := load(UiTheme.PAPER_PATH) as Theme
	assert_object(paper.get_color("font_color", &"Label")).is_equal(T.INK)


## O tema salvo não pode ficar para trás da receita: rode tools/build_theme.gd.
func test_saved_themes_match_the_builder() -> void:
	_assert_same(load(UiTheme.NIGHT_PATH) as Theme, UiTheme.build_night())
	_assert_same(load(UiTheme.PAPER_PATH) as Theme, UiTheme.build_paper())


func _assert_same(saved: Theme, built: Theme) -> void:
	for type in built.get_type_list():
		for item in built.get_color_list(type):
			assert_object(saved.get_color(item, type)).override_failure_message("%s/%s" % [type, item]).is_equal(built.get_color(item, type))
		for item in built.get_font_size_list(type):
			assert_int(saved.get_font_size(item, type)).override_failure_message("%s/%s" % [type, item]).is_equal(built.get_font_size(item, type))
		for item in built.get_stylebox_list(type):
			var wanted := built.get_stylebox(item, type) as StyleBoxFlat
			var got := saved.get_stylebox(item, type) as StyleBoxFlat
			if wanted == null:
				continue
			assert_object(got).override_failure_message("%s/%s" % [type, item]).is_not_null()
			for property in ["bg_color", "border_color", "border_width_left", "border_width_bottom", "content_margin_left", "content_margin_top", "shadow_size", "draw_center"]:
				assert_that(got.get(property)).override_failure_message("%s/%s.%s" % [type, item, property]).is_equal(wanted.get(property))


func test_resolution_settings() -> void:
	assert_int(ProjectSettings.get_setting("display/window/size/viewport_width")).is_equal(T.BASE_SIZE.x)
	assert_int(ProjectSettings.get_setting("display/window/size/viewport_height")).is_equal(T.BASE_SIZE.y)
	assert_int(ProjectSettings.get_setting("display/window/size/window_width_override")).is_equal(1280)
	assert_int(ProjectSettings.get_setting("display/window/size/window_height_override")).is_equal(720)
	assert_str(ProjectSettings.get_setting("display/window/stretch/mode")).is_equal("canvas_items")
	assert_str(ProjectSettings.get_setting("display/window/stretch/aspect")).is_equal("expand")
	assert_str(ProjectSettings.get_setting("display/window/stretch/scale_mode")).is_equal("integer")
	assert_int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter")).is_equal(0)


func test_no_loose_hex_color_in_ui_scripts_and_scenes() -> void:
	var hex := RegEx.create_from_string("Color(\\.html)?\\(\\s*\"#")
	var found: Array[String] = []
	var checked := 0
	for path in _files("res://scenes") + _files("res://common"):
		if path in WORLD_ART:
			continue
		checked += 1
		if hex.search(FileAccess.get_file_as_string(path)) != null:
			found.append(path)
	assert_int(checked).is_greater(40)
	assert_array(found).is_empty()


## Fonte pixel (T5): sem suavização, e nenhum caractere do jogo sem desenho em
## algum nível da cadeia de cada papel (a fonte do sistema não conta).
func test_every_game_character_has_a_glyph() -> void:
	var characters := {}
	for path in ["res://data/localization/ui.csv", "res://data/localization/dialogue.csv"] + _data_files("res://data"):
		_collect(characters, FileAccess.get_file_as_string(path))
	## Nos scripts, só o que não é comentário (os símbolos escritos no código).
	for path in _files("res://scenes") + _files("res://systems") + _files("res://common"):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if not line.strip_edges().begins_with("#"):
				_collect(characters, line)
	assert_bool(characters.has("✓".unicode_at(0))).is_true()
	for role: String in ["body", "label", "title", "numeric", "dice"]:
		var font := UiTheme.font(role)
		var missing := ""
		for code: int in characters:
			if not font.has_char(code):
				missing += "U+%04X " % code
		assert_str(missing).override_failure_message("%s: %s" % [role, missing]).is_empty()


func test_pixel_fonts_have_no_smoothing() -> void:
	for file: String in ["DepartureMono-Regular.otf", "PixelifySans.ttf"]:
		var font := load(UiTheme.FONT_DIR + "files/" + file) as FontFile
		assert_int(font.antialiasing).is_equal(TextServer.FONT_ANTIALIASING_NONE)
		assert_int(font.hinting).is_equal(TextServer.HINTING_NONE)
		assert_int(font.subpixel_positioning).is_equal(TextServer.SUBPIXEL_POSITIONING_DISABLED)
		assert_bool(font.generate_mipmaps).is_false()
		assert_bool(font.allow_system_fallback).is_false()


func _collect(characters: Dictionary, text: String) -> void:
	for i in text.length():
		var code := text.unicode_at(i)
		if code > 32:
			characters[code] = true


func _data_files(folder: String) -> Array:
	var result: Array = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			result.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		result.append_array(_data_files(folder.path_join(sub)))
	return result


func _files(folder: String) -> Array[String]:
	var result: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd") or file.ends_with(".tscn"):
			result.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		result.append_array(_files(folder.path_join(sub)))
	return result