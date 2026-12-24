extends GdUnitTestSuite
## Grau de amizade (Story 6.3): a trava no limiar, a missão dos 4 tipos, a subida,
## as recompensas, os serviços e o save.

const MissionScript := preload("res://resources/npc/grade_mission_data.gd")
const RewardScript := preload("res://resources/npc/friendship_reward_data.gd")
const TEO := &"teo_malaquias"

var _data: PlayerData
var _previous_player: PlayerData
var _teo: NpcData
var _levels: Array = []


func before_test() -> void:
	_previous_player = GameState.player
	_teo = ContentDB.npc(TEO)
	_data = PlayerData.new()
	_data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	_levels = []
	GameEvents.friendship_level_changed.connect(_on_level)


func after_test() -> void:
	GameEvents.friendship_level_changed.disconnect(_on_level)
	ContentDB._npcs[TEO] = _teo
	GameState.player = _previous_player


func _on_level(id: StringName, level: int) -> void:
	_levels.append([id, level])


## Põe no registro um Teo com outra missão no nível 1 (e outra recompensa).
func _fixture(kind: int, reward: RewardScript = null) -> NpcData:
	var npc := _teo.duplicate() as NpcData
	var mission: MissionScript = MissionScript.new()
	mission.level = 1
	mission.kind = kind
	mission.summary_key = "FRIEND.MISSION.TEO_1"
	mission.object_name_key = "FRIEND.MISSION.TEO_1"
	mission.map_id = NpcData.MAP_SCHOOL
	mission.cell = Vector2i(22, 22)
	mission.species_id = &"slime"
	mission.species_level = 2
	mission.item_id = &"pao_caseiro"
	mission.amount = 2
	var missions: Array[MissionScript] = [mission]
	npc.grade_missions = missions
	if reward != null:
		var rewards: Array[RewardScript] = [reward]
		npc.friendship_rewards = rewards
	ContentDB._npcs[TEO] = npc
	return npc


func _lock(data: PlayerData = _data, level: int = 1) -> NpcFriendshipState:
	Friendship.meet(TEO, data)
	var entry: NpcFriendshipState = data.friendship.npcs[TEO]
	entry.level = level
	entry.points = Friendship.threshold_of(level)
	return entry


func _start(npc: NpcData = _teo) -> void:
	_lock()
	assert_bool(Friendship.start_mission(npc, _data)).is_true()


func _bread() -> ItemData:
	return ContentDB.item(&"pao_caseiro")


func test_thresholds_come_from_the_balance() -> void:
	var found: Array = []
	for level in range(1, 8):
		found.append(Friendship.threshold_of(level))
	assert_array(found).is_equal([4, 6, 8, 10, 12, 14, 0])


func test_answer_stops_at_the_threshold_and_locks_both_ways() -> void:
	Friendship.meet(TEO, _data)
	_data.friendship.npcs[TEO].points = 3
	_data.student = StudentData.new()
	_data.student.race_id = &"amaldicoado"
	_data.student.ambition = StudentData.Ambition.ESTUDANTE_COMUM
	assert_int(Friendship.answer(_teo, &"positiva", _data)).is_equal(4)
	assert_int(Friendship.points_of(TEO, _data)).is_equal(4)
	assert_bool(Friendship.is_locked(TEO, _data)).is_true()
	_data.calendar.day += 1
	assert_bool(Friendship.can_earn(TEO, _data)).is_false()
	assert_int(Friendship.answer(_teo, &"negativa", _data)).is_equal(0)
	assert_int(Friendship.points_of(TEO, _data)).is_equal(4)


func test_meeting_creates_the_state_without_spending_anything() -> void:
	Friendship.meet(TEO, _data)
	Friendship.meet(TEO, _data)
	assert_array(_data.friendship.npcs.keys()).contains_exactly([TEO])
	assert_bool(Friendship.can_earn(TEO, _data)).is_true()


