extends Node
## Salas do PvP pelo Steam (Story 8.1). Só este arquivo fala com o GodotSteam, e
## sempre pelo singleton e pelo ClassDB, sem citar os tipos dele: o projeto tem de
## compilar e rodar sem a extensão. Este nó não toca no `multiplayer`: entrega o
## peer pronto por `transport_ready` e quem liga é o NetworkManager.

## OFF = o Steam não foi iniciado. O resto é a vida de uma sala.
enum State { OFF, IDLE, LISTING, CREATING, HOSTING, JOINING, CONNECTING, IN_MATCH }

const TRANSITIONS := {
	State.OFF: [State.IDLE],
	State.IDLE: [State.OFF, State.LISTING, State.CREATING, State.JOINING],
	State.LISTING: [State.IDLE, State.CREATING, State.JOINING],
	State.CREATING: [State.IDLE, State.HOSTING],
	State.HOSTING: [State.IDLE, State.IN_MATCH],
	State.JOINING: [State.IDLE, State.CONNECTING],
	State.CONNECTING: [State.IDLE, State.IN_MATCH],
	State.IN_MATCH: [State.IDLE],
}

## Spacewar, o AppID de testes da Valve, até o jogo ter o seu.
const APP_ID := 480
## O AppID 480 é do mundo todo: estes metadados separam as nossas salas.
const GAME_TAG := "school_tamers"
const KEY_GAME := "game"
const KEY_VERSION := "version"
const KEY_HOST := "host"
const MAX_MEMBERS := 2
const MAX_ROOMS := 50
## O nome vem de outra pessoa: o corte protege a tela.
const MAX_NAME_LENGTH := 24

## Valores do GodotSteam 4.24, conferidos no ClassDB.
const INIT_OK := 0
const INIT_NO_CLIENT := 2
const LOBBY_PUBLIC := 2
const COMPARISON_EQUAL := 0
const DISTANCE_WORLDWIDE := 3
const CREATED_OK := 1
const ENTER_OK := 1
const ENTER_DOESNT_EXIST := 2
const ENTER_FULL := 4
## LEFT | DISCONNECTED | KICKED | BANNED.
const MEMBER_GONE_MASK := 2 | 4 | 8 | 16

## Motivos de erro: chaves de tradução.
const ERR_NO_EXTENSION := "MULTI.ERR_NO_EXTENSION"
const ERR_NO_STEAM := "MULTI.ERR_NO_STEAM"
const ERR_STEAM_INIT := "MULTI.ERR_STEAM_INIT"
const ERR_OFFLINE := "MULTI.ERR_OFFLINE"
const ERR_CREATE := "MULTI.ERR_CREATE"
const ERR_LIST := "MULTI.ERR_LIST"
const ERR_TIMEOUT := "MULTI.ERR_TIMEOUT"
const ERR_FULL := "MULTI.ERR_FULL"
const ERR_GONE := "MULTI.ERR_GONE"
const ERR_JOIN := "MULTI.ERR_JOIN"
const ERR_CONNECT := "MULTI.ERR_CONNECT"

signal state_changed(state: State)
## Criar, listar ou entrar não deu certo; a sala já foi largada.
signal failed(reason: String)
## Cada sala é {"id": int, "host": String}, com o nome já limpo.
signal rooms_listed(rooms: Array[Dictionary])
## O peer do Steam está pronto para o `multiplayer`.
signal transport_ready(peer: MultiplayerPeer, hosting: bool)

## Injetáveis: os testes trocam pelo Steam falso, para nunca iniciar o de verdade.
var find_api := _find_singleton
var peer_factory := _make_peer

var create_timeout_sec := 15.0
var list_timeout_sec := 15.0
## Vale da entrada na sala até a conexão com o host.
var join_timeout_sec := 20.0

var state: State = State.OFF

var _api: Object
var _lobby_id := 0
var _pending_lobby := 0
## Entradas canceladas sem resposta. A sala pode até ter virado nossa (o host
## saiu), então a resposta atrasada precisa ser reconhecida para sairmos dela.
var _abandoned_joins := {}
var _remaining_sec := 0.0
var _probing := false


func _ready() -> void:
	## A sala continua viva mesmo com o jogo pausado.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if state == State.OFF:
		return
	_api.run_callbacks()
	if state in [State.LISTING, State.CREATING, State.JOINING, State.CONNECTING]:
		_remaining_sec -= delta
		if _remaining_sec <= 0.0:
			fail(ERR_LIST if state == State.LISTING else ERR_TIMEOUT)


## Fechar o jogo também larga a sala.
func _exit_tree() -> void:
	leave()


