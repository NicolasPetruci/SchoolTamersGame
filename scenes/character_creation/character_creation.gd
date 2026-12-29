extends Control
## Criação do aluno (Story 2.1, FR24, UX-DR22; 2.2, FR25). Linear, com voltar:
## Nome e aparência → Raça (bônus +3/−1) → Classe (skill inicial) →
## Atributos (1d4 pontos, sugestão da classe) → Ambição → Confirmação.
## UI montada em código (_build_ui), textos por tr().
##
## O estado da criação fica nas variáveis abaixo e sobrevive ao voltar; cada
## passo só é redesenhado (_render). Os métodos públicos (set_*, go_next,
## go_back, confirm) são o que a UI chama e o que o teste usa.
## Navegação: direcional/Tab move o foco, Enter/A confirma, Esc/B volta; o
## mouse sobre um item equivale ao foco (EXPERIENCE.md). Depois de uma escolha
## o passo é redesenhado e o foco volta ao mesmo controle (_focus_key).

enum Step { NAME, RACE, CLASS, ATTRIBUTES, AMBITION, CONFIRM }

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const STEP_TITLES := ["CREATION.STEP_NAME", "CREATION.STEP_RACE", "CREATION.STEP_CLASS", "CREATION.STEP_ATTRIBUTES", "CREATION.STEP_AMBITION", "CREATION.STEP_CONFIRM"]
const MAX_NAME_LENGTH := 16
## Cores dos presets de aparência (compartilhadas com o painel do combate).
const StudentLook := preload("res://scenes/common/student_look.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const ScreenKeyboard := preload("res://scenes/ui/screen_keyboard.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
## Escolha do ovo inicial (Story 3.1), aberta por cima ao confirmar o aluno.
const EggChoiceScene := preload("res://scenes/egg_choice/egg_choice.tscn")
const CutscenePlayer := preload("res://scenes/cutscene/cutscene_player.gd")
const AMBITION_KEYS := ["AMBITION.MAIOR_DOMADOR", "AMBITION.MILITAR", "AMBITION.ESTUDANTE_COMUM"]
const ATTR_KEYS := ["ATTR.COMBATE", "ATTR.MAGIA", "ATTR.CONHECIMENTO", "ATTR.PERICIA", "ATTR.RESISTENCIA", "ATTR.CARISMA", "ATTR.FORTUNA", "ATTR.SENTIDOS"]
## Cores da DESIGN.md: night-900 (fundo), text-light (texto), star-gold (foco).
const COLOR_BG := T.NIGHT_900
const COLOR_TEXT := T.TEXT_LIGHT
const COLOR_FOCUS := T.STAR_GOLD
const NONE := -1
## Larguras das colunas (px na base): somadas com os espaços, cabem nos 608 úteis
## de 640×360, sem rolagem horizontal.
const AccessState := preload("res://common/access_state.gd")
const RACE_LIST_WIDTH := 112.0
const RACE_INFO_WIDTH := 232.0
const CLASS_CARD_WIDTH := 300.0
## Ampliação do desenho do aluno (16×16) nos passos Raça e Confirmação.
const PORTRAIT_SCALE := 4
## Id do item "nenhum" no seletor de atributo. Não pode ser −1: o
## OptionButton troca o id −1 pelo índice do item, que colide com Combate (0).
const PICKER_NONE_ID := 100

var step: Step = Step.NAME
var student_name: String = ""
var appearance_index: int = 0
var race_id: StringName = &""
## Uma entrada por escolha da raça (NONE = não escolhida).
var plus_choices: Array[int] = []
var minus_choices: Array[int] = []
var class_id: StringName = &""
var ambition: int = NONE
## Pontos do 1d4 da criação (0 = ainda não rolou; rola uma vez só).
var rolled_points: int = 0
## AttributeType → pontos distribuídos (por cima dos bônus de raça).
var distribution: Dictionary = {}
## RNG da rolagem (no jogo, o do mundo); o teste troca por um com seed.
var roll_rng: RandomNumberGenerator = Dice.world

## Ao confirmar (padrão: guarda o aluno e abre o overworld). O teste troca.
var on_finished: Callable = _go_to_overworld
## Ao voltar do primeiro passo (padrão: volta ao título).
var on_cancel: Callable = _go_to_title

var _title: Label
var _counter: Label
var _scroll: ScrollContainer
var _body: VBoxContainer
var _error: Label
var _back: Button
var _next: Button
## Controle a focar depois do próximo _render (meta "focus_key").
var _focus_key: String = ""
var _confirmed := false
var _egg_choice: Control
## A cena da história tocando por cima (Story 10.1).
var _cutscene: Node
var _embarked := false
## Fim da história do começo (padrão: o pátio). Os testes trocam.
var on_intro_finished: Callable = _enter_school


func _ready() -> void:
	## Ocupa a janela inteira: só as âncoras não bastam (os offsets ficavam no
	## tamanho zero e a área do meio sumia — campo do nome invisível).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	appearance_index = clampi(index, 0, StudentData.APPEARANCE_COUNT - 1)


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
	_keep_distribution_valid()


func set_plus_choice(slot: int, attr: int) -> void:
	if slot >= 0 and slot < plus_choices.size():
		plus_choices[slot] = attr
		_keep_distribution_valid()


func set_minus_choice(slot: int, attr: int) -> void:
	if slot >= 0 and slot < minus_choices.size():
		minus_choices[slot] = attr
		_keep_distribution_valid()


## Trocar de classe com os pontos já rolados reaplica a sugestão da classe.
func select_class(id: StringName) -> void:
	if id == class_id:
		return
	class_id = id
	if rolled_points > 0:
		apply_suggestion()


# --- Pontos de atributo (Story 2.2) ---

## Atributos só com os bônus de raça (a base da distribuição).
func race_attributes() -> CombatAttributes:
	var attrs := CombatAttributes.new()
	var race: RaceData = ContentDB.race(race_id) if race_id != &"" else null
	if race != null:
		var plus := plus_choices.filter(func(a: int) -> bool: return a != NONE)
		var minus := minus_choices.filter(func(a: int) -> bool: return a != NONE)
		RaceBonus.apply(attrs, RaceBonus.deltas(race, plus, minus))
	return attrs


func points_left() -> int:
	var used := 0
	for v in distribution.values():
		used += int(v)
	return rolled_points - used


func add_point(attr: int) -> void:
	if points_left() <= 0 or not CombatAttributes.AttributeType.values().has(attr):
		return
	if race_attributes().get_value(attr) + distribution.get(attr, 0) >= CombatAttributes.MAX_VALUE:
		return
	distribution[attr] = distribution.get(attr, 0) + 1


func remove_point(attr: int) -> void:
	if distribution.get(attr, 0) <= 0:
		return
	distribution[attr] -= 1
	if distribution[attr] == 0:
		distribution.erase(attr)


## Distribuição padrão da classe (se ainda não houver classe, zera).
func apply_suggestion() -> void:
	var data: StudentClassData = ContentDB.student_class(class_id) if class_id != &"" else null
	distribution = StudentProgression.suggested_distribution(data, race_attributes(), rolled_points) if data != null else {}


## A base (raça e escolhas) mudou depois de rolar: mantém a distribuição do
## jogador e só volta à sugestão se ela passou do teto (revisão da 2.2).
func _keep_distribution_valid() -> void:
	if rolled_points <= 0:
		return
	if StudentProgression.validate_distribution(race_attributes(), distribution, rolled_points) == "CREATION.ERR_POINTS_OVER":
		apply_suggestion()


## Rola o 1d4 na primeira vez que o passo Atributos abre.
func _ensure_rolled() -> void:
	if rolled_points > 0:
		return
	rolled_points = StudentProgression.roll_points(roll_rng)
	apply_suggestion()


func select_ambition(value: int) -> void:
	ambition = value if StudentData.Ambition.values().has(value) else NONE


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
		Step.ATTRIBUTES:
			if rolled_points <= 0:
				return "CREATION.ERR_POINTS_LEFT"
			return StudentProgression.validate_distribution(race_attributes(), distribution, rolled_points)
		Step.AMBITION:
			return "" if ambition != NONE else "CREATION.ERR_NO_AMBITION"
	return ""


func go_next() -> bool:
	if step == Step.CONFIRM or step_error() != "":
		return false
	step = (step + 1) as Step
	if step == Step.ATTRIBUTES:
		_ensure_rolled()
	_focus_key = ""
	_render()
	return true


## Volta um passo sem perder nada; no primeiro, sai para o título.
func go_back() -> void:
	if step == Step.NAME:
		on_cancel.call()
		return
	step = (step - 1) as Step
	_focus_key = ""
	_render()


## Cria o aluno (StudentFactory) e entrega para on_finished, uma vez só. Se a
## fábrica recusar, mostra o motivo e devolve null.
func confirm() -> StudentData:
	if step != Step.CONFIRM or _confirmed:
		return null
	var student := StudentFactory.create(student_name, appearance_index, race_id, plus_choices, minus_choices, class_id, ambition, distribution, rolled_points)
	if student == null:
		if _error != null:
			_error.text = tr("CREATION.ERR_CONFIRM")
		return null
	_confirmed = true
	on_finished.call(student)
	return student


## Atributos com o que já foi escolhido (raça + pontos distribuídos), com os
## limites do CombatAttributes (as mesmas funções da criação).
func preview_attributes() -> Dictionary:
	var attrs := race_attributes()
	StudentProgression.apply_distribution(attrs, distribution)
	var result := {}
	for attr in CombatAttributes.AttributeType.values():
		result[attr] = attrs.get_value(attr)
	return result


# --- Destinos ---

## Deixa o aluno pendente para o overworld (player.gd o consome).
func hand_off(student: StudentData) -> void:
	GameState.pending_student = student


## Story 3.1 e 10.1: o aluno fica pendente e a história começa por cima desta
## tela (a criação continua viva para o Voltar): o embarque, depois Tessália, que
## abre a escolha do ovo, e por fim o pátio.
func _go_to_overworld(student: StudentData) -> void:
	hand_off(student)
	GameState.pending_intro = false
	if _embarked:
		_play_egg_scene(student)
		return
	_cutscene = CutscenePlayer.start(self, &"embarque", {"student": student})
	if _cutscene == null:
		_play_egg_scene(student)
		return
	_cutscene.finished.connect(func(_skipped: bool) -> void:
		## Voltou dos cartões e confirmou de novo: o embarque não repete.
		_embarked = true
		_play_egg_scene(student))


## A cena aberta agora (null se nenhuma).
func cutscene() -> Node:
	return _cutscene if is_instance_valid(_cutscene) and _cutscene.is_running() else null


func _play_egg_scene(student: StudentData) -> void:
	_cutscene = CutscenePlayer.start(self, &"ovo_inicial", {"student": student})
	if _cutscene == null:
		open_egg_choice(student)
		return
	_cutscene.requested.connect(func(_what: StringName) -> void: _on_egg_requested(student))
	_cutscene.finished.connect(func(_skipped: bool) -> void:
		GameState.pending_intro = true
		on_intro_finished.call())


## A cena pede a escolha: a tela do ovo de sempre, e a cena segue com o nome.
func _on_egg_requested(student: StudentData) -> void:
	var screen := open_egg_choice(student)
	var player := _cutscene
	screen.on_finished = func(creature: CreatureData) -> void:
		screen.hand_off(creature)
		screen.queue_free()
		_egg_choice = null
		player.resume({"criatura": creature.creature_name})


func _enter_school() -> void:
	get_tree().change_scene_to_file("res://scenes/school/school_hub.tscn")


## A tela do ovo aberta agora (null se nenhuma).
func egg_choice() -> Control:
	return _egg_choice if is_instance_valid(_egg_choice) and not _egg_choice.is_queued_for_deletion() else null


func open_egg_choice(student: StudentData) -> Control:
	if egg_choice() != null:
		return _egg_choice
	_egg_choice = EggChoiceScene.instantiate()
	_egg_choice.student_class = student.student_class_id
	_egg_choice.on_cancel = _on_egg_choice_cancelled
	add_child(_egg_choice)
	return _egg_choice


## Voltar dos cartões: fecha a tela do ovo e devolve à confirmação, com o
## aluno de novo pendente de confirmar (nada se perde).
func _on_egg_choice_cancelled() -> void:
	if cutscene() != null:
		_cutscene.cancel()
	if _egg_choice != null:
		_egg_choice.queue_free()
		_egg_choice = null
	GameState.pending_student = null
	_confirmed = false
	_focus_key = ""
	_render()


func _go_to_title() -> void:
	GameState.pending_starter = null
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")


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

	## Título e contador na mesma linha: a altura fica para o passo.
	var header := HBoxContainer.new()
	column.add_child(header)
	_title = _label("", UiTheme.LABEL_TITLE)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_counter = _label("", UiTheme.LABEL_HINT)
	_counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_counter)

	## A rolagem vertical é só a rede de segurança; horizontal, nunca.
	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	StickScroll.attach(_scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)

	## O motivo de não avançar fica entre os dois botões, sem gastar outra linha.
	var nav := HBoxContainer.new()
	column.add_child(nav)
	_back = _button("", go_back, "nav_back")
	nav.add_child(_back)
	_error = _label("")
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(_error)
	_next = _button("", _on_next_pressed, "nav_next")
	nav.add_child(_next)


