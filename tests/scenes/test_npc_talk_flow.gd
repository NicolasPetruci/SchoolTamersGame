extends GdUnitTestSuite
## A missão de grau no mapa (Story 6.3): a marca, pedido, espera, confirmação,
## feito e aviso no hub de verdade; luta, objeto e região com fixtures.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const RegionScene := preload("res://scenes/region/region.tscn")
const ActorScript := preload("res://scenes/common/npc_actor.gd")
const ObjectScript := preload("res://scenes/common/mission_object.gd")
const BoxScript := preload("res://scenes/dialogue/dialogue_box.gd")
const CombatScript := preload("res://scenes/combat/combat.gd")
const MissionScript := preload("res://resources/npc/grade_mission_data.gd")
const TEO := &"teo_malaquias"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_beats: Variant = null
var _previous_peer: MultiplayerPeer
var _previous_chance := 0.0
var _player: PlayerData
var _teo: NpcData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	var no_beats: Array[StoryBeatData] = []
	StoryDirector.beats_override = no_beats
	_previous_peer = get_tree().get_multiplayer().multiplayer_peer
	get_tree().get_multiplayer().multiplayer_peer = null
	_previous_chance = BalanceConfig.current().encounter_chance_per_cell
	BalanceConfig.current().encounter_chance_per_cell = 0.0
	_teo = ContentDB.npc(TEO)
	_player = PlayerData.new()
	var creature := CreatureFactory.from_species(&"lobo_negro_do_mar")
	## O inimigo pode agir antes: nenhum golpe derruba a criatura do teste.
	creature.vida = Stat.new(999)
	_player.inventory.tamed_creatures.append(creature)
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)


func after_test() -> void:
	ContentDB._npcs[TEO] = _teo
	BalanceConfig.current().encounter_chance_per_cell = _previous_chance
	get_tree().get_multiplayer().multiplayer_peer = _previous_peer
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


func _lock(level: int = 1) -> void:
	Friendship.meet(TEO, _player)
	var entry: NpcFriendshipState = _player.friendship.npcs[TEO]
	entry.level = level
	entry.points = Friendship.threshold_of(level)


func _fixture(kind: int, map_id: StringName = NpcData.MAP_SCHOOL) -> void:
	var npc := _teo.duplicate() as NpcData
	var mission: MissionScript = MissionScript.new()
	mission.level = 1
	mission.kind = kind
	mission.summary_key = "FRIEND.MISSION.TEO_1"
	mission.object_name_key = "SHOP.SECTION_ITEMS"
	mission.map_id = map_id
	mission.cell = Vector2i(22, 22)
	mission.species_id = &"slime"
	mission.species_level = 2
	var missions: Array[MissionScript] = [mission]
	npc.grade_missions = missions
	ContentDB._npcs[TEO] = npc


func _frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame


func _box(map: Node) -> BoxScript:
	for child in map.get_children():
		if child is BoxScript and not child.is_queued_for_deletion():
			return child
	return null


func _dialog(map: Node) -> ChoiceDialog:
	for child in map.get_children():
		if child is ChoiceDialog and not child.is_queued_for_deletion():
			return child
	return null


func _button_texts(dialog: ChoiceDialog) -> Array[String]:
	var texts: Array[String] = []
	for button in dialog.buttons():
		texts.append(button.text)
	return texts


## Lê a caixa até fechar e devolve todas as falas.
func _read(map: Node) -> String:
	var said: Array[String] = []
	await _frames()
	var box := _box(map)
	assert_object(box).is_not_null()
	for i in 20:
		if not is_instance_valid(box) or not box.is_open():
			break
		if said.is_empty() or said.back() != box.text():
			said.append(box.text())
		box.advance()
		await get_tree().process_frame
	await _frames()
	return "\n".join(said)


func _press(map: Node, index: int = 0) -> void:
	_dialog(map).buttons()[index].pressed.emit()
	await _frames()


func _talk(map: Node) -> void:
	map._talk_flow.talk(TEO)
	await _frames()


## O boneco do Teo (há outros NPCs no hub).
func _actor(map: Node) -> ActorScript:
	for child in map.get_children():
		if child is ActorScript and child.place_id == TEO:
			return child
	return null


func _object(map: Node) -> ObjectScript:
	for child in map.get_children():
		if child is ObjectScript and not child.is_queued_for_deletion():
			return child
	return null


