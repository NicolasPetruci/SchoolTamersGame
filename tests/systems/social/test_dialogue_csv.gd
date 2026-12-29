extends GdUnitTestSuite
## Tradução das falas (Story 6.1): o dialogue.csv em dia com os .dialogue, as
## traduções preenchidas preservadas e o addon achando o texto pelo id.

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _text(rows: Array) -> String:
	return "\n".join(rows.map(func(row: PackedStringArray) -> String: return "|".join(row)))


## Falhou? Rode tools/export_dialogue_csv.gd e importe o projeto.
func test_csv_is_up_to_date() -> void:
	var current := DialogueCsv.read_rows()
	assert_str(_text(current)).is_equal(_text(DialogueCsv.build_rows(DialogueCsv.DIALOGUE_DIR, current)))
	assert_int(current.size()).is_greater(30)
	assert_array(Array(current[0])).contains_exactly(["keys", "pt_BR", "en", "it"])
	assert_str(FileAccess.get_file_as_string(DialogueCsv.CSV_PATH)).not_contains("\r")


func test_every_id_has_one_row() -> void:
	var rows := DialogueCsv.build_rows()
	var keys := {}
	for i in range(1, rows.size()):
		keys[rows[i][0]] = true
	assert_int(keys.size()).is_equal(rows.size() - 1)
	var total := 0
	for npc in ContentDB.npcs():
		total += DialogueCatalog.static_ids(npc.dialogue.lines).size()
	assert_int(keys.size()).is_equal(total)


func test_export_keeps_filled_translations_and_drops_old_keys() -> void:
	var existing: Array = [
		PackedStringArray(["keys", "pt_BR", "en", "it", "_nota"]),
		PackedStringArray(["TEO_MALAQUIAS_N1_1_B", "velho", "I'm Teo.", "Sono Teo.", "ok"]),
		PackedStringArray(["SAIU_DOS_DIALOGOS", "x", "y", "z", ""]),
	]
	var rows := DialogueCsv.build_rows(DialogueCsv.DIALOGUE_DIR, existing)
	var found: Array = rows.filter(func(r: PackedStringArray) -> bool: return r[0] == "TEO_MALAQUIAS_N1_1_B")
	assert_array(Array(found[0])).contains_exactly(["TEO_MALAQUIAS_N1_1_B", "Sou o Teo. Trabalho na loja pra pagar a bolsa.", "I'm Teo.", "Sono Teo.", "ok"])
	assert_bool(rows.any(func(r: PackedStringArray) -> bool: return r[0] == "SAIU_DOS_DIALOGOS")).is_false()
	var path := create_temp_dir("dialogue_csv").path_join("d.csv")
	assert_int(DialogueCsv.write_rows(rows, path)).is_equal(OK)
	assert_str(_text(DialogueCsv.read_rows(path))).is_equal(_text(rows))


func test_addon_finds_the_translation_by_id() -> void:
	var translation: Translation = load("res://data/localization/dialogue.pt_BR.translation")
	assert_str(translation.get_message(&"TEO_MALAQUIAS_N1_1_B")).is_equal("Sou o Teo. Trabalho na loja pra pagar a bolsa.")
	assert_bool("res://data/localization/dialogue.pt_BR.translation" in ProjectSettings.get_setting("internationalization/locale/translations")).is_true()
	## O italiano do CSV prova que o texto vem do catálogo, pelo id.
	TranslationServer.set_locale("it")
	var italian: Translation = load("res://data/localization/dialogue.it.translation")
	var expected := String(italian.get_message(&"TEO_MALAQUIAS_N1_1_B"))
	assert_str(expected).is_not_empty().is_not_equal("Sou o Teo. Trabalho na loja pra pagar a bolsa.")
	var dialogue := ContentDB.npc(&"teo_malaquias").dialogue
	var key := "n1_1"
	var line: DialogueLine
	for i in 2:
		line = await dialogue.get_next_dialogue_line(key, [DialogueContext.from_player(null)])
		key = line.next_id
	assert_str(line.text).is_equal(expected)
	## Idioma que o jogo não tem cai no pt_BR.
	TranslationServer.set_locale("fr")
	line = await dialogue.get_next_dialogue_line("n1_2", [DialogueContext.from_player(null)])
	assert_str(line.text).is_equal("Voltou! Cliente fiel é o melhor amigo de um bolsista.")