func _render() -> void:
	if _body == null:
		return
	var scroll_before := _scroll.scroll_vertical
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_title.text = tr(STEP_TITLES[step])
	_counter.text = tr("CREATION.STEP_COUNTER").format({"n": step + 1, "total": STEP_TITLES.size()})
	_back.text = tr("CREATION.BACK")
	_next.text = tr("CREATION.CONFIRM") if step == Step.CONFIRM else tr("CREATION.NEXT")
	var default_focus: Control
	match step:
		Step.NAME: default_focus = _render_name()
		Step.RACE: default_focus = _render_race()
		Step.CLASS: default_focus = _render_class()
		Step.ATTRIBUTES: default_focus = _render_attributes()
		Step.AMBITION: default_focus = _render_ambition()
		Step.CONFIRM: default_focus = _render_confirm()
	_fit_width()
	_refresh_validation()
	## Depois de uma escolha, o foco volta ao controle usado e a rolagem fica
	## onde estava; ao entrar no passo, foco no padrão e rolagem no topo.
	var target := _find_focus_key(_focus_key) if _focus_key != "" else null
	## Um botão que ficou desabilitado (ex.: o último "+") não recebe o foco.
	if target is BaseButton and target.disabled:
		target = null
	if target == null:
		target = default_focus
	else:
		_restore_scroll(scroll_before)
	if target != null:
		_focus_later(target)


