extends GdUnitTestSuite
## O confronto final (Story 10.5): quando o beat toca e volta, como os herdeiros
## escalam, as expressões dos retratos, a luta perdida e a vencida no hub (o ovo
## volta uma vez só) e o fim da v1.0 gravado. Sem esperas reais.

const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const CutsceneRules := preload("res://resources/story/cutscene_rules.gd")
const Portrait := preload("res://scenes/dialogue/npc_portrait.gd")
const EndingCard := preload("res://scenes/common/ending_card.gd")
const CombatScript := preload("res://scenes/combat/combat.gd")
const HubScene := preload("res://scenes/school/school_hub.tscn")
const TravelArrival := preload("res://systems/exploration/travel_arrival.gd")
const AccessState := preload("res://common/access_state.gd")

const DIR := "user://test_saves_confronto"
const P := CalendarState.Period

var _previous_player: PlayerData
var _previous_beats: Variant = null
var _previous_locale := ""
var _previous_auto := false
var _previous_service: SaveService
var _previous_slot := 0


func before_test() -> void:
	_previous_player = GameState.player
	_previous_beats = StoryDirector.beats_override
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_auto = AccessState.auto_dialogue
	AccessState.auto_dialogue = false
	StoryDirector.beats_override = null
	_previous_service = SaveManager.service
	_previous_slot = SaveManager.current_slot
	_clear_dir()
	SaveManager.service = SaveService.new(DIR)
	SaveManager.current_slot = 0


func after_test() -> void:
	SaveManager.service = _previous_service
	SaveManager.current_slot = _previous_slot
	GameState.player = _previous_player
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats
	TranslationServer.set_locale(_previous_locale)
	AccessState.auto_dialogue = _previous_auto
	_clear_dir()


func _clear_dir() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))


## A noite do Dia 28 depois do arrombamento, com o segundo ovo roubado.
func _data(day: int = 28, period: int = P.NOITE) -> PlayerData:
	var data := PlayerData.new()
	data.student = StudentData.new()
	data.student.student_name = "Lia"
	data.student.race_id = &"elfo"
	data.student.student_class_id = &"mago"
	data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar", 4))
	data.calendar.day = day
	data.calendar.period = period
	data.calendar.schedule_week = CalendarRules.week_of(day)
	data.calendar.fired_beats = [&"embarque", &"ovo_inicial", &"primeira_aula", &"arrombamento"]
	Hatchery.ensure_state(data)
	Economy.ensure_state(data)
	var egg := EggFactory.from_species(&"litoral_qualquer_1")
	egg.days_left = 2
	egg.story_id = StoryRules.SECOND_EGG
	Hatchery.add_egg(data.hatchery, egg)
	EggTheft.apply(data)
	return data


func _pending(data: PlayerData) -> PlayerData:
	data.calendar.pending_beats = [Confrontation.BEAT]
	return data


func _hub(data: PlayerData) -> Node2D:
	GameState.player = data
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	## A faixa de semana nova que um desmaio anterior deixou seguraria o beat.
	GameState.pending_week_banner = 0
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _scene_of(node: Node) -> Node:
	for child in node.get_children():
		if child.has_method("skip") and child.is_running():
			return child
	return null


func _card_of(node: Node) -> Node:
	for child in node.get_children():
		if child.get_script() == EndingCard:
			return child
	return null


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Pula a cena aberta no hub e encerra a luta com `outcome`.
func _fight(hub: Node2D, outcome: int) -> void:
	_scene_of(hub).skip()
	await _frames(3)
	var combat: CanvasLayer = hub.find_child("Combat", true, false)
	assert_object(combat).is_not_null()
	combat.outcome = outcome
	combat.finished.emit(outcome == CombatScript.Outcome.VITORIA)
	await _frames(4)


