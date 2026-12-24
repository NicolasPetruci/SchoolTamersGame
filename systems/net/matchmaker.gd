class_name Matchmaker
extends RefCounted
## Procura de partida por liga (Story 8.2, FR61), sem UI. Só fala com o Steam
## pelo SteamService; o tempo chega por `tick`, para os testes não esperarem.
##
## Como dois se acham: procura uma sala que sirva e entra; sem nenhuma, cria a
## própria e continua procurando de tempos em tempos. Entre duas salas que se
## veem, só a de id maior é largada, para os dois não se cruzarem. Cada sala
## publica até que distância de liga aceita, e vale o menor dos dois alcances:
## ninguém enfrenta uma liga vizinha antes do próprio tempo de espera.

const Service := preload("res://systems/net/steam_service.gd")
## Falhas seguidas ao criar a sala ou ao listar até desistir e avisar.
const MAX_ERRORS := 3

## Passou a aceitar ligas a até `league_range` de distância.
signal widened(league_range: int)
## A conexão fechou: a procura acabou.
signal matched
## A procura parou sozinha; `reason` é uma chave de tradução.
signal stopped(reason: String)

var active := false
var elapsed := 0.0
var league: StringName = &"ferro"
var league_range := 0

var _service: Service
var _config: BalanceConfig
var _wait := 0.0
## Separadas: listar dar certo não apaga a sala que o Steam não cria.
var _list_errors := 0
var _create_errors := 0
## Sala em que estamos entrando (0 = nenhuma).
var _target := 0
## id da sala que não deu certo -> `elapsed` até quando é ignorada.
var _skipped := {}


func _init(service: Service, config: BalanceConfig = null) -> void:
	_service = service
	_config = config if config != null else BalanceConfig.current()
	_service.rooms_listed.connect(_on_rooms_listed)
	_service.failed.connect(_on_failed)
	_service.state_changed.connect(_on_state_changed)


## Começa a procurar. Devolve "" ou a chave do motivo.
func start(p_league: StringName) -> String:
	if active:
		return ""
	var reason := _service.ensure_started()
	if reason != "":
		return reason
	_service.leave()
	league = p_league if RankedRules.index_of(p_league) >= 0 else RankedRules.LEAGUES[0]
	league_range = 0
	elapsed = 0.0
	_list_errors = 0
	_create_errors = 0
	_target = 0
	_skipped.clear()
	active = true
	_search()
	return ""


## Para e não deixa sala aberta.
func cancel() -> void:
	if not active:
		return
	active = false
	_target = 0
	_service.leave()


func tick(delta: float) -> void:
	if not active:
		return
	elapsed += delta
	_widen()
	_wait -= delta
	if _wait > 0.0 or not _service.state in [Service.State.IDLE, Service.State.HOSTING]:
		return
	var reason := _service.ensure_started()
	if reason != "":
		_stop(reason)
		return
	## Alguém já está entrando na nossa sala: espera a conexão.
	if _service.state == Service.State.HOSTING and _service.room_members() > 1:
		return
	_search()


func _widen() -> void:
	var next := mini(int(elapsed / maxf(_config.matchmaking_widen_after_sec, 0.1)), RankedRules.max_distance())
	if next <= league_range:
		return
	league_range = next
	if _service.state == Service.State.HOSTING:
		_service.set_room_range(league_range)
	widened.emit(league_range)


func _search() -> void:
	_wait = _config.matchmaking_search_interval_sec
	## A entrada anterior, se houve, já acabou.
	_target = 0
	_service.search(league if league_range == 0 else &"")


## A melhor sala que serve (liga mais próxima, depois id menor), ou 0.
func _pick(rooms: Array[Dictionary]) -> int:
	var own := _service.room_id()
	var best := 0
	var best_distance := 0
	for room in rooms:
		var id: int = room.id
		## Hospedando, só uma sala de id menor nos tira da nossa.
		if id == own or (own != 0 and id > own) or float(_skipped.get(id, 0.0)) > elapsed:
			continue
		var distance := RankedRules.distance(league, room.league)
		if distance < 0 or distance > mini(league_range, int(room.range)):
			continue
		if best == 0 or distance < best_distance or (distance == best_distance and id < best):
			best = id
			best_distance = distance
	return best


func _on_rooms_listed(rooms: Array[Dictionary]) -> void:
	if not active:
		return
	var hosting := _service.state == Service.State.HOSTING
	if hosting and _service.room_members() > 1:
		return
	_list_errors = 0
	var found := _pick(rooms)
	if found != 0:
		## Larga a nossa antes de entrar: nunca em duas salas.
		if hosting:
			_service.leave()
		_target = found
		_service.join_room(found)
	elif not hosting:
		_service.create_room(league, league_range)


## Sala que encheu, sumiu ou não conectou não é erro na tela: segue procurando.
func _on_failed(reason: String) -> void:
	if not active:
		return
	_wait = _config.matchmaking_search_interval_sec
	if _target != 0:
		_skipped[_target] = elapsed + _config.matchmaking_retry_room_sec
		_target = 0
		return
	if reason == Service.ERR_LIST:
		_list_errors += 1
	else:
		_create_errors += 1
	if maxi(_list_errors, _create_errors) >= MAX_ERRORS:
		_stop(reason)


func _on_state_changed(state: Service.State) -> void:
	if not active:
		return
	if state == Service.State.HOSTING:
		_target = 0
		_create_errors = 0
		## O alcance pode ter crescido enquanto a sala era criada.
		_service.set_room_range(league_range)
	elif state == Service.State.IN_MATCH:
		active = false
		_target = 0
		matched.emit()


func _stop(reason: String) -> void:
	cancel()
	stopped.emit(reason)