## Texto mais longo que o português (Story 10.7): se as colunas passarem da
## largura, as grades viram uma coluna só, e o passo rola na altura.
func _fit_width() -> void:
	if _body.get_combined_minimum_size().x <= get_viewport_rect().size.x - 2 * T.SAFE_MARGIN:
		return
	for grid: GridContainer in _body.find_children("*", "GridContainer", true, false):
		grid.columns = 1


func _refresh_validation() -> void:
	var problem := step_error()
	_error.text = tr(problem) if problem != "" else ""
	_next.disabled = problem != ""


func _on_next_pressed() -> void:
	if step == Step.CONFIRM:
		confirm()
	else:
		go_next()


## Marca o controle a focar e redesenha o passo (depois de uma escolha).
func _rerender_from(key: String) -> void:
	_focus_key = key
	_render()


func _render_name() -> Control:
	_body.add_child(_label(tr("CREATION.NAME_LABEL")))
	var edit := LineEdit.new()
	edit.max_length = MAX_NAME_LENGTH
	edit.placeholder_text = tr("CREATION.NAME_PLACEHOLDER")
	edit.text = student_name
	edit.set_meta("focus_key", "name")
	edit.text_changed.connect(func(text: String) -> void:
		set_student_name(text)
		_refresh_validation())
	edit.text_submitted.connect(func(_t: String) -> void: _on_next_pressed())
	ScreenKeyboard.attach(edit)
	_body.add_child(edit)

	_body.add_child(_label(tr("CREATION.APPEARANCE_LABEL")))
	var row := HBoxContainer.new()
	_body.add_child(row)
	for i in StudentData.APPEARANCE_COUNT:
		var key := "appearance_%d" % i
		var btn := _button(tr("CREATION.APPEARANCE_N").format({"n": i + 1}), func() -> void:
			set_appearance(i)
			_rerender_from(key), key)
		btn.add_theme_color_override("font_color", StudentLook.appearance_color(i))
		btn.toggle_mode = true
		btn.button_pressed = i == appearance_index
		row.add_child(btn)
	return edit


