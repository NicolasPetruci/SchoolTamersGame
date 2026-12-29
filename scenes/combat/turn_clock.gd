extends PanelContainer
## O tempo do turno em rede (Story 9.13): um anel pequeno e os segundos, junto
## do rótulo de turno. Só mostra o que o host contou. No fim avisa sem depender
## da cor: o "!" no texto, o anel mais grosso e, sem "reduzir efeitos", um pulso.
## Não pega mouse nem foco. Entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const State := preload("res://common/access_state.gd")
const RING_SIZE := 16.0
const RING_WIDTH := 2.0
const URGENT_WIDTH := 4.0
const PULSE := 0.12

var _ring: Control
var _label: Label
var _left := 0.0
var _limit := 0.0
var _urgent := false


func _init() -> void:
	theme_type_variation = UiTheme.PANEL_HUD
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", T.SPACE_2)
	add_child(row)
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.custom_minimum_size = Vector2(RING_SIZE, RING_SIZE)
	_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ring.draw.connect(_draw_ring)
	row.add_child(_ring)
	_label = Label.new()
	_label.theme_type_variation = UiTheme.LABEL_NUMERIC
	row.add_child(_label)


func show_time(left: float, limit: float, urgent: bool) -> void:
	_left = maxf(0.0, left)
	_limit = limit
	_urgent = urgent
	_label.text = tr("PVP.CLOCK_HURRY" if urgent else "PVP.CLOCK").format({"n": ceili(_left)})
	_ring.pivot_offset = Vector2.ONE * RING_SIZE / 2.0
	var pulse := PULSE * absf(sin(_left * PI)) if urgent and not State.reduce_effects else 0.0
	_ring.scale = Vector2.ONE * (1.0 + pulse)
	_ring.queue_redraw()


func text() -> String:
	return _label.text


func is_urgent() -> bool:
	return _urgent


func _draw_ring() -> void:
	var center := Vector2.ONE * RING_SIZE / 2.0
	var radius := RING_SIZE / 2.0 - URGENT_WIDTH / 2.0
	_ring.draw_arc(center, radius, 0.0, TAU, 32, T.NIGHT_700, RING_WIDTH)
	var part := clampf(_left / _limit, 0.0, 1.0) if _limit > 0.0 else 0.0
	if part > 0.0:
		_ring.draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * part, 32,
				T.HEALTH_LOW if _urgent else T.STAR_GOLD, URGENT_WIDTH if _urgent else RING_WIDTH)