func test_level_without_mission_stays_locked() -> void:
	_lock(_data, 3)
	assert_bool(Friendship.is_locked(TEO, _data)).is_true()
	assert_object(Friendship.mission_of(_teo, _data)).is_null()
	assert_int(Friendship.mission_status(_teo, _data)).is_equal(Friendship.MissionStatus.NONE)
	assert_bool(Friendship.start_mission(_teo, _data)).is_false()


func test_gift_takes_the_items_only_when_complete_and_only_once() -> void:
	_lock(_data, 2)
	assert_int(Friendship.mission_status(_teo, _data)).is_equal(Friendship.MissionStatus.NEW)
	assert_dict(Friendship.complete_mission(_teo, _data)).is_empty()
	Friendship.start_mission(_teo, _data)
	_data.inventory.add_item(_bread(), 1)
	assert_int(Friendship.mission_status(_teo, _data)).is_equal(Friendship.MissionStatus.WAITING)
	assert_dict(Friendship.complete_mission(_teo, _data)).is_empty()
	assert_int(_data.inventory.count_of(_bread())).is_equal(1)
	_data.inventory.add_item(_bread(), 2)
	var result := Friendship.complete_mission(_teo, _data)
	assert_int(result["level"]).is_equal(3)
	assert_int(_data.inventory.count_of(_bread())).is_equal(1)
	assert_int(_data.inventory.count_of(ContentDB.item(&"pocao_pequena"))).is_equal(3)
	assert_int(Friendship.points_of(TEO, _data)).is_equal(0)
	assert_dict(Friendship.complete_mission(_teo, _data)).is_empty()
	assert_int(_data.inventory.count_of(ContentDB.item(&"pocao_pequena"))).is_equal(3)
	assert_array(_levels).is_equal([[TEO, 3]])


func test_time_mission_spends_one_period_and_waits_for_day() -> void:
	_start()
	_data.calendar.period = CalendarState.Period.NOITE
	assert_int(Friendship.mission_status(_teo, _data)).is_equal(Friendship.MissionStatus.NIGHT)
	assert_dict(Friendship.complete_mission(_teo, _data)).is_empty()
	_data.calendar.period = CalendarState.Period.MANHA
	assert_int(Friendship.complete_mission(_teo, _data)["level"]).is_equal(2)
	assert_int(_data.calendar.period).is_equal(CalendarState.Period.TARDE)
	assert_int(_data.calendar.day).is_equal(1)


func test_fetch_mission_needs_the_object() -> void:
	var npc := _fixture(MissionScript.Kind.PEGAR)
	assert_bool(Friendship.wants_object(npc, _data)).is_false()
	_start(npc)
	assert_bool(Friendship.wants_object(npc, _data)).is_true()
	assert_dict(Friendship.complete_mission(npc, _data)).is_empty()
	assert_bool(Friendship.pick_up(npc, _data)).is_true()
	assert_bool(Friendship.pick_up(npc, _data)).is_false()
	assert_bool(Friendship.wants_object(npc, _data)).is_false()
	assert_int(Friendship.complete_mission(npc, _data)["level"]).is_equal(2)
	assert_array(_data.inventory.general_items).is_empty()


func test_fight_mission_allows_one_try_a_day() -> void:
	var npc := _fixture(MissionScript.Kind.LUTAR)
	_start(npc)
	_data.inventory.tamed_creatures[0].vida.current_value = 0
	assert_int(Friendship.mission_status(npc, _data)).is_equal(Friendship.MissionStatus.TEAM_DOWN)
	assert_bool(Friendship.register_fight(npc, _data)).is_false()
	_data.inventory.tamed_creatures[0].vida.current_value = 5
	assert_bool(Friendship.register_fight(npc, _data)).is_true()
	assert_bool(Friendship.register_fight(npc, _data)).is_false()
	assert_int(Friendship.mission_status(npc, _data)).is_equal(Friendship.MissionStatus.WAITING)
	assert_dict(Friendship.complete_mission(npc, _data, false)).is_empty()
	_data.calendar.day += 1
	assert_int(Friendship.mission_status(npc, _data)).is_equal(Friendship.MissionStatus.READY)
	assert_int(Friendship.complete_mission(npc, _data, true)["level"]).is_equal(2)