func test_the_beat_comes_on_day_28_at_night_only_after_the_break_in() -> void:
	var beat := StoryDirector.beat_data(Confrontation.BEAT)
	var data := _data()
	assert_bool(StoryRules.is_due(beat, data.calendar, 28, P.NOITE)).is_true()
	assert_bool(StoryRules.is_due(beat, data.calendar, 27, P.NOITE)).is_false()
	assert_bool(StoryRules.is_due(beat, data.calendar, 28, P.TARDE)).is_false()
	data.calendar.fired_beats.erase(&"arrombamento")
	assert_bool(StoryRules.is_due(beat, data.calendar, 28, P.NOITE)).is_false()


## Visto tarde e perdido, o dia do reagendamento já passou: a revanche vem na
## próxima noite mesmo assim.
func test_a_late_loss_still_gets_a_rematch() -> void:
	var beat := StoryDirector.beat_data(Confrontation.BEAT)
	var data := _data(31)
	data.calendar.fired_beats.append(Confrontation.BEAT)
	StoryDirector.resolve_beat(data, Confrontation.BEAT, false)
	assert_bool(Confrontation.is_retry(data)).is_true()
	Calendar.advance_to_next_day(data)
	assert_bool(StoryRules.is_due(beat, data.calendar, data.calendar.day, P.NOITE)).is_true()
	## Beat sem retry que ficou para trás não volta.
	var other := StoryDirector.beat_data(&"pista_guto")
	assert_bool(StoryRules.is_due(other, data.calendar, data.calendar.day, other.period)).is_false()


func test_the_heirs_scale_with_the_team() -> void:
	var config := BalanceConfig.current()
	for case: Array in [[[1], 0], [[4, 4], 1], [[7, 6, 6], 2], [[30, 30, 30], 2]]:
		var team: Array[CreatureData] = []
		for level: int in case[0]:
			team.append(CreatureFactory.from_species(&"lobo_negro_do_mar", level))
		var enemies := Confrontation.enemies(team)
		assert_int(enemies.size()).is_equal(3)
		var wanted := clampi(Confrontation.reference_level(team) + config.confront_level_offset[case[1]],
				config.confront_min_level, config.confront_max_level)
		for i in 3:
			var species: StringName = Confrontation.HEIRS[i]["species"]
			assert_that(enemies[i].species_id).is_equal(species)
			assert_int(enemies[i].egg_drop_chance).is_equal(0)
			var full := CreatureFactory.from_species(species, wanted)
			assert_int(enemies[i].level).is_equal(full.level)
			assert_int(enemies[i].vida.max_value).is_equal(
					maxi(1, roundi(full.vida.max_value * config.confront_vida_percent[case[1]] / 100.0)))
			assert_int(enemies[i].vida.current_value).is_equal(enemies[i].vida.max_value)
			assert_str(enemies[i].creature_name).is_equal(tr(Confrontation.HEIRS[i]["name_key"]))


func test_an_unknown_expression_is_refused_and_a_known_one_reaches_the_portrait() -> void:
	assert_array(CutsceneRules.EXPRESSIONS).is_equal(Portrait.EXPRESSIONS)
	var scene := CutsceneData.new()
	scene.id = &"teste"
	scene.cast = [&"guto_pedreira"]
	var has_text := func(_key: String) -> bool: return true
	for bad: Dictionary in [
			{"do": "say", "who": &"guto_pedreira", "text": "A", "expression": &"eufórico"},
			{"do": "say", "text": "A", "expression": &"triste"},
			{"do": "wait", "seconds": 1.0, "expression": &"triste"}]:
		scene.steps = [bad]
		assert_array(CutsceneRules.errors(scene, [&"guto_pedreira"], has_text)).override_failure_message(str(bad)).is_not_empty()
	scene.steps = [{"do": "say", "who": &"guto_pedreira", "text": "CUTSCENE.AULA.D1", "expression": &"triste"},
			{"do": "say", "who": &"guto_pedreira", "text": "CUTSCENE.AULA.D1"}]
	var player: Node = auto_free(CutscenePlayer.new())
	player.auto_process = false
	add_child(player)
	player.play(scene, {"student": _data().student})
	assert_that(player.box().expression()).is_equal(&"triste")
	while player.box().is_waiting_line() and player.box().expression() == &"triste":
		player.box().advance()
	## Sem pedir, volta a cara de sempre do personagem.
	assert_that(player.box().expression()).is_equal(ContentDB.cutscene_character(&"guto_pedreira").expression)


