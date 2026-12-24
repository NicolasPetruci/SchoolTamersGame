extends GdUnitTestSuite
## Aba Criaturas do Caderno (Story 5.6, T4): lista, atributos, espaços, lista de
## peças, equipar e tirar por teclado, controle e mouse.

const NotebookUiScript := preload("res://scenes/notebook/notebook_ui.gd")
const BagPageScript := preload("res://scenes/notebook/bag_page.gd")

var _previous_locale := ""
var _previous_player: PlayerData
var _saved_tab := 0
var _saved_cursors := {}
var _data: PlayerData
var _ui: NotebookUiScript
var _page: Control


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_saved_tab = GameState.notebook_tab
	_saved_cursors = GameState.notebook_cursors.duplicate()
	GameState.notebook_tab = NotebookUiScript.TAB_CREATURES
	GameState.notebook_cursors = {}
	_data = PlayerData.new()
	_data.student = StudentData.new()
	_data.student.student_name = "Lia"
	_data.student.attributes.add_value(CombatAttributes.AttributeType.COMBATE, 3)
	var wolf := CreatureFactory.from_species(&"lobo_negro_do_mar", 3)
	wolf.creature_name = "Fagulha"
	_data.inventory.add_creature(wolf)
	GameState.player = _data


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.notebook_tab = _saved_tab
	GameState.notebook_cursors = _saved_cursors


func _give(id: StringName, amount: int = 1) -> void:
	_data.inventory.add_item(ContentDB.item(id), amount)


func _open(size: Vector2i = Vector2i(1152, 648)) -> void:
	var sub: SubViewport = auto_free(SubViewport.new())
	sub.size = size
	add_child(sub)
	_ui = NotebookUiScript.new()
	sub.add_child(_ui)
	_ui.open()
	_page = _ui.creatures_page()


