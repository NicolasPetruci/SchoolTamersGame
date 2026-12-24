extends StaticBody2D
## Casa provisória da vila (Story 5.1): ocupa um bloco de 2x2 células, com a
## colisão do losango inteiro delas, para o aluno não entrar. Sem arte ainda.

const LitReceiver := preload("res://common/lit_receiver.gd")

const WALL_HEIGHT := 34.0
const ROOF_HEIGHT := 30.0
const WALLS: Array[Color] = [Color("#f0e0c4"), Color("#e8c9a8"), Color("#cfdfe0")]
const ROOFS: Array[Color] = [Color("#b8503d"), Color("#3d7d8c"), Color("#c98a3a")]

## Qual das cores a casa usa.
var variant := 0


func _ready() -> void:
	material = LitReceiver.shared_material()
	var collision := CollisionPolygon2D.new()
	collision.polygon = footprint()
	add_child(collision)
	queue_redraw()


## O losango das 4 células, em volta do centro da casa.
static func footprint() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, -32), Vector2(64, 0), Vector2(0, 32), Vector2(-64, 0)])


func _draw() -> void:
	## Paredes um pouco para dentro do terreno.
	var left := Vector2(-52, 0)
	var bottom := Vector2(0, 26)
	var right := Vector2(52, 0)
	var top := Vector2(0, -26)
	var up := Vector2(0, -WALL_HEIGHT)
	var wall: Color = WALLS[variant % WALLS.size()]
	var roof: Color = ROOFS[variant % ROOFS.size()]
	var ink := Color("#3a2a22")
	draw_colored_polygon(PackedVector2Array([left, bottom, right, top]), Color(0, 0, 0, 0.25))
	draw_colored_polygon(PackedVector2Array([left, bottom, bottom + up, left + up]), wall)
	draw_colored_polygon(PackedVector2Array([bottom, right, right + up, bottom + up]), wall.darkened(0.18))
	## Porta na parede da esquerda e janela na da direita, inclinadas como elas.
	draw_colored_polygon(PackedVector2Array([Vector2(-32, 10), Vector2(-20, 16), Vector2(-20, -6), Vector2(-32, -12)]), Color("#7a5433"))
	draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(34, -9), Vector2(34, -23), Vector2(16, -14)]), Color("#5a86a8"))
	draw_polyline(PackedVector2Array([left + up, left, bottom, right, right + up]), ink, 1.5)
	draw_line(bottom, bottom + up, ink, 1.5)
	## Telhado de quatro águas, com beiral.
	var eave_left := left + up + Vector2(-8, 0)
	var eave_bottom := bottom + up + Vector2(0, 4)
	var eave_right := right + up + Vector2(8, 0)
	var eave_top := top + up + Vector2(0, -4)
	var apex := Vector2(0, -WALL_HEIGHT - ROOF_HEIGHT)
	draw_colored_polygon(PackedVector2Array([eave_left, eave_top, apex]), roof.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([eave_top, eave_right, apex]), roof.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([eave_left, eave_bottom, apex]), roof)
	draw_colored_polygon(PackedVector2Array([eave_bottom, eave_right, apex]), roof.darkened(0.2))
	draw_polyline(PackedVector2Array([eave_left, eave_bottom, eave_right, apex, eave_left]), ink, 1.5)
	draw_line(eave_bottom, apex, ink, 1.0)
