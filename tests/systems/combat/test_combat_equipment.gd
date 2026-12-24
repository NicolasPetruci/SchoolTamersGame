extends GdUnitTestSuite
## Story 5.6 (T2): o bônus das peças na luta, com valores fixos: acerto, dano,
## defesa, iniciativa, ações do aluno e Apaziguar.

const A := CombatAttributes.AttributeType
const CombatScene := preload("res://scenes/combat/combat.tscn")

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var student: StudentData
var rolls: Array = []
var _previous_locale := ""
var _previous_player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	Dice.set_seed(1)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	player = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 0))
	enemy = _unit(CombatState.TEAM_ENEMY, Vector2i(1, 0))
	state.units.assign([player, enemy])
	state.turn_order.assign([player, enemy])
	state.valid_cells = {Vector2i(0, 0): true, Vector2i(1, 0): true}
	student = StudentData.new()
	student.student_name = "Lia"
	student.vida = Stat.new(18)
	student.vigor = Stat.new(10)
	student.energia = Stat.new(30)
	student.energy_resource_key = "RESOURCE.MANA"
	state.student = student
	rolls = []
	events.roll_made.connect(func(roll: Dictionary) -> void: rolls.append(roll))


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player


func _unit(team: int, pos: Vector2i) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "time%d" % team
	u.creature.vida = Stat.new(40)
	u.creature.dodge_class = 12
	u.creature.level = 5
	u.team = team
	u.grid_pos = pos
	u.dodges_remaining = 1
	return u


func test_creature_hit_uses_the_weapon_bonus() -> void:
	player.creature.attributes.add_value(A.COMBATE, 1)
	## 10 + 1 não alcança a CE 12; com as garras (+1), alcança.
	assert_bool(controller.resolve_attack_hit(10, player, enemy, A.COMBATE)).is_false()
	player.creature.equipment[&"main_weapon"] = &"garras_de_coral"
	enemy.dodges_remaining = 1
	assert_bool(controller.resolve_attack_hit(10, player, enemy, A.COMBATE)).is_true()
	assert_int(rolls.back().terms[0].value).is_equal(2)
	assert_int(rolls.back().total).is_equal(12)
	assert_int(player.creature.attributes.get_value(A.COMBATE)).is_equal(1)


func test_creature_damage_uses_the_weapon_bonus() -> void:
	player.creature.attributes.add_value(A.COMBATE, 3)
	assert_int(CombatController.basic_attack_attribute_value(player)).is_equal(3)
	player.creature.equipment[&"main_weapon"] = &"garras_de_coral"
	assert_int(CombatController.basic_attack_attribute_value(player)).is_equal(4)
	state.turn_index = -1
	state.round_number = 1
	controller.start_next_turn()
	enemy.dodges_remaining = 0
	Dice.set_seed(1)  ## 18: acerta, sem crítico
	assert_bool(controller.submit(CombatController.command(&"basic_attack", 0, {"cell": enemy.grid_pos}))).is_true()
	assert_int(enemy.creature.vida.current_value).is_equal(36)


func test_creature_bonus_goes_above_the_cap() -> void:
	player.creature.attributes.add_value(A.COMBATE, CombatAttributes.MAX_VALUE)
	player.creature.equipment[&"main_weapon"] = &"garras_de_coral"
	assert_int(player.get_attribute(A.COMBATE)).is_equal(6)


func test_creature_defense_uses_the_armor_bonus() -> void:
	enemy.creature.equipment[&"armor"] = &"peitoral_de_escamas"
	enemy.is_defending = true
	controller.resolve_attack_hit(10, player, enemy, A.COMBATE)
	var defense: Dictionary = rolls.back().against
	assert_int(defense.terms[0].value).is_equal(1)
	assert_int(defense.total).is_equal(int(defense.natural) + 1)


func test_student_attack_uses_the_weapon_for_hit_and_damage() -> void:
	student.attributes.add_value(A.COMBATE, 2)
	student.equipment[&"main_weapon"] = &"arpao_de_pesca"
	## 9 + 3 alcança a CE 12; o dano básico é o atributo somado.
	assert_bool(controller.resolve_student_attack(9, enemy, A.COMBATE, 0, null)).is_true()
	assert_int(rolls.back().total).is_equal(12)
	assert_int(rolls.back().terms[0].value).is_equal(3)
	assert_int(enemy.creature.vida.current_value).is_equal(37)
	assert_int(student.attributes.get_value(A.COMBATE)).is_equal(2)


func test_quick_defense_uses_the_armor_bonus() -> void:
	student.equipment[&"armor"] = &"colete_de_couro_de_arraia"
	controller._pending_defense = {"attacker": enemy, "skill": ContentDB.student_skill(&"defesa_rapida")}
	controller._quick_defense_blocks(enemy, player, 10, A.COMBATE)
	var against: Dictionary = rolls.back().against
	assert_int(against.terms[0].value).is_equal(1)
	assert_int(against.total).is_equal(int(against.natural) + 1)


func test_charm_uses_the_accessory_bonus() -> void:
	state.wild_fight = true
	var other := _unit(CombatState.TEAM_ENEMY, Vector2i(2, 0))
	state.units.append(other)
	student.attributes.add_value(A.CARISMA, 1)
	student.known_skills.assign([&"apaziguar"])
	student.equipment[&"accessory_1"] = &"colar_de_buzios"
	## CD do nível 5 é 14: 12 + 1 falharia; com o colar, convence.
	assert_bool(controller.resolve_charm(12, enemy, ContentDB.student_skill(&"apaziguar"))).is_true()
	assert_int(rolls.back().total).is_equal(14)
	assert_str(String(rolls.back().outcome)).is_equal("charmed")


func test_initiative_uses_the_accessory_bonus() -> void:
	var plain := _initiative_of(false)
	assert_int(_initiative_of(true)).is_equal(plain + 1)


func _initiative_of(equipped: bool) -> int:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.forced_seed = 7
	add_child(combat)
	var mine := CreatureFactory.from_species(BalanceConfig.current().debug_player_species)
	if equipped:
		mine.equipment[&"accessory_1"] = &"guizo_de_concha"
	var players: Array[CreatureData] = [mine]
	var enemies: Array[CreatureData] = [CreatureFactory.from_species(BalanceConfig.current().debug_player_species)]
	combat.start_combat(players, enemies)
	for u: CombatUnit in combat.state.units:
		if u.creature == mine:
			return u.initiative
	return -999