## Três colunas à vista ao mesmo tempo: as raças, o que a raça muda (com os
## seletores) e a prévia (desenho do aluno e atributos).
func _render_race() -> Control:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", T.SPACE_3)
	_body.add_child(columns)

	var list := VBoxContainer.new()
	columns.add_child(list)
	var default_focus: Control
	for id in ContentDB.race_ids():
		var race: RaceData = ContentDB.race(id)
		var key := "race_%s" % id
		var btn := _button(tr(race.name_key), func() -> void:
			select_race(id)
			_rerender_from(key), key)
		btn.custom_minimum_size.x = RACE_LIST_WIDTH
		btn.toggle_mode = true
		btn.button_pressed = id == race_id
		list.add_child(btn)
		if default_focus == null or id == race_id:
			default_focus = btn

	var info := VBoxContainer.new()
	info.custom_minimum_size.x = RACE_INFO_WIDTH
	columns.add_child(info)
	var race: RaceData = ContentDB.race(race_id) if race_id != &"" else null
	if race != null:
		if not race.fixed_bonuses.is_empty():
			info.add_child(_wrapped("%s: %s" % [tr("CREATION.RACE_PLUS"), _fixed_text(race.fixed_bonuses, "+")]))
		if not race.fixed_penalties.is_empty():
			info.add_child(_wrapped("%s: %s" % [tr("CREATION.RACE_MINUS"), _fixed_text(race.fixed_penalties, "−")]))
		if race.choice_plus_count > 0:
			info.add_child(_wrapped(tr("CREATION.CHOOSE_PLUS").format({"n": race.choice_plus_count})))
			for slot in plus_choices.size():
				var key := "plus_%d" % slot
				## Os +1 são diferentes entre si: o dos outros seletores sai da lista.
				var taken := plus_choices.duplicate()
				taken.remove_at(slot)
				info.add_child(_attribute_picker(plus_choices[slot], key, func(attr: int) -> void:
					set_plus_choice(slot, attr)
					_rerender_from(key), taken))
		if race.choice_minus_count > 0:
			info.add_child(_wrapped(tr("CREATION.CHOOSE_MINUS").format({"n": race.choice_minus_count})))
			for slot in minus_choices.size():
				var key := "minus_%d" % slot
				info.add_child(_attribute_picker(minus_choices[slot], key, func(attr: int) -> void:
					set_minus_choice(slot, attr)
					_rerender_from(key)))

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(side)
	if race != null:
		_add_portrait(side, Control.SIZE_SHRINK_CENTER)
	side.add_child(_label(tr("CREATION.PREVIEW")))
	## Com o texto grande as duas colunas empurravam a prévia para fora da tela.
	side.add_child(_attribute_grid(1 if AccessState.text_size == AccessState.TextSize.LARGE else 2))
	return default_focus


