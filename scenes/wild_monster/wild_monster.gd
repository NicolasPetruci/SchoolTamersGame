extends CharacterBody2D

const LitReceiver := preload("res://common/lit_receiver.gd")

signal player_bumped

const BUMP_DISTANCE := 32.0

## Posta pelo main.gd (CreatureFactory) antes do add_child; sem padrão para
## não expor o modelo do ContentDB (Story 1.11).
@export var creature: CreatureData
@export var speed: float = 60.0
@export var wander_radius: float = 220.0

## Onde o monstro pode andar: `func(pos: Vector2) -> bool`. A região o prende ao
## mato (Story 5.1); vazio = anda livre, como no main.tscn.
var allowed_area := Callable()

var _home_position: Vector2
var _direction: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0
var _triggered: bool = false
## Segundos restantes de recarga (ver start_cooldown) — enquanto > 0 o monstro
## vagueia mas nao inicia luta, pra' nao emendar uma luta na outra logo apos
## fuga/derrota (antes _triggered nunca voltava a false e o monstro sumia).
var _cooldown_left: float = 0.0
## Depois da recarga, o esbarrao so' volta a valer quando o jogador SAIR do
## raio de esbarrao — senao quem ficou parado do lado (lendo o aviso, por
## exemplo) entrava numa luta nova sozinho assim que os 5 s acabavam.
var _wait_player_leave: bool = false
const COOLDOWN_ALPHA := 0.4

func _ready() -> void:
	material = LitReceiver.shared_material()
	_home_position = position
	_pick_new_direction()

## Multiplayer (Fase 1, MVP): so' o HOST simula o vaguear/bump — os outros
## peers so' recebem a posicao por RPC e desenham. Em modo solo (sem sessao
## de rede) isso e' sempre true, igual o comportamento de sempre.
func _is_host_authoritative() -> bool:
	return multiplayer.multiplayer_peer == null or multiplayer.is_server()

func _physics_process(delta: float) -> void:
	if not _is_host_authoritative():
		z_index = int(position.y)
		queue_redraw()
		return

	if _triggered:
		return

	if _cooldown_left > 0.0:
		_cooldown_left -= delta
		if _cooldown_left <= 0.0:
			_cooldown_left = 0.0
			modulate.a = 1.0

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_pick_new_direction()

	if position.distance_to(_home_position) > wander_radius:
		_direction = (_home_position - position).normalized()

	var previous_position := position
	velocity = _direction * speed
	move_and_slide()
	## Saiu da área: volta o passo e ruma para casa, sem sorteio.
	if allowed_area.is_valid() and not allowed_area.call(position):
		position = previous_position
		_direction = previous_position.direction_to(_home_position)

	var clamped_position := IsoGrid.clamp_to_bounds(position)
	if clamped_position != position:
		position = clamped_position
		_pick_new_direction()

	z_index = int(position.y)
	queue_redraw()

	if multiplayer.multiplayer_peer != null:
		rpc_receive_position.rpc(position)

	if _cooldown_left <= 0.0:
		if _wait_player_leave:
			if not _is_any_player_in_bump_range():
				_wait_player_leave = false
		else:
			_check_player_bump()

## Chamado por main.gd quando a luta acaba sem vitoria (ou nem comeca, por
## falta de criatura viva): libera o monstro pra' vaguear de novo, mas sem
## esbarrar por `seconds` segundos, semitransparente como aviso visual.
func start_cooldown(seconds: float) -> void:
	_triggered = false
	_cooldown_left = seconds
	_wait_player_leave = true
	modulate.a = COOLDOWN_ALPHA if seconds > 0.0 else 1.0
	_pick_new_direction()

func _is_any_player_in_bump_range() -> bool:
	for player_node in get_tree().get_nodes_in_group("player"):
		if global_position.distance_to(player_node.global_position) <= BUMP_DISTANCE:
			return true
	return false

## Espelha player.gd: broadcast leve e "unreliable" da posicao pros outros
## peers (so' o host chama isso, so' quem nao e' host aplica).
@rpc("authority", "call_remote", "unreliable")
func rpc_receive_position(new_position: Vector2) -> void:
	if _is_host_authoritative():
		return
	position = new_position

func _pick_new_direction() -> void:
	var angle := Dice.world.randf() * TAU
	_direction = Vector2(cos(angle), sin(angle) * 0.5).normalized()
	_wander_timer = Dice.world.randf_range(1.0, 3.0)

## Iterar TODOS os nos do grupo "player" (nao so' o primeiro) — em multiplayer
## pode haver mais de um avatar, e qualquer um esbarrando dispara a luta.
func _check_player_bump() -> void:
	for player_node in get_tree().get_nodes_in_group("player"):
		if global_position.distance_to(player_node.global_position) <= BUMP_DISTANCE:
			_triggered = true
			_direction = Vector2.ZERO
			player_bumped.emit()
			return

func _draw() -> void:
	_draw_ellipse(Vector2(0, 4), Vector2(14, 6), Color(0, 0, 0, 0.35))
	_draw_ellipse(Vector2(0, -14), Vector2(10, 14), Color(0.85, 0.15, 0.15))
	_draw_ellipse(Vector2(0, -30), Vector2(7, 7), Color(0.6, 0.05, 0.05))

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	var segments := 24
	for i in range(segments):
		var angle := (TAU / segments) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
