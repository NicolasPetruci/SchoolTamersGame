extends GdUnitTestSuite
## Os NPCs principais (Stories 6.5 e 6.6): os dados contra a tabela da narrativa,
## as conversas até o fim com todo tipo de aluno e o lugar de cada um no mapa.

const SchoolLayout := preload("res://resources/school/school_layout.gd")
const MissionScript := preload("res://resources/npc/grade_mission_data.gd")

const MILITAR := StudentData.Ambition.MILITAR
const DOMADOR := StudentData.Ambition.MAIOR_DOMADOR
const ESTUDANTE := StudentData.Ambition.ESTUDANTE_COMUM
## Da tabela "Atitudes dos 12 NPCs principais": [raça própria, afinidade de raça,
## aversão de raça, afinidade de ambição, aversão de ambição].
const TABLE := {
	&"aurelio_montclair": [&"humano", [], [], [MILITAR], []],
	&"tessalia_ceres": [&"elfo", [&"fada"], [], [DOMADOR], [MILITAR]],
	&"teo_malaquias": [&"amaldicoado", [&"amaldicoado"], [], [ESTUDANTE], []],
	&"marina_lume": [&"fada", [], [], [], []],
	&"shaula": [&"humano", [], [&"amaldicoado"], [MILITAR], []],
	&"dabih": [&"amaldicoado", [&"amaldicoado"], [], [ESTUDANTE], [MILITAR]],
	&"sadal": [&"orc", [&"orc", &"fada"], [], [], [DOMADOR]],
	&"tobias_brisamar": [&"semi_criatura", [&"semi_criatura"], [], [DOMADOR], []],
	&"agatha_belvedere": [&"humano", [], [], [DOMADOR], []],
	&"guto_pedreira": [&"anao", [&"anao", &"orc"], [&"elfo"], [MILITAR], []],
	&"icaro_penna": [&"semi_criatura", [&"fada", &"semi_criatura"], [&"orc"], [ESTUDANTE], [MILITAR]],
	&"cassio_valmont": [&"humano", [&"humano"], [&"goblinoide", &"semi_criatura", &"amaldicoado"], [MILITAR], [ESTUDANTE]],
}
const RACE_SUFFIXES := {
	&"humano": "_HUM", &"elfo": "_ELF", &"anao": "_ANA", &"fada": "_FAD",
	&"orc": "_ORC", &"goblinoide": "_GOB", &"amaldicoado": "_AMA", &"semi_criatura": "_SEM",
}

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _context(ambition: StudentData.Ambition, race: StringName, level: int = 1) -> DialogueContext:
	var data := PlayerData.new()
	data.student = StudentData.new()
	data.student.ambition = ambition
	data.student.race_id = race
	data.student.student_name = "Lia"
	return DialogueContext.from_player(data, level)


## As falas até a escolha (ou até o fim) e, em cada resposta, a reação até o fim.
func _play(npc: NpcData, cue: String, context: DialogueContext) -> Dictionary:
	var spoken: Array[String] = []
	var responses := 0
	var key := cue
	while true:
		var line: DialogueLine = await npc.dialogue.get_next_dialogue_line(key, [context])
		if line == null:
			break
		spoken.append(line.static_id)
		if not line.responses.is_empty():
			for response: DialogueResponse in line.responses:
				var reaction: DialogueLine = await npc.dialogue.get_next_dialogue_line(response.next_id, [context])
				assert_object(reaction).override_failure_message(response.static_id).is_not_null()
				assert_object(await npc.dialogue.get_next_dialogue_line(reaction.next_id, [context])).is_null()
				responses += 1
			break
		assert_int(spoken.size()).override_failure_message("%s/%s não acaba" % [npc.id, cue]).is_less_equal(4)
		if line.next_id.is_empty():
			break
		key = line.next_id
	return {"spoken": spoken, "responses": responses}


