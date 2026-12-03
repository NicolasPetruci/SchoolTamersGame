extends GdUnitTestSuite
## Testes das regras puras de acerto, esquiva, defesa, críticos e iniciativa (FR2-FR4).


func before_test() -> void:
	Dice.set_seed(1)


# --- resolve_hit: sem esquiva ---

func test_no_dodges_left_always_hits_without_using_dodge() -> void:
	var r := CombatRules.resolve_hit(2, 0, 0, 30, false, 0, 0)
	assert_bool(r.hit).is_true()
	assert_bool(r.dodge_used).is_false()
	assert_str(String(r.reason)).is_equal("no_dodges")


func test_no_dodges_left_hits_even_when_defending() -> void:
	var r := CombatRules.resolve_hit(2, 0, 0, 10, true, 20, 10)
	assert_bool(r.hit).is_true()
	assert_str(String(r.reason)).is_equal("no_dodges")


# --- resolve_hit: CE (sem defender) ---

func test_hit_when_roll_ties_dodge_class() -> void:
	# 7 + 3 = 10 contra CE 10: empate acerta (>=)
	var r := CombatRules.resolve_hit(7, 3, 1, 10, false, 0, 0)
	assert_bool(r.hit).is_true()
	assert_bool(r.dodge_used).is_true()
	assert_str(String(r.reason)).is_equal("dodge_class")


func test_miss_when_roll_below_dodge_class() -> void:
	var r := CombatRules.resolve_hit(6, 3, 1, 10, false, 0, 0)
	assert_bool(r.hit).is_false()
	assert_bool(r.dodge_used).is_true()


func test_negative_bonus_can_make_attack_miss() -> void:
	# altura -5 contra um alvo mais alto
	var r := CombatRules.resolve_hit(12, -5, 1, 10, false, 0, 0)
	assert_bool(r.hit).is_false()


# --- resolve_hit: defendendo (teste oposto) ---

func test_defense_fumble_lets_attack_hit() -> void:
	var r := CombatRules.resolve_hit(2, 0, 1, 10, true, 1, 10)
	assert_bool(r.hit).is_true()
	assert_bool(r.dodge_used).is_true()
	assert_str(String(r.reason)).is_equal("defense_fumble")


func test_defense_natural_20_blocks() -> void:
	var r := CombatRules.resolve_hit(19, 10, 1, 10, true, 20, 0)
	assert_bool(r.hit).is_false()
	assert_str(String(r.reason)).is_equal("perfect_block")


func test_opposed_roll_tie_hits() -> void:
	# ataque 10 + 2 = 12; defesa 9 + Resistência 3 = 12
	var r := CombatRules.resolve_hit(10, 2, 1, 10, true, 9, 3)
	assert_bool(r.hit).is_true()
	assert_str(String(r.reason)).is_equal("opposed")


func test_opposed_roll_lower_misses() -> void:
	var r := CombatRules.resolve_hit(10, 2, 1, 10, true, 10, 3)
	assert_bool(r.hit).is_false()
	assert_bool(r.dodge_used).is_true()


func test_defending_ignores_dodge_class() -> void:
	# CE altíssima não importa quando o alvo defende
	var r := CombatRules.resolve_hit(10, 0, 1, 99, true, 5, 0)
	assert_bool(r.hit).is_true()


# --- altura ---

func test_height_higher_target_gives_minus_5() -> void:
	assert_int(CombatRules.height_to_hit_modifier(0, 1, true)).is_equal(-5)


func test_height_lower_target_gives_plus_5() -> void:
	assert_int(CombatRules.height_to_hit_modifier(1, 0, true)).is_equal(5)


func test_height_same_level_gives_zero() -> void:
	assert_int(CombatRules.height_to_hit_modifier(1, 1, true)).is_equal(0)


func test_height_not_adjacent_gives_zero() -> void:
	assert_int(CombatRules.height_to_hit_modifier(0, 1, false)).is_equal(0)
	assert_int(CombatRules.height_to_hit_modifier(1, 0, false)).is_equal(0)


# --- críticos ---

func test_critical_only_on_natural_20() -> void:
	assert_bool(CombatRules.is_critical(20)).is_true()
	assert_bool(CombatRules.is_critical(19)).is_false()
	assert_bool(CombatRules.is_critical(1)).is_false()


func test_fumble_only_on_natural_1() -> void:
	assert_bool(CombatRules.is_fumble(1)).is_true()
	assert_bool(CombatRules.is_fumble(2)).is_false()
	assert_bool(CombatRules.is_fumble(20)).is_false()


# --- iniciativa ---

func test_initiative_adds_sentidos() -> void:
	assert_int(CombatRules.initiative(12, 3)).is_equal(15)
	assert_int(CombatRules.initiative(1, -2)).is_equal(-1)


func test_initiative_order_is_descending() -> void:
	var order := CombatRules.sort_by_initiative([{"i": 5}, {"i": 18}, {"i": 11}], func(u): return u.i)
	assert_array(order.map(func(u): return u.i)).is_equal([18, 11, 5])


# --- com Dice e seed fixo ---

func test_same_seed_gives_same_initiatives() -> void:
	Dice.set_seed(4242)
	var first: Array[int] = []
	for i in 6:
		first.append(CombatRules.initiative(Dice.roll(20), 2))
	Dice.set_seed(4242)
	var second: Array[int] = []
	for i in 6:
		second.append(CombatRules.initiative(Dice.roll(20), 2))
	assert_array(second).is_equal(first)
