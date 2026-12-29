extends GdUnitTestSuite
## Story 9.12: o ritmo da luta. O tempo é dado na mão (`_tick_presentation` e
## `_process` do popup), sem esperar de verdade: a regra resolve na hora e só a
## apresentação conta os segundos.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const Timing := preload("res://scenes/combat/hud/hud_timing.gd")
const AccessState := preload("res://common/access_state.gd")
const A := CombatAttributes.AttributeType
const FRAME := 0.05

var _previous_locale := ""
var _previous_player: PlayerData
var _previous_rhythm: AccessState.Rhythm


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	GameState.player = null
	_previous_rhythm = AccessState.rhythm
	AccessState.rhythm = AccessState.Rhythm.MEDIUM


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	AccessState.rhythm = _previous_rhythm
	Dice.world.randomize()


func _creature(creature_name: String) -> CreatureData:
	var c := CreatureFactory.from_species(BalanceConfig.current().debug_player_species)
	c.creature_name = creature_name
	c.sex = CreatureData.Sex.NONE
	return c


func _combat(with_student := true, mode := "local") -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = mode
	combat.local_side = 1 if mode == "client" else 0
	combat.arena_seed = 77
	combat.forced_seed = 7
	combat.grants_creature_xp = false
	if with_student:
		combat.student = StudentFactory.create("Bia", 1, &"orc", [], [], &"curandeiro", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)
	add_child(combat)
	var players: Array[CreatureData] = [_creature("aliada")]
	var enemies: Array[CreatureData] = [_creature("inimiga")]
	combat.start_combat(players, enemies)
	return combat


## Leva ao turno do inimigo, com a tela limpa e o passo da IA agendado.
func _enemy_turn(combat: Node) -> Array:
	if combat.state.current_unit.team == CombatState.TEAM_PLAYER:
		combat.controller.submit(CombatController.command(&"pass", combat.state.index_of(combat.state.current_unit)))
	_drain(combat._dice_popup)
	combat._finish_walks()
	combat._marks.clear()
	var resolved: Array = []
	combat.events.command_resolved.connect(func(cmd: Dictionary) -> void: resolved.append(cmd.type))
	combat._run_ai_turn()
	return resolved


func _drain(popup: DicePopup) -> void:
	while popup.is_busy():
		popup.skip()


func _roll(natural: int) -> Dictionary:
	return {"kind": &"hit", "actor": null, "actor_name": "Lia", "target": null, "natural": natural, "terms": [],
			"total": natural, "against": {"value": 10}, "outcome": &"hit"}


## Passa `seconds` de apresentação.
func _pass_time(combat: Node, seconds: float) -> void:
	var left := seconds
	while left > 0.0001:
		var step := minf(FRAME, left)
		combat._dice_popup._process(step)
		combat._tick_presentation(step)
		left -= step


func test_enemy_waits_for_the_roll_to_be_read_in_each_rhythm() -> void:
	var expected := {AccessState.Rhythm.SLOW: 2.5, AccessState.Rhythm.MEDIUM: 1.5, AccessState.Rhythm.FAST: 0.8}
	for rhythm: AccessState.Rhythm in expected:
		AccessState.rhythm = rhythm
		var combat := _combat()
		var resolved := _enemy_turn(combat)
		combat._dice_popup.show_roll(_roll(12))
		var reading: float = Timing.DIE_SPIN_SECONDS * AccessState.dice_factor() + expected[rhythm]
		_pass_time(combat, reading - 0.1)
		assert_array(resolved).override_failure_message("ritmo %d agiu antes" % rhythm).is_empty()
		assert_bool(combat._dice_popup.is_busy()).is_true()
		_pass_time(combat, 0.2)
		assert_array(resolved).override_failure_message("ritmo %d não agiu" % rhythm).is_not_empty()


func test_action_without_a_roll_uses_the_shorter_pause() -> void:
	var combat := _combat()
	var resolved := _enemy_turn(combat)
	_pass_time(combat, Timing.step_pause() - 0.1)
	assert_array(resolved).is_empty()
	_pass_time(combat, 0.2)
	assert_array(resolved).is_not_empty()
	assert_float(Timing.step_pause()).is_less(Timing.read_seconds())


func test_without_student_nothing_waits() -> void:
	var combat := _combat(false)
	if combat.state.current_unit.team == CombatState.TEAM_PLAYER:
		combat.controller.submit(CombatController.command(&"pass", combat.state.index_of(combat.state.current_unit)))
	assert_bool(combat._ai_pending).is_false()
	assert_int(combat.state.current_unit.team).is_equal(CombatState.TEAM_PLAYER)


