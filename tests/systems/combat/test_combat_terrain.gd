extends GdUnitTestSuite
## Ataque à árvore no CombatController (Story 1.7, FR9): 1 HP por golpe sem
## d20, queda com tronco, dano 1d6 e empurrão.

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var lines: Array = []


func _unit(team: int, pos: Vector2i, hp: int = 30) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "time%d" % team
	u.creature.vida = Stat.new(hp)
	u.team = team
	u.grid_pos = pos
	return u


func before_test() -> void:
	Dice.set_seed(3)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	state.grid_size = Vector2i(6, 3)
	for x in 6:
		for y in 3:
			state.valid_cells[Vector2i(x, y)] = true
	# jogador em (0,1), árvore em (1,1); a queda vai para o leste: tronco em (2,1)
	player = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 1))
	enemy = _unit(CombatState.TEAM_ENEMY, Vector2i(5, 0))
	state.units.assign([player, enemy])
	state.turn_order.assign([player, enemy])
	state.round_number = 1
	state.terrain_obstacles[Vector2i(1, 1)] = "arvore"
	state.trees[Vector2i(1, 1)] = {"hp": 2, "max_hp": 2, "fallen": false}
	lines = []
	events.message_logged.connect(func(t: String) -> void: lines.append(t))
	controller.register_handler(&"pass", func(_c: Dictionary) -> void: controller.end_turn())
	controller.start_next_turn()


func _hit_tree() -> void:
	controller.submit(CombatController.command(&"attack_tree", state.index_of(player), {"cell": Vector2i(1, 1)}))


func _back_to_player() -> void:
	controller.submit(CombatController.command(&"pass", state.index_of(enemy)))


func test_hit_takes_one_hp_without_rolling() -> void:
	var before := Dice.roll(1000)
	Dice.set_seed(3)
	_hit_tree()
	assert_int(state.trees[Vector2i(1, 1)].hp).is_equal(1)
	assert_bool(state.is_standing_tree(Vector2i(1, 1))).is_true()
	assert_object(state.current_unit).is_same(enemy)
	# Nenhum dado rolado: a sequência continua de onde estava.
	assert_int(Dice.roll(1000)).is_equal(before)


func test_tree_falls_away_from_attacker_and_leaves_trunk() -> void:
	_hit_tree()
	_back_to_player()
	_hit_tree()
	assert_bool(state.trees[Vector2i(1, 1)].fallen).is_true()
	assert_str(state.terrain_obstacles[Vector2i(2, 1)]).is_equal("arvore_caida")
	assert_bool(state.is_movement_blocked(Vector2i(1, 1))).is_true()
	assert_bool(state.is_movement_blocked(Vector2i(2, 1))).is_true()
	assert_bool(lines.has("A arvore desaba, caindo para o leste!")).is_true()


func test_fall_damages_and_pushes_unit_on_landing() -> void:
	var hits: Array = []
	events.hit_landed.connect(func(ctx: Dictionary) -> void: hits.append(ctx))
	var victim := _unit(CombatState.TEAM_ENEMY, Vector2i(2, 1))
	state.units.append(victim)
	state.trees[Vector2i(1, 1)].hp = 1
	Dice.set_seed(11)
	var expected := Dice.roll(BalanceConfig.current().tree_fall_damage_dice)
	Dice.set_seed(11)
	_hit_tree()
	assert_int(victim.creature.vida.current_value).is_equal(30 - expected)
	assert_object(victim.grid_pos).is_not_equal(Vector2i(2, 1))  # empurrado para fora do tronco
	assert_bool(state.is_movement_blocked(victim.grid_pos)).is_false()
	assert_str(String(hits[0].kind)).is_equal("tree_fall")
	assert_object(hits[0].attacker).is_same(player)


func test_trapped_unit_stays_when_no_free_cell() -> void:
	# Fecha todas as saídas em volta do pouso (2,1).
	state.grid_size = Vector2i(3, 3)
	state.valid_cells = {}
	for x in 3:
		for y in 3:
			state.valid_cells[Vector2i(x, y)] = true
	var victim := _unit(CombatState.TEAM_ENEMY, Vector2i(2, 1))
	state.units.append(victim)
	for pos in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 2), Vector2i(2, 2)]:
		state.units.append(_unit(CombatState.TEAM_ENEMY, pos))
	enemy.grid_pos = Vector2i(0, 0)
	state.units.append(_unit(CombatState.TEAM_ENEMY, Vector2i(0, 2)))
	state.trees[Vector2i(1, 1)].hp = 1
	_hit_tree()
	assert_object(victim.grid_pos).is_equal(Vector2i(2, 1))
	assert_bool(lines.any(func(l: String) -> bool: return l.ends_with("preso junto ao tronco!"))).is_true()


func test_attack_tree_refused_without_standing_tree_or_far() -> void:
	controller.submit(CombatController.command(&"attack_tree", state.index_of(player), {"cell": Vector2i(3, 1)}))
	assert_object(state.current_unit).is_same(player)
	player.grid_pos = Vector2i(0, 0)
	state.trees[Vector2i(3, 2)] = {"hp": 1, "max_hp": 1, "fallen": false}
	controller.submit(CombatController.command(&"attack_tree", state.index_of(player), {"cell": Vector2i(3, 2)}))
	assert_object(state.current_unit).is_same(player)
	assert_int(state.trees[Vector2i(3, 2)].hp).is_equal(1)


func test_optional_knockback_when_landing_has_obstacle() -> void:
	# Pouso com pedra: não vira tronco; quem está lá leva o dano e só é
	# empurrado se a célula seguinte estiver livre.
	state.terrain_obstacles[Vector2i(2, 1)] = "pedra"
	state.terrain_heights[Vector2i(2, 1)] = 1
	var victim := _unit(CombatState.TEAM_ENEMY, Vector2i(2, 1))
	state.units.append(victim)
	state.trees[Vector2i(1, 1)].hp = 1
	_hit_tree()
	assert_str(state.terrain_obstacles[Vector2i(2, 1)]).is_equal("pedra")
	assert_object(victim.grid_pos).is_equal(Vector2i(3, 1))
	assert_bool(lines.any(func(l: String) -> bool: return l.ends_with("arremessado para tras pela queda!"))).is_true()


func test_trunk_does_not_extend_into_a_hole() -> void:
	state.valid_cells.erase(Vector2i(2, 1))
	state.trees[Vector2i(1, 1)].hp = 1
	_hit_tree()
	assert_bool(state.terrain_obstacles.has(Vector2i(2, 1))).is_false()
	assert_bool(lines.has("O tronco se estende e bloqueia a celula vizinha tambem.")).is_false()


func test_move_refused_into_trunk_or_hole() -> void:
	state.terrain_obstacles[Vector2i(0, 2)] = "arvore_caida"
	state.valid_cells.erase(Vector2i(0, 0))
	controller.submit(CombatController.command(&"move", state.index_of(player), {"cell": Vector2i(0, 2)}))
	controller.submit(CombatController.command(&"move", state.index_of(player), {"cell": Vector2i(0, 0)}))
	assert_object(player.grid_pos).is_equal(Vector2i(0, 1))
	assert_int(state.movement_used_this_turn).is_equal(0)
