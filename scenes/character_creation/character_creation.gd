extends Control
## Criação do aluno (Story 2.1, FR24, UX-DR22). Linear, com voltar:
## Nome e aparência → Raça (bônus +3/−1) → Classe (skill inicial) → Ambição
## → Confirmação. UI montada em código (_build_ui), textos por tr().
##
## O estado da criação fica nas variáveis abaixo e sobrevive ao voltar; cada
## passo só é redesenhado (_render). Os métodos públicos (set_*, go_next,
## go_back, confirm) são o que a UI chama e o que o teste usa.
## Navegação: direcional/Tab move o foco, Enter/A confirma, Esc/B volta.

enum Step { NAME, RACE, CLASS, AMBITION, CONFIRM }

const STEP_TITLES := ["CREATION.STEP_NAME", "CREATION.STEP_RACE", "CREATION.STEP_CLASS", "CREATION.STEP_AMBITION", "CREATION.STEP_CONFIRM"]
const MAX_NAME_LENGTH := 16
## Presets provisórios de aparência até a arte do Epic 9 (decisão 2026-11-30).
const APPEARANCE_COUNT := 4
const APPEARANCE_COLORS := [Color("#e8b04a"), Color("#6fb3d2"), Color("#b07cc6"), Color("#7cc68a")]
const AMBITION_KEYS := ["AMBITION.MAIOR_DOMADOR", "AMBITION.MILITAR", "AMBITION.ESTUDANTE_COMUM"]
const ATTR_KEYS := ["ATTR.COMBATE", "ATTR.MAGIA", "ATTR.CONHECIMENTO", "ATTR.PERICIA", "ATTR.RESISTENCIA", "ATTR.CARISMA", "ATTR.FORTUNA", "ATTR.SENTIDOS"]
## Cores da DESIGN.md (as mesmas do DicePopup).
const COLOR_BG := Color("#141a2e")
const COLOR_TEXT := Color("#f2ecdd")
const COLOR_FOCUS := Color("#ffe066")
const NONE := -1

var step: Step = Step.NAME
var student_name: String = ""
var appearance_index: int = 0
var race_id: StringName = &""
## Uma entrada por escolha da raça (NONE = não escolhida).
var plus_choices: Array[int] = []
var minus_choices: Array[int] = []
var class_id: StringName = &""
var ambition: int = NONE

## Ao confirmar (padrão: guarda o aluno e abre o overworld). O teste troca.
var on_finished: Callable = _go_to_overworld
## Ao voltar do primeiro passo (padrão: volta ao título).
var on_cancel: Callable = _go_to_title

var _title: Label
var _counter: Label
var _body: VBoxContainer
var _error: Label
var _back: Button
var _next: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_render()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


# --- Estado (API usada pela UI e pelo teste) ---

func set_student_name(value: String) -> void:
	student_name = value.substr(0, MAX_NAME_LENGTH)


func set_appearance(index: int) -> void:
	appearance_index = clampi(index, 0, APPEARANCE_COUNT - 1)


## Trocar de raça zera as escolhas (cada raça pede quantidades diferentes).
func select_race(id: StringName) -> void:
	if id == race_id:
		return
	race_id = id
	plus_choices.clear()
	minus_choices.clear()
	var race: RaceData = ContentDB.race(id)
	if race == null:
		return
	for i in race.choice_plus_count:
		plus_choices.append(NONE)
	for i in race.choice_minus_count:
		minus_choices.append(NONE)


func set_plus_choice(slot: int, attr: int) -> void:
	if slot >= 0 and slot < plus_choices.size():
		plus_choices[slot] = attr


func set_minus_choice(slot: int, attr: int) -> void:
	if slot >= 0 and slot < minus_choices.size():
		minus_choices[slot] = attr


func select_class(id: StringName) -> void:
	class_id = id


func select_ambition(value: int) -> void:
	ambition = value


## "" se o passo atual pode avançar; senão, a chave do motivo.
func step_error() -> String:
	match step:
		Step.NAME:
			return "" if not student_name.strip_edges().is_empty() else "CREATION.ERR_NAME"
		Step.RACE:
			var race: RaceData = ContentDB.race(race_id) if race_id != &"" else null
			if race == null:
				return "CREATION.ERR_NO_RACE"
			if plus_choices.has(NONE):
				return "CREATION.ERR_PLUS_COUNT"
			if minus_choices.has(NONE):
				return "CREATION.ERR_MINUS_COUNT"
			return RaceBonus.validate(race, plus_choices, minus_choices)
		Step.CLASS:
			return "" if class_id != &"" else "CREATION.ERR_NO_CLASS"
		Step.AMBITION:
			return "" if ambition != NONE else "CREATION.ERR_NO_AMBITION"
	return ""


