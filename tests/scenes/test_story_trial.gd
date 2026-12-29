extends GdUnitTestSuite
## A Provação na história (Story 10.3): o recado do Dia 17, a cena antes da
## primeira luta, as três versões depois dela, as repetições sem cena e os casos
## (fuga, fechar o jogo, já vencida, punição, região fechada, save antigo).

const HubScene := preload("res://scenes/school/school_hub.tscn")
const RegionScene := preload("res://scenes/region/region.tscn")
const CombatScript := preload("res://scenes/combat/combat.gd")
const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const AccessState := preload("res://common/access_state.gd")
const Service := preload("res://systems/trials/trial_service.gd")
const TOBIAS := &"tobias_brisamar"
const BEAT := &"provacao"
const LOST := ["P1", "P2", "P3"]
const WON := ["V1", "V2", "V3"]
const MASTERY := ["M1", "M2"]
const CLOSING := ["C1", "C2", "C3", "C4"]

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_beats: Variant = null
var _previous_peer: MultiplayerPeer
var _previous_auto := false
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	StoryDirector.beats_override = null
	_previous_auto = AccessState.auto_dialogue
	AccessState.auto_dialogue = false
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	_player = PlayerData.new()
	var creature := CreatureFactory.from_species(&"lobo_negro_do_mar")
	creature.vida.max_value = 500
	creature.vida.current_value = 500
	_player.inventory.tamed_creatures.append(creature)
	_player.student = StudentData.new()
	_player.student.student_name = "Lia"
	_player.student.race_id = &"elfo"
	_player.student.student_class_id = &"mago"
	_player.student.ambition = StudentData.Ambition.MILITAR
	_player.calendar.day = 17
	_player.calendar.schedule_week = 3
	_player.calendar.fired_beats = [&"embarque", &"ovo_inicial", &"primeira_aula", &"provacao",
			&"chegada_vila"]
	GameState.player = _player


func after_test() -> void:
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats
	AccessState.auto_dialogue = _previous_auto


func _region() -> Node2D:
	GameState.travel_arrival = TravelArrival.REGION
	var region: Node2D = auto_free(RegionScene.instantiate())
	region.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(region)
	return region


func _hub() -> Node2D:
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _frames(count: int = 4) -> void:
	for i in count:
		await get_tree().process_frame


func _scene_of(node: Node) -> Node:
	for child in node.get_children():
		if child.has_method("skip") and child.is_running():
			return child
	return null


func _dialog() -> ChoiceDialog:
	var found := get_tree().get_nodes_in_group(OverworldUi.OVERWORLD_DIALOG_GROUP) \
			.filter(func(n: Node) -> bool: return n is ChoiceDialog and not n.is_queued_for_deletion())
	return found[0] if not found.is_empty() else null


func _press(index: int) -> void:
	_dialog().buttons()[index].pressed.emit()
	await _frames()


## Vê a cena inteira e devolve as falas.
func _watch(scene: Node) -> String:
	scene.auto_process = false
	var seen: Array[String] = []
	var limit := 2000
	while scene.is_running() and limit > 0:
		limit -= 1
		if scene.box().is_waiting_line():
			seen.append(scene.box().text())
			scene.box().advance()
		else:
			scene.advance_time(0.5)
	assert_int(limit).override_failure_message("a cena não termina").is_greater(0)
	return "\n".join(seen)


func _line(key: String) -> String:
	return tr(key).replace("{nome}", "Lia")


## Chega à vila, vê (ou pula) a cena de antes e encara. Devolve [vila, combate].
func _story_fight() -> Array:
	var region := _region()
	await _frames()
	var scene := _scene_of(region)
	assert_object(scene).is_not_null()
	scene.skip()
	await _frames()
	await _press(0)
	return [region, region._talk_flow.trial_flow.get_node_or_null("Combat")]


func _end_fight(combat: CanvasLayer, outcome: int, fell_all: bool) -> void:
	if fell_all:
		for unit: CombatUnit in combat.state.units:
			if unit.team == CombatState.TEAM_ENEMY:
				unit.creature.vida.current_value = 0
	combat.outcome = outcome
	combat.finished.emit(outcome == CombatScript.Outcome.VITORIA)
	await _frames()


func _assert_version(seen: String, expected: Array) -> void:
	for id: String in LOST + WON + MASTERY:
		assert_bool(seen.contains(_line("CUTSCENE.DEPOIS." + id))).override_failure_message(id) \
				.is_equal(expected.has(id))
	for id: String in CLOSING:
		assert_str(seen).contains(_line("CUTSCENE.DEPOIS." + id))


