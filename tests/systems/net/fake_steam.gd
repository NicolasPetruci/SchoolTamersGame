extends RefCounted
## Steam falso dos testes (Story 8.1): grava as chamadas e deixa o teste emitir as
## respostas quando quiser. Nenhum teste inicia o Steam de verdade.

const ServiceScript := preload("res://systems/net/steam_service.gd")
const ME := 111

signal lobby_created(result: int, lobby_id: int)
signal lobby_match_list(lobbies: Array)
signal lobby_joined(lobby_id: int, permissions: int, locked: bool, response: int)
signal lobby_chat_update(lobby_id: int, changed_id: int, making_change_id: int, chat_state: int)
signal leaderboard_find_result(handle: int, found: int)
signal leaderboard_score_uploaded(success: bool, handle: int, score: Dictionary)


## Peer falso: um OfflineMultiplayerPeer que sabe entrar numa sala.
class Peer extends OfflineMultiplayerPeer:
	var result := OK
	var hosted := 0
	var connected_to := 0

	func host_with_lobby(lobby_id: int) -> Error:
		hosted = lobby_id
		return result as Error

	func connect_to_lobby(lobby_id: int) -> Error:
		connected_to = lobby_id
		return result as Error


var init_status := 0
var running := true
var online := true
var init_calls := 0
var shutdown_calls := 0
var callback_calls := 0
var created: Array = []
var joined: Array[int] = []
var left: Array[int] = []
var joinable := {}
var filters: Array = []
var list_requests := 0
## id -> {"data": {}, "members": int, "limit": int, "owner": int}
var lobbies := {}
var peers: Array = []
var peer_result := OK
## [nome, ordenação, exibição] de cada procura de leaderboard.
var boards: Array = []
## [pontuação, keep_best, handle] de cada envio.
var uploads: Array = []


## Um serviço já ligado a este Steam e aos peers falsos.
func service() -> ServiceScript:
	var made: ServiceScript = ServiceScript.new()
	made.find_api = func() -> Object: return self
	made.peer_factory = make_peer
	return made


func make_peer() -> MultiplayerPeer:
	var peer := Peer.new()
	peer.result = peer_result
	peers.append(peer)
	return peer


## O segundo argumento é a liga da sala.
func add_lobby(id: int, league: String, members: int = 1, owner: int = 999, version: String = "", game: String = "school_tamers") -> void:
	lobbies[id] = {"data": {"game": game, "version": ServiceScript.game_version() if version == "" else version, "league": league, "range": "0"},
			"members": members, "limit": 2, "owner": owner}


func steamInitEx(_app_id: int, _embed_callbacks: bool) -> Dictionary:
	init_calls += 1
	return {"status": init_status, "verbal": "falso"}


func steamShutdown() -> void:
	shutdown_calls += 1


func run_callbacks() -> void:
	callback_calls += 1


func isSteamRunning() -> bool:
	return running


func loggedOn() -> bool:
	return online


func initRelayNetworkAccess() -> void:
	pass


func getSteamID() -> int:
	return ME


func createLobby(lobby_type: int, max_members: int) -> void:
	created.append([lobby_type, max_members])


func joinLobby(lobby_id: int) -> void:
	joined.append(lobby_id)


func leaveLobby(lobby_id: int) -> void:
	left.append(lobby_id)


func setLobbyData(lobby_id: int, key: String, value: String) -> bool:
	if not lobbies.has(lobby_id):
		lobbies[lobby_id] = {"data": {}, "members": 1, "limit": 2, "owner": ME}
	lobbies[lobby_id].data[key] = value
	return true


func getLobbyData(lobby_id: int, key: String) -> String:
	return lobbies[lobby_id].data.get(key, "") if lobbies.has(lobby_id) else ""


func setLobbyJoinable(lobby_id: int, can_join: bool) -> bool:
	joinable[lobby_id] = can_join
	return true


func getLobbyOwner(lobby_id: int) -> int:
	return lobbies[lobby_id].owner if lobbies.has(lobby_id) else 0


func getNumLobbyMembers(lobby_id: int) -> int:
	return lobbies[lobby_id].members if lobbies.has(lobby_id) else 0


func getLobbyMemberLimit(lobby_id: int) -> int:
	return lobbies[lobby_id].limit if lobbies.has(lobby_id) else 0


func addRequestLobbyListStringFilter(key: String, value: String, comparison: int) -> void:
	filters.append(["string", key, value, comparison])


func addRequestLobbyListFilterSlotsAvailable(slots: int) -> void:
	filters.append(["slots", slots])


func addRequestLobbyListResultCountFilter(count: int) -> void:
	filters.append(["count", count])


func addRequestLobbyListDistanceFilter(distance: int) -> void:
	filters.append(["distance", distance])


func requestLobbyList() -> void:
	list_requests += 1


func findOrCreateLeaderboard(leaderboard_name: String, sort_method: int, display_type: int) -> void:
	boards.append([leaderboard_name, sort_method, display_type])


func uploadLeaderboardScore(score: int, keep_best: bool, _details: PackedInt32Array, handle: int) -> void:
	uploads.append([score, keep_best, handle])