## Inicia o Steam (uma vez). Devolve "" ou o motivo, e pode ser chamado de novo
## depois que o jogador abrir o Steam. Só a tela do PvP chama: com o AppID 480,
## iniciar antes mostraria "jogando Spacewar" para quem está no solo.
func ensure_started() -> String:
	if state != State.OFF:
		if not _api.isSteamRunning():
			leave()
			_disconnect_api()
			_api.steamShutdown()
			_set_state(State.OFF)
			return ERR_NO_STEAM
		return "" if _api.loggedOn() else ERR_OFFLINE
	var api: Object = find_api.call()
	if api == null:
		return ERR_NO_EXTENSION
	var result: Dictionary = api.steamInitEx(APP_ID, false)
	var status := int(result.get("status", -1))
	if status != INIT_OK:
		Log.warn("net", "Steam nao iniciou (%d): %s" % [status, result.get("verbal", "")])
		return ERR_NO_STEAM if status == INIT_NO_CLIENT else ERR_STEAM_INIT
	_api = api
	_api.lobby_created.connect(_on_lobby_created)
	_api.lobby_match_list.connect(_on_lobby_match_list)
	_api.lobby_joined.connect(_on_lobby_joined)
	_api.lobby_chat_update.connect(_on_lobby_chat_update)
	## Aquece a retransmissão da Valve, usada quando não há rota direta.
	_api.initRelayNetworkAccess()
	_set_state(State.IDLE)
	return "" if _api.loggedOn() else ERR_OFFLINE


func list_rooms() -> bool:
	if state != State.IDLE:
		return false
	_remaining_sec = list_timeout_sec
	_set_state(State.LISTING)
	_request_list()
	return true


func create_room() -> bool:
	if state != State.IDLE and state != State.LISTING:
		return false
	_remaining_sec = create_timeout_sec
	_set_state(State.CREATING)
	_api.createLobby(LOBBY_PUBLIC, MAX_MEMBERS)
	return true


func join_room(lobby_id: int) -> bool:
	if lobby_id == 0 or (state != State.IDLE and state != State.LISTING):
		return false
	_abandoned_joins.erase(lobby_id)
	_pending_lobby = lobby_id
	_remaining_sec = join_timeout_sec
	_set_state(State.JOINING)
	_api.joinLobby(lobby_id)
	return true


## Cancela o que estiver em andamento e sai da sala. Sem efeito se não há nada.
func leave() -> void:
	if state == State.OFF:
		return
	if state == State.JOINING:
		_abandoned_joins[_pending_lobby] = true
		_api.leaveLobby(_pending_lobby)
	if _lobby_id != 0:
		_api.leaveLobby(_lobby_id)
	_lobby_id = 0
	_pending_lobby = 0
	_probing = false
	_set_state(State.IDLE)


func fail(reason: String) -> void:
	Log.warn("net", "Sala do Steam: %s no estado %s" % [reason, State.keys()[state]])
	leave()
	failed.emit(reason)


## O outro lado conectou: a partida vai começar e a sala deixa de aceitar gente.
func notify_connected() -> void:
	if state == State.HOSTING:
		_api.setLobbyJoinable(_lobby_id, false)
	elif state != State.CONNECTING:
		return
	_set_state(State.IN_MATCH)


## Só para a fumaça: pede a lista com a própria sala junto, sem deixar de hospedar.
func probe_own_room() -> void:
	if state == State.HOSTING:
		_probing = true
		_request_list()


func room_id() -> int:
	return _lobby_id


## Nome de outra pessoa: sem caracteres de controle ou de direção, e curto.
static func clean_name(raw: String) -> String:
	var clean := ""
	for i in raw.length():
		var code := raw.unicode_at(i)
		var control := code < 32 or (code >= 127 and code < 160)
		var invisible := (code >= 0x200B and code <= 0x200F) or (code >= 0x2028 and code <= 0x202E) or (code >= 0x2060 and code <= 0x2069) or code == 0xFEFF
		if not control and not invisible:
			clean += raw[i]
	return clean.strip_edges().left(MAX_NAME_LENGTH).strip_edges()


static func game_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


func _request_list() -> void:
	## Os filtros valem só para o próximo pedido.
	_api.addRequestLobbyListStringFilter(KEY_GAME, GAME_TAG, COMPARISON_EQUAL)
	_api.addRequestLobbyListStringFilter(KEY_VERSION, game_version(), COMPARISON_EQUAL)
	_api.addRequestLobbyListFilterSlotsAvailable(1)
	_api.addRequestLobbyListResultCountFilter(MAX_ROOMS)
	## Sem isso o Steam só mostra salas da mesma região.
	_api.addRequestLobbyListDistanceFilter(DISTANCE_WORLDWIDE)
	_api.requestLobbyList()


