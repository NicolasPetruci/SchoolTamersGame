extends GdUnitTestSuite
## Story 9.5 (AC 5): nada da HUD cobre outra parte dela nem a criatura da vez, e
## nada sai da tela, em 640x360 e 683x384, nos estados mais apertados.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const A := CombatAttributes.AttributeType
const SIZES: Array[Vector2i] = [Vector2i(640, 360), Vector2i(683, 384)]
const LONG := "Leão de Juba-Rubra Ancestral"
const SettingsScript := preload("res://common/settings.gd")
const TEMP_PATH := "user://test_settings_hud.cfg"

var _previous_locale := ""
var _previous_player: PlayerData


func before_test() -> void:
	Settings.path = TEMP_PATH
	Settings.load_file()
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	GameState.player = null


func after_test() -> void:
	DirAccess.remove_absolute(TEMP_PATH)
	Settings.path = SettingsScript.PATH
	Settings.load_file()
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player


## Cada tela nos três tamanhos de texto (Story 9.9): 0 normal, 1 médio, 2 grande.
func _cases() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for level in 3:
		for size in SIZES:
			out.append(Vector3i(size.x, size.y, level))
	return out


func _use(case: Vector3i) -> Vector2i:
	Access.set_value(&"text_size", case.z)
	return Vector2i(case.x, case.y)


func _creature(name: String) -> CreatureData:
	var c := CreatureFactory.from_species(BalanceConfig.current().debug_player_species)
	c.creature_name = name
	c.sex = CreatureData.Sex.FEMALE
	c.vida.max_value = 999
	c.vida.current_value = 999
	c.vigor.max_value = 999
	c.vigor.current_value = 999
	c.energia.mana.max_value = 999
	c.energia.mana.current_value = 999
	c.energia.ki.max_value = 30
	c.energia.ki.current_value = 30
	return c


func _student(name: String) -> StudentData:
	return StudentFactory.create(name, 0, &"orc", [], [], &"curandeiro", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)


func _combat(size: Vector2i, mode: String = "local", enemies: int = 7, with_student: bool = true) -> Node:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = size
	add_child(screen)
	var combat: Node = CombatScene.instantiate()
	combat.network_mode = mode
	combat.forced_seed = 7
	if with_student and mode == "local":
		combat.student = _student("Liana Brisamar de Valmont")
	if mode != "local":
		combat.team_students = [_student("Liana Brisamar de Valmont"), _student("Bia Montclair")]
		combat.arena_seed = 3
	screen.add_child(combat)
	var players: Array[CreatureData] = [_creature("Tartaruga de Cristal Antiga"), _creature("Reserva")]
	var foes: Array[CreatureData] = []
	for i in (enemies if mode == "local" else 2):
		foes.append(_creature("%s %d" % [LONG, i]))
	combat.start_combat(players, foes)
	combat._dice_popup.reparent(screen)
	return combat


## Muitos efeitos na criatura do jogador e no inimigo mostrado.
func _load_effects(combat: Node) -> void:
	for unit: CombatUnit in combat.state.units:
		for kind in [EffectCatalog.Kind.RESISTENCIA_MAGICA, EffectCatalog.Kind.RESISTENCIA_FISICA,
				EffectCatalog.Kind.CAMUFLAGEM, EffectCatalog.Kind.ACELERACAO, EffectCatalog.Kind.REGENERACAO]:
			unit.add_guard(kind, 12, 1)
		unit.active_negative_effect = {"kind": EffectCatalog.Kind.ROUBO_DE_RESISTENCIAS, "turns_left": 20, "magnitude": 1, "source": null}
		unit.is_defending = true


func _own_turn(combat: Node) -> CombatUnit:
	var own: CombatUnit = combat.state.side_unit(combat.local_side)
	combat.state.current_unit = own
	combat._on_turn_ready(own, true)
	return own


func _frames(n: int = 4) -> void:
	for i in n:
		await get_tree().process_frame


