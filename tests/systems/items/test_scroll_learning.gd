extends GdUnitTestSuite
## Pergaminho de Conhecimento (Story 7.4): quem pode aprender, o ataque que entra,
## o que se esquece e o item que só sai quando o ataque entra.

const SCROLL := &"pergaminho_tubarao_alfa"
const ALPHA := &"tubarao_alfa"
const BITE := "Mandíbula Abissal"
const TIDE := "Maré Devoradora"

var _data: PlayerData
var _creature: CreatureData


func before_test() -> void:
	_data = PlayerData.new()
	_creature = CreatureFactory.from_species(&"lobo_negro_do_mar", 5)
	_creature.energia.mana = Stat.new(10)
	_data.inventory.add_creature(_creature)
	_data.inventory.add_item(_scroll(), 1)


func _scroll() -> ItemData:
	return ContentDB.item(SCROLL)


func _names() -> Array:
	return _creature.attacks.map(func(a: AttackData) -> String: return a.attack_name)


func _species_names(id: StringName) -> Array:
	return ContentDB.species(id).attacks.map(func(a: AttackData) -> String: return a.attack_name)


## Completa a lista com ataques quaisquer até o teto.
func _fill() -> void:
	while _creature.attacks.size() < CreatureData.MAX_ATTACKS:
		var filler := AttackData.new()
		filler.attack_name = "Extra %d" % _creature.attacks.size()
		_creature.add_attack(filler)


func test_the_scroll_teaches_the_attacks_of_the_alpha_itself() -> void:
	assert_array(ScrollLearning.attacks_of(_scroll())).is_equal(ContentDB.species(ALPHA).attacks)
	assert_array(ScrollLearning.attacks_of(ContentDB.item(&"pocao_pequena"))).is_empty()


func test_learning_gives_an_own_copy_and_spends_the_scroll() -> void:
	var before := _names()
	var species_before := _species_names(&"lobo_negro_do_mar")
	assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 0)).is_empty()
	assert_array(_names()).is_equal(before + [BITE])
	var learned: AttackData = _creature.attacks.back()
	var source: AttackData = ContentDB.species(ALPHA).attacks[0]
	assert_object(learned).is_not_same(source)
	assert_int(learned.damage_dice).is_equal(source.damage_dice)
	assert_int(_data.inventory.count_of(_scroll())).is_equal(0)
	assert_array(_species_names(&"lobo_negro_do_mar")).is_equal(species_before)
	assert_array(_species_names(ALPHA)).is_equal([BITE, TIDE])


func test_a_known_attack_or_a_missing_resource_is_refused_without_spending() -> void:
	_creature.energia.mana = Stat.new(3)
	assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 1)).is_equal(ScrollLearning.ERR_RESOURCE)
	_data.inventory.add_item(_scroll(), 1)
	assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 0)).is_empty()
	assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 0)).is_equal(ScrollLearning.ERR_KNOWN)
	assert_int(_data.inventory.count_of(_scroll())).is_equal(1)


func test_the_maximum_resource_counts_not_the_current_one() -> void:
	_creature.energia.mana = Stat.new(4, 0)
	_creature.vigor.current_value = 0
	for attack in ScrollLearning.attacks_of(_scroll()):
		assert_str(ScrollLearning.attack_error(_creature, attack)).is_empty()


func test_creature_compatibility_says_why() -> void:
	assert_str(ScrollLearning.creature_error(_scroll(), _creature)).is_empty()
	_creature.vigor = Stat.new(3)
	_creature.energia.mana = Stat.new(0)
	assert_str(ScrollLearning.creature_error(_scroll(), _creature)).is_equal(ScrollLearning.ERR_CANNOT_PAY)
	_creature.vigor = Stat.new(20)
	_creature.energia.mana = Stat.new(20)
	_data.inventory.add_item(_scroll(), 1)
	ScrollLearning.learn(_data, _scroll(), _creature, 0)
	ScrollLearning.learn(_data, _scroll(), _creature, 1)
	assert_str(ScrollLearning.creature_error(_scroll(), _creature)).is_equal(ScrollLearning.ERR_NOTHING_NEW)


func test_without_scroll_or_outside_the_team_nothing_changes() -> void:
	var stranger := CreatureFactory.from_species(&"lobo_negro_do_mar", 5)
	assert_str(ScrollLearning.learn(_data, _scroll(), stranger, 0)).is_equal(ScrollLearning.ERR_GONE)
	assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 9)).is_equal(ScrollLearning.ERR_GONE)
	assert_str(ScrollLearning.learn(_data, ContentDB.item(&"pocao_pequena"), _creature, 0)) \
			.is_equal(ScrollLearning.ERR_GONE)
	assert_int(_data.inventory.count_of(_scroll())).is_equal(1)
	_data.inventory.remove_item(_scroll(), 1)
	var before := _names()
	assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 0)).is_equal(ScrollLearning.ERR_GONE)
	assert_array(_names()).is_equal(before)


func test_with_six_attacks_one_must_be_forgotten() -> void:
	_fill()
	var before := _names()
	assert_bool(ScrollLearning.needs_forget(_creature)).is_true()
	for forget: int in [-1, CreatureData.MAX_ATTACKS]:
		assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 0, forget)).is_equal(ScrollLearning.ERR_FORGET)
	assert_array(_names()).is_equal(before)
	assert_int(_data.inventory.count_of(_scroll())).is_equal(1)
	assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 0, 0)).is_empty()
	assert_int(_creature.attacks.size()).is_equal(CreatureData.MAX_ATTACKS)
	assert_array(_names()).is_equal(before.slice(1) + [BITE])
	assert_array(_creature.forgotten_attacks).is_equal([before[0]])


func test_forgetting_a_learned_attack_leaves_no_trace_of_it() -> void:
	_data.inventory.add_item(_scroll(), 1)
	ScrollLearning.learn(_data, _scroll(), _creature, 0)
	_fill()
	assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 1, _names().find(BITE))).is_empty()
	assert_array(_names()).not_contains([BITE]).contains([TIDE])
	assert_array(_creature.learned_attacks.keys()).is_equal([TIDE])
	assert_array(_creature.forgotten_attacks).is_empty()


func test_forget_index_is_refused_while_there_is_room() -> void:
	assert_str(ScrollLearning.learn(_data, _scroll(), _creature, 0, 0)).is_equal(ScrollLearning.ERR_FORGET)
	assert_int(_data.inventory.count_of(_scroll())).is_equal(1)
