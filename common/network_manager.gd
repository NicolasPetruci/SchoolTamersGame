extends Node

## Camada bem fina em cima do MultiplayerAPI padrao do Godot (ENet) — so' o
## essencial pra host/entrar em LAN por IP (Fase 0 do plano de rede). Nao ha
## descoberta automatica de jogos na rede (o Godot nao oferece isso pronto);
## quem hospeda mostra o proprio IP local, quem entra digita esse IP.
const PORT := 8910
## MVP e' 1v1: host + 1 cliente, sem mais vagas por enquanto.
const MAX_PEERS := 1

signal player_connected(peer_id: int)
signal player_disconnected(peer_id: int)
signal connection_succeeded
signal connection_failed
signal host_ready
## O outro lado já carregou a cena da partida (Story 8.3).
signal peer_ready

var is_host: bool = false
## Vale até a próxima conexão. Mora no autoload porque ele existe nos dois
## processos desde o começo: um RPC para uma cena ainda não carregada some.
var remote_ready: bool = false

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

## IPs locais provaveis de LAN (192.168.x.x / 10.x.x.x / 172.16-31.x.x) pra
## mostrar na tela de host — filtra fora loopback/link-local que nao servem
## pro outro jogador digitar.
func get_lan_ip_candidates() -> Array[String]:
	var result: Array[String] = []
	for addr in IP.get_local_addresses():
		if addr.begins_with("192.168.") or addr.begins_with("10."):
			result.append(addr)
		elif addr.begins_with("172."):
			var second := addr.split(".")[1].to_int()
			if second >= 16 and second <= 31:
				result.append(addr)
	return result

## `port` só muda nos testes e na fumaça de dois processos.
func host_game(port: int = PORT) -> bool:
	remote_ready = false
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PEERS)
	if err != OK:
		return false
	multiplayer.multiplayer_peer = peer
	is_host = true
	host_ready.emit()
	return true

func join_game(ip: String, port: int = PORT) -> bool:
	remote_ready = false
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		return false
	multiplayer.multiplayer_peer = peer
	is_host = false
	return true

func disconnect_game() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_host = false
	remote_ready = false

## Avisa o outro lado de que a cena da partida já pode receber RPC.
func announce_ready() -> void:
	if multiplayer.multiplayer_peer != null and not multiplayer.get_peers().is_empty():
		rpc_peer_ready.rpc()

@rpc("any_peer", "call_remote", "reliable")
func rpc_peer_ready() -> void:
	remote_ready = true
	peer_ready.emit()

func _on_peer_connected(id: int) -> void:
	player_connected.emit(id)

func _on_peer_disconnected(id: int) -> void:
	remote_ready = false
	player_disconnected.emit(id)

func _on_connected_to_server() -> void:
	connection_succeeded.emit()

func _on_connection_failed() -> void:
	multiplayer.multiplayer_peer = null
	connection_failed.emit()

func _on_server_disconnected() -> void:
	multiplayer.multiplayer_peer = null
	player_disconnected.emit(-1)
