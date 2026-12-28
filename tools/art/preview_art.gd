extends Node2D
## Cena de prova, só de desenvolvimento (Story 9.2): o chão do TileSet de exemplo
## com a arte por cima, na escala do mundo. Abrir tools/art/preview_art.tscn no
## editor e apertar F6. N alterna entre dia e noite.

const ArtLibrary := preload("res://common/art_library.gd")
const TILE_SET := preload("res://resources/tilesets/litoral.tres")
const GRID := 8

var _ambient: CanvasModulate
var _time := 0.0
var _sprites: Node2D


func _ready() -> void:
	var ground := TileMapLayer.new()
	ground.tile_set = TILE_SET
	ground.scale = Vector2.ONE * ArtLibrary.SCALE
	var variants := TILE_SET.get_source(0).get_tiles_count()
	for x in GRID:
		for y in GRID:
			## Mistura sem sorteio, para a prova ser sempre igual.
			ground.set_cell(Vector2i(x, y), 0, Vector2i(posmod(x * 5 + y * 3 + x * y, variants), 0))
	add_child(ground)
	## Depois do chão na árvore, para desenhar por cima dele.
	_sprites = Node2D.new()
	_sprites.draw.connect(_draw_sprites)
	add_child(_sprites)
	_ambient = CanvasModulate.new()
	_ambient.color = Color.WHITE
	add_child(_ambient)
	position = Vector2(get_viewport_rect().size.x / 2.0, 40.0)


func _process(delta: float) -> void:
	_time += delta
	_sprites.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and (event as InputEventKey).keycode == KEY_N:
		_ambient.color = Color(0.35, 0.35, 0.55) if _ambient.color == Color.WHITE else Color.WHITE


func _draw_sprites() -> void:
	var dragon := ArtLibrary.creature(&"dragao_do_fim_filhote")
	var student := StudentData.new()
	student.race_id = &"humano"
	student.student_class_id = &"espadachim"
	var idle := ArtLibrary.student(student)
	var walk := ArtLibrary.student(student, ArtLibrary.WALK)
	if dragon == null or idle == null:
		return
	for sex in 2:
		ArtLibrary.draw(_sprites, dragon, ArtLibrary.frame_at(dragon, _time, ArtLibrary.IDLE), sex, false, Vector2(-96 + sex * 64, 96))
		ArtLibrary.draw(_sprites, dragon, ArtLibrary.frame_at(dragon, _time, ArtLibrary.IDLE), sex, true, Vector2(32 + sex * 64, 96))
	for row in 2:
		ArtLibrary.draw(_sprites, idle, ArtLibrary.frame_at(idle, _time, ArtLibrary.IDLE), row, false, Vector2(-96 + row * 64, 160))
		ArtLibrary.draw(_sprites, walk, ArtLibrary.frame_at(walk, _time, ArtLibrary.WALK), row, row == 1, Vector2(32 + row * 64, 160))
