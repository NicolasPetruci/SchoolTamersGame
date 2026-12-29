extends GdUnitTestSuite
## Story 9.5: foco dos menus (teclado e controle), mira pela lista, barras com o
## valor exato no meio da animação, iniciativa e painel de criatura.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const HudBar := preload("res://scenes/combat/hud/hud_bar.gd")
const CreaturePanel := preload("res://scenes/combat/hud/creature_panel.gd")

var _previous_locale := ""
var _previous_player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	GameState.player = null


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player


func _creature(name: String) -> CreatureData:
	var creature := CreatureFactory.from_species(BalanceConfig.current().debug_player_species)
	creature.creature_name = name
	creature.vida.max_value = 100
	creature.vida.current_value = 100
	return creature


func _combat() -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.forced_seed = 7
	add_child(combat)
	var players: Array[CreatureData] = [_creature("Lia")]
	var foes: Array[CreatureData] = [_creature("Bruto"), _creature("Sombra")]
	combat.start_combat(players, foes)
	var own: CombatUnit = combat.state.side_unit(0)
	combat.state.current_unit = own
	combat._wants_focus = true
	combat._on_turn_ready(own, true)
	return combat


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)
	await get_tree().process_frame


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _texts(combat: Node) -> Array:
	return combat._actions.buttons().map(func(b: Button) -> String: return b.text)


func test_menu_opens_focused_and_arrows_go_around() -> void:
	var combat := _combat()
	await get_tree().process_frame
	var buttons: Array[Button] = combat._actions.buttons()
	assert_object(_focused()).is_same(buttons[0])
	var seen: Array = [buttons[0]]
	for i in buttons.size() - 1:
		await _press("ui_focus_next")
		assert_bool(combat._actions.is_ancestor_of(_focused())).is_true()
		seen.append(_focused())
	await _press("ui_focus_next")
	assert_object(_focused()).is_same(buttons[0])
	assert_int(seen.size()).is_equal(buttons.size())


func test_cancel_goes_back_one_menu_and_then_releases_the_focus() -> void:
	var combat := _combat()
	var main := _texts(combat)
	combat._show_attack_type_menu()
	await get_tree().process_frame
	await _press("ui_cancel")
	assert_array(_texts(combat)).is_equal(main)
	await _press("ui_cancel")
	assert_object(_focused()).is_null()


func test_target_list_aims_without_the_mouse() -> void:
	var combat := _combat()
	var own: CombatUnit = combat.current_unit
	var foe: CombatUnit = combat.units.filter(func(u: CombatUnit) -> bool: return u.team != own.team)[1]
	foe.grid_pos = own.grid_pos + Vector2i(1, 0)
	combat._enter_target_mode(null)
	await get_tree().process_frame
	var list: Array = combat._actions.buttons()
	var chosen: Button = list.filter(func(b: Button) -> bool: return b.text.begins_with("Sombra"))[0]
	assert_bool(chosen.disabled).is_false()
	chosen.grab_focus()
	await get_tree().process_frame
	## O alvo em foco é o do painel do alto e ganha o contorno na arena.
	assert_str(combat._enemy_panel.name_text()).is_equal("Sombra")
	assert_bool(combat._focus_mark.visible).is_true()
	await _press("ui_cancel")
	assert_str(combat.pending_mode).is_empty()


func test_out_of_reach_targets_say_why() -> void:
	var combat := _combat()
	var own: CombatUnit = combat.current_unit
	for unit: CombatUnit in combat.units:
		if unit.team != own.team:
			unit.grid_pos = own.grid_pos + Vector2i(5, 0)
	combat._enter_target_mode(null)
	var far: Array = combat._actions.buttons().filter(func(b: Button) -> bool: return b.text.begins_with("Bruto"))
	assert_bool(far[0].disabled).is_true()
	assert_str(far[0].text).contains("longe demais")


func test_bar_shows_the_exact_value_even_when_hit_again_midway() -> void:
	var bar: HudBar = auto_free(HudBar.new(&"HealthBar"))
	add_child(bar)
	bar.set_value("Vida", 100, 100, true)
	bar.set_value("Vida", 60, 100)
	assert_str(bar.text()).is_equal("Vida 60/100")
	await get_tree().create_timer(0.1).timeout
	bar.set_value("Vida", 20, 100)
	assert_str(bar.text()).is_equal("Vida 20/100")
	assert_bool(bar.is_low()).is_true()
	bar.set_value("Vida", 25, 100)
	assert_bool(bar.is_low()).is_false()


func test_initiative_drops_the_fallen_and_frames_by_side() -> void:
	var combat := _combat()
	var bar: Node = combat._initiative_bar
	assert_int(bar.units_shown().size()).is_equal(3)
	var shapes := {}
	for i in bar.units_shown().size():
		shapes[bar.units_shown()[i].team] = bar.frame_shape(i)
	assert_array(shapes.values()).contains_exactly_in_any_order([&"square", &"cut"])
	var foe: CombatUnit = combat.units.filter(func(u: CombatUnit) -> bool: return u.team != 0)[0]
	foe.creature.vida.current_value = 0
	combat._refresh_hud()
	assert_int(bar.units_shown().size()).is_equal(2)
	bar.slot_buttons()[0].grab_focus()
	assert_bool(combat._focus_mark.visible).is_true()


func test_panel_shows_effects_with_their_duration() -> void:
	var combat := _combat()
	var own: CombatUnit = combat.current_unit
	own.is_defending = true
	own.regen_turns = 3
	var texts: Array[String] = CreaturePanel.effect_texts(own)
	assert_array(texts).contains(["Defendendo", "Regeneração (3)"])
	combat._refresh_hud()
	assert_str(combat._player_panel.effects_text()).contains("Regeneração (3)")