func test_the_confrontation_never_names_who_is_behind_it() -> void:
	for id: StringName in [Confrontation.BEFORE, Confrontation.AFTER]:
		for step: Dictionary in ContentDB.cutscene(id).steps:
			if step.has("text"):
				var line := tr(step["text"]).to_lower()
				for name: String in ["ezequiel", "ofídia", "selene", "ceifeir"]:
					assert_str(line).not_contains(name)


func test_without_a_creature_the_confrontation_waits_for_the_next_day() -> void:
	var data := _pending(_data())
	data.inventory.tamed_creatures.clear()
	var hub := _hub(data)
	await _frames(3)
	assert_object(_scene_of(hub)).is_null()
	var dialog := get_tree().get_first_node_in_group(&"overworld_dialog")
	assert_object(dialog).is_not_null()
	dialog.cancel()
	await _frames(3)
	assert_array(data.calendar.pending_beats).is_empty()
	assert_array(data.calendar.fired_beats).not_contains([Confrontation.BEAT])
	assert_int(int(data.calendar.beat_retry_days[Confrontation.BEAT])).is_equal(29)
	assert_bool(EggTheft.is_missing(data)).is_true()


func test_losing_or_fleeing_faints_and_brings_it_back() -> void:
	for outcome: int in [CombatScript.Outcome.DERROTA, CombatScript.Outcome.FUGA]:
		var data := _pending(_data())
		var hub := _hub(data)
		await _frames(3)
		await _fight(hub, outcome)
		assert_int(data.calendar.day).is_equal(29)
		assert_int(data.calendar.period).is_equal(P.MANHA)
		assert_that(GameState.travel_arrival).is_equal(TravelArrival.SCHOOL_DORM)
		assert_int(int(data.calendar.beat_retry_days[Confrontation.BEAT])).is_equal(29)
		assert_array(data.calendar.fired_beats).not_contains([Confrontation.BEAT])
		assert_bool(EggTheft.is_missing(data)).is_true()
		assert_object(data.hatchery.stolen).is_not_null()
		hub.queue_free()
		await _frames(2)


func test_interrupted_before_the_fight_it_stays_pending() -> void:
	var data := _pending(_data())
	var hub := _hub(data)
	await _frames(3)
	_scene_of(hub).cancel()
	assert_array(data.calendar.pending_beats).contains_exactly([Confrontation.BEAT])
	assert_bool(EggTheft.is_missing(data)).is_true()


func test_winning_returns_the_egg_once_and_ends_the_version_in_the_save() -> void:
	var data := _pending(_data())
	var egg := data.hatchery.stolen
	var hub := _hub(data)
	await _frames(3)
	await _fight(hub, CombatScript.Outcome.VITORIA)
	## O ovo já voltou; o beat só fecha no cartão.
	assert_array(data.hatchery.eggs).contains_exactly([egg])
	assert_int(egg.days_left).is_equal(2)
	assert_bool(Confrontation.victory_pending_ending(data)).is_true()
	assert_array(data.calendar.pending_beats).contains_exactly([Confrontation.BEAT])
	## Interrompido no desfecho e reaberto: retoma nele, sem outra luta.
	var again := SaveSerializer.player_from_dict(JSON.parse_string(JSON.stringify(SaveSerializer.player_to_dict(data))))
	hub.queue_free()
	await _frames(2)
	hub = _hub(again)
	await _frames(3)
	assert_object(hub.find_child("Combat", true, false)).is_null()
	_scene_of(hub).skip()
	await _frames(3)
	var card := _card_of(hub)
	assert_object(card).is_not_null()
	var left: Array = []
	card.leave = func() -> void: left.append(true)
	card.confirm()
	assert_array(left).has_size(1)
	assert_int(again.hatchery.eggs.size()).is_equal(1)
	assert_int(again.calendar.day).is_equal(29)
	assert_array(again.calendar.fired_beats).contains([Confrontation.BEAT, Confrontation.ENDING])
	assert_array(again.calendar.pending_beats).not_contains([Confrontation.BEAT])
	## Gravado no primeiro espaço livre, marcado como concluído na lista.
	assert_int(SaveManager.current_slot).is_equal(1)
	assert_bool(SaveManager.slot_info(1).concluded).is_true()
	assert_str(SaveManager.slot_summary(1)).contains(tr("SAVE.CONCLUDED"))
	var loaded := SaveManager.load_slot(1).player_data
	assert_bool(Confrontation.is_concluded(loaded)).is_true()
	assert_bool(Confrontation.victory_pending_ending(loaded)).is_false()
	var beat := StoryDirector.beat_data(Confrontation.BEAT)
	assert_bool(StoryRules.is_due(beat, loaded.calendar, 56, P.NOITE)).is_false()


