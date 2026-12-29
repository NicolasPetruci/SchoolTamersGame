extends PanelContainer
## Menu do Intervir (Story 2.4, FR17; EXPERIENCE.md "Botão Intervir"): as 4
## skills ativas, Atacar, os itens de cura e Cancelar; depois, se preciso, a
## lista de alvos. Só mostra e avisa a escolha: as opções (texto, se dá para
## usar, alvos) e a regra vêm do combate/controlador.
##
## Jogável só com teclado/controle: os botões pegam foco (o primeiro
## habilitado ao abrir), setas/D-pad navegam, ui_accept escolhe e ui_cancel
## volta dos alvos para as opções ou fecha. Entra por preload (sem class_name).

const ItemIcon := preload("res://common/item_icon.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const MIN_WIDTH := 200.0

## Escolha feita. `option` é o Dictionary passado em open(); `target` é o
## valor do alvo escolhido (índice da unidade) ou -1 sem alvo.
signal action_chosen(option: Dictionary, target: int)
## O menu fechou (escolha, Cancelar ou ui_cancel).
signal closed

## Cada opção: {text: String, enabled: bool, targets: Array[{name, value}]}
## (targets vazio = sem alvo) + o que o combate precisar para montar o comando.
var _options: Array = []
var _pending: Dictionary = {}
var _open := false
var _built := false
var _title: Label
var _list: VBoxContainer
## Quem tinha o foco antes de abrir: volta para ele ao fechar.
var _previous_focus: Control
## Altura máxima da lista: passou disso, rola seguindo o foco.
var list_max_height := 250.0


func _ready() -> void:
	if not _built:
		_build_ui()
	visible = _open


## Mostra as opções e põe o foco na primeira habilitada.
func open(options: Array) -> void:
	if not _built:
		_build_ui()
	_options = options
	_pending = {}
	if not _open and is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		_previous_focus = owner_focus if owner_focus != null and not is_ancestor_of(owner_focus) else null
	_open = true
	visible = true
	_show_options()


## Troca as opções com o menu aberto (o estado mudou no meio do turno
## inimigo). Mantém o foco no mesmo índice; escolhendo alvo, relê os alvos da
## mesma opção ou volta para as opções se ela sumiu/desabilitou.
func update_options(options: Array) -> void:
	if not _open:
		return
	var focus_index := _focused_index()
	_options = options
	if is_choosing_target():
		var same := _find_same_option(_pending)
		if not same.is_empty() and same.get("enabled", false) and not same.get("targets", []).is_empty():
			_pending = same
			_show_targets(same.targets, focus_index)
			return
		_pending = {}
		focus_index = -1
	_show_options(focus_index)


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_clear_list()
	if is_instance_valid(_previous_focus) and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null
	closed.emit()


func is_open() -> bool:
	return _open


## Mostrando a lista de alvos de uma opção (e não as opções).
func is_choosing_target() -> bool:
	return not _pending.is_empty()


# --- API de teste ---

func option_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	if _list == null:
		return buttons
	for child in _list.get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child)
	return buttons


func title_text() -> String:
	return _title.text


## Como apertar o botão `index` da lista atual (opção ou alvo).
func press(index: int) -> void:
	var buttons := option_buttons()
	if index >= 0 and index < buttons.size() and not buttons[index].disabled:
		buttons[index].pressed.emit()


# --- Interno ---

func _unhandled_input(event: InputEvent) -> void:
	if not _open or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if is_choosing_target():
		_pending = {}
		_show_options()
	else:
		close()


func _show_options(focus_index: int = -1) -> void:
	_clear_list()
	_title.text = tr("COMBAT.STUDENT.MENU_TITLE")
	for option: Dictionary in _options:
		var button := _add_button(option.get("text", ""), not option.get("enabled", false))
		button.pressed.connect(_on_option_pressed.bind(option))
		## Story 9.6: a opção de item leva o desenho dele.
		if option.has("icon"):
			ItemIcon.apply(button, option["icon"])
	var cancel := _add_button(tr("COMBAT.STUDENT.CANCEL"), false)
	cancel.pressed.connect(close)
	_link_focus()
	_focus_at(focus_index)


func _on_option_pressed(option: Dictionary) -> void:
	var targets: Array = option.get("targets", [])
	if targets.is_empty():
		_choose(option, -1)
	elif targets.size() == 1:
		_choose(option, int(targets[0].value))
	else:
		_pending = option
		_show_targets(targets)


func _show_targets(targets: Array, focus_index: int = -1) -> void:
	_clear_list()
	_title.text = tr("COMBAT.STUDENT.CHOOSE_TARGET")
	for target: Dictionary in targets:
		var button := _add_button(String(target.name), false)
		button.pressed.connect(_choose.bind(_pending, int(target.value)))
	var back := _add_button(tr("COMBAT.STUDENT.BACK"), false)
	back.pressed.connect(func() -> void:
		_pending = {}
		_show_options())
	_link_focus()
	_focus_at(focus_index)


func _choose(option: Dictionary, target: int) -> void:
	_pending = {}
	action_chosen.emit(option, target)
	close()


func _add_button(text: String, disabled: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = disabled
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	## Nome, custo e motivo inteiros: quebram a linha em vez de sair do menu.
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.focus_mode = Control.FOCUS_ALL
	button.theme_type_variation = UiTheme.BUTTON_ROW
	_list.add_child(button)
	return button


## Foco no botão `index` se estiver habilitado; senão no primeiro habilitado
## (Cancelar/Voltar no pior caso). Fora da árvore (teste sem cena) não há foco.
func _focus_at(index: int = -1) -> void:
	if not is_inside_tree():
		return
	var buttons := option_buttons()
	if index >= 0 and index < buttons.size() and not buttons[index].disabled:
		buttons[index].grab_focus()
		return
	for button in buttons:
		if not button.disabled:
			button.grab_focus()
			return


func _focused_index() -> int:
	if not is_inside_tree():
		return -1
	return option_buttons().find(get_viewport().gui_get_focus_owner())


## Setas/D-pad e Tab ficam dentro do menu: cima/baixo dão a volta na lista,
## esquerda/direita não saem (o foco não escapa para a barra de ações/grade).
func _link_focus() -> void:
	var buttons := option_buttons()
	var count := buttons.size()
	for i in count:
		var button := buttons[i]
		var self_path := button.get_path_to(button)
		var prev := button.get_path_to(buttons[(i - 1 + count) % count])
		var next := button.get_path_to(buttons[(i + 1) % count])
		button.focus_neighbor_top = prev
		button.focus_neighbor_bottom = next
		button.focus_previous = prev
		button.focus_next = next
		button.focus_neighbor_left = self_path
		button.focus_neighbor_right = self_path


## A mesma opção na lista nova (mesmo id, ação e skill/item).
func _find_same_option(option: Dictionary) -> Dictionary:
	for candidate: Dictionary in _options:
		if candidate.get("id") == option.get("id") and candidate.get("skill_id") == option.get("skill_id") and candidate.get("item") == option.get("item"):
			return candidate
	return {}


func _clear_list() -> void:
	if _list == null:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()


func _build_ui() -> void:
	_built = true
	custom_minimum_size = Vector2(MIN_WIDTH, 0)

	var column := VBoxContainer.new()
	add_child(column)

	_title = Label.new()
	_title.theme_type_variation = UiTheme.LABEL_ACCENT
	column.add_child(_title)

	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.minimum_size_changed.connect(func() -> void:
		scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, list_max_height))
	scroll.add_child(_list)