func test_the_scene_before_leads_to_the_rules_and_the_fight_without_repeating_lines() -> void:
	var trial := Service.trial_of(TOBIAS)
	assert_bool(ContentDB.has_cutscene(trial.story_before_cutscene)).is_true()
	assert_bool(ContentDB.has_cutscene(trial.story_after_cutscene)).is_true()
	var region := _region()
	await _frames()
	var scene := _scene_of(region)
	assert_object(scene).is_not_null()
	assert_object(_dialog()).is_null()
	assert_object(scene.actor(&"tubarao_alfa")).is_null()
	var seen := _watch(scene)
	assert_str(seen).contains(_line("CUTSCENE.ANTES.X1")).contains(_line("CUTSCENE.ANTES.AMB_1")) \
			.contains(_line("CUTSCENE.ANTES.X6"))
	await _frames()
	assert_str(_dialog().text()).is_equal(tr("TRIAL.RULES"))
	assert_int(Service.last_attempt_day(_player, Service.trial_of(TOBIAS))).is_equal(0)
	await _press(0)
	assert_object(region._talk_flow.trial_flow.get_node_or_null("Combat")).is_not_null()
	assert_str(region._talk_flow.trial_flow.banner.title_text()).is_equal("PROVAÇÃO!")
	assert_int(Service.last_attempt_day(_player, Service.trial_of(TOBIAS))).is_equal(17)


func test_the_scene_before_recognizes_who_already_talked() -> void:
	var data := {"student": _player.student, "flags": [&"conhece_tobias"]}
	for case: Array in [[[&"conhece_tobias"], "X2", "X3"], [[], "X3", "X2"]]:
		data["flags"] = case[0]
		var scene: Node = auto_free(CutscenePlayer.new())
		add_child(scene)
		scene.play(ContentDB.cutscene(&"provacao_antes"), data)
		var seen := _watch(scene)
		assert_str(seen).contains(_line("CUTSCENE.ANTES." + case[1])) \
				.not_contains(_line("CUTSCENE.ANTES." + case[2]))


func test_each_result_has_its_version_then_the_prizes_once() -> void:
	var cases := [[CombatScript.Outcome.DERROTA, false, LOST], [CombatScript.Outcome.FUGA, false, LOST],
			[CombatScript.Outcome.VITORIA, false, WON], [CombatScript.Outcome.VITORIA, true, MASTERY]]
	for case: Array in cases:
		_player.trials = TrialState.new()
		var fight := await _story_fight()
		var region: Node2D = fight[0]
		await _end_fight(fight[1], case[0], case[1])
		var scene := _scene_of(region)
		assert_object(scene).is_not_null()
		## A cena vem antes dos prêmios; o estado já está gravado.
		assert_object(_dialog()).is_null()
		assert_int(_player.inventory.tamed_creatures[0].vida.current_value).is_equal(500)
		var points := _player.trials.points
		assert_bool(points > 0).is_equal(case[1])
		_assert_version(_watch(scene), case[2])
		await _frames()
		assert_int(_player.trials.points).is_equal(points)
		if case[1]:
			assert_str(_dialog().text()).starts_with("Maestria!") \
					.not_contains(tr(Service.trial_of(TOBIAS).won_key))
			await _press(0)
		assert_object(_dialog()).is_null()
		assert_bool(region._talk_flow.is_busy()).is_false()
		region.free()


func test_skipping_the_scene_after_keeps_the_prizes_once() -> void:
	var fight := await _story_fight()
	await _end_fight(fight[1], CombatScript.Outcome.VITORIA, true)
	var points := _player.trials.points
	var scene := _scene_of(fight[0])
	scene.skip()
	scene.skip()
	await _frames()
	assert_int(_player.trials.points).is_equal(points)
	assert_str(_dialog().text()).contains("Maestria!")
	await _press(0)
	assert_object(_dialog()).is_null()
	assert_array(_player.trials.mastered).is_equal([&"vila_allegria"])


func test_weekly_retries_have_no_scene() -> void:
	_player.trials.last_attempt_days = {&"vila_allegria": 17}
	_player.calendar.day = 24
	_player.calendar.schedule_week = 4
	var region := _region()
	await _frames()
	assert_object(_scene_of(region)).is_null()
	region._talk_flow.talk(TOBIAS)
	await _frames()
	assert_str(_dialog().text()).contains(tr(Service.trial_of(TOBIAS).retry_key))
	await _press(1)
	await _press(0)
	var combat: CanvasLayer = region._talk_flow.trial_flow.get_node_or_null("Combat")
	await _end_fight(combat, CombatScript.Outcome.DERROTA, false)
	assert_object(_scene_of(region)).is_null()
	assert_str(_dialog().text()).contains(tr(Service.trial_of(TOBIAS).lost_key))


