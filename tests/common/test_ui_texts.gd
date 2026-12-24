extends GdUnitTestSuite
## Auditoria dos textos (Story 4.11): o ui.csv está íntegro, toda chave usada no
## código existe nele, nenhuma tela escreve texto fixo e o vermelho-serpente
## (só do vilão, que ainda não chegou) não aparece. Lê os fontes: uma tela nova
## que esqueça o tr() quebra aqui.

const CSV_PATH := "res://data/localization/ui.csv"
const HEADER := ["keys", "pt_BR", "en", "it"]
const KEY_DIRS := ["res://scenes", "res://systems", "res://common", "res://resources"]

## Inícios de chave completados em tempo de execução que não terminam em "_", "."
## nem em "%d". Cada um só vale se alguma chave do CSV começa por ele + "_".
const KEY_PREFIXES: Array[String] = [
	## lesson_flow.gd: + "_XP", "_MAX" ou "_BARE".
	"LESSON_FLOW.QUIZ",
	"LESSON_FLOW.TRAINING_WON",
	"LESSON_FLOW.TRAINING_LOST",
]

## Criadores de controle do projeto e a posição do argumento que é o texto. Os
## outros argumentos (tamanho, chave de foco, id) não vão para a tela.
const TEXT_ARGUMENT := {
	"make_button": 0, "_make_button": 0, "_button": 0, "_label": 0, "_make_label": 0,
	"_muted_label": 0, "add_item": 0,
	"_add_menu_button": 1, "_add_section_header": 1, "_add_stat_bar": 1,
}

## Textos fixos aceitos em scenes/, um a um, com o motivo.
const FIXED_TEXT_ALLOWED := {
	## Nome próprio do jogo: não se traduz.
	"School Tamers": "main_menu.gd",
}


# --- CSV ---

func test_csv_header() -> void:
	assert_array(_rows()[0]).is_equal(HEADER)


func test_csv_rows_have_four_columns_unique_key_and_portuguese() -> void:
	var rows := _rows()
	var seen := {}
	var problems: Array[String] = []
	var key_format := RegEx.create_from_string("^[A-Z][A-Z0-9_]*(\\.[A-Z0-9_]+)+$")
	for i in range(1, rows.size()):
		var row: PackedStringArray = rows[i]
		var key := row[0]
		if row.size() != HEADER.size():
			problems.append("%s: %d colunas" % [key, row.size()])
			continue
		if key_format.search(key) == null:
			problems.append("%s: formato de chave" % key)
		if seen.has(key):
			problems.append("%s: repetida" % key)
		seen[key] = true
		if row[1].strip_edges().is_empty():
			problems.append("%s: pt_BR vazio" % key)
	assert_array(problems).is_empty()
	assert_int(seen.size()).is_greater(500)


# --- Chaves usadas ---

func test_keys_used_in_code_exist_in_csv() -> void:
	var keys := _keys()
	var literal := RegEx.create_from_string("^[A-Z][A-Z0-9_]*\\.([A-Z0-9_.]|%d|%s)*$")
	var missing: Array[String] = []
	var checked := 0
	for dir: String in KEY_DIRS:
		for path in _files(dir, [".gd"]):
			for found in _literals(_strip_comments(FileAccess.get_file_as_string(path))):
				if literal.search(found) == null:
					continue
				checked += 1
				if not _key_is_known(found, keys):
					missing.append("%s: %s" % [path, found])
	assert_array(missing).is_empty()
	assert_int(checked).is_greater(100)


func test_unknown_key_is_not_accepted() -> void:
	var keys := _keys()
	assert_bool(_key_is_known("SHOP.EXI", keys)).is_false()
	assert_bool(_key_is_known("SHOP.NAO_EXISTE_", keys)).is_false()
	assert_bool(_key_is_known("SHOP.EXIT", keys)).is_true()
	assert_bool(_key_is_known("INCUBATOR.TYPE_%d", keys)).is_true()


## Famílias montadas por número ou id: a chave de cada membro tem de existir.
func test_key_families_are_complete() -> void:
	var wanted: Array[String] = []
	for type: int in CreatureType.Type.values():
		wanted.append("INCUBATOR.TYPE_%d" % type)
	for species_id: StringName in StarterEggs.EGG_SPECIES:
		wanted.append("EGG.SPECIES_" + String(species_id).to_upper())
	for attribute: String in CombatAttributes.AttributeType.keys():
		wanted.append("ATTR." + attribute)
	for category: int in DamageType.Category.values():
		wanted.append("DAMAGE.CATEGORY_%d" % category)
	for section: StringName in Shop.SECTION_IDS:
		wanted.append("SHOP.SECTION_" + String(section).to_upper())
	for pool: String in ["mana", "ki", "usos", "runas", "bruxarias", "feiticarias"]:
		wanted.append("RESOURCE." + pool.to_upper())
	var keys := _keys()
	var missing: Array[String] = []
	for key in wanted:
		if not keys.has(key):
			missing.append(key)
	assert_array(missing).is_empty()


