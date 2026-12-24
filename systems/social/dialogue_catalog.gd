class_name DialogueCatalog
extends RefCounted
## As conversas dos NPCs (Story 6.1): acha os cues de um nível, faz o rodízio e
## confere o arquivo. Só funções static; o formato de uma conversa é:
##
##     ~ n<nível>_<k>
##     uma ou mais falas (podem estar em if/elif/else)
##     três respostas, marcadas [#negativa], [#neutra] e [#positiva]
##         a reação de cada uma, recuada
##     => END
##
## Toda fala e resposta tem [ID:<NPC>_N<nível>_<k>_...], único no projeto.
##
## E todo NPC tem o papo (Story 6.2), a conversa que não vale pontos:
##
##     ~ papo
##     uma a três falas, sem respostas (podem estar em if/elif/else)
##     => END
##
## com [ID:<NPC>_PAPO_...].
##
## Quem tem missão de grau (Story 6.3) tem, por nível de partida, o pedido, a
## espera e o feito, com o formato do papo e até 4 falas:
##
##     ~ g<nível>_pedido   (idem _espera e _feito)
##     uma a quatro falas, sem respostas
##     => END
##
## com [ID:<NPC>_G<nível>_...].

## Quem tem a amizade trancada (Story 6.7) provoca em rodízio, no formato do papo:
##
##     ~ fechado_<k>
##     uma a três falas, sem respostas
##     => END
##
## com [ID:<NPC>_FECHADO_<k>_...].

## Tom das respostas (tags), cada um uma vez por conversa.
const TONES: Array[String] = ["negativa", "neutra", "positiva"]
const CUE_PATTERN := "^n([1-9][0-9]*)_([1-9][0-9]*)$"
const PAPO_CUE := "papo"
const PAPO_MAX_LINES := 3
const CLOSED_CUE_PATTERN := "^fechado_([1-9][0-9]*)$"
const MISSION_CUE_PATTERN := "^g([1-9][0-9]*)_(pedido|espera|feito)$"
const MISSION_STAGES: Array[String] = ["pedido", "espera", "feito"]
const MISSION_MAX_LINES := 4

const _END := [DMConstants.ID_END, DMConstants.ID_END_CONVERSATION, DMConstants.ID_NULL, ""]


## Cues do nível, na ordem do número (n1_2 antes de n1_10).
static func cues_of(dialogue: DialogueResource, level: int) -> PackedStringArray:
	var result := PackedStringArray()
	if dialogue == null:
		return result
	var pattern := RegEx.create_from_string(CUE_PATTERN)
	var numbers: Array[int] = []
	for cue: String in dialogue.cues:
		var found := pattern.search(cue)
		if found != null and found.get_string(1).to_int() == level:
			numbers.append(found.get_string(2).to_int())
	numbers.sort()
	for number in numbers:
		result.append("n%d_%d" % [level, number])
	return result


## A conversa da vez: a `turn`-ésima do nível, em rodízio. Quem guarda a posição
## é o Friendship, que só a anda quando o aluno responde. Nível sem conversa usa
## a do nível anterior. "" = não há conversa nenhuma.
static func cue_at(npc: NpcData, level: int, turn: int) -> String:
	for current in range(level, 0, -1):
		var cues := cues_of(npc.dialogue, current)
		if not cues.is_empty():
			return cues[posmod(turn, cues.size())]
	return ""


## As falas de quem está com a amizade trancada, na ordem do número.
static func closed_cues(dialogue: DialogueResource) -> PackedStringArray:
	var result := PackedStringArray()
	if dialogue == null:
		return result
	var pattern := RegEx.create_from_string(CLOSED_CUE_PATTERN)
	for cue: String in dialogue.cues:
		if pattern.search(cue) != null:
			result.append(cue)
	result.sort()
	return result


## O cue de uma etapa da missão de grau que sai de `level`.
static func mission_cue(level: int, stage: String) -> String:
	return "g%d_%s" % [level, stage]


