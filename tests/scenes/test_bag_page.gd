extends GdUnitTestSuite
## Página Bolsa do Caderno (Story 4.8, T3): os 4 bolsos, troca por clique e foco do
## teclado (nunca pelo mouse passando), cursor por bolso, bolso vazio, a ficha e os pontos
## do bolso Criaturas, o repertório por cima, o uso da Poção de Cura (escolha da criatura,
## linhas recusadas desabilitadas com o motivo, resultado na página) e o B que volta um nível.

const BagPageScript := preload("res://scenes/notebook/bag_page.gd")

var _previous_locale := ""
var _previous_player: PlayerData
var _previous_at_school := false
var _previous_cursors: Dictionary = {}
var _page: Control
var _data: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_cursors = GameState.notebook_cursors.duplicate()
	GameState.notebook_cursors = {}
	GameState.set_at_school(true)
	_data = PlayerData.new()
	_data.student = _student()
	GameState.player = _data


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.notebook_cursors = _previous_cursors


func _student() -> StudentData:
	var s := StudentData.new()
	s.student_name = "Lia"
	s.student_class_id = &"espadachim"
	s.vida = Stat.new(10)
	s.vigor = Stat.new(6)
	s.energia = Stat.new(4)
	return s


func _creature(name: String, max_life: int, current: int) -> CreatureData:
	var c := CreatureFactory.from_species(&"lobo_negro_do_mar", 3)
	c.creature_name = name
	c.vida = Stat.new(max_life, current)
	return c


func _potion(effect_type: int = EffectData.EffectType.CURA) -> HealingItemData:
	var item := HealingItemData.new()
	item.id = &"pocao_teste"
	item.item_name = "Poção de Teste"
	item.description = "Cura um pouco."
	item.effect = EffectData.new()
	item.effect.effect_type = effect_type
	item.effect.uses_dice = false
	item.effect.magnitude = 12
	return item


func _open_page(left: Rect2 = Rect2(20, 52, 260, 240), right: Rect2 = Rect2(300, 40, 300, 260)) -> Control:
	_page = auto_free(BagPageScript.new())
	add_child(_page)
	_page.layout(left, right)
	_page.refresh(_data)
	return _page


func _texts(buttons: Array[Button]) -> Array[String]:
	var found: Array[String] = []
	for button in buttons:
		found.append(button.text)
	return found


func test_four_pockets_in_order_with_counts() -> void:
	_data.inventory.add_item(_potion(), 2)
	_data.inventory.add_creature(_creature("Fagulha", 30, 30))
	var page := _open_page()
	var buttons: Array[Button] = page.pocket_buttons()
	assert_int(buttons.size()).is_equal(4)
	assert_str(buttons[0].text).contains("Criaturas (1)")
	assert_str(buttons[1].text).contains("Cura (1)")
	assert_str(buttons[2].text).contains("Gerais (0)")
	assert_str(buttons[3].text).contains("Chave (0)")
	assert_str(buttons[0].text).contains("▸")
	assert_bool(buttons[1].text.contains("▸")).is_false()
	assert_int(page.current_pocket()).is_equal(0)


func test_click_selects_pocket_but_hover_does_not() -> void:
	var page := _open_page()
	var buttons: Array[Button] = page.pocket_buttons()
	buttons[2].mouse_entered.emit()
	assert_int(page.current_pocket()).is_equal(0)
	buttons[2].pressed.emit()
	assert_int(page.current_pocket()).is_equal(2)
	assert_str(page.pocket_buttons()[2].text).contains("▸")


func test_keyboard_focus_on_a_pocket_selects_it() -> void:
	var page := _open_page()
	page.pocket_buttons()[1].grab_focus()
	assert_int(page.current_pocket()).is_equal(1)
	assert_bool(page.pocket_buttons()[1].has_focus()).is_true()


func test_empty_pocket_says_so() -> void:
	var page := _open_page()
	page.select_pocket(1)
	assert_str(page.empty_text()).is_equal("Nada de comida ou poção aqui. Preciso passar na loja.")
	page.select_pocket(2)
	assert_str(page.empty_text()).is_equal("Este bolso está vazio. Ainda não juntei nada para ele.")
	page.select_pocket(3)
	assert_str(page.empty_text()).is_equal("Nenhuma chave nem mapa comigo, por enquanto.")


