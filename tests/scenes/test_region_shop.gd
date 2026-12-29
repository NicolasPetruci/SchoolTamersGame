extends GdUnitTestSuite
## Story 5.5: a barraca da vila abre a loja da região (teclado, controle e
## mouse), a tela mostra equipamento e ovo, nada abre por baixo e a peça comprada
## explica o bônus na Bolsa. Textos em pt-BR fixos.

const RegionScene := preload("res://scenes/region/region.tscn")
const ShopUiScript := preload("res://scenes/shop/shop_ui.gd")
const BagPageScript := preload("res://scenes/notebook/bag_page.gd")
const MapData := preload("res://resources/region/region_map_data.gd")
const NestScript := preload("res://scenes/region/region_nest.gd")
const SHOP_PATH := "res://data/regions/region_1/comercio_vila_allegria.tres"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _previous := {}
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	var config := BalanceConfig.current()
	for key: String in ["encounter_chance_per_cell", "encounter_grace_cells"]:
		_previous[key] = config.get(key)
	config.encounter_chance_per_cell = 1.0
	config.encounter_grace_cells = 0
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	Economy.ensure_state(_player).coins = 500
	## A barraca sem assunto de missão (Story 6.4) abre direto a loja.
	var errand := QuestState.new()
	errand.state = QuestState.State.COMPLETED
	_player.quests[&"barraca_recado"] = errand


func after_test() -> void:
	for key: String in _previous:
		BalanceConfig.current().set(key, _previous[key])
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0


func _region() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.REGION
	var region: Node2D = auto_free(RegionScene.instantiate())
	region.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(region)
	return region


func _stall(region: Node2D) -> Node2D:
	for child in region.get_children():
		if child is StaticBody2D and child.get("place_id") == &"stall":
			return child
	return null


## A barraca aberta, com o aluno ao lado dela.
func _near_stall(region: Node2D) -> Node2D:
	var stall := _stall(region)
	region.player.position = stall.position + Vector2(40, 0)
	return stall


func _key(code: Key, pressed: bool = true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	get_viewport().push_input(event)


func _pad(button: JoyButton, pressed: bool = true) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	get_viewport().push_input(event)


func _click(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return event


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _row(ui: ShopUiScript, id: StringName) -> Button:
	return ui.rows()[ui.row_ids().find(id)]


func _screen() -> ShopUiScript:
	var ui: ShopUiScript = auto_free(ShopUiScript.new())
	add_child(ui)
	ui.open_for(_player, load(SHOP_PATH))
	return ui


# --- A barraca ---

func test_stall_opens_and_closes_by_keyboard_without_reopening() -> void:
	var region := _region()
	_near_stall(region)
	_key(KEY_E)
	assert_bool(region.shop_ui.is_open()).is_true()
	assert_bool(OverworldUi.dialog_open(get_tree())).is_false()
	assert_str(region.shop_ui.title_text()).is_equal("Barraca da Vila")
	assert_object(_focus()).is_same(region.shop_ui.rows()[0])
	_key(KEY_E)
	_key(KEY_E, false)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE, false)
	assert_bool(region.shop_ui.is_open()).is_false()
	assert_object(get_tree().get_first_node_in_group(&"blocks_player_movement")).is_null()


## Só com o controle: X abre, o direcional anda, A compra e B fecha.
func test_stall_works_by_gamepad_alone() -> void:
	var region := _region()
	_near_stall(region)
	## Story 9.8: interagir é o A.
	_pad(JOY_BUTTON_A)
	_pad(JOY_BUTTON_A, false)
	assert_bool(region.shop_ui.is_open()).is_true()
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_DPAD_DOWN, false)
	assert_object(_focus()).is_same(region.shop_ui.rows()[1])
	var id: StringName = region.shop_ui.row_ids()[1]
	Economy.add_coins(500, GameState.player)
	var before := Shop.owned(GameState.player, id)
	_pad(JOY_BUTTON_A)
	_pad(JOY_BUTTON_A, false)
	assert_int(Shop.owned(GameState.player, id)).is_equal(before + 1)
	_pad(JOY_BUTTON_B)
	_pad(JOY_BUTTON_B, false)
	assert_bool(region.shop_ui.is_open()).is_false()


