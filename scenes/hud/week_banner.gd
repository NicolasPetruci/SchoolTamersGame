class_name WeekBanner
extends CanvasLayer
## Banner "NOVA SEMANA" (Story 4.2): faixa diagonal que cruza a tela e some
## sozinha. Transitório, não modal: não pega mouse, tecla nem foco.

signal finished

const LAYER := 28
const DURATION := 1.2
const COLOR_PANEL := Color("#141a2e")
const COLOR_ACCENT := Color("#f2c14e")

var _subtitle: Label
var _band: Control
var _week := 1


func _init() -> void:
	layer = LAYER


## Exige estar na árvore (a largura da faixa vem do viewport).
func setup(week: int) -> void:
	assert(is_inside_tree(), "WeekBanner.setup exige o banner na árvore")
	if not is_inside_tree():
		push_error("WeekBanner.setup chamado fora da árvore")
		return
	_week = week
	_build_ui()
	var width := get_viewport().get_visible_rect().size.x
	_band.position.x = -width
	## Entra deslizando, fica e sai: 0.3 + 0.6 + 0.3 = DURATION.
	var tween := create_tween()
	tween.tween_property(_band, "position:x", 0.0, 0.3 * DURATION / 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.6 * DURATION / 1.2)
	tween.tween_property(_band, "position:x", width, 0.3 * DURATION / 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.finished.connect(_on_tween_finished)


func _build_ui() -> void:
	_band = _ignore(Control.new())
	_band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_band.draw.connect(_on_band_draw)
	add_child(_band)
	var center := _ignore(CenterContainer.new())
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_band.add_child(center)
	var column := _ignore(VBoxContainer.new())
	column.add_theme_constant_override("separation", 4)
	center.add_child(column)
	column.add_child(_make_label(tr("CALENDAR.NEW_WEEK"), 56))
	_subtitle = _make_label(tr("CALENDAR.WEEK_N").format({"week": _week}), 28)
	column.add_child(_subtitle)


func subtitle_text() -> String:
	return _subtitle.text if _subtitle != null else ""


func _on_tween_finished() -> void:
	finished.emit()
	queue_free()


func _on_band_draw() -> void:
	var s := _band.size
	var top := s.y * 0.38
	var bottom := s.y * 0.62
	var slant := 60.0
	var points := PackedVector2Array([
		Vector2(slant, top), Vector2(s.x, top), Vector2(s.x - slant, bottom), Vector2(0, bottom)])
	_band.draw_colored_polygon(points, COLOR_PANEL)
	_band.draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), COLOR_ACCENT, 3.0)


func _make_label(content: String, size: int) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.focus_mode = Control.FOCUS_NONE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", COLOR_ACCENT)
	return label


func _ignore(control: Control) -> Control:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.focus_mode = Control.FOCUS_NONE
	return control
