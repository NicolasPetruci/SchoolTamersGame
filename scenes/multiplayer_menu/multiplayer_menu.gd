extends Control

## Lobby do PvP: escolher o save cujo time vai lutar, ver o ranking dele e
## procurar um oponente da liga (Story 8.2, Matchmaker). Conectados, abre a
## partida 1v1 (scenes/pvp/pvp_match.tscn, Story 8.3). Cabe em 640×360.
## Ao abrir, cobra quem saiu no meio de uma partida (Story 8.7).

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const PVP_SCENE := "res://scenes/pvp/pvp_match.tscn"
const MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const COLOR_FOCUS := T.STAR_GOLD
const PANEL_WIDTH := 608.0

## O que a tela está fazendo; decide o que fica ligado.
enum Mode { NO_STEAM, IDLE, SEARCHING, WAITING }

## Trocar de cena. Vazio = pela árvore; os testes injetam o seu.
var scene_runner := Callable()
## O teste local (127.0.0.1) só existe em build de debug.
var local_tools := BuildFlags.debug_tools

var matchmaker: Matchmaker
## O aviso da punição (Story 8.7); null se não houve.
var penalty_dialog: ChoiceDialog

var _mode := Mode.NO_STEAM
## Slots com punição que não pôde ser gravada: não jogam até ela entrar.
var _unpaid: Array[int] = []
var _steam_ready := false
## Ranking do save escolhido; null sem save.
var _ranked: RankedState
## Onde o foco estava quando a espera começou: volta para lá quando ela acaba.
var _focus_before_wait: Button
var _status_label: Label
var _league_label: Label
var _points_label: Label
var _streak_label: Label
var _search_button: Button
var _retry_button: Button
var _cancel_button: Button
var _back_button: Button
var _local_row: HBoxContainer
var _local_host_button: Button
var _local_join_button: Button
## slot -> botão de escolha do time (só os slots com criatura ficam ligados).
var _slot_buttons: Dictionary = {}


func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	GameState.pvp_team = {}
	GameState.pvp_slot = 0
	## Antes de tudo: a tela já mostra o ranking com a punição.
	var notice := _charge_desertions()
	_build_ui()
	NetworkManager.host_ready.connect(_on_host_ready)
	NetworkManager.player_connected.connect(_on_player_connected)
	NetworkManager.connection_succeeded.connect(_on_connection_succeeded)
	NetworkManager.connection_failed.connect(_on_connection_failed)
	## Sobra de uma ida anterior não pode deixar sala aberta.
	NetworkManager.disconnect_game()
	matchmaker = Matchmaker.new(NetworkManager.steam)
	matchmaker.stopped.connect(_on_search_stopped)
	_select_first_slot()
	_start_online()
	## Sem time só porque o slot ficou travado: o aviso de baixo diz o motivo certo.
	if not _unpaid.is_empty() and _status_label.text == tr("MULTI.NEED_TEAM"):
		_status_label.text = tr("RANK.LEFT_NOT_SAVED").format({"slot": _unpaid[0]})
	if notice != "":
		penalty_dialog = OverworldUiScript.open_choice(self, notice, [tr("COMMON.OK")])


## Cobra cada slot que ficou com a marca de partida aberta, uma vez: a mesma
## gravação tira a marca. Devolve o aviso ("" = nada a avisar). O que não gravou
## não é dado como aplicado e é tentado de novo na próxima abertura.
func _charge_desertions() -> String:
	var charged := {}
	var saves := 0
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var ranked := SaveManager.ranked_of(slot)
		if ranked == null:
			continue
		saves += 1
		if not ranked.open_match:
			continue
		var penalty := RankedRules.apply_desertion(ranked)
		if SaveManager.save_ranked(slot, penalty.after):
			charged[slot] = penalty
		else:
			_unpaid.append(slot)
	var lines: Array[String] = []
	for slot: int in charged:
		var lost: int = charged[slot].lost
		var key := "RANK.LEFT"
		if lost == 0:
			key = "RANK.LEFT_AT_ZERO"
		elif lost < charged[slot].penalty:
			key = "RANK.LEFT_FLOOR"
		var line := tr(key).format({"n": lost})
		## Com mais de um save, diz de qual saiu.
		if saves > 1:
			line = tr("RANK.LEFT_SLOT").format({"slot": slot, "name": SaveManager.slot_info(slot).player_name, "text": line})
		lines.append(line)
	for slot in _unpaid:
		lines.append(tr("RANK.LEFT_NOT_SAVED").format({"slot": slot}))
	return "\n".join(PackedStringArray(lines))


