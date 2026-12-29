extends "res://scenes/common/modal_screen.gd"
## Tela de remapeamento (Story 9.8, UX-DR17): um esquema por vez (teclado ou
## controle), conflito com escolha de trocar ou cancelar e restaurar o padrão do
## esquema. Tem sempre uma saída: Esc, o botão de voltar e o Voltar da tela; a
## espera por um botão novo acaba sozinha, com Esc ou segurando o botão do
## controle. Entra por preload.

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const InputGlyph := preload("res://scenes/ui/input_glyph.gd")
const HoldButton := preload("res://scenes/ui/hold_button.gd")

## Acima do Caderno (12) e dos saves (30); abaixo do aviso do controle (35).
const LAYER := 32
const WIDTH := 420.0
const LIST_HEIGHT := 200.0
const LISTEN_SECONDS := 6.0

var scheme := Controls.KEYBOARD
var _title: Label
var _tabs: Dictionary = {}
var _scroll: ScrollContainer
var _list: VBoxContainer
var _rows: Dictionary = {}
var _message: Label
var _restore: Button
var _back: Button
var _conflict_box: HBoxContainer
var _swap: Button
var _keep: Button
## Ação esperando o botão novo (vazio = não está esperando).
var _listening: StringName
var _listen_left := 0.0
## Botão do controle apertado durante a espera: soltar escolhe, segurar cancela.
var _held := -1
var _held_time := 0.0
var _conflict_action: StringName
var _conflict_code := ""


func _init() -> void:
	super()
	layer = LAYER
	dim_alpha = 0.95
	process_mode = Node.PROCESS_MODE_ALWAYS


func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = UiTheme.PANEL_SCREEN
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(WIDTH, 0)
	column.add_theme_constant_override("separation", T.SPACE_1)
	panel.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	_title = _label("", UiTheme.LABEL_ACCENT)
	Loc.bind(_title, "CONTROLS.TITLE")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	for which: StringName in [Controls.KEYBOARD, Controls.PAD]:
		var tab := make_button("", false)
		Loc.bind(tab, "CONTROLS.TAB_" + String(which).to_upper())
		tab.toggle_mode = true
		tab.pressed.connect(show_scheme.bind(which))
		header.add_child(tab)
		_tabs[which] = tab

	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 1)
	_scroll.add_child(_list)

	_message = _label("", UiTheme.LABEL_HINT)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.custom_minimum_size = Vector2(WIDTH, 30)
	column.add_child(_message)

	_conflict_box = HBoxContainer.new()
	_conflict_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_conflict_box.visible = false
	column.add_child(_conflict_box)
	_swap = make_button("")
	Loc.bind(_swap, "CONTROLS.SWAP")
	_swap.pressed.connect(confirm_swap)
	_conflict_box.add_child(_swap)
	_keep = make_button("")
	Loc.bind(_keep, "COMMON.CANCEL")
	_keep.pressed.connect(cancel_conflict)
	_conflict_box.add_child(_keep)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(footer)
	_restore = make_button("")
	Loc.bind(_restore, "CONTROLS.RESTORE")
	_restore.pressed.connect(restore)
	footer.add_child(_restore)
	_back = make_button("")
	Loc.bind(_back, "COMMON.BACK")
	_back.pressed.connect(close)
	footer.add_child(_back)


func _on_opened() -> void:
	_listening = &""
	_conflict_action = &""
	show_scheme(Controls.scheme())


func _on_closed() -> void:
	_listening = &""


func _first_focus() -> Control:
	return _rows.values()[0]


func rows() -> Dictionary:
	return _rows


func message() -> String:
	return _message.text


func is_listening() -> bool:
	return _listening != &""


func has_conflict() -> bool:
	return _conflict_action != &""


func swap_button() -> Button:
	return _swap


func restore_button() -> Button:
	return _restore


func back_button() -> Button:
	return _back


func show_scheme(which: StringName) -> void:
	scheme = which
	_listening = &""
	_hide_conflict()
	for key: StringName in _tabs:
		(_tabs[key] as Button).set_pressed_no_signal(key == which)
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_rows.clear()
	for action: StringName in Controls.actions_for(which):
		var row := make_button(tr(name_key(action)))
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.theme_type_variation = UiTheme.BUTTON_SMALL
		row.pressed.connect(listen.bind(action))
		_list.add_child(row)
		var glyph := InputGlyph.new(action, which)
		glyph.name = "Glyph"
		glyph.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		glyph.offset_left = -60
		glyph.offset_right = -6
		row.add_child(glyph)
		_rows[action] = row
	_message.text = tr("CONTROLS.HINT")
	_link_all()


