extends GdUnitTestSuite
## As telas do começo do jogo cabem inteiras na resolução base (640×360) e nas de
## um monitor de 768 linhas em tela cheia (680×384 no 1360, 683×384 no 1366):
## nada fora da tela, nada sobreposto, nenhuma rolagem. Queixa de quem joga:
## no passo Raça só apareciam 5 das 8 raças e os seletores saíam da tela.

const A := CombatAttributes.AttributeType
const Pseudo := preload("res://tests/fixtures/pseudo_locale.gd")
const Creation := preload("res://scenes/character_creation/character_creation.tscn")
const EggChoice := preload("res://scenes/egg_choice/egg_choice.tscn")
const MainMenu := preload("res://scenes/main_menu/main_menu.tscn")
const OptionsMenu := preload("res://scenes/main_menu/options_menu.tscn")

const EndingCard := preload("res://scenes/common/ending_card.gd")
const SaveSlots := preload("res://scenes/save_slots/save_slots.tscn")
const SAVE_DIR := "user://test_saves_layout/"

const SIZES: Array[Vector2i] = [Vector2i(640, 360), Vector2i(680, 384), Vector2i(683, 384)]


func _viewport(size: Vector2i) -> SubViewport:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = size
	viewport.gui_embed_subwindows = true
	add_child(viewport)
	return viewport


func _settle() -> void:
	for i in 3:
		await get_tree().process_frame


func _creation(viewport: SubViewport) -> Control:
	var screen = Creation.instantiate()
	screen.on_finished = func(_s: StudentData) -> void: pass
	screen.on_cancel = func() -> void: pass
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	screen.roll_rng = rng
	viewport.add_child(screen)
	screen.student_name = "Abcdefghijklmnop"
	return screen


## Os controles que o jogador lê ou aperta.
func _leaves(root: Node) -> Array[Control]:
	var result: Array[Control] = []
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if not (control is Label or control is BaseButton or control is LineEdit or control is TextureRect):
			continue
		if control.is_visible_in_tree() and not (control is Label and (control as Label).text == ""):
			result.append(control)
	return result


func _describe(control: Control) -> String:
	var text: String = str(control.get("text")) if "text" in control else ""
	return "%s '%s' %s" % [control.get_class(), text, control.get_global_rect()]


## Fora da tela, um sobre o outro, ou dentro de uma rolagem que precisa rolar.
func _problems(screen: Node, size: Vector2i, where: String) -> Array[String]:
	var found: Array[String] = []
	var area := Rect2(Vector2.ZERO, size)
	var leaves := _leaves(screen)
	for i in leaves.size():
		var rect := leaves[i].get_global_rect()
		if not area.encloses(rect):
			found.append("%s %s: fora da tela %s" % [where, size, _describe(leaves[i])])
		for j in range(i + 1, leaves.size()):
			if rect.grow(-0.5).intersects(leaves[j].get_global_rect().grow(-0.5)):
				found.append("%s %s: %s sobre %s" % [where, size, _describe(leaves[i]), _describe(leaves[j])])
	for node in screen.find_children("*", "ScrollContainer", true, false):
		var scroll := node as ScrollContainer
		## A lista de um seletor tem a rolagem interna dela, sem conteúdo à mostra.
		if scroll.get_child_count() == 0:
			continue
		if scroll.get_h_scroll_bar().visible or scroll.get_v_scroll_bar().visible:
			found.append("%s %s: barra de rolagem" % [where, size])
		var content := (scroll.get_child(0) as Control).get_combined_minimum_size()
		if content.x > scroll.size.x + 0.5 or content.y > scroll.size.y + 0.5:
			found.append("%s %s: conteúdo %s maior que a área %s" % [where, size, content, scroll.size])
	assert_int(leaves.size()).override_failure_message("%s: tela vazia" % where).is_greater(2)
	return found


func _check(screen: Node, size: Vector2i, where: String, problems: Array[String]) -> void:
	await _settle()
	problems.append_array(_problems(screen, size, where))


## Voltar e Avançar sempre à vista.
func _check_step(screen: Control, size: Vector2i, where: String, problems: Array[String]) -> void:
	await _check(screen, size, where, problems)
	assert_bool(screen._back.is_visible_in_tree()).is_true()
	assert_bool(screen._next.is_visible_in_tree()).is_true()