func _ending_card(left: Array) -> Node:
	var card: CanvasLayer = auto_free(EndingCard.new())
	card.leave = func() -> void: left.append(true)
	add_child(card)
	card.open()
	return card


func _slots_of(card: Node) -> SaveSlotsUI:
	for child in card.get_children():
		if child is SaveSlotsUI and not child.is_queued_for_deletion():
			return child
	return null


## Story 10.9: a gravação no espaço em uso falhou e o jogador fecha a tela de
## espaços sem gravar. Sair para o título aqui perderia o fim da v1.0.
func test_a_failed_save_keeps_the_ending_card_until_the_game_is_saved() -> void:
	var data := _data()
	GameState.player = data
	assert_bool(SaveManager.save_game(1, Vector2.ZERO)).is_true()
	## Uma pasta no lugar do .tmp: a gravação falha sem mexer no sistema.
	var blocker: String = SaveManager.service.tmp_path(1)
	DirAccess.make_dir_recursive_absolute(blocker)
	FileAccess.open(blocker.path_join("x"), FileAccess.WRITE).close()
	var left: Array = []
	var card := _ending_card(left)
	card.confirm()
	assert_str(card.status_text()).is_equal(tr("ENDING.SAVE_FAILED"))
	var slots := _slots_of(card)
	assert_object(slots).is_not_null()
	slots.back_button().pressed.emit()
	await _frames(2)
	assert_array(left).is_empty()
	## O save anterior segue inteiro.
	assert_bool(Confrontation.is_concluded(SaveManager.load_slot(1).player_data)).is_false()
	DirAccess.remove_absolute(blocker.path_join("x"))
	DirAccess.remove_absolute(blocker)
	card.confirm()
	assert_array(left).has_size(1)
	assert_bool(Confrontation.is_concluded(SaveManager.load_slot(1).player_data)).is_true()


## Story 10.9: sem espaço livre o jogador escolhe qual sobrescrever.
func test_without_a_free_slot_the_ending_card_opens_the_slot_screen() -> void:
	var data := _data()
	GameState.player = data
	for slot in [1, 2, 3]:
		assert_bool(SaveManager.save_game(slot, Vector2.ZERO)).is_true()
	SaveManager.current_slot = 0
	var left: Array = []
	var card := _ending_card(left)
	card.confirm()
	assert_str(card.status_text()).is_equal(tr("ENDING.NO_SLOT"))
	var slots := _slots_of(card)
	assert_object(slots).is_not_null()
	slots.back_button().pressed.emit()
	await _frames(2)
	assert_array(left).is_empty()
	card.confirm()
	slots = _slots_of(card)
	slots.slot_button(2).pressed.emit()
	slots.back_button().pressed.emit()
	await _frames(2)
	assert_array(left).has_size(1)
	assert_bool(Confrontation.is_concluded(SaveManager.load_slot(2).player_data)).is_true()
	assert_bool(Confrontation.is_concluded(SaveManager.load_slot(1).player_data)).is_false()