## O aluno como vai aparecer no jogo (9.2). Antes de escolher a classe, veste a
## roupa da primeira: o que o passo mostra é a raça.
func _add_portrait(parent: Control, align: Control.SizeFlags) -> void:
	var sample := StudentData.new()
	sample.race_id = race_id
	sample.student_class_id = class_id if class_id != &"" else ContentDB.student_class_ids()[0]
	sample.appearance_index = appearance_index
	var portrait := ArtLibrary.portrait(ArtLibrary.student_icon(sample, PORTRAIT_SCALE))
	if portrait != null:
		portrait.size_flags_horizontal = align
		parent.add_child(portrait)


## As 4 classes em 2×2, cada uma com a skill à vista.
func _render_class() -> Control:
	var default_focus: Control
	var grid := GridContainer.new()
	grid.columns = 2
	## Os quatro cartões têm largura fixa: no texto grande crescem só na altura.
	grid.theme = AccessState.narrow_theme
	_body.add_child(grid)
	for id in ContentDB.student_class_ids():
		var data: StudentClassData = ContentDB.student_class(id)
		var key := "class_%s" % id
		var card := VBoxContainer.new()
		card.custom_minimum_size.x = CLASS_CARD_WIDTH
		grid.add_child(card)
		var btn := _button(tr(data.name_key), func() -> void:
			select_class(id)
			_rerender_from(key), key)
		btn.toggle_mode = true
		btn.button_pressed = id == class_id
		card.add_child(btn)
		## O foco mostra o cartão inteiro, com a skill, não só o botão.
		btn.focus_entered.connect(func() -> void: _scroll.ensure_control_visible(card), CONNECT_DEFERRED)
		if default_focus == null or id == class_id:
			default_focus = btn
		card.add_child(_wrapped("%s: %s (%s, %s)" % [tr("CREATION.SKILL_START"), tr(data.skill_name_key), tr(data.skill_kind_key), _cost_text(data)]))
		var effect := _wrapped(tr(data.skill_effect_key))
		effect.theme_type_variation = UiTheme.LABEL_MUTED
		card.add_child(effect)
	_body.add_child(_label(tr("CREATION.CLASS_FIXED")))
	return default_focus