## Nome -> retângulo de cada peça visível.
func _parts(combat: Node) -> Dictionary:
	var parts := {}
	var named := {"iniciativa": combat._initiative_bar, "turno": combat.turn_label, "minha": combat._player_panel,
			"inimigo": combat._enemy_panel, "inspecao": combat.inspect_label, "log": combat._log_box,
			"menu": combat._actions, "aluno": combat._student_panel, "intervir": combat._student_menu,
			"reacao": combat._reaction_prompt, "relogio": combat.turn_clock}
	for key: String in named:
		var node: Control = named[key]
		if node != null and node.is_visible_in_tree() and node.size.y > 0.0:
			parts[key] = node.get_global_rect()
	if combat._dice_popup.is_showing():
		parts["dado"] = combat._dice_popup.popup_rect()
	return parts


func _assert_layout(combat: Node, size: Vector2i, state: String, expected: Array) -> void:
	var parts := _parts(combat)
	var screen := Rect2(Vector2.ZERO, size)
	var keys := parts.keys()
	for key: String in expected:
		assert_bool(parts.has(key)).override_failure_message("%s %s: falta %s" % [state, size, key]).is_true()
	for i in keys.size():
		var rect: Rect2 = parts[keys[i]]
		assert_bool(screen.encloses(rect)).override_failure_message("%s %s texto %d: %s sai da tela %s" % [state, size, Access.value(&"text_size"), keys[i], rect]).is_true()
		for j in range(i + 1, keys.size()):
			var other: Rect2 = parts[keys[j]]
			assert_bool(rect.intersects(other)).override_failure_message(
					"%s %s texto %d: %s %s cobre %s %s" % [state, size, Access.value(&"text_size"), keys[i], rect, keys[j], other]).is_false()


func _current_body(combat: Node) -> Rect2:
	var unit: CombatUnit = combat.state.current_unit
	var zoom: float = combat.grid_container.scale.x
	var at: Vector2 = combat.grid_viewport.position + combat.grid_container.position + combat._iso_cell_center(unit.grid_pos) * zoom
	return Rect2(at - Vector2(16, 24) * zoom, Vector2(32, 32) * zoom)


func _assert_current_is_clear_of(combat: Node, size: Vector2i, state: String, keys: Array) -> void:
	var parts := _parts(combat)
	var body := _current_body(combat)
	for key: String in keys:
		assert_bool(body.intersects(parts[key])).override_failure_message(
				"%s %s texto %d: %s %s cobre a criatura da vez %s" % [state, size, Access.value(&"text_size"), key, parts[key], body]).is_false()


## A criatura da vez fica fora de todas as peças que ficam na tela.
func _assert_current_is_clear(combat: Node, size: Vector2i, state: String) -> void:
	var body := _current_body(combat)
	var parts := _parts(combat)
	parts.erase("dado")
	parts.erase("intervir")
	parts.erase("reacao")
	for key: String in parts:
		assert_bool(body.intersects(parts[key])).override_failure_message(
				"%s %s texto %d: %s %s cobre a criatura da vez %s" % [state, size, Access.value(&"text_size"), key, parts[key], body]).is_false()


func test_player_turn_with_long_names_eight_units_and_many_effects() -> void:
	for case in _cases():
		var size := _use(case)
		var combat := _combat(size)
		_load_effects(combat)
		_own_turn(combat)
		await _frames()
		_assert_layout(combat, size, "vez", ["iniciativa", "turno", "minha", "inimigo", "inspecao", "log", "menu", "aluno"])
		_assert_current_is_clear(combat, size, "vez")
		assert_int(combat._initiative_bar.units_shown().size()).is_equal(8)
		combat._show_cell_inspection(combat.state.current_unit.grid_pos)
		await _frames()
		_assert_layout(combat, size, "inspecao", ["inspecao"])