func _set_state(next: State) -> void:
	if next == state:
		return
	assert(next in TRANSITIONS[state], "Transicao de sala invalida: %s -> %s" % [State.keys()[state], State.keys()[next]])
	state = next
	state_changed.emit(state)


func _disconnect_api() -> void:
	_api.lobby_created.disconnect(_on_lobby_created)
	_api.lobby_match_list.disconnect(_on_lobby_match_list)
	_api.lobby_joined.disconnect(_on_lobby_joined)
	_api.lobby_chat_update.disconnect(_on_lobby_chat_update)


func _on_lobby_created(result: int, lobby_id: int) -> void:
	if state != State.CREATING:
		## Resposta de um pedido cancelado ou vencido: a sala não pode ficar aberta.
		if result == CREATED_OK and lobby_id != _lobby_id:
			_api.leaveLobby(lobby_id)
		return
	if result != CREATED_OK:
		fail(ERR_CREATE)
		return
	_lobby_id = lobby_id
	_api.setLobbyData(lobby_id, KEY_GAME, GAME_TAG)
	_api.setLobbyData(lobby_id, KEY_VERSION, game_version())
	_api.setLobbyData(lobby_id, KEY_HOST, clean_name(_api.getPersonaName()))
	var peer: MultiplayerPeer = peer_factory.call()
	if peer == null or peer.host_with_lobby(lobby_id) != OK:
		fail(ERR_CREATE)
		return
	_set_state(State.HOSTING)
	transport_ready.emit(peer, true)


func _on_lobby_match_list(lobbies: Array) -> void:
	var probing := _probing and state == State.HOSTING
	if state != State.LISTING and not probing:
		return
	_probing = false
	var rooms: Array[Dictionary] = []
	for id: int in lobbies:
		## Confere de novo o que os filtros pediram: os dados são de terceiros.
		if _api.getLobbyData(id, KEY_GAME) != GAME_TAG or _api.getLobbyData(id, KEY_VERSION) != game_version():
			continue
		var limit: int = _api.getLobbyMemberLimit(id)
		if limit > 0 and _api.getNumLobbyMembers(id) >= limit:
			continue
		rooms.append({"id": id, "host": clean_name(_api.getLobbyData(id, KEY_HOST))})
	if not probing:
		_set_state(State.IDLE)
	rooms_listed.emit(rooms)


func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if state == State.JOINING and lobby_id == _pending_lobby:
		_enter_room(lobby_id, response)
		return
	if response != ENTER_OK or lobby_id == _lobby_id:
		return
	## Quem cria a sala também recebe este aviso: ali quem decide é o
	## lobby_created, e o host nunca conecta em si mesmo.
	if not _abandoned_joins.has(lobby_id) and _api.getLobbyOwner(lobby_id) == _api.getSteamID():
		return
	_abandoned_joins.erase(lobby_id)
	_api.leaveLobby(lobby_id)


func _enter_room(lobby_id: int, response: int) -> void:
	if response != ENTER_OK:
		var reasons := {ENTER_FULL: ERR_FULL, ENTER_DOESNT_EXIST: ERR_GONE}
		_pending_lobby = 0
		## Fora do JOINING antes do fail(): não há o que abandonar.
		_set_state(State.IDLE)
		fail(reasons.get(response, ERR_JOIN))
		return
	_lobby_id = lobby_id
	_pending_lobby = 0
	_set_state(State.CONNECTING)
	## O host saiu e o Steam passou a sala para nós.
	if _api.getLobbyOwner(lobby_id) == _api.getSteamID():
		fail(ERR_GONE)
		return
	var peer: MultiplayerPeer = peer_factory.call()
	if peer == null or peer.connect_to_lobby(lobby_id) != OK:
		fail(ERR_CONNECT)
		return
	transport_ready.emit(peer, false)


## Host saindo antes de a conexão fechar: a sala sumiu.
func _on_lobby_chat_update(lobby_id: int, changed_id: int, _making_change_id: int, chat_state: int) -> void:
	if state == State.CONNECTING and lobby_id == _lobby_id and changed_id != _api.getSteamID() and chat_state & MEMBER_GONE_MASK:
		fail(ERR_GONE)


static func _find_singleton() -> Object:
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer"):
		return null
	return Engine.get_singleton("Steam")


static func _make_peer() -> MultiplayerPeer:
	if not ClassDB.can_instantiate("SteamMultiplayerPeer"):
		return null
	return ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer
