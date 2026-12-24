extends Control

## Conexão do PvP: escolher o save cujo time vai lutar, criar uma sala ou entrar
## numa da lista (Story 8.1, pelo NetworkManager) e, conectados, abrir a partida
## 1v1 (scenes/pvp/pvp_match.tscn, Story 8.3). Cabe em 640×360.

const PVP_SCENE := "res://scenes/pvp/pvp_match.tscn"
const MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const COLOR_FOCUS := Color("#f2c14e")
const PANEL_WIDTH := 608.0

## O que a tela está fazendo; decide o que fica ligado.
enum Mode { NO_STEAM, IDLE, LISTING, WAITING }

## Trocar de cena. Vazio = pela árvore; os testes injetam o seu.
var scene_runner := Callable()
## O teste local (127.0.0.1) só existe em build de debug.
var local_tools := OS.is_debug_build()

var _mode := Mode.NO_STEAM
var _steam_ready := false
## Onde o foco estava quando a espera começou: volta para lá quando ela acaba.
var _focus_before_wait: Button
var _status_label: Label
var _empty_label: Label
var _create_button: Button
var _refresh_button: Button
var _retry_button: Button
var _cancel_button: Button
var _back_button: Button
var _local_row: HBoxContainer
var _local_host_button: Button
var _local_join_button: Button
var _room_list: VBoxContainer
var _room_buttons: Array[Button] = []
## slot -> botão de escolha do time (só os slots com criatura ficam ligados).
var _slot_buttons: Dictionary = {}


