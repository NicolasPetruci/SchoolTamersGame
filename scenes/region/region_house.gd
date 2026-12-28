extends StaticBody2D
## Casa da vila (Story 5.1; em pixel art desde a 9.3): ocupa um bloco de 2x2
## células, com a colisão do losango inteiro delas, para o aluno não entrar.

const LitReceiver := preload("res://common/lit_receiver.gd")
const ArtLibrary := preload("res://common/art_library.gd")

const ARTS: Array[StringName] = [&"vila_casa_1", &"vila_casa_2", &"vila_casa_3"]
## Base do PNG um pouco abaixo do losango: as paredes param dentro do terreno.
const FOOT := Vector2(0, 34)

## Qual das casas é.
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


func art_name() -> StringName:
	return ARTS[variant % ARTS.size()]


func _draw() -> void:
	ArtLibrary.draw_prop(self, ArtLibrary.prop(art_name()), FOOT)
