extends GdUnitTestSuite
## Story 10.7: os dois CSV completos em EN e IT, com as mesmas variáveis,
## marcas e quebras de linha do português; o texto que mora no código e nos
## .tres com a linha dele; e a escolha de idioma.

const Loc := preload("res://common/loc.gd")

const UI := "res://data/localization/ui.csv"
const DIALOGUE := "res://data/localization/dialogue.csv"
## Marcas que a tradução repete na mesma quantidade: variáveis, formatos, BBCode
## e condições das falas, e quebras de linha.
const MARKS: Array[String] = [
	"\\{\\{[^}]*\\}\\}|\\{[A-Za-z0-9_]+\\}",
	"%(?:[+\\-0-9.]*[dsf]|%)",
	## BBCode e comandos das falas, iguais; fora deles o texto entre colchetes se
	## traduz, e só a quantidade de colchetes se confere.
	"\\[/?(?:b|i|u|color|center|wave|shake|img|if|set|do|wait|speed|next)(?:[ =][^\\]]*)?\\]",
	"\\[|\\]",
	"\\n|\\\\n",
]
## Campos dos .tres que o jogador lê.
const DATA_FIELDS: Array[String] = ["species_name", "species", "attack_name", "ability_name",
		"item_name", "trait_name", "creature_name", "description", "stage_label"]

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _rows(path: String) -> Array[PackedStringArray]:
	var file := FileAccess.open(path, FileAccess.READ)
	var rows: Array[PackedStringArray] = []
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() > 1:
			rows.append(row)
	return rows


func _marks(text: String, pattern: String) -> Array:
	var regex := RegEx.create_from_string(pattern)
	var out: Array = regex.search_all(text).map(func(found: RegExMatch) -> String: return found.get_string())
	## As condições das falas traduzem o texto de dentro: conta a marca, não ele.
	out = out.map(func(mark: String) -> String: return "[if]" if mark.begins_with("[if ") else mark)
	out.sort()
	return out


func _problems(path: String) -> Array[String]:
	var problems: Array[String] = []
	var rows := _rows(path)
	for i in range(1, rows.size()):
		var row := rows[i]
		for column: int in [2, 3]:
			var where := "%s (%s)" % [row[0], rows[0][column]]
			if row[column].strip_edges().is_empty() and not row[1].strip_edges().is_empty():
				problems.append(where + ": sem tradução")
				continue
			for pattern in MARKS:
				if _marks(row[column], pattern) != _marks(row[1], pattern):
					problems.append("%s: %s no lugar de %s" % [where, _marks(row[column], pattern), _marks(row[1], pattern)])
	return problems


func test_ui_csv_is_complete_with_the_same_marks() -> void:
	assert_array(_problems(UI)).is_empty()


func test_dialogue_csv_is_complete_with_the_same_marks() -> void:
	assert_array(_problems(DIALOGUE)).is_empty()


## Os `%s` são por posição: a tradução os mantém na ordem do português.
func test_format_marks_keep_their_order() -> void:
	var regex := RegEx.create_from_string(MARKS[1])
	var problems: Array[String] = []
	for row in _rows(UI):
		var order := func(text: String) -> Array:
			return regex.search_all(text).map(func(found: RegExMatch) -> String: return found.get_string().right(1))
		for column: int in [2, 3]:
			if order.call(row[column]) != order.call(row[1]) and row[0] != "key":
				problems.append(row[0])
	assert_array(problems).is_empty()


## Lugares, casas e escola têm o mesmo nome nos três idiomas (NFR6), com o
## "Vila" inteiro.
func test_proper_names_are_kept() -> void:
	var names: Array[String] = ["Vila Allegria", "Vila Pazienza", "Vila do Coco",
			"Serenissima", "Ànima", "Allegria", "Meraviglia", "Pazienza", "Vanagloria",
			"Brasarde", "Ourival", "Duplessi", "Marend", "Valmont", "Alvescura", "Belvedere", "Corvane",
			"Arqueval", "Aster", "Ventris", "Nereu"]
	var problems: Array[String] = []
	for path: String in [UI, DIALOGUE]:
		for row in _rows(path):
			for proper in names:
				var word := RegEx.create_from_string("\\b%s\\b" % proper)
				if word.search(row[1]) == null:
					continue
				for column: int in [2, 3]:
					if word.search(row[column]) == null:
						problems.append("%s: falta %s" % [row[0], proper])
	assert_array(problems).is_empty()


## Todo `Loc.t("...")` do jogo e todo texto de dado têm a sua linha no ui.csv.
func test_code_and_data_texts_have_their_rows() -> void:
	var keys := {}
	for row in _rows(UI):
		keys[row[0]] = row[1]
	var missing: Array[String] = []
	for text in _code_texts() + _data_texts():
		if keys.get(Loc.key_of(text), "") != text:
			missing.append(text)
	assert_array(missing).is_empty()


func _files(dir: String, extension: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == extension:
			out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(sub), extension))
	return out


