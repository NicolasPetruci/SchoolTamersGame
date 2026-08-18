extends CharacterBody2D

## Dados do personagem (nome + bolsa). Atributos de combate proprios
## do personagem ainda serao definidos e entram aqui futuramente.
@export var data: PlayerData = PlayerData.new()

@export var speed: float = 160.0

## Monstro com que o jogador comeca o jogo (so entra em combate, nao aparece no mapa).
@export var starter_creature: CreatureData = preload("res://resources/creature/exemplo_starter.tres")

## Item de cura com que o jogador comeca a bolsa.
@export var starter_healing_item: ItemData = preload("res://resources/healing_item/exemplo_pocao_pequena.tres")
@export var starter_healing_item_amount: int = 3

var facing: Vector2 = Vector2(0, 1)
var walk_time: float = 0.0

func _ready() -> void:
	add_to_group("player")
	if data.inventory.tamed_creatures.is_empty():
		data.inventory.add_creature(starter_creature.duplicate(true))
	if data.inventory.healing_items.is_empty():
		data.inventory.add_item(starter_healing_item, starter_healing_item_amount)
	GameState.register_player(data)

func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var iso_dir := Vector2(input_dir.x - input_dir.y, (input_dir.x + input_dir.y) * 0.5)

	if iso_dir.length() > 0.0:
		iso_dir = iso_dir.normalized()
		facing = iso_dir
		walk_time += delta * 10.0
	else:
		walk_time = 0.0

	velocity = iso_dir * speed
	move_and_slide()

	z_index = int(position.y)
	queue_redraw()

func _draw() -> void:
	var bob := sin(walk_time) * 2.0 if velocity.length() > 0.0 else 0.0

	_draw_ellipse(Vector2(0, 4), Vector2(14, 6), Color(0, 0, 0, 0.35))

	var body_center := Vector2(0, -14 + bob)
	_draw_ellipse(body_center, Vector2(10, 14), Color(0.2, 0.6, 1.0))

	_draw_ellipse(Vector2(0, -30 + bob), Vector2(7, 7), Color(1.0, 0.85, 0.7))

	var nose_pos := body_center + facing * 10.0
	draw_circle(nose_pos, 3.0, Color(1.0, 0.3, 0.3))

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	var segments := 24
	for i in range(segments):
		var angle := (TAU / segments) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