func _go(screen: Control, step: int) -> void:
	screen.step = step
	if step == screen.Step.ATTRIBUTES:
		screen._ensure_rolled()
	screen._render()


func _human_choices(screen: Control) -> void:
	screen.set_plus_choice(0, A.CONHECIMENTO)
	screen.set_plus_choice(1, A.RESISTENCIA)
	screen.set_plus_choice(2, A.SENTIDOS)
	screen.set_minus_choice(0, A.CONHECIMENTO)


func test_name_and_race_steps_fit() -> void:
	var problems: Array[String] = []
	for size in SIZES:
		var screen := _creation(_viewport(size))
		await _check_step(screen, size, "nome", problems)
		_go(screen, screen.Step.RACE)
		await _check_step(screen, size, "raça sem escolha", problems)
		for id in ContentDB.race_ids():
			screen.select_race(id)
			screen._render()
			await _check_step(screen, size, "raça %s" % id, problems)
		screen.select_race(&"humano")
		_human_choices(screen)
		screen._render()
		await _check_step(screen, size, "humano com escolhas", problems)
		for id in ContentDB.race_ids():
			assert_bool(screen._find_focus_key("race_%s" % id).is_visible_in_tree()).is_true()
		for key: String in ["plus_0", "plus_1", "plus_2", "minus_0"]:
			assert_bool(screen._find_focus_key(key).is_visible_in_tree()).is_true()
	assert_array(problems).is_empty()


func test_class_attributes_ambition_and_confirm_fit() -> void:
	var problems: Array[String] = []
	for size in SIZES:
		var screen := _creation(_viewport(size))
		screen.select_race(&"humano")
		_human_choices(screen)
		_go(screen, screen.Step.CLASS)
		await _check_step(screen, size, "classe sem escolha", problems)
		for class_id in ContentDB.student_class_ids():
			screen.select_class(class_id)
			_go(screen, screen.Step.CLASS)
			await _check_step(screen, size, "classe %s" % class_id, problems)
			_go(screen, screen.Step.ATTRIBUTES)
			await _check_step(screen, size, "atributos %s" % class_id, problems)
			for attr in CombatAttributes.AttributeType.values():
				assert_bool(screen._find_focus_key("minus_point_%d" % attr).is_visible_in_tree()).is_true()
				assert_bool(screen._find_focus_key("plus_point_%d" % attr).is_visible_in_tree()).is_true()
			screen.select_ambition(StudentData.Ambition.MAIOR_DOMADOR)
			_go(screen, screen.Step.AMBITION)
			await _check_step(screen, size, "ambição %s" % class_id, problems)
			for race_id in ContentDB.race_ids():
				screen.select_race(race_id)
				_go(screen, screen.Step.CONFIRM)
				await _check_step(screen, size, "confirmação %s %s" % [race_id, class_id], problems)
			screen._error.text = tr("CREATION.ERR_CONFIRM")
			await _check_step(screen, size, "confirmação com erro", problems)
	assert_array(problems).is_empty()


func test_picker_list_fits_and_says_why_an_attribute_is_off() -> void:
	for size in SIZES:
		var viewport := _viewport(size)
		var screen := _creation(viewport)
		screen.select_race(&"humano")
		screen.set_plus_choice(0, A.COMBATE)
		_go(screen, screen.Step.RACE)
		await _settle()
		for key: String in ["plus_1", "minus_0"]:
			var picker: OptionButton = screen._find_focus_key(key)
			picker.show_popup()
			await _settle()
			var popup := picker.get_popup()
			assert_bool(popup.visible).is_true()
			assert_bool(Rect2i(Vector2i.ZERO, size).encloses(Rect2i(popup.position, popup.size))) \
					.override_failure_message("lista %s %s fora de %s: %s %s" % [key, picker.get_global_rect(), size, popup.position, popup.size]).is_true()
			popup.hide()
		var taken: OptionButton = screen._find_focus_key("plus_1")
		var index := taken.get_item_index(A.COMBATE)
		assert_bool(taken.is_item_disabled(index)).is_true()
		assert_str(taken.get_item_text(index)).is_equal("Combate (já escolhido)")
		## No próprio seletor e no −1 ele continua escolhível.
		var own: OptionButton = screen._find_focus_key("plus_0")
		assert_bool(own.is_item_disabled(own.get_item_index(A.COMBATE))).is_false()
		assert_str(own.get_item_text(own.selected)).is_equal("Combate")
		var minus: OptionButton = screen._find_focus_key("minus_0")
		assert_bool(minus.is_item_disabled(minus.get_item_index(A.COMBATE))).is_false()


