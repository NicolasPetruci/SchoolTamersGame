class_name HealerNpc
extends StaticBody2D

const LitReceiver := preload("res://common/lit_receiver.gd")

## NPC curandeiro do overworld: parado, nao anda, nao entra em combate, e os
## monstros selvagens o ignoram (a IA deles so' reage ao grupo "player" — ver
## wild_monster.gd:_check_player_bump — o NPC nao esta' nesse grupo). Clicar
## nele de perto pede uma confirmacao (ver main.gd:_show_heal_confirmation)
## pra curar de graca vida/vigor/energia de todos os monstros domados.
signal heal_requested

## Distancia maxima (em pixels) do jogador pro clique valer — "chegar perto e
## clicar", nao clicar de qualquer lugar da tela.
const INTERACT_DISTANCE := 80.0

func _ready() -> void:
	material = LitReceiver.shared_material()

	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	collision.shape = shape
	add_child(collision)

	input_pickable = true
	input_event.connect(_on_input_event)
	queue_redraw()

func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var player_node := get_tree().get_first_node_in_group("player")
	if player_node == null or global_position.distance_to(player_node.global_position) > INTERACT_DISTANCE:
		return
	heal_requested.emit()

func _draw() -> void:
	_draw_ellipse(Vector2(0, 4), Vector2(14, 6), Color(0, 0, 0, 0.35))
	_draw_ellipse(Vector2(0, -14), Vector2(10, 14), Color(0.15, 0.32, 0.85))
	_draw_ellipse(Vector2(0, -30), Vector2(7, 7), Color(0.35, 0.55, 1.0))

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	var segments := 24
	for i in range(segments):
		var angle := (TAU / segments) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
