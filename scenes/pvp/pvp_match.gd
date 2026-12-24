extends Node
## Partida 1v1 (Story 8.3): aperto de mão, times, arena por seed, a luta e o
## resultado. O nó se chama "PvpMatch" nos dois processos (o RPC é roteado pelo
## caminho), e o combate dentro dele, "Combat".
##
## Ordem: cada lado avisa que carregou a cena (NetworkManager.announce_ready);
## o cliente manda o time; o host responde com a seed da arena e os dois times;
## o cliente monta o combate e avisa; só então o host monta o dele e a luta
## começa, para nenhum estado chegar antes da hora.

const CombatScene := preload("res://scenes/combat/combat.tscn")
const NetBridgeScript := preload("res://systems/net/combat_net_bridge.gd")
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
## Acima do combate (20) e do popup do dado (23).
const DIALOG_LAYER := 28
## Quanto o host espera o cliente desligar antes de fechar mesmo assim, para o
## estado final não se perder.
const CLOSE_TIMEOUT_SEC := 2.0

var combat: CanvasLayer
var dialog: ChoiceDialog
## Sair da partida. Vazio = voltar ao menu; a fumaça injeta a sua.
var leave_runner := Callable()
## A partida já teve um fim (resultado, recusa ou queda).
var over := false

var _status: Label
var _joined := false
var _leaving := false
## Só no host: os times entre o pedido do cliente e o "pronto" dele.
var _teams: Array = []
var _arena_seed := 0


func _ready() -> void:
	_build_ui()
	NetworkManager.peer_ready.connect(_on_peer_ready)
	NetworkManager.player_disconnected.connect(_on_player_disconnected)
	if multiplayer.multiplayer_peer == null:
		_on_player_disconnected(-1)
		return
	NetworkManager.announce_ready()
	if NetworkManager.remote_ready:
		_on_peer_ready()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var background := ColorRect.new()
	background.color = Color(0.08, 0.1, 0.14, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(background)
	_status = Label.new()
	_status.text = tr("PVP.PREPARING")
	_status.position = Vector2(40, 40)
	layer.add_child(_status)


## Só o cliente começa: o host espera o time dele chegar.
func _on_peer_ready() -> void:
	if NetworkManager.is_host or _joined or over:
		return
	_joined = true
	rpc_join.rpc_id(1, GameState.pvp_team)


@rpc("any_peer", "call_remote", "reliable")
func rpc_join(raw_team: Variant) -> void:
	if not NetworkManager.is_host or _joined or over:
		return
	_joined = true
	var client_team := NetBridgeScript.read_team(raw_team)
	var host_team := NetBridgeScript.read_team(GameState.pvp_team)
	if client_team.is_empty() or host_team.is_empty():
		Log.warn("net", "Partida recusada: time que nao abre (host %d, cliente %d)" % [host_team.size(), client_team.size()])
		rpc_refused.rpc_id(multiplayer.get_remote_sender_id())
		_finish_with_message(tr("PVP.BAD_TEAM"))
		return
	## Times já cheios e limpos: os dois lados montam dos mesmos dicionários.
	_teams = [NetBridgeScript.pack_team(host_team), NetBridgeScript.pack_team(client_team)]
	## Fonte própria, sem ligação com o RNG dos dados: conhecer a seed da arena
	## não diz nada sobre as rolagens.
	_arena_seed = Crypto.new().generate_random_bytes(4).decode_u32(0)
	rpc_setup.rpc_id(multiplayer.get_remote_sender_id(), {"arena_seed": _arena_seed, "teams": _teams})


@rpc("authority", "call_remote", "reliable")
func rpc_setup(data: Dictionary) -> void:
	if combat != null or over:
		return
	if not _start_combat("client", int(data.arena_seed), data.teams):
		_finish_with_message(tr("PVP.BAD_TEAM"))
		return
	rpc_client_ready.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func rpc_client_ready() -> void:
	if not NetworkManager.is_host or _teams.is_empty() or combat != null or over:
		return
	_start_combat("host", _arena_seed, _teams)


@rpc("authority", "call_remote", "reliable")
func rpc_refused() -> void:
	_finish_with_message(tr("PVP.BAD_TEAM"))


func _start_combat(mode: String, arena_seed: int, teams: Array) -> bool:
	var host_team := NetBridgeScript.read_team(teams[0])
	var client_team := NetBridgeScript.read_team(teams[1])
	if host_team.is_empty() or client_team.is_empty():
		return false
	var peers := multiplayer.get_peers()
	if peers.is_empty():
		return false
	combat = CombatScene.instantiate()
	combat.name = "Combat"
	combat.network_mode = mode
	combat.local_side = NetBridgeScript.HOST_SIDE if mode == "host" else NetBridgeScript.CLIENT_SIDE
	combat.remote_peer_id = peers[0] if mode == "host" else 1
	combat.arena_seed = arena_seed
	combat.grants_creature_xp = false
	if mode == "host":
		## A seed dos dados fica só aqui.
		combat.forced_seed = Crypto.new().generate_random_bytes(8).decode_s64(0) & 0x7FFFFFFFFFFFFFFF
	combat.finished.connect(_on_combat_finished)
	add_child(combat)
	_status.text = ""
	combat.start_combat(host_team, client_team)
	return true


func _on_combat_finished(victory: bool) -> void:
	_finish_with_message(tr("PVP.WIN") if victory else tr("PVP.LOSE"))
	## O cliente já tem o estado final: desliga, e o host pode fechar sem perder
	## nada. Adiado porque estamos dentro do RPC.
	if not NetworkManager.is_host:
		NetworkManager.disconnect_game.call_deferred()


## Queda do outro lado antes do fim: aviso e menu (os pontos são da 8.7).
func _on_player_disconnected(_peer_id: int) -> void:
	if over:
		return
	_finish_with_message(tr("PVP.DISCONNECTED"))
	NetworkManager.disconnect_game.call_deferred()


func _finish_with_message(text: String) -> void:
	if over:
		return
	over = true
	if combat != null:
		combat.stop_net_input()
	dialog = OverworldUiScript.open_choice(self, text, [tr("PVP.BACK")], _on_dialog_chosen)
	dialog.layer = DIALOG_LAYER


func _on_dialog_chosen(_index: int) -> void:
	leave()


## Encerra a conexão e sai. O host espera o cliente desligar primeiro.
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	if NetworkManager.is_host and multiplayer.multiplayer_peer != null:
		var deadline := Time.get_ticks_msec() + int(CLOSE_TIMEOUT_SEC * 1000.0)
		while multiplayer.multiplayer_peer != null and not multiplayer.get_peers().is_empty() and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
	NetworkManager.disconnect_game()
	if leave_runner.is_valid():
		leave_runner.call()
	else:
		get_tree().change_scene_to_file(MENU_SCENE)
