extends RefCounted
## O vocabulário dos roteiros (Story 10.1) e o que o validador reprova: chave de
## texto, personagem, arte ou som que não existe. Só lê dado; entra por preload.
##
## Cada passo é um Dictionary com "do" e os campos dele:
##   enter {who, cell, face?}   exit {who}
##   move {who, cell, seconds?}   face {who, face: "right"|"left"|"front"|"back"}
##   say {who?, text, by?: "ambicao", expression?}   (sem "who" = o caderno narra)
##     expression: uma de EXPRESSIONS; troca a cara do retrato nesta fala
##     (também no choice e no decide).
##   choice {who?, text, options: [{text, tone, reply: [passos]}]}  (3 tons)
##   camera {cell, zoom?, seconds?}   wait {seconds}
##   sound {event}   music {context}   fade {to: 0.0 ou 1.0, seconds?}
##   illustration {art}             ("" tira; assets/art/illustrations/<art>.png)
##   together {steps: [passos]}     (sem say, choice, decide nem request dentro)
##   decide {who?, text, options: [{text, id, reply: [passos]}]}  (Story 10.2:
##     a resposta vale: o id escolhido sai em `decisions`; pular para nela)
##   request {what}                 (pausa: a tela de quem abriu faz a sua parte)
##
## Qualquer passo aceita "when": nomes de FLAGS separados por espaço, "!" nega;
## ele só toca se todos valerem no começo da cena.
##
## Com "by": "ambicao" o texto é a chave mais _0, _1 ou _2 (StudentData.Ambition).

const ArtLibrary := preload("res://common/art_library.gd")
const Catalog := preload("res://common/sound_catalog.gd")

## O aluno do jogador; nunca fala (protagonista sem voz).
const STUDENT := &"aluno"
const ILLUSTRATIONS_DIR := "res://assets/art/illustrations/"
## O que as telas de quem abre uma cena sabem fazer.
const REQUESTS: Array[StringName] = [&"egg_choice"]
const FACES: Array[String] = ["right", "left", "front", "back"]
## As caras que o retrato sabe fazer (NpcPortrait.EXPRESSIONS).
const EXPRESSIONS: Array[StringName] = [&"serio", &"triste", &"bravo", &"medo"]
const TONES: Array[String] = ["negativa", "neutra", "positiva"]
## Situações que quem abre a cena pode informar (contexto "flags").
const FLAGS: Array[StringName] = [&"tem_mapa", &"ja_saiu", &"agatha_nova", &"agatha_ouvida",
		&"agatha_ativa", &"agatha_pronta",
		&"conhece_tobias", &"provacao_perdida", &"provacao_vencida", &"provacao_maestria", &"ovo_proprio", &"ovo_agatha",
		&"confronto_repetido"]
## Passos que param a cena à espera do jogador.
const BLOCKING: Array[String] = ["say", "choice", "decide", "request"]


static func illustration_path(art: StringName) -> String:
	return ILLUSTRATIONS_DIR + String(art) + ".png"


## Os passos que valem com `flags`, também dentro de together e das respostas.
static func filtered(steps: Array, flags: Array) -> Array:
	var out: Array = []
	for step: Dictionary in steps:
		var holds := true
		for wanted: String in str(step.get("when", "")).split(" ", false):
			holds = holds and flags.has(StringName(wanted.trim_prefix("!"))) != wanted.begins_with("!")
		if not holds:
			continue
		var copy := step.duplicate()
		if copy.has("steps"):
			copy["steps"] = filtered(copy["steps"], flags)
		if copy.has("options"):
			var options: Array = []
			for option: Dictionary in copy["options"]:
				var chosen := option.duplicate()
				chosen["reply"] = filtered(chosen.get("reply", []), flags)
				options.append(chosen)
			copy["options"] = options
		out.append(copy)
	return out


## `characters` são os ids que existem além do aluno (NPCs e personagens de
## cena); `has_text` diz se a chave está no ui.csv: func(key: String) -> bool.
static func errors(data: CutsceneData, characters: Array, has_text: Callable) -> PackedStringArray:
	var out := PackedStringArray()
	var where := "cena '%s'" % data.id
	if data.steps.is_empty():
		out.append("%s: sem passos" % where)
	if ArtLibrary.tile(data.ground) == null:
		out.append("%s: chao '%s' sem arte" % [where, data.ground])
	for patch: Dictionary in data.patches:
		if ArtLibrary.tile(str(patch.get("tile", ""))) == null:
			out.append("%s: chao '%s' sem arte" % [where, patch.get("tile", "")])
	for prop: Dictionary in data.props:
		if ArtLibrary.prop(StringName(str(prop.get("prop", "")))) == null:
			out.append("%s: objeto '%s' sem arte" % [where, prop.get("prop", "")])
	if data.music != &"" and data.music != &"silencio" and not Catalog.MUSIC.has(data.music):
		out.append("%s: musica '%s' nao existe" % [where, data.music])
	for who: StringName in data.cast:
		if who != STUDENT and not characters.has(who):
			out.append("%s: personagem '%s' nao existe" % [where, who])
		## Criatura em cena (Story 10.3) usa a folha da espécie.
		elif who != STUDENT and ArtLibrary.npc(who) == null and ArtLibrary.creature(who) == null:
			out.append("%s: personagem '%s' sem arte" % [where, who])
	var present := {}
	out.append_array(_steps_errors(where, data, data.steps, present, false, has_text))
	return out


