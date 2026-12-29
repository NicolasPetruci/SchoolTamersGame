extends "res://addons/lit/nodes/lit_canvas_modulate.gd"
## A luz do mapa por período (Story 9.10), o ÚNICO lugar que diz a cor do
## ambiente, a luz do aluno e o estado da lanterna de cada um: escola, região e
## mapa antigo usam este nó, em vez de cada um ter a sua cor fixa. Na virada de
## período a luz muda aos poucos; ao abrir o mapa (`sync`) e ao voltar de uma
## luta (`resume`) ela já aparece certa. Durante a luta o nó não escreve nada: o
## combate tem o ambiente dele e o Lit é global. Só a apresentação usa isto.

const LitReceiver := preload("res://common/lit_receiver.gd")

## O avatar acha a luz do mapa por aqui quando entra depois dela.
const MAP_GROUP := &"map_light"
## Duração da virada de período, em segundos.
const DURATION := 1.5
## Reduzir efeitos (Story 9.9): a virada fica bem mais lenta, sem susto.
const CALM_DURATION := 4.0
const State := preload("res://common/access_state.gd")

## Na ordem de CalendarState.Period: manhã, tarde, noite.
## ambient = cor que multiplica os desenhos (branco = como foram pintados);
## light_* = a luz em volta do aluno (energia 0 = apagada); sprite = tom do
## aluno, que não recebe o Lit para a roupa não estourar; lantern = acesa.
const PROFILES: Array[Dictionary] = [
	{"ambient": Color(1.0, 1.0, 1.0), "light_color": Color(1.0, 0.82, 0.52), "light_energy": 0.0,
			"light_range": 150.0, "light_height": 40.0, "sprite": Color(1.0, 1.0, 1.0), "lantern": false},
	{"ambient": Color(0.94, 0.80, 0.62), "light_color": Color(1.0, 0.82, 0.52), "light_energy": 0.35,
			"light_range": 150.0, "light_height": 40.0, "sprite": Color(1.0, 0.91, 0.78), "lantern": true},
	{"ambient": Color(0.27, 0.33, 0.55), "light_color": Color(1.0, 0.82, 0.55), "light_energy": 0.85,
			"light_range": 300.0, "light_height": 56.0, "sprite": Color(0.90, 0.85, 0.82), "lantern": true},
]

## Ajuste de um mapa ou interior: período -> só as chaves que mudam.
var overrides: Dictionary = {}

var _period := 0
var _from: Dictionary
var _shown: Dictionary
var _elapsed := CALM_DURATION
var _suspended := false
## Desenhos sem o Lit (a névoa) que escurecem junto com o ambiente.
var _tinted: Array[CanvasItem] = []


## Os valores de um período, com o ajuste do mapa por cima.
static func profile(period: int, changes: Dictionary = {}) -> Dictionary:
	var index := clampi(period, 0, PROFILES.size() - 1)
	var values := PROFILES[index].duplicate()
	values.merge(changes.get(index, {}), true)
	return values


## Meio do caminho entre dois períodos. A lanterna acende ou apaga de uma vez.
static func blend(from: Dictionary, to: Dictionary, weight: float) -> Dictionary:
	var values := to.duplicate()
	if weight >= 1.0:
		return values
	for key: String in to:
		if to[key] is Color:
			values[key] = (from[key] as Color).lerp(to[key], weight)
		elif to[key] is float:
			values[key] = lerpf(from[key], to[key], weight)
	return values


func _init() -> void:
	add_to_group(MAP_GROUP)
	_shown = profile(0)
	color = _shown["ambient"]
	ambient_energy = 1.0


func _enter_tree() -> void:
	super._enter_tree()
	## O brilho especular somaria branco no chão sob a luz do aluno.
	LitReceiver.set_specular(false)
	if not GameEvents.period_changed.is_connected(_on_game_events_period_changed):
		GameEvents.period_changed.connect(_on_game_events_period_changed)


func _exit_tree() -> void:
	super._exit_tree()
	LitReceiver.set_specular(true)
	if GameEvents.period_changed.is_connected(_on_game_events_period_changed):
		GameEvents.period_changed.disconnect(_on_game_events_period_changed)


func _process(delta: float) -> void:
	advance(delta)


## O que se vê agora (no meio de uma virada, a mistura).
func shown() -> Dictionary:
	return _shown


## Lê o período do jogador carregado e aplica na hora (os mapas chamam ao
## abrir: o load não emite period_changed). Sem jogador, fica como está.
func sync() -> void:
	if GameState.player != null and GameState.player.calendar != null:
		_period = GameState.player.calendar.period
	_snap()


## Começa a virada a partir do que está na tela.
func set_period(period: int) -> void:
	if period == _period:
		return
	_from = _shown.duplicate()
	_period = period
	_elapsed = 0.0


func advance(delta: float) -> void:
	if _suspended or _elapsed >= duration():
		return
	_elapsed = minf(_elapsed + delta, duration())
	_shown = blend(_from, profile(_period, overrides), _elapsed / duration())
	_apply_shown()


## A luta vai começar: a luz do aluno apaga e o período que virar fica guardado.
func suspend() -> void:
	_suspended = true
	LitReceiver.set_specular(true)
	get_tree().call_group(&"player", &"set_torch_enabled", false)


## A luta acabou: o mapa volta na luz certa (o combate deixou a dele nos globais).
func resume() -> void:
	_suspended = false
	LitReceiver.set_specular(false)
	get_tree().call_group(&"player", &"set_torch_enabled", true)
	_snap()


func add_tinted(node: CanvasItem) -> void:
	_tinted.append(node)
	node.modulate = _shown["ambient"]


static func duration() -> float:
	return CALM_DURATION if State.reduce_effects else DURATION


func _snap() -> void:
	_elapsed = CALM_DURATION
	_shown = profile(_period, overrides)
	_apply_shown()


func _apply_shown() -> void:
	color = _shown["ambient"]
	for node in _tinted:
		if is_instance_valid(node):
			node.modulate = _shown["ambient"]
	if is_inside_tree():
		get_tree().call_group(&"player", &"apply_light", _shown)


func _on_game_events_period_changed(_day: int, period: int) -> void:
	set_period(period)
