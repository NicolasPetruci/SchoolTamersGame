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
const KEY_LEAGUE := "league"
## Até quantas ligas de distância a sala aceita agora (Story 8.2).
const KEY_RANGE := "range"
const MAX_MEMBERS := 2
const MAX_ROOMS := 50
## Texto que vem de outra pessoa é cortado: protege a tela.
const MAX_NAME_LENGTH := 24
## O leaderboard do PvP (Story 8.6).
const LEADERBOARD_NAME := "school_tamers_ranked"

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
const SORT_DESCENDING := 2
const DISPLAY_NUMERIC := 1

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
## Resposta do `search`. Cada sala é {"id": int, "league": StringName,
## "range": int}; a própria pode vir junto.
signal rooms_listed(rooms: Array[Dictionary])
## O peer do Steam está pronto para o `multiplayer`.
signal transport_ready(peer: MultiplayerPeer, hosting: bool)
## A sala do peer entregue foi largada: quem o ligou o fecha.
signal room_left
## Resposta de um `upload_score`.
signal score_uploaded(score: int, success: bool)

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
## O que a sala em criação vai publicar.
var _room_league: StringName = &"ferro"
var _room_range := 0
var _pending_lobby := 0
## Entradas canceladas sem resposta. A sala pode até ter virado nossa (o host
## saiu), então a resposta atrasada precisa ser reconhecida para sairmos dela.
var _abandoned_joins := {}
var _remaining_sec := 0.0
## Há um pedido de lista à espera (LISTING ou já hospedando).
var _searching := false
var _has_transport := false
## Handle do leaderboard (0 = ainda não achado).
var _board := 0
## Pontuação à espera do handle (-1 = nenhuma).
var _wanted_score := -1
## Pontuações enviadas sem resposta, na ordem.
var _sent_scores: Array[int] = []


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
	_api.leaderboard_find_result.connect(_on_leaderboard_find_result)
	_api.leaderboard_score_uploaded.connect(_on_leaderboard_score_uploaded)
	## Aquece a retransmissão da Valve, usada quando não há rota direta.
	_api.initRelayNetworkAccess()
	_set_state(State.IDLE)
	return "" if _api.loggedOn() else ERR_OFFLINE


## O Steam deste lado está aberto e com a conta conectada. Só pergunta: não
## inicia nem desliga nada (Story 8.7: numa queda, separa quem saiu de quem
## ficou).
func is_online() -> bool:
	return state != State.OFF and _api.isSteamRunning() and _api.loggedOn()


## Pede a lista de salas, parado ou hospedando (sem largar a sala). `league`
## vazia traz todas as ligas.
func search(league: StringName = &"") -> bool:
	if state == State.IDLE:
		_remaining_sec = list_timeout_sec
		_set_state(State.LISTING)
	elif state != State.HOSTING:
		return false
	_searching = true
	_request_list(league)
	return true


func create_room(league: StringName = &"ferro", league_range: int = 0) -> bool:
	if state != State.IDLE and state != State.LISTING:
		return false
	_remaining_sec = create_timeout_sec
	_room_league = league
	_room_range = league_range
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
	_searching = false
	if _has_transport:
		_has_transport = false
		room_left.emit()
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


func room_id() -> int:
	return _lobby_id


## Quantos estão na nossa sala (0 sem sala): o Steam sabe antes de a conexão fechar.
func room_members() -> int:
	return 0 if _lobby_id == 0 else int(_api.getNumLobbyMembers(_lobby_id))


## A procura se alargou: quem olhar a sala precisa saber.
func set_room_range(league_range: int) -> void:
	_room_range = league_range
	if state == State.HOSTING:
		_api.setLobbyData(_lobby_id, KEY_RANGE, str(league_range))


## Manda a pontuação ao leaderboard, sempre substituindo a anterior
## (ForceUpdate): perder também tem de descer. false = o Steam não está pronto.
## A resposta vem por `score_uploaded`; sem resposta, quem pediu tenta de novo
## outra vez.
func upload_score(score: int) -> bool:
	if state == State.OFF or not _api.loggedOn():
		return false
	if _board != 0:
		_send_score(score)
	else:
		_wanted_score = score
		_api.findOrCreateLeaderboard(LEADERBOARD_NAME, SORT_DESCENDING, DISPLAY_NUMERIC)
	return true


## Texto de outra pessoa: sem caracteres de controle ou de direção, e curto.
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


func _request_list(league: StringName) -> void:
	## Os filtros valem só para o próximo pedido.
	_api.addRequestLobbyListStringFilter(KEY_GAME, GAME_TAG, COMPARISON_EQUAL)
	_api.addRequestLobbyListStringFilter(KEY_VERSION, game_version(), COMPARISON_EQUAL)
	if league != &"":
		_api.addRequestLobbyListStringFilter(KEY_LEAGUE, String(league), COMPARISON_EQUAL)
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
	_api.leaderboard_find_result.disconnect(_on_leaderboard_find_result)
	_api.leaderboard_score_uploaded.disconnect(_on_leaderboard_score_uploaded)
	_board = 0
	_wanted_score = -1
	_sent_scores.clear()


func _send_score(score: int) -> void:
	_sent_scores.append(score)
	## keep_best = false é o ForceUpdate.
	_api.uploadLeaderboardScore(score, false, PackedInt32Array(), _board)


func _on_leaderboard_find_result(handle: int, found: int) -> void:
	if _wanted_score < 0:
		return
	var score := _wanted_score
	_wanted_score = -1
	if found == 0 or handle == 0:
		Log.warn("net", "Leaderboard '%s' nao abriu" % LEADERBOARD_NAME)
		score_uploaded.emit(score, false)
		return
	_board = handle
	_send_score(score)


func _on_leaderboard_score_uploaded(success: Variant, _handle: int, _result: Variant) -> void:
	if _sent_scores.is_empty():
		return
	var score: int = _sent_scores.pop_front()
	if not success:
		Log.warn("net", "Leaderboard: envio da pontuacao falhou")
	score_uploaded.emit(score, bool(success))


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
	_api.setLobbyData(lobby_id, KEY_LEAGUE, String(_room_league))
	_api.setLobbyData(lobby_id, KEY_RANGE, str(_room_range))
	var peer: MultiplayerPeer = peer_factory.call()
	if peer == null or peer.host_with_lobby(lobby_id) != OK:
		fail(ERR_CREATE)
		return
	_has_transport = true
	_set_state(State.HOSTING)
	transport_ready.emit(peer, true)


func _on_lobby_match_list(lobbies: Array) -> void:
	if not _searching or (state != State.LISTING and state != State.HOSTING):
		return
	_searching = false
	var rooms: Array[Dictionary] = []
	for id: int in lobbies:
		## Confere de novo o que os filtros pediram: os dados são de terceiros.
		if _api.getLobbyData(id, KEY_GAME) != GAME_TAG or _api.getLobbyData(id, KEY_VERSION) != game_version():
			continue
		var limit: int = _api.getLobbyMemberLimit(id)
		if limit > 0 and _api.getNumLobbyMembers(id) >= limit:
			continue
		rooms.append({"id": id, "league": StringName(_api.getLobbyData(id, KEY_LEAGUE).left(MAX_NAME_LENGTH)),
				"range": clampi(_api.getLobbyData(id, KEY_RANGE).to_int(), 0, RankedRules.max_distance())})
	if state == State.LISTING:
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
	_has_transport = true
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
