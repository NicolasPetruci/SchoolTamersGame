extends GdUnitTestSuite
## Bolsa e a escola (Story 4.3): sem botão "Salvar Jogo" (o save só acontece
## na escola) e o repertório só aparece com o jogador na escola.

const BagScene := preload("res://scenes/bag_ui/bag_ui.tscn")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)


func _bag() -> CanvasLayer:
	var player := PlayerData.new()
	var student := StudentData.new()
	student.student_name = "Lia"
	student.learn_skill(&"cura_rapida")
	player.student = student
	GameState.player = player
	var bag: CanvasLayer = auto_free(BagScene.instantiate())
	add_child(bag)
	bag.open()
	return bag


func test_bag_has_no_save_button() -> void:
	var bag := _bag()
	for node in bag.find_children("*", "Button", true, false):
		var text := (node as Button).text
		assert_str(text).not_contains("Salvar")
		assert_str(text).is_not_equal(tr("DORM.SAVE"))
		assert_str(text).is_not_equal(tr("SAVE.TITLE_SAVE"))


func test_repertoire_button_follows_at_school() -> void:
	GameState.set_at_school(false)
	var bag := _bag()
	assert_bool(bag.repertoire_button().visible).is_false()
	GameState.set_at_school(true)
	bag.open()
	assert_bool(bag.repertoire_button().visible).is_true()


func test_bag_strikes_and_disables_items_when_the_fight_forbids_them() -> void:
	var player := PlayerData.new()
	var stack := ItemStackData.new()
	stack.item = ContentDB.item(&"pocao_pequena")
	stack.quantity = 2
	player.inventory.healing_items.append(stack)
	GameState.player = player
	var bag: CanvasLayer = auto_free(BagScene.instantiate())
	bag.combat_mode = true
	bag.items_allowed = false
	add_child(bag)
	bag.open()
	bag._on_tab_pressed(bag.Tab.HEALING)
	var rule := bag.find_child("NoItemsLabel", true, false) as Label
	assert_str(rule.text).is_equal(tr("BAG.NO_ITEMS"))
	var rows := bag.find_children("*", "Button", true, false).filter(
			func(b: Button) -> bool: return b.get_meta(&"item_id", &"") == stack.item.id)
	assert_int(rows.size()).is_equal(1)
	assert_bool((rows[0] as Button).disabled).is_true()
