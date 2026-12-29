extends Node
## Autoload MusicDirector (decisão D11): qual música toca. O contexto do período
## é a base; quem tem um contexto mais forte (a luta) o segura com hold() e ele
## se solta sozinho quando o dono sai da árvore. Um tocador por contexto, cada um
## com o seu ganho andando até 0 ou 1: a troca é um crossfade de potência igual,
## trocas em sequência não deixam sobra e a mesma faixa nunca reinicia.

## O contexto que se ouve mudou ("" = silêncio).
signal context_changed(context: StringName)

const Catalog := preload("res://common/sound_catalog.gd")
const FADE_SECONDS := 1.5
## A música do menu principal: a da manhã, que o Novo Jogo continua sem corte.
const MENU_CONTEXT := &"manha"
## O "contexto" de quem pede silêncio (`hush`): vale mais que qualquer faixa.
const SILENCE := &"silencio"
const SILENCE_PRIORITY := 10

## Os testes trocam para provar o silêncio sem arquivo.
var base_dir := Catalog.BASE_DIR

var _period: StringName = &""
## id do dono -> contexto.
var _holds := {}
var _current: StringName = &""
var _players := {}
## contexto -> 0..1, a posição no fade.
var _gains := {}


func _ready() -> void:
	## O jogo pausado (controle desconectado) não congela o fade.
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameEvents.period_changed.connect(_on_period_changed)


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.stop()


func _process(delta: float) -> void:
	advance(delta)


## O período de fundo (CalendarState.Period).
func set_period(period: int) -> void:
	if period < 0 or period >= Catalog.PERIOD_MUSIC.size():
		return
	_period = Catalog.PERIOD_MUSIC[period]
	_update()


## Lê o período do jogador carregado (os mapas chamam ao abrir: o load não emite
## period_changed). Sem jogador, não muda nada.
func sync_period() -> void:
	if GameState.player != null and GameState.player.calendar != null:
		set_period(GameState.player.calendar.period)


func play_menu() -> void:
	_period = MENU_CONTEXT
	_update()


## `owner` pede o contexto enquanto estiver na árvore.
func hold(context: StringName, owner: Node) -> void:
	if not Catalog.MUSIC.has(context) or owner == null:
		push_error("MusicDirector: contexto ou dono inválido: %s" % context)
		return
	var id := owner.get_instance_id()
	if not owner.tree_exited.is_connected(_release_id):
		owner.tree_exited.connect(_release_id.bind(id))
	_holds[id] = context
	_update()


## Silêncio enquanto `owner` estiver na árvore (o arrombamento, Story 10.4).
func hush(owner: Node) -> void:
	var id := owner.get_instance_id()
	if not owner.tree_exited.is_connected(_release_id):
		owner.tree_exited.connect(_release_id.bind(id))
	_holds[id] = SILENCE
	_update()


func release(owner: Node) -> void:
	_release_id(owner.get_instance_id())


## O contexto que deve se ouvir: o seguro de maior prioridade, senão o período.
func current_context() -> StringName:
	return _current


## Anda o crossfade `delta` segundos.
func advance(delta: float) -> void:
	for context: StringName in _players:
		var player: AudioStreamPlayer = _players[context]
		var target := 1.0 if context == _current else 0.0
		var before: float = _gains[context]
		var gain := move_toward(before, target, delta / FADE_SECONDS)
		if gain == before and gain == target:
			continue
		_gains[context] = gain
		player.volume_db = gain_to_db(gain)
		if gain <= 0.0:
			## A faixa de período espera onde parou; a de luta recomeça.
			if Catalog.MUSIC[context]["resume"]:
				player.stream_paused = true
			else:
				player.stop()


## Potência igual: a raiz da soma dos quadrados das duas faixas fica em 1.
static func gain_to_db(gain: float) -> float:
	return linear_to_db(maxf(sin(clampf(gain, 0.0, 1.0) * PI / 2.0), 0.00001))


func player_of(context: StringName) -> AudioStreamPlayer:
	return _players.get(context)


func gain_of(context: StringName) -> float:
	return _gains.get(context, 0.0)


## Volta ao silêncio sem nada seguro (para os testes).
func reset() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.stop()
		remove_child(player)
		player.queue_free()
	_players.clear()
	_gains.clear()
	_holds.clear()
	_period = &""
	_current = &""


func _release_id(id: int) -> void:
	if _holds.erase(id):
		_update()


func _update() -> void:
	var wanted := _period
	var best := -1
	for context: StringName in _holds.values():
		var priority: int = SILENCE_PRIORITY if context == SILENCE else int(Catalog.MUSIC[context]["priority"])
		if priority > best:
			best = priority
			wanted = &"" if context == SILENCE else context
	if wanted == _current:
		return
	_current = wanted
	if wanted != &"":
		_start(wanted)
	Log.debug("audio", "Música: %s" % wanted)
	context_changed.emit(wanted)


## Garante a faixa tocando (no volume em que está); sem arquivo, fica o silêncio.
func _start(context: StringName) -> void:
	var player: AudioStreamPlayer = _players.get(context)
	if player == null:
		var stream := Catalog.load_stream(Catalog.music_path(context, base_dir))
		if stream == null:
			return
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		player = AudioStreamPlayer.new()
		player.name = String(context).to_pascal_case()
		player.stream = stream
		player.bus = Catalog.BUS_MUSIC
		player.volume_db = gain_to_db(0.0)
		add_child(player)
		_players[context] = player
		_gains[context] = 0.0
		player.play()
		return
	if player.stream_paused:
		player.stream_paused = false
	elif not player.playing:
		player.play()


func _on_period_changed(_day: int, period: int) -> void:
	set_period(period)
