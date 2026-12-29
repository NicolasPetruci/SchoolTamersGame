extends RefCounted
## Receita do tema (Story 9.1). As telas escolhem o papel do texto e a superfície
## por `theme_type_variation` (nomes abaixo) em vez de repetir cor, fonte e
## StyleBox. Superfícies de papel recebem o PAPER_PATH em `theme`: o mesmo nome de
## variação vira tinta sobre papel, sem a tela saber a cor.

const T := preload("res://resources/ui/ui_tokens.gd")

const NIGHT_PATH := "res://resources/ui/theme.tres"
const PAPER_PATH := "res://resources/ui/paper_theme.tres"
const FONT_DIR := "res://resources/ui/fonts/"

# Variações de Label (os cinco papéis de texto e as cores deles).
const LABEL_TITLE := &"TitleLabel"
const LABEL_HINT := &"HintLabel"
const LABEL_MUTED := &"MutedLabel"
const LABEL_ACCENT := &"AccentLabel"
const LABEL_NUMERIC := &"NumericLabel"
const LABEL_DICE := &"DiceLabel"
## Texto que flutua sobre a grade do combate: mesmo papel, com fundo próprio.
const LABEL_HUD := &"HudLabel"
const LABEL_HUD_HINT := &"HudHintLabel"
# Superfícies (PanelContainer / Panel).
const PANEL_SCREEN := &"ScreenPanel"
const PANEL_REACTION := &"ReactionPanel"
const PANEL_HUD := &"HudPanel"
const PANEL_PAPER := &"PaperPanel"
const PANEL_NAMEPLATE := &"NameplatePanel"
## A página do caderno (Panel), sem sombra própria: a dura é um retângulo atrás.
const PANEL_BOOK := &"BookPanel"
# Botões.
const BUTTON_TAB := &"TabButton"
const BUTTON_TAB_ACTIVE := &"ActiveTabButton"
const BUTTON_ROW := &"RowButton"
const BUTTON_SMALL := &"SmallButton"
## Mochila de couro (Story 9.6): o corpo, o bolso fechado, o aberto e a casa da grade.
const PANEL_LEATHER := &"LeatherPanel"
const BUTTON_POCKET := &"PocketButton"
const BUTTON_POCKET_ACTIVE := &"ActivePocketButton"
const BUTTON_CELL := &"CellButton"
## Resposta do diálogo: uma linha do caderno (só no tema do papel).
const BUTTON_RESPONSE := &"ResponseButton"
# Barras.
const BAR_HEALTH := &"HealthBar"
const BAR_HEALTH_LOW := &"HealthLowBar"
const BAR_VIGOR := &"VigorBar"
const BAR_ENERGY := &"EnergyBar"


static func font(role: String) -> Font:
	return load(FONT_DIR + role + ".tres") as Font


