extends Control

## Conexão do PvP (Story 8.3): escolher o save cujo time vai lutar, hospedar ou
## entrar em LAN por IP e, conectados, abrir a partida 1v1
## (scenes/pvp/pvp_match.tscn). O ENet local é provisório até a 8.1 (Steam).

const PVP_SCENE := "res://scenes/pvp/pvp_match.tscn"

var _status_label: Label
var _ip_list_label: Label
var _ip_input: LineEdit
var _host_button: Button
## slot -> botão de escolha do time (só os slots com criatura ficam ligados).
var _slot_buttons: Dictionary = {}


func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	GameState.pvp_team = []
	_build_ui()
	NetworkManager.player_connected.connect(_on_player_connected)
	NetworkManager.connection_succeeded.connect(_on_connection_succeeded)
	NetworkManager.connection_failed.connect(_on_connection_failed)
	_select_first_slot()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.08, 0.1, 0.14, 1.0)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	var panel := VBoxContainer.new()
	panel.position = Vector2(60, 16)
	panel.custom_minimum_size = Vector2(420, 0)
	add_child(panel)

	_add_label(panel, tr("MULTI.TITLE"))
	_add_label(panel, tr("MULTI.TEAM"))
	var group := ButtonGroup.new()
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var button := _add_button(panel, "", _select_slot.bind(slot))
		button.toggle_mode = true
		button.button_group = group
		_slot_buttons[slot] = button
		_fill_slot(slot)

	_host_button = _add_button(panel, tr("MULTI.HOST"), _on_host_pressed)
	_ip_list_label = _add_label(panel, "")
	_ip_input = LineEdit.new()
	_ip_input.placeholder_text = tr("MULTI.IP_PLACEHOLDER")
	panel.add_child(_ip_input)
	_add_button(panel, tr("MULTI.JOIN"), _on_join_pressed)
	_status_label = _add_label(panel, "")
	_add_button(panel, tr("COMMON.BACK"), _on_back_pressed)


func _add_label(parent: Node, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	parent.add_child(label)
	return label


func _add_button(parent: Node, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	button.mouse_entered.connect(button.grab_focus)
	parent.add_child(button)
	return button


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
	button.disabled = info.state != SaveService.STATE_OK or info.lead_name == ""


func _select_first_slot() -> void:
	for slot: int in _slot_buttons:
		var button: Button = _slot_buttons[slot]
		if not button.disabled:
			_select_slot(slot)
			button.grab_focus()
			return
	_status_label.text = tr("MULTI.NEED_TEAM")
	_host_button.grab_focus()


## Lê o save e guarda o time em cópias: nada do PvP volta para o arquivo.
func _select_slot(slot: int) -> void:
	var data := SaveManager.load_slot(slot)
	GameState.pvp_team = []
	if data != null:
		GameState.pvp_team = CombatNetBridge.pack_team(data.player_data.inventory.tamed_creatures)
	_slot_buttons[slot].button_pressed = not GameState.pvp_team.is_empty()
	_status_label.text = "" if not GameState.pvp_team.is_empty() else tr("MULTI.NEED_TEAM")


func _has_team() -> bool:
	if GameState.pvp_team.is_empty():
		_status_label.text = tr("MULTI.NEED_TEAM")
		return false
	return true


func _on_host_pressed() -> void:
	if not _has_team():
		return
	if not NetworkManager.host_game():
		_status_label.text = tr("MULTI.ERR_HOST")
		return
	var ips := NetworkManager.get_lan_ip_candidates()
	_ip_list_label.text = tr("MULTI.YOUR_IP").format({"ips": ", ".join(ips)}) if not ips.is_empty() else tr("MULTI.NO_IP")
	_status_label.text = tr("MULTI.WAITING")


func _on_join_pressed() -> void:
	if not _has_team():
		return
	var ip := _ip_input.text.strip_edges()
	if ip.is_empty():
		_status_label.text = tr("MULTI.ERR_NO_IP_TYPED")
		return
	if not NetworkManager.join_game(ip):
		_status_label.text = tr("MULTI.ERR_CONNECT")
		return
	_status_label.text = tr("MULTI.CONNECTING")


## So' dispara no lado do HOST (quem aceita a conexao).
func _on_player_connected(_peer_id: int) -> void:
	if not NetworkManager.is_host:
		return
	_status_label.text = tr("MULTI.PLAYER_CONNECTED")
	get_tree().change_scene_to_file(PVP_SCENE)


## So' dispara no lado do CLIENTE (confirmacao de que a conexao deu certo).
func _on_connection_succeeded() -> void:
	_status_label.text = tr("MULTI.CONNECTED")
	get_tree().change_scene_to_file(PVP_SCENE)


func _on_connection_failed() -> void:
	_status_label.text = tr("MULTI.ERR_CONNECT")


func _on_back_pressed() -> void:
	NetworkManager.disconnect_game()
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
