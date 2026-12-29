extends CanvasLayer
## Legendas dos sons importantes (Story 9.9): uma faixa estreita no alto, dentro
## da margem segura (16 px), para não cobrir diálogo nem menu. Uma por vez, com
## uma fila curta. Não pega mouse nem foco.

const State := preload("res://common/access_state.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const Timing := preload("res://scenes/combat/hud/hud_timing.gd")

const LAYER := 29
const SECONDS := 1.8
## Cheia, a mais antiga da espera sai.
const QUEUE_MAX := 2
const HEIGHT := 16.0

var _box: ColorRect
var _label: Label
var _queue: Array[String] = []
var _left := 0.0
var _key := ""


func _init() -> void:
	name = "Captions"
	layer = LAYER


func _ready() -> void:
	_box = ColorRect.new()
	_box.color = Color(T.NIGHT_900, 0.9)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.visible = false
	add_child(_box)
	_label = Label.new()
	_label.theme_type_variation = UiTheme.LABEL_HINT
	_label.add_theme_color_override("font_color", T.TEXT_LIGHT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_label)
	set_process(false)


## A opção mudou: desligada, o que está na tela sai.
func apply() -> void:
	if not State.captions:
		clear()
	elif _key != "":
		_place()


func clear() -> void:
	_queue.clear()
	_key = ""
	_left = 0.0
	if _box != null:
		_box.visible = false
	set_process(false)


## `caption_key` é a chave SOUND.CAPTION.* do som (Sfx.important_sound).
func on_sound(_event: StringName, caption_key: String) -> void:
	if not State.captions or caption_key == _key or _queue.has(caption_key):
		return
	_queue.append(caption_key)
	while _queue.size() > QUEUE_MAX:
		_queue.pop_front()
	if _key == "":
		_next()


func text() -> String:
	return _label.text if _box != null and _box.visible else ""


func queued() -> Array[String]:
	return _queue.duplicate()


func rect() -> Rect2:
	return _box.get_global_rect()


func advance(delta: float) -> void:
	if _key == "":
		return
	_left -= delta
	if _left <= 0.0:
		_next()


func _process(delta: float) -> void:
	advance(delta)


func _next() -> void:
	if _queue.is_empty():
		clear()
		return
	_key = _queue.pop_front()
	_left = Timing.caption_seconds(SECONDS)
	_label.text = tr(_key)
	_box.visible = true
	_place()
	set_process(true)


## A linha crescida do texto maior fica centrada na faixa: o que sobra em cima e
## embaixo é só o espaçamento, sem desenho.
func _place() -> void:
	var size := _label.get_combined_minimum_size()
	var width := size.x + 2.0 * T.SPACE_3
	_box.offset_left = -floorf(width / 2.0)
	_box.offset_right = _box.offset_left + width
	_box.offset_top = 0.0
	_box.offset_bottom = HEIGHT
	_label.position = Vector2(T.SPACE_3, floorf((HEIGHT - size.y) / 2.0))
	_label.size = size