func test_each_pocket_keeps_its_own_cursor() -> void:
	_data.inventory.add_item(_potion(), 1)
	var general := ItemData.new()
	general.item_name = "Corda"
	_data.inventory.add_item(general, 1)
	var other := ItemData.new()
	other.item_name = "Pedra"
	_data.inventory.add_item(other, 1)
	var page := _open_page()
	page.select_pocket(2)
	page.content_buttons()[1].grab_focus()
	page.select_pocket(1)
	assert_int(int(GameState.notebook_cursors.get("bag_pocket", -1))).is_equal(1)
	assert_int(int(GameState.notebook_cursors.get("bag_cursor_2", -1))).is_equal(1)
	page.select_pocket(2)
	assert_int(page.cursor_of_pocket(2)).is_equal(1)
	assert_bool(GameState.notebook_cursors.has(1)).is_false()


func test_healing_item_opens_the_team_choice_with_refused_rows_disabled() -> void:
	_data.inventory.add_item(_potion(), 2)
	_data.inventory.add_creature(_creature("Fagulha", 30, 10))
	_data.inventory.add_creature(_creature("Brisa", 30, 0))
	_data.inventory.add_creature(_creature("Cheia", 30, 30))
	var page := _open_page()
	page.select_pocket(1)
	page.content_buttons()[0].pressed.emit()
	assert_bool(page.choice_open()).is_true()
	var rows: Array[Button] = page.choice_rows()
	assert_int(rows.size()).is_equal(3)
	assert_bool(rows[0].disabled).is_false()
	assert_bool(rows[1].disabled).is_true()
	assert_str(rows[1].text).contains("Desmaiada")
	assert_bool(rows[2].disabled).is_true()
	assert_str(rows[2].text).contains("Vida cheia")


func test_choosing_a_creature_heals_spends_one_and_shows_the_result() -> void:
	var item := _potion()
	_data.inventory.add_item(item, 2)
	var fagulha := _creature("Fagulha", 30, 10)
	_data.inventory.add_creature(fagulha)
	var page := _open_page()
	page.select_pocket(1)
	page.content_buttons()[0].pressed.emit()
	page.choice_rows()[0].pressed.emit()
	assert_int(fagulha.vida.current_value).is_equal(22)
	assert_int(_data.inventory.count_of(item)).is_equal(1)
	assert_str(page.result_text()).is_equal("Fagulha recuperou 12 de vida.")
	assert_bool(page.choice_open()).is_false()
	assert_int(page.content_buttons().size()).is_equal(1)


func test_using_the_last_one_empties_the_pocket_and_keeps_the_result() -> void:
	_data.inventory.add_item(_potion(), 1)
	_data.inventory.add_creature(_creature("Fagulha", 30, 10))
	var page := _open_page()
	page.select_pocket(1)
	page.content_buttons()[0].pressed.emit()
	page.choice_rows()[0].pressed.emit()
	assert_str(page.empty_text()).is_equal("Nada de comida ou poção aqui. Preciso passar na loja.")
	assert_str(page.result_text()).is_equal("Fagulha recuperou 12 de vida.")


func test_back_in_the_choice_returns_to_the_item_list_not_to_the_tabs() -> void:
	var item := _potion()
	_data.inventory.add_item(item, 2)
	_data.inventory.add_creature(_creature("Fagulha", 30, 10))
	var page := _open_page()
	page.select_pocket(1)
	page.content_buttons()[0].pressed.emit()
	assert_bool(page.handle_back()).is_true()
	assert_bool(page.choice_open()).is_false()
	assert_int(_data.inventory.count_of(item)).is_equal(2)
	assert_bool(page.handle_back()).is_false()


func test_choice_has_a_back_row_and_focus_goes_to_it_when_everyone_is_refused() -> void:
	_data.inventory.add_item(_potion(), 1)
	_data.inventory.add_creature(_creature("Cheia", 30, 30))
	var page := _open_page()
	page.select_pocket(1)
	page.content_buttons()[0].pressed.emit()
	assert_bool(page.focus_inside()).is_true()
	assert_bool(page.back_button().has_focus()).is_true()
	page.back_button().pressed.emit()
	assert_bool(page.choice_open()).is_false()


