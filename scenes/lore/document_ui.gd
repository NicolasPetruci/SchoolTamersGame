extends "res://scenes/common/modal_screen.gd"
## A leitura de um documento (Story 10.6): o papel da aparência dele, o título, o
## texto com rolagem e o "Guardar". É a mesma tela no lugar em que se acha e na
## Biblioteca. Cima e baixo rolam (teclado e controle), como o analógico direito e
## a roda do mouse. Entra por preload.

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
const PaperSheet := preload("res://scenes/lore/paper_sheet.gd")
const DocumentText := preload("res://scenes/lore/document_text.gd")
const DocumentScript := preload("res://resources/document/lore_document_data.gd")

## Acima do Caderno e da loja (12), abaixo do diálogo (15).
const LAYER := 13
const PAPER_THEME := preload(UiTheme.PAPER_PATH)
const MAX_WIDTH := 460.0
const SCREEN_MARGIN := float(T.SPACE_3)
const SCROLL_STEP := 40

var _sheet: PaperSheet
var _page: VBoxContainer
var _scroll: ScrollContainer
var _column: VBoxContainer
var _title: Label
var _body: RichTextLabel
var _close: Button


func _init() -> void:
	super()
	layer = LAYER
	dim_alpha = 0.6


## `body` é BBCode. Sem efeito se já está aberta.
func open_with(title: String, body: String, style: DocumentScript.Style) -> void:
	if is_open():
		return
	_ensure_built()
	_title.text = title
	_body.text = body
	_sheet.set_style(style)
	open()


func open_document(doc: DocumentScript) -> void:
	open_with(DocumentText.title(doc), DocumentText.body(doc), doc.style)


func open_letter(title: String, letter: LetterState) -> void:
	open_with(title, DocumentText.letter_body(letter), DocumentText.letter_style(letter))


func title_text() -> String:
	return _title.text


## O texto que se lê, já sem a marcação.
func body_text() -> String:
	return _body.get_parsed_text()


func body_bbcode() -> String:
	return _body.text


func style() -> DocumentScript.Style:
	return _sheet.style


func sheet() -> Control:
	return _sheet


func scroll() -> ScrollContainer:
	return _scroll


func close_button() -> Button:
	return _close


func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_sheet = PaperSheet.new()
	_sheet.theme = PAPER_THEME
	## O clique direito no papel cancela, como no fundo.
	_sheet.gui_input.connect(_on_backdrop_gui_input)
	center.add_child(_sheet)
	_page = VBoxContainer.new()
	_page.mouse_filter = Control.MOUSE_FILTER_PASS
	_sheet.add_child(_page)
	_title = Label.new()
	_title.theme_type_variation = UiTheme.LABEL_TITLE
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.minimum_size_changed.connect(_fit_later)
	_page.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	StickScroll.attach(_scroll)
	_page.add_child(_scroll)
	_column = VBoxContainer.new()
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.mouse_filter = Control.MOUSE_FILTER_PASS
	_column.minimum_size_changed.connect(_fit_later)
	_scroll.add_child(_column)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	## O risco do nome raspado em tinta cheia (o padrão é meio transparente).
	_body.add_theme_constant_override("strikethrough_alpha", 100)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_column.add_child(_body)
	_close = make_button("")
	Loc.bind(_close, "DOCS.CLOSE")
	_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close.pressed.connect(close)
	_page.add_child(_close)
	link_focus([_close] as Array[Control])


func _on_opened() -> void:
	var view := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(T.BASE_SIZE)
	var margins: Array = PaperSheet.MARGINS[_sheet.style]
	var width: float = minf(MAX_WIDTH, view.x - 2.0 * SCREEN_MARGIN) - margins[0] - margins[2]
	_title.custom_minimum_size.x = width
	_scroll.custom_minimum_size.x = width
	## A folga é a barra de rolagem, para ela não cobrir o texto.
	_body.custom_minimum_size.x = width - 12.0
	_scroll.scroll_vertical = 0
	_fit_later()


func _first_focus() -> Control:
	return _close


func _handle_input(event: InputEvent) -> bool:
	if event.is_action(&"ui_accept"):
		if event.is_pressed() and not event.is_echo():
			close()
		return true
	if event.is_action(&"ui_up") or event.is_action(&"ui_down"):
		if event.is_pressed():
			_scroll.scroll_vertical += -SCROLL_STEP if event.is_action(&"ui_up") else SCROLL_STEP
		return true
	## Só há um botão: as setas não têm para onde ir, e o mapa por baixo não ouve nada.
	return event.is_action(&"ui_left") or event.is_action(&"ui_right") or event.is_action(&"toggle_bag") \
			or event.is_action(&"open_notebook") or event.is_action(&"interact") \
			or event.is_action(&"student_intervene")


func _fit_later() -> void:
	if is_inside_tree():
		_fit.call_deferred()


## A altura do papel acompanha o texto até o limite da janela: daí em diante rola.
func _fit() -> void:
	if not is_inside_tree():
		return
	var chrome := _sheet.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	var limit := get_viewport().get_visible_rect().size.y - 2.0 * SCREEN_MARGIN - chrome
	var height := floorf(clampf(_column.get_combined_minimum_size().y, 0.0, maxf(limit, 0.0)))
	if _scroll.custom_minimum_size.y != height:
		_scroll.custom_minimum_size.y = height
