extends PanelContainer
## Log do combate (Story 9.5, UX-DR10), recolhível à esquerda. Recolhido mostra
## só o fim das mensagens (dicas e golpes não somem); aberto traz também as
## últimas 20 rolagens com as contas e rola por teclado e controle. Só mostra:
## as mensagens são do combate e as rolagens do DicePopup.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const HudLayout := preload("res://scenes/combat/hud/hud_layout.gd")

## Linhas visíveis recolhido.
const COLLAPSED_LINES := 4
const SCROLL_STEP := 22

var messages: Label
var toggle: Button
var _rolls_title: Label
var _rolls: Label
var _scroll: ScrollContainer
var _open := false
## Altura da área aberta, acertada pela tela.
var open_height := 150.0


func _init() -> void:
	theme_type_variation = UiTheme.PANEL_HUD
	custom_minimum_size = Vector2(HudLayout.SIDE_WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	toggle = Button.new()
	toggle.theme_type_variation = UiTheme.BUTTON_SMALL
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	## O foco vai para a lista aberta, não para o botão (o Espaço não o repete).
	toggle.focus_mode = Control.FOCUS_NONE
	column.add_child(toggle)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.gui_input.connect(_on_scroll_input)
	column.add_child(_scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(content)
	messages = _text(UiTheme.LABEL_HINT)
	## A quebra das linhas só se conhece depois do arranjo.
	messages.resized.connect(_skip_old_lines)
	content.add_child(messages)
	_rolls_title = _text(UiTheme.LABEL_ACCENT)
	content.add_child(_rolls_title)
	_rolls = _text(UiTheme.LABEL_NUMERIC)
	content.add_child(_rolls)
	_apply()


func _text(variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(HudLayout.SIDE_WIDTH - 16.0, 0)
	return label


func _ready() -> void:
	_rolls_title.text = tr("ROLL_LOG.TITLE")
	_apply()


func is_open() -> bool:
	return _open


func set_open(open: bool) -> void:
	if open == _open:
		return
	_open = open
	_apply()
	if not is_inside_tree():
		return
	if _open:
		_scroll.scroll_vertical = 0
		_scroll.grab_focus()
	elif _scroll.has_focus():
		_scroll.release_focus()


func show_messages(lines: Array) -> void:
	messages.lines_skipped = 0
	messages.text = "\n".join(lines)
	_skip_old_lines()


## Recolhido, só o fim das mensagens aparece.
func _skip_old_lines() -> void:
	if _open:
		messages.lines_skipped = 0
	else:
		messages.lines_skipped = maxi(messages.get_line_count() - COLLAPSED_LINES, 0)


func show_rolls(history: Array) -> void:
	_rolls.text = "\n".join(history)


func rolls_text() -> String:
	return _rolls.text


func scroll_area() -> ScrollContainer:
	return _scroll


func _apply() -> void:
	_scroll.custom_minimum_size = Vector2(0, open_height if _open else HudLayout.log_collapsed_height())
	_scroll.focus_mode = Control.FOCUS_ALL if _open else Control.FOCUS_NONE
	## Recolhido, o clique passa para a grade.
	_scroll.mouse_filter = Control.MOUSE_FILTER_STOP if _open else Control.MOUSE_FILTER_IGNORE
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if _open else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	if not _open:
		_scroll.scroll_vertical = 0
	_rolls_title.visible = _open
	_rolls.visible = _open
	toggle.text = tr("COMBAT.HUD.LOG_CLOSE") if _open else tr("COMBAT.HUD.LOG_OPEN")
	toggle.tooltip_text = tr("COMBAT.HUD.LOG_HIDE") if _open else tr("COMBAT.HUD.LOG_SHOW")
	show_messages(messages.text.split("\n", false) if messages.text != "" else [])
	reset_size()


## Cima/baixo rolam a lista; o foco não sai dela.
func _on_scroll_input(event: InputEvent) -> void:
	if not _open:
		return
	var step := 0
	if event.is_action_pressed("ui_down", true):
		step = SCROLL_STEP
	elif event.is_action_pressed("ui_up", true):
		step = -SCROLL_STEP
	if step != 0:
		_scroll.scroll_vertical += step
		_scroll.accept_event()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_scroll.accept_event()