func test_items_without_effect_outside_combat_show_the_description() -> void:
	var buff := _potion(EffectData.EffectType.BUFF_ATAQUE)
	buff.item_name = "Tônico"
	buff.description = "Dá força na luta."
	_data.inventory.add_item(buff, 1)
	var general := ItemData.new()
	general.item_name = "Corda"
	general.description = "Serve para amarrar."
	_data.inventory.add_item(general, 1)
	var page := _open_page()
	page.select_pocket(1)
	page.content_buttons()[0].pressed.emit()
	assert_bool(page.choice_open()).is_false()
	assert_str(page.info_text()).contains("Dá força na luta.")
	page.select_pocket(2)
	page.content_buttons()[0].pressed.emit()
	assert_str(page.info_text()).contains("Serve para amarrar.")
	assert_bool(page.choice_open()).is_false()


func test_creatures_pocket_lists_the_team_and_shows_the_sheet() -> void:
	_data.inventory.add_creature(_creature("Fagulha", 30, 25))
	_data.inventory.add_creature(_creature("Brisa", 20, 20))
	var page := _open_page()
	var rows: Array[Button] = page.content_buttons()
	assert_int(rows.size()).is_equal(2)
	assert_str(rows[0].text).contains("Fagulha")
	assert_bool(page.sheet_text().is_empty()).is_true()
	rows[0].pressed.emit()
	assert_str(page.sheet_text()).contains("Vida: 25/30")
	assert_str(page.sheet_text()).contains("Atributos")


func test_pending_attribute_points_show_buttons_and_apply() -> void:
	var fagulha := _creature("Fagulha", 30, 30)
	fagulha.pending_attribute_points = 2
	_data.inventory.add_creature(fagulha)
	var page := _open_page()
	assert_str(page.content_buttons()[0].text).contains("[+2 ponto(s)!]")
	page.content_buttons()[0].pressed.emit()
	var points: Array[Button] = page.point_buttons()
	assert_int(points.size()).is_greater(0)
	assert_str(points[0].text).contains("+1")
	points[0].pressed.emit()
	assert_int(fagulha.pending_attribute_points).is_equal(1)


func test_repertoire_button_opens_the_repertoire_over_the_page() -> void:
	var page := _open_page()
	var button: Button = page.repertoire_button()
	assert_bool(button.visible).is_true()
	assert_bool(page.overlay_open()).is_false()
	button.pressed.emit()
	assert_bool(page.overlay_open()).is_true()
	page.repertoire_ui().close()
	assert_bool(page.overlay_open()).is_false()


func test_repertoire_button_is_hidden_outside_the_school_or_other_pockets() -> void:
	GameState.set_at_school(false)
	var page := _open_page()
	assert_bool(page.repertoire_button().visible).is_false()
	GameState.set_at_school(true)
	page.refresh(_data)
	assert_bool(page.repertoire_button().visible).is_true()
	page.select_pocket(1)
	assert_bool(page.repertoire_button().visible).is_false()


func test_refresh_follows_the_inventory_and_keeps_focus_in_the_page() -> void:
	var item := _potion()
	_data.inventory.add_item(item, 1)
	var page := _open_page()
	page.select_pocket(1)
	page.content_buttons()[0].grab_focus()
	_data.inventory.add_item(ItemData.new(), 1)
	var more := _potion()
	more.item_name = "Outra"
	_data.inventory.add_item(more, 1)
	page.refresh(_data)
	assert_int(page.content_buttons().size()).is_equal(2)
	assert_bool(page.focus_inside()).is_true()


func test_first_focus_is_the_current_pocket_and_left_goes_back_to_it() -> void:
	_data.inventory.add_item(_potion(), 1)
	var page := _open_page()
	page.select_pocket(1)
	assert_object(page.first_focus()).is_same(page.pocket_buttons()[1])
	page.content_buttons()[0].grab_focus()
	assert_bool(page.handle_left()).is_true()
	assert_bool(page.pocket_buttons()[1].has_focus()).is_true()
	assert_bool(page.handle_left()).is_false()


func test_null_data_does_not_break() -> void:
	_page = auto_free(BagPageScript.new())
	add_child(_page)
	_page.layout(Rect2(0, 0, 200, 200), Rect2(210, 0, 200, 200))
	_page.refresh(null)
	assert_int(_page.pocket_buttons().size()).is_equal(4)


func test_fits_the_640x360_rects() -> void:
	_data.inventory.add_creature(_creature("Fagulha", 30, 25))
	var left := Rect2(32, 56, 226, 190)
	var right := Rect2(270, 40, 226, 230)
	var page := _open_page(left, right)
	await await_idle_frame()
	for button in page.pocket_buttons():
		assert_bool(left.encloses(Rect2(button.global_position, button.size))).is_true()
	assert_bool(right.encloses(page.right_content_rect())).is_true()