func test_reward_without_room_is_kept_and_delivered_later() -> void:
	var potion := ContentDB.item(&"pocao_pequena")
	_data.inventory.add_item(potion, potion.max_stack - 1)
	_lock(_data, 2)
	Friendship.start_mission(_teo, _data)
	_data.inventory.add_item(_bread(), 2)
	var result := Friendship.complete_mission(_teo, _data)
	assert_int(result["items"][&"pocao_pequena"]).is_equal(1)
	assert_int(result["pending"]["items"][&"pocao_pequena"]).is_equal(2)
	assert_dict(Friendship.deliver_pending(_teo, _data)["items"]).is_empty()
	_data.inventory.remove_item(potion, 5)
	assert_int(Friendship.deliver_pending(_teo, _data)["items"][&"pocao_pequena"]).is_equal(2)
	assert_dict(_data.friendship.npcs[TEO].pending_items).is_empty()


func test_skill_reward_learns_skips_known_and_waits_when_full() -> void:
	var reward: RewardScript = RewardScript.new()
	reward.level = 2
	reward.skill_id = &"cura_rapida"
	var npc := _fixture(MissionScript.Kind.TEMPO, reward)
	_data.student = StudentData.new()
	for i in StudentData.MAX_KNOWN_SKILLS:
		_data.student.known_skills.append(StringName("x_%d" % i))
	_start(npc)
	var result := Friendship.complete_mission(npc, _data)
	assert_array(result["pending"]["skills"]).contains_exactly([&"cura_rapida"])
	_data.student.known_skills.pop_back()
	assert_array(Friendship.deliver_pending(npc, _data)["skills"]).contains_exactly([&"cura_rapida"])
	assert_array(_data.student.known_skills).contains([&"cura_rapida"])
	## Já conhecida: sai da espera sem repetir nem travar.
	_data.friendship.npcs[TEO].pending_skills.append(&"cura_rapida")
	assert_array(Friendship.deliver_pending(npc, _data)["skills"]).is_empty()
	assert_array(_data.friendship.npcs[TEO].pending_skills).is_empty()
	assert_int(_data.student.known_skills.count(&"cura_rapida")).is_equal(1)


func test_last_level_does_not_go_up() -> void:
	Friendship.meet(TEO, _data)
	_data.friendship.npcs[TEO].level = FriendshipRules.MAX_LEVEL
	assert_dict(Friendship.level_up(_teo, _data)).is_empty()


func test_race_aversion_fades_at_level_five() -> void:
	var student := StudentData.new()
	student.race_id = &"orc"
	var npc := _teo.duplicate() as NpcData
	npc.race_aversions = [&"orc"]
	assert_int(FriendshipRules.attitudes(student, npc, 4).x).is_equal(1)
	assert_int(FriendshipRules.attitudes(student, npc, 5).x).is_equal(0)


# --- Serviços ---

func test_shop_discount_only_in_teos_shop() -> void:
	Economy.ensure_state(_data).coins = 9
	assert_bool(Friendship.has_service(&"shop_discount", _data)).is_false()
	assert_int(Shop.final_price(_data, &"mapa_vila_allegria")).is_equal(10)
	_lock()
	Friendship.level_up(_teo, _data)
	assert_bool(Friendship.has_service(&"shop_discount", _data)).is_true()
	assert_int(Shop.final_price(_data, &"mapa_vila_allegria")).is_equal(9)
	## 8 com 10% é 7,2: arredonda para baixo.
	assert_int(Shop.final_price(_data, &"sanduiche")).is_equal(7)
	assert_int(FriendshipRules.discounted(1)).is_equal(1)
	var region: RegionMapData = ContentDB.region(&"litoral")
	for section: Dictionary in region.shop.sections:
		for id: StringName in section["prices"]:
			assert_int(Shop.final_price(_data, id, region.shop)).is_equal(Shop.price_of(id, region.shop))
	assert_int(Shop.missing_coins(_data, &"mapa_vila_allegria")).is_equal(0)
	assert_str(Shop.buy(_data, &"mapa_vila_allegria")).is_empty()
	assert_int(Economy.coins(_data)).is_equal(0)


