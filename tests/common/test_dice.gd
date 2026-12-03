extends GdUnitTestSuite
## Testes do Dice com seed (AC1/AC2 da Story 1.2).


func before_test() -> void:
	## Estado estático compartilhado: cada teste começa do mesmo ponto,
	## sem depender da ordem dos testes.
	Dice.set_seed(1)


func test_same_seed_gives_same_sequence() -> void:
	Dice.set_seed(12345)
	var first: Array[int] = []
	for i in 50:
		first.append(Dice.roll(20))
	Dice.set_seed(12345)
	var second: Array[int] = []
	for i in 50:
		second.append(Dice.roll(20))
	assert_array(second).is_equal(first)


func test_different_seeds_give_different_sequences() -> void:
	Dice.set_seed(1)
	var a: Array[int] = []
	for i in 20:
		a.append(Dice.roll(20))
	Dice.set_seed(2)
	var b: Array[int] = []
	for i in 20:
		b.append(Dice.roll(20))
	assert_array(b).is_not_equal(a)


func test_roll_stays_in_range() -> void:
	Dice.set_seed(7)
	var seen := {}
	for i in 500:
		var v := Dice.roll(6)
		assert_int(v).is_between(1, 6)
		seen[v] = true
	# 500 rolagens de d6 passam por todas as faces
	assert_int(seen.size()).is_equal(6)


func test_roll_one_sided_is_always_one() -> void:
	for i in 10:
		assert_int(Dice.roll(1)).is_equal(1)


func test_roll_invalid_sides_returns_one() -> void:
	# push_error esperado; o jogo não pode quebrar
	assert_int(Dice.roll(0)).is_equal(1)
	assert_int(Dice.roll(-3)).is_equal(1)


func test_range_i_includes_both_ends() -> void:
	Dice.set_seed(99)
	var seen := {}
	for i in 300:
		var v := Dice.range_i(3, 5)
		assert_int(v).is_between(3, 5)
		seen[v] = true
	assert_int(seen.size()).is_equal(3)


func test_chance_extremes() -> void:
	Dice.set_seed(5)
	for i in 100:
		assert_bool(Dice.chance(0.0)).is_false()
		assert_bool(Dice.chance(1.0)).is_true()


func test_pick_returns_element_and_null_on_empty() -> void:
	Dice.set_seed(3)
	var options := ["a", "b", "c"]
	for i in 30:
		assert_bool(options.has(Dice.pick(options))).is_true()
	assert_object(Dice.pick([])).is_null()


func test_begin_combat_with_seed_stores_it_and_reproduces() -> void:
	assert_int(Dice.begin_combat(123)).is_equal(123)
	assert_int(Dice.last_combat_seed).is_equal(123)
	var first := [Dice.roll(20), Dice.roll(20), Dice.roll(20)]
	Dice.begin_combat(123)
	assert_array([Dice.roll(20), Dice.roll(20), Dice.roll(20)]).is_equal(first)


func test_begin_combat_without_seed_generates_new_seeds() -> void:
	var s1 := Dice.begin_combat()
	assert_int(Dice.last_combat_seed).is_equal(s1)
	var s2 := Dice.begin_combat()
	assert_int(s2).is_not_equal(s1)


func test_world_rng_does_not_disturb_combat_sequence() -> void:
	# Os monstros do overworld continuam vagando durante a luta: as rolagens
	# deles não podem mudar a sequência do combate.
	Dice.begin_combat(55)
	var clean: Array[int] = [Dice.roll(20), Dice.roll(20), Dice.roll(20)]
	Dice.begin_combat(55)
	var mixed: Array[int] = []
	for i in 3:
		Dice.world.randf()
		Dice.world.randi_range(1, 100)
		mixed.append(Dice.roll(20))
	assert_array(mixed).is_equal(clean)


func test_shuffle_same_seed_same_order_and_keeps_elements() -> void:
	var a := range(20)
	var b := range(20)
	Dice.set_seed(31)
	Dice.shuffle(a)
	Dice.set_seed(31)
	Dice.shuffle(b)
	assert_array(b).is_equal(a)
	assert_array(a).is_not_equal(range(20))
	var sorted := a.duplicate()
	sorted.sort()
	assert_array(sorted).is_equal(range(20))


func test_shuffle_handles_empty_and_single() -> void:
	var empty := []
	Dice.shuffle(empty)
	assert_array(empty).is_empty()
	var one := ["x"]
	Dice.shuffle(one)
	assert_array(one).is_equal(["x"])


func test_auto_seed_does_not_depend_on_combat_rolls() -> void:
	# O seed sorteado vem do RNG do overworld: rolar no combate não o muda.
	Dice.world.seed = 8
	Dice.set_seed(100)
	var s1 := Dice.begin_combat()
	Dice.world.seed = 8
	Dice.set_seed(100)
	for i in 10:
		Dice.roll(20)
	assert_int(Dice.begin_combat()).is_equal(s1)