static func name_key(action: StringName) -> String:
	return "CONTROLS.ACTION." + String(action).to_upper()


## Espera o botão novo da ação.
func listen(action: StringName) -> void:
	if has_conflict():
		return
	_listening = action
	_listen_left = LISTEN_SECONDS
	_held = -1
	_show_listening()


func stop_listening() -> void:
	var action := _listening
	_listening = &""
	_held = -1
	_message.text = tr("CONTROLS.HINT")
	_focus_row(action)


## Restaura o padrão do esquema à mostra.
func restore() -> void:
	Controls.restore_defaults(scheme)
	_hide_conflict()
	_message.text = tr("CONTROLS.RESTORED")


func _process(delta: float) -> void:
	if _listening == &"":
		return
	if _held >= 0:
		_held_time += delta
		if _held_time >= HoldButton.HOLD_SECONDS:
			stop_listening()
			return
	_listen_left -= delta
	if _listen_left <= 0.0:
		stop_listening()
		return
	_show_listening()


func _show_listening() -> void:
	var key := "CONTROLS.PRESS_KEY" if scheme == Controls.KEYBOARD else "CONTROLS.PRESS_PAD"
	_message.text = tr(key).format({"action": tr(name_key(_listening)), "n": ceili(_listen_left)})


## Esperando um botão, tudo é desta tela; fora disso, as teclas do que está por
## baixo (abas, bolsa, mapa) não passam.
func _handle_input(event: InputEvent) -> bool:
	if _listening != &"":
		_listen_input(event)
		return true
	if event.is_action(&"ui_accept") or event.is_action(&"ui_cancel"):
		return false
	for action: StringName in [&"notebook_tab_prev", &"notebook_tab_next", &"open_notebook", &"toggle_bag",
			&"interact", &"student_intervene"]:
		if event.is_action(action):
			return true
	return false


func _listen_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null:
		if click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			stop_listening()
		return
	var key := event as InputEventKey
	if key != null:
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
			stop_listening()
		elif scheme == Controls.KEYBOARD:
			_choose(Controls.code_of(key))
		return
	if scheme != Controls.PAD:
		## Numa espera de tecla, o botão de voltar do controle cancela.
		if event is InputEventJoypadButton and event.is_action_pressed(&"ui_cancel"):
			stop_listening()
		return
	var button := event as InputEventJoypadButton
	if button != null:
		if button.pressed:
			_held = button.button_index
			_held_time = 0.0
		elif button.button_index == _held:
			## Só vale o aperto visto aqui: soltar o que abriu a espera não conta.
			_choose(Controls.code_of(button))
		return
	var motion := event as InputEventJoypadMotion
	if motion != null and absf(motion.axis_value) > 0.6 and motion.axis >= JOY_AXIS_RIGHT_X:
		_choose(Controls.code_of(motion))


func _choose(code: String) -> void:
	var action := _listening
	_listening = &""
	_held = -1
	if Controls.is_reserved(code):
		_message.text = tr("CONTROLS.RESERVED")
		_focus_row(action)
		return
	var others := Controls.conflicts(action, scheme, code)
	if others.is_empty():
		Controls.rebind(action, code)
		_message.text = tr("CONTROLS.SAVED")
		_focus_row(action)
		return
	_conflict_action = action
	_conflict_code = code
	var names := PackedStringArray()
	for other in others:
		names.append(tr(name_key(other)))
	_message.text = tr("CONTROLS.CONFLICT").format({"other": ", ".join(names), "action": tr(name_key(action))})
	_conflict_box.visible = true
	_link_all()
	_swap.grab_focus()


func confirm_swap() -> void:
	var action := _conflict_action
	var done := Controls.swap(action, _conflict_code)
	_hide_conflict()
	_message.text = tr("CONTROLS.SAVED" if done else "CONTROLS.SWAP_REFUSED")
	_focus_row(action)


func cancel_conflict() -> void:
	var action := _conflict_action
	_hide_conflict()
	_message.text = tr("CONTROLS.HINT")
	_focus_row(action)


func _on_cancel() -> void:
	if has_conflict():
		cancel_conflict()
		return
	close()


func _hide_conflict() -> void:
	_conflict_action = &""
	_conflict_box.visible = false
	_link_all()


func _focus_row(action: StringName) -> void:
	if _rows.has(action) and is_inside_tree() and is_open():
		(_rows[action] as Button).grab_focus()


func _link_all() -> void:
	var ring: Array[Control] = []
	if has_conflict():
		ring.append_array([_swap, _keep])
	else:
		ring.append_array(_tabs.values())
		ring.append_array(_rows.values())
		ring.append_array([_restore, _back])
	link_focus(ring)


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	return label