func _process(delta: float) -> void:
	matchmaker.tick(delta)
	if _mode == Mode.SEARCHING and matchmaker.active:
		_show_search()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if _mode == Mode.WAITING or _mode == Mode.SEARCHING:
		_on_cancel_pressed()
	else:
		_on_back_pressed()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = T.NIGHT_900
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

	_add_label(panel, tr("MULTI.TITLE")).theme_type_variation = UiTheme.LABEL_TITLE
	_add_label(panel, tr("MULTI.TEAM"))
	var slots := _add_row(panel)
	var group := ButtonGroup.new()
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var button := _add_button(slots, "", _select_slot.bind(slot))
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		## Nome longo quebra a linha em vez de ser cortado.
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_slot_buttons[slot] = button
		_fill_slot(slot)

	var card := PanelContainer.new()
	panel.add_child(card)
	var ranking := _add_row(card)
	_league_label = _add_label(ranking, "")
	_points_label = _add_label(ranking, "")
	_streak_label = _add_label(ranking, "")
	for label: Label in [_league_label, _points_label, _streak_label]:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_show_ranking()

	var actions := _add_row(panel)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_search_button = _add_button(actions, tr("MATCH.START"), _on_search_pressed)
	_cancel_button = _add_button(actions, tr("MULTI.CANCEL"), _on_cancel_pressed)
	_retry_button = _add_button(actions, tr("MULTI.RETRY"), _start_online)

	_status_label = _add_label(panel, "")
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	## Ocupa a sobra: o que vem embaixo não pula quando o aviso cresce.
	_status_label.size_flags_vertical = Control.SIZE_EXPAND_FILL

	_local_row = _add_row(panel)
	var local_label := _add_label(_local_row, tr("MULTI.LOCAL"))
	local_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_local_host_button = _add_button(_local_row, tr("MULTI.HOST"), _on_local_host_pressed)
	_local_join_button = _add_button(_local_row, tr("MULTI.JOIN"), _on_local_join_pressed)
	_local_row.visible = local_tools

	var bottom := _add_row(panel)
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
	button.pressed.connect(callback)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())
	parent.add_child(button)
	return button


## Liga o que vale no modo atual, refaz o anel de foco e não deixa o foco sumir.
func _set_mode(mode: Mode) -> void:
	var was_busy := _mode == Mode.WAITING or _mode == Mode.SEARCHING
	var busy := mode == Mode.WAITING or mode == Mode.SEARCHING
	if busy and not was_busy and is_inside_tree():
		_focus_before_wait = get_viewport().gui_get_focus_owner() as Button
	_mode = mode
	_search_button.visible = not busy and _steam_ready
	_search_button.disabled = mode != Mode.IDLE
	_retry_button.visible = not _steam_ready and not busy
	_cancel_button.visible = busy
	_local_host_button.disabled = busy
	_local_join_button.disabled = busy
	for button: Button in _slot_buttons.values():
		button.disabled = busy or not button.get_meta(&"playable", false)
	_link_focus()
	if was_busy and not busy and is_instance_valid(_focus_before_wait) and _focus_before_wait in _focus_ring():
		_focus_before_wait.grab_focus()
	_ensure_focus()


## Os controles que podem receber foco agora, na ordem da tela.
func _focus_ring() -> Array[Button]:
	var all: Array[Button] = []
	all.assign(_slot_buttons.values())
	all.append_array([_search_button, _cancel_button, _retry_button])
	if local_tools:
		all.append_array([_local_host_button, _local_join_button])
	all.append(_back_button)
	return all.filter(func(button: Button) -> bool: return button.visible and not button.disabled)