static func box(bg: Color, border: Color, width: int, margin_x: int, margin_y: int, shadow: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(T.RADIUS)
	## Pixel art: canto e sombra duros, sem desfoque.
	style.anti_aliasing = false
	style.content_margin_left = margin_x
	style.content_margin_right = margin_x
	style.content_margin_top = margin_y
	style.content_margin_bottom = margin_y
	if shadow:
		style.shadow_color = T.scrim(0.5)
		style.shadow_size = 1
		style.shadow_offset = Vector2(1, 1)
	return style


## Anel de foco de 2 px em star-gold, com o topo 1 px abaixo (o "leve deslocamento").
## Nada sai do retângulo do botão: numa lista que rola o que sobra é cortado.
static func focus_box() -> StyleBoxFlat:
	var style := box(Color(0, 0, 0, 0), T.STAR_GOLD, T.FOCUS_WIDTH, 0, 0)
	style.draw_center = false
	style.expand_margin_top = -1
	return style


static func _label(theme: Theme, variation: StringName, color: Color, role: String = "", size: int = 0) -> void:
	theme.set_type_variation(variation, &"Label")
	theme.set_color("font_color", variation, color)
	if role != "":
		theme.set_font("font", variation, font(role))
		theme.set_font_size("font_size", variation, size)


static func _panel(theme: Theme, variation: StringName, style: StyleBox) -> void:
	theme.set_type_variation(variation, &"PanelContainer")
	theme.set_stylebox("panel", variation, style)


## Botão com todos os estados: fundo e borda por estado e a cor do texto.
static func _button(theme: Theme, type: StringName, bg: Color, border: Color, hover_bg: Color, text: Color, accent: Color, muted: Color, margin_x: int, margin_y: int) -> void:
	theme.set_stylebox("normal", type, box(bg, border, 1, margin_x, margin_y))
	theme.set_stylebox("hover", type, box(hover_bg, border, 1, margin_x, margin_y))
	theme.set_stylebox("pressed", type, box(hover_bg, T.STAR_GOLD_DEEP, 1, margin_x, margin_y))
	theme.set_stylebox("disabled", type, box(Color(bg, 0.5), Color(border, 0.5), 1, margin_x, margin_y))
	theme.set_stylebox("focus", type, focus_box())
	theme.set_color("font_color", type, text)
	theme.set_color("font_hover_color", type, accent)
	theme.set_color("font_focus_color", type, accent)
	theme.set_color("font_pressed_color", type, accent)
	theme.set_color("font_hover_pressed_color", type, accent)
	theme.set_color("font_disabled_color", type, muted)


static func _containers(theme: Theme) -> void:
	theme.set_constant("separation", &"VBoxContainer", T.SPACE_2)
	theme.set_constant("separation", &"HBoxContainer", T.SPACE_2)
	for key in ["h_separation", "v_separation"]:
		theme.set_constant(key, &"GridContainer", T.SPACE_2)
		theme.set_constant(key, &"HFlowContainer", T.SPACE_2)
		theme.set_constant(key, &"VFlowContainer", T.SPACE_2)


static func _scrollbars(theme: Theme, track: Color, grabber: Color) -> void:
	for type in [&"VScrollBar", &"HScrollBar"]:
		theme.set_stylebox("scroll", type, box(track, track, 0, T.SPACE_1, T.SPACE_1))
		for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
			theme.set_stylebox(state, type, box(grabber, grabber, 0, T.SPACE_1, T.SPACE_1))


static func _bar(theme: Theme, variation: StringName, fill: Color) -> void:
	theme.set_type_variation(variation, &"ProgressBar")
	theme.set_stylebox("fill", variation, box(fill, fill, 0, 0, 0))


static func build_night() -> Theme:
	var theme := Theme.new()
	theme.default_font = font("body")
	theme.default_font_size = T.FONT_BODY
	_containers(theme)
	_scrollbars(theme, T.NIGHT_900, T.NIGHT_500)

	theme.set_color("font_color", &"Label", T.TEXT_LIGHT)
	theme.set_constant("line_spacing", &"Label", 1)
	_label(theme, LABEL_TITLE, T.STAR_GOLD, "title", T.FONT_TITLE)
	_label(theme, LABEL_HINT, T.MUTED, "label", T.FONT_LABEL)
	_label(theme, LABEL_MUTED, T.MUTED)
	_label(theme, LABEL_ACCENT, T.STAR_GOLD)
	_label(theme, LABEL_NUMERIC, T.TEXT_LIGHT, "numeric", T.FONT_NUMERIC)
	_label(theme, LABEL_DICE, T.TEXT_LIGHT, "dice", T.FONT_DICE)
	_label(theme, LABEL_HUD, T.TEXT_LIGHT)
	_label(theme, LABEL_HUD_HINT, T.TEXT_LIGHT, "label", T.FONT_LABEL)
	for variation in [LABEL_HUD, LABEL_HUD_HINT]:
		theme.set_stylebox("normal", variation, box(Color(T.NIGHT_900, 0.85), Color(T.NIGHT_500, 0.85), 1, T.SPACE_2, T.SPACE_1))
	theme.set_color("default_color", &"RichTextLabel", T.TEXT_LIGHT)

	for type in [&"Button", &"OptionButton", &"CheckButton", &"CheckBox", &"MenuButton"]:
		_button(theme, type, T.NIGHT_700, T.NIGHT_500, T.NIGHT_500, T.TEXT_LIGHT, T.STAR_GOLD, T.MUTED, T.SPACE_3, T.SPACE_2 - 1)
	for variation in [BUTTON_TAB, BUTTON_TAB_ACTIVE, BUTTON_ROW, BUTTON_SMALL]:
		theme.set_type_variation(variation, &"Button")
	_button(theme, BUTTON_TAB, T.NIGHT_900, T.NIGHT_500, T.NIGHT_500, T.MUTED, T.STAR_GOLD, T.MUTED, T.SPACE_3, T.SPACE_1)
	_button(theme, BUTTON_TAB_ACTIVE, T.STAR_GOLD, T.STAR_GOLD_DEEP, T.STAR_GOLD, T.INK, T.INK, T.INK_SOFT, T.SPACE_3, T.SPACE_1)
	## A aba escolhida pode estar desabilitada (bolsa): continua dourada.
	theme.set_stylebox("disabled", BUTTON_TAB_ACTIVE, theme.get_stylebox("normal", BUTTON_TAB_ACTIVE))
	theme.set_color("font_disabled_color", BUTTON_TAB_ACTIVE, T.INK)
	_button(theme, BUTTON_ROW, T.NIGHT_700, T.NIGHT_500, T.NIGHT_500, T.TEXT_LIGHT, T.STAR_GOLD, T.MUTED, T.SPACE_2, T.SPACE_1 - 1)
	_button(theme, BUTTON_SMALL, T.NIGHT_700, T.NIGHT_500, T.NIGHT_500, T.TEXT_LIGHT, T.STAR_GOLD, T.MUTED, T.SPACE_2, 0)
	theme.set_font_size("font_size", BUTTON_SMALL, T.FONT_LABEL)

	theme.set_stylebox("panel", &"PanelContainer", box(T.NIGHT_700, T.NIGHT_500, 1, T.SPACE_3, T.SPACE_3, true))
	theme.set_stylebox("panel", &"Panel", box(T.NIGHT_700, T.NIGHT_500, 1, 0, 0, true))
	_panel(theme, PANEL_SCREEN, box(T.NIGHT_900, T.STAR_GOLD, T.FOCUS_WIDTH, T.SPACE_3, T.SPACE_3, true))
	_panel(theme, PANEL_REACTION, box(T.NIGHT_900, T.REACTION, T.FOCUS_WIDTH, T.SPACE_3, T.SPACE_2, true))
	_panel(theme, PANEL_HUD, box(Color(T.NIGHT_900, 0.85), Color(T.NIGHT_500, 0.85), 1, T.SPACE_2, T.SPACE_1))
	_panel(theme, PANEL_PAPER, box(T.PAPER, T.PAPER_SHADE, T.FOCUS_WIDTH, T.SPACE_3, T.SPACE_3, true))
	_panel(theme, PANEL_NAMEPLATE, box(T.STAR_GOLD, T.STAR_GOLD_DEEP, 1, T.SPACE_3, 0))
	theme.set_stylebox("focus", &"ScrollContainer", focus_box())

	var slot := box(T.NIGHT_900, T.NIGHT_500, 1, T.SPACE_2, T.SPACE_1)
	theme.set_stylebox("normal", &"LineEdit", slot)
	theme.set_stylebox("read_only", &"LineEdit", slot)
	theme.set_stylebox("focus", &"LineEdit", focus_box())
	theme.set_color("font_color", &"LineEdit", T.TEXT_LIGHT)
	theme.set_color("font_placeholder_color", &"LineEdit", T.MUTED)
	theme.set_color("caret_color", &"LineEdit", T.STAR_GOLD)

	theme.set_stylebox("panel", &"PopupMenu", box(T.NIGHT_700, T.NIGHT_500, 1, T.SPACE_2, T.SPACE_2))
	theme.set_stylebox("hover", &"PopupMenu", box(T.NIGHT_500, T.STAR_GOLD, 1, 0, 0))
	theme.set_color("font_color", &"PopupMenu", T.TEXT_LIGHT)
	theme.set_color("font_hover_color", &"PopupMenu", T.STAR_GOLD)
	## Item que não pode ser escolhido (ex.: atributo repetido na criação).
	theme.set_color("font_disabled_color", &"PopupMenu", T.MUTED)
	theme.set_stylebox("panel", &"TooltipPanel", box(T.NIGHT_900, T.NIGHT_500, 1, T.SPACE_2, T.SPACE_1))
	theme.set_color("font_color", &"TooltipLabel", T.TEXT_LIGHT)

	theme.set_stylebox("background", &"ProgressBar", box(T.NIGHT_900, T.NIGHT_500, 1, 0, 0))
	theme.set_stylebox("fill", &"ProgressBar", box(T.VIGOR, T.VIGOR, 0, 0, 0))
	theme.set_font_size("font_size", &"ProgressBar", T.FONT_LABEL)
	_bar(theme, BAR_HEALTH, T.HEALTH)
	_bar(theme, BAR_HEALTH_LOW, T.HEALTH_LOW)
	_bar(theme, BAR_VIGOR, T.VIGOR)
	_bar(theme, BAR_ENERGY, T.ENERGY)

	var line := StyleBoxLine.new()
	line.color = T.NIGHT_500
	line.thickness = 1
	theme.set_stylebox("separator", &"HSeparator", line)
	_leather(theme)
	_toggles_and_sliders(theme, T.TEXT_LIGHT, T.NIGHT_900, T.STAR_GOLD, T.NIGHT_500)
	return theme


## Caixa e controle deslizante (Story 9.9), em pixel art: os mesmos desenhos nos
## dois fundos, com as cores de cada um. O foco da caixa é o anel do botão; o do
## controle acende o trilho preenchido e o pegador.
static func _toggles_and_sliders(theme: Theme, border: Color, back: Color, mark: Color, track: Color) -> void:
	for state: String in ["checked", "checked_disabled", "unchecked", "unchecked_disabled"]:
		var alpha := 0.5 if state.ends_with("disabled") else 1.0
		theme.set_icon(state, &"CheckBox", _box_icon(Color(border, alpha), Color(back, alpha),
				Color(mark, alpha), state.begins_with("checked")))
	theme.set_constant("h_separation", &"CheckBox", T.SPACE_2)
	var rail := box(track, track, 0, 0, 0)
	rail.content_margin_top = T.SPACE_1
	rail.content_margin_bottom = T.SPACE_1
	theme.set_stylebox("slider", &"HSlider", rail)
	var filled := rail.duplicate() as StyleBoxFlat
	filled.bg_color = border
	theme.set_stylebox("grabber_area", &"HSlider", filled)
	var lit := rail.duplicate() as StyleBoxFlat
	lit.bg_color = mark
	theme.set_stylebox("grabber_area_highlight", &"HSlider", lit)
	theme.set_icon("grabber", &"HSlider", _grabber_icon(border, back))
	theme.set_icon("grabber_highlight", &"HSlider", _grabber_icon(mark, back))
	theme.set_icon("grabber_disabled", &"HSlider", _grabber_icon(Color(border, 0.5), back))


static func _box_icon(border: Color, back: Color, mark: Color, checked: bool) -> ImageTexture:
	var image := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	image.fill(border)
	image.fill_rect(Rect2i(2, 2, 8, 8), back)
	if checked:
		image.fill_rect(Rect2i(3, 3, 6, 6), mark)
	return ImageTexture.create_from_image(image)


static func _grabber_icon(color: Color, edge: Color) -> ImageTexture:
	var image := Image.create(7, 13, false, Image.FORMAT_RGBA8)
	image.fill(edge)
	image.fill_rect(Rect2i(1, 1, 5, 11), color)
	return ImageTexture.create_from_image(image)


## O couro é o mesmo de noite e sobre o papel: cor e anel de foco próprios, para
## o foco aparecer no couro (claro) e na casa de papel (tinta).
static func _leather(theme: Theme) -> void:
	_panel(theme, PANEL_LEATHER, box(T.LEATHER, T.LEATHER_DEEP, T.FOCUS_WIDTH, T.SPACE_3, T.SPACE_3, true))
	for variation in [BUTTON_POCKET, BUTTON_POCKET_ACTIVE, BUTTON_CELL]:
		theme.set_type_variation(variation, &"Button")
	_button(theme, BUTTON_POCKET, T.LEATHER_LIGHT, T.LEATHER_DEEP, T.LEATHER, T.TEXT_LIGHT, T.TEXT_LIGHT, T.PAPER_SHADE, T.SPACE_2, T.SPACE_1)
	_button(theme, BUTTON_POCKET_ACTIVE, T.STAR_GOLD, T.LEATHER_DEEP, T.STAR_GOLD, T.INK, T.INK, T.INK_SOFT, T.SPACE_2, T.SPACE_1)
	_button(theme, BUTTON_CELL, T.PAPER, T.LEATHER_DEEP, T.PAPER_HOVER, T.INK, T.INK, T.INK_SOFT, T.SPACE_1, 1)
	theme.set_stylebox("disabled", BUTTON_CELL, box(T.PAPER_SHADE, T.LEATHER_DEEP, 1, T.SPACE_1, 1))
	theme.set_constant("h_separation", BUTTON_CELL, 0)
	var ring := focus_box()
	ring.border_color = T.TEXT_LIGHT
	theme.set_stylebox("focus", BUTTON_POCKET, ring)
	var ink_ring := focus_box()
	ink_ring.border_color = T.INK
	theme.set_stylebox("focus", BUTTON_POCKET_ACTIVE, ink_ring)
	theme.set_stylebox("focus", BUTTON_CELL, ink_ring)


## Só cor e superfície: tamanho e fonte continuam os do tema do projeto. Cada
## variação de Label do tema noturno precisa da cor de tinta aqui, senão o texto
## claro cairia sobre o papel.
static func build_paper() -> Theme:
	var theme := Theme.new()
	_scrollbars(theme, T.PAPER_SHADE, T.INK_SOFT)
	theme.set_color("font_color", &"Label", T.INK)
	for variation in [LABEL_TITLE, LABEL_ACCENT, LABEL_NUMERIC, LABEL_DICE]:
		theme.set_type_variation(variation, &"Label")
		theme.set_color("font_color", variation, T.INK)
	for variation in [LABEL_HINT, LABEL_MUTED]:
		theme.set_type_variation(variation, &"Label")
		theme.set_color("font_color", variation, T.INK_SOFT)
	theme.set_color("default_color", &"RichTextLabel", T.INK)
	for type in [&"Button", &"OptionButton", &"CheckButton", &"CheckBox", &"MenuButton"]:
		_button(theme, type, T.PAPER_SHADE, T.INK_SOFT, T.PAPER_HOVER, T.INK, T.INK, T.INK_SOFT, T.SPACE_3, T.SPACE_2 - 1)
	for variation in [BUTTON_TAB, BUTTON_TAB_ACTIVE, BUTTON_ROW, BUTTON_SMALL]:
		theme.set_type_variation(variation, &"Button")
	_button(theme, BUTTON_TAB, T.PAPER_SHADE, T.INK_SOFT, T.PAPER_HOVER, T.INK, T.INK, T.INK_SOFT, T.SPACE_3, T.SPACE_1)
	_button(theme, BUTTON_TAB_ACTIVE, T.STAR_GOLD, T.INK_SOFT, T.STAR_GOLD, T.INK, T.INK, T.INK_SOFT, T.SPACE_3, T.SPACE_1)
	_button(theme, BUTTON_ROW, T.PAPER_SHADE, T.INK_SOFT, T.PAPER_HOVER, T.INK, T.INK, T.INK_SOFT, T.SPACE_2, T.SPACE_1 - 1)
	_button(theme, BUTTON_SMALL, T.PAPER_SHADE, T.INK_SOFT, T.PAPER_HOVER, T.INK, T.INK, T.INK_SOFT, T.SPACE_2, 0)
	theme.set_font_size("font_size", BUTTON_SMALL, T.FONT_LABEL)
	theme.set_stylebox("panel", &"PanelContainer", box(T.PAPER, T.PAPER_SHADE, T.FOCUS_WIDTH, T.SPACE_3, T.SPACE_3, true))
	theme.set_type_variation(PANEL_BOOK, &"Panel")
	theme.set_stylebox("panel", PANEL_BOOK, box(T.PAPER, T.PAPER_SHADE, T.FOCUS_WIDTH, 0, 0))
	## O dourado some sobre o papel e sobre a linha escolhida: aqui o foco é tinta.
	var ring := focus_box()
	ring.border_color = T.INK
	theme.set_stylebox("focus", &"ScrollContainer", ring)
	for type in [&"Button", &"OptionButton", &"CheckButton", &"CheckBox", &"MenuButton", BUTTON_TAB, BUTTON_TAB_ACTIVE, BUTTON_ROW, BUTTON_SMALL]:
		theme.set_stylebox("focus", type, ring)
		theme.set_stylebox("disabled", type, box(T.PAPER, T.PAPER_SHADE, 1, T.SPACE_2, T.SPACE_1 - 1))
	var line := StyleBoxLine.new()
	line.color = T.PAPER_SHADE
	line.thickness = 1
	theme.set_stylebox("separator", &"HSeparator", line)
	_leather(theme)
	_responses(theme)
	## Sobre o papel o dourado some: marca e pegador em foco em tinta, trilho na sombra.
	_toggles_and_sliders(theme, T.INK_SOFT, T.PAPER, T.INK, T.PAPER_SHADE)
	return theme


## Linhas do caderno: papel, um risco embaixo e a tinta. O anel dourado sozinho
## some no papel, então o foco leva contorno de tinta e uma barra à esquerda.
static func _responses(theme: Theme) -> void:
	theme.set_type_variation(BUTTON_RESPONSE, &"Button")
	var normal := box(T.PAPER, T.PAPER_SHADE, 0, T.SPACE_3, T.SPACE_1)
	normal.set_corner_radius_all(0)
	normal.border_width_bottom = 1
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = T.PAPER_HOVER
	for state: String in ["normal", "disabled"]:
		theme.set_stylebox(state, BUTTON_RESPONSE, normal)
	for state: String in ["hover", "pressed", "hover_pressed"]:
		theme.set_stylebox(state, BUTTON_RESPONSE, hover)
	var focus := box(Color(0, 0, 0, 0), T.INK, 1, 0, 0)
	focus.draw_center = false
	focus.border_width_left = 5
	theme.set_stylebox("focus", BUTTON_RESPONSE, focus)
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(color_name, BUTTON_RESPONSE, T.INK)