extends Node2D
## A unidade com arte no tabuleiro do combate (Story 9.2): sombra com um anel na
## cor do time e o sprite animado por cima. Filho do marcador da célula, então
## acompanha a posição e a escala dele; a cor do time continua vindo do marcador.

const ArtLibrary := preload("res://common/art_library.gd")
const LitReceiver := preload("res://common/lit_receiver.gd")

## Onde os pés ficam em relação ao centro da célula.
const FEET := Vector2(0, 8)
const RING_CENTER := Vector2(0, 6)
const RING_RADII := Vector2(16, 6)

var _texture: Texture2D
var _row := 0
var _flip := false
var _ring := Color.WHITE
var _time := 0.0
var _frame := 0


func _init() -> void:
	material = LitReceiver.shared_material()


## `shade` escurece o sprite (longe da visão); o anel já vem escurecido na cor.
func show_art(texture: Texture2D, row: int, flip: bool, ring: Color, shade: float) -> void:
	_texture = texture
	_row = row
	_flip = flip
	_ring = ring
	self_modulate = Color(shade, shade, shade)
	visible = true
	queue_redraw()


func texture() -> Texture2D:
	return _texture


func row() -> int:
	return _row


func flipped() -> bool:
	return _flip


func ring_color() -> Color:
	return _ring


func _process(delta: float) -> void:
	if _texture == null or not is_visible_in_tree():
		return
	_time += delta
	var frame := ArtLibrary.frame_at(_texture, _time, ArtLibrary.IDLE)
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _draw() -> void:
	if _texture == null:
		return
	var points := PackedVector2Array()
	for i in 25:
		var angle := TAU * i / 24.0
		points.append(RING_CENTER + Vector2(cos(angle) * RING_RADII.x, sin(angle) * RING_RADII.y))
	draw_colored_polygon(points.slice(0, 24), Color(0, 0, 0, 0.35))
	draw_polyline(points, _ring, 2.0)
	ArtLibrary.draw(self, _texture, _frame, _row, _flip, FEET)
