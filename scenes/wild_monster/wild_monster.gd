extends CharacterBody2D

signal player_bumped

const BUMP_DISTANCE := 32.0

@export var creature: CreatureData = preload("res://resources/creature/exemplo_fera_vermelha.tres")
@export var speed: float = 60.0
@export var wander_radius: float = 220.0

var _home_position: Vector2
var _direction: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0
var _triggered: bool = false

func _ready() -> void:
	_home_position = position
	_pick_new_direction()

func _physics_process(delta: float) -> void:
	if _triggered:
		return

	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_pick_new_direction()

	if position.distance_to(_home_position) > wander_radius:
		_direction = (_home_position - position).normalized()

	velocity = _direction * speed
	move_and_slide()

	z_index = int(position.y)
	queue_redraw()

	_check_player_bump()

func _pick_new_direction() -> void:
	var angle := randf() * TAU
	_direction = Vector2(cos(angle), sin(angle) * 0.5).normalized()
	_wander_timer = randf_range(1.0, 3.0)

func _check_player_bump() -> void:
	var player_node := get_tree().get_first_node_in_group("player")
	if player_node == null:
		return
	if global_position.distance_to(player_node.global_position) <= BUMP_DISTANCE:
		_triggered = true
		_direction = Vector2.ZERO
		player_bumped.emit()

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
