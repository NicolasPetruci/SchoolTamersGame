extends GdUnitTestSuite
## O executor de cenas (Story 10.1): sequência, paralelo, pular em cada passo,
## efeitos uma vez só, restauração, as cenas do jogo de ponta a ponta, save no
## meio, save antigo e a validação dos roteiros. Sem esperas reais: o relógio da
## cena anda pelo advance_time.

const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const CutsceneRules := preload("res://resources/story/cutscene_rules.gd")
const AccessState := preload("res://common/access_state.gd")
const HubScene := preload("res://scenes/school/school_hub.tscn")
const CreationScene := preload("res://scenes/character_creation/character_creation.tscn")
const IncubatorScene := preload("res://scenes/incubator/incubator_ui.tscn")

var _previous_player: PlayerData
var _previous_beats: Variant = null
var _previous_locale := ""
var _previous_auto := false
var _previous_reduce := false


func before_test() -> void:
	_previous_player = GameState.player
	_previous_beats = StoryDirector.beats_override
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_auto = AccessState.auto_dialogue
	_previous_reduce = AccessState.reduce_effects
	AccessState.auto_dialogue = false
	AccessState.reduce_effects = false


func after_test() -> void:
	GameState.player = _previous_player
	GameState.pending_student = null
	GameState.pending_starter = null
	GameState.pending_intro = false
	GameState.travel_arrival = TravelArrival.NONE
	GameState.set_at_school(false)
	StoryDirector.beats_override = _previous_beats
	SaveManager.pending_load_data = null
	TranslationServer.set_locale(_previous_locale)
	AccessState.auto_dialogue = _previous_auto
	AccessState.reduce_effects = _previous_reduce


func _student() -> StudentData:
	var student := StudentData.new()
	student.student_name = "Lia"
	student.race_id = &"elfo"
	student.student_class_id = &"mago"
	student.ambition = StudentData.Ambition.MILITAR
	return student


func _data(steps: Array[Dictionary], cast: Array[StringName] = [&"aluno", &"dabih"]) -> CutsceneData:
	var data := CutsceneData.new()
	data.id = &"teste"
	data.cast = cast
	data.steps = steps
	return data


func _play(data: CutsceneData, context: Dictionary = {}) -> Node:
	var player: Node = auto_free(CutscenePlayer.new())
	player.auto_process = false
	add_child(player)
	if not context.has("student"):
		context["student"] = _student()
	player.play(data, context)
	return player


## Anda a cena como um jogador paciente: tempo, confirmar e responder.
func _watch(player: Node, pick: int = 0, limit: int = 2000) -> int:
	var lines := 0
	while player.is_running() and not player.is_waiting() and limit > 0:
		limit -= 1
		if player.box().is_choosing():
			## A decisão da história (Story 10.2) tem 2 respostas, não 3.
			player.box().choose(mini(pick, player.box()._buttons.size() - 1))
		elif player.box().is_waiting_line():
			player.box().advance()
			lines += 1
		else:
			player.advance_time(0.5)
	assert_int(limit).override_failure_message("a cena não termina").is_greater(0)
	return lines


func _ends(player: Node) -> Array:
	var ends: Array = []
	player.finished.connect(func(skipped: bool) -> void: ends.append(skipped))
	player.aborted.connect(func() -> void: ends.append("aborted"))
	return ends


func _walk_steps() -> Array[Dictionary]:
	return [
		{"do": "enter", "who": &"aluno", "cell": Vector2i(2, 2)},
		{"do": "enter", "who": &"dabih", "cell": Vector2i(6, 2), "face": "left"},
		{"do": "move", "who": &"aluno", "cell": Vector2i(3, 2), "seconds": 1.0},
		{"do": "together", "steps": [
			{"do": "move", "who": &"aluno", "cell": Vector2i(4, 4), "seconds": 1.0},
			{"do": "move", "who": &"dabih", "cell": Vector2i(5, 5), "seconds": 2.0},
		]},
		{"do": "say", "who": &"dabih", "text": "CUTSCENE.AULA.D1"},
		{"do": "exit", "who": &"dabih"},
		{"do": "camera", "cell": Vector2i(4, 4), "zoom": 1},
	]


func test_steps_run_in_sequence_and_together_runs_in_parallel() -> void:
	var player := _play(_data(_walk_steps()))
	assert_array(player.actor_ids()).contains_exactly_in_any_order([&"aluno", &"dabih"])
	var student: Node2D = player.actor(&"aluno")
	var teacher: Node2D = player.actor(&"dabih")
	var start := teacher.position
	player.advance_time(0.5)
	## Primeiro só o aluno anda.
	assert_vector(teacher.position).is_equal(start)
	player.advance_time(0.5)
	assert_vector(student.position).is_equal(IsoGrid.to_world(3, 2))
	player.advance_time(1.0)
	## Juntos: o mais curto já chegou, o outro segue.
	assert_vector(student.position).is_equal(IsoGrid.to_world(4, 4))
	assert_vector(teacher.position).is_not_equal(start)
	assert_vector(teacher.position).is_not_equal(IsoGrid.to_world(5, 5))
	assert_str(player.current_op()).is_equal("together")
	player.advance_time(1.0)
	assert_str(player.current_op()).is_equal("say")
	assert_str(player.box().text()).is_equal(tr("CUTSCENE.AULA.D1"))
	assert_bool(teacher.speaking).is_true()