# --- Texto fixo ---

func test_scenes_have_no_fixed_text() -> void:
	var problems: Array[String] = []
	for path in _files("res://scenes", [".gd"]):
		for text in _fixed_texts(FileAccess.get_file_as_string(path)):
			if FIXED_TEXT_ALLOWED.get(text, "") != path.get_file():
				problems.append("%s: \"%s\"" % [path, text])
	assert_array(problems).is_empty()


func test_fixed_text_detector_accuses_bad_code() -> void:
	var bad := "\n".join([
		"label.text = \"Opcoes\"",
		"title = \"Bolsa\" if swap else tr(\"BAG.TITLE\")",
		"edit.placeholder_text = \"Nome\" # comentário",
		"button.tooltip_text += \" (%d reserva)\" % reserve",
		"var b := make_button(\"Fechar\")",
		"_body.add_child(_label(\"Atributos\", 14))",
		"_add_menu_button(buttons, \"Jogar\", callback)",
		"picker.add_item(",
		"\t\"Nenhum\", 0)",
	])
	assert_array(_fixed_texts(bad)).contains_exactly(
		["Opcoes", "Bolsa", "Nome", " (%d reserva)", "Fechar", "Atributos", "Jogar", "Nenhum"])


func test_fixed_text_detector_accepts_translated_code() -> void:
	var good := "\n".join([
		"label.text = tr(\"MENU.OPTIONS\")",
		"label.text = tr(\"SHEET.XP\").format({\"level\": level})",
		"label.text = \"%s: %+d\" % [tr(ATTR_KEYS[attr]), value]",
		"label.text = \"\\n\".join(lines)",
		"label.text = String(data[\"date\"]) # \"Texto em comentário\"",
		"if label.text == \"Sim\":",
		"button.text = _t(\"COMMON.OK\")",
		"var k := _label(tr(\"EGG.SPECIES_\" + id), style[\"ink\"])",
		"_next = _button(\"\", _on_next_pressed, \"nav_next\")",
	])
	assert_array(_fixed_texts(good)).is_empty()


# --- Vermelho-serpente ---

## Lista de exceções vazia: nenhuma tela de hoje é do vilão.
func test_serpent_red_is_absent() -> void:
	var problems: Array[String] = []
	for dir: String in ["res://scenes", "res://common"]:
		for path in _files(dir, [".gd", ".tscn", ".tres"]):
			if _has_serpent_red(FileAccess.get_file_as_string(path)):
				problems.append(path)
	assert_array(problems).is_empty()


func test_serpent_red_detector() -> void:
	for bad: String in ["Color(\"#C8343E\")", "Color(\"c8343e\")", "Color(0.784, 0.204, 0.243)",
			"Color(0.7843, 0.2039, 0.2431, 1)", "Color8(200, 52, 62)"]:
		assert_bool(_has_serpent_red(bad)).override_failure_message(bad).is_true()
	assert_bool(_has_serpent_red("Color(\"#f2c14e\") Color(0.8, 0.2, 0.2)")).is_false()


# --- Apoio ---

func _rows() -> Array:
	var rows: Array = []
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	while not file.eof_reached():
		var row := file.get_csv_line()
		## Só a linha vazia do fim do arquivo fica de fora.
		if row.size() == 1 and row[0].is_empty() and file.eof_reached():
			break
		rows.append(row)
	return rows


func _keys() -> Dictionary:
	var keys := {}
	for row: PackedStringArray in _rows():
		keys[row[0]] = true
	return keys


func _key_is_known(literal: String, keys: Dictionary) -> bool:
	if keys.has(literal):
		return true
	var prefix := literal.get_slice("%", 0)
	if KEY_PREFIXES.has(literal):
		prefix += "_"
	elif not (prefix.ends_with("_") or prefix.ends_with(".")):
		return false
	return keys.keys().any(func(key: String) -> bool: return key.begins_with(prefix))


