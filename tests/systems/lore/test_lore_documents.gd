extends GdUnitTestSuite
## Story 10.6: os 10 documentos como dado, a regra de achar (um por lugar por dia),
## a contagem, o documento 10 e o save.

const LoreDocuments := preload("res://systems/lore/lore_documents.gd")
const DocumentScript := preload("res://resources/document/lore_document_data.gd")
const Serializer := preload("res://systems/save/save_serializer.gd")

## Número, id e lugar da tabela "Found Documents" ("" = chega sem lugar). As Salas
## fazem o papel da Sala de Ciências Naturais, que não existe no mapa.
const TABLE := [
	[1, &"bilhete_dos_pais", &""],
	[2, &"carta_do_mes", &""],
	[3, &"cronica_primeira_guerra", &"library"],
	[4, &"cronica_segunda_guerra", &"library"],
	[5, &"diario_umile_1", &"library"],
	[6, &"diario_umile_2", &"observatory"],
	[7, &"ata_de_fundacao", &"principal"],
	[8, &"manual_do_domador", &"shop"],
	[9, &"anotacoes_de_sadal", &"classrooms"],
	[10, &"bilhete_amassado", &""],
]

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func test_the_ten_documents_of_the_table_exist_in_order() -> void:
	var docs := ContentDB.lore_documents()
	assert_int(docs.size()).is_equal(10)
	for i in TABLE.size():
		assert_int(docs[i].number).is_equal(TABLE[i][0])
		assert_str(String(docs[i].id)).is_equal(String(TABLE[i][1]))
		assert_str(String(docs[i].place)).is_equal(String(TABLE[i][2]))


func test_content_is_valid_and_bad_content_is_refused() -> void:
	assert_array(Array(ContentDB.validate_documents(ContentDB.DOCUMENTS_DIR))).is_empty()
	var errors := "\n".join(ContentDB.validate_documents("res://tests/fixtures/content/documents_bad/"))
	assert_str(errors).contains("numero 11")
	assert_str(errors).contains("lugar 'porao' nao existe")
	assert_str(errors).contains("DOCS.NAO_EXISTE.TITLE")


func test_texts_have_80_to_160_words() -> void:
	var words := RegEx.create_from_string("[\\p{L}\\p{N}{}]+(?:[-’'][\\p{L}\\p{N}]+)*")
	for doc: DocumentScript in ContentDB.lore_documents():
		if doc.text_key == "":
			continue
		var count := words.search_all(String(TranslationServer.translate(doc.text_key))).size()
		assert_int(count).override_failure_message("%s: %d palavras" % [doc.id, count]).is_between(80, 160)


func test_the_secrets_are_not_written() -> void:
	for doc: DocumentScript in ContentDB.lore_documents():
		if doc.text_key == "":
			continue
		var text := String(TranslationServer.translate(doc.text_key)).to_lower()
		for secret: String in ["ezequiel", "asclepon", "ofídia", "ofidia", "serpent"]:
			assert_bool(text.contains(secret)).override_failure_message("%s diz '%s'" % [doc.id, secret]).is_false()


func test_each_place_document_is_collected_once_in_its_place() -> void:
	for row: Array in TABLE:
		if row[2] == &"":
			continue
		var data := PlayerData.new()
		## Dias passados até chegar a vez dele no lugar.
		for i in 3:
			var due := LoreDocuments.pending_at(data, row[2])
			if due.id == row[1]:
				break
			assert_bool(LoreDocuments.collect(data, due.id)).is_true()
			data.calendar.day += 1
		assert_str(String(LoreDocuments.pending_at(data, row[2]).id)).is_equal(String(row[1]))
		assert_bool(LoreDocuments.is_found(data, row[1])).is_false()
		assert_bool(LoreDocuments.collect(data, row[1])).is_true()
		assert_bool(LoreDocuments.is_found(data, row[1])).is_true()
		assert_bool(LoreDocuments.collect(data, row[1])).is_false()


func test_the_library_gives_one_per_day_and_keeps_the_others_waiting() -> void:
	var data := PlayerData.new()
	assert_bool(LoreDocuments.collect(data, &"diario_umile_1")).is_false()
	assert_bool(LoreDocuments.collect(data, &"cronica_primeira_guerra")).is_true()
	assert_object(LoreDocuments.pending_at(data, &"library")).is_null()
	data.calendar.period = CalendarState.Period.NOITE
	assert_object(LoreDocuments.pending_at(data, &"library")).is_null()
	## Semanas depois o próximo continua lá.
	data.calendar.day = 40
	assert_str(String(LoreDocuments.pending_at(data, &"library").id)).is_equal("cronica_segunda_guerra")
	assert_bool(LoreDocuments.collect(data, &"cronica_segunda_guerra")).is_true()
	data.calendar.day = 41
	assert_bool(LoreDocuments.collect(data, &"diario_umile_1")).is_true()
	data.calendar.day = 90
	assert_object(LoreDocuments.pending_at(data, &"library")).is_null()


func test_collecting_gives_nothing_but_the_record() -> void:
	var data := PlayerData.new()
	var before := Serializer.player_to_dict(data)
	LoreDocuments.collect(data, &"manual_do_domador")
	var after := Serializer.player_to_dict(data)
	before.erase("documents")
	after.erase("documents")
	assert_dict(after).is_equal(before)


func test_letters_count_without_being_copied() -> void:
	var data := PlayerData.new()
	assert_int(LoreDocuments.found(data).size()).is_equal(0)
	ParentsMail.deliver_farewell(data)
	assert_int(LoreDocuments.found(data).size()).is_equal(1)
	ParentsMail.on_month_ended(data, 1)
	ParentsMail.on_month_ended(data, 2)
	assert_int(LoreDocuments.found(data).size()).is_equal(2)
	assert_dict(data.documents).is_empty()
	assert_int(LoreDocuments.total()).is_equal(10)


func test_the_crumpled_note_is_delivered_once_by_the_story() -> void:
	var data := PlayerData.new()
	assert_object(LoreDocuments.pending_at(data, &"incubators")).is_null()
	assert_bool(LoreDocuments.deliver_crumpled_note(data)).is_true()
	assert_bool(LoreDocuments.is_found(data, &"bilhete_amassado")).is_true()
	assert_bool(LoreDocuments.deliver_crumpled_note(data)).is_false()


func test_save_keeps_the_documents() -> void:
	var data := PlayerData.new()
	data.calendar.day = 5
	LoreDocuments.collect(data, &"ata_de_fundacao")
	var json: Dictionary = JSON.parse_string(JSON.stringify(Serializer.player_to_dict(data)))
	var loaded := Serializer.player_from_dict(json)
	assert_bool(LoreDocuments.is_found(loaded, &"ata_de_fundacao")).is_true()
	assert_int(loaded.documents[&"ata_de_fundacao"]).is_equal(5)


func test_old_save_and_unknown_ids_open() -> void:
	var saved := Serializer.player_to_dict(PlayerData.new())
	saved.erase("documents")
	assert_dict(Serializer.player_from_dict(saved).documents).is_empty()
	saved["documents"] = {"nao_existe": 1, "manual_do_domador": "lixo", "": 2}
	var loaded := Serializer.player_from_dict(saved)
	assert_array(loaded.documents.keys()).is_equal([&"manual_do_domador"])
	assert_int(loaded.documents[&"manual_do_domador"]).is_equal(1)
	saved["documents"] = "lixo"
	assert_dict(Serializer.player_from_dict(saved).documents).is_empty()