func test_no_roll_leaves_the_screen_before_its_time() -> void:
	var popup: DicePopup = auto_free(DicePopup.new())
	add_child(popup)
	for natural in [3, 7, 11]:
		popup.show_roll(_roll(natural))
	var reading := Timing.DIE_SPIN_SECONDS * AccessState.dice_factor() + Timing.read_seconds()
	for natural in [3, 7, 11]:
		assert_str(popup._math.text).contains("(%d)" % natural)
		popup._process(reading - 0.05)
		assert_str(popup._math.text).contains("(%d)" % natural)
		popup._process(0.1)
	assert_bool(popup.is_busy()).is_false()
	assert_int(popup.history.size()).is_equal(3)


func test_the_queue_is_bounded_and_catches_up() -> void:
	var popup: DicePopup = auto_free(DicePopup.new())
	add_child(popup)
	for i in 40:
		popup.show_roll(_roll(2 + i % 17))
	assert_int(popup._queue.size()).is_equal(DicePopup.MAX_QUEUE)
	## Atrasada, a leitura encurta, mas o dado ainda assenta.
	var usual := Timing.DIE_SPIN_SECONDS * AccessState.dice_factor() + Timing.read_seconds()
	assert_float(popup.time_left()).is_less(usual)
	assert_float(popup.time_left()).is_greater(Timing.DIE_SPIN_SECONDS * AccessState.dice_factor())
	var net: DicePopup = auto_free(DicePopup.new())
	net.catch_up = true
	add_child(net)
	for i in 3:
		net.show_roll(_roll(4))
	assert_float(net.time_left()).is_less_equal(Timing.DIE_SPIN_SECONDS * AccessState.dice_factor() + Timing.read_seconds() * Timing.CATCH_UP_FACTOR)


func test_reaction_window_and_release_jump_to_the_newest_roll() -> void:
	var popup: DicePopup = auto_free(DicePopup.new())
	add_child(popup)
	for natural in [3, 7, 11]:
		popup.show_roll(_roll(natural))
	popup.jump_to_latest()
	assert_str(popup._math.text).contains("(11)")


