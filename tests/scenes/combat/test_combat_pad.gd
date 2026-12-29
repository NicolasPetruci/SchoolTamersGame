extends GdUnitTestSuite
## Story 9.8: uma luta só com eventos de controle — cursor na grade, andar,
## mirar, inspecionar, detalhes, zoom — e o mesmo cursor no teclado.

const CombatScene := preload("res://scenes/combat/combat.tscn")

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
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = true
	Controls.observe(key)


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
	var foes: Array[CreatureData] = [_creature("Bruto")]
	combat.start_combat(players, foes)
	var own: CombatUnit = combat.state.side_unit(0)
	combat.state.current_unit = own
	combat._wants_focus = true
	combat._on_turn_ready(own, true)
	return combat


func _pad(index: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = pressed
		get_viewport().push_input(event)


func _stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	get_viewport().push_input(event)


## Anda o cursor até `target`, só com o direcional.
func _walk_to(combat: Node, target: Vector2i) -> void:
	for i in 60:
		var at: Vector2i = combat.cursor.cell
		if at == target:
			return
		if at.x != target.x:
			_pad(JOY_BUTTON_DPAD_RIGHT if target.x > at.x else JOY_BUTTON_DPAD_LEFT)
		else:
			_pad(JOY_BUTTON_DPAD_DOWN if target.y > at.y else JOY_BUTTON_DPAD_UP)


## Uma célula livre a um passo da unidade.
func _free_neighbor(combat: Node, from: Vector2i) -> Vector2i:
	for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0)]:
		var pos := from + step
		if combat.valid_cells.has(pos) and combat._unit_at(pos) == null and not combat._is_movement_blocked(pos):
			return pos
	return combat.INVALID_CELL


func test_walk_with_the_pad_only() -> void:
	var combat := _combat()
	var own: CombatUnit = combat.current_unit
	var target := _free_neighbor(combat, own.grid_pos)
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	assert_bool(combat.cursor.active).is_true()
	assert_bool(combat.cursor.mark().visible).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_null()
	assert_that(combat.cursor.cell).is_equal(own.grid_pos)
	_pad(JOY_BUTTON_A)
	assert_str(combat.pending_mode).is_equal("move")
	_walk_to(combat, target)
	_pad(JOY_BUTTON_A)
	assert_that(own.grid_pos).is_equal(target)
	assert_bool(combat.cursor.active).is_false()


func test_back_undoes_the_move_mode_then_leaves_the_cursor() -> void:
	var combat := _combat()
	await get_tree().process_frame
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	_pad(JOY_BUTTON_A)
	_pad(JOY_BUTTON_B)
	assert_str(combat.pending_mode).is_empty()
	assert_bool(combat.cursor.active).is_true()
	_pad(JOY_BUTTON_B)
	assert_bool(combat.cursor.active).is_false()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(combat._actions.buttons()[0])


func test_aim_and_attack_on_the_grid_with_the_pad_only() -> void:
	var combat := _combat()
	var own: CombatUnit = combat.current_unit
	var foe: CombatUnit = combat.units.filter(func(u: CombatUnit) -> bool: return u.team != own.team)[0]
	var near := _free_neighbor(combat, own.grid_pos)
	foe.grid_pos = near
	combat._refresh_grid_ui()
	await get_tree().process_frame
	var rolls: Array = []
	combat.events.roll_made.connect(func(roll: Dictionary) -> void: rolls.append(roll))
	## Menu: Atacar > Básico, só no controle.
	_pad(JOY_BUTTON_A)
	_pad(JOY_BUTTON_A)
	assert_str(combat.pending_mode).is_equal("target_attack")
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	_walk_to(combat, near)
	assert_str(combat._enemy_panel.name_text()).is_equal("Bruto")
	assert_str(combat.inspect_label.text).contains("Bruto")
	_pad(JOY_BUTTON_A)
	assert_array(rolls.filter(func(r: Dictionary) -> bool: return r.target == foe)).is_not_empty()
	assert_bool(combat.cursor.active).is_false()


func test_holding_a_direction_repeats_and_speeds_up() -> void:
	var combat := _combat()
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	var start: Vector2i = combat.cursor.cell
	_stick(JOY_AXIS_LEFT_X, 1.0 if start.x < 3 else -1.0)
	var first: Vector2i = combat.cursor.cell
	assert_that(first).is_not_equal(start)
	## A alavanca tremendo não dá passos a mais.
	_stick(JOY_AXIS_LEFT_X, 0.9 if start.x < 3 else -0.9)
	assert_that(combat.cursor.cell).is_equal(first)
	combat.cursor._process(0.4)
	assert_that(combat.cursor.cell).is_not_equal(first)
	_stick(JOY_AXIS_LEFT_X, 0.0)
	var stopped: Vector2i = combat.cursor.cell
	combat.cursor._process(1.0)
	assert_that(combat.cursor.cell).is_equal(stopped)


func test_details_list_every_effect_without_a_mouse() -> void:
	var combat := _combat()
	var own: CombatUnit = combat.current_unit
	own.poison_turns = 2
	own.regen_turns = 3
	own.is_defending = true
	_pad(JOY_BUTTON_LEFT_SHOULDER)
	assert_bool(combat.details_panel.is_open()).is_true()
	for effect in ["Lia", "Bruto", "Sem efeitos."]:
		assert_str(combat.details_panel.text()).contains(effect)
	for effect: String in combat.CreaturePanel.effect_texts(own):
		assert_str(combat.details_panel.text()).contains(effect)
	_pad(JOY_BUTTON_B)
	assert_bool(combat.details_panel.is_open()).is_false()


func test_zoom_and_keyboard_cursor() -> void:
	var combat := _combat()
	var zoom: float = combat.grid_container.scale.x
	combat.zoom_by(-1)
	assert_float(combat.grid_container.scale.x).is_less_equal(zoom)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.keycode = KEY_F
	key.pressed = true
	get_viewport().push_input(key)
	assert_bool(combat.cursor.active).is_true()
	var at: Vector2i = combat.cursor.cell
	var step := InputEventKey.new()
	step.physical_keycode = KEY_D if at.x < 3 else KEY_A
	step.keycode = step.physical_keycode
	step.pressed = true
	get_viewport().push_input(step)
	assert_that(combat.cursor.cell).is_not_equal(at)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	combat.cursor._input(click)
	assert_bool(combat.cursor.active).is_false()
