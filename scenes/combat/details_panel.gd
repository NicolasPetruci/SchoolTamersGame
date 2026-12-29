extends "res://scenes/common/modal_screen.gd"
## A lista completa de efeitos sem mouse (Story 9.8): o que no mouse está nas
## dicas (a opção em foco, a célula do cursor e cada criatura com todos os
## efeitos). Rola com cima e baixo. Entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")

## Acima da HUD e do dado, abaixo da bolsa.
const LAYER := 24
const SIZE := Vector2(420, 230)
const SCROLL_STEP := 30

var _scroll: ScrollContainer
var _body: Label


func _init() -> void:
	super()
	layer = LAYER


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
	var title := Label.new()
	title.text = tr("COMBAT.DETAILS.TITLE")
	title.theme_type_variation = UiTheme.LABEL_ACCENT
	column.add_child(title)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = SIZE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	StickScroll.attach(_scroll)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(SIZE.x - 12, 0)
	_scroll.add_child(_body)
	var close_button := make_button(tr("COMMON.BACK"))
	close_button.pressed.connect(close)
	column.add_child(close_button)


func show_text(text: String) -> void:
	open()
	_body.text = text
	_scroll.scroll_vertical = 0


func text() -> String:
	return _body.text if _body != null else ""


func _handle_input(event: InputEvent) -> bool:
	for entry: Array in [[&"ui_down", SCROLL_STEP], [&"ui_up", -SCROLL_STEP]]:
		if event.is_action(entry[0]):
			if event.is_action_pressed(entry[0], true):
				_scroll.scroll_vertical += entry[1]
			return true
	if event.is_action_pressed(&"combat_details"):
		close()
		return true
	for action: StringName in [&"combat_cursor", &"combat_log", &"student_intervene", &"zoom_in", &"zoom_out"]:
		if event.is_action(action):
			return true
	return false