func test_locked_npc_shows_the_mark_instead_of_the_bubble() -> void:
	var hub := _hub()
	var teo := _actor(hub)
	assert_bool(teo.has_mission_mark()).is_false()
	_lock()
	GameEvents.friendship_points_changed.emit(TEO, 4)
	assert_bool(teo.has_mission_mark()).is_true()
	assert_bool(teo.has_bubble()).is_false()
	_player.friendship.npcs[TEO].level = 3
	_player.friendship.npcs[TEO].points = 8
	teo.refresh_bubble()
	assert_bool(teo.has_mission_mark()).is_false()


func test_time_mission_from_request_to_level_up() -> void:
	_lock()
	var hub := _hub()
	await _talk(hub)
	assert_bool(hub._talk_flow.is_busy()).is_true()
	assert_bool(hub._can_open_place()).is_false()
	assert_str(await _read(hub)).contains("posso te pedir um negócio")
	assert_bool(hub._talk_flow.is_busy()).is_false()
	assert_bool(Friendship.mission_in_progress(_teo, _player)).is_true()
	await _talk(hub)
	assert_str(_dialog(hub).text()).is_equal("Passar o período com Teo Malaquias?")
	assert_array(_button_texts(_dialog(hub))).is_equal(["Passar o período", "Agora não"])
	## Recusar não perde nada.
	await _press(hub, 1)
	assert_bool(hub._talk_flow.is_busy()).is_false()
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.MANHA)
	await _talk(hub)
	await _press(hub)
	assert_int(Friendship.level_of(TEO, _player)).is_equal(2)
	assert_int(_player.calendar.period).is_equal(CalendarState.Period.TARDE)
	assert_str(await _read(hub)).contains("Vendemos tudo")
	assert_str(_dialog(hub).text()).is_equal("Amizade com Teo Malaquias: nível 2!\nPreço de amigo na loja do Teo (10% a menos).")
	await _press(hub)
	assert_bool(hub._talk_flow.is_busy()).is_false()
	assert_bool(_actor(hub).has_mission_mark()).is_false()


func test_time_mission_warns_about_the_lesson_with_back_focused() -> void:
	var lesson := ScheduledLesson.new()
	lesson.day = 1
	lesson.period = CalendarState.Period.MANHA
	lesson.lesson_id = &"tatica_militar"
	_player.calendar.lessons = [lesson] as Array[ScheduledLesson]
	_lock()
	Friendship.start_mission(_teo, _player)
	var hub := _hub()
	await _talk(hub)
	assert_str(_dialog(hub).text()).contains("advertência")
	assert_array(_button_texts(_dialog(hub))).is_equal(["Agora não", "Passar o período"])
	await _press(hub, 0)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PENDENTE)
	await _talk(hub)
	await _press(hub, 1)
	assert_int(lesson.status).is_equal(ScheduledLesson.Status.PERDIDA)
	assert_int(Friendship.level_of(TEO, _player)).is_equal(2)


func test_time_mission_at_night_only_warns() -> void:
	_player.calendar.period = CalendarState.Period.NOITE
	_lock()
	Friendship.start_mission(_teo, _player)
	var hub := _hub()
	await _talk(hub)
	assert_str(_dialog(hub).text()).contains("toque de recolher")
	await _press(hub)
	assert_int(_player.calendar.day).is_equal(1)
	assert_int(Friendship.level_of(TEO, _player)).is_equal(1)


func test_gift_waits_then_delivers() -> void:
	_lock(2)
	Friendship.start_mission(_teo, _player)
	var hub := _hub()
	await _talk(hub)
	assert_str(await _read(hub)).contains("dois pães caseiros")
	var bread := ContentDB.item(&"pao_caseiro")
	_player.inventory.add_item(bread, 2)
	await _talk(hub)
	assert_str(_dialog(hub).text()).is_equal("Entregar 2 x Pão Caseiro para Teo Malaquias?")
	await _press(hub)
	assert_int(_player.inventory.count_of(bread)).is_equal(0)
	assert_str(await _read(hub)).contains("Dois pães")
	assert_str(_dialog(hub).text()).contains("nível 3")
	await _press(hub)
	assert_int(_player.inventory.count_of(ContentDB.item(&"pocao_pequena"))).is_equal(3)