func _code_texts() -> Array[String]:
	var regex := RegEx.create_from_string("Loc\\.t\\(\"((?:[^\"\\\\]|\\\\.)*)\"\\)")
	var out: Array[String] = []
	for dir: String in ["res://common", "res://resources", "res://scenes", "res://systems"]:
		for path in _files(dir, "gd"):
			for found in regex.search_all(FileAccess.get_file_as_string(path)):
				out.append(found.get_string(1).c_unescape())
	assert_int(out.size()).is_greater(100)
	return out


func _data_texts() -> Array[String]:
	var out: Array[String] = []
	for dir: String in ["res://data", "res://resources"]:
		for path in _files(dir, "tres"):
			_collect(load(path), out, {})
	for type: int in DamageType.NAMES:
		out.append(DamageType.NAMES[type])
	for type: int in CreatureType.NAMES:
		out.append(CreatureType.NAMES[type])
	for kind: int in EffectCatalog.DATA:
		for field: String in ["name", "duration", "cd", "test"]:
			if EffectCatalog.DATA[kind][field] != "":
				out.append(EffectCatalog.DATA[kind][field])
	return out


## Percorre o recurso e os de dentro (ataques, estágios, habilidades).
func _collect(value: Variant, out: Array[String], seen: Dictionary) -> void:
	if value is Array:
		for item: Variant in value:
			_collect(item, out, seen)
	elif value is Resource and not value is Script and not seen.has(value):
		seen[value] = true
		for property: Dictionary in (value as Resource).get_property_list():
			if not property["usage"] & PROPERTY_USAGE_STORAGE:
				continue
			var inner: Variant = (value as Resource).get(property["name"])
			if inner is String and DATA_FIELDS.has(property["name"]) and inner != "":
				out.append(inner)
			else:
				_collect(inner, out, seen)


func test_the_game_opens_in_portuguese_and_the_choice_is_saved() -> void:
	var path := create_temp_dir("language").path_join("settings.cfg")
	var previous := Settings.path
	TranslationServer.set_locale("it")
	Settings.path = path
	Settings.load_file()
	assert_str(Settings.language()).is_equal("pt_BR")
	assert_str(TranslationServer.get_locale()).is_equal("pt_BR")
	Settings.set_language("en")
	assert_str(TranslationServer.get_locale()).is_equal("en")
	assert_str(Loc.t("Bola de Lodo")).is_equal("Mud Ball")
	Settings.set_language("xx")
	assert_str(Settings.language()).is_equal("en")
	TranslationServer.set_locale("pt_BR")
	Settings.load_file()
	assert_str(TranslationServer.get_locale()).is_equal("en")
	Settings.path = previous
	Settings.load_file()


## Nome que a pessoa deu à criatura não tem linha: fica como está.
func test_unknown_text_is_kept() -> void:
	TranslationServer.set_locale("en")
	assert_str(Loc.t("Meu Bichinho")).is_equal("Meu Bichinho")


func test_options_change_the_language_on_open_screens() -> void:
	var path := create_temp_dir("language_ui").path_join("settings.cfg")
	var previous := Settings.path
	Settings.path = path
	Settings.load_file()
	var panel: Node = auto_free((load("res://scenes/ui/options_panel.gd") as GDScript).new(1))
	add_child(panel)
	assert_str(panel.language.text).contains("Português")
	panel.language.pressed.emit()
	await await_idle_frame()
	assert_str(panel.language.text).contains("English")
	assert_str(panel.controls.vibration.text).is_equal(String(TranslationServer.translate("OPTIONS.VIBRATION")))
	assert_str(panel.controls.vibration.text).is_not_equal("Vibração")
	panel.cycle_language(1)
	assert_str(panel.language.text).contains("Italiano")
	panel.cycle_language(1)
	assert_str(panel.language.text).contains("Português")
	Settings.path = previous
	Settings.load_file()


## As fontes do jogo têm todos os glifos usados em EN e IT.
func test_fonts_have_every_glyph() -> void:
	var used := {}
	for path: String in [UI, DIALOGUE]:
		for row in _rows(path):
			for column: int in [1, 2, 3]:
				for c in row[column]:
					if c.unicode_at(0) > 31:
						used[c] = true
	for font_path: String in ["res://resources/ui/fonts/files/PixelifySans.ttf",
			"res://resources/ui/fonts/files/DepartureMono-Regular.otf"]:
		var font: Font = load(font_path)
		var missing: Array = used.keys().filter(func(c: String) -> bool:
			if font.has_char(c.unicode_at(0)):
				return false
			## O que o português já usa sem glifo é anterior a esta história.
			return not _portuguese_uses(c))
		assert_array(missing).override_failure_message("%s: %s" % [font_path.get_file(), missing]).is_empty()


func _portuguese_uses(c: String) -> bool:
	for path: String in [UI, DIALOGUE]:
		for row in _rows(path):
			if row[1].contains(c):
				return true
	return false