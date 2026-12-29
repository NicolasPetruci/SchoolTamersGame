extends "res://scenes/common/modal_screen.gd"
## Teclado na tela para escrever um nome só com o controle (Story 9.8). Abre com
## o botão de confirmar do controle sobre um campo de texto (`attach`); o B
## cancela, o X apaga e o Start confirma. Entra por preload.

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const InputGlyph := preload("res://scenes/ui/input_glyph.gd")

const LAYER := 31
const COLUMNS := 10
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZÁÀÃÂÉÊÍÓÔÕÚÇ-'"

var _target: LineEdit
var _text := ""
var _lower := false
var _preview: Label
var _keys: Array[Button] = []
var _actions_row: Array[Button] = []


## O confirmar do controle sobre `edit` abre o teclado.
static func attach(edit: LineEdit) -> void:
	edit.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventJoypadButton and event.is_action_pressed(&"ui_accept"):
			edit.accept_event()
			var keyboard: CanvasLayer = (load("res://scenes/ui/screen_keyboard.gd") as GDScript).new()
			edit.add_child(keyboard, false, Node.INTERNAL_MODE_BACK)
			keyboard.closed.connect(keyboard.queue_free)
			keyboard.edit_field(edit))


func _init() -> void:
	super()
	layer = LAYER


func edit_field(edit: LineEdit) -> void:
	_target = edit
	_text = edit.text
	open()


func text() -> String:
	return _text


func keys() -> Array[Button]:
	return _keys


func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = UiTheme.PANEL_SCREEN
	center.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	_preview = Label.new()
	_preview.theme_type_variation = UiTheme.LABEL_ACCENT
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_preview)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	column.add_child(grid)
	for letter in LETTERS:
		var key := make_button(letter)
		key.custom_minimum_size = Vector2(28, 22)
		key.pressed.connect(func() -> void: type(key.text))
		grid.add_child(key)
		_keys.append(key)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	for entry: Array in [["KEYBOARD.SHIFT", toggle_case], ["KEYBOARD.SPACE", type.bind(" ")],
			["KEYBOARD.DELETE", erase], ["COMMON.CANCEL", close], ["COMMON.OK", accept]]:
		var button := make_button("")
		Loc.bind(button, entry[0])
		button.pressed.connect(entry[1])
		row.add_child(button)
		_actions_row.append(button)
	InputGlyph.attach(_actions_row[2], &"toggle_bag")
	InputGlyph.attach(_actions_row[3], &"ui_cancel")
	InputGlyph.attach(_actions_row[4], &"open_notebook")
	_link_keys()


func _on_opened() -> void:
	_show_text()


func _first_focus() -> Control:
	return _keys[0]


func type(letter: String) -> void:
	if _target.max_length > 0 and _text.length() >= _target.max_length:
		return
	_text += letter
	_show_text()


func erase() -> void:
	_text = _text.left(-1)
	_show_text()


func toggle_case() -> void:
	_lower = not _lower
	for key in _keys:
		key.text = key.text.to_lower() if _lower else key.text.to_upper()


## Devolve o texto ao campo, avisando quem o ouve.
func accept() -> void:
	if is_instance_valid(_target):
		_target.text = _text
		_target.caret_column = _text.length()
		_target.text_changed.emit(_text)
	close()


func _show_text() -> void:
	_preview.text = _text + "_"
	## A primeira letra de um nome costuma ser a única maiúscula.
	if _text.length() == 1 and not _lower:
		toggle_case()
	elif _text.is_empty() and _lower:
		toggle_case()


func _handle_input(event: InputEvent) -> bool:
	if event.is_action(&"ui_accept") or event.is_action(&"ui_cancel"):
		return false
	if event.is_action(&"toggle_bag"):
		if event.is_pressed() and not event.is_echo():
			erase()
		return true
	if event.is_action(&"open_notebook"):
		if event.is_pressed() and not event.is_echo():
			accept()
		return true
	return event.is_action(&"notebook_tab_prev") or event.is_action(&"notebook_tab_next") \
			or event.is_action(&"student_intervene")


## Grade: esquerda e direita dão a volta na linha; embaixo vêm os comandos.
func _link_keys() -> void:
	var ring: Array[Control] = []
	ring.append_array(_keys)
	ring.append_array(_actions_row)
	link_focus(ring)
	var count := _keys.size()
	for i in count:
		var key := _keys[i]
		var up: Control = _keys[i - COLUMNS] if i >= COLUMNS else _actions_row[mini(i / 2, _actions_row.size() - 1)]
		var down: Control = _keys[i + COLUMNS] if i + COLUMNS < count else _actions_row[mini((i % COLUMNS) / 2, _actions_row.size() - 1)]
		key.focus_neighbor_top = key.get_path_to(up)
		key.focus_neighbor_bottom = key.get_path_to(down)
	for i in _actions_row.size():
		var button := _actions_row[i]
		button.focus_neighbor_top = button.get_path_to(_keys[mini(count - 1, (count - 1) / COLUMNS * COLUMNS + i * 2)])
		button.focus_neighbor_bottom = button.get_path_to(_keys[mini(i * 2, count - 1)])
