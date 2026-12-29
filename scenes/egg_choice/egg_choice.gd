extends Control
## Escolha do ovo inicial (Story 3.1, FR26, UX-DR23). Abre depois da criação do
## aluno, antes do overworld. Dois passos: CARDS (os 4 ovos, com classe de
## foco, chocagem e as estrelas de sinergia com as 4 classes) e NAME (o nome da
## criatura). A regra fica no StarterEggs; esta cena só mostra e encaminha.
##
## Foco e entrada seguem o guia do project-context: foco inicial no ovo de foco
## da classe do aluno, anel só entre os controles da tela, mouse = foco e
## ui_cancel volta (do nome para os cartões; dos cartões para a criação).
## Os métodos públicos são o que a UI chama e o que o teste usa.

enum Step { CARDS, NAME }

const AccessState := preload("res://common/access_state.gd")
const ScreenKeyboard := preload("res://scenes/ui/screen_keyboard.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const TravelArrivalScript := preload("res://systems/exploration/travel_arrival.gd")

const CLASS_IDS: Array[StringName] = [&"mago", &"espadachim", &"curandeiro", &"defensor"]
## Cores da DESIGN.md (as mesmas da criação do aluno).
const COLOR_BG := T.NIGHT_900
const COLOR_TEXT := T.TEXT_LIGHT
const COLOR_FOCUS := T.STAR_GOLD
const CARD_WIDTH := 148.0

var step: Step = Step.CARDS
## Classe do aluno (padrão: a do GameState.pending_student, lida no _ready).
var student_class: StringName = &""
var creature_name: String = ""

## Ao confirmar (padrão: deixa a criatura pendente e abre o overworld).
var on_finished: Callable = _go_to_overworld
## Ao voltar dos cartões (padrão: fecha a tela e volta à criação do aluno).
var on_cancel: Callable = _close

var _selected: StringName = &""
## O nome veio do jogador (não da sugestão da espécie).
var _name_edited := false
var _confirmed := false
## Foco de antes de a tela abrir (devolvido no _close).
var _previous_focus: Control
var _title: Label
var _cards_box: HBoxContainer
var _name_box: HFlowContainer
var _chosen_label: Label
var _name_edit: LineEdit
var _error: Label
var _confirm: Button
var _back: Button
var _cards: Array[Button] = []
## species_id → linhas de texto do cartão (para o teste e a leitura).
var _card_lines: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_previous_focus = get_viewport().gui_get_focus_owner()
	if student_class == &"" and GameState.pending_student != null:
		student_class = GameState.pending_student.student_class_id
	_build_ui()
	_show_step(StarterEggs.default_focus(student_class))


func _unhandled_input(event: InputEvent) -> void:
	if _confirmed:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


# --- Estado (API usada pela UI e pelo teste) ---

func cards() -> Array[Button]:
	return _cards


func selected_egg() -> StringName:
	return _selected


func is_naming() -> bool:
	return step == Step.NAME


func card_lines(species_id: StringName) -> PackedStringArray:
	return _card_lines.get(species_id, PackedStringArray())


func name_edit() -> LineEdit:
	return _name_edit


func back_button() -> Button:
	return _back


func confirm_button() -> Button:
	return _confirm


func error_text() -> String:
	return _error.text if _error != null else ""


## Escolhe o ovo e passa ao nome. Outro ovo traz o nome padrão dele; o mesmo
## ovo mantém o nome já digitado.
func select_egg(species_id: StringName) -> void:
	if _confirmed or not StarterEggs.EGG_SPECIES.has(species_id):
		return
	if species_id != _selected or not _name_edited:
		creature_name = StarterEggs.default_name(species_id)
		_name_edited = false
	_selected = species_id
	step = Step.NAME
	_show_step(species_id)


## Sem cortar aqui: o campo já limita a 16 e a regra (aparar, 1 a 16) é do
## StarterEggs — cortar antes de aparar comia letras de quem colou espaços.
func set_creature_name(value: String) -> void:
	creature_name = value
	_name_edited = true
	if _name_edit != null and _name_edit.text != creature_name:
		_name_edit.text = creature_name
	_refresh_validation()


## Do nome volta aos cartões (a escolha fica); dos cartões sai da tela.
## Depois de confirmar, nada (a troca de cena é adiada).
func go_back() -> void:
	if _confirmed:
		return
	if step == Step.NAME:
		step = Step.CARDS
		_show_step(_selected)
		return
	on_cancel.call()


## Choca o ovo (StarterEggs.hatch) e entrega a criatura, uma vez só.
func confirm() -> CreatureData:
	if step != Step.NAME or _confirmed:
		return null
	var creature := StarterEggs.hatch(_selected, creature_name)
	if creature == null:
		_refresh_validation()
		return null
	_confirmed = true
	on_finished.call(creature)
	return creature


## "Choca em 1 dia" / "Choca em 5 dias".
func hatch_text(days: int) -> String:
	return tr("EGG.HATCH_DAY_ONE" if days == 1 else "EGG.HATCH_DAYS").format({"days": days})


# --- Destinos ---

## Deixa a criatura pendente para o hub da escola (player.gd a consome).
func hand_off(creature: CreatureData) -> void:
	GameState.pending_starter = creature
	## Jogo novo não é de viagem: sem chegada velha de uma partida anterior.
	GameState.travel_arrival = TravelArrivalScript.NONE


func _go_to_overworld(creature: CreatureData) -> void:
	hand_off(creature)
	get_tree().change_scene_to_file("res://scenes/school/school_hub.tscn")


## Fecha e devolve o foco guardado, se ele ainda serve (guia de foco).
func _close() -> void:
	var target := _previous_focus
	queue_free()
	if is_instance_valid(target) and target.is_inside_tree() and target.is_visible_in_tree() \
			and not target.is_queued_for_deletion() and target.focus_mode != Control.FOCUS_NONE:
		target.grab_focus()


# --- UI ---

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = COLOR_BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, T.SAFE_MARGIN)
	add_child(margin)

	var column := VBoxContainer.new()
	margin.add_child(column)

	_title = _label(tr("EGG.TITLE"), UiTheme.LABEL_TITLE)
	column.add_child(_title)

	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_cards_box = HBoxContainer.new()
	## Quatro cartões lado a lado não têm como alargar: no texto grande a letra
	## deles cresce só na altura (Story 9.9).
	_cards_box.theme = AccessState.narrow_theme
	scroll.add_child(_cards_box)
	for id in StarterEggs.EGG_SPECIES:
		_cards_box.add_child(_build_card(id))

	## Numa linha (quebra se faltar largura): os cartões continuam inteiros em 640x360.
	_name_box = HFlowContainer.new()
	## Os dois rótulos da linha não podem se ler como uma frase só.
	_name_box.add_theme_constant_override("h_separation", T.SPACE_5)
	column.add_child(_name_box)
	_chosen_label = _label("")
	_name_box.add_child(_chosen_label)
	_name_box.add_child(_label(tr("EGG.NAME_LABEL")))
	_name_edit = LineEdit.new()
	_name_edit.max_length = StarterEggs.MAX_NAME_LENGTH
	_name_edit.placeholder_text = tr("EGG.NAME_PLACEHOLDER")
	_name_edit.custom_minimum_size = Vector2(240, 20)
	_name_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_name_edit.mouse_entered.connect(_name_edit.grab_focus)
	_name_edit.text_changed.connect(set_creature_name)
	_name_edit.text_submitted.connect(func(_t: String) -> void: confirm())
	## O LineEdit em edição come o ui_cancel (sai da edição); aqui ele volta
	## aos cartões direto, como o Esc/B de qualquer outro controle da tela.
	_name_edit.gui_input.connect(_on_name_gui_input)
	ScreenKeyboard.attach(_name_edit)
	_name_box.add_child(_name_edit)

	var nav := HBoxContainer.new()
	column.add_child(nav)
	_back = _button(tr("EGG.BACK"), go_back)
	nav.add_child(_back)
	_confirm = _button(tr("EGG.CONFIRM"), confirm)
	nav.add_child(_confirm)
	## Na linha dos botões: uma linha a mais empurrava os cartões para a rolagem.
	_error = _label("")
	nav.add_child(_error)


