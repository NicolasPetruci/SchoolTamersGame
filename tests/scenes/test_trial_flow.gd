extends GdUnitTestSuite
## Story 7.1 na vila: a escolha ao falar com o Xamã, a confirmação com as regras,
## o banner, a luta sem itens e a fala dele na volta.

const RegionScene := preload("res://scenes/region/region.tscn")
const CombatScript := preload("res://scenes/combat/combat.gd")
const DiagonalBannerScript := preload("res://scenes/common/diagonal_banner.gd")
const Service := preload("res://systems/trials/trial_service.gd")
const TOBIAS := &"tobias_brisamar"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_peer: MultiplayerPeer
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	_player = PlayerData.new()
	var creature := CreatureFactory.from_species(&"lobo_negro_do_mar")
	## Vida de sobra: se a alfa agir primeiro, a luta não acaba dentro do start.
	creature.vida.max_value = 500
	creature.vida.current_value = 500
	_player.inventory.tamed_creatures.append(creature)
	_player.student = StudentData.new()
	_player.student.student_name = "Lia"
	## Beat visto e a obrigatória (semana 3) já feita: a oferta é a livre.
	_player.calendar.day = 22
	_player.calendar.fired_beats.append(&"provacao")
	_new_week()
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)
	GameState.player = _player


## A tentativa anterior fica na semana passada.
func _new_week() -> void:
	_player.trials.last_attempt_days = {&"vila_allegria": 17}


func after_test() -> void:
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0


func _region() -> Node2D:
	GameState.travel_arrival = TravelArrival.REGION
	var region: Node2D = auto_free(RegionScene.instantiate())
	region.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(region)
	return region


func _frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame


func _dialog(map: Node) -> ChoiceDialog:
	for child in map.get_children():
		if child is ChoiceDialog and not child.is_queued_for_deletion():
			return child
	return null


func _labels(dialog: ChoiceDialog) -> Array:
	return dialog.buttons().map(func(b: Button) -> String: return b.text)


func _press(map: Node, index: int) -> void:
	_dialog(map).buttons()[index].pressed.emit()
	await _frames()


func _talk(map: Node) -> void:
	map._talk_flow.talk(TOBIAS)
	await _frames()


func test_shaman_offers_talk_trial_or_later_and_cancel_keeps_everything() -> void:
	var region := _region()
	await _talk(region)
	var trial := Service.trial_of(TOBIAS)
	assert_str(_dialog(region).text()).contains(tr(trial.retry_key))
	assert_array(_labels(_dialog(region))).is_equal(["Conversar", "Provação", "Agora não"])
	await _press(region, 2)
	assert_object(_dialog(region)).is_null()
	assert_bool(region._talk_flow.is_busy()).is_false()
	assert_bool(Friendship.mission_in_progress(ContentDB.npc(TOBIAS), _player)).is_false()


func test_the_rules_are_shown_and_refusing_starts_nothing() -> void:
	var region := _region()
	await _talk(region)
	await _press(region, 1)
	assert_str(_dialog(region).text()).is_equal(tr("TRIAL.RULES"))
	await _press(region, 1)
	assert_object(region._talk_flow.trial_flow.get_node_or_null("Combat")).is_null()
	assert_bool(region._talk_flow.is_busy()).is_false()


func test_without_creatures_the_shaman_only_talks() -> void:
	_player.inventory.tamed_creatures.clear()
	var region := _region()
	await _talk(region)
	var dialog := _dialog(region)
	if dialog != null:
		assert_array(_labels(dialog)).not_contains(["Provação"])


func _enter_the_trial(region: Node2D) -> CanvasLayer:
	await _talk(region)
	await _press(region, 1)
	await _press(region, 0)
	return region._talk_flow.trial_flow.get_node_or_null("Combat")


func test_trial_fight_has_banner_alpha_and_no_items() -> void:
	var region := _region()
	var combat := await _enter_the_trial(region)
	assert_object(combat).is_not_null()
	assert_bool(combat.items_allowed).is_false()
	assert_bool(combat.state.items_allowed).is_false()
	assert_bool(combat.grants_creature_xp).is_true()
	assert_bool(region._talk_flow.is_busy()).is_true()
	var alphas: Array = combat.state.units.filter(func(u: CombatUnit) -> bool: return u.creature.is_alpha)
	assert_int(alphas.size()).is_equal(1)
	var banner: DiagonalBannerScript = region._talk_flow.trial_flow.banner
	assert_str(banner.title_text()).is_equal("PROVAÇÃO!")
	assert_int(banner.layer).is_greater(combat.layer)
	combat.outcome = CombatScript.Outcome.DERROTA
	combat.finished.emit(false)
	await _frames(4)


func test_each_outcome_has_the_shaman_line_and_frees_the_map() -> void:
	var trial := Service.trial_of(TOBIAS)
	for case: Array in [[CombatScript.Outcome.VITORIA, trial.won_key], [CombatScript.Outcome.DERROTA, trial.lost_key]]:
		_new_week()
		var region := _region()
		var combat := await _enter_the_trial(region)
		combat.outcome = case[0]
		combat.finished.emit(case[0] == CombatScript.Outcome.VITORIA)
		await _frames(4)
		assert_str(_dialog(region).text()).contains(tr(case[1]))
		assert_int(_player.inventory.tamed_creatures[0].vida.current_value).is_equal(500)
		await _press(region, 0)
		assert_bool(region._talk_flow.is_busy()).is_false()
		region.free()


