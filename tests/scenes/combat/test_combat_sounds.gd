extends GdUnitTestSuite
## Story 9.7: os sons tirados do estado da luta (cura, Vida baixa ao cruzar 25%,
## criatura caída).

const Sounds := preload("res://scenes/combat/combat_sounds.gd")

var _played: Array[StringName] = []
var _unit: CombatUnit
var _sounds: Sounds


func before_test() -> void:
	_played = []
	Sfx.played.connect(_on_played)
	_unit = CombatUnit.new()
	_unit.creature = CreatureFactory.from_species(&"slime")
	_unit.creature.vida.max_value = 100
	_unit.creature.vida.current_value = 100
	_sounds = Sounds.new()
	_sounds._state = CombatState.new()
	_sounds._state.units.append(_unit)
	_sounds.check()


func after_test() -> void:
	Sfx.played.disconnect(_on_played)


func _on_played(event: StringName) -> void:
	_played.append(event)


func _set_life(value: int) -> Array[StringName]:
	_played = []
	Sfx.reset_limits()
	_unit.creature.vida.current_value = value
	_sounds.check()
	return _played


func test_low_life_sounds_only_on_crossing() -> void:
	assert_array(_set_life(25)).is_empty()
	assert_array(_set_life(24)).contains_exactly([&"vida_baixa"])
	assert_array(_set_life(10)).is_empty()
	assert_array(_set_life(10)).is_empty()


func test_heal_and_fall() -> void:
	assert_array(_set_life(60)).is_empty()
	assert_array(_set_life(80)).contains_exactly([&"cura"])
	assert_array(_set_life(0)).contains_exactly([&"criatura_caida"])


func test_swapping_the_creature_is_silent() -> void:
	_played = []
	_unit.creature = CreatureFactory.from_species(&"slime")
	_unit.creature.vida.current_value = 1
	_sounds.check()
	assert_array(_played).is_empty()
