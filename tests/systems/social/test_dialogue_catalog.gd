extends GdUnitTestSuite
## Conversas dos NPCs (Story 6.1): cues, rodízio, o validador (casos ruins) e as
## variantes do Teo, que mudam a fala e convergem sempre.

const TEO := &"teo_malaquias"
## Uma conversa certa do NPC fictício "zed"; os casos ruins mudam um pedaço dela.
const GOOD := """~ n1_1
Zed: Oi. [ID:ZED_N1_1_A]
- Sim [#positiva] [ID:ZED_N1_1_R1]
	Zed: Boa. [ID:ZED_N1_1_R1_A]
- Tanto faz [#neutra] [ID:ZED_N1_1_R2]
	Zed: Hum. [ID:ZED_N1_1_R2_A]
- Não [#negativa] [ID:ZED_N1_1_R3]
	Zed: Poxa. [ID:ZED_N1_1_R3_A]
=> END
"""

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _errors(text: String) -> String:
	return "\n".join(DialogueCatalog.validate_text(&"zed", text, "res://tests/zed.dialogue"))


func _expect(from: String, to: String, message: String) -> void:
	assert_str(GOOD).contains(from)
	assert_str(_errors(GOOD.replace(from, to))).contains(message)


func _npc() -> NpcData:
	return ContentDB.npc(TEO).duplicate()


func _npc_errors(npc: NpcData) -> String:
	return "\n".join(ContentDB.validate_npc("teo_malaquias", npc))


func test_teo_is_registered_and_valid() -> void:
	assert_bool(ContentDB.has_npc(TEO)).is_true()
	assert_array(Array(ContentDB.validate_npcs(ContentDB.NPCS_DIR))).is_empty()
	var npc := ContentDB.npc(TEO)
	assert_str(TranslationServer.translate(npc.name_key)).is_equal("Teo Malaquias")
	assert_str(String(npc.race_id)).is_equal("amaldicoado")
	assert_array(npc.race_affinities).contains_exactly([&"amaldicoado"])
	assert_array(npc.ambition_affinities).contains_exactly([StudentData.Ambition.ESTUDANTE_COMUM])
	assert_array(npc.race_aversions).is_empty()
	assert_array(npc.ambition_aversions).is_empty()


func test_good_text_has_no_errors() -> void:
	assert_str(_errors(GOOD)).is_empty()


func test_compile_error_is_flagged() -> void:
	_expect("=> END", "=> nao_existe", "dialogo de 'zed', linha")


func test_missing_level_one_is_flagged() -> void:
	assert_str(_errors(GOOD.replace("n1_1", "n2_1").replace("_N1_1_", "_N2_1_"))).contains("sem conversa no nivel 1")


func test_cue_out_of_pattern_is_flagged() -> void:
	_expect("~ n1_1", "~ ola", "cue 'ola' fora do padrao")


func test_line_and_response_without_id_are_flagged() -> void:
	_expect("Oi. [ID:ZED_N1_1_A]", "Oi.", "fala sem id")
	_expect("Sim [#positiva] [ID:ZED_N1_1_R1]", "Sim [#positiva]", "fala sem id")


func test_repeated_id_is_flagged() -> void:
	_expect("ZED_N1_1_R2_A", "ZED_N1_1_R1_A", "dialogo de 'zed', linha")


func test_id_out_of_pattern_is_flagged() -> void:
	_expect("ZED_N1_1_A]", "ZED_N1_2_A]", "fora do padrao ZED_N1_1_")


func test_missing_or_repeated_tone_is_flagged() -> void:
	_expect("- Não [#negativa] [ID:ZED_N1_1_R3]\n\tZed: Poxa. [ID:ZED_N1_1_R3_A]\n", "", "sem as 3 respostas")
	_expect("[#negativa]", "[#neutra]", "sem as 3 respostas")


func test_response_without_reaction_is_flagged() -> void:
	_expect("\tZed: Boa. [ID:ZED_N1_1_R1_A]\n", "", "resposta sem reacao")


func test_conversation_without_choice_is_flagged() -> void:
	assert_str(_errors("~ n1_1\nZed: Oi. [ID:ZED_N1_1_A]\n=> END\n")).contains("caminho sem escolha")


