extends CanvasLayer
## Banner dos momentos grandes: faixa de corte diagonal que cruza a tela e some
## sozinha (EXPERIENCE.md). Transitório, não modal: não pega mouse, tecla nem
## foco, então a luta que começa junto não espera por ele. Base do "NOVA
## SEMANA" (WeekBanner) e usado direto pelo "PROVAÇÃO!" (Story 7.1).

signal finished

const LAYER := 28
const DURATION := 1.2
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const State := preload("res://common/access_state.gd")
const Timing := preload("res://scenes/combat/hud/hud_timing.gd")
const COLOR_PANEL := T.NIGHT_900
const COLOR_ACCENT := T.STAR_GOLD

var _title: Label
var _subtitle: Label
var _band: Control
var _column: VBoxContainer


func _init() -> void:
	layer = LAYER


## Monta e anima. Exige estar na árvore (a largura da faixa vem do viewport).
func show_text(title: String, subtitle: String = "") -> void:
	assert(is_inside_tree(), "o banner precisa estar na árvore")
	if not is_inside_tree():
		push_error("Banner chamado fora da árvore")
		return
	_build_ui(title, subtitle)
	## A faixa segue o ritmo da luta: fica mais tempo para ser lida.
	var duration := Timing.banner_seconds(DURATION)
	## Reduzir efeitos: a faixa aparece e some no lugar, sem atravessar a tela.
	if State.reduce_effects:
		_band.modulate.a = 0.0
		var fade := create_tween()
		fade.tween_property(_band, "modulate:a", 1.0, duration * 0.25)
		fade.tween_interval(duration * 0.5)
		fade.tween_property(_band, "modulate:a", 0.0, duration * 0.25)
		fade.finished.connect(_on_tween_finished)
		return
	var width := get_viewport().get_visible_rect().size.x
	_band.position.x = -width
	## Entra deslizando, fica e sai: 0.3 + 0.6 + 0.3 = DURATION.
	var tween := create_tween()
	tween.tween_property(_band, "position:x", 0.0, 0.3 * duration / 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.6 * duration / 1.2)
	tween.tween_property(_band, "position:x", width, 0.3 * duration / 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.finished.connect(_on_tween_finished)


func title_text() -> String:
	return _title.text if _title != null else ""


func subtitle_text() -> String:
	return _subtitle.text if _subtitle != null else ""


func _build_ui(title: String, subtitle: String) -> void:
	_band = _ignore(Control.new())
	_band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_band.draw.connect(_on_band_draw)
	add_child(_band)
	var center := _ignore(CenterContainer.new())
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_band.add_child(center)
	_column = VBoxContainer.new()
	_ignore(_column)
	center.add_child(_column)
	_title = _make_label(title, UiTheme.LABEL_DICE)
	_column.add_child(_title)
	_subtitle = _make_label(subtitle, UiTheme.LABEL_TITLE)
	_column.add_child(_subtitle)


func _on_tween_finished() -> void:
	finished.emit()
	queue_free()


func _on_band_draw() -> void:
	var s := _band.size
	## Em tela baixa (640×360) a faixa cresce para o texto não vazar dela.
	var half := maxf(s.y * 0.12, _column.get_combined_minimum_size().y / 2.0 + 6.0)
	var top := s.y / 2.0 - half
	var bottom := s.y / 2.0 + half
	var slant := 34.0
	var points := PackedVector2Array([
		Vector2(slant, top), Vector2(s.x, top), Vector2(s.x - slant, bottom), Vector2(0, bottom)])
	_band.draw_colored_polygon(points, COLOR_PANEL)
	_band.draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), COLOR_ACCENT, 2.0)


func _make_label(content: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.focus_mode = Control.FOCUS_NONE
	label.theme_type_variation = variation
	label.add_theme_color_override("font_color", COLOR_ACCENT)
	return label


func _ignore(control: Control) -> Control:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.focus_mode = Control.FOCUS_NONE
	return control
