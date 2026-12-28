extends RefCounted
## O visual e o foco comuns às páginas do Caderno com listas de botões (Bolsa,
## Story 4.8; Criaturas, Story 5.6): papel e tinta, a fonte pelo tamanho da
## página, o botão e o anel vertical. Só static; entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const COLOR_PAPER_SHADE := T.PAPER_SHADE
const COLOR_INK := T.INK
const COLOR_INK_SOFT := T.INK_SOFT
## Marca do item escolhido: o texto também diz qual é, não só a cor.
const ACTIVE_MARK := "▸ "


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
		if hover_focus:
			button.mouse_entered.connect(button.grab_focus)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return button


## O escolhido em star-gold, os outros em paper-shade (tema do papel).
static func skin(button: Button, active: bool) -> void:
	button.theme_type_variation = UiTheme.BUTTON_TAB_ACTIVE if active else UiTheme.BUTTON_ROW


static func label(text: String, variation: StringName = &"") -> Label:
	var result := Label.new()
	result.text = text
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.theme_type_variation = variation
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