func _link_focus() -> void:
	var ring := _focus_ring()
	for button: Button in _slot_buttons.values() + [_search_button, _cancel_button, _retry_button, _local_host_button, _local_join_button, _back_button]:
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
	for button: Button in [_cancel_button, _search_button, _retry_button]:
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
		text = tr("SAVE.NO_CREATURES") if info.lead_name == "" else tr("SAVE.LEAD").format({"name": Loc.t(info.lead_name), "level": info.lead_level})
	button.text = tr("SAVE.SLOT").format({"n": slot, "summary": text})
	button.tooltip_text = button.text
	button.set_meta(&"playable", info.state == SaveService.STATE_OK and info.lead_name != "" and slot not in _unpaid)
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
	GameState.pvp_team = {} if data == null else TeamValidator.pack(data.player_data)
	_ranked = null if data == null else data.player_data.ranked
	GameState.pvp_slot = 0 if GameState.pvp_team.is_empty() else slot
	_show_ranking()
	_slot_buttons[slot].button_pressed = not GameState.pvp_team.is_empty()
	## Trocar de save não apaga o aviso do Steam.
	if GameState.pvp_team.is_empty():
		_status_label.text = tr("MULTI.NEED_TEAM")
	elif _status_label.text == tr("MULTI.NEED_TEAM"):
		_status_label.text = ""


func _show_ranking() -> void:
	var state := _ranked if _ranked != null else RankedState.new()
	_league_label.text = tr("RANK.LEAGUE").format({"league": tr(RankedRules.name_key(state.league))})
	_points_label.text = tr("RANK.POINTS").format({"n": state.points})
	_streak_label.text = tr("RANK.STREAK").format({"n": state.streak})


func _has_team() -> bool:
	if GameState.pvp_team.is_empty():
		_status_label.text = tr("MULTI.NEED_TEAM")
		return false
	return true


## Inicia o Steam (ou confere que ele continua aberto). Serve ao abrir a tela e
## ao "Tentar de novo".
func _start_online() -> void:
	var reason := NetworkManager.start_online()
	_steam_ready = reason == ""
	if not _steam_ready:
		_status_label.text = tr(reason)
		_set_mode(Mode.NO_STEAM)
		return
	_status_label.text = "" if not GameState.pvp_team.is_empty() else tr("MULTI.NEED_TEAM")
	_set_mode(Mode.IDLE)
	## Pontuação que não chegou ao leaderboard da outra vez (Story 8.6).
	NetworkManager.ranked_sync.retry(GameState.pvp_slot)


func _on_search_pressed() -> void:
	if not _has_team():
		return
	var reason := matchmaker.start(_ranked.league if _ranked != null else RankedRules.LEAGUES[0])
	if reason != "":
		_on_search_stopped(reason)
		return
	_set_mode(Mode.SEARCHING)
	_show_search()


## O tempo passado, o aviso das ligas vizinhas e a conexão em andamento.
func _show_search() -> void:
	var service := NetworkManager.steam
	var seconds := int(matchmaker.elapsed)
	var key := "MATCH.CONNECTING" if service.state in [service.State.JOINING, service.State.CONNECTING] else "MATCH.SEARCHING"
	var text := tr(key).format({"time": "%d:%02d" % [seconds / 60, seconds % 60]})
	if matchmaker.league_range > 0:
		text += "\n" + tr("MATCH.WIDENED")
	_status_label.text = text


## Só a falta do Steam ou falhas seguidas param a procura.
func _on_search_stopped(reason: String) -> void:
	_steam_ready = NetworkManager.start_online() == ""
	_status_label.text = tr(reason)
	_set_mode(Mode.IDLE if _steam_ready else Mode.NO_STEAM)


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


## A sala da procura ficou pronta: quem mostra o estado é a própria procura.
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


## Na procura, sala que encheu ou sumiu não vira aviso: o Matchmaker segue.
func _on_connection_failed(reason: String) -> void:
	if matchmaker.active:
		return
	_status_label.text = tr(reason)
	_set_mode(Mode.IDLE if _steam_ready else Mode.NO_STEAM)


func _on_cancel_pressed() -> void:
	matchmaker.cancel()
	NetworkManager.disconnect_game()
	_status_label.text = ""
	_set_mode(Mode.IDLE if _steam_ready else Mode.NO_STEAM)


func _on_back_pressed() -> void:
	matchmaker.cancel()
	NetworkManager.disconnect_game()
	_change_scene(MENU_SCENE)


func _change_scene(path: String) -> void:
	if scene_runner.is_valid():
		scene_runner.call(path)
	else:
		get_tree().change_scene_to_file(path)