func _push(viewport: SubViewport, event: InputEvent) -> void:
	event.set("pressed", true)
	viewport.push_input(event)
	var release := event.duplicate() as InputEvent
	release.set("pressed", false)
	viewport.push_input(release)


func _action_events(action: StringName, joypad: bool) -> InputEvent:
	for event in InputMap.action_get_events(action):
		if joypad == (event is InputEventJoypadButton) and (event is InputEventKey or event is InputEventJoypadButton):
			return event.duplicate()
	return null


## Abrir, andar e escolher só com teclado e só com controle.
func test_picker_works_with_keyboard_and_gamepad() -> void:
	for joypad: bool in [false, true]:
		var viewport := _viewport(SIZES[0])
		var screen := _creation(viewport)
		screen.select_race(&"humano")
		_go(screen, screen.Step.RACE)
		await _settle()
		var picker: OptionButton = screen._find_focus_key("plus_0")
		picker.grab_focus()
		_push(viewport, _action_events(&"ui_accept", joypad))
		await _settle()
		assert_bool(picker.get_popup().visible).override_failure_message("não abriu (controle: %s)" % joypad).is_true()
		for action: StringName in [&"ui_down", &"ui_accept"]:
			await _settle()
			var event := _action_events(action, joypad)
			if joypad:
				## A lista só atende o controle cujo evento o Input registrou.
				event.set("device", 0)
				event.set("pressed", true)
				Input.parse_input_event(event)
				Input.flush_buffered_events()
			_push(viewport, event)
		await _settle()
		assert_int(screen.plus_choices[0]).override_failure_message("não escolheu (controle: %s)" % joypad).is_not_equal(-1)


func test_main_menu_fits() -> void:
	var problems: Array[String] = []
	for size in SIZES:
		var screen: Control = MainMenu.instantiate()
		_viewport(size).add_child(screen)
		await _check(screen, size, "main_menu.tscn", problems)
	assert_array(problems).is_empty()


## Com a Acessibilidade (Story 9.9) as Opções não cabem sem rolar. A rolagem é só
## vertical, o Voltar fica sempre à vista e o foco leva cada item inteiro para a
## tela, nos três tamanhos de texto.
func test_options_menu_scrolls_to_every_item_and_keeps_back_in_sight() -> void:
	var previous_path := Settings.path
	Settings.path = "user://test_settings_menu.cfg"
	Settings.load_file()
	for level in 3:
		Access.set_value(&"text_size", level)
		for size in SIZES:
			var screen: Control = OptionsMenu.instantiate()
			_viewport(size).add_child(screen)
			await _settle()
			var area := Rect2(Vector2.ZERO, size).grow(0.5)
			var scroll: ScrollContainer = screen.panel.scrolls()[0]
			var where := "%s texto %d" % [size, level]
			assert_bool(area.encloses(screen._back.get_global_rect())).override_failure_message(where + " Voltar").is_true()
			assert_bool(scroll.get_global_rect().intersects(screen._back.get_global_rect())).is_false()
			assert_bool((scroll.get_child(0) as Control).get_combined_minimum_size().x <= scroll.size.x + 0.5) \
					.override_failure_message(where + " largura").is_true()
			for item: Control in screen.panel.ring():
				item.grab_focus()
				await _settle()
				assert_bool(scroll.get_global_rect().grow(0.5).encloses(item.get_global_rect())) \
						.override_failure_message("%s %s %s fora da rolagem %s" % [where, item.name, item.get_global_rect(), scroll.get_global_rect()]).is_true()
	DirAccess.remove_absolute(Settings.path)
	Settings.path = previous_path
	Settings.load_file()

func test_egg_choice_fits() -> void:
	var problems: Array[String] = []
	for size in SIZES:
		for class_id in ContentDB.student_class_ids():
			var screen = EggChoice.instantiate()
			screen.student_class = class_id
			screen.on_cancel = func() -> void: pass
			_viewport(size).add_child(screen)
			await _check(screen, size, "ovos %s" % class_id, problems)
			for species in StarterEggs.EGG_SPECIES:
				screen.select_egg(species)
				await _check(screen, size, "nome do ovo %s %s" % [species, class_id], problems)
				screen.set_creature_name("")
				await _check(screen, size, "nome vazio %s %s" % [species, class_id], problems)
				screen.go_back()
	assert_array(problems).is_empty()


