extends PanelContainer
## Barra de iniciativa (Story 9.5, UX-DR11): retratos na ordem dos turnos, a vez
## com moldura dourada 2 px maior, o time pela forma da moldura além da cor
## (o meu: cantos retos; o outro: cantos cortados; ajudante: moldura dupla) e os
## caídos fora. Foco ou mouse num retrato destaca a unidade na arena.

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const HudLayout := preload("res://scenes/combat/hud/hud_layout.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const AccessState := preload("res://common/access_state.gd")

const SLOT := 20.0
const CURRENT_SLOT := 24.0

signal unit_focused(unit: CombatUnit)
signal unit_unfocused

var _row: HBoxContainer
## Botões reaproveitados a cada redesenho, para o foco não se perder.
var _slots: Array[Button] = []
var _units: Array[CombatUnit] = []
var _current: CombatUnit
var _local_side := 0
## Largura livre no miolo da tela (os retratos encolhem para caber).
var max_width := 232.0


func _init() -> void:
	theme_type_variation = UiTheme.PANEL_HUD
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	visible = false


func show_units(order: Array[CombatUnit], current: CombatUnit, local_side: int) -> void:
	_units.clear()
	for unit in order:
		if unit.is_alive():
			_units.append(unit)
	_current = current
	_local_side = local_side
	visible = not _units.is_empty()
	while _slots.size() < _units.size():
		_add_slot()
	var gap := float(T.SPACE_1)
	var side := SLOT
	if _units.size() > 0:
		side = minf(SLOT, floorf((max_width - 16.0 - CURRENT_SLOT) / _units.size() - gap))
	_row.add_theme_constant_override("separation", int(gap))
	for i in _slots.size():
		var slot := _slots[i]
		slot.visible = i < _units.size()
		if not slot.visible:
			continue
		var is_current := _units[i] == _current
		slot.custom_minimum_size = Vector2.ONE * (CURRENT_SLOT if is_current else side)
		slot.tooltip_text = Loc.t(_units[i].creature.creature_name)
		(slot.get_child(0) as TextureRect).texture = ArtLibrary.creature_icon(_units[i].creature, 1)
		slot.queue_redraw()
	_link_focus()
	## Volta a largura a zero: o mínimo cresce de novo, centrado na âncora.
	offset_left = 0.0
	offset_right = 0.0


func _add_slot() -> void:
	var index := _slots.size()
	var slot := Button.new()
	slot.flat = true
	slot.focus_mode = Control.FOCUS_ALL
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		slot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var art := TextureRect.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(art)
	slot.draw.connect(_draw_slot.bind(index))
	slot.focus_entered.connect(_on_focus.bind(index))
	slot.mouse_entered.connect(_on_focus.bind(index))
	slot.focus_exited.connect(_on_unfocus.bind(index))
	slot.mouse_exited.connect(_on_unfocus.bind(index))
	_row.add_child(slot)
	_slots.append(slot)


func _on_focus(index: int) -> void:
	if index < _units.size():
		_slots[index].queue_redraw()
		unit_focused.emit(_units[index])


func _on_unfocus(index: int) -> void:
	_slots[index].queue_redraw()
	unit_unfocused.emit()


func _link_focus() -> void:
	var count := _units.size()
	for i in count:
		var slot := _slots[i]
		var prev := slot.get_path_to(_slots[(i - 1 + count) % count])
		var next := slot.get_path_to(_slots[(i + 1) % count])
		slot.focus_neighbor_left = prev
		slot.focus_neighbor_right = next
		slot.focus_previous = prev
		slot.focus_next = next


## Forma da moldura do retrato: o time se lê sem a cor.
func frame_shape(index: int) -> StringName:
	var unit := _units[index]
	if unit.is_helper:
		return &"double"
	return &"square" if unit.team == _local_side else &"cut"


func _draw_slot(index: int) -> void:
	if index >= _units.size():
		return
	var slot := _slots[index]
	var unit := _units[index]
	var rect := Rect2(Vector2.ZERO, slot.size).grow(-1.0)
	var shape := frame_shape(index)
	var color := AccessState.color(&"frame_mine" if unit.team == _local_side else &"frame_other")
	if unit.is_helper:
		color = AccessState.color(&"frame_ally")
	var width := 1.0
	if unit == _current:
		color = T.STAR_GOLD
		width = float(T.FOCUS_WIDTH)
	var cut := 5.0 if shape == &"cut" else 0.0
	var a := rect.position
	var b := rect.end
	var points := PackedVector2Array([
		Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut),
		Vector2(a.x + cut, a.y)])
	slot.draw_colored_polygon(points.slice(0, 8) if cut > 0.0 else PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), T.NIGHT_900)
	slot.draw_polyline(points, color, width)
	if shape == &"double":
		slot.draw_rect(rect.grow(-2.0), color, false, 1.0)
	if slot.has_focus():
		slot.draw_rect(Rect2(rect.position.x, rect.end.y - 1.0, rect.size.x, 2), T.TEXT_LIGHT)


# --- API de teste ---

func slot_buttons() -> Array[Button]:
	return _slots.slice(0, _units.size())


func units_shown() -> Array[CombatUnit]:
	return _units