# --- Vigor e Energia (Story 4.9) ---

func test_vigor_item_choice_shows_vigor_and_the_result() -> void:
	var item := _potion()
	item.target = HealingItemData.Target.VIGOR
	var a := _creature("Fagulha", 30, 30)
	a.vigor = Stat.new(20, 2)
	var b := _creature("Breu", 30, 10)
	b.vigor = Stat.new(20, 20)
	_data.inventory.tamed_creatures.assign([a, b])
	_data.inventory.add_item(item, 1)
	var page := _open_page()
	page.select_pocket(1)
	page.content_buttons()[0].pressed.emit()
	assert_array(_texts(page.choice_rows())).is_equal(["Fagulha · Vigor 2/20", "Breu · Vigor 20/20 · Vigor cheio"])
	assert_bool(page.choice_rows()[1].disabled).is_true()
	page.choice_rows()[0].pressed.emit()
	assert_str(page.result_text()).is_equal("Fagulha recuperou 12 de vigor.")


func test_energy_item_choice_shows_energy_and_who_uses_none() -> void:
	var item := _potion()
	item.target = HealingItemData.Target.ENERGIA
	var a := _creature("Fagulha", 30, 30)
	a.energia = EnergyPool.new()
	a.energia.mana = Stat.new(10, 4)
	var b := _creature("Breu", 30, 10)
	b.energia = EnergyPool.new()
	_data.inventory.tamed_creatures.assign([a, b])
	_data.inventory.add_item(item, 1)
	var page := _open_page()
	page.select_pocket(1)
	page.content_buttons()[0].pressed.emit()
	assert_array(_texts(page.choice_rows())).is_equal(["Fagulha · Energia 4/10", "Breu · Não usa energia"])
	assert_bool(page.choice_rows()[1].disabled).is_true()
	page.choice_rows()[0].pressed.emit()
	assert_str(page.result_text()).is_equal("Fagulha recuperou 6 de energia.")


func test_the_map_opens_its_details_and_is_used_once() -> void:
	var item := ContentDB.item(&"mapa_vila_allegria")
	_data.inventory.add_item(item)
	var page := _open_page()
	page.select_pocket(3)
	page.content_buttons()[0].grab_focus()
	page.content_buttons()[0].pressed.emit()
	assert_bool(page.map_open()).is_true()
	assert_str(page.use_map_button().text).is_equal("Usar o mapa")
	assert_bool(page.use_map_button().has_focus()).is_true()
	page.use_map_button().pressed.emit()
	assert_array(_data.revealed_areas).is_equal([&"litoral"])
	assert_int(_data.inventory.count_of(item)).is_equal(1)
	assert_str(page.result_text()).is_equal("O litoral agora está no seu mapa.")
	assert_bool(page.map_open()).is_false()
	assert_bool(page.content_buttons()[0].has_focus()).is_true()
	page.content_buttons()[0].pressed.emit()
	assert_object(page.use_map_button()).is_null()
	assert_bool(page.back_button().has_focus()).is_true()


func test_back_closes_the_map_details_without_using_it() -> void:
	_data.inventory.add_item(ContentDB.item(&"mapa_vila_allegria"))
	var page := _open_page()
	page.select_pocket(3)
	page.content_buttons()[0].pressed.emit()
	assert_bool(page.handle_back()).is_true()
	assert_bool(page.map_open()).is_false()
	assert_array(_data.revealed_areas).is_empty()
	assert_bool(page.handle_back()).is_false()


# --- Pergaminho de Conhecimento (Story 7.4) ---

const SCROLL := &"pergaminho_tubarao_alfa"