func test_attitudes_and_races_match_the_narrative_table() -> void:
	for id: StringName in TABLE:
		var npc := ContentDB.npc(id)
		var row: Array = TABLE[id]
		assert_object(npc).is_not_null()
		assert_str(String(npc.race_id)).is_equal(String(row[0]))
		assert_array(Array(npc.race_affinities)).is_equal(row[1])
		assert_array(Array(npc.race_aversions)).is_equal(row[2])
		assert_array(Array(npc.ambition_affinities)).is_equal(row[3])
		assert_array(Array(npc.ambition_aversions)).is_equal(row[4])
		assert_str(String(npc.map_id)).is_equal("litoral" if id == &"tobias_brisamar" else "school")


func test_portraits_differ_by_shape() -> void:
	var seen: Array = []
	for id: StringName in TABLE:
		var marks := ContentDB.npc(id).marks.duplicate()
		marks.sort()
		assert_array(marks).is_not_empty()
		assert_array(seen).not_contains([marks])
		seen.append(marks)
		for mark in marks:
			assert_array(NpcData.MARKS).contains([mark])


func test_validator_flags_unknown_and_repeated_marks() -> void:
	var npc := ContentDB.npc(&"marina_lume").duplicate() as NpcData
	npc.marks = [&"fairy_wings", &"antenas", &"fairy_wings"] as Array[StringName]
	npc.expression = &"brava"
	var text := "\n".join(ContentDB.validate_npc("marina_lume", npc))
	for expected: String in ["traco 'antenas', que nao existe", "traco repetido: fairy_wings", "expressao 'brava'"]:
		assert_str(text).contains(expected)


func test_each_npc_has_three_conversations_per_level_missions_and_small_talk() -> void:
	for id: StringName in TABLE:
		var npc := ContentDB.npc(id)
		assert_array(Array(ContentDB.validate_npc(String(id), npc))).is_empty()
		for level in range(1, 4):
			assert_int(DialogueCatalog.cues_of(npc.dialogue, level).size()).is_equal(3)
		assert_bool(npc.dialogue.cues.has(DialogueCatalog.PAPO_CUE)).is_true()
		for level in [1, 2]:
			assert_object(npc.mission_at(level)).is_not_null()
			assert_object(npc.reward_at(level + 1)).is_not_null()
			for stage: String in DialogueCatalog.MISSION_STAGES:
				assert_bool(npc.dialogue.cues.has(DialogueCatalog.mission_cue(level, stage))).is_true()


func test_every_cue_of_every_npc_runs_to_the_end_for_every_student() -> void:
	for npc in ContentDB.npcs():
		for cue: String in npc.dialogue.cues:
			var choice := cue.begins_with("n")
			for ambition: int in StudentData.Ambition.values():
				for race in ContentDB.race_ids():
					var played: Dictionary = await _play(npc, cue, _context(ambition, race))
					var spoken: Array = played.spoken
					assert_array(spoken).override_failure_message("%s/%s" % [npc.id, cue]).is_not_empty()
					assert_int(played.responses).is_equal(3 if choice else 0)
					if choice:
						assert_int(spoken.size()).override_failure_message("%s/%s" % [npc.id, cue]).is_between(2, 4)


func test_every_level_answers_to_each_ambition_and_each_race() -> void:
	for id: StringName in TABLE:
		var npc := ContentDB.npc(id)
		for level in range(1, 4):
			var by_ambition := {}
			var raced := {}
			for cue in DialogueCatalog.cues_of(npc.dialogue, level):
				var said := {}
				for ambition: int in StudentData.Ambition.values():
					var played: Dictionary = await _play(npc, cue, _context(ambition, &"humano", level))
					said[str(played.spoken)] = true
				by_ambition[said.size()] = true
				for race: StringName in RACE_SUFFIXES:
					var played: Dictionary = await _play(npc, cue, _context(ESTUDANTE, race, level))
					for line_id: String in played.spoken:
						if line_id.ends_with(RACE_SUFFIXES[race]):
							raced[race] = true
			var where := "%s, nível %d" % [id, level]
			assert_bool(by_ambition.has(3)).override_failure_message(where).is_true()
			assert_int(raced.size()).override_failure_message(where).is_equal(RACE_SUFFIXES.size())


