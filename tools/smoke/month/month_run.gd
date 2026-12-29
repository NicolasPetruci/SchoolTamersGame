extends SceneTree
## Story 10.9: o mês inteiro pelas telas de verdade. Só sobe o roteiro (bot.gd) no
## primeiro quadro, quando os autoloads já existem, e vigia o relógio de parede:
## um travamento que não devolve o quadro ao roteiro ainda diz onde parou.
## Uso: godot --headless --path . --fixed-fps 10 -s tools/smoke/month/month_run.gd \
##      -- profile=cuidadoso seed=1 (com APPDATA próprio: o roteiro apaga saves).

const STALL_MSEC := 90000

var _bot: Node
var _progress := ""
var _since := 0


func _initialize() -> void:
	get_multiplayer().multiplayer_peer = null


func _process(_delta: float) -> bool:
	if _bot == null:
		var script: GDScript = load("res://tools/smoke/month/bot.gd")
		if script == null or not script.can_instantiate():
			print("BOT FAIL o roteiro não compila")
			quit(2)
			return false
		_bot = script.new()
		root.add_child(_bot)
		_since = Time.get_ticks_msec()
		return false
	var now: String = _bot.progress()
	if now != _progress:
		_progress = now
		_since = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - _since > STALL_MSEC:
		print("BOT FAIL trava de relógio em %s; %s" % [now, _bot.trail()])
		quit(3)
	return false
