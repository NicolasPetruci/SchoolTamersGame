extends RefCounted
## Um Steam falso compartilhado por vários jogadores (Story 8.2): as salas são de
## todos, as respostas chegam com atraso, a sala nova demora a aparecer na busca e
## a conexão entre os dois é simulada. O tempo só anda pelo `advance`.

const FakeSteam := preload("res://tests/systems/net/fake_steam.gd")
const Service := preload("res://systems/net/steam_service.gd")


class Client extends FakeSteam:
	var world: RefCounted
	var me := 0
	var rooms: Service
	var maker: Matchmaker
	var delay := 0.1

	func getSteamID() -> int:
		return me

	func createLobby(_type: int, max_members: int) -> void:
		world.later(delay, world.create.bind(self, max_members))

	func joinLobby(lobby_id: int) -> void:
		world.later(delay, world.join.bind(self, lobby_id))

	func leaveLobby(lobby_id: int) -> void:
		world.leave(self, lobby_id)

	func setLobbyJoinable(lobby_id: int, can_join: bool) -> bool:
		if lobbies.has(lobby_id):
			lobbies[lobby_id].joinable = can_join
		return true

	func requestLobbyList() -> void:
		list_requests += 1
		var wanted := filters.filter(func(f: Array) -> bool: return f[0] == "string")
		filters.clear()
		world.later(delay, world.list.bind(self, wanted))


var time := 0.0
## Quanto a sala nova leva para aparecer na busca.
var visible_after := 0.0
var connect_delay := 0.3
## Ids das salas crescem (1) ou diminuem (-1) com a criação.
var id_step := 1
## Salas cuja conexão nunca dá certo.
var broken_connections := 0
## O Steam recusa criar salas.
var refuse_create := false
var lobbies := {}
var members := {}
var clients: Array[Client] = []
var _next_id := 1000
var _queue: Array = []


func add_client(league_config: BalanceConfig, delay: float) -> Client:
	var client := Client.new()
	client.world = self
	client.me = clients.size() + 1
	client.delay = delay
	client.lobbies = lobbies
	client.rooms = client.service()
	client.maker = Matchmaker.new(client.rooms, league_config)
	client.rooms.transport_ready.connect(_on_transport.bind(client))
	clients.append(client)
	return client


func later(delay: float, action: Callable) -> void:
	_queue.append([time + delay, action])


func advance(delta: float) -> void:
	time += delta
	while true:
		var due := -1
		for i in _queue.size():
			if _queue[i][0] <= time and (due < 0 or _queue[i][0] < _queue[due][0]):
				due = i
		if due < 0:
			break
		var action: Callable = _queue[due][1]
		_queue.remove_at(due)
		action.call()
	for client in clients:
		client.rooms._process(delta)
		client.maker.tick(delta)


func create(client: Client, limit: int) -> void:
	if refuse_create:
		client.lobby_created.emit(2, 0)
		return
	_next_id += id_step
	var id := _next_id
	lobbies[id] = {"data": {}, "members": 1, "limit": limit, "owner": client.me,
			"joinable": true, "visible_at": time + visible_after}
	members[id] = [client.me]
	client.lobby_joined.emit(id, 0, false, 1)
	client.lobby_created.emit(1, id)


func join(client: Client, id: int) -> void:
	if not lobbies.has(id):
		client.lobby_joined.emit(id, 0, false, 2)
		return
	if members[id].size() >= lobbies[id].limit or not lobbies[id].joinable:
		client.lobby_joined.emit(id, 0, false, 4)
		return
	members[id].append(client.me)
	lobbies[id].members = members[id].size()
	client.lobby_joined.emit(id, 0, false, 1)
	_tell_others(id, client.me, 1)


func leave(client: Client, id: int) -> void:
	if not lobbies.has(id) or not members[id].has(client.me):
		return
	members[id].erase(client.me)
	if members[id].is_empty():
		lobbies.erase(id)
		members.erase(id)
		return
	lobbies[id].members = members[id].size()
	lobbies[id].owner = members[id][0]
	_tell_others(id, client.me, 2)


func list(client: Client, wanted: Array) -> void:
	var found := []
	for id: int in lobbies:
		var lobby: Dictionary = lobbies[id]
		if lobby.visible_at > time or not lobby.joinable or members[id].size() >= lobby.limit:
			continue
		if wanted.all(func(f: Array) -> bool: return lobby.data.get(f[1], "") == f[2]):
			found.append(id)
	client.lobby_match_list.emit(found)


func _tell_others(id: int, who: int, chat_state: int) -> void:
	for other in members[id]:
		## Sala de teste com dono que não é um dos jogadores.
		if other != who and other <= clients.size():
			clients[other - 1].lobby_chat_update.emit(id, who, who, chat_state)


func _on_transport(_peer: MultiplayerPeer, hosting: bool, client: Client) -> void:
	if not hosting:
		later(connect_delay, _connect.bind(client, client.rooms.room_id()))


func _connect(client: Client, id: int) -> void:
	if client.rooms.state != Service.State.CONNECTING or client.rooms.room_id() != id:
		return
	for other in clients:
		if other != client and other.rooms.state == Service.State.HOSTING and other.rooms.room_id() == id and broken_connections == 0:
			other.rooms.notify_connected()
			client.rooms.notify_connected()
			return
	broken_connections = maxi(0, broken_connections - 1)
	client.rooms.fail(Service.ERR_CONNECT)


## Solta os serviços (são nós).
func free_all() -> void:
	for client in clients:
		client.rooms.free()
		client.maker = null
		client.rooms = null
	clients.clear()
	_queue.clear()
