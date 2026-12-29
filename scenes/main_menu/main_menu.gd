extends Control

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const LoadTimer := preload("res://common/load_timer.gd")
var save_slots_scene: PackedScene = preload("res://scenes/save_slots/save_slots.tscn")

func _ready() -> void:
	MusicDirector.play_menu()
	anchor_right = 1.0
	anchor_bottom = 1.0
	_build_ui()
	LoadTimer.booted(get_tree())

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = T.NIGHT_900
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	var title := Label.new()
	title.text = "School Tamers"
	title.position = Vector2(48, 40)
	title.theme_type_variation = UiTheme.LABEL_TITLE
	add_child(title)

	var buttons := VBoxContainer.new()
	buttons.position = Vector2(48, 88)
	buttons.custom_minimum_size = Vector2(220, 0)
	add_child(buttons)

	_add_menu_button(buttons, tr("MENU.NEW_GAME"), _on_new_game_pressed)
	_add_menu_button(buttons, tr("MENU.CONTINUE"), _on_continue_pressed)
	_add_menu_button(buttons, tr("MENU.MULTIPLAYER"), _on_multiplayer_pressed)
	_add_menu_button(buttons, tr("MENU.OPTIONS"), _on_options_pressed)
	_add_menu_button(buttons, tr("MENU.QUIT"), _on_quit_pressed)
	## Sem um foco de partida, teclado e controle não chegam a botão nenhum.
	var list := buttons.get_children()
	for i in list.size():
		var button := list[i] as Button
		var previous := button.get_path_to(list[(i - 1 + list.size()) % list.size()])
		var next := button.get_path_to(list[(i + 1) % list.size()])
		button.focus_neighbor_top = previous
		button.focus_neighbor_bottom = next
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.get_path_to(button)
		button.focus_previous = previous
		button.focus_next = next
	(list[0] as Button).grab_focus.call_deferred()

func _add_menu_button(parent: VBoxContainer, label: String, callback: Callable) -> void:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(220, 28)
	btn.pressed.connect(callback)
	btn.mouse_entered.connect(btn.grab_focus)
	parent.add_child(btn)

func _on_new_game_pressed() -> void:
	## Garante que o overworld sempre abre puramente solo por aqui, mesmo se
	## sobrou uma sessao de rede ativa de uma ida anterior ao Multiplayer.
	NetworkManager.disconnect_game()
	SaveManager.pending_load_data = null
	SaveManager.current_slot = 0
	GameState.pending_student = null
	GameState.pending_starter = null
	## Story 2.1: o Novo Jogo passa pela criação do aluno antes do overworld.
	get_tree().change_scene_to_file("res://scenes/character_creation/character_creation.tscn")

func _on_continue_pressed() -> void:
	NetworkManager.disconnect_game()
	GameState.pending_student = null
	GameState.pending_starter = null
	var slots: SaveSlotsUI = save_slots_scene.instantiate()
	var opener := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	add_child(slots)
	slots.open_for_load()
	if opener != null:
		slots.closed.connect(opener.grab_focus)

func _on_multiplayer_pressed() -> void:
	GameState.pending_student = null
	GameState.pending_starter = null
	get_tree().change_scene_to_file("res://scenes/multiplayer_menu/multiplayer_menu.tscn")

func _on_options_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/options_menu.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