## Cartão do ovo: o nome da espécie é o botão; abaixo, classe de foco,
## chocagem e as 4 linhas de sinergia (a da classe do aluno destacada).
func _build_card(species_id: StringName) -> Control:
	var panel := PanelContainer.new()
	panel.theme_type_variation = UiTheme.PANEL_SCREEN
	panel.custom_minimum_size = Vector2(CARD_WIDTH, 0)

	var box := VBoxContainer.new()
	panel.add_child(box)

	var btn := _button(tr("EGG.SPECIES_" + String(species_id).to_upper()), func() -> void: select_egg(species_id))
	btn.toggle_mode = true
	## A criatura que vai nascer, quando a espécie já tem arte (Story 9.2).
	btn.icon = ArtLibrary.icon(ArtLibrary.creature(species_id))
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size = Vector2(CARD_WIDTH - T.SPACE_5, 32)
	box.add_child(btn)
	_cards.append(btn)
	## O foco mostra o cartão inteiro, não só o botão.
	btn.focus_entered.connect(func() -> void: (_cards_box.get_parent() as ScrollContainer).ensure_control_visible(panel), CONNECT_DEFERRED)

	var lines := PackedStringArray()
	var focus_class := StarterEggs.focus_class(species_id)
	lines.append(tr("EGG.FOCUS_CLASS").format({"class": _class_name(focus_class)}))
	var template: CreatureData = ContentDB.species(species_id)
	lines.append(hatch_text(template.hatch_days if template != null else 0))
	box.add_child(_wrapped(lines[0]))
	## O ovo, o mesmo desenho da loja e da incubadora, ao lado do tempo de chocar.
	var egg_line := HBoxContainer.new()
	egg_line.add_child(ItemIcon.rect(ItemIcon.egg(species_id)))
	var hatch := _wrapped(lines[1])
	hatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	egg_line.add_child(hatch)
	box.add_child(egg_line)
	for class_id in CLASS_IDS:
		var mine := class_id == student_class
		var text := "%s%s %s" % ["▶ " if mine else "", _class_name(class_id), StarterEggs.star_text(StarterEggs.stars(species_id, class_id))]
		var label := _wrapped(text)
		## As estrelas da Departure Mono se emendam e a vazia se confunde com a cheia.
		label.add_theme_font_override("font", UiTheme.font("stars"))
		if mine:
			label.theme_type_variation = UiTheme.LABEL_ACCENT
		box.add_child(label)
		lines.append(text)
	_card_lines[species_id] = lines
	return panel


