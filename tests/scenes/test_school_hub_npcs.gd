extends GdUnitTestSuite
## NPCs no hub (Story 6.1, T4): onde ficam, o que a conversa segura, o rodízio e
## a fila de avisos que volta depois.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const HubScript := preload("res://scenes/school/school_hub.gd")
const ActorScript := preload("res://scenes/common/npc_actor.gd")
const BoxScript := preload("res://scenes/dialogue/dialogue_box.gd")
const StationScript := preload("res://scenes/main/incubator_station.gd")

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _player: PlayerData
var _previous_beats: Variant = null


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	_player = PlayerData.new()
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats


func _hub() -> Node2D:
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _actors(hub: Node) -> Array:
	return hub.get_children().filter(func(n: Node) -> bool: return n is ActorScript)


func _teo_actor(hub: Node) -> ActorScript:
	return _actors(hub).filter(func(n: Node) -> bool: return n.place_id == &"teo_malaquias")[0]


func _box(hub: Node) -> BoxScript:
	for child in hub.get_children():
		if child is BoxScript and not child.is_queued_for_deletion():
			return child
	return null


func _finish(box: BoxScript) -> void:
	for i in 10:
		if box.is_choosing():
			box.choose(1)
		elif box.is_open():
			box.advance()


func test_school_npcs_keep_distance_and_fit_the_grid() -> void:
	var points: Array[Vector2i] = []
	points.assign(HubScript.PLACES.values())
	for npc in ContentDB.npcs():
		if npc.map_id != NpcData.MAP_SCHOOL:
			continue
		assert_bool(npc.cell.x >= 0 and npc.cell.x < HubScript.GRID_SIZE and npc.cell.y >= 0 and npc.cell.y < HubScript.GRID_SIZE).is_true()
		for other in points:
			assert_float(HubScript.cell_to_iso(npc.cell).distance_to(HubScript.cell_to_iso(other))).is_greater(StationScript.INTERACT_DISTANCE * 2.0)
		points.append(npc.cell)


func test_teo_stands_near_the_shop_and_opens_with_interact() -> void:
	var hub := _hub()
	assert_int(_actors(hub).size()).is_equal(11)
	var teo: ActorScript = _teo_actor(hub)
	assert_str(teo.place_name()).is_equal("Teo Malaquias")
	var shop: Vector2 = HubScript.cell_to_iso(HubScript.PLACES[&"shop"])
	assert_float(teo.position.distance_to(shop)).is_less(200.0)
	hub.player.position = teo.position + Vector2(0, 20)
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	hub.get_viewport().push_input(press)
	var box := _box(hub)
	assert_object(box).is_not_null()
	## O próprio E que abriu não pulou a primeira fala.
	assert_str(box.text()).contains("Cara de quem quer só estudar")
	box.close()


func _talk(hub: Node) -> BoxScript:
	hub._on_npc_talk_requested(&"teo_malaquias")
	return _box(hub)


func test_talking_holds_everything() -> void:
	var hub := _hub()
	var box := _talk(hub)
	assert_object(box).is_not_null()
	assert_bool(hub._can_open_place()).is_false()
	assert_bool(hub._can_open_notebook()).is_false()
	assert_bool(hub._can_toggle_bag()).is_false()
	assert_bool(get_tree().get_first_node_in_group(&"blocks_player_movement") != null).is_true()
	## Pedir de novo com a caixa aberta não abre outra.
	hub._on_npc_talk_requested(&"teo_malaquias")
	assert_object(_box(hub)).is_same(box)
	_finish(box)
	assert_bool(box.is_open()).is_false()
	await await_idle_frame()
	assert_bool(hub._can_open_place()).is_true()


func test_one_conversation_a_day_then_small_talk_and_rotation() -> void:
	## Sem beats: virar os dias não põe aviso nenhum na frente da conversa.
	var no_beats: Array[StoryBeatData] = []
	StoryDirector.beats_override = no_beats
	var hub := _hub()
	var seen: Array = []
	for i in 4:
		var box := _talk(hub)
		seen.append(box.text())
		_finish(box)
		await await_idle_frame()
		assert_int(Friendship.turn_of(&"teo_malaquias", _player)).is_equal(i + 1)
		## No mesmo dia só sai o papo: uma fala, sem escolha, e nada muda.
		var points := Friendship.points_of(&"teo_malaquias", _player)
		var chat := _talk(hub)
		assert_str(chat.text()).is_equal("Tô contando o troco, colega. Passa depois!")
		chat.advance()
		assert_bool(chat.is_open()).is_false()
		assert_int(Friendship.turn_of(&"teo_malaquias", _player)).is_equal(i + 1)
		assert_int(Friendship.points_of(&"teo_malaquias", _player)).is_equal(points)
		await await_idle_frame()
		Calendar.advance_to_next_day(_player)
	assert_str(seen[3]).is_equal(seen[0])
	assert_str(seen[1]).is_not_equal(seen[0])