static func _steps_errors(where: String, data: CutsceneData, steps: Array, present: Dictionary, inside_together: bool, has_text: Callable) -> PackedStringArray:
	var out := PackedStringArray()
	for i in steps.size():
		var step: Dictionary = steps[i]
		var op := str(step.get("do", ""))
		var at := "%s, passo %d (%s)" % [where, i + 1, op]
		if inside_together and (BLOCKING.has(op) or op == "together"):
			out.append("%s: nao pode ir dentro de together" % at)
		for wanted: String in str(step.get("when", "")).split(" ", false):
			if not FLAGS.has(StringName(wanted.trim_prefix("!"))):
				out.append("%s: situacao '%s' desconhecida" % [at, wanted])
		if step.has("expression"):
			var face := StringName(str(step["expression"]))
			if not EXPRESSIONS.has(face):
				out.append("%s: expressao '%s' desconhecida" % [at, face])
			elif not ["say", "choice", "decide"].has(op) or str(step.get("who", "")) == "":
				out.append("%s: expressao so em fala de personagem" % at)
		match op:
			"enter", "exit", "move", "face":
				var who := StringName(str(step.get("who", "")))
				if not data.cast.has(who):
					out.append("%s: '%s' fora do elenco" % [at, who])
				elif op == "enter":
					present[who] = true
				elif not present.has(who):
					out.append("%s: '%s' nao entrou em cena" % [at, who])
				if op == "exit":
					present.erase(who)
				if (op == "enter" or op == "move") and not step.get("cell") is Vector2i:
					out.append("%s: sem cell" % at)
				if (op == "face" or step.has("face")) and not FACES.has(str(step.get("face", ""))):
					out.append("%s: face invalida" % at)
			"say":
				out.append_array(_speech_errors(at, data, step, has_text))
			"choice":
				out.append_array(_speech_errors(at, data, step, has_text))
				var tones: Array = []
				for option: Dictionary in step.get("options", []):
					tones.append(str(option.get("tone", "")))
					out.append_array(_key_errors(at, str(option.get("text", "")), false, has_text))
					out.append_array(_steps_errors(at, data, option.get("reply", []), present.duplicate(), false, has_text))
				tones.sort()
				if tones != TONES:
					out.append("%s: precisa das 3 respostas, uma de cada tom" % at)
			"decide":
				out.append_array(_speech_errors(at, data, step, has_text))
				var ids := {}
				for option: Dictionary in step.get("options", []):
					ids[str(option.get("id", ""))] = true
					out.append_array(_key_errors(at, str(option.get("text", "")), false, has_text))
					out.append_array(_steps_errors(at, data, option.get("reply", []), present.duplicate(), false, has_text))
				if ids.size() < 2 or ids.has("") or ids.size() != (step.get("options", []) as Array).size():
					out.append("%s: precisa de 2 ou mais respostas com id diferente" % at)
			"camera":
				if not step.get("cell") is Vector2i:
					out.append("%s: sem cell" % at)
				if not [1, 2].has(int(step.get("zoom", 2))):
					out.append("%s: zoom deve ser 1 ou 2" % at)
			"wait":
				if float(step.get("seconds", 0.0)) <= 0.0:
					out.append("%s: sem seconds" % at)
			"sound":
				if not Catalog.EVENTS.has(StringName(str(step.get("event", "")))):
					out.append("%s: som '%s' nao existe" % [at, step.get("event", "")])
			"music":
				if not Catalog.MUSIC.has(StringName(str(step.get("context", "")))):
					out.append("%s: musica '%s' nao existe" % [at, step.get("context", "")])
			"fade":
				if not [0.0, 1.0].has(float(step.get("to", -1.0))):
					out.append("%s: fade so' vai a 0 ou 1" % at)
			"illustration":
				var art := str(step.get("art", ""))
				if art != "" and not ResourceLoader.exists(illustration_path(StringName(art))):
					out.append("%s: ilustracao '%s' sem arte" % [at, art])
			"together":
				if not inside_together:
					out.append_array(_steps_errors(at, data, step.get("steps", []), present, true, has_text))
			"document":
				if str(step.get("id", "")) == "":
					out.append("%s: sem id" % at)
			"request":
				if not REQUESTS.has(StringName(str(step.get("what", "")))):
					out.append("%s: pedido '%s' desconhecido" % [at, step.get("what", "")])
			_:
				out.append("%s: passo desconhecido" % at)
	return out


static func _speech_errors(at: String, data: CutsceneData, step: Dictionary, has_text: Callable) -> PackedStringArray:
	var out := PackedStringArray()
	var who := StringName(str(step.get("who", "")))
	if who == STUDENT:
		out.append("%s: o aluno nao fala" % at)
	elif who != &"" and not data.cast.has(who):
		out.append("%s: '%s' fora do elenco" % [at, who])
	var by := str(step.get("by", ""))
	if by != "" and by != "ambicao":
		out.append("%s: variante '%s' desconhecida" % [at, by])
	out.append_array(_key_errors(at, str(step.get("text", "")), by == "ambicao", has_text))
	return out


static func _key_errors(at: String, key: String, by_ambition: bool, has_text: Callable) -> PackedStringArray:
	var out := PackedStringArray()
	var keys: Array[String] = []
	if by_ambition:
		for i in StudentData.Ambition.size():
			keys.append("%s_%d" % [key, i])
	else:
		keys.append(key)
	for each in keys:
		if each == "" or not has_text.call(each):
			out.append("%s: chave de texto '%s' nao existe" % [at, each])
	return out
