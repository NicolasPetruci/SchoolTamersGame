extends GdUnitTestSuite
## Estábulo (Story 3.4, FR30): o time tem até 3 criaturas, as outras ficam
## guardadas. Guardar, levar, trocar na mesma posição, pôr na frente, receber
## criatura nova e curar todo mundo.

var inv: InventoryData


func before_test() -> void:
	inv = InventoryData.new()


func _creature(name: String, vida: int = 10) -> CreatureData:
	var c := CreatureData.new()
	c.creature_name = name
	c.vida = Stat.new(vida)
	return c


## Time com os nomes dados e estábulo com os outros.
func _setup(team: Array, stable: Array) -> Dictionary:
	var by_name := {}
	for n in team:
		var c := _creature(n)
		inv.tamed_creatures.append(c)
		by_name[n] = c
	for n in stable:
		var c := _creature(n)
		inv.stable_creatures.append(c)
		by_name[n] = c
	return by_name


func _names(list: Array[CreatureData]) -> Array:
	var out := []
	for c in list:
		out.append(c.creature_name)
	return out


func test_store_moves_to_the_end_of_the_stable() -> void:
	var c := _setup(["A", "B", "C"], ["X"])
	assert_str(Stable.store(inv, c["B"])).is_empty()
	assert_array(_names(inv.tamed_creatures)).is_equal(["A", "C"])
	assert_array(_names(inv.stable_creatures)).is_equal(["X", "B"])


func test_store_refusals() -> void:
	var c := _setup(["A"], ["X"])
	assert_str(Stable.store(inv, c["X"])).is_equal(Stable.ERR_NOT_IN_TEAM)
	assert_str(Stable.store(inv, c["A"])).is_equal(Stable.ERR_LAST_IN_TEAM)
	assert_str(Stable.store(inv, null)).is_equal(Stable.ERR_NOT_IN_TEAM)
	assert_array(_names(inv.tamed_creatures)).is_equal(["A"])


func test_take_moves_to_the_end_of_the_team() -> void:
	var c := _setup(["A"], ["X", "Y"])
	assert_str(Stable.take(inv, c["Y"])).is_empty()
	assert_array(_names(inv.tamed_creatures)).is_equal(["A", "Y"])
	assert_array(_names(inv.stable_creatures)).is_equal(["X"])


func test_take_refusals() -> void:
	var c := _setup(["A", "B", "C"], ["X"])
	assert_str(Stable.take(inv, c["X"])).is_equal(Stable.ERR_TEAM_FULL)
	assert_str(Stable.take(inv, c["A"])).is_equal(Stable.ERR_NOT_IN_STABLE)
	assert_array(_names(inv.stable_creatures)).is_equal(["X"])


func test_swap_keeps_both_positions() -> void:
	var c := _setup(["A", "B", "C"], ["X", "Y", "Z"])
	assert_str(Stable.swap(inv, c["B"], c["Y"])).is_empty()
	assert_array(_names(inv.tamed_creatures)).is_equal(["A", "Y", "C"])
	assert_array(_names(inv.stable_creatures)).is_equal(["X", "B", "Z"])


func test_swap_refusals() -> void:
	var c := _setup(["A", "B"], ["X"])
	assert_str(Stable.swap(inv, c["X"], c["A"])).is_equal(Stable.ERR_NOT_IN_TEAM)
	assert_str(Stable.swap(inv, c["A"], c["B"])).is_equal(Stable.ERR_NOT_IN_STABLE)
	assert_array(_names(inv.tamed_creatures)).is_equal(["A", "B"])
	assert_array(_names(inv.stable_creatures)).is_equal(["X"])


func test_move_to_front() -> void:
	var c := _setup(["A", "B", "C"], ["X"])
	assert_str(Stable.move_to_front(inv, c["C"])).is_empty()
	assert_array(_names(inv.tamed_creatures)).is_equal(["C", "A", "B"])
	assert_str(Stable.move_to_front(inv, c["X"])).is_equal(Stable.ERR_NOT_IN_TEAM)


func test_receive_goes_to_team_then_stable() -> void:
	_setup(["A", "B"], [])
	assert_bool(Stable.receive(inv, _creature("C"))).is_true()
	assert_bool(Stable.receive(inv, _creature("D"))).is_false()
	assert_array(_names(inv.tamed_creatures)).is_equal(["A", "B", "C"])
	assert_array(_names(inv.stable_creatures)).is_equal(["D"])


func test_fallen_creature_can_go_and_come_back() -> void:
	var c := _setup(["A", "B"], ["X"])
	c["A"].vida.current_value = 0
	assert_str(Stable.store(inv, c["A"])).is_empty()
	assert_str(Stable.take(inv, c["A"])).is_empty()
	assert_array(_names(inv.tamed_creatures)).is_equal(["B", "A"])


