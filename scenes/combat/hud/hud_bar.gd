extends HBoxContainer
## Barra de recurso da HUD (Story 9.5, UX-DR6): forma do recurso, rótulo, trilho
## e número. A forma e as marcas de 25% fazem a leitura não depender da cor. O
## número é sempre o valor final na hora; só o trilho anima, e um golpe no meio
## da animação parte de onde ela estava.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const Timing := preload("res://scenes/combat/hud/hud_timing.gd")
const State := preload("res://common/access_state.gd")

const LABEL_WIDTH := 58.0
const NUMBER_WIDTH := 50.0
const ICON_SIZE := 9.0
const TRACK_HEIGHT := 7.0

var _variation: StringName
var _icon: Control
var _label: Label
var _track: Control
var _number: Label
var _value := 0
var _max := 1
## Frações desenhadas: o preenchido e o rastro da perda ou do ganho.
var _fill := 0.0
var _ghost := 0.0
var _tween: Tween
var _low := false
var _pulse := 0.0
var _set_once := false


## `variation` é uma das barras do tema (BAR_HEALTH, BAR_VIGOR, BAR_ENERGY).
func _init(variation: StringName = UiTheme.BAR_HEALTH) -> void:
	_variation = variation
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", T.SPACE_1)
	_icon = _part(Vector2(ICON_SIZE, ICON_SIZE))
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.draw.connect(_draw_icon)
	add_child(_icon)
	_label = Label.new()
	_label.theme_type_variation = UiTheme.LABEL_HINT
	_label.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_track = _part(Vector2(24, TRACK_HEIGHT))
	_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_track.draw.connect(_draw_track)
	add_child(_track)
	_number = Label.new()
	_number.theme_type_variation = UiTheme.LABEL_NUMERIC
	_number.custom_minimum_size = Vector2(NUMBER_WIDTH, 0)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_number)
	set_process(false)


func _part(size_px: Vector2) -> Control:
	var control := Control.new()
	control.custom_minimum_size = size_px
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control


## `snap` = sem animação (outra criatura no painel, primeira vez).
func set_value(label_text: String, current: int, maximum: int, snap: bool = false) -> void:
	_label.text = label_text
	_number.text = "%d/%d" % [current, maximum]
	var top := maxi(maximum, 1)
	var target := clampf(float(current) / top, 0.0, 1.0)
	var changed := current != _value or top != _max
	_value = current
	_max = top
	_set_low(_variation == UiTheme.BAR_HEALTH and current * 4 < maximum)
	if snap or not _set_once or not is_inside_tree():
		_set_once = true
		_kill()
		_fill = target
		_ghost = target
		_track.queue_redraw()
		return
	if not changed:
		return
	_kill()
	_tween = create_tween()
	if target < _fill:
		## Perda: o preenchido cai na hora e o rastro escorre até ele.
		_ghost = maxf(_ghost, _fill)
		_fill = target
		_tween.tween_method(_set_ghost, _ghost, target, Timing.bar_seconds())
	else:
		## Ganho: o rastro marca o destino e o preenchido sobe.
		_ghost = target
		_tween.tween_method(_set_fill, _fill, target, Timing.bar_seconds())
	_track.queue_redraw()


func value() -> Vector2i:
	return Vector2i(_value, _max)


## "Vida 18/18": o que o jogador lê na linha.
func text() -> String:
	return "%s %s" % [_label.text, _number.text]


func is_low() -> bool:
	return _low


## Cor cheia do preenchido, lida do tema.
func fill_color() -> Color:
	var variation := UiTheme.BAR_HEALTH_LOW if _low else _variation
	return (get_theme_stylebox("fill", variation) as StyleBoxFlat).bg_color


func _set_fill(part: float) -> void:
	_fill = part
	_track.queue_redraw()


func _set_ghost(part: float) -> void:
	_ghost = part
	_track.queue_redraw()


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _set_low(low: bool) -> void:
	if low == _low:
		return
	_low = low
	_pulse = 0.0
	set_process(low)
	_track.modulate.a = 1.0
	_icon.modulate.a = 1.0
	_icon.queue_redraw()


func _process(delta: float) -> void:
	_pulse = fmod(_pulse + delta, Timing.LOW_PULSE_SECONDS)
	var wave := 0.5 + 0.5 * cos(TAU * _pulse / Timing.LOW_PULSE_SECONDS)
	## Reduzir efeitos: a Vida baixa continua marcada (listras e "!"), sem piscar.
	var alpha := 1.0 if State.reduce_effects else lerpf(Timing.LOW_PULSE_MIN, 1.0, wave)
	_track.modulate.a = alpha
	_icon.modulate.a = alpha


func _draw_track() -> void:
	var area := Rect2(Vector2.ZERO, _track.size)
	_track.draw_style_box(get_theme_stylebox("background", "ProgressBar"), area)
	var inner := area.grow(-1.0)
	var color := fill_color()
	if _ghost > _fill:
		var from := inner.position.x + inner.size.x * _fill
		_track.draw_rect(Rect2(from, inner.position.y, inner.size.x * (_ghost - _fill), inner.size.y), color.lerp(T.TEXT_LIGHT, 0.65))
	_track.draw_rect(Rect2(inner.position, Vector2(floorf(inner.size.x * _fill), inner.size.y)), color)
	## Vida baixa: listras, para não depender do vermelho.
	if _low:
		var x := inner.position.x + 1.0
		while x + 1.0 < inner.position.x + inner.size.x * _fill:
			_track.draw_rect(Rect2(x, inner.position.y, 1, inner.size.y), T.NIGHT_900)
			x += 3.0
	for quarter in [0.25, 0.5, 0.75]:
		_track.draw_rect(Rect2(floorf(inner.position.x + inner.size.x * quarter), inner.position.y, 1, 2), T.NIGHT_900)


## Vida: cruz. Vigor: triângulo. Energia: losango. Vida baixa: exclamação.
func _draw_icon() -> void:
	var color := fill_color()
	if _low:
		_icon.draw_rect(Rect2(3, 0, 3, 5), color)
		_icon.draw_rect(Rect2(3, 6, 3, 3), color)
	elif _variation == UiTheme.BAR_HEALTH:
		_icon.draw_rect(Rect2(3, 0, 3, 9), color)
		_icon.draw_rect(Rect2(0, 3, 9, 3), color)
	elif _variation == UiTheme.BAR_VIGOR:
		_icon.draw_colored_polygon(PackedVector2Array([Vector2(4.5, 0), Vector2(9, 9), Vector2(0, 9)]), color)
	else:
		_icon.draw_colored_polygon(PackedVector2Array([Vector2(4.5, 0), Vector2(9, 4.5), Vector2(4.5, 9), Vector2(0, 4.5)]), color)
