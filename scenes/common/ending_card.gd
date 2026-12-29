extends CanvasLayer
## O cartão de fim da v1.0 (Story 10.5): a ilustração, poucas linhas e a volta
## ao título. Ao confirmar, o beat é dado por visto, o save fica marcado como
## concluído, o dia vira (o "Continuar" abre na manhã seguinte, em jogo livre) e
## o jogo é gravado no espaço em uso; sem ele, no primeiro livre, e sem nenhum
## livre o jogador escolhe qual.

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const CutsceneRules := preload("res://resources/story/cutscene_rules.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const StudentArt := preload("res://common/student_art.gd")
const SaveSlots := preload("res://scenes/save_slots/save_slots.tscn")

const TITLE_SCENE := "res://scenes/main_menu/main_menu.tscn"
## Acima do mapa e das cenas, abaixo das transições.
const LAYER := 60

## Os testes trocam para não mudar de cena de verdade.
var leave := Callable()

var _button: Button
var _status: Label
## A chave do aviso e o espaço dele, para reescrever quando o idioma muda.
var _status_key := ""
var _status_slot := 0
## O jogo já foi dado por concluído (uma vez só).
var _concluded := false
## O fim já foi gravado pela tela de espaços.
var _saved := false


func _init() -> void:
	layer = LAYER


func _ready() -> void:
	add_to_group(&"blocks_player_movement")
	add_to_group(&"overworld_dialog")
	Settings.language_changed.connect(_on_language_changed)


func open(tint: Variant = null) -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var backdrop := ColorRect.new()
	backdrop.color = T.NIGHT_900
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", T.SPACE_2)
	root.add_child(column)

	var texture := load(CutsceneRules.illustration_path(&"confronto")) as Texture2D
	if tint is Color:
		var image := texture.get_image()
		image.convert(Image.FORMAT_RGBA8)
		StudentArt.paint(image, tint)
		texture = ImageTexture.create_from_image(image)
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = texture.get_size()
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)

	Loc.bind(_add_label(column, tr("ENDING.TITLE"), UiTheme.LABEL_TITLE), "ENDING.TITLE")
	Loc.bind(_add_label(column, tr("ENDING.TEXT"), &""), "ENDING.TEXT")
	_status = _add_label(column, "", UiTheme.LABEL_HINT)
	_button = Button.new()
	Loc.bind(_button, "ENDING.TO_TITLE")
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.pressed.connect(confirm)
	column.add_child(_button)
	_button.grab_focus.call_deferred()


func _add_label(parent: Node, text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 520
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(label)
	return label


func button() -> Button:
	return _button


func status_text() -> String:
	return _status.text


## Fecha a v1.0 e grava. Sem onde gravar, abre a tela de espaços.
func confirm() -> void:
	var data := GameState.player
	if data == null:
		return
	_conclude(data)
	var slot := _target_slot()
	if slot > 0 and SaveManager.save_game(slot, Vector2.ZERO):
		_show_status("ENDING.SAVED", slot)
		_leave()
		return
	_show_status("ENDING.NO_SLOT" if slot == 0 else "ENDING.SAVE_FAILED")
	Loc.bind(_button, "ENDING.CHOOSE_SLOT")
	_open_slots()


func _show_status(key: String, slot: int = 0) -> void:
	_status_key = key
	_status_slot = slot
	_status.text = tr(key).format({"n": slot})


## Título, texto e botão têm chave presa (Loc); o aviso tem número dentro.
func _on_language_changed(_locale: String) -> void:
	if _status_key != "":
		_show_status(_status_key, _status_slot)


func _conclude(data: PlayerData) -> void:
	if _concluded:
		return
	_concluded = true
	StoryDirector.mark_seen(data, Confrontation.BEAT)
	StoryDirector.mark_scene_seen(data, Confrontation.ENDING)
	Calendar.advance_to_next_day(data)
	Stable.heal_all(data.inventory)
	StudentProgression.restore(data.student)


## O espaço em uso; senão o primeiro vazio; 0 = o jogador escolhe.
func _target_slot() -> int:
	if SaveManager.current_slot > 0:
		return SaveManager.current_slot
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		if SaveManager.slot_info(slot).state == SaveService.STATE_EMPTY:
			return slot
	return 0


func _open_slots() -> void:
	var slots: SaveSlotsUI = SaveSlots.instantiate()
	slots.layer = LAYER + 1
	add_child(slots)
	slots.open_for_save(func() -> Vector2: return Vector2.ZERO)
	slots.saved.connect(func() -> void: _saved = true)
	slots.closed.connect(_on_slots_closed)


## Gravou: volta ao título. Fechou sem gravar: o cartão fica. O espaço em uso
## não serve de prova: ele continua marcado quando a gravação nele falha.
func _on_slots_closed() -> void:
	if _saved:
		_leave()
		return
	_button.grab_focus.call_deferred()


func _leave() -> void:
	SaveManager.pending_load_data = null
	if leave.is_valid():
		leave.call()
		return
	get_tree().change_scene_to_file(TITLE_SCENE)
