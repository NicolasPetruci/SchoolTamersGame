class_name ChoiceDialog
extends CanvasLayer
## Diálogo de escolha do overworld (Story 4.3): um texto e 1 ou mais botões
## (ex.: "Sair da escola?" Sim/Não, ou um aviso com um "OK"). Montado em código.
## `chosen(index)` sai uma vez só, com -1 se o jogador cancelou (B/Esc), e o
## diálogo se libera sozinho. Segue as regras de "tela por cima de outra": o
## fundo pega o mouse (STOP), as teclas são lidas no _input e o foco fica em
## anel entre os botões.

## Índice do botão escolhido; -1 = cancelado.
signal chosen(index: int)

## Acima da bolsa (10), abaixo do repertório (20).
const LAYER := 15
## Grupos do overworld: o avatar não anda (player.gd) e o main.gd sabe que há
## um diálogo aberto (OVERWORLD_DIALOG_GROUP).
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"
const OVERWORLD_DIALOG_GROUP := &"overworld_dialog"
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const BACKDROP_COLOR := Color(T.NIGHT_900, 0.4)
const ItemIcon := preload("res://common/item_icon.gd")
## Largura máxima do texto (px): acima disso a linha quebra em vez de alargar o
## painel (ex.: TRAVEL.FAINTED). Recalculada a cada abertura.
const MAX_TEXT_WIDTH := 360.0

var _open := false
var _built := false
var _backdrop: ColorRect
var _label: Label
## Os desenhos do que se ganhou ou se entrega (Story 9.6), acima do texto.
var _icons: HBoxContainer
var _buttons_box: VBoxContainer
var _buttons: Array[Button] = []
var _previous_focus: Control


func _init() -> void:
	layer = LAYER


func _ready() -> void:
	if not _built:
		_build_ui()


## Mostra `text` com um botão por item de `options`.
func open(text: String, options: Array[String]) -> void:
	if not _built:
		_build_ui()
	_label.text = text
	show_icons([])
	_label.custom_minimum_size.x = minf(ceilf(_text_width(text)), MAX_TEXT_WIDTH)
	for button in _buttons:
		_buttons_box.remove_child(button)
		button.queue_free()
	_buttons.clear()
	for i in options.size():
		var button := _make_button(options[i])
		button.name = "Option%d" % i
		button.pressed.connect(_on_option_pressed.bind(i))
		_buttons_box.add_child(button)
		_buttons.append(button)
	_link_focus()
	if not _open and is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		var keep := owner_focus != null and not owner_focus.is_queued_for_deletion()
		_previous_focus = owner_focus if keep else null
	_open = true
	visible = true
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	add_to_group(OVERWORLD_DIALOG_GROUP)
	if is_inside_tree():
		## Nenhum botão da tela de baixo fica com foco (Enter não vaza).
		get_viewport().gui_release_focus()
		if not _buttons.is_empty():
			_buttons[0].grab_focus()


## Mostra os objetos de que o texto fala; chamar depois do open (lista vazia esconde).
func show_icons(textures: Array) -> void:
	for child in _icons.get_children():
		_icons.remove_child(child)
		child.queue_free()
	for texture: Texture2D in textures:
		_icons.add_child(ItemIcon.rect(texture))
	_icons.visible = not textures.is_empty()


## Os desenhos à mostra (para os testes).
func icons() -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	for child in _icons.get_children():
		result.append((child as TextureRect).texture)
	return result


func is_open() -> bool:
	return _open


## Fecha como cancelado (emite chosen(-1)), igual ao ui_cancel. Quem precisa
## tirar o diálogo da frente (ex.: a luta que começa) chama isto. Sem efeito se
## já fechou.
func cancel() -> void:
	_finish(-1)


## Botões, na ordem das opções (para os testes).
func buttons() -> Array[Button]:
	return _buttons


## Fundo escuro que pega o clique (para os testes).
func backdrop() -> Control:
	return _backdrop


func text() -> String:
	return _label.text if _label != null else ""


# --- Interno ---

## ui_cancel cancela; ui_accept aperta o botão com foco. As duas teclas são
## lidas aqui, antes da GUI, e engolidas para não chegarem à tela de baixo.
func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish(-1)
	elif event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		var focused := get_viewport().gui_get_focus_owner()
		var index := _buttons.find(focused)
		if index >= 0:
			_on_option_pressed(index)


## Largura do texto numa linha só, na fonte do Label (a mais larga das linhas).
func _text_width(content: String) -> float:
	var font := _label.get_theme_font("font")
	var font_size := _label.get_theme_font_size("font_size")
	var width := 0.0
	for line in content.split("\n"):
		width = maxf(width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return width


func _on_option_pressed(index: int) -> void:
	_finish(index)


## Fecha uma vez só: sai dos grupos, devolve o foco, avisa e se libera.
func _finish(index: int) -> void:
	if not _open:
		return
	_open = false
	visible = false
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	remove_from_group(OVERWORLD_DIALOG_GROUP)
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null
	chosen.emit(index)
	queue_free()


## Botões em anel: o foco não escapa para a tela de baixo. Com um botão só,
## ele aponta para si mesmo.
func _link_focus() -> void:
	var count := _buttons.size()
	for i in count:
		var control := _buttons[i]
		var prev := control.get_path_to(_buttons[(i - 1 + count) % count])
		var next := control.get_path_to(_buttons[(i + 1) % count])
		control.focus_neighbor_top = prev
		control.focus_neighbor_bottom = next
		control.focus_neighbor_left = prev
		control.focus_neighbor_right = next
		control.focus_previous = prev
		control.focus_next = next


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	## Mouse sobre o item equivale ao foco (EXPERIENCE.md, item de menu).
	button.mouse_entered.connect(button.grab_focus)
	return button


func _build_ui() -> void:
	_built = true
	_backdrop = ColorRect.new()
	_backdrop.color = BACKDROP_COLOR
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.theme_type_variation = UiTheme.PANEL_SCREEN
	center.add_child(panel)

	var column := VBoxContainer.new()
	panel.add_child(column)

	_icons = HBoxContainer.new()
	_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	_icons.visible = false
	column.add_child(_icons)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_label)

	_buttons_box = VBoxContainer.new()
	column.add_child(_buttons_box)