## Os 8 atributos com − e + à esquerda; a rolagem, o saldo e a sugestão ao lado.
func _render_attributes() -> Control:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", T.SPACE_5)
	_body.add_child(columns)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", T.SPACE_3)
	columns.add_child(grid)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(side)
	var die := BalanceConfig.current().student_attribute_die
	side.add_child(_wrapped(tr("CREATION.ROLL_RESULT").format({"n": rolled_points, "die": die})))
	side.add_child(_wrapped(tr("CREATION.POINTS_LEFT").format({"n": points_left()})))
	var suggestion := _button(tr("CREATION.SUGGESTION"), func() -> void:
		apply_suggestion()
		_rerender_from("suggestion"), "suggestion")
	suggestion.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.add_child(suggestion)
	var base := race_attributes()
	for attr in CombatAttributes.AttributeType.values():
		var given: int = distribution.get(attr, 0)
		grid.add_child(_label("%s %+d" % [tr(ATTR_KEYS[attr]), base.get_value(attr) + given]))
		grid.add_child(_label(tr("CREATION.POINTS_GIVEN").format({"n": given})))
		var minus_key := "minus_point_%d" % attr
		var minus := _button(tr("CREATION.POINT_MINUS"), func() -> void:
			remove_point(attr)
			_rerender_from(minus_key), minus_key)
		minus.custom_minimum_size = Vector2(32, T.BUTTON_MIN_HEIGHT)
		minus.disabled = given <= 0
		grid.add_child(minus)
		var plus_key := "plus_point_%d" % attr
		var plus := _button(tr("CREATION.POINT_PLUS"), func() -> void:
			add_point(attr)
			_rerender_from(plus_key), plus_key)
		plus.custom_minimum_size = Vector2(32, T.BUTTON_MIN_HEIGHT)
		plus.disabled = points_left() <= 0 or base.get_value(attr) + given >= CombatAttributes.MAX_VALUE
		grid.add_child(plus)
	return suggestion


func _render_ambition() -> Control:
	var default_focus: Control
	for value in AMBITION_KEYS.size():
		var key := "ambition_%d" % value
		var btn := _button(tr(AMBITION_KEYS[value]), func() -> void:
			select_ambition(value)
			_rerender_from(key), key)
		btn.toggle_mode = true
		btn.button_pressed = value == ambition
		_body.add_child(btn)
		if default_focus == null or value == ambition:
			default_focus = btn
	return default_focus