func test_menus_open() -> void:
	for case in _cases():
		var size := _use(case)
		var combat := _combat(size)
		var own := _own_turn(combat)
		var attacks: Array[AttackData] = []
		for i in 7:
			var attack := AttackData.new()
			attack.attack_name = "Investida Relampejante das Marés %d" % i
			attack.cost_type = AttackData.CostType.FEITICARIAS
			attack.cost_amount = 12
			attack.range_squares = 3
			attacks.append(attack)
		own.creature.attacks = attacks
		combat._show_attack_type_menu()
		await _frames()
		_assert_layout(combat, size, "tipos", ["menu"])
		combat._show_attack_slot_menu(attacks[0].kind)
		await _frames()
		_assert_layout(combat, size, "ataques", ["menu"])
		_assert_current_is_clear(combat, size, "ataques")
		combat._enter_target_mode(null)
		await _frames()
		_assert_layout(combat, size, "alvos", ["menu"])
		combat._enter_area_preview(attacks[0])
		await _frames()
		_assert_layout(combat, size, "area", ["menu"])


func test_dice_log_and_intervene() -> void:
	for case in _cases():
		var size := _use(case)
		var combat := _combat(size)
		_load_effects(combat)
		var own := _own_turn(combat)
		var foe: CombatUnit = combat.state.units.filter(func(u: CombatUnit) -> bool: return u.team != own.team)[0]
		combat.events.roll_made.emit({"kind": &"opposed", "actor": own, "target": foe, "natural": 20,
				"terms": [{"label": &"COMBATE", "value": 4}, {"label": &"HEIGHT", "value": -5}], "total": 19,
				"against": {"actor": foe, "natural": 1, "terms": [{"label": &"RESISTENCIA", "value": 3}], "total": 4},
				"outcome": &"defense_fumble"})
		await _frames()
		_assert_layout(combat, size, "dado", ["dado", "minha", "inimigo", "menu"])
		combat._toggle_log()
		await _frames()
		_assert_layout(combat, size, "log", ["log", "minha"])
		combat._toggle_log()
		combat._student_panel.request_intervene()
		await _frames()
		_assert_layout(combat, size, "intervir", ["intervir", "minha", "inimigo", "aluno"])


func test_reaction_window_and_forced_swap() -> void:
	for case in _cases():
		var size := _use(case)
		var combat := _combat(size)
		var own := _own_turn(combat)
		combat._on_reaction_window_opened({"side": 0, "options": [&"ataque_rapido", &"defesa_rapida"], "triggers": []})
		## A reação abre logo depois de um golpe: o dado ainda está na tela.
		combat.events.roll_made.emit({"kind": &"hit", "actor": own, "target": own, "natural": 20,
				"terms": [{"label": &"COMBATE", "value": 4}], "total": 24, "against": {"value": 14}, "outcome": &"hit"})
		await _frames()
		_assert_layout(combat, size, "reacao", ["reacao", "dado", "minha", "inimigo", "aluno"])
		## O botão de aceitar aparece inteiro e a criatura da vez fica à vista.
		for button: Button in combat._reaction_prompt.option_buttons():
			assert_bool(Rect2(Vector2.ZERO, size).encloses(button.get_global_rect())).is_true()
		_assert_current_is_clear_of(combat, size, "reacao", ["reacao", "dado"])
		combat._on_reaction_window_closed()
		own.creature.vida.current_value = 0
		combat._open_forced_swap_bag()
		await _frames()
		_assert_layout(combat, size, "troca", ["minha", "inimigo"])


func test_pvp_both_sides() -> void:
	for case in _cases():
		var size := _use(case)
		for mode: String in ["host", "client"]:
			var combat := _combat(size, mode)
			_load_effects(combat)
			if mode == "host":
				_own_turn(combat)
			else:
				combat.state.current_unit = combat.state.units[0]
				combat._refresh_grid_ui()
				combat._show_waiting_message()
				combat._apply_clock({"turn": 1, "side": 0, "left": 8.0, "limit": 30.0, "running": false, "swaps": {}, "expired": {}})
			await _frames()
			_assert_layout(combat, size, "pvp " + mode, ["minha", "inimigo", "aluno", "iniciativa", "turno", "relogio"])
			assert_str(combat._reserve_label.text).contains("Reservas")
			if mode == "client":
				assert_bool(combat.action_panel.get_node("Waiting").is_visible_in_tree()).is_true()
