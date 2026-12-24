extends GdUnitTestSuite
## Validador das missões de grau e recompensas (Story 6.3).

const MissionScript := preload("res://resources/npc/grade_mission_data.gd")
const RewardScript := preload("res://resources/npc/friendship_reward_data.gd")
const TEO := &"teo_malaquias"


func _npc() -> NpcData:
	return ContentDB.npc(TEO).duplicate(true)


func _mission(level: int, kind: int) -> MissionScript:
	var mission: MissionScript = MissionScript.new()
	mission.level = level
	mission.kind = kind
	mission.summary_key = "X"
	return mission


func _errors(missions: Array[MissionScript], rewards: Array[RewardScript] = []) -> String:
	var npc := _npc()
	npc.grade_missions = missions
	npc.friendship_rewards = rewards
	return "\n".join(ContentDB.validate_npc("teo_malaquias", npc))


func test_teo_has_the_two_missions_and_rewards() -> void:
	var teo := ContentDB.npc(TEO)
	assert_array(Array(ContentDB.validate_npc("teo_malaquias", teo))).is_empty()
	assert_int(teo.mission_at(1).kind).is_equal(MissionScript.Kind.TEMPO)
	assert_int(teo.mission_at(2).kind).is_equal(MissionScript.Kind.PRESENTE)
	assert_str(String(teo.mission_at(2).item_id)).is_equal("pao_caseiro")
	assert_int(teo.mission_at(2).amount).is_equal(2)
	assert_str(String(teo.reward_at(2).service_id)).is_equal("shop_discount")
	assert_int(teo.reward_at(3).items[&"pocao_pequena"]).is_equal(3)


func test_flags_bad_missions() -> void:
	var gift := _mission(1, MissionScript.Kind.PRESENTE)
	gift.item_id = &"fantasma"
	gift.summary_key = ""
	var fight := _mission(1, MissionScript.Kind.LUTAR)
	fight.species_id = &"fantasma"
	fight.species_level = 0
	fight.team_size = 9
	var fetch := _mission(7, MissionScript.Kind.PEGAR)
	var many := _mission(2, MissionScript.Kind.PRESENTE)
	many.item_id = &"pao_caseiro"
	many.amount = 99
	var text := _errors([gift, fight, fetch, many])
	for expected: String in ["item 'fantasma' nao existe", "sem summary_key", "nivel repetido", "especie 'fantasma' nao existe",
			"nivel da especie menor que 1", "time de 9 fora", "nivel fora de 1..6", "sem object_name_key", "quantidade 99"]:
		assert_str(text).contains(expected)


func test_flags_bad_rewards() -> void:
	var reward: RewardScript = RewardScript.new()
	reward.level = 2
	reward.skill_id = &"fantasma"
	reward.service_id = &"fantasma"
	reward.items = {&"nada": 1}
	var far: RewardScript = RewardScript.new()
	far.level = 6
	far.description_key = "X"
	var text := _errors([_mission(1, MissionScript.Kind.TEMPO), _mission(2, MissionScript.Kind.TEMPO)], [reward, reward, far])
	for expected: String in ["habilidade 'fantasma' nao existe", "servico 'fantasma' desconhecido", "item 'nada' nao existe",
			"sem description_key", "nivel repetido", "sem a missao do nivel 5"]:
		assert_str(text).contains(expected)


func test_flags_missing_and_extra_cues() -> void:
	var text := _errors([_mission(1, MissionScript.Kind.TEMPO), _mission(3, MissionScript.Kind.TEMPO)])
	for stage: String in ["pedido", "espera", "feito"]:
		assert_str(text).contains("sem o cue ~ g3_%s" % stage)
	assert_str(text).contains("cues g2_ sem missao no nivel 2")


func test_mission_cues_are_speech_only() -> void:
	var base := """~ n1_1
Zed: Oi. [ID:ZED_N1_1_A]
- Sim [#positiva] [ID:ZED_N1_1_R1]
	Zed: Boa. [ID:ZED_N1_1_R1_A]
- Tanto faz [#neutra] [ID:ZED_N1_1_R2]
	Zed: Hum. [ID:ZED_N1_1_R2_A]
- Não [#negativa] [ID:ZED_N1_1_R3]
	Zed: Poxa. [ID:ZED_N1_1_R3_A]
=> END

~ papo
Zed: Até. [ID:ZED_PAPO_A]
=> END

~ g1_pedido
"""
	var check := func(body: String) -> String:
		return "\n".join(DialogueCatalog.validate_text(&"zed", base + body, "res://tests/zed.dialogue"))
	var four := "Zed: A. [ID:ZED_G1_A]\nZed: B. [ID:ZED_G1_B]\nZed: C. [ID:ZED_G1_C]\nZed: D. [ID:ZED_G1_D]\n"
	assert_str(check.call(four + "=> END\n")).is_empty()
	assert_str(check.call(four + "Zed: E. [ID:ZED_G1_E]\n=> END\n")).contains("mais de 4 falas")
	assert_str(check.call("Zed: A. [ID:ZED_G2_A]\n=> END\n")).contains("fora do padrao ZED_G1_")
	assert_str(check.call("Zed: A. [ID:ZED_G1_A]\n- Sim [ID:ZED_G1_R]\n=> END\n")).contains("nao pode ter respostas")


func _point_errors(cell: Vector2i, map_id: StringName = NpcData.MAP_SCHOOL, object_cell: Variant = null) -> String:
	var npc := _npc()
	npc.cell = cell
	npc.map_id = map_id
	if object_cell != null:
		var fetch := _mission(1, MissionScript.Kind.PEGAR)
		fetch.map_id = map_id
		fetch.cell = object_cell
		npc.grade_missions = [fetch] as Array[MissionScript]
	var list: Array[NpcData] = [npc]
	return "\n".join(ContentDB.validate_npc_points(list))


func test_points_stay_apart_and_on_the_map() -> void:
	assert_str(_point_errors(Vector2i(19, 0), NpcData.MAP_SCHOOL, Vector2i(19, 19))).is_empty()
	assert_str(_point_errors(Vector2i(15, 2))).contains("perto demais")
	assert_str(_point_errors(Vector2i(25, 0))).contains("fora do mapa")
	assert_str(_point_errors(Vector2i(19, 0), &"lua")).contains("mapa que nao existe")
	assert_str(_point_errors(Vector2i(19, 0), NpcData.MAP_SCHOOL, Vector2i(19, 1))).contains("perto demais")
	assert_str(_point_errors(Vector2i(8, 23), &"litoral")).contains("perto demais")
	assert_str(_point_errors(Vector2i(0, 31), &"litoral")).contains("onde nao se anda")


func test_balance_of_thresholds_and_discount() -> void:
	var config := BalanceConfig.new()
	config.friendship_thresholds = [4, 0]
	config.friendship_shop_discount_percent = 100
	var text := "\n".join(ContentDB.validate_friendship(config))
	assert_str(text).contains("friendship_thresholds com 2 valores")
	assert_str(text).contains("limiar menor que 1")
	assert_str(text).contains("friendship_shop_discount_percent 100")
