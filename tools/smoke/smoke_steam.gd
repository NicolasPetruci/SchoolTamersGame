extends SceneTree
## Fumaça opcional das Stories 8.1 e 8.2, fora do run_smokes: com o Steam aberto,
## cria uma sala de verdade (AppID 480), acha-a na busca e sai. Sem o Steam, diz o motivo
## e termina com código 0.
##   godot --headless --path . -s tools/smoke/smoke_steam.gd

const TIMEOUT_MSEC := 40000
## O Steam leva um instante para a sala nova aparecer na busca.
const PROBE_EVERY_MSEC := 3000

var _service: Node
var _started_msec := 0
var _probed_msec := 0
var _done := false
var _exit_code := 0


func _initialize() -> void:
	_started_msec = Time.get_ticks_msec()


func _process(_delta: float) -> bool:
	if _done:
		quit(_exit_code)
		return true
	## Só no primeiro quadro: os autoloads já existem.
	if _service == null:
		_start()
		return false
	var now := Time.get_ticks_msec()
	if now - _started_msec > TIMEOUT_MSEC:
		_finish("a sala nao apareceu na lista a tempo", 1)
	elif _service.room_id() != 0 and now - _probed_msec > PROBE_EVERY_MSEC:
		_probed_msec = now
		_service.search()
	OS.delay_msec(10)
	return false


func _start() -> void:
	_service = load("res://systems/net/steam_service.gd").new()
	root.add_child(_service)
	var reason: String = _service.ensure_started()
	if reason != "":
		_finish("sem Steam (%s), nada a testar" % reason, 0)
		return
	_service.failed.connect(func(why: String) -> void: _finish("falhou: " + why, 1))
	_service.rooms_listed.connect(_on_rooms_listed)
	_service.create_room()


func _on_rooms_listed(rooms: Array[Dictionary]) -> void:
	for room in rooms:
		if room.id == _service.room_id():
			_finish("OK, sala da liga %s na lista (%d no total)" % [room.league, rooms.size()], 0)
			return


func _finish(message: String, code: int) -> void:
	if _done:
		return
	print("SMOKE STEAM: " + message)
	_service.leave()
	_exit_code = code
	_done = true
