extends "res://scenes/common/modal_screen.gd"
## Ensinar um ataque com o Pergaminho de Conhecimento (Story 7.4), por cima do
## Caderno: quem aprende, qual ataque, o que esquecer (lista cheia) e a
## confirmação. Voltar em qualquer passo não gasta nada. A regra é do
## ScrollLearning; esta tela só mostra e encaminha.

## Sai quando o ataque é aprendido, antes de a tela fechar, com a frase do resultado.
signal learned(message: String)

enum Step { CREATURE, ATTACK, FORGET, CONFIRM }

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const CreatureSheet := preload("res://scenes/bag_ui/creature_sheet.gd")

## Acima do Caderno (12), abaixo do diálogo (15).
const LAYER := 14
const COLOR_BACKGROUND := T.NIGHT_900  ## night-900
const COLOR_TEXT := T.TEXT_LIGHT        ## text-light
const COLOR_MUTED := T.MUTED       ## muted
const MAX_WIDTH := 560.0
## Respiro do painel até a borda da janela.
const SCREEN_MARGIN := 12.0

var step := Step.CREATURE

var _data: PlayerData
var _item: ItemData
var _creature: CreatureData
var _attack := -1
var _forget := -1
var _column: VBoxContainer
var _title: Label
## O desenho do pergaminho (Story 9.6).
var _item_icon: TextureRect
var _detail: Label
var _scroll: ScrollContainer
var _rows_box: VBoxContainer
var _message: Label
var _back: Button
var _confirm: Button


func _init() -> void:
	super()
	layer = LAYER


func open_for(data: PlayerData, item: ItemData) -> void:
	_data = data
	_item = item
	open()


# --- API (testes) ---

func rows() -> Array[Button]:
	var buttons: Array[Button] = []
	if _rows_box != null:
		for child in _rows_box.get_children():
			if child is Button and not child.is_queued_for_deletion():
				buttons.append(child)
	return buttons


func title_text() -> String:
	return _title.text


func detail_text() -> String:
	return _detail.text


func message_text() -> String:
	return _message.text


## "Fechar" no primeiro passo, "Voltar" nos outros.
func back_button() -> Button:
	return _back


func confirm_button() -> Button:
	return _confirm


## Escolhe a linha `index` do passo atual. Linha recusada não faz nada.
func pick(index: int) -> void:
	var buttons := rows()
	if not is_open() or index < 0 or index >= buttons.size() or buttons[index].disabled:
		return
	match step:
		Step.CREATURE:
			_creature = _data.inventory.tamed_creatures[index]
			_show(Step.ATTACK)
		Step.ATTACK:
			_attack = index
			_show(Step.FORGET if ScrollLearning.needs_forget(_creature) else Step.CONFIRM)
		Step.FORGET:
			_forget = index
			_show(Step.CONFIRM)


func confirm() -> void:
	if not is_open() or step != Step.CONFIRM:
		return
	var attack_name := ScrollLearning.attacks_of(_item)[_attack].attack_name
	var problem := ScrollLearning.learn(_data, _item, _creature, _attack, _forget)
	if problem != "":
		_show(Step.CREATURE)
		_say(tr(problem))
		return
	learned.emit(tr("SCROLL.DONE").format({"name": Loc.t(_creature.creature_name), "attack": attack_name}))
	close()


## Um passo para trás, com o foco na linha escolhida antes; no primeiro, fecha.
func back() -> void:
	if not is_open():
		return
	match step:
		Step.CREATURE:
			close()
		Step.ATTACK:
			_show(Step.CREATURE, _data.inventory.tamed_creatures.find(_creature))
		Step.FORGET:
			_show(Step.ATTACK, _attack)
		Step.CONFIRM:
			if _forget >= 0:
				_show(Step.FORGET, _forget)
			else:
				_show(Step.ATTACK, _attack)


# --- Ganchos da ModalScreen ---

func _on_opened() -> void:
	_creature = null
	_show(Step.CREATURE)


func _on_cancel() -> void:
	back()


## As teclas do mapa e das abas não passam para baixo.
func _handle_input(event: InputEvent) -> bool:
	for action: StringName in [&"open_notebook", &"interact", &"student_intervene"]:
		if event.is_action(action) and not event.is_action(&"ui_accept"):
			return true
	return false


# --- Desenho ---