func _accept(combat: Node, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.physical_keycode = KEY_ENTER
	event.pressed = pressed
	combat.get_viewport().push_input(event)


func test_confirm_skips_the_wait_without_pressing_the_menu() -> void:
	var combat := _combat()
	var resolved := _enemy_turn(combat)
	combat._dice_popup.show_roll(_roll(12))
	get_viewport().gui_release_focus()
	_accept(combat, true)
	assert_bool(combat._dice_popup.is_busy()).is_false()
	## O passo sai no quadro seguinte, sem esperar a leitura.
	_pass_time(combat, FRAME)
	assert_array(resolved).is_not_empty()
	var after := resolved.size()
	_accept(combat, false)
	assert_int(resolved.size()).is_equal(after)


func test_a_click_on_free_board_skips_the_wait() -> void:
	var combat := _combat()
	var resolved := _enemy_turn(combat)
	combat._dice_popup.show_roll(_roll(12))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	combat._on_free_click(click)
	_pass_time(combat, FRAME)
	assert_array(resolved).is_not_empty()


func test_damage_miss_crit_and_heal_show_over_the_creature() -> void:
	var combat := _combat()
	_drain(combat._dice_popup)
	combat._marks.clear()
	var ally: CombatUnit = combat.state.units[0]
	var enemy: CombatUnit = combat.state.units[1]
	ally.creature.vida.current_value -= 7
	combat.events.hit_landed.emit({"attacker": enemy, "target": ally, "damage": 7, "critical": false, "kind": &"basic"})
	combat.events.hit_landed.emit({"attacker": ally, "target": enemy, "damage": 0, "critical": false, "kind": &"technique"})
	combat.events.attack_missed.emit({"attacker": enemy, "target": ally, "natural": 1, "kind": &"basic"})
	combat.events.attack_missed.emit({"attacker": enemy, "target": ally, "natural": 9, "kind": &"basic"})
	enemy.creature.vida.current_value -= 4
	combat.events.hit_landed.emit({"attacker": ally, "target": enemy, "damage": 4, "critical": true, "kind": &"basic"})
	combat._flush_hp()
	assert_array(combat._marks.texts()).is_equal(["-7", "Imune", "Errou", "Esquivou", "-4 CRÍTICO"])
	combat._marks.clear()
	ally.creature.vida.current_value += 5
	combat._flush_hp()
	assert_array(combat._marks.texts()).is_equal(["+5"])


func test_numbers_wait_for_their_die_and_do_not_overlap() -> void:
	var combat := _combat()
	_drain(combat._dice_popup)
	combat._marks.clear()
	var ally: CombatUnit = combat.state.units[0]
	combat._dice_popup.show_roll(_roll(12))
	for i in 3:
		combat.events.attack_missed.emit({"attacker": combat.state.units[1], "target": ally, "natural": 9, "kind": &"area"})
	_pass_time(combat, FRAME)
	assert_array(combat._marks.texts(true)).is_empty()
	_pass_time(combat, Timing.DIE_SPIN_SECONDS)
	assert_int(combat._marks.texts(true).size()).is_equal(3)
	var rects: Array[Rect2] = []
	for node: Control in combat._marks.get_children():
		if node.visible and not node.is_queued_for_deletion():
			rects.append(Rect2(node.position, node.size))
	var screen := Rect2(Vector2.ZERO, combat.get_viewport().get_visible_rect().size)
	for i in rects.size():
		assert_bool(screen.encloses(rects[i])).is_true()
		for j in range(i + 1, rects.size()):
			assert_bool(rects[i].intersects(rects[j])).is_false()


func test_movement_slides_while_the_rule_is_already_there() -> void:
	var combat := _combat()
	var unit: CombatUnit = combat.state.units[0]
	var from := unit.grid_pos
	var to := from
	for pos: Vector2i in combat.valid_cells:
		if CombatState.grid_distance(from, pos) == 3 and combat._unit_at(pos) == null:
			to = pos
			break
	unit.grid_pos = to
	combat._refresh_grid_ui()
	var marker: Polygon2D = combat.cell_markers[to]
	assert_object(marker.position).is_equal(combat._iso_cell_center(from))
	_pass_time(combat, Timing.walk_seconds(3) / 2.0)
	assert_bool(marker.position.distance_to(combat._iso_cell_center(to)) > 1.0).is_true()
	_pass_time(combat, Timing.walk_seconds(3))
	assert_object(marker.position).is_equal(combat._iso_cell_center(to))
	assert_float(Timing.walk_seconds(30)).is_equal(Timing.WALK_MAX_SECONDS[AccessState.rhythm])


func test_the_last_action_is_read_before_the_fight_ends() -> void:
	var combat := _combat()
	_drain(combat._dice_popup)
	var ends: Array = []
	combat.finished.connect(func(victory: bool) -> void: ends.append(victory))
	var enemy: CombatUnit = combat.state.units[1]
	combat._dice_popup.show_roll(_roll(18))
	combat.controller.deal_damage(enemy, 9999, combat.state.units[0])
	assert_bool(combat._check_victory()).is_true()
	assert_array(ends).is_empty()
	_pass_time(combat, Timing.DIE_SPIN_SECONDS + Timing.read_seconds() - 0.2)
	assert_array(ends).is_empty()
	_pass_time(combat, 1.5)
	assert_array(ends).is_equal([true])


func test_pvp_never_holds_the_end_and_the_client_gets_the_marks() -> void:
	var host := _combat(false, "host")
	var client := _combat(false, "client")
	var ends: Array = []
	host.finished.connect(func(victory: bool) -> void: ends.append(victory))
	host._dice_popup.show_roll(_roll(18))
	host._end_net_match(0)
	assert_array(ends).is_equal([true])
	client._marks.clear()
	client._apply_mark({"kind": "hit", "target": 1, "damage": 6, "critical": true, "height": true})
	client._apply_mark({"kind": "miss", "target": 0, "reason": "block"})
	client._apply_mark({"kind": "hit", "target": 99, "damage": 6})
	assert_array(client._marks.texts()).is_equal(["-6 CRÍTICO ▲×2", "Bloqueou"])


func test_the_theme_font_has_the_height_mark() -> void:
	var font: Font = load("res://resources/ui/ui_theme_builder.gd").font("numeric")
	assert_bool(font.has_char("▲".unicode_at(0))).is_true()
	assert_bool(font.has_char("×".unicode_at(0))).is_true()


func test_rhythm_is_saved_and_a_bad_value_is_medium() -> void:
	const SettingsScript := preload("res://common/settings.gd")
	const PATH := "user://test_settings_rhythm.cfg"
	Settings.path = PATH
	DirAccess.remove_absolute(PATH)
	Settings.load_file()
	assert_int(Access.value(&"rhythm")).is_equal(AccessState.Rhythm.MEDIUM)
	Access.set_value(&"rhythm", AccessState.Rhythm.SLOW)
	Settings.load_file()
	assert_int(Access.value(&"rhythm")).is_equal(AccessState.Rhythm.SLOW)
	var file := ConfigFile.new()
	file.set_value("accessibility", "rhythm", "lentinho")
	file.save(PATH)
	Settings.load_file()
	assert_int(Access.value(&"rhythm")).is_equal(AccessState.Rhythm.MEDIUM)
	DirAccess.remove_absolute(PATH)
	Settings.path = SettingsScript.PATH
	Settings.load_file()
