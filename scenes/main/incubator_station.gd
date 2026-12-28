class_name IncubatorStation
extends StaticBody2D

const LitReceiver := preload("res://common/lit_receiver.gd")
const ArtLibrary := preload("res://common/art_library.gd")

## Estação da incubadora (Story 3.2): parada, posição fixa, só no solo (sem
## RPC). Desde a Story 4.3 mora no hub da escola, onde se alugam incubadoras e
## se chocam os ovos; também é a base dos lugares da escola (SchoolPlace). Abre
## com o clique de perto ou com a ação `interact` (E / botão do controle) de
## perto — jogável só com o controle.
signal open_requested

const INTERACT_DISTANCE := 80.0
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"
## Onde fica a base do desenho em relação ao meio da célula.
const FOOT := Vector2(0, 6)

## Quem monta a estação (o hub ou a região) diz se pode abrir agora: sem combate,
## sem a bolsa, um diálogo ou outra tela na frente (revisão da 3.2). Vazio = pode.
var can_open: Callable


func _ready() -> void:
	material = LitReceiver.shared_material()
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 16.0
	collision.shape = shape
	add_child(collision)
	input_pickable = true
	input_event.connect(_on_input_event)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if _allowed() and _player_near():
		get_viewport().set_input_as_handled()
		open_requested.emit()


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _allowed() and _player_near():
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		open_requested.emit()


## Com um menu aberto (bolsa, repertório, a própria incubadora) ou o mapa
## recusando (combate, diálogo, viagem), não abre — nem a tecla nem o clique.
func _allowed() -> bool:
	if not is_inside_tree() or get_tree().get_first_node_in_group(MOVEMENT_BLOCKER_GROUP) != null:
		return false
	return not can_open.is_valid() or bool(can_open.call())


func _player_near() -> bool:
	var player_node := get_tree().get_first_node_in_group("player") as Node2D
	return player_node != null and global_position.distance_to(player_node.global_position) <= INTERACT_DISTANCE


## O PNG de assets/art/props/ que representa a estação.
func art_name() -> StringName:
	return &"escola_incubadora"


func _draw() -> void:
	ArtLibrary.draw_prop(self, ArtLibrary.prop(art_name()), FOOT)