func go_next() -> bool:
	if step == Step.CONFIRM or step_error() != "":
		return false
	step = (step + 1) as Step
	_render()
	return true


## Volta um passo sem perder nada; no primeiro, sai para o título.
func go_back() -> void:
	if step == Step.NAME:
		on_cancel.call()
		return
	step = (step - 1) as Step
	_render()


## Cria o aluno (StudentFactory) e entrega para on_finished. Null se faltar algo.
func confirm() -> StudentData:
	if step != Step.CONFIRM:
		return null
	var student := StudentFactory.create(student_name, appearance_index, race_id, plus_choices, minus_choices, class_id, ambition as StudentData.Ambition)
	if student != null:
		on_finished.call(student)
	return student


## Atributos com o que já foi escolhido (para a prévia).
func preview_attributes() -> Dictionary:
	var result := {}
	for attr in CombatAttributes.AttributeType.values():
		result[attr] = 0
	var race: RaceData = ContentDB.race(race_id) if race_id != &"" else null
	if race == null:
		return result
	var plus := plus_choices.filter(func(a: int) -> bool: return a != NONE)
	var minus := minus_choices.filter(func(a: int) -> bool: return a != NONE)
	var deltas := RaceBonus.deltas(race, plus, minus)
	for attr in deltas:
		result[attr] = clampi(result[attr] + deltas[attr], -10, 5)
	return result


# --- Destinos ---

func _go_to_overworld(student: StudentData) -> void:
	GameState.pending_student = student
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")


func _go_to_title() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")