func test_second_choice_is_flagged() -> void:
	_expect("\tZed: Boa. [ID:ZED_N1_1_R1_A]\n", "\tZed: Boa. [ID:ZED_N1_1_R1_A]\n\t- De novo [#neutra] [ID:ZED_N1_1_R4]\n\t\tZed: É. [ID:ZED_N1_1_R4_A]\n", "mais de uma escolha")


func test_diverging_choices_are_flagged() -> void:
	var branch := "\t- Sim%s [#%s] [ID:ZED_N1_1_%s]\n\t\tZed: Ok. [ID:ZED_N1_1_%s_A]\n"
	var text := "~ n1_1\nZed: Oi. [ID:ZED_N1_1_A]\nif ambicao == \"militar\"\n"
	for tone: String in ["positiva", "neutra", "negativa"]:
		text += branch % ["a", tone, "M_" + tone, "M_" + tone]
	text += "else\n"
	for tone: String in ["positiva", "neutra", "negativa"]:
		text += branch % ["b", tone, "E_" + tone, "E_" + tone]
	assert_str(_errors(text + "=> END\n")).contains("nao convergem")


func test_dialogue_cannot_change_the_game() -> void:
	_expect("~ n1_1\n", "~ n1_1\ndo GameState.set_at_school(false)\n", "nao pode mudar o jogo")
	_expect("Zed: Oi.", "Zed: Oi [do foo()].", "comando '[do'")
	_expect("Zed: Oi.", "Zed: Oi {{foo()}}.", "chamada de funcao")


func test_unknown_variable_is_flagged() -> void:
	_expect("Zed: Oi.", "Zed: Oi {{moedas}}.", "variavel desconhecida 'moedas'")
	_expect("~ n1_1\n", "~ n1_1\nif amizade == 1\n\tZed: Ei. [ID:ZED_N1_1_X]\n", "variavel desconhecida 'amizade'")


func test_npc_fields_are_checked() -> void:
	var npc := _npc()
	npc.name_key = " "
	npc.race_id = &"dragao"
	npc.map_id = &""
	npc.dialogue = null
	var errors := _npc_errors(npc)
	assert_str(errors).contains("sem name_key")
	assert_str(errors).contains("com raca 'dragao', que nao existe")
	assert_str(errors).contains("sem mapa")
	assert_str(errors).contains("sem dialogo")


func test_npc_attitudes_are_checked() -> void:
	var npc := _npc()
	npc.race_affinities = [&"orc", &"orc", &"gigante"]
	npc.race_aversions = [&"orc"]
	npc.ambition_affinities = [StudentData.Ambition.MILITAR]
	npc.ambition_aversions = [StudentData.Ambition.MILITAR]
	var errors := _npc_errors(npc)
	assert_str(errors).contains("sobre a raca 'gigante', que nao existe")
	assert_str(errors).contains("raca repetida: orc")
	assert_str(errors).contains("raca em afinidade e aversao ao mesmo tempo: orc")
	assert_str(errors).contains("ambicao em afinidade e aversao")


func test_repeated_ids_between_npcs_are_flagged() -> void:
	var errors := "\n".join(ContentDB.validate_npcs("res://tests/fixtures/content/npcs_dup/"))
	assert_str(errors).contains("id de fala 'TEO_MALAQUIAS_N1_1_B' repetido nos NPCs 'gemeo_a' e 'gemeo_b'")


func test_cues_in_number_order_and_rotation() -> void:
	var dialogue := DialogueResource.new()
	dialogue.cues = {"n1_10": "1", "n1_2": "2", "n2_1": "3", "n1_1": "4"}
	assert_array(Array(DialogueCatalog.cues_of(dialogue, 1))).contains_exactly(["n1_1", "n1_2", "n1_10"])
	assert_array(Array(DialogueCatalog.cues_of(dialogue, 3))).is_empty()
	var npc := ContentDB.npc(TEO)
	var memory := {}
	var seen: Array = []
	for i in 4:
		seen.append(DialogueCatalog.next_cue(npc, 1, memory))
	assert_array(seen).contains_exactly(["n1_1", "n1_2", "n1_3", "n1_1"])
	assert_str(DialogueCatalog.next_cue(npc, 5, memory)).is_empty()


func _student(ambition: StudentData.Ambition, race: StringName) -> PlayerData:
	var data := PlayerData.new()
	data.student = StudentData.new()
	data.student.ambition = ambition
	data.student.race_id = race
	data.student.student_name = "Lia"
	return data