func test_kept_reward_is_delivered_on_the_next_talk() -> void:
	Friendship.meet(TEO, _player)
	_player.friendship.npcs[TEO].pending_items[&"pocao_pequena"] = 2
	var hub := _hub()
	await _talk(hub)
	assert_str(_dialog(hub).text()).is_equal("Teo Malaquias tinha guardado isto para mim: 2 x Poção de Cura.")
	await _press(hub)
	assert_object(_box(hub)).is_not_null()
	_box(hub).close()


func test_fetch_object_exists_only_during_the_mission() -> void:
	_fixture(MissionScript.Kind.PEGAR)
	_lock()
	var hub := _hub()
	assert_object(_object(hub)).is_null()
	await _talk(hub)
	await _read(hub)
	var object := _object(hub)
	assert_object(object).is_not_null()
	hub.player.position = object.position + Vector2(0, 20)
	object.open_requested.emit()
	await _frames()
	assert_object(_object(hub)).is_null()
	assert_str(_dialog(hub).text()).is_equal("Achei: Itens. Agora é levar para Teo Malaquias.")
	assert_array(_player.inventory.general_items).is_empty()
	await _press(hub)
	await _talk(hub)
	await _press(hub)
	await _read(hub)
	await _press(hub)
	assert_int(Friendship.level_of(TEO, _player)).is_equal(2)
	assert_bool(hub._talk_flow.is_busy()).is_false()


## A luta de treino, com o resultado forçado (o dado não decide o teste).
func _fight(map: Node, outcome: CombatScript.Outcome) -> void:
	await _talk(map)
	await _press(map)
	var combat: CanvasLayer = map._talk_flow.get_node("Combat")
	assert_bool(combat.grants_creature_xp).is_false()
	assert_bool(map._talk_flow.is_busy()).is_true()
	combat.outcome = outcome
	combat.finished.emit(outcome == CombatScript.Outcome.VITORIA)
	await _frames(4)


func test_lost_fight_waits_for_tomorrow_and_a_win_levels_up() -> void:
	_fixture(MissionScript.Kind.LUTAR)
	_lock()
	Friendship.start_mission(ContentDB.npc(TEO), _player)
	var hub := _hub()
	await _fight(hub, CombatScript.Outcome.DERROTA)
	assert_str(_dialog(hub).text()).contains("amanhã")
	assert_int(Friendship.level_of(TEO, _player)).is_equal(1)
	assert_bool(hub.player.is_physics_processing()).is_true()
	assert_bool(hub._overworld_ui.calendar_strip.visible).is_true()
	await _press(hub)
	await _talk(hub)
	await _read(hub)
	assert_object(hub._talk_flow.get_node_or_null("Combat")).is_null()
	Calendar.advance_to_next_day(_player)
	await _frames()
	await _fight(hub, CombatScript.Outcome.VITORIA)
	assert_int(Friendship.level_of(TEO, _player)).is_equal(2)
	await _read(hub)
	await _press(hub)
	assert_bool(hub._talk_flow.is_busy()).is_false()


func test_fight_without_a_standing_team_does_not_spend_the_try() -> void:
	_fixture(MissionScript.Kind.LUTAR)
	_lock()
	Friendship.start_mission(ContentDB.npc(TEO), _player)
	_player.inventory.tamed_creatures[0].vida.current_value = 0
	var hub := _hub()
	await _talk(hub)
	assert_str(_dialog(hub).text()).contains("não têm condição de lutar")
	assert_int(_player.friendship.npcs[TEO].mission_fight_day).is_equal(0)


func test_region_creates_its_npcs_and_runs_the_same_flow() -> void:
	_fixture(MissionScript.Kind.LUTAR, &"litoral")
	var npc := ContentDB.npc(TEO)
	npc.map_id = &"litoral"
	npc.cell = Vector2i(16, 22)
	_lock()
	Friendship.start_mission(npc, _player)
	GameState.player = _player
	GameState.travel_arrival = TravelArrival.REGION
	var region: Node2D = auto_free(RegionScene.instantiate())
	region.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(region)
	assert_object(_actor(region)).is_not_null()
	assert_bool(_actor(region).has_mission_mark()).is_true()
	await _fight(region, CombatScript.Outcome.VITORIA)
	assert_bool(region.in_combat).is_false()
	assert_bool(region.player.is_physics_processing()).is_true()
	assert_int(Friendship.level_of(TEO, _player)).is_equal(2)
	await _read(region)
	await _press(region)
	assert_bool(region._talk_flow.is_busy()).is_false()
