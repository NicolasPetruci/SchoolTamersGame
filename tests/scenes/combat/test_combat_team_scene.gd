extends GdUnitTestSuite
## Story 3.4 pela cena de combate de verdade (start_combat): com o time de 3,
## 1 criatura fica em campo e as outras 2 na reserva; o estábulo nunca entra;
## a ordem do time (Stable.move_to_front) decide quem entra primeiro.

const CombatScene := preload("res://scenes/combat/combat.tscn")

var inv: InventoryData


func before_test() -> void:
	inv = InventoryData.new()
	for n in ["Breu", "Maré", "Pedra"]:
		inv.tamed_creatures.append(_creature(n))
	inv.stable_creatures.append(_creature("Brisa"))


func _creature(name: String) -> CreatureData:
	var c := CreatureFactory.from_species(BalanceConfig.current().debug_player_species)
	c.creature_name = name
	return c


## Como o main.gd no solo: o time é o próprio tamed_creatures.
func _combat() -> Node:
	var combat: Node = auto_free(CombatScene.instantiate())
	combat.network_mode = "local"
	combat.forced_seed = 7
	add_child(combat)
	var enemies: Array[CreatureData] = [_creature("inimiga")]
	combat.start_combat(inv.tamed_creatures, enemies)
	return combat


func _player_units(combat: Node) -> Array:
	return combat.state.units.filter(func(u: CombatUnit) -> bool: return u.team == CombatState.TEAM_PLAYER)


func _names(list: Array) -> Array:
	return list.map(func(c: CreatureData) -> String: return c.creature_name)


func test_one_in_field_two_in_reserve_stable_out() -> void:
	var combat := _combat()
	var field := _player_units(combat)
	assert_int(field.size()).is_equal(1)
	assert_str(field[0].creature.creature_name).is_equal("Breu")
	assert_array(_names(combat.state.player_bench)).is_equal(["Maré", "Pedra"])
	assert_bool(_names(combat.state.player_bench).has("Brisa")).is_false()


func test_team_order_decides_who_enters() -> void:
	Stable.move_to_front(inv, inv.tamed_creatures[2])
	var combat := _combat()
	assert_str(_player_units(combat)[0].creature.creature_name).is_equal("Pedra")
	assert_array(_names(combat.state.player_bench)).is_equal(["Breu", "Maré"])


func test_fallen_front_creature_gives_way_to_the_next_alive() -> void:
	inv.tamed_creatures[0].vida.current_value = 0
	var combat := _combat()
	assert_int(_player_units(combat).size()).is_equal(1)
	assert_str(_player_units(combat)[0].creature.creature_name).is_equal("Maré")
	## A caída fica na reserva (só aparece na bolsa; a troca a recusa).
	assert_array(_names(combat.state.player_bench)).is_equal(["Breu", "Pedra"])