## Toda a conversa: {spoken: ids antes da escolha, tones: tom -> ids da reação, texts}.
func _play(cue: String, data: PlayerData) -> Dictionary:
	var dialogue := ContentDB.npc(TEO).dialogue
	var context := DialogueContext.from_player(data)
	var result := {"spoken": [], "tones": {}, "responses": [], "texts": []}
	var key := cue
	var line: DialogueLine
	while true:
		line = await dialogue.get_next_dialogue_line(key, [context])
		assert_object(line).is_not_null()
		result.spoken.append(line.static_id)
		result.texts.append(line.text)
		if not line.responses.is_empty():
			break
		key = line.next_id
	for response: DialogueResponse in line.responses:
		result.responses.append(response.static_id)
		result.texts.append(response.text)
		var reaction: Array = []
		var next: String = response.next_id
		while not next.is_empty():
			var said: DialogueLine = await dialogue.get_next_dialogue_line(next, [context])
			if said == null:
				break
			reaction.append(said.static_id)
			result.texts.append(said.text)
			next = said.next_id
		result.tones[response.tags[0]] = reaction
	return result


func test_variants_change_only_speech_and_converge() -> void:
	var by_ambition := {}
	var by_race := {}
	for cue in DialogueCatalog.cues_of(ContentDB.npc(TEO).dialogue, 1):
		var first: Dictionary = {}
		for ambition: int in StudentData.Ambition.values():
			for race in ContentDB.race_ids():
				var data := _student(ambition, race)
				var played: Dictionary = await _play(cue, data)
				if first.is_empty():
					first = played
				## Mesma escolha, mesmos tons, mesmas reações e mesmo tamanho.
				assert_array(played.responses).is_equal(first.responses)
				assert_dict(played.tones).is_equal(first.tones)
				assert_int(played.spoken.size()).is_equal(first.spoken.size())
				by_ambition.get_or_add(cue + str(race), {})[str(played.spoken)] = true
				by_race.get_or_add(cue + str(ambition), {})[str(played.spoken)] = true
				## O diálogo não muda o aluno.
				assert_int(data.student.ambition).is_equal(ambition)
				assert_str(String(data.student.race_id)).is_equal(String(race))
	assert_bool(by_ambition.values().any(func(v: Dictionary) -> bool: return v.size() == 3)).is_true()
	assert_bool(by_race.values().any(func(v: Dictionary) -> bool: return v.size() >= 4)).is_true()


func test_context_reads_the_student_and_is_read_only() -> void:
	var context := DialogueContext.from_player(_student(StudentData.Ambition.MILITAR, &"fada"))
	assert_str(context.ambicao).is_equal("militar")
	assert_str(context.raca).is_equal("fada")
	assert_str(context.nome).is_equal("Lia")
	assert_int(context.nivel).is_equal(1)
	context.ambicao = "domador"
	context.raca = "orc"
	assert_str(context.ambicao).is_equal("militar")
	assert_str(context.raca).is_equal("fada")
	assert_str(context.fill("Oi {{nome}} ({{raca}})")).is_equal("Oi Lia (fada)")


func test_context_without_student_is_neutral() -> void:
	for data: PlayerData in [null, PlayerData.new()]:
		var context := DialogueContext.from_player(data)
		assert_str(context.ambicao).is_empty()
		assert_str(context.raca).is_empty()
		assert_str(context.nome).is_equal("colega")
	var line: DialogueLine = await ContentDB.npc(TEO).dialogue.get_next_dialogue_line("n1_1", [DialogueContext.from_player(null)])
	assert_str(line.static_id).is_equal("TEO_MALAQUIAS_N1_1_A_EST")
	assert_str(line.text).contains("colega")


func test_teo_lines_are_short_and_without_dashes() -> void:
	var lines: Dictionary = ContentDB.npc(TEO).dialogue.lines
	for key: String in lines:
		var data: Dictionary = lines[key]
		if not data.type in [DMConstants.TYPE_DIALOGUE, DMConstants.TYPE_RESPONSE]:
			continue
		var text: String = data.text
		assert_int(text.split(" ", false).size()).override_failure_message(text).is_less_equal(12)
		assert_bool(text.contains("—") or text.contains("–")).override_failure_message(text).is_false()