func test_incubator_loan_rents_for_free() -> void:
	var reward: RewardScript = RewardScript.new()
	reward.level = 2
	reward.service_id = &"incubator_loan"
	var npc := _fixture(MissionScript.Kind.TEMPO, reward)
	Hatchery.ensure_state(_data)
	Economy.ensure_state(_data).coins = 0
	assert_str(Hatchery.rent_paid(_data, CreatureType.Type.values()[0])).is_equal(Hatchery.ERR_NO_COINS)
	_lock()
	Friendship.level_up(npc, _data)
	assert_int(Hatchery.rent_cost(_data)).is_equal(0)
	assert_str(Hatchery.rent_paid(_data, CreatureType.Type.values()[0])).is_empty()
	assert_array(_data.hatchery.rented_incubators).contains([CreatureType.Type.values()[0]])


# --- Save ---

func _through_json(d: Dictionary) -> PlayerData:
	return SaveSerializer.player_from_dict(JSON.parse_string(JSON.stringify(d)))


func test_save_keeps_the_mission_and_the_kept_rewards() -> void:
	var npc := _fixture(MissionScript.Kind.PEGAR)
	_data.calendar.day = 3
	_start(npc)
	Friendship.pick_up(npc, _data)
	var entry: NpcFriendshipState = _data.friendship.npcs[TEO]
	entry.mission_fight_day = 2
	entry.pending_items[&"pocao_pequena"] = 2
	entry.pending_skills.append(&"cura_rapida")
	var back := _through_json(SaveSerializer.player_to_dict(_data))
	assert_bool(Friendship.mission_in_progress(npc, back)).is_true()
	assert_dict(SaveSerializer.player_to_dict(back)["friendship"]).is_equal(SaveSerializer.player_to_dict(_data)["friendship"])
	assert_bool(back.friendship.npcs[TEO].mission_found).is_true()


func test_save_without_mission_keys_opens_with_the_default() -> void:
	_lock()
	var back := _through_json(SaveSerializer.player_to_dict(_data))
	assert_bool(Friendship.is_locked(TEO, back)).is_true()
	assert_bool(Friendship.mission_in_progress(_teo, back)).is_false()


func test_damaged_or_missing_mission_is_dropped() -> void:
	_start()
	var d := SaveSerializer.player_to_dict(_data)
	var raw: Dictionary = d["friendship"]["npcs"]["teo_malaquias"]
	raw.merge({"mission_found": "sim", "mission_fight_day": 90, "pending_items": {"fantasma": 3, "pocao_pequena": -1},
			"pending_skills": ["fantasma", 7], "points": 99}, true)
	var back := SaveSerializer.player_from_dict(d)
	var entry: NpcFriendshipState = back.friendship.npcs[TEO]
	assert_int(entry.points).is_equal(4)
	assert_int(entry.mission_level).is_equal(1)
	assert_bool(entry.mission_found).is_false()
	assert_int(entry.mission_fight_day).is_equal(0)
	assert_dict(entry.pending_items).is_empty()
	assert_array(entry.pending_skills).is_empty()
	raw["pending_items"] = "x"
	raw["pending_skills"] = 3
	raw["mission_level"] = 5
	assert_int(SaveSerializer.player_from_dict(d).friendship.npcs[TEO].mission_level).is_equal(0)
	## Missão que saiu do conteúdo.
	raw["mission_level"] = 1
	var empty := _teo.duplicate() as NpcData
	empty.grade_missions = [] as Array[MissionScript]
	ContentDB._npcs[TEO] = empty
	assert_int(SaveSerializer.player_from_dict(d).friendship.npcs[TEO].mission_level).is_equal(0)