func _fell_the_shaman_team(combat: CanvasLayer) -> void:
	for unit: CombatUnit in combat.state.units:
		if unit.team == CombatState.TEAM_ENEMY:
			unit.creature.vida.current_value = 0


func test_mastery_gives_the_points_shows_the_die_and_ends_the_offer() -> void:
	var region := _region()
	var combat := await _enter_the_trial(region)
	_fell_the_shaman_team(combat)
	combat.outcome = CombatScript.Outcome.VITORIA
	combat.finished.emit(true)
	await _frames(4)
	var rolled := _player.trials.points
	assert_int(rolled).is_between(1, 20)
	assert_array(_player.trials.mastered).is_equal([&"vila_allegria"])
	assert_str(_dialog(region).text()).contains(tr(Service.trial_of(TOBIAS).won_key)) \
			.contains("Maestria! Rolei %d no d20. Pontos de Provação: %d." % [rolled, rolled])
	var popup: CanvasLayer = region._talk_flow.trial_flow.roll_popup
	assert_bool(is_instance_valid(popup)).is_true()
	assert_int(popup.history.size()).is_equal(1)
	assert_str(popup.history[0]).is_equal("Lia: maestria! Pontos de Provação ganhos: %d." % rolled)
	await _press(region, 0)
	assert_bool(region._talk_flow.is_busy()).is_false()
	await _talk(region)
	var dialog := _dialog(region)
	if dialog != null:
		assert_array(_labels(dialog)).not_contains(["Provação"])


func test_no_mastery_without_victory_or_with_a_shaman_creature_standing() -> void:
	for case: Array in [[CombatScript.Outcome.FUGA, true], [CombatScript.Outcome.DERROTA, true],
			[CombatScript.Outcome.VITORIA, false]]:
		_new_week()
		var region := _region()
		var combat := await _enter_the_trial(region)
		if case[1]:
			_fell_the_shaman_team(combat)
		combat.outcome = case[0]
		combat.finished.emit(case[0] == CombatScript.Outcome.VITORIA)
		await _frames(4)
		assert_int(_player.trials.points).is_equal(0)
		assert_array(_player.trials.mastered).is_empty()
		assert_str(_dialog(region).text()).not_contains("Maestria")
		## Com a alfa caída há a rolagem do Pergaminho (7.4), e só ela.
		var popup: CanvasLayer = region._talk_flow.trial_flow.roll_popup
		if case[1]:
			assert_int(popup.history.size()).is_equal(1)
			assert_str(popup.history[0]).contains("1d100").not_contains("maestria")
		else:
			assert_object(popup).is_null()
		await _press(region, 0)
		region.free()


## Seed do Dice.world cuja rolagem do Pergaminho dá o resultado pedido.
func _seed_for_scroll(wins: bool, skip: int) -> void:
	var chance := BalanceConfig.current().trial_scroll_chance_percent
	for s in range(1, 500):
		Dice.world.seed = s
		for i in skip:
			Dice.world.randi_range(1, BalanceConfig.current().trial_mastery_die)
		if (Dice.world.randi_range(1, 100) <= chance) == wins:
			Dice.world.seed = s
			return


func test_scroll_drops_with_the_alpha_down_even_if_the_trial_is_lost() -> void:
	var trial := Service.trial_of(TOBIAS)
	var item := ContentDB.item(&"pergaminho_tubarao_alfa")
	for wins: bool in [true, false]:
		_new_week()
		var region := _region()
		var combat := await _enter_the_trial(region)
		for unit: CombatUnit in combat.state.units:
			if unit.creature.is_alpha:
				unit.creature.vida.current_value = 0
		combat.outcome = CombatScript.Outcome.DERROTA
		_seed_for_scroll(wins, 0)
		combat.finished.emit(false)
		await _frames(4)
		assert_int(_player.inventory.count_of(item)).is_equal(1)
		var expected := "Ganhei um Pergaminho!" if wins else "Sem Pergaminho."
		assert_str(_dialog(region).text()).contains(tr(trial.lost_key)).contains(expected)
		var popup: CanvasLayer = region._talk_flow.trial_flow.roll_popup
		assert_int(popup.history.size()).is_equal(1)
		assert_str(popup.history[0]).contains("Lia: 1d100 = ")
		await _press(region, 0)
		region.free()


func test_mastery_and_scroll_are_rolled_one_after_the_other() -> void:
	var region := _region()
	var combat := await _enter_the_trial(region)
	_fell_the_shaman_team(combat)
	combat.outcome = CombatScript.Outcome.VITORIA
	_seed_for_scroll(true, 1)
	combat.finished.emit(true)
	await _frames(4)
	## Os dois prêmios já estão no estado antes das animações.
	assert_int(_player.trials.points).is_greater(0)
	assert_int(_player.inventory.count_of(ContentDB.item(&"pergaminho_tubarao_alfa"))).is_equal(1)
	assert_str(_dialog(region).text()).contains("Maestria").contains("Ganhei um Pergaminho!")
	var popup: CanvasLayer = region._talk_flow.trial_flow.roll_popup
	assert_int(popup.history.size()).is_equal(1)
	assert_str(popup.history[0]).contains("maestria")
	await get_tree().create_timer(region._talk_flow.trial_flow.ROLL_SECONDS + 0.2).timeout
	assert_int(popup.history.size()).is_equal(2)
	assert_str(popup.history[0]).contains("Pergaminho")