## Os níveis de missão que um diálogo escreve (pelos cues g<nível>_...).
static func mission_levels(dialogue: DialogueResource) -> Array[int]:
	var levels: Array[int] = []
	var pattern := RegEx.create_from_string(MISSION_CUE_PATTERN)
	for cue: String in dialogue.cues:
		var found := pattern.search(cue)
		if found != null and not levels.has(found.get_string(1).to_int()):
			levels.append(found.get_string(1).to_int())
	levels.sort()
	return levels


## Começo obrigatório dos ids de uma conversa.
static func id_prefix(npc_id: StringName, cue: String) -> String:
	return "%s_%s_" % [String(npc_id).to_upper(), cue.to_upper()]


## Ids de tradução das falas e respostas de um arquivo compilado.
static func static_ids(lines: Dictionary) -> PackedStringArray:
	var ids := PackedStringArray()
	for key: String in lines:
		var data: Dictionary = lines[key]
		if data.type in [DMConstants.TYPE_DIALOGUE, DMConstants.TYPE_RESPONSE]:
			var id: String = data.get(&"static_id", "")
			if not id.is_empty():
				ids.append(id)
	return ids


## Texto original (pt-BR) da fala de id `static_id`; "" se o arquivo não a tem.
static func source_text(dialogue: DialogueResource, static_id: String) -> String:
	if dialogue == null or static_id.is_empty():
		return ""
	for key: String in dialogue.lines:
		if dialogue.lines[key].get(&"static_id", "") == static_id:
			return dialogue.lines[key].get(&"text", "")
	return ""


## Erros de um .dialogue dado como texto (erros de compilação e de formato).
## `path` só serve ao compilador, para não acusar o arquivo de repetir os
## próprios ids.
static func validate_text(npc_id: StringName, text: String, path: String = "") -> PackedStringArray:
	var result := DMCompiler.compile_string(text, path)
	var errors := PackedStringArray()
	for error in result.errors:
		errors.append("dialogo de '%s', linha %d: %s" % [npc_id, error.line_number + 1, DMConstants.get_error_message(error.error)])
	if errors.is_empty():
		errors.append_array(validate_lines(npc_id, result.cues, result.lines))
	return errors


## Erros do diálogo de um NPC: pela fonte quando ela existe (um erro de
## compilação não chega ao recurso importado); no jogo exportado, pelo recurso.
static func validate_dialogue(npc_id: StringName, dialogue: DialogueResource) -> PackedStringArray:
	var path := dialogue.resource_path
	if path.ends_with(".dialogue") and FileAccess.file_exists(path):
		return validate_text(npc_id, FileAccess.get_file_as_string(path), path)
	return validate_lines(npc_id, dialogue.cues, dialogue.lines)


