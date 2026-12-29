extends Node
## Autoload Sfx (Story 9.7): os efeitos e a voz do diálogo. Um tocador por
## evento, então vários iguais juntos recomeçam o mesmo som em vez de somar
## volume. Também dá o som de menu a todo botão e controle deslizante do jogo.
## Só apresentação: não mexe em regra, em tempo nem no Dice.

## O som saiu (ou sairia, sem arquivo não sai).
signal played(event: StringName)
## Um som importante tocou: `caption_key` é o texto das legendas (Story 9.9).
signal important_sound(event: StringName, caption_key: String)

const Catalog := preload("res://common/sound_catalog.gd")
## Foco que muda até este tempo depois de uma entrada foi o jogador que mudou.
const INPUT_WINDOW_MSEC := 150

## Os testes trocam para provar o silêncio sem arquivo.
var base_dir := Catalog.BASE_DIR

var _players := {}
var _last_msec := {}
var _last_input_msec := -INPUT_WINDOW_MSEC


func _ready() -> void:
	## O aviso de controle desconectado pausa a árvore: o menu continua com som.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	## Antes de qualquer tela consumir o evento.
	get_tree().root.window_input.connect(note_input)
	GameEvents.period_changed.connect(_on_period_changed)


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.stop()


## Toca o evento (nome da tabela), agora ou depois de `delay` segundos. false se
## nada tocou: sem arquivo, repetido cedo demais ou adiado.
func play(event: StringName, delay: float = 0.0) -> bool:
	if not Catalog.EVENTS.has(event):
		push_error("Sfx: evento desconhecido: %s" % event)
		return false
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(play.bind(event))
		return false
	return _play_on(event, Catalog.EVENTS[event]["bus"])


## O som de exemplo do controle de volume, no próprio barramento ajustado.
func sample(bus: StringName) -> bool:
	return _play_on(&"menu" if bus == Catalog.BUS_UI else &"amostra", bus)


## A voz curta do personagem, uma por fala.
func voice(npc_id: StringName) -> bool:
	return play(Catalog.voice_of(npc_id))


## O tocador do evento (null se ele nunca tocou).
func player_of(event: StringName) -> AudioStreamPlayer:
	return _players.get(event)


## Esquece o intervalo mínimo (para os testes).
func reset_limits() -> void:
	_last_msec.clear()


func note_input(_event: InputEvent = null) -> void:
	_last_input_msec = Time.get_ticks_msec()


func _play_on(event: StringName, bus: StringName) -> bool:
	var data: Dictionary = Catalog.EVENTS[event]
	var now := Time.get_ticks_msec()
	if _last_msec.has(event) and now - int(_last_msec[event]) < int(data["min_ms"]):
		return false
	var stream := Catalog.load_stream(Catalog.sfx_path(event, base_dir))
	if stream == null:
		return false
	var player: AudioStreamPlayer = _players.get(event)
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = String(event).to_pascal_case()
		add_child(player)
		_players[event] = player
	player.stream = stream
	player.bus = bus
	player.volume_db = data["volume_db"]
	if player.is_inside_tree():
		player.play()
	_last_msec[event] = now
	played.emit(event)
	if data.has("caption"):
		important_sound.emit(event, data["caption"])
	return true


func _on_node_added(node: Node) -> void:
	## Telas que pedem som por sinal (o popup do dado).
	if node.has_signal(&"sound_requested") and not node.is_connected(&"sound_requested", _on_sound_requested):
		node.connect(&"sound_requested", _on_sound_requested)
	if not (node is BaseButton or node is Slider):
		return
	var control := node as Control
	if not control.focus_entered.is_connected(_on_control_focused):
		control.focus_entered.connect(_on_control_focused)
	if node is BaseButton and not (node as BaseButton).pressed.is_connected(_on_button_pressed):
		(node as BaseButton).pressed.connect(_on_button_pressed)


## O foco posto pelo jogo (uma tela abrindo, o menu da vez) não faz barulho.
func _on_control_focused() -> void:
	if Time.get_ticks_msec() - _last_input_msec <= INPUT_WINDOW_MSEC:
		play(&"menu")


func _on_button_pressed() -> void:
	play(&"menu")


func _on_sound_requested(event: StringName) -> void:
	play(event)


func _on_period_changed(_day: int, _period: int) -> void:
	play(&"periodo")