func test_lines_are_short_and_without_dashes() -> void:
	for npc in ContentDB.npcs():
		for key: String in npc.dialogue.lines:
			var data: Dictionary = npc.dialogue.lines[key]
			if not data.type in [DMConstants.TYPE_DIALOGUE, DMConstants.TYPE_RESPONSE]:
				continue
			var text: String = data.text
			assert_int(text.split(" ", false).size()).override_failure_message(text).is_less_equal(12)
			assert_bool(text.contains("—") or text.contains("–")).override_failure_message(text).is_false()


func test_no_line_is_shared_between_two_conversations() -> void:
	var seen := {}
	for npc in ContentDB.npcs():
		for key: String in npc.dialogue.lines:
			var data: Dictionary = npc.dialogue.lines[key]
			if data.type != DMConstants.TYPE_DIALOGUE and data.type != DMConstants.TYPE_RESPONSE:
				continue
			var text: String = data.text
			assert_bool(seen.has(text)).override_failure_message(text).is_false()
			seen[text] = true


## Cada presente tem de se comprar na loja do mapa do NPC: a do Teo na escola e a
## barraca na vila.
func test_presents_are_sold_by_the_shop_of_the_npc_map() -> void:
	for id: StringName in TABLE:
		var npc := ContentDB.npc(id)
		var stock: RegionMapData = ContentDB.region(npc.map_id) if npc.map_id != NpcData.MAP_SCHOOL else null
		for mission in npc.grade_missions:
			if mission.kind == MissionScript.Kind.PRESENTE and id != &"teo_malaquias":
				assert_int(Shop.price_of(mission.item_id, stock.shop if stock != null else null)) \
						.override_failure_message(String(id)).is_greater(0)


func test_missions_and_rewards_of_each_npc() -> void:
	var kinds := {
		&"aurelio_montclair": [MissionScript.Kind.PEGAR, MissionScript.Kind.TEMPO],
		&"tessalia_ceres": [MissionScript.Kind.PRESENTE, MissionScript.Kind.TEMPO],
		&"marina_lume": [MissionScript.Kind.PRESENTE, MissionScript.Kind.PEGAR],
		&"shaula": [MissionScript.Kind.PEGAR, MissionScript.Kind.TEMPO],
		&"dabih": [MissionScript.Kind.LUTAR, MissionScript.Kind.PRESENTE],
		&"sadal": [MissionScript.Kind.PRESENTE, MissionScript.Kind.PEGAR],
		&"tobias_brisamar": [MissionScript.Kind.PRESENTE, MissionScript.Kind.TEMPO],
		&"agatha_belvedere": [MissionScript.Kind.TEMPO, MissionScript.Kind.PRESENTE],
		&"guto_pedreira": [MissionScript.Kind.PRESENTE, MissionScript.Kind.LUTAR],
		&"icaro_penna": [MissionScript.Kind.PEGAR, MissionScript.Kind.TEMPO],
		&"cassio_valmont": [MissionScript.Kind.LUTAR, MissionScript.Kind.TEMPO],
	}
	for id: StringName in kinds:
		var npc := ContentDB.npc(id)
		assert_int(npc.mission_at(1).kind).is_equal(kinds[id][0])
		assert_int(npc.mission_at(2).kind).is_equal(kinds[id][1])
	var rewards := {
		&"aurelio_montclair": [{&"pocao_de_vigor": 2}, {&"pocao_de_energia": 3}],
		&"marina_lume": [{&"cha_de_ervas": 2}, {&"pocao_de_vigor": 3}],
		&"shaula": [{&"pocao_de_energia": 2}, {&"pocao_pequena": 3}],
		&"dabih": [{&"pocao_de_vigor": 2}, {&"pocao_de_vigor": 3}],
		&"sadal": [{&"pocao_de_energia": 2}, {&"pocao_de_energia": 3}],
		&"tobias_brisamar": [{&"peixe_na_brasa": 2}, {&"pocao_pequena": 3}],
		&"agatha_belvedere": [{&"pocao_de_energia": 2}, {&"pocao_pequena": 3}],
		&"guto_pedreira": [{&"pocao_de_vigor": 2}, {&"pocao_de_vigor": 3}],
		&"icaro_penna": [{&"cha_de_ervas": 2}, {&"pocao_de_energia": 3}],
		&"cassio_valmont": [{&"pocao_de_vigor": 3}, {&"pocao_de_energia": 3}],
	}
	for id: StringName in rewards:
		assert_dict(ContentDB.npc(id).reward_at(2).items).is_equal(rewards[id][0])
		assert_dict(ContentDB.npc(id).reward_at(3).items).is_equal(rewards[id][1])
	assert_str(String(ContentDB.npc(&"tessalia_ceres").reward_at(2).service_id)).is_equal("incubator_loan")
	assert_dict(ContentDB.npc(&"tessalia_ceres").reward_at(3).items).is_equal({&"pocao_pequena": 3})