## Formato das conversas num diálogo compilado.
static func validate_lines(npc_id: StringName, cues: Dictionary, lines: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var seen := {}
	for key: String in lines:
		var data: Dictionary = lines[key]
		var number := key.to_int() + 1
		match data.type:
			DMConstants.TYPE_DIALOGUE, DMConstants.TYPE_RESPONSE:
				var id: String = data.get(&"static_id", "")
				if id.is_empty():
					errors.append("dialogo de '%s', linha %d: fala sem id" % [npc_id, number])
				elif seen.has(id):
					errors.append("dialogo de '%s': id de fala repetido '%s'" % [npc_id, id])
				seen[id] = true
				errors.append_array(_text_errors(npc_id, number, data))
			DMConstants.TYPE_MUTATION:
				errors.append("dialogo de '%s', linha %d: o dialogo nao pode mudar o jogo (do/set)" % [npc_id, number])
			DMConstants.TYPE_CONDITION:
				errors.append_array(_expression_errors(npc_id, number, data.get(&"condition", {}).get(&"expression", [])))
			DMConstants.TYPE_CUE, DMConstants.TYPE_GOTO, DMConstants.TYPE_UNKNOWN, DMConstants.TYPE_COMMENT:
				pass
			_:
				errors.append("dialogo de '%s', linha %d: construcao nao permitida (%s)" % [npc_id, number, data.type])
		if data.has(&"siblings") and data.type != DMConstants.TYPE_RESPONSE and not data.siblings.is_empty():
			errors.append("dialogo de '%s', linha %d: fala sorteada nao permitida" % [npc_id, number])
	var pattern := RegEx.create_from_string(CUE_PATTERN)
	var mission_pattern := RegEx.create_from_string(MISSION_CUE_PATTERN)
	var closed_pattern := RegEx.create_from_string(CLOSED_CUE_PATTERN)
	var first_level := false
	for cue: String in cues:
		if cue == PAPO_CUE:
			errors.append_array(_speech_errors(npc_id, PAPO_CUE, id_prefix(npc_id, PAPO_CUE), PAPO_MAX_LINES, cues[cue], lines))
			continue
		if closed_pattern.search(cue) != null:
			errors.append_array(_speech_errors(npc_id, cue, id_prefix(npc_id, cue), PAPO_MAX_LINES, cues[cue], lines))
			continue
		var mission := mission_pattern.search(cue)
		if mission != null:
			## Os ids levam o nível, não a etapa: <NPC>_G1_...
			var prefix := id_prefix(npc_id, "g" + mission.get_string(1))
			errors.append_array(_speech_errors(npc_id, cue, prefix, MISSION_MAX_LINES, cues[cue], lines))
			continue
		var found := pattern.search(cue)
		if found == null:
			errors.append("dialogo de '%s': cue '%s' fora do padrao n<nivel>_<numero>" % [npc_id, cue])
			continue
		if found.get_string(1) == "1":
			first_level = true
		errors.append_array(_conversation_errors(npc_id, cue, cues[cue], lines))
	if not first_level:
		errors.append("dialogo de '%s' sem conversa no nivel 1" % npc_id)
	if not cues.has(PAPO_CUE):
		errors.append("dialogo de '%s' sem o papo (~ %s)" % [npc_id, PAPO_CUE])
	return errors


static func _text_errors(npc_id: StringName, number: int, data: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var text: String = data.get(&"text", "")
	for command: String in ["[do", "[set ", "[$", "[if "]:
		if text.contains(command):
			errors.append("dialogo de '%s', linha %d: comando '%s' dentro da fala" % [npc_id, number, command])
	for replacement: Dictionary in data.get(&"text_replacements", []):
		errors.append_array(_expression_errors(npc_id, number, replacement.get(&"expression", [])))
	return errors


## Só as variáveis do DialogueContext, e nenhuma chamada de função.
static func _expression_errors(npc_id: StringName, number: int, tokens: Array) -> PackedStringArray:
	var errors := PackedStringArray()
	for token: Dictionary in tokens:
		var type: String = token.get(&"type", "")
		if type == "variable" and not DialogueContext.VARIABLES.has(str(token.get(&"value", ""))):
			errors.append("dialogo de '%s', linha %d: variavel desconhecida '%s'" % [npc_id, number, token.get(&"value", "")])
		elif type == "function":
			errors.append("dialogo de '%s', linha %d: chamada de funcao nao permitida" % [npc_id, number])
	return errors


## Percorre todos os caminhos de um cue: fala(s), uma única escolha de 3
## respostas com os 3 tons, uma reação em cada e fim.
static func _conversation_errors(npc_id: StringName, cue: String, start: String, lines: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var prefix := id_prefix(npc_id, cue)
	var groups := {}  ## primeira resposta -> ids do grupo
	var visited := {}
	## Cada passo: [linha, já escolheu, já houve fala desde o começo ou a escolha].
	var stack: Array = [[start, false, false]]
	var problems := {}
	while not stack.is_empty():
		var step: Array = stack.pop_back()
		if visited.has(step):
			continue
		visited[step] = true
		var key: String = step[0]
		var chosen: bool = step[1]
		var spoke: bool = step[2]
		if key in _END:
			if not chosen:
				problems["caminho sem escolha"] = true
			elif not spoke:
				problems["resposta sem reacao"] = true
			continue
		if not lines.has(key):
			problems["desvio para fora do arquivo"] = true
			continue
		var data: Dictionary = lines[key]
		match data.type:
			DMConstants.TYPE_DIALOGUE:
				var id: String = data.get(&"static_id", "")
				if not id.is_empty() and not id.begins_with(prefix):
					problems["id '%s' fora do padrao %s..." % [id, prefix]] = true
				stack.append([data.next_id, chosen, true])
			DMConstants.TYPE_CONDITION:
				for next: String in _condition_targets(data):
					stack.append([next, chosen, spoke])
			DMConstants.TYPE_RESPONSE:
				if chosen:
					problems["mais de uma escolha"] = true
					continue
				if not spoke:
					problems["escolha sem nenhuma fala antes"] = true
				var group: Array = data.get(&"responses", [key])
				groups[key] = group
				for response_id: String in group:
					var response: Dictionary = lines[response_id]
					var id: String = response.get(&"static_id", "")
					if not id.is_empty() and not id.begins_with(prefix):
						problems["id '%s' fora do padrao %s..." % [id, prefix]] = true
					if response.has(&"condition") and not response.get(&"condition", {}).is_empty():
						problems["resposta com condicao"] = true
					stack.append([response.next_id, true, false])
			_:
				stack.append([data.get(&"next_id", ""), chosen, spoke])
	if groups.size() > 1:
		problems["os caminhos nao convergem numa escolha so"] = true
	for group: Array in groups.values():
		var tones: Array[String] = []
		for response_id: String in group:
			for tag: String in lines[response_id].get(&"tags", []):
				tones.append(tag)
		tones.sort()
		if group.size() != TONES.size() or tones != TONES:
			problems["sem as 3 respostas (negativa, neutra e positiva, uma de cada)"] = true
	for problem: String in problems:
		errors.append("dialogo de '%s', conversa '%s': %s" % [npc_id, cue, problem])
	return errors


## Para onde uma linha de condição pode ir: o corpo e o próximo ramo (ou, sem
## `else`, o que vem depois do bloco).
static func _condition_targets(data: Dictionary) -> Array[String]:
	var targets: Array[String] = [data.next_id]
	var other: String = data.get(&"next_sibling_id", "")
	if not other.is_empty():
		targets.append(other)
	elif not data.get(&"condition", {}).is_empty():
		targets.append(data.next_id_after)
	return targets


## Percorre todos os caminhos de um cue só de falas (papo e missão): de 1 a
## `max_lines` falas, sem respostas, e fim.
static func _speech_errors(npc_id: StringName, label: String, prefix: String, max_lines: int, start: String, lines: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var visited := {}
	## Cada passo: [linha, falas até aqui].
	var stack: Array = [[start, 0]]
	var problems := {}
	while not stack.is_empty():
		var step: Array = stack.pop_back()
		if visited.has(step):
			continue
		visited[step] = true
		var key: String = step[0]
		var count: int = step[1]
		if key in _END:
			if count == 0:
				problems["caminho sem fala"] = true
			continue
		if not lines.has(key):
			problems["desvio para fora do arquivo"] = true
			continue
		var data: Dictionary = lines[key]
		match data.type:
			DMConstants.TYPE_DIALOGUE:
				var id: String = data.get(&"static_id", "")
				if not id.is_empty() and not id.begins_with(prefix):
					problems["id '%s' fora do padrao %s..." % [id, prefix]] = true
				if count >= max_lines:
					problems["mais de %d falas" % max_lines] = true
					continue
				stack.append([data.next_id, count + 1])
			DMConstants.TYPE_CONDITION:
				for next: String in _condition_targets(data):
					stack.append([next, count])
			DMConstants.TYPE_RESPONSE:
				problems["nao pode ter respostas"] = true
			_:
				stack.append([data.get(&"next_id", ""), count])
	for problem: String in problems:
		errors.append("dialogo de '%s', %s: %s" % [npc_id, label, problem])
	return errors