func _show(next: Step, focus_index: int = 0) -> void:
	step = next
	if step == Step.CREATURE:
		_attack = -1
	if step != Step.CONFIRM and step != Step.FORGET:
		_forget = -1
	for child in _rows_box.get_children():
		_rows_box.remove_child(child)
		child.queue_free()
	_detail.text = ""
	_say("")
	_item_icon.texture = ItemIcon.of(_item)
	_item_icon.visible = step == Step.CREATURE or step == Step.CONFIRM
	match step:
		Step.CREATURE:
			_title.text = tr("SCROLL.TITLE_CREATURE").format({"item": Loc.t(_item.item_name)})
			_detail.text = Loc.t(_item.description)
			_build_creatures()
		Step.ATTACK:
			_title.text = tr("SCROLL.TITLE_ATTACK").format({"name": Loc.t(_creature.creature_name)})
			_build_attacks()
		Step.FORGET:
			_title.text = tr("SCROLL.TITLE_FORGET").format({"name": Loc.t(_creature.creature_name), "max": CreatureData.MAX_ATTACKS})
			_forget = -1
			for attack in _creature.attacks:
				_add_row(_attack_text(attack, false), false)
		Step.CONFIRM:
			_title.text = Loc.t(_item.item_name)
			var attack := ScrollLearning.attacks_of(_item)[_attack]
			var key := "SCROLL.CONFIRM_LEARN" if _forget < 0 else "SCROLL.CONFIRM_FORGET"
			_say(tr(key).format({"name": Loc.t(_creature.creature_name), "attack": Loc.t(attack.attack_name),
					"old": "" if _forget < 0 else Loc.t(_creature.attacks[_forget].attack_name)}))
	_detail.visible = _detail.text != ""
	_scroll.visible = step != Step.CONFIRM
	_scroll.scroll_vertical = 0
	_back.text = tr("COMMON.CLOSE" if step == Step.CREATURE else "BAG_PAGE.BACK")
	_confirm.text = tr("SCROLL.LEARN")
	_confirm.visible = step == Step.CONFIRM
	var ring: Array[Control] = []
	var buttons := rows()
	for button in buttons:
		if not button.disabled:
			ring.append(button)
	ring.append(_back)
	if step == Step.CONFIRM:
		ring.append(_confirm)
	link_focus(ring)
	_fit_later()
	if is_inside_tree() and is_open():
		## Na confirmação o foco é o "Voltar": um Enter a mais não gasta sem querer.
		var target: Control = ring[0]
		if focus_index >= 0 and focus_index < buttons.size() and not buttons[focus_index].disabled:
			target = buttons[focus_index]
		target.grab_focus()


func _build_creatures() -> void:
	if _data == null or _data.inventory == null or _data.inventory.tamed_creatures.is_empty():
		_say(tr("BAG_PAGE.NO_TEAM"))
		return
	for creature in _data.inventory.tamed_creatures:
		var text := tr("SCROLL.CREATURE_ROW").format({"name": Loc.t(creature.creature_name),
				"level": creature.level, "n": creature.attacks.size(), "max": CreatureData.MAX_ATTACKS})
		var problem := ScrollLearning.creature_error(_item, creature)
		if problem != "":
			text += "\n" + tr(problem)
		_add_row(text, problem != "")


func _build_attacks() -> void:
	for attack in ScrollLearning.attacks_of(_item):
		var text := _attack_text(attack, true)
		var problem := ScrollLearning.attack_error(_creature, attack)
		if problem != "":
			text += "\n" + tr(problem).format({"resource": CreatureSheet.cost_name(attack.cost_type),
					"amount": attack.cost_amount})
		_add_row(text, problem != "")


## Nome, custo, dano, alcance e se é em área; a descrição só na hora de escolher
## o que aprender.
func _attack_text(attack: AttackData, described: bool) -> String:
	var cost := CreatureSheet.cost_name(attack.cost_type)
	if attack.cost_type != AttackData.CostType.NENHUM:
		cost = tr("SCROLL.COST").format({"amount": attack.cost_amount, "resource": cost})
	var text := tr("SCROLL.ATTACK_ROW").format({"name": Loc.t(attack.attack_name), "cost": cost,
			"die": attack.damage_dice, "attribute": CreatureSheet.attribute_name(attack.attribute_used),
			"range": attack.range_squares, "area": tr("SCROLL.AREA") if attack.is_area_effect else ""})
	if described and attack.description != "":
		text += "\n" + Loc.t(attack.description)
	return text


## Linha recusada fica fora do anel e não pega foco nem pelo mouse.
func _add_row(text: String, refused: bool) -> void:
	var index := rows().size()
	var button := make_button(text, not refused)
	button.name = "Entry%d" % index
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.disabled = refused
	if refused:
		button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(pick.bind(index))
	_rows_box.add_child(button)


## Sem mensagem a linha some, para não sobrar um vão no painel.
func _say(text: String) -> void:
	_message.text = text
	_message.visible = text != ""


## Adiado um quadro para o texto que quebra já ter largura.
func _fit_later() -> void:
	if is_inside_tree():
		_fit.call_deferred()


## Largura pela janela; a lista ocupa o que sobra de altura e rola o resto, com o
## título e os botões sempre à vista.
func _fit() -> void:
	if not is_inside_tree():
		return
	var viewport := get_viewport().get_visible_rect().size
	_column.custom_minimum_size.x = minf(MAX_WIDTH, viewport.x - 4.0 * SCREEN_MARGIN)
	var chrome := _column.get_combined_minimum_size().y
	if _scroll.visible:
		chrome -= _scroll.get_combined_minimum_size().y
	var height := minf(_rows_box.get_combined_minimum_size().y,
			maxf(0.0, viewport.y - chrome - 4.0 * SCREEN_MARGIN))
	if _scroll.custom_minimum_size.y != height:
		_scroll.custom_minimum_size.y = height


func _make_label(variation: StringName) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = variation
	label.minimum_size_changed.connect(_fit_later)
	return label


func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = UiTheme.PANEL_SCREEN
	center.add_child(panel)
	_column = VBoxContainer.new()
	panel.add_child(_column)
	_title = _make_label(UiTheme.LABEL_ACCENT)
	_column.add_child(_title)
	_item_icon = ItemIcon.rect(null)
	_item_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(_item_icon)
	_detail = _make_label(UiTheme.LABEL_MUTED)
	_column.add_child(_detail)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_column.add_child(_scroll)
	_rows_box = VBoxContainer.new()
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.minimum_size_changed.connect(_fit_later)
	_scroll.add_child(_rows_box)
	_message = _make_label(&"")
	_column.add_child(_message)
	var nav := HBoxContainer.new()
	_column.add_child(nav)
	_back = _nav_button(nav, back)
	_confirm = _nav_button(nav, confirm)


func _nav_button(parent: Control, callback: Callable) -> Button:
	var button := make_button("")
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