func _files(dir: String, extensions: Array) -> Array[String]:
	var found: Array[String] = []
	for sub in DirAccess.get_directories_at(dir):
		found.append_array(_files(dir.path_join(sub), extensions))
	for file in DirAccess.get_files_at(dir):
		if extensions.any(func(ext: String) -> bool: return file.ends_with(ext)):
			found.append(dir.path_join(file))
	return found


## O código sem os comentários; um "#" dentro de string (cor) fica.
func _strip_comments(code: String) -> String:
	var strings_or_comment := RegEx.create_from_string("(\"(?:\\\\.|[^\"\\\\\\n])*\")|#[^\\n]*")
	return strings_or_comment.sub(code, "$1", true)


func _literals(code: String) -> Array[String]:
	var found: Array[String] = []
	for result in RegEx.create_from_string("\"((?:\\\\.|[^\"\\\\\\n])*)\"").search_all(code):
		found.append(result.get_string(1))
	return found


## Literais com letras atribuídos a text/title/tooltip_text/placeholder_text ou
## passados aos criadores de botão e rótulo. Ficam de fora o que está dentro de
## tr(), as chaves de dicionário, os índices e as marcas de formato.
func _fixed_texts(code: String) -> Array[String]:
	var clean := _strip_comments(code)
	var sink := RegEx.create_from_string(
		"(?:\\b(?:text|title|tooltip_text|placeholder_text)[ \\t]*\\+?=(?!=)|\\b(%s)\\()" % "|".join(TEXT_ARGUMENT.keys()))
	var found: Array[String] = []
	for result in sink.search_all(clean):
		## Declaração de função não é chamada.
		if clean.substr(0, result.get_start()).ends_with("func "):
			continue
		## Sem nome de função = atribuição (-1: a expressão inteira).
		var argument: int = TEXT_ARGUMENT.get(result.get_string(1), -1)
		found.append_array(_texts_in_expression(clean, result.get_end(), argument))
	return found


## Anda pela expressão a partir de `from`, até o fim da linha (atribuição,
## `argument` -1) ou até o fim do argumento de número `argument` da chamada,
## seguindo parênteses abertos por várias linhas.
func _texts_in_expression(code: String, from: int, argument: int) -> Array[String]:
	var token := RegEx.create_from_string(
		"\"((?:\\\\.|[^\"\\\\\\n])*)\"|([A-Za-z_][A-Za-z0-9_]*)?([(\\[{])|([)\\]}])|(\\n)|(,)")
	var found: Array[String] = []
	var open: Array[String] = []
	var is_call := argument >= 0
	var position := 0
	for result in token.search_all(code, from):
		if not result.get_string(3).is_empty():
			open.append(result.get_string(2) + result.get_string(3))
		elif not result.get_string(4).is_empty():
			if open.is_empty():
				break
			open.pop_back()
		elif not result.get_string(5).is_empty():
			if open.is_empty() and not is_call:
				break
		elif not result.get_string(6).is_empty():
			if open.is_empty() and is_call:
				position += 1
				if position > argument:
					break
		elif not is_call or position == argument:
			var text := result.get_string(1)
			var translated := open.any(func(opener: String) -> bool:
				return opener in ["tr(", "translate(", "_t(", "get("] or opener.ends_with("["))
			var dict_key := code.substr(result.get_end()).strip_edges(true, false).begins_with(":")
			var node_name := code.substr(0, result.get_start()).ends_with("&")
			if not translated and not dict_key and not node_name and _has_letters(text):
				found.append(text)
	return found


func _has_letters(text: String) -> bool:
	var marks := RegEx.create_from_string("\\\\.|%[+\\-0-9.]*[a-z]|\\{[A-Za-z_]*\\}")
	return RegEx.create_from_string("\\p{L}").search(marks.sub(text, "", true)) != null


func _has_serpent_red(code: String) -> bool:
	if code.to_lower().contains("c8343e"):
		return true
	var wanted := Color8(200, 52, 62)
	for result in RegEx.create_from_string("\\bColor(8?)\\(\\s*([0-9.]+)\\s*,\\s*([0-9.]+)\\s*,\\s*([0-9.]+)").search_all(code):
		var scale := 255.0 if result.get_string(1) == "8" else 1.0
		if absf(result.get_string(2).to_float() / scale - wanted.r) < 0.003 \
				and absf(result.get_string(3).to_float() / scale - wanted.g) < 0.003 \
				and absf(result.get_string(4).to_float() / scale - wanted.b) < 0.003:
			return true
	return false