## Uma criatura que aprende, uma que não paga nenhum ataque e o Pergaminho.
func _open_scroll() -> CanvasLayer:
	var able := _creature("Fagulha", 30, 30)
	able.energia.mana = Stat.new(10)
	var unable := _creature("Gota", 30, 30)
	unable.vigor = Stat.new(1)
	unable.energia.mana = Stat.new(0)
	_data.inventory.add_creature(unable)
	_data.inventory.add_creature(able)
	_data.inventory.add_item(ContentDB.item(SCROLL), 1)
	GameState.notebook_cursors["bag_pocket"] = 2
	_open_page()
	_page.content_buttons()[0].grab_focus()
	_page.content_buttons()[0].pressed.emit()
	return _page.teach_ui()


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func test_the_scroll_opens_the_choice_with_the_incompatible_one_disabled() -> void:
	var ui := _open_scroll()
	assert_bool(ui.is_open()).is_true()
	assert_bool(_page.overlay_open()).is_true()
	assert_str(ui.title_text()).is_equal("Pergaminho do Tubarão Alfa: quem vai aprender?")
	assert_str(ui.detail_text()).contains("Tubarão Alfa")
	assert_bool(ui.rows()[0].disabled).is_true()
	assert_str(ui.rows()[0].text).contains("Não tem recurso máximo para pagar estes ataques.")
	assert_bool(ui.rows()[1].has_focus()).is_true()
	## Anel: a recusada fica fora, e o foco dá a volta entre a linha e o Fechar.
	assert_object(ui.rows()[1].get_node(ui.rows()[1].focus_neighbor_bottom)).is_same(ui.back_button())
	assert_object(ui.back_button().get_node(ui.back_button().focus_neighbor_bottom)).is_same(ui.rows()[1])


func test_going_back_at_any_step_spends_nothing() -> void:
	var ui := _open_scroll()
	ui.pick(1)
	assert_str(ui.title_text()).is_equal("Que ataque Fagulha vai aprender?")
	assert_str(ui.rows()[0].text).contains("Mandíbula Abissal").contains("4 de Vigor").contains("dano 1d10") \
			.contains("alcance 1").not_contains("em área")
	assert_str(ui.rows()[1].text).contains("Maré Devoradora").contains("em área")
	ui.pick(1)
	assert_str(ui.message_text()).is_equal("Fagulha vai aprender Maré Devoradora. O Pergaminho será gasto.")
	assert_bool(ui.back_button().has_focus()).is_true()
	_press(&"ui_cancel")
	assert_bool(ui.rows()[1].has_focus()).is_true()
	_press(&"ui_cancel")
	assert_bool(ui.rows()[1].has_focus()).is_true()
	_press(&"ui_cancel")
	assert_bool(ui.is_open()).is_false()
	assert_int(_data.inventory.count_of(ContentDB.item(SCROLL))).is_equal(1)
	assert_bool(_page.content_buttons()[0].has_focus()).is_true()


func test_confirming_teaches_spends_and_reports_on_the_page() -> void:
	var ui := _open_scroll()
	ui.pick(1)
	ui.pick(0)
	ui.confirm_button().pressed.emit()
	assert_bool(ui.is_open()).is_false()
	assert_str(_page.result_text()).is_equal("Fagulha aprendeu Mandíbula Abissal.")
	assert_int(_data.inventory.count_of(ContentDB.item(SCROLL))).is_equal(0)
	assert_str(_page.empty_text()).is_equal("Este bolso está vazio. Ainda não juntei nada para ele.")
	assert_bool(_page.pocket_buttons()[2].has_focus()).is_true()


func test_with_six_attacks_the_player_picks_what_to_forget() -> void:
	var ui := _open_scroll()
	var creature := _data.inventory.tamed_creatures[1]
	while creature.attacks.size() < CreatureData.MAX_ATTACKS:
		var filler := AttackData.new()
		filler.attack_name = "Extra %d" % creature.attacks.size()
		creature.add_attack(filler)
	ui.pick(1)
	ui.pick(0)
	assert_str(ui.title_text()).is_equal("Fagulha já tem 6 ataques. Qual vai esquecer?")
	assert_int(ui.rows().size()).is_equal(6)
	ui.pick(5)
	assert_str(ui.message_text()).contains("vai esquecer Extra 5 e aprender Mandíbula Abissal")
	ui.confirm_button().pressed.emit()
	var names := creature.attacks.map(func(a: AttackData) -> String: return a.attack_name)
	assert_array(names).contains(["Mandíbula Abissal"]).not_contains(["Extra 5"])
	assert_int(creature.attacks.size()).is_equal(6)


func test_closing_the_notebook_closes_the_scroll_screen() -> void:
	var ui := _open_scroll()
	_page.close_overlay()
	assert_bool(ui.is_open()).is_false()
	assert_int(_data.inventory.count_of(ContentDB.item(SCROLL))).is_equal(1)
