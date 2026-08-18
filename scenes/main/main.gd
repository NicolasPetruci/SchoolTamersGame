extends Node2D

@export var grid_size: int = 12
@export var tile_width: float = 64.0
@export var tile_height: float = 32.0

var player_scene: PackedScene = preload("res://scenes/player/player.tscn")
var bag_ui_scene: PackedScene = preload("res://scenes/bag_ui/bag_ui.tscn")
var combat_scene: PackedScene = preload("res://scenes/combat/combat.tscn")
var wild_monster_scene: PackedScene = preload("res://scenes/wild_monster/wild_monster.tscn")

## Criaturas de exemplo usadas so pelo combate de debug (tecla C).
var demo_creature_slime: CreatureData = preload("res://resources/creature/exemplo_slime.tres")
var demo_creature_lobo: CreatureData = preload("res://resources/creature/exemplo_lobo_sombrio.tres")

var bag_ui: CanvasLayer
var player: CharacterBody2D
var wild_monster: CharacterBody2D

func _ready() -> void:
	_build_ground()
	_place_player()
	_setup_bag_ui()
	_spawn_wild_monster()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_bag"):
		bag_ui.toggle()
	if event.is_action_pressed("debug_combat"):
		_start_debug_combat()

func _setup_bag_ui() -> void:
	bag_ui = bag_ui_scene.instantiate()
	add_child(bag_ui)

func _start_debug_combat() -> void:
	player.set_physics_process(false)

	var combat := combat_scene.instantiate()
	add_child(combat)
	combat.finished.connect(_on_combat_finished.bind(combat))

	var player_team: Array[CreatureData] = [demo_creature_slime.duplicate(true)]
	var enemy_team: Array[CreatureData] = [demo_creature_lobo.duplicate(true)]
	combat.start_combat(player_team, enemy_team)

func _on_combat_finished(_victory: bool, combat: CanvasLayer) -> void:
	combat.queue_free()
	player.set_physics_process(true)

func _spawn_wild_monster() -> void:
	wild_monster = wild_monster_scene.instantiate()
	wild_monster.position = _grid_to_iso(2, grid_size - 2)
	wild_monster.player_bumped.connect(_on_wild_monster_bumped)
	add_child(wild_monster)

func _on_wild_monster_bumped() -> void:
	player.set_physics_process(false)

	var combat := combat_scene.instantiate()
	add_child(combat)
	combat.finished.connect(_on_wild_combat_finished.bind(combat))

	var player_team: Array[CreatureData] = GameState.player.inventory.tamed_creatures
	var enemy_team: Array[CreatureData] = [wild_monster.creature.duplicate(true)]
	combat.start_combat(player_team, enemy_team)

func _on_wild_combat_finished(_victory: bool, combat: CanvasLayer) -> void:
	combat.queue_free()
	player.set_physics_process(true)
	if is_instance_valid(wild_monster):
		wild_monster.queue_free()

func _build_ground() -> void:
	var ground := Node2D.new()
	ground.name = "Ground"
	ground.z_index = -100
	add_child(ground)

	for row in range(grid_size):
		for col in range(grid_size):
			var tile := Polygon2D.new()
			var hw := tile_width / 2.0
			var hh := tile_height / 2.0
			tile.polygon = PackedVector2Array([
				Vector2(0, -hh),
				Vector2(hw, 0),
				Vector2(0, hh),
				Vector2(-hw, 0),
			])
			var is_even := (row + col) % 2 == 0
			tile.color = Color(0.36, 0.62, 0.36) if is_even else Color(0.31, 0.55, 0.31)
			tile.position = _grid_to_iso(col, row)
			ground.add_child(tile)

func _grid_to_iso(col: int, row: int) -> Vector2:
	var x := (col - row) * (tile_width / 2.0)
	var y := (col + row) * (tile_height / 2.0)
	return Vector2(x, y)

func _place_player() -> void:
	player = player_scene.instantiate()
	var center := grid_size / 2
	player.position = _grid_to_iso(center, center)
	add_child(player)
