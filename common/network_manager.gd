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

var is_host: bool = false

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

func host_game() -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PEERS)
	if err != OK:
		return false
	multiplayer.multiplayer_peer = peer
	is_host = true
	host_ready.emit()
	return true

func join_game(ip: String) -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, PORT)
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

func _on_peer_connected(id: int) -> void:
	player_connected.emit(id)

func _on_peer_disconnected(id: int) -> void:
	player_disconnected.emit(id)

func _on_connected_to_server() -> void:
	connection_succeeded.emit()

func _on_connection_failed() -> void:
	multiplayer.multiplayer_peer = null
	connection_failed.emit()

func _on_server_disconnected() -> void:
	multiplayer.multiplayer_peer = null
	player_disconnected.emit(-1)