## Story 9.9: com o texto maior os passos podem rolar na vertical, nunca na
## horizontal, e o foco leva cada controle inteiro para a tela.
func _assert_reachable(screen: Control, size: Vector2i, where: String) -> void:
	await _settle()
	var area := Rect2(Vector2.ZERO, size).grow(0.5)
	for node in screen.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree() or not (control is Label or control is BaseButton or control is LineEdit):
			continue
		var rect := control.get_global_rect()
		assert_bool(rect.position.x >= -0.5 and rect.end.x <= size.x + 0.5) \
				.override_failure_message("%s: sai pelo lado %s" % [where, _describe(control)]).is_true()
		if control.focus_mode == Control.FOCUS_ALL and not (control is BaseButton and (control as BaseButton).disabled):
			control.grab_focus()
			await _settle()
			assert_bool(area.encloses(control.get_global_rect())) \
					.override_failure_message("%s: fora da tela %s" % [where, _describe(control)]).is_true()


func test_start_screens_work_at_every_text_size() -> void:
	var previous_path := Settings.path
	Settings.path = "user://test_settings_start.cfg"
	Settings.load_file()
	for level in [1, 2]:
		Access.set_value(&"text_size", level)
		for size in SIZES:
			var screen := _creation(_viewport(size))
			screen.select_race(&"humano")
			_human_choices(screen)
			screen.select_class(ContentDB.student_class_ids()[0])
			screen.select_ambition(StudentData.Ambition.MAIOR_DOMADOR)
			for step: int in screen.Step.values():
				_go(screen, step)
				await _assert_reachable(screen, size, "passo %d %s texto %d" % [step, size, level])
			var eggs: Control = EggChoice.instantiate()
			_viewport(size).add_child(eggs)
			await _assert_reachable(eggs, size, "ovos %s texto %d" % [size, level])
	DirAccess.remove_absolute(Settings.path)
	Settings.path = previous_path
	Settings.load_file()


## Story 10.5/10.7: o cartão de fim e a lista de saves com um save concluído.
func test_ending_card_and_save_list_fit() -> void:
	var problems: Array[String] = []
	var previous_service := SaveManager.service
	var previous_player := GameState.player
	var previous_slot := SaveManager.current_slot
	SaveManager.service = SaveService.new(SAVE_DIR)
	var data := PlayerData.new()
	data.student = StudentData.new()
	data.student.student_name = "Abcdefghijklmnop"
	data.inventory.tamed_creatures.append(CreatureFactory.from_species(&"serpente_basilisco", 30))
	data.calendar.fired_beats = [Confrontation.ENDING]
	GameState.player = data
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		assert_bool(SaveManager.save_game(slot, Vector2.ZERO)).is_true()
	for size in SIZES:
		var card := EndingCard.new()
		_viewport(size).add_child(card)
		card.open()
		card._show_status("ENDING.NO_SLOT")
		await _check(card, size, "cartão do fim", problems)
		var slots: SaveSlotsUI = SaveSlots.instantiate()
		_viewport(size).add_child(slots)
		slots.open_for_load()
		await _check(slots, size, "lista de saves", problems)
		slots.open_for_save(func() -> Vector2: return Vector2.ZERO)
		await _check(slots, size, "lista de saves ao gravar", problems)
	SaveManager.service = previous_service
	SaveManager.current_slot = previous_slot
	GameState.player = previous_player
	for file in DirAccess.get_files_at(SAVE_DIR):
		DirAccess.remove_absolute(SAVE_DIR.path_join(file))
	assert_array(problems).is_empty()


## Story 10.7: as mesmas telas com 30% a mais de texto.
func test_start_screens_fit_with_longer_text() -> void:
	var previous := TranslationServer.get_locale()
	var pseudo := Pseudo.install()
	await test_name_and_race_steps_fit()
	await test_class_attributes_ambition_and_confirm_fit()
	await test_main_menu_fits()
	await test_options_menu_scrolls_to_every_item_and_keeps_back_in_sight()
	await test_egg_choice_fits()
	await test_ending_card_and_save_list_fit()
	TranslationServer.remove_translation(pseudo)
	TranslationServer.set_locale(previous)
