extends GdUnitTestSuite
## Story 10.6 na tela: o brilho e a oferta em cada lugar do hub (sem tirar o que o
## lugar já fazia), a leitura no papel e a Biblioteca, nos três tamanhos de texto e
## nas três janelas. Textos em pt-BR fixos.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const HubScript := preload("res://scenes/school/school_hub.gd")
const NotebookUiScript := preload("res://scenes/notebook/notebook_ui.gd")
const DocumentUiScript := preload("res://scenes/lore/document_ui.gd")
const DocumentScript := preload("res://resources/document/lore_document_data.gd")
const SIZES: Array[Vector2i] = [Vector2i(640, 360), Vector2i(680, 384), Vector2i(683, 384)]

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_path := ""
var _previous_beats: Variant = null
var _saved_tab := 0
var _saved_cursors := {}
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_path = Settings.path
	Settings.path = "user://test_settings_documents.cfg"
	Settings.load_file()
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	var no_beats: Array[StoryBeatData] = []
	StoryDirector.beats_override = no_beats
	_saved_tab = GameState.notebook_tab
	_saved_cursors = GameState.notebook_cursors.duplicate()
	GameState.notebook_cursors = {}
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)
	GameState.player = _player


func after_test() -> void:
	DirAccess.remove_absolute(Settings.path)
	Settings.path = _previous_path
	Settings.load_file()
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	GameState.notebook_tab = _saved_tab
	GameState.notebook_cursors = _saved_cursors
	StoryDirector.beats_override = _previous_beats


func _hub() -> HubScript:
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: HubScript = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _settle() -> void:
	for i in 4:
		await get_tree().process_frame


func _dialog() -> ChoiceDialog:
	for node in get_tree().get_nodes_in_group(&"overworld_dialog"):
		if not node.is_queued_for_deletion():
			return node
	return null


func _texts(dialog: ChoiceDialog) -> Array:
	return dialog.buttons().map(func(b: Button) -> String: return b.text)


