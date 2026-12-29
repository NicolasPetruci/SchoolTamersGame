extends GdUnitTestSuite
## Story 9.13 pela cena do solo: o botão com tempo. O relógio só anda com o
## botão à vista e nada por cima, o estouro avisa e vale como recusa, um toque
## de antes não decide, duas skills dividem o mesmo tempo e "Tempo para reagir"
## escolhe os segundos. O tempo entra pelo _process chamado à mão.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const SettingsScript := preload("res://common/settings.gd")
const AccessState := preload("res://common/access_state.gd")
const TEMP_PATH := "user://test_settings_reaction.cfg"
const A := CombatAttributes.AttributeType

var _previous_locale := ""
var _previous_player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	GameState.player = null
	Settings.path = TEMP_PATH
	DirAccess.remove_absolute(TEMP_PATH)
	Settings.load_file()


func after_test() -> void:
	get_tree().paused = false
	DirAccess.remove_absolute(TEMP_PATH)
	Settings.path = SettingsScript.PATH
	Settings.load_file()
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	Dice.world.randomize()


func _creature(nick: String) -> CreatureData:
	var c := CreatureFactory.from_species(BalanceConfig.current().debug_player_species)
	c.creature_name = nick
	return c


func _combat() -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.forced_seed = 7
	combat.student = StudentFactory.create("Lia", 0, &"orc", [], [], &"espadachim", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)
	add_child(combat)
	var players: Array[CreatureData] = [_creature("aliada")]
	var enemies: Array[CreatureData] = [_creature("inimiga")]
	combat.start_combat(players, enemies)
	return combat


## O inimigo erra a aliada: abre o botão do Ataque Rápido.
func _open_window(combat: Node) -> void:
	var ally: CombatUnit = combat.state.player_unit()
	for i in 2:
		if combat.state.current_unit.team == CombatState.TEAM_PLAYER:
			combat.controller.submit(CombatController.command(&"pass", combat.state.index_of(combat.state.current_unit)))
	var enemy: CombatUnit = combat.state.current_unit
	ally.dodges_remaining = 1
	ally.creature.dodge_class = 100
	enemy.grid_pos = ally.grid_pos + Vector2i(1, 0)
	combat.state.valid_cells[enemy.grid_pos] = true
	Dice.set_seed(1)
	combat.controller.submit(CombatController.command(&"basic_attack", combat.state.index_of(enemy), {"cell": ally.grid_pos}))
	assert_bool(combat._reaction_prompt.is_open()).is_true()


## O resultado que estava na frente já foi visto.
func _clear_results(combat: Node) -> void:
	combat._dice_popup.hurry()
	combat._finish_walks()
	combat._marks.tick(0.0, combat._dice_popup.settled_seq)
	combat._marks.finish()


func _left(combat: Node) -> float:
	return combat.controller.window_info().left


func _pass_time(combat: Node, seconds: float) -> void:
	combat._process(seconds)


func _accept_key(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.physical_keycode = KEY_ENTER
	event.pressed = pressed
	get_viewport().push_input(event)


func test_button_has_the_glyph_and_ten_seconds() -> void:
	var combat := _combat()
	_open_window(combat)
	var prompt: Node = combat._reaction_prompt
	assert_bool(prompt.ring_visible()).is_true()
	assert_float(prompt.seconds_left()).is_equal(10.0)
	assert_str(prompt.glyph().code()).is_equal(Controls.primary_code(&"ui_accept", Controls.scheme()))
	assert_bool(prompt.warning_visible()).is_false()
	_clear_results(combat)
	_pass_time(combat, 7.5)
	assert_float(prompt.seconds_left()).is_equal_approx(2.5, 0.001)
	assert_bool(prompt.warning_visible()).is_true()


func test_time_waits_for_the_results_in_front() -> void:
	var combat := _combat()
	_open_window(combat)
	assert_bool(combat.is_presenting()).is_true()
	## Meio segundo não basta para o resultado sair da frente: o tempo não andou.
	_pass_time(combat, 0.1)
	assert_float(_left(combat)).is_equal(10.0)
	_clear_results(combat)
	_pass_time(combat, 1.0)
	assert_float(_left(combat)).is_equal(9.0)


func test_time_stops_with_pause_focus_loss_and_a_menu_on_top() -> void:
	var combat := _combat()
	_open_window(combat)
	_clear_results(combat)
	get_tree().paused = true
	_pass_time(combat, 3.0)
	get_tree().paused = false
	assert_float(_left(combat)).is_equal(10.0)
	combat.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_pass_time(combat, 3.0)
	assert_float(_left(combat)).is_equal(10.0)
	combat.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	var menu: Node = auto_free(Node.new())
	add_child(menu)
	menu.add_to_group(&"blocks_player_movement")
	_pass_time(combat, 3.0)
	assert_float(_left(combat)).is_equal(10.0)
	menu.remove_from_group(&"blocks_player_movement")
	_pass_time(combat, 3.0)
	assert_float(_left(combat)).is_equal(7.0)


func test_running_out_says_so_and_refuses() -> void:
	var combat := _combat()
	_open_window(combat)
	_clear_results(combat)
	_pass_time(combat, 10.0)
	assert_bool(combat._reaction_prompt.is_open()).is_false()
	assert_str(combat.time_up_text()).is_equal("Tempo esgotado")
	assert_bool(combat.state.student_action_ready(CombatState.TEAM_PLAYER)).is_true()
	assert_int(combat.controller.phase()).is_not_equal(CombatController.Phase.REACTION_WINDOW)
	_pass_time(combat, 10.0)
	assert_str(combat.time_up_text()).is_empty()


func test_a_tap_from_before_does_not_decide() -> void:
	var combat := _combat()
	_open_window(combat)
	_accept_key(true)
	_accept_key(false)
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	get_viewport().push_input(cancel)
	assert_bool(combat._reaction_prompt.is_open()).is_true()
	combat._reaction_prompt._process(0.5)
	_accept_key(true)
	_accept_key(false)
	assert_bool(combat._reaction_prompt.is_open()).is_false()
	assert_bool(combat.state.student_action_ready(CombatState.TEAM_PLAYER)).is_false()


func test_reaction_time_option_sets_the_seconds() -> void:
	for case: Array in [[AccessState.ReactionTime.NORMAL, 10.0], [AccessState.ReactionTime.LONG, 20.0],
			[AccessState.ReactionTime.UNLIMITED, 0.0]]:
		Access.set_value(&"reaction_time", case[0])
		var combat := _combat()
		_open_window(combat)
		assert_float(combat.controller.window_info().limit).is_equal(case[1])
		_clear_results(combat)
		_pass_time(combat, 15.0)
		assert_bool(combat._reaction_prompt.is_open()).is_equal(case[1] != 10.0)
		if case[1] == 0.0:
			assert_bool(combat._reaction_prompt.ring_visible()).is_false()
		remove_child(combat)
	## Valor que não existe não muda a escolha.
	Access.set_value(&"reaction_time", 3)
	assert_int(Access.value(&"reaction_time")).is_equal(AccessState.ReactionTime.UNLIMITED)