func test_skip_at_every_step_leaves_the_same_stage_and_ends_once() -> void:
	for stop_at in 12:
		var player := _play(_data(_walk_steps()))
		var ends := _ends(player)
		var student: Node2D = player.actor(&"aluno")
		for i in stop_at:
			if player.box().is_waiting_line():
				player.box().advance()
			else:
				player.advance_time(0.5)
		var was_running: bool = player.is_running()
		player.skip()
		player.skip()
		player.cancel()
		assert_array(ends).override_failure_message("parando em %d" % stop_at).contains_exactly([was_running])
		assert_vector(student.position).is_equal(IsoGrid.to_world(4, 4))
		assert_array(player.actor_ids()).contains_exactly([&"aluno"])


func test_ending_restores_focus_music_and_control() -> void:
	var button: Button = auto_free(Button.new())
	add_child(button)
	button.grab_focus()
	var camera := get_viewport().get_camera_2d()
	var transform := get_viewport().canvas_transform
	for way: StringName in [&"skip", &"cancel"]:
		var data := _data(_walk_steps())
		data.music = &"provacao"
		var player := _play(data)
		var context := MusicDirector.current_context()
		assert_str(String(context)).is_equal("provacao")
		assert_object(get_viewport().gui_get_focus_owner()).is_not_same(button)
		assert_object(get_tree().get_first_node_in_group(&"blocks_player_movement")).is_same(player)
		player.call(way)
		assert_str(String(MusicDirector.current_context())).is_not_equal("provacao")
		assert_object(get_viewport().gui_get_focus_owner()).is_same(button)
		assert_object(get_tree().get_first_node_in_group(&"blocks_player_movement")).is_null()
		assert_object(get_tree().get_first_node_in_group(&"overworld_dialog")).is_null()
		assert_object(get_viewport().get_camera_2d()).is_same(camera)
		assert_that(get_viewport().canvas_transform).is_equal(transform)
		assert_bool(player.visible).is_false()


func test_holding_cancel_skips_and_a_tap_does_not() -> void:
	var previous := AccessState.hold_toggle
	AccessState.hold_toggle = false
	var player := _play(_data(_walk_steps()))
	var ends := _ends(player)
	var press := InputEventAction.new()
	press.action = &"ui_cancel"
	press.pressed = true
	var release := press.duplicate() as InputEventAction
	release.pressed = false
	get_viewport().push_input(press)
	player.skip_button()._process(0.3)
	get_viewport().push_input(release)
	player.skip_button()._process(2.0)
	assert_array(ends).is_empty()
	get_viewport().push_input(press)
	player.skip_button()._process(1.0)
	assert_array(ends).contains_exactly([true])
	AccessState.hold_toggle = previous


func test_fast_forward_moves_and_passes_lines_but_never_answers() -> void:
	var player := _play(ContentDB.cutscene(&"provocacao"))
	var press := InputEventAction.new()
	press.action = &"cutscene_fast"
	press.pressed = true
	get_viewport().push_input(press)
	assert_bool(player.fast).is_true()
	assert_bool(player.fast_button().button_pressed).is_true()
	for i in 400:
		player.advance_time(0.1)
	assert_bool(player.box().is_choosing()).is_true()
	get_viewport().push_input(press)
	assert_bool(player.fast).is_false()


func test_reduced_effects_cuts_the_camera() -> void:
	AccessState.reduce_effects = true
	var player := _play(_data([{"do": "camera", "cell": Vector2i(8, 8), "seconds": 3.0},
			{"do": "say", "text": "CUTSCENE.AULA.D1"}]))
	assert_str(player.current_op()).is_equal("say")


func test_auto_dialogue_advances_the_lines() -> void:
	AccessState.auto_dialogue = true
	var player := _play(_data([{"do": "say", "text": "CUTSCENE.AULA.D1"}]))
	var ends := _ends(player)
	for i in 3:
		player.advance_time(20.0)
	assert_array(ends).contains_exactly([false])