## O save só acontece na escola: fechar antes, durante ou depois da luta volta ao
## último save. Antes e durante, a cena e a luta se repetem; depois de salvo com a
## tentativa, não.
func test_closing_the_game_before_during_and_after_the_fight() -> void:
	var saved := SaveSerializer.player_to_dict(_player)
	var trial := Service.trial_of(TOBIAS)
	## Antes: fecha no meio da cena, sem gastar nada.
	var region := _region()
	await _frames()
	assert_object(_scene_of(region)).is_not_null()
	assert_int(Service.last_attempt_day(_player, trial)).is_equal(0)
	region.free()
	## Durante: volta do save e o xamã chama de novo.
	_player = SaveSerializer.player_from_dict(saved)
	GameState.player = _player
	var fight := await _story_fight()
	assert_object(fight[1]).is_not_null()
	fight[0].free()
	_player = SaveSerializer.player_from_dict(saved)
	GameState.player = _player
	assert_bool(Service.is_mandatory(_player, trial)).is_true()
	## Depois: salvo com a tentativa feita.
	fight = await _story_fight()
	await _end_fight(fight[1], CombatScript.Outcome.DERROTA, false)
	fight[0].free()
	_player = SaveSerializer.player_from_dict(SaveSerializer.player_to_dict(_player))
	GameState.player = _player
	region = _region()
	await _frames()
	assert_object(_scene_of(region)).is_null()
	assert_object(_dialog()).is_null()


func test_the_message_plays_once_on_day_17_and_survives_a_save() -> void:
	_player.calendar.fired_beats.erase(BEAT)
	_player.calendar.pending_beats.append(BEAT)
	var hub := _hub()
	await _frames()
	assert_object(_scene_of(hub)).is_not_null()
	var back := SaveSerializer.player_from_dict(SaveSerializer.player_to_dict(_player))
	assert_array(back.calendar.pending_beats).contains([BEAT])
	var seen := _watch(_scene_of(hub))
	assert_str(seen).contains(_line("CUTSCENE.RECADO.X1"))
	await _frames()
	assert_array(_player.calendar.fired_beats).contains([BEAT])
	assert_array(_player.calendar.pending_beats).is_empty()


func test_punished_students_get_the_message_and_the_shaman_waits() -> void:
	_player.calendar.fired_beats.erase(BEAT)
	_player.calendar.pending_beats.append(BEAT)
	_player.calendar.detention_until = 30
	var hub := _hub()
	await _frames()
	## A punição avisa antes do beat.
	while _dialog() != null and _scene_of(hub) == null:
		await _press(0)
	_scene_of(hub).skip()
	await _frames()
	assert_str(_dialog().text()).is_equal(tr("TRIAL.WAITS").format({"place": tr("TRIAL.PLACE.VILA_ALLEGRIA")}))
	assert_int(Service.last_attempt_day(_player, Service.trial_of(TOBIAS))).is_equal(0)


func test_no_message_when_already_won_tried_or_the_region_closed() -> void:
	var beat := StoryDirector.beat_data(BEAT)
	assert_bool(StoryRules.condition_met(beat, _player)).is_true()
	_player.trials.mastered.append(&"vila_allegria")
	assert_bool(StoryRules.condition_met(beat, _player)).is_false()
	var region := _region()
	await _frames()
	assert_object(_scene_of(region)).is_null()
	region.free()
	_player.trials.mastered.clear()
	_player.trials.last_attempt_days = {&"vila_allegria": 10}
	assert_bool(StoryRules.condition_met(beat, _player)).is_false()
	_player.trials.last_attempt_days.clear()
	_player.calendar.day = ContentDB.region(&"litoral").last_open_day + 1
	assert_bool(StoryRules.condition_met(beat, _player)).is_false()
	assert_int(Service.status(_player, Service.trial_of(TOBIAS))).is_equal(Service.Status.CLOSED)


## Save antigo com o beat já visto e a luta feita: nenhuma cena, nem na escola.
func test_an_old_save_with_the_beat_seen_gets_no_message() -> void:
	_player.calendar.day = 20
	_player.trials.last_attempt_days = {&"vila_allegria": 17}
	var hub := _hub()
	await _frames()
	assert_object(_scene_of(hub)).is_null()
	assert_array(_player.calendar.pending_beats).is_empty()
