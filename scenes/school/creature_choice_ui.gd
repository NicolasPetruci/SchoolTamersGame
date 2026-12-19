class_name CreatureChoiceUi
extends CanvasLayer
## Escolha da criatura que volta depois da punição (Story 4.6, FR38): a lista das
## confiscadas (nome, espécie e nível), um botão por criatura, e uma confirmação
## ("Fico com X. As outras N ficam confiscadas.") com "Voltar". `chosen(creature)`
## sai uma vez só e a tela se libera. Tela obrigatória: ui_cancel na lista é engolido
## e NÃO fecha; na confirmação volta à lista. Segue as regras de "tela por cima de
## outra": o fundo pega o mouse (STOP), as teclas são lidas no _input e o foco fica em
## anel entre os controles do passo.

## A criatura que volta, já confirmada.
signal chosen(creature: CreatureData)

## Telas do mapa: acima da bolsa (10), abaixo do diálogo (15).
const LAYER := 12
## O avatar não anda enquanto a tela está aberta (player.gd).
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"
## Cores da DESIGN.md.
const COLOR_BACKGROUND := Color("#141a2e")  ## night-900
const COLOR_TEXT := Color("#f2ecdd")        ## text-light
const COLOR_FOCUS := Color("#f2c14e")       ## star-gold
const BACKDROP_COLOR := Color(0, 0, 0, 0.6)
## Largura do painel (px): o texto longo quebra em vez de alargar. Recalculada a
## cada passo, pela mais larga das linhas.
const MAX_WIDTH := 520.0
const MIN_WIDTH := 280.0
## Folga do botão (borda interna) na conta da largura.
const BUTTON_PADDING := 40.0
## Respiro do painel até a borda da janela, para decidir se precisa rolar.
const SCREEN_MARGIN := 40.0

enum Step { LIST, CONFIRM }

var _step: Step = Step.LIST
var _open := false
var _built := false
var _creatures: Array[CreatureData] = []
var _picked := -1
var _backdrop: ColorRect
var _scroll: ScrollContainer
var _column: VBoxContainer
var _title: Label
var _list_box: VBoxContainer
var _creature_buttons: Array[Button] = []
var _confirm_label: Label
var _confirm_box: VBoxContainer
var _back: Button
var _confirm: Button
var _previous_focus: Control


func _init() -> void:
	layer = LAYER
	## Fechada até o open(): a tela não aparece sozinha ao entrar na árvore.
	visible = false


func _ready() -> void:
	if not _built:
		_build_ui()


## Abre a lista. Sem efeito se já está aberta ou sem criaturas.
func open(creatures: Array[CreatureData]) -> void:
	if _open or creatures.is_empty():
		return
	if not _built:
		_build_ui()
	_creatures = creatures.duplicate()
	if is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		var keep := owner_focus != null and not owner_focus.is_queued_for_deletion()
		_previous_focus = owner_focus if keep else null
	_open = true
	visible = true
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	if is_inside_tree():
		## Nenhum botão da tela de baixo fica com foco (Enter não vaza).
		get_viewport().gui_release_focus()
	_build_list()
	_show_list(0)


func is_open() -> bool:
	return _open


## Uma das criaturas está escolhida, esperando a confirmação.
func is_confirming() -> bool:
	return _step == Step.CONFIRM


## Os botões da lista, um por criatura, na ordem recebida (para os testes).
func creature_buttons() -> Array[Button]:
	return _creature_buttons


func confirm_button() -> Button:
	return _confirm


func back_button() -> Button:
	return _back


func title_text() -> String:
	return _title.text if _title != null else ""


func confirm_text() -> String:
	return _confirm_label.text if _confirm_label != null else ""


## Escolhe a criatura `index` da lista e pede a confirmação.
func pick(index: int) -> void:
	if not _open or _step != Step.LIST or index < 0 or index >= _creatures.size():
		return
	_picked = index
	_step = Step.CONFIRM
	_confirm_label.text = _confirm_message(_creatures[index])
	_list_box.visible = false
	_confirm_box.visible = true
	_fit_width()
	_link_focus(_confirm_controls(), _list_controls())
	if is_inside_tree():
		## O foco inicial é o "Voltar": um Enter a mais não confirma sem querer.
		_back.grab_focus()
	_fit_later()


## Volta da confirmação à lista, com o foco na criatura que estava escolhida.
func back_to_list() -> void:
	if not _open or _step != Step.CONFIRM:
		return
	_show_list(_picked)


## Confirma a criatura escolhida: emite uma vez só e se libera. Uma segunda chamada
## (no mesmo quadro, por exemplo) não faz nada.
func confirm() -> void:
	if not _open or _step != Step.CONFIRM or _picked < 0:
		return
	_open = false
	visible = false
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null
	var creature := _creatures[_picked]
	chosen.emit(creature)
	queue_free()


# --- Interno ---