func test_variants_and_names_fill_the_lines() -> void:
	var player := _play(_data([{"do": "say", "who": &"dabih", "text": "CUTSCENE.EMB.PAI", "by": "ambicao"},
			{"do": "say", "text": "CUTSCENE.PROV.C1"}]))
	assert_str(player.box().text()).is_equal(tr("CUTSCENE.EMB.PAI_1"))
	player.box().advance()
	var text := tr("CUTSCENE.PROV.C1")
	assert_str(text).contains("{nome}")
	assert_str(player.box().text()).contains("Lia")
	assert_str(player.box().text()).not_contains("{")


func test_the_game_scripts_are_valid() -> void:
	assert_array(ContentDB.validate_cutscenes(ContentDB.CUTSCENES_DIR)).is_empty()
	assert_array(ContentDB.cutscene_ids()).contains([&"embarque", &"ovo_inicial", &"provocacao",
			&"primeira_aula", &"nascimento", &"nascimento_boas_vindas", &"lembrete_ovo"])


func test_the_validator_refuses_missing_text_character_art_and_sound() -> void:
	var has_text := func(key: String) -> bool: return key == "OK"
	var bad := {
		"chave de texto": {"do": "say", "text": "NAO.EXISTE"},
		"fora do elenco": {"do": "say", "who": &"fantasma", "text": "OK"},
		"sem arte": {"do": "illustration", "art": "nada"},
		"som": {"do": "sound", "event": &"berro"},
		"3 respostas": {"do": "choice", "text": "OK", "options": [{"text": "OK", "tone": "neutra"}]},
		"together": {"do": "together", "steps": [{"do": "say", "text": "OK"}]},
		"não entrou": {"do": "move", "who": &"dabih", "cell": Vector2i.ZERO},
		"o aluno nao fala": {"do": "say", "who": &"aluno", "text": "OK"},
	}
	bad["nao entrou"] = bad["não entrou"]
	bad.erase("não entrou")
	for expected: String in bad:
		var errors := CutsceneRules.errors(_data([bad[expected]]), [&"dabih"], has_text)
		assert_str("\n".join(errors)).override_failure_message(expected).contains(expected)
	var ghost := CutsceneRules.errors(_data([{"do": "wait", "seconds": 1.0}], [&"fantasma"]), [], has_text)
	assert_str("\n".join(ghost)).contains("personagem 'fantasma' nao existe")


func test_every_game_scene_plays_to_the_end_with_each_answer() -> void:
	for id in ContentDB.cutscene_ids():
		for pick in 3:
			var player := _play(ContentDB.cutscene(id), {"criatura": "Breu", "tint": Color.CYAN,
					"flags": [&"agatha_nova"]})
			var ends := _ends(player)
			var lines := _watch(player, pick)
			if player.is_waiting():
				player.resume({"criatura": "Breu"})
				lines += _watch(player)
			assert_array(ends).override_failure_message(String(id)).contains_exactly([false])
			assert_int(lines).override_failure_message(String(id)).is_greater(1)


func test_skipping_every_game_scene_ends_it() -> void:
	for id in ContentDB.cutscene_ids():
		var player := _play(ContentDB.cutscene(id), {"tint": Color.CYAN})
		var ends := _ends(player)
		player.skip()
		## A decisão não se pula: responde e a cena segue até o fim.
		if player.is_running() and player.box().is_choosing():
			player.box().choose(0)
			player.skip()
		if player.is_waiting():
			player.resume({"criatura": "Breu"})
			player.skip()
		assert_array(ends).override_failure_message(String(id)).contains_exactly([true])


# --- No jogo ---

func _player_data() -> PlayerData:
	var data := PlayerData.new()
	data.student = _student()
	data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	data.calendar.schedule_week = CalendarRules.week_of(data.calendar.day)
	Hatchery.ensure_state(data)
	return data


func _hub(data: PlayerData, loaded: bool = false) -> Node2D:
	GameState.player = data
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _scene_of(node: Node) -> Node:
	for child in node.get_children():
		if child.has_method("skip") and child.is_running():
			return child
	return null


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func test_a_new_game_marks_the_intro_once() -> void:
	var screen = auto_free(CreationScene.instantiate())
	add_child(screen)
	var ended: Array = []
	screen.on_intro_finished = func() -> void: ended.append(true)
	screen._go_to_overworld(_student())
	assert_bool(GameState.pending_intro).is_false()
	screen.cutscene().skip()
	screen.cutscene().skip()
	var egg: Control = screen.egg_choice()
	assert_object(egg).is_not_null()
	egg.select_egg(&"tartaruga_de_cristal")
	egg.confirm()
	assert_str(GameState.pending_starter.creature_name).is_not_empty()
	assert_bool(GameState.pending_intro).is_false()
	screen.cutscene().skip()
	assert_array(ended).has_size(1)
	assert_bool(GameState.pending_intro).is_true()
	var avatar: Node = auto_free(load("res://scenes/player/player.gd").new())
	add_child(avatar)
	var data: PlayerData = GameState.player
	assert_array(data.calendar.fired_beats).contains_exactly([&"embarque", &"ovo_inicial"])
	assert_int(data.mail.letters.size()).is_equal(1)
	assert_int(data.inventory.tamed_creatures.size()).is_equal(1)
	assert_bool(GameState.pending_intro).is_false()


