extends GdUnitTestSuite
## Sinergia espécie × classe (Story 2.7, FR22): a criatura do jogador ganha o
## bônus de acerto da sua espécie para a classe do aluno, e o bônus aparece na
## conta da rolagem como termo SYNERGY. Sem cena: estado, eventos e controlador
## montados à mão, como em test_combat_reactions.gd.

const DRAGON := &"dragao_do_fim_filhote"

var state: CombatState
var events: CombatEvents
var controller: CombatController
var player: CombatUnit
var enemy: CombatUnit
var rolls: Array = []


func _unit(team: int, pos: Vector2i, species_id: StringName) -> CombatUnit:
	var u := CombatUnit.new()
	u.creature = CreatureData.new()
	u.creature.creature_name = "time%d" % team
	u.creature.species_id = species_id
	u.creature.vida = Stat.new(50)
	u.creature.dodge_class = 10
	u.team = team
	u.grid_pos = pos
	return u


func _student(class_id: StringName) -> StudentData:
	var s := StudentData.new()
	s.student_name = "Lia"
	s.student_class_id = class_id
	return s


func before_test() -> void:
	Dice.set_seed(1)
	state = CombatState.new()
	events = CombatEvents.new()
	controller = CombatController.new(state, events)
	player = _unit(CombatState.TEAM_PLAYER, Vector2i(0, 0), DRAGON)
	enemy = _unit(CombatState.TEAM_ENEMY, Vector2i(1, 0), DRAGON)
	state.units.assign([player, enemy])
	state.turn_order.assign([player, enemy])
	state.valid_cells = {Vector2i(0, 0): true, Vector2i(1, 0): true}
	state.student = _student(&"mago")
	rolls = []
	events.roll_made.connect(func(roll: Dictionary) -> void: rolls.append(roll))


func _synergy_terms(terms: Array) -> Array:
	return terms.filter(func(t: Dictionary) -> bool: return t.label == &"SYNERGY")


func _attr() -> CombatAttributes.AttributeType:
	return CombatAttributes.AttributeType.COMBATE


func test_mage_with_dragon_gets_plus_three() -> void:
	var terms := controller.hit_terms(player, enemy, _attr())
	assert_array(_synergy_terms(terms)).is_equal([{"label": &"SYNERGY", "value": 3}])


func test_synergy_comes_after_blessing_and_before_hinder() -> void:
	player.add_guard(EffectCatalog.Kind.ABENCOAR, 2, 1)
	player.hit_penalty = 2
	var labels: Array = controller.hit_terms(player, enemy, _attr()).map(func(t: Dictionary) -> StringName: return t.label)
	assert_array(labels).is_equal([&"COMBATE", &"BLESSING", &"SYNERGY", &"HINDER"])


func test_zero_synergy_class_shows_no_term() -> void:
	state.student = _student(&"curandeiro")
	assert_array(_synergy_terms(controller.hit_terms(player, enemy, _attr()))).is_empty()


func test_no_student_no_synergy() -> void:
	state.student = null
	assert_array(_synergy_terms(controller.hit_terms(player, enemy, _attr()))).is_empty()


func test_enemy_never_gets_synergy() -> void:
	assert_array(_synergy_terms(controller.hit_terms(enemy, player, _attr()))).is_empty()


func test_creature_without_species_id_gets_none() -> void:
	player.creature.species_id = &""
	assert_array(_synergy_terms(controller.hit_terms(player, enemy, _attr()))).is_empty()


## Regra de verdade: natural 8 + Combate 0 erra a CE 10; com +3 da sinergia
## (11) acerta. A conta emitida traz o termo e o total com o bônus.
func test_synergy_turns_a_miss_into_a_hit() -> void:
	player.creature.attributes.combate = 0
	enemy.dodges_remaining = 1
	assert_bool(controller.resolve_attack_hit(8, player, enemy, _attr())).is_true()
	assert_int(rolls.size()).is_equal(1)
	assert_array(_synergy_terms(rolls[0].terms)).is_not_empty()
	assert_int(rolls[0].total).is_equal(11)
	assert_that(rolls[0].outcome).is_equal(&"hit")

	state.student = _student(&"curandeiro")
	enemy.dodges_remaining = 1
	assert_bool(controller.resolve_attack_hit(8, player, enemy, _attr())).is_false()
	assert_array(_synergy_terms(rolls[1].terms)).is_empty()
	assert_int(rolls[1].total).is_equal(8)


## Caminho completo do comando: o ataque básico do jogador emite a rolagem
## com a sinergia (seed 1 = 18 natural, nem 1 nem 20).
func test_player_basic_attack_roll_shows_synergy() -> void:
	enemy.dodges_remaining = 1
	controller.begin_first_round()
	controller.start_next_turn()
	rolls.clear()
	Dice.set_seed(1)
	assert_bool(controller.submit(CombatController.command(&"basic_attack", state.index_of(player), {"cell": enemy.grid_pos}))).is_true()
	var hits := rolls.filter(func(r: Dictionary) -> bool: return r.actor == player)
	assert_int(hits.size()).is_equal(1)
	## 1 ou 20 natural não mostram termos: o seed tem de dar um natural do meio.
	assert_int(hits[0].natural).is_between(2, 19)
	assert_array(_synergy_terms(hits[0].terms)).is_equal([{"label": &"SYNERGY", "value": 3}])
	assert_int(hits[0].total).is_equal(hits[0].natural + 3)


## A Fagulha do jogo novo vem da CreatureFactory, com species_id (AC 5).
func test_new_game_starter_has_species_id() -> void:
	var player_scene: Node = auto_free(load("res://scenes/player/player.gd").new())
	var starter: CreatureData = player_scene._new_starter()
	assert_str(String(starter.species_id)).is_equal(String(DRAGON))
	assert_str(starter.creature_name).is_equal("Fagulha")


## Sem a espécie no ContentDB, a criatura inicial cai no starter_creature, mas
## com o species_id pedido (a sinergia vale igual).
func test_starter_fallback_keeps_species_id() -> void:
	var player_scene: Node = auto_free(load("res://scenes/player/player.gd").new())
	var starter: CreatureData = player_scene._new_starter(&"especie_que_nao_existe")
	assert_object(starter).is_not_null()
	assert_str(starter.creature_name).is_equal("Fagulha")
	assert_str(String(starter.species_id)).is_equal("especie_que_nao_existe")