## ui_accept aperta o botão com foco; ui_cancel volta da confirmação (na lista é
## engolido) e toggle_bag é engolido (o Espaço também é a bolsa). Lidas aqui, antes
## da GUI, para não chegarem à tela de baixo.
func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action(&"ui_accept"):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and is_ancestor_of(focused):
				(focused as Button).pressed.emit()
	elif event.is_action(&"ui_cancel") or event.is_action(&"toggle_bag"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
			back_to_list()


## "Nome, Espécie (Nv N)".
func _creature_text(creature: CreatureData) -> String:
	return tr("DETENTION.CHOICE_ROW").format({
		"name": creature.creature_name, "species": _species_name(creature), "level": creature.level})


## O nome da espécie traduzido, ou o da própria criatura se a chave não existe.
func _species_name(creature: CreatureData) -> String:
	if creature.species_id != &"":
		var key := "EGG.SPECIES_" + String(creature.species_id).to_upper()
		var text := tr(key)
		if text != key:
			return text
	return creature.species


func _confirm_message(creature: CreatureData) -> String:
	var others := _creatures.size() - 1
	var key := "DETENTION.CONFIRM_NONE"
	if others == 1:
		key = "DETENTION.CONFIRM_ONE"
	elif others > 1:
		key = "DETENTION.CONFIRM_MANY"
	return tr(key).format({"name": creature.creature_name, "n": others})


## Um botão por criatura (reconstruído a cada abertura).
func _build_list() -> void:
	for button in _creature_buttons:
		_list_box.remove_child(button)
		button.queue_free()
	_creature_buttons.clear()
	for i in _creatures.size():
		var button := _make_button(_creature_text(_creatures[i]))
		button.name = "Creature%d" % i
		button.pressed.connect(pick.bind(i))
		_list_box.add_child(button)
		_creature_buttons.append(button)
	_title.text = tr("DETENTION.CHOICE_TITLE")
	_back.text = tr("DETENTION.BACK")
	_confirm.text = tr("DETENTION.CONFIRM")


## Mostra a lista com o foco na criatura `index`.
func _show_list(index: int) -> void:
	_step = Step.LIST
	_picked = -1
	_confirm_box.visible = false
	_list_box.visible = true
	_fit_width()
	_link_focus(_list_controls(), _confirm_controls())
	if is_inside_tree() and not _creature_buttons.is_empty():
		_creature_buttons[clampi(index, 0, _creature_buttons.size() - 1)].grab_focus()
	_fit_later()


## Largura do painel: a mais larga das linhas, entre MIN_WIDTH e MAX_WIDTH. O que
## passar de MAX_WIDTH quebra.
func _fit_width() -> void:
	var width := _text_width(_title.text)
	if _step == Step.LIST:
		for button in _creature_buttons:
			width = maxf(width, _text_width(button.text) + BUTTON_PADDING)
	else:
		width = maxf(width, _text_width(_confirm_label.text))
	width = clampf(ceilf(width), MIN_WIDTH, MAX_WIDTH)
	_column.custom_minimum_size.x = width
	_scroll.custom_minimum_size.x = width


func _text_width(content: String) -> float:
	var font := _title.get_theme_font("font")
	var font_size := _title.get_theme_font_size("font_size")
	return font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## A rolagem só aparece se o conteúdo não cabe na janela. Adiado um quadro para o
## texto que quebra já ter a altura final.
func _fit_later() -> void:
	if is_inside_tree():
		_fit_height.call_deferred()


## A altura só é gravada se mudou, para não virar laço com o sinal da coluna.
func _fit_height() -> void:
	if not is_inside_tree() or _scroll == null:
		return
	var limit := get_viewport().get_visible_rect().size.y - SCREEN_MARGIN
	var height := minf(_column.get_combined_minimum_size().y, limit)
	if _scroll.custom_minimum_size.y != height:
		_scroll.custom_minimum_size.y = height


## Mede de novo quando a coluna muda de tamanho mínimo: a medida adiada pode ter
## sido feita com o texto que quebra ainda sem largura, e sem este sinal a altura
## enorme ficaria gravada.
func _on_column_minimum_size_changed() -> void:
	_fit_later()


func _list_controls() -> Array[Control]:
	var result: Array[Control] = []
	result.assign(_creature_buttons)
	return result


func _confirm_controls() -> Array[Control]:
	var result: Array[Control] = [_back, _confirm]
	return result


## Anel de foco só entre os controles do passo; os do outro passo apontam para dentro
## do anel, nunca para fora.
func _link_focus(ring: Array[Control], others: Array[Control]) -> void:
	if ring.is_empty():
		return
	var count := ring.size()
	for i in count:
		_link(ring[i], ring[(i - 1 + count) % count], ring[(i + 1) % count])
	for control in others:
		_link(control, ring[0], ring[0])


func _link(control: Control, prev: Control, next: Control) -> void:
	var prev_path := control.get_path_to(prev)
	var next_path := control.get_path_to(next)
	control.focus_neighbor_top = prev_path
	control.focus_neighbor_bottom = next_path
	control.focus_neighbor_left = prev_path
	control.focus_neighbor_right = next_path
	control.focus_previous = prev_path
	control.focus_next = next_path


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var focus_style := StyleBoxFlat.new()
	focus_style.draw_center = false
	focus_style.border_color = COLOR_FOCUS
	focus_style.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus_style)
	## Mouse sobre o item equivale ao foco (EXPERIENCE.md).
	button.mouse_entered.connect(button.grab_focus)
	return button


func _make_label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	return label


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
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BACKGROUND
	style.border_color = COLOR_FOCUS
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	panel.add_child(_scroll)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 8)
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.minimum_size_changed.connect(_on_column_minimum_size_changed)
	_scroll.add_child(_column)

	_title = _make_label(COLOR_TEXT)
	_column.add_child(_title)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 4)
	_column.add_child(_list_box)

	_confirm_box = VBoxContainer.new()
	_confirm_box.add_theme_constant_override("separation", 8)
	_confirm_box.visible = false
	_column.add_child(_confirm_box)
	_confirm_label = _make_label(COLOR_TEXT)
	_confirm_box.add_child(_confirm_label)
	_back = _make_button("")
	_back.name = "Back"
	_back.pressed.connect(back_to_list)
	_confirm_box.add_child(_back)
	_confirm = _make_button("")
	_confirm.name = "Confirm"
	_confirm.pressed.connect(confirm)
	_confirm_box.add_child(_confirm)
