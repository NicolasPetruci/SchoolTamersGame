extends Control
## O d20 em pixel art com o número por cima (Story 9.5, UX-DR9): gira, assenta e
## marca o natural pela cor E pela forma (estrelas no 20, dado torto no 1).

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const Timing := preload("res://scenes/combat/hud/hud_timing.gd")
const State := preload("res://common/access_state.gd")

const SHEET_PATH := "res://assets/art/ui/dado_d20.png"
const SIZE := 32

## Cor do número pelo natural.
var tint := T.TEXT_LIGHT
var number: Label
var _art: TextureRect
var _atlas: AtlasTexture
## Carregada em tempo de execução: num clone novo o script compila antes de o
## PNG ser importado.
var _sheet: Texture2D = load(SHEET_PATH)
var _natural := 0
var _settled := true


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_atlas = AtlasTexture.new()
	_atlas.atlas = _sheet
	_atlas.region = Rect2(0, 0, SIZE, SIZE)
	_art = TextureRect.new()
	_art.texture = _atlas
	_art.size = Vector2(SIZE, SIZE)
	_art.pivot_offset = Vector2(SIZE, SIZE) / 2.0
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	number = Label.new()
	number.theme_type_variation = UiTheme.LABEL_DICE
	number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.add_theme_color_override("font_outline_color", T.NIGHT_900)
	number.add_theme_constant_override("outline_size", 4)
	add_child(number)


## O valor que o dado vai mostrar ao assentar.
func setup(natural: int, color: Color) -> void:
	_natural = natural
	tint = color
	settle()


## Quadro do giro no instante `time`. Os números passam numa ordem fixa: nada de
## sorteio na apresentação (o RNG da luta é do Dice).
func spin(time: float) -> void:
	_settled = false
	var step := int(time / Timing.DIE_FRAME_SECONDS)
	_atlas.region.position.x = (step % (_sheet.get_width() / SIZE)) * SIZE
	_art.rotation = 0.0
	_art.modulate = Color.WHITE
	number.text = str((_natural + step * 7) % 20 + 1)
	number.add_theme_color_override("font_color", T.TEXT_LIGHT)
	queue_redraw()


func settle() -> void:
	_settled = true
	_atlas.region.position.x = 0
	_art.rotation = Timing.FUMBLE_TILT if is_tilted() else 0.0
	_art.modulate = tint.lerp(Color.WHITE, 0.4) if tint != T.TEXT_LIGHT else Color.WHITE
	number.text = str(_natural)
	number.add_theme_color_override("font_color", tint)
	queue_redraw()


## 1 natural: o dado cai torto.
func is_tilted() -> bool:
	return CombatRules.is_fumble(_natural) and tint == State.color(&"fumble")


## 20 natural: estrelas nos cantos.
func has_stars() -> bool:
	return CombatRules.is_critical(_natural) and tint == State.color(&"crit")


func _draw() -> void:
	if not _settled or not has_stars():
		return
	for corner: Vector2 in [Vector2(2, 2), Vector2(SIZE - 3, 2), Vector2(2, SIZE - 3), Vector2(SIZE - 3, SIZE - 3)]:
		draw_rect(Rect2(corner + Vector2(-2, 0), Vector2(5, 1)), tint)
		draw_rect(Rect2(corner + Vector2(0, -2), Vector2(1, 5)), tint)
