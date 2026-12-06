extends GdUnitTestSuite
## DayDriver (Story 3.2): passar o dia emite GameEvents.day_advanced e conta
## os ovos; o ovo de debug vem em ciclo pelas espécies com ovo.

const T := CreatureType.Type

var data: PlayerData
var days_seen: Array = []


func before_test() -> void:
	data = PlayerData.new()
	days_seen = []
	GameEvents.day_advanced.connect(_on_day)


func after_test() -> void:
	GameEvents.day_advanced.disconnect(_on_day)


func _on_day(day: int) -> void:
	days_seen.append(day)


func test_next_day_advances_and_emits_once() -> void:
	assert_int(DayDriver.next_day(data)).is_equal(2)
	assert_int(data.calendar.day).is_equal(2)
	assert_array(days_seen).is_equal([2])


func test_apply_day_counts_incubated_eggs() -> void:
	var egg := EggFactory.from_species(&"lobo_negro_do_mar")
	Hatchery.add_egg(data.hatchery, egg)
	Hatchery.rent(data.hatchery, T.BESTAS)
	Hatchery.place(data.hatchery, egg, T.BESTAS)
	DayDriver.apply_day(data)
	assert_int(egg.days_left).is_equal(4)


func test_apply_day_without_state_does_nothing() -> void:
	assert_array(DayDriver.apply_day(null)).is_empty()
	data.hatchery = null
	assert_array(DayDriver.apply_day(data)).is_empty()
	assert_object(data.hatchery).is_null()


func test_give_egg_cycles_the_egg_species() -> void:
	var ids: Array = []
	for i in 5:
		ids.append(String(DayDriver.give_egg(data, i).species_id))
	assert_array(ids).is_equal(["dragao_do_fim_filhote", "lobo_negro_do_mar", "serpente_basilisco", "tartaruga_de_cristal", "dragao_do_fim_filhote"])
	assert_int(data.hatchery.eggs.size()).is_equal(5)


func test_debug_actions_exist() -> void:
	assert_bool(InputMap.has_action("debug_day_next")).is_true()
	assert_bool(InputMap.has_action("debug_give_egg")).is_true()
	assert_bool(InputMap.has_action("interact")).is_true()
	assert_bool(InputMap.has_action("debug_give_adornment")).is_true()


## Story 3.3: adorno de debug (tecla H) em ciclo pelos adornos do ContentDB.
func test_give_adornment_cycles_and_goes_to_the_bag() -> void:
	var ids := ContentDB.adornment_ids()
	var first: AdornmentData = DayDriver.give_adornment(data, 0)
	assert_str(first.id).is_equal(ids[0])
	assert_str(DayDriver.give_adornment(data, ids.size()).id).is_equal(ids[0])
	assert_str(DayDriver.give_adornment(data, 1).id).is_equal(ids[1])
	assert_int(data.inventory.count_of(first)).is_equal(2)
	assert_object(DayDriver.give_adornment(null, 0)).is_null()


## Revisão da 3.3: os logs de ovos e adornos usam a categoria "eggs", que
## precisa estar na lista fixa do Log (senão cada linha vira aviso).
func test_eggs_is_a_log_category() -> void:
	assert_bool(Log.is_valid_category("eggs")).is_true()
