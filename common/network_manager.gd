extends Node

## Porta única das cenas para a rede. O jogo conecta pelas salas do Steam
## (Story 8.1, systems/net/steam_service.gd); o ENet local fica só para os testes,
## a fumaça e o build de debug. Os dois caminhos entregam os mesmos sinais, e a
## partida não precisa saber por qual veio.
const SteamServiceScript := preload("res://systems/net/steam_service.gd")
const RankedUploaderScript := preload("res://systems/pvp/ranked_uploader.gd")
const PORT := 8910
## MVP e' 1v1: host + 1 cliente, sem mais vagas por enquanto.
const MAX_PEERS := 1

signal player_connected(peer_id: int)
signal player_disconnected(peer_id: int)
signal connection_succeeded
## `reason` é uma chave de tradução.
signal connection_failed(reason: String)
signal host_ready
## O outro lado já carregou a cena da partida (Story 8.3).
signal peer_ready

var is_host: bool = false
## Vale até a próxima conexão. Mora no autoload porque ele existe nos dois
## processos desde o começo: um RPC para uma cena ainda não carregada some.
var remote_ready: bool = false
var steam: SteamServiceScript
## A conexão atual usa o peer do Steam. Só essas partidas valem pontos (Story
## 8.6): o ENet local é de teste.
var via_steam: bool = false
## O envio do ranking ao leaderboard.
var ranked_sync: RankedUploaderScript

func _ready() -> void:
	use_steam_service(SteamServiceScript.new())
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

## Troca o serviço de salas (os testes entram com um que usa o Steam falso).
func use_steam_service(service: SteamServiceScript) -> void:
	if steam != null:
		steam.leave()
		remove_child(steam)
		steam.queue_free()
	steam = service
	steam.failed.connect(_on_steam_failed)
	## Largar a sala do Steam (trocar de sala na procura) fecha o peer dela.
	steam.room_left.connect(_close_peer)
	steam.transport_ready.connect(_on_steam_transport_ready)
	add_child(steam)
	ranked_sync = RankedUploaderScript.new(steam, func() -> SaveService: return SaveManager.service)

## Devolve "" se o Steam está pronto, ou a chave do motivo.
func start_online() -> String:
	return steam.ensure_started()

## Se este lado ainda está no Steam (Story 8.7): numa queda, quem não está foi
## quem perdeu a conexão.
func has_steam_connection() -> bool:
	return steam.is_online()

## `port` só muda nos testes e na fumaça de dois processos.
func host_game(port: int = PORT) -> bool:
	if not BuildFlags.debug_tools:
		return false
	disconnect_game()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PEERS)
	if err != OK:
		return false
	multiplayer.multiplayer_peer = peer
	is_host = true
	host_ready.emit()
	return true

func join_game(ip: String, port: int = PORT) -> bool:
	if not BuildFlags.debug_tools:
		return false
	disconnect_game()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		return false
	multiplayer.multiplayer_peer = peer
	is_host = false
	return true

## Também cancela a espera: fecha o peer e larga a sala do Steam.
func disconnect_game() -> void:
	_close_peer()
	steam.leave()

func _close_peer() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_host = false
	remote_ready = false
	via_steam = false

## Avisa o outro lado de que a cena da partida já pode receber RPC.
func announce_ready() -> void:
	if multiplayer.multiplayer_peer != null and not multiplayer.get_peers().is_empty():
		rpc_peer_ready.rpc()

@rpc("any_peer", "call_remote", "reliable")
func rpc_peer_ready() -> void:
	remote_ready = true
	peer_ready.emit()

func _on_peer_connected(id: int) -> void:
	steam.notify_connected()
	player_connected.emit(id)

func _on_peer_disconnected(id: int) -> void:
	remote_ready = false
	player_disconnected.emit(id)

func _on_connected_to_server() -> void:
	steam.notify_connected()
	connection_succeeded.emit()

func _on_connection_failed() -> void:
	## Pelo Steam, quem avisa a tela é o serviço, depois de largar a sala.
	if steam.state == SteamServiceScript.State.CONNECTING:
		steam.fail(SteamServiceScript.ERR_CONNECT)
		return
	multiplayer.multiplayer_peer = null
	connection_failed.emit(SteamServiceScript.ERR_CONNECT)

func _on_server_disconnected() -> void:
	multiplayer.multiplayer_peer = null
	steam.leave()
	player_disconnected.emit(-1)

func _on_steam_transport_ready(peer: MultiplayerPeer, hosting: bool) -> void:
	remote_ready = false
	multiplayer.multiplayer_peer = peer
	is_host = hosting
	via_steam = true
	if hosting:
		host_ready.emit()

func _on_steam_failed(reason: String) -> void:
	_close_peer()
	connection_failed.emit(reason)