func test_team_of_fallen_is_fixed_by_a_swap() -> void:
	var c := _setup(["A"], ["X"])
	c["A"].vida.current_value = 0
	assert_str(Stable.swap(inv, c["A"], c["X"])).is_empty()
	assert_bool(inv.tamed_creatures[0].is_alive()).is_true()


func test_heal_all_heals_team_and_stable() -> void:
	var c := _setup(["A"], ["X"])
	for n in ["A", "X"]:
		var creature: CreatureData = c[n]
		creature.vida.current_value = 1
		creature.vigor = Stat.new(6)
		creature.vigor.current_value = 2
		creature.energia.mana = Stat.new(5)
		creature.energia.mana.current_value = 0
	Stable.heal_all(inv)
	for n in ["A", "X"]:
		var creature: CreatureData = c[n]
		assert_int(creature.vida.current_value).is_equal(10)
		assert_int(creature.vigor.current_value).is_equal(6)
		assert_int(creature.energia.mana.current_value).is_equal(5)


func test_stable_starts_empty() -> void:
	assert_array(InventoryData.new().stable_creatures).is_empty()


## Ida e volta pelo .tres do protótipo (o caminho da importação da 4.1; o
## JSON tem o seu teste no test_save_serializer): time, ordem e estábulo iguais.
func test_save_round_trip_keeps_team_and_stable() -> void:
	var data := PlayerData.new()
	for n in ["Breu", "Maré"]:
		data.inventory.tamed_creatures.append(_creature(n))
	for n in ["Pedra", "Brisa"]:
		data.inventory.stable_creatures.append(_creature(n))
	var path := "user://test_stable_roundtrip.tres"
	assert_int(ResourceSaver.save(data.duplicate(true), path)).is_equal(OK)
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerData
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	assert_array(_names(loaded.inventory.tamed_creatures)).is_equal(["Breu", "Maré"])
	assert_array(_names(loaded.inventory.stable_creatures)).is_equal(["Pedra", "Brisa"])


## Save de verdade de antes da 3.4 (sem o campo): abre com o estábulo vazio.
func test_save_before_3_4_has_an_empty_stable() -> void:
	var loaded := ResourceLoader.load("res://tests/fixtures/saves/player_ovo_antes_da_3_3.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerData
	assert_object(loaded).is_not_null()
	assert_array(loaded.inventory.stable_creatures).is_empty()


## Revisão da 3.4: guardar não deixa o time só com caídas.
func test_store_refuses_the_last_creature_standing() -> void:
	var c := _setup(["A", "B"], [])
	c["B"].vida.current_value = 0
	assert_str(Stable.store_error(inv, c["A"])).is_equal(Stable.ERR_LAST_ALIVE)
	assert_str(Stable.store(inv, c["A"])).is_equal(Stable.ERR_LAST_ALIVE)
	assert_array(_names(inv.tamed_creatures)).is_equal(["A", "B"])
	assert_str(Stable.store(inv, c["B"])).is_empty()


func test_swap_refuses_last_standing_for_a_fallen_one() -> void:
	var c := _setup(["A", "B"], ["X", "Y"])
	c["B"].vida.current_value = 0
	c["X"].vida.current_value = 0
	assert_str(Stable.swap(inv, c["A"], c["X"])).is_equal(Stable.ERR_LAST_ALIVE)
	assert_array(_names(inv.tamed_creatures)).is_equal(["A", "B"])
	## Trocar a de pé por outra de pé, ou uma caída por qualquer uma, pode.
	assert_str(Stable.swap(inv, c["A"], c["Y"])).is_empty()
	assert_str(Stable.swap(inv, c["B"], c["X"])).is_empty()


func test_all_fallen_team_can_still_move() -> void:
	var c := _setup(["A", "B"], ["X"])
	c["A"].vida.current_value = 0
	c["B"].vida.current_value = 0
	c["X"].vida.current_value = 0
	assert_str(Stable.store(inv, c["A"])).is_empty()
	assert_str(Stable.swap(inv, c["B"], c["X"])).is_empty()


func test_receive_ignores_null_and_owned_creatures() -> void:
	var c := _setup(["A"], ["X"])
	assert_bool(Stable.receive(inv, null)).is_false()
	assert_bool(Stable.receive(inv, c["A"])).is_false()
	assert_bool(Stable.receive(inv, c["X"])).is_false()
	assert_array(_names(inv.tamed_creatures)).is_equal(["A"])
	assert_array(_names(inv.stable_creatures)).is_equal(["X"])