func _push(viewport: Viewport, action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		viewport.push_input(event)


func _glints(hub: HubScript) -> Array:
	return HubScript.PLACES.keys().filter(func(id: StringName) -> bool:
		var place := hub.place_node(id)
		return place.has_method("has_glint") and place.has_glint())


func test_only_the_places_with_a_document_shine() -> void:
	var hub := _hub()
	assert_array(_glints(hub)).contains_exactly_in_any_order(
			[&"library", &"observatory", &"principal", &"shop", &"classrooms"])


func test_closed_places_offer_the_document_and_later_keeps_it() -> void:
	var hub := _hub()
	await _settle()
	for row: Array in [[&"library", &"cronica_primeira_guerra", "Biblioteca", "Ler a crônica"],
			[&"observatory", &"diario_umile_2", "Observatório", "Ler a página"],
			[&"principal", &"ata_de_fundacao", "Direção", "Ler a ata"]]:
		hub._on_place_open_requested(row[0])
		var dialog := _dialog()
		assert_str(dialog.text()).contains("%s: ainda está fechado." % row[2])
		assert_array(_texts(dialog)).is_equal([row[3], "Agora não"])
		_push(dialog.get_viewport(), &"ui_cancel")
		await _settle()
		assert_bool(_player.documents.has(row[1])).is_false()
		hub._on_place_open_requested(row[0])
		_push(hub.get_viewport(), &"ui_accept")
		await _settle()
		assert_bool(_player.documents.has(row[1])).is_true()
		assert_bool(hub.document_ui().is_open()).is_true()
		assert_bool(hub.place_node(row[0]).has_glint()).is_false()
		_push(hub.get_viewport(), &"ui_cancel")
		await _settle()
		## Hoje não há outro: o lugar volta ao aviso de sempre.
		hub._on_place_open_requested(row[0])
		assert_array(_texts(_dialog())).is_equal(["OK"])
		_dialog().cancel()
		await _settle()


func test_the_shine_comes_back_the_next_day() -> void:
	var hub := _hub()
	await _settle()
	_player.documents[&"cronica_primeira_guerra"] = _player.calendar.day
	hub._refresh_document_glints()
	assert_bool(hub.place_node(&"library").has_glint()).is_false()
	Calendar.advance_to_next_day(_player)
	await _settle()
	assert_bool(hub.place_node(&"library").has_glint()).is_true()


func test_the_shop_still_opens_and_has_the_manual_as_one_more_button() -> void:
	var hub := _hub()
	await _settle()
	hub._on_place_open_requested(&"shop")
	var shop := hub.shop_ui
	assert_bool(shop.is_open()).is_true()
	assert_bool(shop.extra_button().visible).is_true()
	assert_str(shop.extra_button().text).is_equal("Folhear o manual")
	await _settle()
	shop.extra_button().pressed.emit()
	assert_bool(hub.document_ui().is_open()).is_true()
	assert_str(hub.document_ui().title_text()).is_equal("Manual do Domador: A Lei das Criaturas")
	assert_bool(shop.extra_button().visible).is_false()
	_push(hub.get_viewport(), &"ui_cancel")
	await _settle()
	assert_bool(shop.is_open()).is_true()
	assert_object(shop.get_viewport().gui_get_focus_owner()).is_same(shop.rows()[0])
	shop.close()
	await _settle()
	hub._on_place_open_requested(&"shop")
	assert_bool(shop.extra_button().visible).is_false()


func test_the_classrooms_keep_their_choices_and_gain_the_notes() -> void:
	var hub := _hub()
	await _settle()
	hub._on_place_open_requested(&"classrooms")
	assert_array(_texts(_dialog())).is_equal(["OK", "Ler as anotações"])
	_dialog().buttons()[1].grab_focus()
	_push(hub.get_viewport(), &"ui_accept")
	await _settle()
	assert_bool(_player.documents.has(&"anotacoes_de_sadal")).is_true()
	assert_bool(hub.document_ui().is_open()).is_true()


func _viewport(size: Vector2i) -> SubViewport:
	var sub: SubViewport = auto_free(SubViewport.new())
	sub.size = size
	add_child(sub)
	return sub


func test_every_paper_fits_in_the_three_windows_and_text_sizes() -> void:
	for level in 3:
		Access.set_value(&"text_size", level)
		for size in SIZES:
			for doc: DocumentScript in ContentDB.lore_documents():
				if doc.text_key == "":
					continue
				var ui: DocumentUiScript = DocumentUiScript.new()
				_viewport(size).add_child(ui)
				ui.open_document(doc)
				await _settle()
				var where := "%s %s texto %d" % [doc.id, size, level]
				var area := Rect2(Vector2.ZERO, size)
				for control: Control in [ui.sheet(), ui.close_button(), ui.scroll()]:
					assert_bool(area.encloses(control.get_global_rect())).override_failure_message(
							"%s: %s sai da tela %s" % [where, control.get_class(), control.get_global_rect()]).is_true()
				assert_float(ui.scroll().size.y).override_failure_message(where).is_greater(40.0)
				assert_object(ui.get_viewport().gui_get_focus_owner()).is_same(ui.close_button())
				ui.queue_free()
				await get_tree().process_frame


func test_reading_scrolls_by_keys_and_closes() -> void:
	var sub := _viewport(Vector2i(640, 360))
	var ui: DocumentUiScript = DocumentUiScript.new()
	sub.add_child(ui)
	Access.set_value(&"text_size", 2)
	ui.open_document(ContentDB.lore_document(&"manual_do_domador"))
	await _settle()
	_push(sub, &"ui_down")
	assert_int(ui.scroll().scroll_vertical).is_greater(0)
	_push(sub, &"ui_up")
	assert_int(ui.scroll().scroll_vertical).is_equal(0)
	_push(sub, &"ui_accept")
	assert_bool(ui.is_open()).is_false()


func test_the_scraped_name_is_struck_through() -> void:
	var ui: DocumentUiScript = DocumentUiScript.new()
	_viewport(Vector2i(640, 360)).add_child(ui)
	ui.open_document(ContentDB.lore_document(&"ata_de_fundacao"))
	assert_str(ui.body_bbcode()).contains("[s]░░░░░░░░░░[/s]")
	assert_str(ui.body_bbcode()).not_contains("{raspado}")
	assert_str(ui.body_text()).contains("e ░░░░░░░░░░.")
	assert_int(ui.style()).is_equal(DocumentScript.Style.ATA)


func _library(size: Vector2i) -> Control:
	GameState.notebook_tab = NotebookUiScript.TAB_LIBRARY
	var ui: NotebookUiScript = NotebookUiScript.new()
	_viewport(size).add_child(ui)
	ui.open()
	return ui.library_page()


func _notebook(page: Control) -> NotebookUiScript:
	var node: Node = page
	while not node is NotebookUiScript:
		node = node.get_parent()
	return node


func test_empty_library_shows_the_count_and_blank_slots() -> void:
	var page := _library(Vector2i(640, 360))
	assert_str(page.count_text()).is_equal("Documentos: 0 de 10")
	assert_int(page.empty_slots().size()).is_equal(10)
	for slot: Label in page.empty_slots():
		assert_str(slot.text).is_equal("— — — — —")


func test_library_lists_letters_and_documents_without_telling_the_missing() -> void:
	ParentsMail.deliver_farewell(_player)
	_player.documents[&"ata_de_fundacao"] = 1
	_player.documents[&"cronica_primeira_guerra"] = 1
	var page := _library(Vector2i(640, 360))
	assert_str(page.count_text()).is_equal("Documentos: 3 de 10")
	assert_int(page.empty_slots().size()).is_equal(7)
	var titles: Array = page.rows().map(func(b: Button) -> String: return b.text)
	assert_array(titles).is_equal(["Bilhete dos pais (não lida)", "Crônica da 1ª Grande Guerra", "Ata de fundação"])
	var all_texts := " ".join(page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	assert_str(all_texts).not_contains("Manual")
	assert_str(all_texts).not_contains("Diário")


func test_library_rows_open_the_same_paper_and_focus_returns() -> void:
	ParentsMail.deliver_farewell(_player)
	_player.documents[&"ata_de_fundacao"] = 1
	var page := _library(Vector2i(640, 360))
	var notebook := _notebook(page)
	var sub := notebook.get_viewport()
	_push(sub, &"ui_right")
	_push(sub, &"ui_accept")
	await _settle()
	assert_bool(notebook.document_ui().is_open()).is_true()
	assert_int(notebook.document_ui().style()).is_equal(DocumentScript.Style.BILHETE)
	## Ler aqui não marca a carta como lida.
	assert_bool(_player.mail.letters[0].read).is_false()
	_push(sub, &"ui_cancel")
	await _settle()
	assert_bool(notebook.document_ui().is_open()).is_false()
	assert_bool(notebook.is_open()).is_true()
	assert_object(sub.gui_get_focus_owner()).is_same(page.rows()[0])
	_push(sub, &"ui_down")
	assert_str(page.shown_title()).is_equal("Ata de fundação")
	assert_str(page.shown_text()).contains("Ata · Onde: Direção")
	page.rows()[1].pressed.emit()
	await _settle()
	assert_str(notebook.document_ui().title_text()).is_equal("Ata de fundação")
	notebook.close()
	assert_bool(notebook.document_ui().is_open()).is_false()


func test_full_library_fits_and_the_focus_stays_visible() -> void:
	ParentsMail.deliver_farewell(_player)
	ParentsMail.on_month_ended(_player, 1)
	for doc: DocumentScript in ContentDB.lore_documents():
		if doc.source == DocumentScript.Source.PLACE or doc.source == DocumentScript.Source.STORY:
			_player.documents[doc.id] = 1
	for level in 3:
		Access.set_value(&"text_size", level)
		for size in SIZES:
			var page := _library(size)
			var notebook := _notebook(page)
			await _settle()
			assert_str(page.count_text()).is_equal("Documentos: 10 de 10")
			assert_int(page.empty_slots().size()).is_equal(0)
			var list: ScrollContainer = page.find_child("List", true, false)
			var where := "%s texto %d" % [size, level]
			for control: Control in [list, page.text_scroll(), page.find_child("Count", true, false)]:
				assert_bool(notebook.book_rect().grow(0.5).encloses(control.get_global_rect())) \
						.override_failure_message("%s: %s fora do livro" % [where, control.name]).is_true()
			for row: Button in page.rows():
				row.grab_focus()
				await _settle()
				assert_bool(list.get_global_rect().grow(0.5).encloses(row.get_global_rect())) \
						.override_failure_message("%s: foco em '%s' fora da vista %s lista %s" % [where, row.text, row.get_global_rect(), list.get_global_rect()]).is_true()
			notebook.close()