func test_every_school_point_is_out_of_reach_of_the_others() -> void:
	## Lugares, NPCs e objetos de missão.
	var points := {}
	for id: StringName in SchoolLayout.PLACES:
		points["lugar %s" % id] = SchoolLayout.PLACES[id]
	for npc in ContentDB.npcs():
		if npc.map_id != NpcData.MAP_SCHOOL:
			continue
		points["npc %s" % npc.id] = npc.cell
		for mission in npc.grade_missions:
			if mission.kind == MissionScript.Kind.PEGAR and mission.map_id == NpcData.MAP_SCHOOL:
				points["objeto %s %d" % [npc.id, mission.level]] = mission.cell
	var names := points.keys()
	for i in names.size():
		var cell: Vector2i = points[names[i]]
		assert_bool(cell.x >= 0 and cell.y >= 0 and cell.x < SchoolLayout.GRID_SIZE and cell.y < SchoolLayout.GRID_SIZE).is_true()
		for j in range(i + 1, names.size()):
			var other: Vector2i = points[names[j]]
			assert_float(IsoGrid.to_world(cell.x, cell.y).distance_to(IsoGrid.to_world(other.x, other.y))) \
					.override_failure_message("%s e %s" % [names[i], names[j]]).is_greater(SchoolLayout.MIN_POINT_DISTANCE)


func test_the_eleven_school_npcs_are_on_the_map() -> void:
	assert_int(ContentDB.npcs().filter(func(n: NpcData) -> bool: return n.map_id == NpcData.MAP_SCHOOL).size()).is_equal(11)


func test_each_npc_stands_near_the_place_that_fits() -> void:
	var near := {
		&"aurelio_montclair": &"principal", &"tessalia_ceres": &"incubators",
		&"teo_malaquias": &"shop", &"marina_lume": &"dorm", &"shaula": &"classrooms",
		&"dabih": &"arenas", &"sadal": &"observatory", &"agatha_belvedere": &"courtyard",
		&"guto_pedreira": &"canteen", &"icaro_penna": &"library", &"cassio_valmont": &"stable",
	}
	for id: StringName in near:
		var cell: Vector2i = ContentDB.npc(id).cell
		var place: Vector2i = SchoolLayout.PLACES[near[id]]
		assert_float(IsoGrid.to_world(cell.x, cell.y).distance_to(IsoGrid.to_world(place.x, place.y))) \
				.override_failure_message(String(id)).is_less(260.0)


## As lutas de grau dos colegas (6.7), medidas com seeds fixas: a do Guto um pouco
## mais difícil que o treino do Dabih, a do Cássio um contra um.
func test_the_rival_fights_of_the_classmates() -> void:
	var guto := ContentDB.npc(&"guto_pedreira").mission_at(2)
	assert_str(String(guto.species_id)).is_equal("fera_vermelha")
	assert_int(guto.species_level).is_equal(3)
	assert_int(guto.team_size).is_equal(2)
	var cassio := ContentDB.npc(&"cassio_valmont").mission_at(1)
	assert_str(String(cassio.species_id)).is_equal("lobo_negro_do_mar")
	assert_int(cassio.species_level).is_equal(4)
	assert_int(cassio.team_size).is_equal(1)
