extends RefCounted
## O visual e o foco comuns às páginas do Caderno com listas de botões (Bolsa,
## Story 4.8; Criaturas, Story 5.6): papel e tinta, a fonte pelo tamanho da
## página, o botão e o anel vertical. Só static; entra por preload.

const COLOR_PAPER := Color("#efe4c8")
const COLOR_PAPER_SHADE := Color("#d9caa3")
const COLOR_INK := Color("#2b2118")
const COLOR_INK_SOFT := Color("#5a4a3a")
const COLOR_GOLD := Color("#f2c14e")
const COLOR_HOVER := Color("#e6dab8")
## Marca do item escolhido: o texto também diz qual é, não só a cor.
const ACTIVE_MARK := "▸ "
const MAX_FONT_SIZE := 14
const MIN_FONT_SIZE := 9


## A fonte sai do tamanho da página, com piso, para caber em 640x360.
static func font_for(rect: Rect2) -> int:
	var size := MAX_FONT_SIZE
	if rect.size.y < 330.0:
		size = 12
	if rect.size.y < 230.0:
		size = 11
	if rect.size.y < 170.0:
		size = 10
	if rect.size.x < 200.0:
		size -= 1
	return maxi(size, MIN_FONT_SIZE)


## `factory` é o make_button do Caderno (anel de foco e clique direito); sem ele,
## um botão comum com o mesmo anel.
static func make_button(factory: Callable, text: String, hover_focus: bool) -> Button:
	var button: Button
	if factory.is_valid():
		button = factory.call(text, hover_focus)
	else:
		button = Button.new()
		button.text = text
		button.focus_mode = Control.FOCUS_ALL
		var focus_style := StyleBoxFlat.new()
		focus_style.draw_center = false
		focus_style.border_color = COLOR_GOLD
		focus_style.set_border_width_all(2)
		button.add_theme_stylebox_override("focus", focus_style)
		if hover_focus:
			button.mouse_entered.connect(button.grab_focus)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return button


## Papel e tinta: fundo paper-shade, texto ink, o escolhido em star-gold.
static func skin(button: Button, active: bool, font_size: int) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = COLOR_GOLD if active else COLOR_PAPER_SHADE
	normal.border_color = COLOR_INK_SOFT
	normal.set_border_width_all(1)
	normal.content_margin_left = 6.0
	normal.content_margin_right = 6.0
	normal.content_margin_top = 2.0
	normal.content_margin_bottom = 2.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = COLOR_GOLD if active else COLOR_HOVER
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = COLOR_PAPER
	disabled.border_color = COLOR_PAPER_SHADE
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("hover_pressed", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, COLOR_INK)
	button.add_theme_color_override("font_disabled_color", COLOR_INK_SOFT)
	button.add_theme_font_size_override("font_size", font_size)


static func label(text: String, color: Color, font_size: int) -> Label:
	var result := Label.new()
	result.text = text
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_color_override("font_color", color)
	result.add_theme_font_size_override("font_size", font_size)
	return result


## Foco vertical em anel e a direita/esquerda parados: o foco nunca escapa da página.
static func link_vertical(ring: Array[Button]) -> void:
	var count := ring.size()
	for i in count:
		var control := ring[i]
		var prev := ring[(i - 1 + count) % count]
		var next := ring[(i + 1) % count]
		control.focus_neighbor_top = control.get_path_to(prev)
		control.focus_neighbor_bottom = control.get_path_to(next)
		control.focus_neighbor_left = control.get_path_to(control)
		control.focus_neighbor_right = control.get_path_to(control)
		control.focus_previous = control.get_path_to(prev)
		control.focus_next = control.get_path_to(next)