func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	GameState.pvp_team = []
	_build_ui()
	NetworkManager.host_ready.connect(_on_host_ready)
	NetworkManager.player_connected.connect(_on_player_connected)
	NetworkManager.connection_succeeded.connect(_on_connection_succeeded)
	NetworkManager.connection_failed.connect(_on_connection_failed)
	NetworkManager.rooms_listed.connect(_on_rooms_listed)
	## Sobra de uma ida anterior não pode deixar sala aberta.
	NetworkManager.disconnect_game()
	_select_first_slot()
	_start_online()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if _mode == Mode.WAITING or _mode == Mode.LISTING:
		_on_cancel_pressed()
	else:
		_on_back_pressed()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.08, 0.1, 0.14, 1.0)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	var panel := VBoxContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 1.0
	panel.offset_left = -PANEL_WIDTH / 2.0
	panel.offset_right = PANEL_WIDTH / 2.0
	panel.offset_top = 8.0
	panel.offset_bottom = -8.0
	add_child(panel)

	_add_label(panel, tr("MULTI.TITLE"))
	_add_label(panel, tr("MULTI.TEAM"))
	var slots := _add_row(panel)
	var group := ButtonGroup.new()
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var button := _add_button(slots, "", _select_slot.bind(slot))
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_slot_buttons[slot] = button
		_fill_slot(slot)

	var actions := _add_row(panel)
	_create_button = _add_button(actions, tr("MULTI.CREATE"), _on_create_pressed)
	_refresh_button = _add_button(actions, tr("MULTI.REFRESH"), _start_online)
	_retry_button = _add_button(actions, tr("MULTI.RETRY"), _start_online)

	_add_label(panel, tr("MULTI.ROOMS"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	_room_list = VBoxContainer.new()
	_room_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_room_list)
	_empty_label = _add_label(_room_list, tr("MULTI.NO_ROOMS"))

	_status_label = _add_label(panel, "")
	## Duas linhas guardadas: a tela não pula quando o aviso é longo.
	_status_label.custom_minimum_size = Vector2(0, 48)

	_local_row = _add_row(panel)
	var local_label := _add_label(_local_row, tr("MULTI.LOCAL"))
	local_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_local_host_button = _add_button(_local_row, tr("MULTI.HOST"), _on_local_host_pressed)
	_local_join_button = _add_button(_local_row, tr("MULTI.JOIN"), _on_local_join_pressed)
	_local_row.visible = local_tools

	var bottom := _add_row(panel)
	_cancel_button = _add_button(bottom, tr("MULTI.CANCEL"), _on_cancel_pressed)
	_back_button = _add_button(bottom, tr("COMMON.BACK"), _on_back_pressed)


func _add_row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	return row


func _add_label(parent: Node, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	parent.add_child(label)
	return label


func _add_button(parent: Node, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	var focus_style := StyleBoxFlat.new()
	focus_style.draw_center = false
	focus_style.border_color = COLOR_FOCUS
	focus_style.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus_style)
	button.pressed.connect(callback)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())
	parent.add_child(button)
	return button


## Liga o que vale no modo atual, refaz o anel de foco e não deixa o foco sumir.
func _set_mode(mode: Mode) -> void:
	var was_busy := _mode == Mode.WAITING or _mode == Mode.LISTING
	var busy := mode == Mode.WAITING or mode == Mode.LISTING
	if busy and not was_busy and is_inside_tree():
		_focus_before_wait = get_viewport().gui_get_focus_owner() as Button
	_mode = mode
	var waiting := mode == Mode.WAITING
	var online := mode == Mode.IDLE or mode == Mode.LISTING
	_create_button.disabled = not online
	_refresh_button.disabled = mode != Mode.IDLE
	_retry_button.visible = not _steam_ready and not waiting
	_cancel_button.visible = waiting or mode == Mode.LISTING
	_local_host_button.disabled = waiting
	_local_join_button.disabled = waiting
	for button: Button in _slot_buttons.values():
		button.disabled = waiting or not button.get_meta(&"playable", false)
	for button in _room_buttons:
		button.disabled = not online
	_link_focus()
	if was_busy and not busy and is_instance_valid(_focus_before_wait) and _focus_before_wait in _focus_ring():
		_focus_before_wait.grab_focus()
	_ensure_focus()


## Os controles que podem receber foco agora, na ordem da tela.
func _focus_ring() -> Array[Button]:
	var all: Array[Button] = []
	all.assign(_slot_buttons.values())
	all.append_array([_create_button, _refresh_button, _retry_button])
	all.append_array(_room_buttons)
	if local_tools:
		all.append_array([_local_host_button, _local_join_button])
	all.append_array([_cancel_button, _back_button])
	return all.filter(func(button: Button) -> bool: return button.visible and not button.disabled)


func _link_focus() -> void:
	var ring := _focus_ring()
	for button: Button in _slot_buttons.values() + [_create_button, _refresh_button, _retry_button, _local_host_button, _local_join_button, _cancel_button, _back_button] + _room_buttons:
		button.focus_mode = Control.FOCUS_ALL if button in ring else Control.FOCUS_NONE
	for i in ring.size():
		var previous := ring[i].get_path_to(ring[(i - 1 + ring.size()) % ring.size()])
		var next := ring[i].get_path_to(ring[(i + 1) % ring.size()])
		ring[i].focus_neighbor_top = previous
		ring[i].focus_neighbor_left = previous
		ring[i].focus_previous = previous
		ring[i].focus_neighbor_bottom = next
		ring[i].focus_neighbor_right = next
		ring[i].focus_next = next


func _ensure_focus() -> void:
	if not is_inside_tree():
		return
	var ring := _focus_ring()
	var current := get_viewport().gui_get_focus_owner()
	if current is Button and current in ring:
		return
	for button: Button in [_cancel_button, _create_button, _retry_button]:
		if button in ring:
			button.grab_focus()
			return
	if not ring.is_empty():
		ring[0].grab_focus()


## Texto do slot; sem criatura (vazio, rasgado ou time vazio) não dá para lutar.
func _fill_slot(slot: int) -> void:
	var info := SaveManager.slot_info(slot)
	var button: Button = _slot_buttons[slot]
	var text := tr("SAVE.EMPTY")
	if info.state == SaveService.STATE_TORN:
		text = tr("SAVE.TORN")
	elif info.state == SaveService.STATE_OK:
		text = tr("SAVE.NO_CREATURES") if info.lead_name == "" else tr("SAVE.LEAD").format({"name": info.lead_name, "level": info.lead_level})
	button.text = tr("SAVE.SLOT").format({"n": slot, "summary": text})
	button.tooltip_text = button.text
	button.set_meta(&"playable", info.state == SaveService.STATE_OK and info.lead_name != "")
	button.disabled = not button.get_meta(&"playable")


func _select_first_slot() -> void:
	for slot: int in _slot_buttons:
		var button: Button = _slot_buttons[slot]
		if not button.disabled:
			_select_slot(slot)
			return


## Lê o save e guarda o time em cópias: nada do PvP volta para o arquivo.
func _select_slot(slot: int) -> void:
	var data := SaveManager.load_slot(slot)
	GameState.pvp_team = []
	if data != null:
		GameState.pvp_team = CombatNetBridge.pack_team(data.player_data.inventory.tamed_creatures)
	_slot_buttons[slot].button_pressed = not GameState.pvp_team.is_empty()
	## Trocar de save não apaga o aviso do Steam.
	if GameState.pvp_team.is_empty():
		_status_label.text = tr("MULTI.NEED_TEAM")
	elif _status_label.text == tr("MULTI.NEED_TEAM"):
		_status_label.text = ""


func _has_team() -> bool:
	if GameState.pvp_team.is_empty():
		_status_label.text = tr("MULTI.NEED_TEAM")
		return false
	return true


## Inicia o Steam (ou confere que ele continua aberto) e pede a lista de salas.
## Serve ao abrir a tela, ao "Atualizar" e ao "Tentar de novo".
func _start_online() -> void:
	var reason := NetworkManager.start_online()
	_steam_ready = reason == ""
	_clear_rooms()
	_empty_label.visible = false
	if not _steam_ready:
		_status_label.text = tr(reason)
		_set_mode(Mode.NO_STEAM)
		return
	_set_mode(Mode.IDLE)
	if NetworkManager.refresh_rooms():
		_status_label.text = tr("MULTI.SEARCHING")
		_set_mode(Mode.LISTING)


func _clear_rooms() -> void:
	for button in _room_buttons:
		_room_list.remove_child(button)
		button.queue_free()
	_room_buttons.clear()


func _on_rooms_listed(rooms: Array[Dictionary]) -> void:
	if _mode != Mode.LISTING:
		return
	_clear_rooms()
	for room in rooms:
		var host: String = room.host if room.host != "" else tr("MULTI.UNKNOWN_HOST")
		var button := _add_button(_room_list, "", _on_room_pressed.bind(room.id))
		## O nome é de outra pessoa: não pode ser tratado como chave de tradução.
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.text = tr("MULTI.ROOM").format({"host": host})
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_room_buttons.append(button)
	_empty_label.visible = rooms.is_empty()
	_status_label.text = "" if not GameState.pvp_team.is_empty() else tr("MULTI.NEED_TEAM")
	_set_mode(Mode.IDLE)


func _on_create_pressed() -> void:
	if not _has_team() or not NetworkManager.create_room():
		return
	_wait("MULTI.CREATING")


func _on_room_pressed(room_id: int) -> void:
	if not _has_team() or not NetworkManager.join_room(room_id):
		return
	_wait("MULTI.CONNECTING")


func _wait(status_key: String) -> void:
	_status_label.text = tr(status_key)
	_set_mode(Mode.WAITING)


func _on_local_host_pressed() -> void:
	if not _has_team():
		return
	_wait("MULTI.WAITING")
	if not NetworkManager.host_game():
		_on_connection_failed("MULTI.ERR_HOST")


func _on_local_join_pressed() -> void:
	if not _has_team():
		return
	_wait("MULTI.CONNECTING")
	if not NetworkManager.join_game("127.0.0.1"):
		_on_connection_failed("MULTI.ERR_CONNECT")


## A sala do Steam ficou pronta depois de "Criando a sala...".
func _on_host_ready() -> void:
	if _mode == Mode.WAITING:
		_status_label.text = tr("MULTI.WAITING")


## So' dispara no lado do HOST (quem aceita a conexao).
func _on_player_connected(_peer_id: int) -> void:
	if not NetworkManager.is_host:
		return
	_status_label.text = tr("MULTI.PLAYER_CONNECTED")
	_change_scene(PVP_SCENE)


## So' dispara no lado do CLIENTE (confirmacao de que a conexao deu certo).
func _on_connection_succeeded() -> void:
	_status_label.text = tr("MULTI.CONNECTED")
	_change_scene(PVP_SCENE)


func _on_connection_failed(reason: String) -> void:
	_status_label.text = tr(reason)
	_empty_label.visible = _steam_ready and _room_buttons.is_empty()
	_set_mode(Mode.IDLE if _steam_ready else Mode.NO_STEAM)


func _on_cancel_pressed() -> void:
	NetworkManager.disconnect_game()
	_status_label.text = ""
	_empty_label.visible = _steam_ready and _room_buttons.is_empty()
	_set_mode(Mode.IDLE if _steam_ready else Mode.NO_STEAM)


func _on_back_pressed() -> void:
	NetworkManager.disconnect_game()
	_change_scene(MENU_SCENE)


func _change_scene(path: String) -> void:
	if scene_runner.is_valid():
		scene_runner.call(path)
	else:
		get_tree().change_scene_to_file(path)
