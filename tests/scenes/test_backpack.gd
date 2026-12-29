extends GdUnitTestSuite
## Story 9.6: a mochila (no combate e no Caderno) mostra os itens como objetos,
## com o papel do item em foco, sem deixar o foco sumir; lojas e prêmios mostram
## o mesmo desenho.

const BagScene := preload("res://scenes/bag_ui/bag_ui.tscn")
const BagPageScript := preload("res://scenes/notebook/bag_page.gd")
const ShopUiScript := preload("res://scenes/shop/shop_ui.gd")
const ChoiceDialogScript := preload("res://scenes/common/choice_dialog.gd")
const ItemIcon := preload("res://common/item_icon.gd")

var _previous_player: PlayerData
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player


func _player(ids: Array[StringName]) -> PlayerData:
	var player := PlayerData.new()
	for id in ids:
		player.inventory.add_item(ContentDB.item(id), 2)
	GameState.player = player
	return player


func _bag(combat: bool) -> CanvasLayer:
	var bag: CanvasLayer = auto_free(BagScene.instantiate())
	bag.combat_mode = combat
	add_child(bag)
	bag.open()
	return bag


func _cells(node: Node) -> Array:
	return node.find_children("*", "Button", true, false).filter(
			func(b: Button) -> bool: return b.has_meta(&"item_id") and not b.is_queued_for_deletion())


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func test_cells_show_the_drawing_and_quantity_and_the_focused_one_is_described() -> void:
	_player([&"pocao_pequena", &"pao_caseiro"])
	var bag := _bag(true)
	bag._on_tab_pressed(bag.Tab.HEALING)
	var cells := _cells(bag)
	assert_int(cells.size()).is_equal(2)
	for cell: Button in cells:
		assert_str(cell.text).is_equal("x2")
		assert_object(cell.icon).is_same(ItemIcon.of_id(cell.get_meta(&"item_id")))
	(cells[1] as Button).grab_focus()
	var title := bag.find_child("DetailName", true, false) as Label
	assert_str(title.text).is_equal("%s x2" % ContentDB.item(&"pao_caseiro").item_name)
	assert_object((bag.find_child("DetailIcon", true, false) as TextureRect).texture).is_same(ItemIcon.of_id(&"pao_caseiro"))


func test_use_button_only_where_the_item_can_be_used_today() -> void:
	_player([&"pocao_pequena", &"tocha"])
	var bag := _bag(true)
	bag._on_tab_pressed(bag.Tab.HEALING)
	var action := bag.find_child("Action", true, false) as Button
	assert_bool(action.visible).is_true()
	var used: Array = []
	bag.item_use_requested.connect(func(stack: ItemStackData) -> void: used.append(stack.item.id))
	action.pressed.emit()
	assert_array(used).is_equal([&"pocao_pequena"])
	bag._on_tab_pressed(bag.Tab.KEY)
	assert_bool(action.visible).is_false()


func test_q_and_e_change_pocket_and_focus_never_disappears() -> void:
	_player([&"pocao_pequena"])
	var bag := _bag(true)
	await await_idle_frame()
	assert_bool(bag.is_ancestor_of(get_viewport().gui_get_focus_owner())).is_true()
	for i in 5:
		_press(&"notebook_tab_next")
		await await_idle_frame()
		assert_object(get_viewport().gui_get_focus_owner()).is_not_null()
		assert_bool(bag.is_ancestor_of(get_viewport().gui_get_focus_owner())).is_true()
	assert_int(bag._active_tab).is_equal(bag.Tab.HEALING)
	_press(&"notebook_tab_prev")
	assert_int(bag._active_tab).is_equal(bag.Tab.CREATURES)


func test_cancel_closes_the_bag_but_not_the_forced_swap() -> void:
	_player([])
	var bag: CanvasLayer = auto_free(BagScene.instantiate())
	bag.combat_mode = false
	bag.forced_swap = true
	add_child(bag)
	bag.open()
	_press(&"ui_cancel")
	assert_bool(bag.visible).is_true()
	bag.close()
	var free := _bag(false)
	_press(&"ui_cancel")
	assert_bool(free.visible).is_false()


func test_notebook_pocket_shows_the_focused_item_on_paper() -> void:
	var player := _player([&"pocao_pequena", &"tocha"])
	var page: Control = auto_free(BagPageScript.new())
	page.setup(Callable())
	add_child(page)
	page.layout(Rect2(32, 56, 226, 190), Rect2(270, 40, 226, 230))
	page.refresh(player)
	page.select_pocket(1)
	assert_str(page.detail_text()).contains(ContentDB.item(&"pocao_pequena").item_name).contains("Recupera 1d")
	assert_str(page.action_button().text).is_equal("Usar")
	page.select_pocket(3)
	assert_str(page.detail_text()).contains(ContentDB.item(&"tocha").item_name)
	assert_object(page.action_button()).is_null()


func test_shop_rows_and_dialog_show_the_same_drawing() -> void:
	var player := _player([])
	var shop: CanvasLayer = auto_free(ShopUiScript.new())
	add_child(shop)
	shop.open_for(player)
	var rows: Array[Button] = shop.rows()
	assert_int(rows.size()).is_greater(0)
	for i in rows.size():
		assert_object(rows[i].icon).is_same(ItemIcon.of_id(shop.row_ids()[i]))
	shop.close()
	var dialog: ChoiceDialog = auto_free(ChoiceDialogScript.new())
	add_child(dialog)
	var options: Array[String] = ["OK"]
	dialog.open("Prêmio", options)
	assert_array(dialog.icons()).is_empty()
	dialog.show_icons([ItemIcon.coins()])
	assert_object(dialog.icons()[0]).is_same(ItemIcon.coins())
	dialog.open("Outro", options)
	assert_array(dialog.icons()).is_empty()