func test_stall_opens_and_closes_by_mouse() -> void:
	var region := _region()
	var stall := _near_stall(region)
	stall._on_input_event(null, _click(MOUSE_BUTTON_LEFT), 0)
	assert_bool(region.shop_ui.is_open()).is_true()
	assert_int(region.shop_ui.backdrop().mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	region.shop_ui.exit_button().pressed.emit()
	assert_bool(region.shop_ui.is_open()).is_false()
	stall._on_input_event(null, _click(MOUSE_BUTTON_LEFT), 0)
	region.shop_ui.backdrop().gui_input.emit(_click(MOUSE_BUTTON_RIGHT))
	assert_bool(region.shop_ui.is_open()).is_false()


func test_stall_needs_the_player_close_by() -> void:
	var region := _region()
	region.player.position = _stall(region).position + Vector2(300, 0)
	_key(KEY_E)
	assert_bool(region.shop_ui.is_open()).is_false()


func test_nothing_else_opens_under_the_shop() -> void:
	var region := _region()
	var stall := _near_stall(region)
	_key(KEY_E)
	assert_bool(region.shop_ui.is_open()).is_true()
	assert_bool(region._can_open_return_point()).is_false()
	assert_bool(region._can_open_notebook()).is_false()
	assert_bool(region._can_toggle_bag()).is_false()
	assert_bool(stall._allowed()).is_false()
	for child in region.get_children():
		if child is NestScript:
			assert_bool(child._allowed()).is_false()
	_key(KEY_TAB)
	_key(KEY_SPACE)
	assert_bool(region.notebook_ui.is_open()).is_false()
	region._talk_flow.talk(&"tobias_brisamar")
	assert_bool(OverworldUi.dialog_open(get_tree())).is_false()
	region._start_debug_combat()
	assert_bool(region.in_combat).is_false()


func test_no_encounter_while_the_shop_is_open() -> void:
	var region := _region()
	region.shop_ui.open_for(_player, region.map.shop)
	var bush: Vector2i = region.map.cells_of(MapData.BUSH)[0]
	region.player.position = IsoGrid.to_world(bush.x, bush.y)
	region._process(0.016)
	assert_bool(region.in_combat).is_false()
	assert_bool(region._can_start_encounter()).is_false()
	region.shop_ui.close()
	assert_bool(region._can_start_encounter()).is_true()


func test_a_fight_closes_the_shop() -> void:
	var region := _region()
	region.shop_ui.open_for(_player, region.map.shop)
	region._enter_combat()
	assert_bool(region.shop_ui.is_open()).is_false()


# --- A tela ---

func test_rows_and_descriptions_of_equipment_and_egg() -> void:
	var ui := _screen()
	assert_array(ui.section_titles()).is_equal(["Armas", "Armaduras", "Acessórios", "Itens", "Ovos"])
	assert_int(ui.rows().size()).is_equal(14)
	assert_str(_row(ui, &"arpao_de_pesca").text).is_equal("Arpão de pesca · 90 (na bolsa: 0)")
	assert_str(ui.description_text()).is_equal("Ponta farpada, feita para peixe grande.\nAluno · Arma principal · Combate +1")
	var egg := _row(ui, &"litoral_qualquer_1")
	egg.grab_focus()
	assert_str(egg.text).is_equal("Ovo de Provisória do Litoral (Qualquer 1) · 80 (tenho: 0)")
	assert_str(ui.description_text()).is_equal("Choca em 3 dias na incubadora. Vai registrado para a lista da escola.")


func test_buying_and_refusals_on_screen() -> void:
	var ui := _screen()
	var egg := _row(ui, &"litoral_qualquer_1")
	egg.grab_focus()
	egg.pressed.emit()
	assert_str(ui.coins_text()).is_equal("Moedas: 420")
	assert_str(egg.text).ends_with("(tenho: 1)")
	assert_str(ui.message_text()).is_equal(
			"Comprado: ovo de Provisória do Litoral (Qualquer 1). Ele está na lista da incubadora da escola.")
	assert_object(_focus()).is_same(egg)
	_row(ui, &"garras_de_coral").pressed.emit()
	assert_str(ui.message_text()).is_equal("Comprado: Garras de coral.")
	_player.economy.coins = 100
	_row(ui, &"litoral_qualquer_2").pressed.emit()
	assert_str(ui.message_text()).is_equal("Moedas que faltam: 50. A mesada chega quando o mês vira.")
	assert_int(_player.hatchery.eggs.size()).is_equal(1)


func test_the_same_screen_goes_back_to_teo_without_a_stock() -> void:
	var ui := _screen()
	ui.close()
	ui.open_for(_player)
	assert_str(ui.title_text()).is_equal("Loja do Teo")
	assert_int(ui.rows().size()).is_equal(12)


func test_fits_small_and_default_windows_without_cut_descriptions() -> void:
	var window := get_tree().root
	var previous := window.content_scale_size
	for size in [Vector2i(640, 360), Vector2i(1152, 648)]:
		window.content_scale_size = size
		var ui := _screen()
		await get_tree().process_frame
		await get_tree().process_frame
		var view := ui.get_viewport().get_visible_rect().size
		var rect := ui.panel().get_global_rect()
		assert_float(rect.position.x).is_greater_equal(0.0)
		assert_float(rect.position.y).is_greater_equal(0.0)
		assert_float(rect.end.x).is_less_equal(view.x)
		assert_float(rect.end.y).is_less_equal(view.y)
		for i in ui.rows().size():
			var row := ui.rows()[i]
			row.grab_focus()
			await get_tree().process_frame
			assert_int(ui._description.get_line_count()).override_failure_message(ui.description_text()).is_less_equal(2)
			## O texto da linha inteiro, sem corte.
			var font := row.get_theme_font("font")
			var width := font.get_string_size(row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, row.get_theme_font_size("font_size")).x
			assert_float(width).override_failure_message(row.text).is_less(row.size.x)
		ui.close()
	window.content_scale_size = previous


# --- Bolsa ---

func test_bag_shows_the_bonus_of_a_piece() -> void:
	_player.inventory.add_item(ContentDB.item(&"arpao_de_pesca"))
	var page: BagPageScript = auto_free(BagPageScript.new())
	add_child(page)
	page.refresh(_player)
	page.layout(Rect2(0, 0, 200, 300), Rect2(210, 0, 300, 300))
	page.select_pocket(BagPageScript.Pocket.GENERAL)
	page.content_buttons()[0].pressed.emit()
	assert_str(page.info_text()).is_equal("Ponta farpada, feita para peixe grande.\nAluno · Arma principal · Combate +1\nEquipe na aba Criaturas do Caderno.")