# --- UI ---

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = COLOR_BG
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	_counter = _label("", 12)
	column.add_child(_counter)
	_title = _label("", 24)
	_title.add_theme_color_override("font_color", COLOR_FOCUS)
	column.add_child(_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	scroll.add_child(_body)

	_error = _label("", 12)
	column.add_child(_error)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	column.add_child(nav)
	_back = _button(tr("CREATION.BACK"), go_back)
	nav.add_child(_back)
	_next = _button(tr("CREATION.NEXT"), _on_next_pressed)
	nav.add_child(_next)


func _render() -> void:
	if _body == null:
		return
	for child in _body.get_children():
		child.queue_free()
	_title.text = tr(STEP_TITLES[step])
	_counter.text = tr("CREATION.STEP_COUNTER").format({"n": step + 1, "total": STEP_TITLES.size()})
	match step:
		Step.NAME: _render_name()
		Step.RACE: _render_race()
		Step.CLASS: _render_class()
		Step.AMBITION: _render_ambition()
		Step.CONFIRM: _render_confirm()
	_next.text = tr("CREATION.CONFIRM") if step == Step.CONFIRM else tr("CREATION.NEXT")
	_refresh_validation()


func _refresh_validation() -> void:
	var problem := step_error()
	_error.text = tr(problem) if problem != "" else ""
	_next.disabled = problem != ""


func _on_next_pressed() -> void:
	if step == Step.CONFIRM:
		confirm()
	else:
		go_next()


func _render_name() -> void:
	_body.add_child(_label(tr("CREATION.NAME_LABEL"), 14))
	var edit := LineEdit.new()
	edit.max_length = MAX_NAME_LENGTH
	edit.placeholder_text = tr("CREATION.NAME_PLACEHOLDER")
	edit.text = student_name
	edit.text_changed.connect(func(text: String) -> void:
		set_student_name(text)
		_refresh_validation())
	edit.text_submitted.connect(func(_t: String) -> void: _on_next_pressed())
	_body.add_child(edit)
	_focus_later(edit)

	_body.add_child(_label(tr("CREATION.APPEARANCE_LABEL"), 14))
	var row := HBoxContainer.new()
	_body.add_child(row)
	for i in APPEARANCE_COUNT:
		var btn := _button(tr("CREATION.APPEARANCE_N").format({"n": i + 1}), func() -> void:
			set_appearance(i)
			_render())
		btn.add_theme_color_override("font_color", APPEARANCE_COLORS[i])
		btn.toggle_mode = true
		btn.button_pressed = i == appearance_index
		row.add_child(btn)


func _render_race() -> void:
	var list := HBoxContainer.new()
	_body.add_child(list)
	var first: Button
	for id in ContentDB.race_ids():
		var race: RaceData = ContentDB.race(id)
		var btn := _button(tr(race.name_key), func() -> void:
			select_race(id)
			_render())
		btn.toggle_mode = true
		btn.button_pressed = id == race_id
		list.add_child(btn)
		if first == null or id == race_id:
			first = btn
	if first != null:
		_focus_later(first)

	var race: RaceData = ContentDB.race(race_id) if race_id != &"" else null
	if race != null:
		_body.add_child(_label("%s: %s" % [tr("CREATION.RACE_PLUS"), _fixed_text(race.fixed_bonuses, "+")], 14))
		if not race.fixed_penalties.is_empty():
			_body.add_child(_label("%s: %s" % [tr("CREATION.RACE_MINUS"), _fixed_text(race.fixed_penalties, "−")], 14))
		if race.choice_plus_count > 0:
			_body.add_child(_label(tr("CREATION.CHOOSE_PLUS").format({"n": race.choice_plus_count}), 12))
			for slot in plus_choices.size():
				_body.add_child(_attribute_picker(plus_choices[slot], func(attr: int) -> void:
					set_plus_choice(slot, attr)
					_render()))
		if race.choice_minus_count > 0:
			_body.add_child(_label(tr("CREATION.CHOOSE_MINUS").format({"n": race.choice_minus_count}), 12))
			for slot in minus_choices.size():
				_body.add_child(_attribute_picker(minus_choices[slot], func(attr: int) -> void:
					set_minus_choice(slot, attr)
					_render()))

	_body.add_child(_label(tr("CREATION.PREVIEW"), 14))
	var grid := GridContainer.new()
	grid.columns = 4
	var values := preview_attributes()
	for attr in CombatAttributes.AttributeType.values():
		grid.add_child(_label("%s %+d" % [tr(ATTR_KEYS[attr]), values[attr]], 12))
	_body.add_child(grid)


func _render_class() -> void:
	var first: Button
	for id in ContentDB.student_class_ids():
		var data: StudentClassData = ContentDB.student_class(id)
		var btn := _button(tr(data.name_key), func() -> void:
			select_class(id)
			_render())
		btn.toggle_mode = true
		btn.button_pressed = id == class_id
		_body.add_child(btn)
		if first == null or id == class_id:
			first = btn
		_body.add_child(_label("  %s: %s (%s, %s)" % [tr("CREATION.SKILL_START"), tr(data.skill_name_key), tr(data.skill_kind_key), data.skill_cost_text], 12))
		var effect := _label("  " + tr(data.skill_effect_key), 12)
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD
		_body.add_child(effect)
	_body.add_child(_label(tr("CREATION.CLASS_FIXED"), 12))
	if first != null:
		_focus_later(first)


func _render_ambition() -> void:
	var first: Button
	for value in AMBITION_KEYS.size():
		var btn := _button(tr(AMBITION_KEYS[value]), func() -> void:
			select_ambition(value)
			_render())
		btn.toggle_mode = true
		btn.button_pressed = value == ambition
		_body.add_child(btn)
		if first == null or value == ambition:
			first = btn
	_focus_later(first)


func _render_confirm() -> void:
	_body.add_child(_label(tr("CREATION.SUMMARY"), 14))
	var race: RaceData = ContentDB.race(race_id)
	var data: StudentClassData = ContentDB.student_class(class_id)
	_body.add_child(_label("%s · %s" % [student_name, tr("CREATION.APPEARANCE_N").format({"n": appearance_index + 1})], 14))
	_body.add_child(_label("%s · %s · %s" % [tr(race.name_key), tr(data.name_key), tr(AMBITION_KEYS[ambition])], 14))
	_body.add_child(_label("%s: %s" % [tr("CREATION.SKILL_START"), tr(data.skill_name_key)], 12))
	var grid := GridContainer.new()
	grid.columns = 4
	var values := preview_attributes()
	for attr in CombatAttributes.AttributeType.values():
		grid.add_child(_label("%s %+d" % [tr(ATTR_KEYS[attr]), values[attr]], 12))
	_body.add_child(grid)
	_focus_later(_next)


func _attribute_picker(current: int, on_pick: Callable) -> OptionButton:
	var picker := OptionButton.new()
	picker.add_item("—", NONE)
	for attr in CombatAttributes.AttributeType.values():
		picker.add_item(tr(ATTR_KEYS[attr]), attr)
	picker.select(picker.get_item_index(current))
	picker.item_selected.connect(func(index: int) -> void: on_pick.call(picker.get_item_id(index)))
	return picker


func _fixed_text(values: Dictionary, sign: String) -> String:
	var parts := PackedStringArray()
	for attr in values:
		parts.append("%s%d %s" % [sign, values[attr], tr(ATTR_KEYS[attr])])
	return ", ".join(parts) if not parts.is_empty() else "—"


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", COLOR_TEXT)
	return label


func _button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(120, 32)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_color_override("font_focus_color", COLOR_FOCUS)
	btn.add_theme_color_override("font_hover_color", COLOR_FOCUS)
	btn.pressed.connect(callback)
	return btn


## Foco no próximo quadro (o nó acabou de ser criado), só se ele ainda
## estiver na árvore: um _render seguido ou a troca de cena pode tê-lo tirado.
func _focus_later(control: Control) -> void:
	var focus := func() -> void:
		if is_instance_valid(control) and control.is_inside_tree():
			control.grab_focus()
	focus.call_deferred()
