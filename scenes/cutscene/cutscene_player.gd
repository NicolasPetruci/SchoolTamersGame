extends CanvasLayer
## O executor de cenas (Story 10.1, FR64): toca os passos de um CutsceneData num
## palco próprio, por cima do que estiver na tela. Os passos vão em sequência e,
## dentro de "together", em paralelo. Segurar cancelar (ou o botão) pula;
## cutscene_fast acelera. Ao terminar, pular ou ser cancelada, devolve foco,
## música e controle: não mexe no mapa, na câmera, na luz nem no jogador.
##
## A cena NÃO aplica efeito no jogo (só entrega o papel do passo "document"): quem a abre ouve `finished` (ver ou
## pular dão o mesmo) e só então marca o beat ou entrega. `aborted` não marca.
## Entra por preload; `start()` é o atalho.

## Terminou ou foi pulada: aplique os efeitos.
signal finished(skipped: bool)
## Interrompida (luta, "voltar" da tela de quem pediu): nada vale.
signal aborted
## Um passo "request": a cena some e espera o `resume()` de quem a abriu.
signal requested(what: StringName)

const Stage := preload("res://scenes/cutscene/cutscene_stage.gd")
const Actor := preload("res://scenes/cutscene/cutscene_actor.gd")
const Box := preload("res://scenes/cutscene/cutscene_box.gd")
const CutsceneRules := preload("res://resources/story/cutscene_rules.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const AccessState := preload("res://common/access_state.gd")
const LoreDocuments := preload("res://systems/lore/lore_documents.gd")
const HoldButton := preload("res://scenes/ui/hold_button.gd")
const InputGlyph := preload("res://scenes/ui/input_glyph.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")

## Camadas: o palco logo abaixo do diálogo (15), os botões logo acima.
const LAYER := 14
const HUD_LAYER := 16
const GROUPS: Array[StringName] = [&"blocks_player_movement", &"overworld_dialog"]
## Tempos calmos: a cena é para ser lida.
const MOVE_SECONDS_PER_CELL := 0.45
const CAMERA_SECONDS := 1.0
const FADE_SECONDS := 0.8
## Reduzir efeitos: sem passeio de câmera, e o escurecer curto.
const CALM_FADE_SECONDS := 0.2
const CREATURE_SCALE := 2.0
const FAST_FACTOR := 4.0
## Acelerando, cada página fica este tanto do tempo de leitura normal.
const FAST_READ := 0.3
const FAST_READ_MIN := 0.8
## Onde o foco da câmera cai na altura da tela: acima da caixa de diálogo.
const FOCUS_HEIGHT := 0.4
## Teclas que não podem vazar para o que está embaixo da cena.
const SWALLOWED: Array[StringName] = [&"ui_accept", &"interact", &"toggle_bag", &"open_notebook",
		&"debug_day_next", &"debug_period_next", &"debug_give_egg", &"debug_give_adornment"]

## Os ids escolhidos nos passos "decide": quem abriu a cena aplica no fim.
var decisions: Array[StringName] = []
## Os ids dos passos "document", na ordem (Story 10.4).
var documents: Array[StringName] = []
var fast := false:
	set(value):
		fast = value
		if _fast_button != null:
			_fast_button.set_pressed_no_signal(value)
## Os testes desligam e chamam o advance_time, sem esperar de verdade.
var auto_process := true

var _data: CutsceneData
var _context := {}
var _running := false
var _waiting_request := false
## A trilha principal: passos, índice e a tarefa do passo atual ({} = nenhuma).
var _track := {}
var _stage: Stage
var _actors := {}
var _backdrop: ColorRect
var _picture: TextureRect
## Cobre o palco em volta da ilustração nas telas mais largas que 640×360.
var _mat: ColorRect
var _fade: ColorRect
var _box: Box
var _hud: CanvasLayer
var _skip_button: HoldButton
var _fast_button: Button
var _previous_focus: Control
## Câmera do palco: a célula no foco (em pixels do mundo) e a ampliação.
var _focus := Vector2.ZERO
var _zoom := 2.0
var _speaking: Actor


## Cria o executor como filho de `parent` e começa a cena `id` do ContentDB.
## `context`: {"student": StudentData, "criatura": String, "tint": Color,
## "flags": Array (CutsceneRules.FLAGS)}.
## Null se a cena não existe (o jogo segue sem ela).
static func start(parent: Node, id: StringName, context: Dictionary = {}) -> Node:
	if not ContentDB.has_cutscene(id):
		Log.error("story", "Cena '%s' não existe" % id)
		return null
	var player: Node = (load("res://scenes/cutscene/cutscene_player.gd") as GDScript).new()
	parent.add_child(player)
	player.play(ContentDB.cutscene(id), context)
	return player


func _init() -> void:
	name = "Cutscene"
	layer = LAYER


func play(data: CutsceneData, context: Dictionary = {}) -> void:
	assert(not _running and is_inside_tree())
	_data = data
	_context = context
	_previous_focus = get_viewport().gui_get_focus_owner()
	get_viewport().gui_release_focus()
	_running = true
	for group in GROUPS:
		add_to_group(group)
	_build()
	## A vila é visitada em qualquer período: a luz é a de agora.
	if context.has("period"):
		_stage.modulate = Stage.stage_light(context["period"]) * _data.light_tint
	_focus = _cell_position(data.camera_cell)
	_zoom = data.camera_zoom
	_apply_camera()
	if data.music == MusicDirector.SILENCE:
		MusicDirector.hush(self)
	elif data.music != &"":
		MusicDirector.hold(data.music, self)
	_track = {"steps": CutsceneRules.filtered(data.steps, context.get("flags", [])), "index": 0, "task": {}}
	_advance(0.0)


func _process(delta: float) -> void:
	if auto_process:
		advance_time(delta)


## Anda o relógio da cena.
func advance_time(delta: float) -> void:
	if not _running or _waiting_request:
		return
	for actor: Actor in _actors.values():
		actor.advance(delta)
	## O avanço automático da acessibilidade.
	_box.tick(delta)
	var task: Dictionary = _track.get("task", {})
	if fast and task.get("op", "") == "say" and _box.is_waiting_line() and not _box.is_choosing() \
			and _box.read_time() >= maxf(_box.reading_seconds() * FAST_READ, FAST_READ_MIN):
		_box.advance()
		return
	_advance(delta * (FAST_FACTOR if fast else 1.0))


## Pula para o fim (ou para o próximo passo que pede o jogador): o palco fica como
## ficaria vendo tudo, sem som. Os efeitos no jogo são os mesmos.
func skip() -> void:
	if not _running or _waiting_request:
		return
	_skip_button.cancel_hold()
	_box.close()
	_set_speaker(null)
	_track["task"] = {}
	while _track["index"] < _track["steps"].size():
		var step: Dictionary = _track["steps"][_track["index"]]
		## O que o jogador precisa responder não se pula.
		if step["do"] == "request" or step["do"] == "decide":
			_advance(0.0)
			return
		_apply_end(step)
		_track["index"] += 1
	_end(true)


## A tela de quem abriu fez a parte dela. `extra` entra no contexto dos textos.
func resume(extra: Dictionary = {}) -> void:
	if not _running or not _waiting_request:
		return
	_context.merge(extra, true)
	_waiting_request = false
	_show_all(true)
	_track["task"] = {}
	_track["index"] += 1
	_advance(0.0)


## Interrompe sem efeito nenhum.
func cancel() -> void:
	if not _running:
		return
	_restore()
	aborted.emit()
	queue_free()


func is_running() -> bool:
	return _running


func is_waiting() -> bool:
	return _waiting_request


## O passo da vez ("" = acabou).
func current_op() -> String:
	if not _running or _track["index"] >= _track["steps"].size():
		return ""
	return _track["steps"][_track["index"]]["do"]


func box() -> Box:
	return _box


func actor(id: StringName) -> Node2D:
	return _actors.get(id)


func actor_ids() -> Array:
	return _actors.keys()


func stage() -> Node2D:
	return _stage


func picture() -> TextureRect:
	return _picture


func skip_button() -> HoldButton:
	return _skip_button


func fast_button() -> Button:
	return _fast_button


func _input(event: InputEvent) -> void:
	if not _running or _waiting_request:
		return
	if event.is_action(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
			_skip_button.hold(true)
		elif event.is_action_released(&"ui_cancel"):
			_skip_button.hold(false)
	elif event.is_action(&"cutscene_fast"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"cutscene_fast") and not event.is_echo():
			fast = not fast
	elif SWALLOWED.any(func(action: StringName) -> bool: return InputMap.has_action(action) and event.is_action(action)):
		get_viewport().set_input_as_handled()


# --- Passos ---

## Roda a trilha principal até um passo precisar de tempo ou do jogador.
func _advance(delta: float) -> void:
	while _running and not _waiting_request:
		if _track["index"] >= _track["steps"].size():
			_end(false)
			return
		if _track["task"].is_empty():
			_track["task"] = _begin(_track["steps"][_track["index"]])
		if not _update(_track["task"], delta):
			return
		_track["task"] = {}
		_track["index"] += 1
		delta = 0.0


## Começa um passo e devolve a tarefa dele: {op, t, seconds, done...}.
func _begin(step: Dictionary) -> Dictionary:
	var op: String = step["do"]
	var task := {"op": op, "step": step, "t": 0.0, "seconds": 0.0, "done": true}
	match op:
		"say", "choice", "decide":
			task["done"] = false
			var who := StringName(step.get("who", ""))
			var options := PackedStringArray()
			if op != "say":
				for option: Dictionary in step["options"]:
					options.append(_text(option["text"]))
			_set_speaker(_actors.get(who))
			_box.present(ContentDB.cutscene_character(who) if who != &"" else null, _line_of(step), options,
					step.get("highlight", false), StringName(step.get("expression", "")))
		"request":
			_waiting_request = true
			task["done"] = false
			_box.close()
			_set_speaker(null)
			_show_all(false)
			requested.emit(StringName(step["what"]))
		"move":
			var mover: Actor = _actors.get(StringName(step["who"]))
			if mover != null:
				task["from"] = mover.position
				task["to"] = _cell_position(step["cell"])
				var cells: float = mover.position.distance_to(task["to"]) / _cell_position(Vector2i(1, 0)).length()
				task["seconds"] = float(step.get("seconds", cells * MOVE_SECONDS_PER_CELL))
				task["done"] = false
				mover.moving = true
				if not step.has("face") and task["to"].x != task["from"].x:
					mover.face = "right" if task["to"].x > task["from"].x else "left"
		"camera":
			task["from"] = _focus
			task["from_zoom"] = _zoom
			task["seconds"] = 0.0 if AccessState.reduce_effects else float(step.get("seconds", CAMERA_SECONDS))
			task["done"] = false
		"wait":
			task["seconds"] = float(step["seconds"])
			task["done"] = false
		"fade":
			_box.close()
			_set_speaker(null)
			task["from"] = _fade.color.a
			var seconds := float(step.get("seconds", FADE_SECONDS))
			task["seconds"] = minf(seconds, CALM_FADE_SECONDS) if AccessState.reduce_effects else seconds
			task["done"] = false
		"sound":
			Sfx.play(StringName(step["event"]))
		"together":
			task["tracks"] = []
			for sub: Dictionary in step["steps"]:
				task["tracks"].append(_begin(sub))
			task["done"] = false
		_:
			_apply_end(step)
	return task


## Anda a tarefa; true quando o passo acabou.
func _update(task: Dictionary, delta: float) -> bool:
	if task["op"] == "together":
		var all_done := true
		for sub: Dictionary in task["tracks"]:
			if not sub.get("finished", false):
				sub["finished"] = _update(sub, delta)
				all_done = all_done and sub["finished"]
		return all_done
	if task["done"] or task["op"] in CutsceneRules.BLOCKING:
		return task["done"]
	task["t"] += delta
	var weight: float = 1.0 if task["seconds"] <= 0.0 else clampf(task["t"] / task["seconds"], 0.0, 1.0)
	var step: Dictionary = task["step"]
	match task["op"]:
		"move":
			var mover: Actor = _actors.get(StringName(step["who"]))
			mover.position = (task["from"] as Vector2).lerp(task["to"], weight)
		"camera":
			_focus = (task["from"] as Vector2).lerp(_cell_position(step["cell"]), weight)
			_zoom = lerpf(task["from_zoom"], float(step.get("zoom", 2)), weight)
			_apply_camera()
		"fade":
			_fade.color.a = lerpf(task["from"], float(step["to"]), weight)
	if weight < 1.0:
		return false
	_apply_end(step)
	task["done"] = true
	return true


## O estado em que o passo deixa o palco (ver até o fim ou pular).
func _apply_end(step: Dictionary) -> void:
	match step["do"]:
		"enter":
			var who := StringName(step["who"])
			var entering: Actor = _actors.get(who)
			if entering == null:
				entering = _spawn(who)
			entering.position = _cell_position(step["cell"])
			entering.face = str(step.get("face", "right"))
			entering.queue_redraw()
		"exit":
			var leaving: Actor = _actors.get(StringName(step["who"]))
			if leaving != null:
				_actors.erase(leaving.id)
				leaving.get_parent().remove_child(leaving)
				leaving.queue_free()
		"move":
			var mover: Actor = _actors.get(StringName(step["who"]))
			if mover != null:
				var to := _cell_position(step["cell"])
				if not step.has("face") and not is_equal_approx(to.x, mover.position.x):
					mover.face = "right" if to.x > mover.position.x else "left"
				mover.position = to
				mover.moving = false
				mover.face = str(step.get("face", mover.face))
				mover.queue_redraw()
		"face":
			var turning: Actor = _actors.get(StringName(step["who"]))
			if turning != null:
				turning.face = str(step["face"])
				turning.queue_redraw()
		"camera":
			_focus = _cell_position(step["cell"])
			_zoom = float(step.get("zoom", 2))
			_apply_camera()
		"fade":
			_fade.color.a = float(step["to"])
		"illustration":
			_show_illustration(StringName(step.get("art", "")))
		"music":
			MusicDirector.hold(StringName(step["context"]), self)
		"together":
			for sub: Dictionary in step["steps"]:
				_apply_end(sub)
		"document":
			_deliver_document(StringName(step["id"]))


## Entrega um documento (passo "document"; ver ou pular dá no mesmo). É o único
## efeito que a cena aplica: o papel já aparece em quadro. A entrega aceita ser
## chamada de novo (cena interrompida e revista) e não duplica.
func _deliver_document(id: StringName) -> void:
	documents.append(id)
	if id == LoreDocuments.CRUMPLED_NOTE:
		LoreDocuments.deliver_crumpled_note(GameState.player)
	else:
		Log.warn("story", "Documento '%s' sem entrega pela história" % id)


func _on_line_done() -> void:
	var task: Dictionary = _track.get("task", {})
	if task.get("op", "") != "say":
		return
	task["done"] = true
	_advance(0.0)


## Na "choice" a resposta não muda o rumo nem vale pontos; no "decide" ela fica
## anotada. Nos dois entram as falas da reação.
func _on_option_chosen(index: int) -> void:
	var task: Dictionary = _track.get("task", {})
	var op: String = task.get("op", "")
	if op != "choice" and op != "decide":
		return
	var option: Dictionary = task["step"]["options"][index]
	if op == "decide":
		decisions.append(StringName(option["id"]))
	var reply: Array = option.get("reply", [])
	for i in reply.size():
		_track["steps"].insert(_track["index"] + 1 + i, reply[i])
	task["done"] = true
	_advance(0.0)


# --- Textos ---

func _line_of(step: Dictionary) -> String:
	var key: String = step["text"]
	if str(step.get("by", "")) == "ambicao":
		var student: StudentData = _context.get("student")
		key = "%s_%d" % [key, student.ambition if student != null else StudentData.Ambition.ESTUDANTE_COMUM]
	return _text(key)


## A fala traduzida, com {nome}, {raca}, {classe}, {criatura} e {limite}.
func _text(key: String) -> String:
	var student: StudentData = _context.get("student")
	var values := {
		"nome": "", "raca": "", "classe": "",
		"criatura": str(_context.get("criatura", "")),
		"especie": str(_context.get("especie", "")),
		"limite": BalanceConfig.current().warnings_limit,
		"preco_mapa": BalanceConfig.current().shop_prices.get(&"mapa_vila_allegria", 0),
	}
	if student != null:
		values["nome"] = student.student_name
		var race := ContentDB.race(student.race_id) if student.race_id != &"" else null
		var student_class := ContentDB.student_class(student.student_class_id) if student.student_class_id != &"" else null
		values["raca"] = tr(race.name_key) if race != null else ""
		values["classe"] = tr(student_class.name_key) if student_class != null else ""
	return tr(key).format(values)


# --- Palco ---

func _cell_position(cell: Vector2i) -> Vector2:
	return IsoGrid.to_world(cell.x, cell.y)


func _spawn(id: StringName) -> Actor:
	var made := Actor.new()
	made.id = id
	made.name = String(id).to_pascal_case()
	if id == CutsceneRules.STUDENT:
		var student: StudentData = _context.get("student")
		made.idle = ArtLibrary.student(student, ArtLibrary.IDLE)
		made.walk = ArtLibrary.student(student, ArtLibrary.WALK)
	elif ArtLibrary.npc(id) == null and ArtLibrary.creature(id) != null:
		## Criatura em cena (Story 10.3), em tamanho de alfa.
		made.idle = ArtLibrary.creature(id)
		made.scale = Vector2.ONE * CREATURE_SCALE
	else:
		made.idle = ArtLibrary.npc(id)
		var walking := ArtLibrary.npc(id, ArtLibrary.WALK)
		made.walk = walking if walking != made.idle else null
	_stage.actors.add_child(made)
	_actors[id] = made
	return made


func _set_speaker(who: Actor) -> void:
	if is_instance_valid(_speaking):
		_speaking.speaking = false
	_speaking = who
	if who != null:
		who.speaking = true


func _apply_camera() -> void:
	var view := get_viewport().get_visible_rect().size
	_stage.scale = Vector2.ONE * _zoom
	_stage.position = (Vector2(view.x / 2.0, view.y * FOCUS_HEIGHT) - _focus * _zoom).round()


func _show_illustration(art: StringName) -> void:
	_picture.visible = art != &""
	_mat.visible = art != &""
	if art == &"":
		return
	var texture := load(CutsceneRules.illustration_path(art)) as Texture2D
	## A casca vem em magenta: a cor é a da espécie (como a roupa do aluno).
	if _context.has("tint"):
		var image := texture.get_image()
		image.convert(Image.FORMAT_RGBA8)
		preload("res://common/student_art.gd").paint(image, _context["tint"])
		texture = ImageTexture.create_from_image(image)
	_picture.texture = texture
	var size := texture.get_size() * ArtLibrary.SCALE
	_picture.size = size
	_picture.position = ((get_viewport().get_visible_rect().size - size) / 2.0).floor()


func _show_all(shown: bool) -> void:
	visible = shown
	_hud.visible = shown


func _build() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = T.NIGHT_900
	## O chão e o céu do palco usam z negativo: o fundo fica ainda mais atrás.
	_backdrop.z_index = -200
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)
	_stage = Stage.new()
	_stage.name = "Stage"
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_stage)
	_stage.setup(_data, _context.get("tint"))
	_mat = ColorRect.new()
	_mat.color = T.NIGHT_900
	_mat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.visible = false
	add_child(_mat)
	_picture = TextureRect.new()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.visible = false
	add_child(_picture)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_box = Box.new()
	_box.line_done.connect(_on_line_done)
	_box.option_chosen.connect(_on_option_chosen)
	add_child(_box)
	_build_hud()