func _push(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		_ui.get_viewport().push_input(event)


func _joy(index: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = pressed
		_ui.get_viewport().push_input(event)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		_ui.get_viewport().push_input(event)


func _focused() -> Control:
	return _ui.get_viewport().gui_get_focus_owner()


func test_lists_student_and_team_with_attributes_and_slots() -> void:
	_open()
	assert_bool(_page.visible).is_true()
	assert_bool((_ui.find_child("Empty", true, false) as Label).visible).is_false()
	assert_str(_page.holder_rows()[0].text).is_equal("▸ Lia (aluno)")
	assert_str(_page.holder_rows()[1].text).is_equal("Fagulha (Nv 3)")
	assert_array(_page.attribute_texts()).contains(["Combate 3", "Magia 0"])
	var slots: Array = _page.slot_rows().map(func(b: Button) -> String: return b.text)
	assert_array(slots).is_equal(["Armadura: vazio", "Arma principal: vazio", "Arma secundária: vazio",
		"Acessório 1: vazio", "Acessório 2: vazio"])


func test_creature_has_three_slots_and_shows_the_bonus_apart() -> void:
	_data.inventory.tamed_creatures[0].equipment[&"armor"] = &"peitoral_de_escamas"
	var base: int = _data.inventory.tamed_creatures[0].attributes.get_value(CombatAttributes.AttributeType.RESISTENCIA)
	_open()
	_page.holder_rows()[1].grab_focus()
	var slots: Array = _page.slot_rows().map(func(b: Button) -> String: return b.text)
	assert_array(slots).is_equal(["Armadura: Peitoral de escamas", "Arma principal: vazio", "Acessório: vazio"])
	assert_array(_page.attribute_texts()).contains(["Resistência %d (+1)" % base])


func test_keyboard_equips_and_removes_with_focus_back_on_the_slot() -> void:
	_give(&"arpao_de_pesca")
	_open()
	_push(&"ui_right")
	assert_object(_focused()).is_same(_page.holder_rows()[0])
	_push(&"ui_right")
	assert_object(_focused()).is_same(_page.slot_rows()[0])
	_push(&"ui_down")
	_key(KEY_ENTER)
	assert_str(String(_page.choice_slot())).is_equal("main_weapon")
	assert_str(_page.piece_rows()[0].text).is_equal("Arpão de pesca x1 · Combate +1")
	assert_object(_focused()).is_same(_page.piece_rows()[0])
	assert_object(_page.remove_button()).is_null()
	_key(KEY_ENTER)
	assert_str(String(_data.student.equipment[&"main_weapon"])).is_equal("arpao_de_pesca")
	assert_str(String(_page.choice_slot())).is_equal("")
	assert_object(_focused()).is_same(_page.slot_rows()[1])
	assert_str(_page.slot_rows()[1].text).is_equal("Arma principal: Arpão de pesca")
	assert_array(_page.attribute_texts()).contains(["Combate 3 (+1)"])
	_key(KEY_ENTER)
	assert_str(_page.note_text()).is_equal("Nada na Bolsa serve aqui.")
	assert_str(_page.remove_button().text).is_equal("Tirar Arpão de pesca")
	_key(KEY_ENTER)
	assert_dict(_data.student.equipment).is_empty()
	assert_int(_data.inventory.count_of(ContentDB.item(&"arpao_de_pesca"))).is_equal(1)
	assert_object(_focused()).is_same(_page.slot_rows()[1])


func test_controller_a_and_b_walk_every_level() -> void:
	_give(&"garras_de_coral")
	_open()
	_push(&"ui_right")
	_push(&"ui_down")
	_joy(JOY_BUTTON_A)
	assert_object(_focused()).is_same(_page.slot_rows()[0])
	_push(&"ui_down")
	_joy(JOY_BUTTON_A)
	_joy(JOY_BUTTON_B)
	assert_str(String(_page.choice_slot())).is_equal("")
	assert_object(_focused()).is_same(_page.slot_rows()[1])
	_joy(JOY_BUTTON_A)
	_joy(JOY_BUTTON_A)
	assert_str(String(_data.inventory.tamed_creatures[0].equipment[&"main_weapon"])).is_equal("garras_de_coral")
	_joy(JOY_BUTTON_B)
	assert_object(_focused()).is_same(_page.holder_rows()[1])
	_joy(JOY_BUTTON_B)
	assert_object(_focused()).is_same(_ui.tab_buttons()[2])
	_joy(JOY_BUTTON_B)
	assert_bool(_ui.is_open()).is_false()


func test_left_from_the_list_goes_back_to_the_holder() -> void:
	_open()
	_push(&"ui_right")
	_push(&"ui_right")
	_key(KEY_ENTER)
	assert_str(String(_page.choice_slot())).is_equal("armor")
	_push(&"ui_left")
	assert_str(String(_page.choice_slot())).is_equal("")
	assert_object(_focused()).is_same(_page.holder_rows()[0])
	_push(&"ui_left")
	assert_object(_focused()).is_same(_ui.tab_buttons()[2])


func test_focus_stays_inside_the_right_ring() -> void:
	_open()
	_push(&"ui_right")
	_push(&"ui_right")
	_push(&"ui_up")
	assert_object(_focused()).is_same(_page.slot_rows()[4])
	_push(&"ui_down")
	assert_object(_focused()).is_same(_page.slot_rows()[0])


func test_mouse_clicks_equip_and_right_click_goes_back() -> void:
	_give(&"anel_da_mare")
	_open()
	## Passar o mouse sobre a lista não troca a ficha.
	_page.holder_rows()[1].mouse_entered.emit()
	assert_object(_page.holder()).is_same(_data.student)
	_page.slot_rows()[3].pressed.emit()
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	_page.back_button().gui_input.emit(right_click)
	assert_str(String(_page.choice_slot())).is_equal("")
	_page.slot_rows()[3].pressed.emit()
	_page.piece_rows()[0].mouse_entered.emit()
	assert_object(_focused()).is_same(_page.piece_rows()[0])
	_page.piece_rows()[0].pressed.emit()
	assert_str(String(_data.student.equipment[&"accessory_1"])).is_equal("anel_da_mare")
	_page.slot_rows()[3].pressed.emit()
	_page.back_button().pressed.emit()
	assert_str(String(_page.choice_slot())).is_equal("")


func test_chosen_holder_is_remembered() -> void:
	_open()
	_page.holder_rows()[1].pressed.emit()
	_ui.close()
	_ui.open()
	assert_object(_page.holder()).is_same(_data.inventory.tamed_creatures[0])


func test_without_student_only_the_team_shows() -> void:
	_data.student = null
	_open()
	assert_int(_page.holder_rows().size()).is_equal(1)
	assert_int(_page.slot_rows().size()).is_equal(3)


func test_without_anyone_shows_a_note_and_keeps_the_tab_focus() -> void:
	_data.student = null
	_data.inventory.tamed_creatures.clear()
	_open()
	assert_str(_page.note_text()).is_equal("Nenhuma criatura no time.")
	assert_object(_page.first_focus()).is_null()
	assert_object(_focused()).is_same(_ui.tab_buttons()[2])


func test_pages_fit_at_640x360_and_1152x648() -> void:
	for size: Vector2i in [Vector2i(640, 360), Vector2i(1152, 648)]:
		_give(&"colete_de_couro_de_arraia")
		_open(size)
		await await_idle_frame()
		var rects: Array[Rect2] = _ui.page_rects()
		assert_bool(rects[0].grow(1).encloses(_page.left_scroll().get_global_rect())).is_true()
		assert_bool(rects[1].grow(1).encloses(_page.right_scroll().get_global_rect())).is_true()
		for row: Button in _page.slot_rows():
			assert_float(row.size.x).is_less_equal(rects[1].size.x)
		_page.slot_rows()[0].pressed.emit()
		await await_idle_frame()
		assert_float(_page.piece_rows()[0].size.x).is_less_equal(rects[1].size.x)
		_ui.close()


func test_bag_description_of_a_piece_points_to_this_tab() -> void:
	_give(&"arpao_de_pesca")
	var bag: Control = auto_free(BagPageScript.new())
	add_child(bag)
	bag.layout(Rect2(20, 52, 260, 240), Rect2(300, 40, 300, 260))
	bag.refresh(_data)
	bag.select_pocket(2)
	bag.content_buttons()[0].pressed.emit()
	assert_str(bag.info_text()).contains("Equipe na aba Criaturas do Caderno.")
