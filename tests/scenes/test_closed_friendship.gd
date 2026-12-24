extends GdUnitTestSuite
## Story 6.7: a amizade trancada do Cássio, dos dois lados da trava: sem pontos,
## balão, missão nem lugar no Caderno; as provocações em rodízio; e tudo normal
## depois do beat do confronto, mesmo com o hub aberto.

const HubScene := preload("res://scenes/school/school_hub.tscn")
const ActorScript := preload("res://scenes/common/npc_actor.gd")
const BoxScript := preload("res://scenes/dialogue/dialogue_box.gd")
const FriendsPageScript := preload("res://scenes/notebook/friends_page.gd")
const CASSIO := &"cassio_valmont"

var _previous_player: PlayerData
var _previous_at_school := false
var _previous_locale := ""
var _previous_beats: Variant = null
var _player: PlayerData


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	_previous_beats = StoryDirector.beats_override
	var no_beats: Array[StoryBeatData] = []
	StoryDirector.beats_override = no_beats
	_player = PlayerData.new()
	_player.student = StudentData.new()
	_player.student.ambition = StudentData.Ambition.MILITAR
	_player.student.race_id = &"humano"
	_player.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_player.calendar.schedule_week = CalendarRules.week_of(_player.calendar.day)
	GameState.player = _player


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)
	GameState.travel_arrival = TravelArrival.NONE
	GameState.pending_week_banner = 0
	StoryDirector.beats_override = _previous_beats


func _open() -> void:
	_player.calendar.fired_beats.append(NpcData.BEAT_FINAL_CONFRONTATION)


func _hub() -> Node2D:
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	var hub: Node2D = auto_free(HubScene.instantiate())
	hub.travel_runner = func(_key: String, _scene: String) -> void: pass
	add_child(hub)
	return hub


func _cassio(hub: Node) -> ActorScript:
	return hub.get_children().filter(func(n: Node) -> bool: return n is ActorScript and n.place_id == CASSIO)[0]


func _talk(hub: Node) -> BoxScript:
	hub._on_npc_talk_requested(CASSIO)
	for child in hub.get_children():
		if child is BoxScript and not child.is_queued_for_deletion():
			return child
	return null


## O NPC como um save de antes da trava o deixaria: conhecido e no limiar.
func _old_save() -> void:
	var entry := NpcFriendshipState.new()
	entry.points = Friendship.threshold_of(1)
	_player.friendship = FriendshipState.new()
	_player.friendship.npcs[CASSIO] = entry


func test_locked_means_no_points_no_mission_and_no_notebook_entry() -> void:
	var npc := ContentDB.npc(CASSIO)
	assert_bool(Friendship.is_closed(CASSIO)).is_true()
	assert_bool(Friendship.can_earn(CASSIO)).is_false()
	assert_int(Friendship.answer(npc, &"positiva")).is_equal(0)
	Friendship.meet(CASSIO)
	assert_bool(_player.friendship != null and _player.friendship.npcs.has(CASSIO)).is_false()
	assert_bool(Friendship.level_up(npc).is_empty()).is_true()


func test_an_old_save_that_knows_him_stays_quiet_until_the_beat() -> void:
	_old_save()
	var npc := ContentDB.npc(CASSIO)
	assert_object(Friendship.mission_of(npc)).is_null()
	assert_int(Friendship.mission_status(npc)).is_equal(Friendship.MissionStatus.NONE)
	var page: Control = auto_free(FriendsPageScript.new())
	add_child(page)
	page.refresh(_player)
	assert_int(page.rows().size()).is_equal(0)
	_open()
	assert_object(Friendship.mission_of(npc)).is_not_null()
	page.refresh(_player)
	assert_int(page.rows().size()).is_equal(1)


func test_locked_he_taunts_in_rotation_without_answers() -> void:
	var hub := _hub()
	var actor := _cassio(hub)
	assert_bool(actor.has_bubble()).is_false()
	assert_bool(actor.has_mission_mark()).is_false()
	var seen: Array = []
	for i in 4:
		var box := _talk(hub)
		seen.append(box.text())
		for step in 5:
			assert_bool(box.is_choosing()).is_false()
			if box.is_open():
				box.advance()
		assert_bool(box.is_open()).is_false()
		await await_idle_frame()
	assert_str(seen[0]).is_equal("Perdeu o caminho da cozinha, bolsista?")
	assert_str(seen[1]).is_not_equal(seen[0])
	assert_str(seen[2]).is_not_equal(seen[1])
	assert_str(seen[3]).is_equal(seen[0])
	assert_int(Friendship.points_of(CASSIO)).is_equal(0)


func test_the_beat_opens_him_with_the_hub_open() -> void:
	var hub := _hub()
	var actor := _cassio(hub)
	assert_bool(actor.has_bubble()).is_false()
	_open()
	GameEvents.beat_triggered.emit(NpcData.BEAT_FINAL_CONFRONTATION)
	assert_bool(actor.has_bubble()).is_true()
	var box := _talk(hub)
	assert_str(box.text()).contains("Veio cobrar a vitória")
	box.close()


func test_the_validator_accepts_only_planned_future_beats() -> void:
	var npc := ContentDB.npc(CASSIO).duplicate() as NpcData
	assert_array(Array(ContentDB.validate_npc(String(CASSIO), npc))).is_empty()
	npc.unlock_beats = [&"beat_inventado"] as Array[StringName]
	assert_str("\n".join(ContentDB.validate_npc(String(CASSIO), npc))).contains("beat_inventado")
	npc.unlock_beats = [NpcData.BEAT_FINAL_CONFRONTATION] as Array[StringName]
	npc.dialogue = ContentDB.npc(&"agatha_belvedere").dialogue
	assert_str("\n".join(ContentDB.validate_npc(String(CASSIO), npc))).contains("fechado_")