## Os dois botões no alto, à direita, com a tecla ou o botão de agora.
func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "Hud"
	_hud.layer = HUD_LAYER
	add_child(_hud)
	var row := HBoxContainer.new()
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.offset_left = -T.SPACE_3
	row.offset_right = -T.SPACE_3
	row.offset_top = T.SPACE_3
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.add_theme_constant_override("separation", T.SPACE_3)
	_hud.add_child(row)
	_fast_button = Button.new()
	_fast_button.text = tr("CUTSCENE.FAST")
	_fast_button.toggle_mode = true
	_fast_button.focus_mode = Control.FOCUS_NONE
	_fast_button.toggled.connect(func(on: bool) -> void: fast = on)
	InputGlyph.attach(_fast_button, &"cutscene_fast")
	row.add_child(_fast_button)
	_skip_button = HoldButton.new()
	_skip_button.text = tr("CUTSCENE.SKIP")
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.pressed.connect(skip)
	InputGlyph.attach(_skip_button, &"ui_cancel")
	row.add_child(_skip_button)


# --- Fim ---

func _end(skipped: bool) -> void:
	if not _running:
		return
	_restore()
	finished.emit(skipped)
	queue_free()


## Devolve o que a cena tomou. O mapa não foi tocado: câmera e luz são as dele.
func _restore() -> void:
	_running = false
	_waiting_request = false
	_box.close()
	_show_all(false)
	MusicDirector.release(self)
	for group in GROUPS:
		remove_from_group(group)
	if is_instance_valid(_previous_focus) and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() \
			and not _previous_focus.is_queued_for_deletion() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null