func test_a_beat_counts_only_after_the_scene_and_replays_after_a_save() -> void:
	StoryDirector.beats_override = null
	var data := _player_data()
	data.calendar.day = 2
	data.calendar.period = CalendarState.Period.TARDE
	data.calendar.schedule_week = CalendarRules.week_of(2)
	data.calendar.pending_beats.append(&"provocacao")
	var hub := _hub(data)
	await _frames(3)
	var scene := _scene_of(hub)
	assert_object(scene).is_not_null()
	assert_array(data.calendar.fired_beats).is_empty()
	## Salvo no meio: o beat continua na fila.
	var back: PlayerData = SaveSerializer.player_from_dict(SaveSerializer.player_to_dict(data))
	assert_array(back.calendar.pending_beats).contains_exactly([&"provocacao"])
	assert_array(back.calendar.fired_beats).is_empty()
	scene.skip()
	await _frames(3)
	assert_array(data.calendar.fired_beats).contains_exactly([&"provocacao"])
	assert_array(data.calendar.pending_beats).is_empty()
	assert_object(_scene_of(hub)).is_null()


func test_a_scene_interrupted_stays_pending() -> void:
	StoryDirector.beats_override = null
	var data := _player_data()
	data.calendar.pending_beats.append(&"primeira_aula")
	var hub := _hub(data)
	await _frames(3)
	_scene_of(hub).cancel()
	assert_array(data.calendar.fired_beats).is_empty()
	assert_array(data.calendar.pending_beats).contains_exactly([&"primeira_aula"])


func test_an_old_save_never_plays_the_intro_nor_past_beats() -> void:
	StoryDirector.beats_override = null
	var data := _player_data()
	data.calendar.day = 9
	data.calendar.schedule_week = CalendarRules.week_of(9)
	data.calendar.fired_beats = [&"demo_primeiro_aviso"]
	var hub := _hub(data)
	GameEvents.period_changed.emit(9, data.calendar.period)
	await _frames(3)
	assert_array(data.calendar.pending_beats).is_empty()
	assert_object(_scene_of(hub)).is_null()
	assert_bool(StoryRules.birth_scene_due(data)).is_false()


func test_the_blocked_periods_keep_lessons_away() -> void:
	StoryDirector.beats_override = null
	var slots := StoryDirector.blocked_slots(PlayerData.new())
	assert_bool(slots.size() >= 2).is_true()


func test_the_egg_reminder_needs_an_egg_out_of_the_incubator() -> void:
	StoryDirector.beats_override = null
	var data := _player_data()
	GameState.player = data
	data.calendar.fired_beats = [&"embarque", &"ovo_inicial"]
	var beat := StoryDirector.beat_data(&"lembrete_ovo")
	assert_bool(StoryRules.condition_met(beat, data)).is_false()
	Hatchery.add_egg(data.hatchery, EggFactory.from_species(&"lobo_negro_do_mar"))
	assert_bool(StoryRules.condition_met(beat, data)).is_true()
	data.calendar.pending_beats.append(&"lembrete_ovo")
	data.hatchery.eggs[0].incubator_type = 0
	assert_object(StoryDirector.next_pending(data)).is_null()
	assert_array(data.calendar.pending_beats).is_empty()


func test_the_first_hatch_has_the_birth_scenes_once() -> void:
	var data := _player_data()
	data.calendar.fired_beats = [&"embarque", &"ovo_inicial"]
	var hub := _hub(data)
	await _frames(3)
	var ui: CanvasLayer = hub.incubator_ui
	ui.animate = false
	for round_index in 2:
		Hatchery.add_egg(data.hatchery, EggFactory.from_species(&"tartaruga_de_cristal"))
		var egg: EggState = data.hatchery.eggs[-1]
		egg.incubator_type = 0
		egg.days_left = 0
		ui.open(data)
		ui.select_egg(egg)
		if round_index == 0:
			assert_bool(ui.banner_shown()).is_false()
			ui.go_back()
			assert_bool(ui.is_open()).is_true()
			_scene_of(hub).skip()
		assert_bool(ui.banner_shown()).is_true()
		var creature: CreatureData = ui.confirm_name()
		assert_object(creature).is_not_null()
		if round_index == 0:
			## Story 10.2: conta já no nome, para as cenas não repetirem.
			assert_array(data.calendar.fired_beats).contains([&"nascimento"])
			assert_bool(StoryRules.birth_scene_due(data)).is_false()
			_scene_of(hub).skip()
			assert_array(data.calendar.fired_beats).contains([&"nascimento"])
		assert_object(_scene_of(hub)).is_null()
		ui.close()
