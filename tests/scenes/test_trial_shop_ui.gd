extends GdUnitTestSuite
## Tela de gastar pontos de Provação (Story 7.2): lista, confirmação, recusas,
## foco, anel e ui_cancel.

const ShopScript := preload("res://scenes/trials/trial_shop_ui.gd")

var _previous_locale := ""
var _player: PlayerData
var _shop: ShopScript


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_player = PlayerData.new()
	_player.student = StudentData.new()
	_player.student.learn_skill(&"ataque_rapido")
	for creature_name: String in ["Breu", "Maré"]:
		var creature := CreatureFactory.from_species(&"lobo_negro_do_mar", 4)
		creature.creature_name = creature_name
		_player.inventory.seized_creatures.append(creature)
	_player.trials.points = 12
	_shop = auto_free(ShopScript.new())
	add_child(_shop)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _escape() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)


func _assert_ring(controls: Array) -> void:
	for i in controls.size():
		var control: Control = controls[i]
		assert_object(control.get_node(control.focus_next)).is_same(controls[(i + 1) % controls.size()])
		assert_object(control.get_node(control.focus_neighbor_top)).is_same(controls[(i - 1) % controls.size()])


func test_creature_list_shows_the_balance_and_rings_the_focus() -> void:
	_shop.open_for(_player, ShopScript.Mode.CREATURES)
	assert_str(_shop.title_text()).is_equal("Resgate de criaturas")
	assert_str(_shop.balance_text()).is_equal("Meus pontos: 12. Preço de cada: 10.")
	assert_int(_shop.rows().size()).is_equal(2)
	assert_str(_shop.rows()[0].text).contains("Breu").contains("Nv 4")
	assert_object(_focus()).is_same(_shop.rows()[0])
	_assert_ring([_shop.rows()[0], _shop.rows()[1], _shop.close_button()])
	assert_int(_shop.layer).is_equal(14)


func test_confirm_redeems_and_back_keeps_everything() -> void:
	_shop.open_for(_player, ShopScript.Mode.CREATURES)
	_shop.pick(1)
	assert_str(_shop.message_text()).is_equal("Resgatar Maré por 10 pontos? Depois sobram 2.")
	assert_object(_focus()).is_same(_shop.back_button())
	_assert_ring([_shop.back_button(), _shop.confirm_button()])
	_escape()
	assert_bool(_shop.is_open()).is_true()
	assert_object(_focus()).is_same(_shop.rows()[1])
	assert_int(_player.trials.points).is_equal(12)
	_shop.pick(1)
	_shop.confirm()
	assert_str(_shop.message_text()).is_equal("Maré voltou para o time.")
	assert_int(_player.trials.points).is_equal(2)
	assert_int(_player.inventory.seized_creatures.size()).is_equal(1)
	assert_str(_shop.balance_text()).contains("Faltam pontos: 8.")
	_shop.confirm()
	assert_int(_player.trials.points).is_equal(2)
	_shop.pick(0)
	assert_str(_shop.message_text()).is_equal("Faltam pontos: 8.")
	assert_bool(_shop.confirm_button().visible).is_false()
	_escape()
	assert_bool(_shop.is_open()).is_false()


func test_skill_list_has_name_and_effect_and_buys_it() -> void:
	_player.trials.points = 15
	_shop.open_for(_player, ShopScript.Mode.SKILLS)
	assert_str(_shop.title_text()).is_equal("Skills por pontos de Provação")
	var index := Array(TrialPoints.purchasable_skills(_player)).find(&"apaziguar")
	assert_str(_shop.rows()[index].text).contains(tr("SKILL.APAZIGUAR.NAME")).contains(tr("SKILL.APAZIGUAR.EFFECT"))
	_shop.pick(index)
	_shop.confirm()
	assert_str(_shop.message_text()).is_equal("Aprendi %s." % tr("SKILL.APAZIGUAR.NAME"))
	assert_array(_player.student.known_skills).contains([&"apaziguar"])
	assert_int(_player.trials.points).is_equal(0)


func test_full_repertoire_and_punishment_explain_without_rows() -> void:
	while _player.student.known_skills.size() < StudentData.MAX_KNOWN_SKILLS:
		_player.student.known_skills.append(StringName("extra_%d" % _player.student.known_skills.size()))
	_shop.open_for(_player, ShopScript.Mode.SKILLS)
	assert_array(_shop.rows()).is_empty()
	assert_str(_shop.message_text()).is_equal("Meu repertório está cheio (10/10). Não cabe skill nova.")
	assert_object(_focus()).is_same(_shop.close_button())
	_shop.close()
	_player.calendar.detention_until = _player.calendar.day + 2
	_shop.open_for(_player, ShopScript.Mode.CREATURES)
	assert_array(_shop.rows()).is_empty()
	assert_str(_shop.message_text()).is_equal("Durante a punição, os pontos de Provação ficam guardados.")