## Sem resposta (a luta que começa fecha a caixa) nada é gasto nem anda.
func test_unanswered_conversation_is_not_spent() -> void:
	var hub := _hub()
	var box := _talk(hub)
	var first := box.text()
	OverworldUi.cancel_dialogs(get_tree())
	await await_idle_frame()
	assert_bool(Friendship.can_earn(&"teo_malaquias", _player)).is_true()
	assert_str(_talk(hub).text()).is_equal(first)


func test_answer_gives_points_and_the_icon_follows_them() -> void:
	var hub := _hub()
	var box := _talk(hub)
	while not box.is_choosing():
		box.advance()
	## Sem aluno, a resposta vale o da linha sem atitudes: positiva = +1.
	box.choose(1)
	assert_int(Friendship.points_of(&"teo_malaquias", _player)).is_equal(1)
	assert_int(box.portrait().mood()).is_equal(1)


## Amaldiçoado e estudante: duas afinidades fazem a resposta neutra render.
func test_neutral_answer_with_affinities_goes_up() -> void:
	_player.student = StudentData.new()
	_player.student.race_id = &"amaldicoado"
	_player.student.ambition = StudentData.Ambition.ESTUDANTE_COMUM
	StudentProgression.ensure_resources(_player.student)
	var hub := _hub()
	var box := _talk(hub)
	while not box.is_choosing():
		box.advance()
	box.choose(0)
	assert_int(Friendship.points_of(&"teo_malaquias", _player)).is_equal(2)
	assert_int(box.portrait().mood()).is_equal(1)


# --- Balãozinho (Story 6.2) ---

func test_bubble_follows_the_answer_and_the_day() -> void:
	var hub := _hub()
	var teo: ActorScript = _teo_actor(hub)
	assert_bool(teo.has_bubble()).is_true()
	var box := _talk(hub)
	assert_bool(teo.has_bubble()).is_true()
	_finish(box)
	assert_bool(teo.has_bubble()).is_false()
	Calendar.advance_to_next_day(_player)
	assert_bool(teo.has_bubble()).is_true()


## O limite do período é de todos: conversar com outro NPC tira o balão do Teo.
func test_bubble_hides_at_the_period_limit_and_comes_back() -> void:
	var hub := _hub()
	var teo: ActorScript = _teo_actor(hub)
	var other := ContentDB.npc(&"teo_malaquias").duplicate() as NpcData
	other.id = &"outro"
	Friendship.answer(other, &"neutra", _player)
	assert_bool(teo.has_bubble()).is_false()
	Calendar.advance_period(_player)
	assert_bool(teo.has_bubble()).is_true()


## Jogo que já conversou hoje (o carregado): o hub abre sem o balão.
func test_hub_opens_without_bubble_when_already_talked() -> void:
	Friendship.answer(ContentDB.npc(&"teo_malaquias"), &"neutra", _player)
	var hub := _hub()
	assert_bool((_actors(hub)[0] as ActorScript).has_bubble()).is_false()


func test_queue_waits_for_the_conversation_and_comes_back() -> void:
	var hub := _hub()
	hub._on_npc_talk_requested(&"teo_malaquias")
	var box := _box(hub)
	_player.economy = EconomyState.new()
	_player.economy.allowance_notice = 50
	for i in 3:
		await await_idle_frame()
	assert_bool(hub.get_children().any(func(n: Node) -> bool: return n is ChoiceDialog)).is_false()
	_finish(box)
	for i in 3:
		await await_idle_frame()
	assert_bool(hub.get_children().any(func(n: Node) -> bool: return n is ChoiceDialog)).is_true()


func test_combat_setup_closes_the_conversation() -> void:
	var hub := _hub()
	hub._on_npc_talk_requested(&"teo_malaquias")
	var box := _box(hub)
	OverworldUi.cancel_dialogs(get_tree())
	assert_bool(box.is_open()).is_false()