func _render_confirm() -> Control:
	_body.add_child(_label(tr("CREATION.SUMMARY")))
	var race: RaceData = ContentDB.race(race_id)
	var data: StudentClassData = ContentDB.student_class(class_id)
	_add_portrait(_body, Control.SIZE_SHRINK_BEGIN)
	_body.add_child(_label("%s · %s" % [student_name.strip_edges(), tr("CREATION.APPEARANCE_N").format({"n": appearance_index + 1})]))
	if race != null and data != null and ambition != NONE:
		_body.add_child(_label("%s · %s · %s" % [tr(race.name_key), tr(data.name_key), tr(AMBITION_KEYS[ambition])]))
		_body.add_child(_label("%s: %s" % [tr("CREATION.SKILL_START"), tr(data.skill_name_key)]))
		_body.add_child(_label("%s: %s %d · %s %d · %s %d" % [tr("CREATION.RESOURCES"), tr("RESOURCE.VIDA"), data.base_vida, tr("RESOURCE.VIGOR"), data.base_vigor, tr(data.energy_resource_key), data.base_energy]))
	_body.add_child(_attribute_grid(4))
	return _next


func _attribute_grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", T.SPACE_3)
	var values := preview_attributes()
	for attr in CombatAttributes.AttributeType.values():
		grid.add_child(_label("%s %+d" % [tr(ATTR_KEYS[attr]), values[attr]]))
	return grid


## Seletor de atributo: o item "nenhum" usa PICKER_NONE_ID (ver a constante);
## os atributos usam o próprio AttributeType como id. Os de `taken` aparecem na
## lista apagados, com o motivo.
func _attribute_picker(current: int, key: String, on_pick: Callable, taken: Array = []) -> OptionButton:
	var picker := OptionButton.new()
	picker.add_item(tr("CREATION.NONE"), PICKER_NONE_ID)
	for attr in CombatAttributes.AttributeType.values():
		var repeated: bool = attr != current and taken.has(attr)
		picker.add_item(tr("CREATION.PICKER_TAKEN").format({"attr": tr(ATTR_KEYS[attr])}) if repeated else tr(ATTR_KEYS[attr]), attr)
		picker.set_item_disabled(picker.item_count - 1, repeated)
	picker.select(picker.get_item_index(PICKER_NONE_ID if current == NONE else current))
	## Fechado, a largura não muda conforme o item escolhido.
	picker.fit_to_longest_item = false
	picker.custom_minimum_size = Vector2(RACE_INFO_WIDTH, T.BUTTON_MIN_HEIGHT)
	picker.set_meta("focus_key", key)
	picker.focus_mode = Control.FOCUS_ALL
	picker.mouse_entered.connect(picker.grab_focus)
	picker.item_selected.connect(func(index: int) -> void:
		var id := picker.get_item_id(index)
		on_pick.call(NONE if id == PICKER_NONE_ID else id))
	return picker


func _cost_text(data: StudentClassData) -> String:
	return "%d %s" % [data.skill_cost_amount, tr(data.skill_cost_resource_key)]


func _fixed_text(values: Dictionary, prefix: String) -> String:
	var parts := PackedStringArray()
	for attr in values:
		parts.append("%s%d %s" % [prefix, values[attr], tr(ATTR_KEYS[attr])])
	return ", ".join(parts) if not parts.is_empty() else tr("CREATION.NONE")


func _find_focus_key(key: String) -> Control:
	for node in _body.find_children("*", "Control", true, false):
		if node.has_meta("focus_key") and node.get_meta("focus_key") == key:
			return node
	return null


func _restore_scroll(value: int) -> void:
	var restore := func() -> void:
		if is_instance_valid(_scroll):
			_scroll.scroll_vertical = value
	restore.call_deferred()


func _label(text: String, variation: StringName = &"") -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	return label


## Texto de coluna: quebra em vez de alargar a coluna.
func _wrapped(text: String) -> Label:
	var label := _label(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text: String, callback: Callable, key: String = "") -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(120, T.BUTTON_MIN_HEIGHT)
	btn.focus_mode = Control.FOCUS_ALL
	if key != "":
		btn.set_meta("focus_key", key)
	## Mouse sobre o item = foco (EXPERIENCE.md).
	btn.mouse_entered.connect(btn.grab_focus)
	btn.pressed.connect(callback)
	return btn


## Foco no próximo quadro (o nó acabou de ser criado), só se ele ainda
## estiver na árvore: um _render seguido ou a troca de cena pode tê-lo tirado.
func _focus_later(control: Control) -> void:
	var focus := func() -> void:
		if is_instance_valid(control) and control.is_inside_tree():
			control.grab_focus()
	focus.call_deferred()