## Texto do cartão: quebra em vez de alargar o cartão.
func _wrapped(text: String) -> Label:
	var label := _label(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## Mostra o passo atual, liga o anel e dá o foco: nos cartões, ao do ovo
## `card_focus`; no nome, ao campo.
func _show_step(card_focus: StringName) -> void:
	var naming := step == Step.NAME
	_name_box.visible = naming
	_confirm.visible = naming
	for i in _cards.size():
		_cards[i].button_pressed = StarterEggs.EGG_SPECIES[i] == _selected
		_cards[i].disabled = naming
		_cards[i].focus_mode = Control.FOCUS_NONE if naming else Control.FOCUS_ALL
	if naming:
		_chosen_label.text = tr("EGG.CHOSEN").format({"egg": tr("EGG.SPECIES_" + String(_selected).to_upper())})
		_name_edit.text = creature_name
	_refresh_validation()
	_link_focus()
	_title.visible = true
	_fit_title()
	var target: Control = _name_edit
	if not naming:
		var index := StarterEggs.EGG_SPECIES.find(card_focus)
		target = _cards[index if index >= 0 else 0]
	if target.is_inside_tree():
		target.grab_focus()


## Texto mais longo que o português (Story 10.7): se os cartões não couberem
## com a linha do nome aberta, o título da tela dá o lugar.
func _fit_title() -> void:
	if not is_inside_tree():
		return
	## Os contêineres só têm o tamanho novo no quadro seguinte.
	await get_tree().process_frame
	var scroll := _cards_box.get_parent() as ScrollContainer
	if step == Step.NAME and _cards_box.get_combined_minimum_size().y > scroll.size.y + 0.5:
		_title.visible = false


func _refresh_validation() -> void:
	if _error == null:
		return
	if step != Step.NAME:
		_error.text = ""
		return
	var problem := StarterEggs.hatch_error(_selected, creature_name)
	_error.text = tr(problem) if problem != "" else ""
	_confirm.disabled = problem != ""


func _on_name_gui_input(event: InputEvent) -> void:
	if not _confirmed and event.is_action_pressed("ui_cancel"):
		_name_edit.accept_event()
		go_back()


## Anel de foco só entre os controles do passo (o primeiro e o último dão a volta).
func _link_focus() -> void:
	var ring: Array[Control] = []
	if step == Step.NAME:
		ring.append(_name_edit)
		ring.append(_confirm)
	else:
		for card in _cards:
			ring.append(card)
	ring.append(_back)
	var count := ring.size()
	for i in count:
		var control := ring[i]
		var prev := control.get_path_to(ring[(i - 1 + count) % count])
		var next := control.get_path_to(ring[(i + 1) % count])
		control.focus_neighbor_top = prev
		control.focus_neighbor_bottom = next
		control.focus_neighbor_left = prev
		control.focus_neighbor_right = next
		control.focus_previous = prev
		control.focus_next = next


func _class_name(class_id: StringName) -> String:
	var data: StudentClassData = ContentDB.student_class(class_id) if class_id != &"" else null
	return tr(data.name_key) if data != null else String(class_id)


func _label(text: String, variation: StringName = &"") -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	return label


func _button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(120, 32)
	btn.focus_mode = Control.FOCUS_ALL
	## Mouse sobre o item = foco (EXPERIENCE.md); cartão fora do passo, não; e
	## não tira o foco do campo do nome (o Espaço digitado apertaria o botão).
	btn.mouse_entered.connect(func() -> void:
		if btn.focus_mode == Control.FOCUS_NONE or not btn.is_visible_in_tree():
			return
		if _name_edit != null and _name_edit.has_focus():
			return
		btn.grab_focus())
	btn.pressed.connect(callback)
	return btn
