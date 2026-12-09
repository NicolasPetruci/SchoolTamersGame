class_name IsoMap
extends RefCounted
## Chão iso comum ao hub e à região (Story 4.3, revisão): a malha de losangos
## com o material do Lit. Quem chama só diz a cor de cada célula (xadrez no
## hub, ruído na região), assim a montagem não é duplicada e a ordem dos
## sorteios do Dice.world fica com quem sorteia (a região cria o ruído antes
## de chamar, como sempre).

const LitReceiver := preload("res://common/lit_receiver.gd")


## Cria o nó "Ground" (z -100) filho de `parent`, com um losango por célula, na
## ordem linha por linha, coluna por coluna. `tile_size` é (largura, altura) do
## losango em pixels; `color_of` é `func(col: int, row: int) -> Color`.
static func build_ground(parent: Node2D, grid_size: int, tile_size: Vector2, color_of: Callable) -> Node2D:
	var ground := Node2D.new()
	ground.name = "Ground"
	ground.z_index = -100
	parent.add_child(ground)
	var hw := tile_size.x / 2.0
	var hh := tile_size.y / 2.0
	var shape := PackedVector2Array([Vector2(0, -hh), Vector2(hw, 0), Vector2(0, hh), Vector2(-hw, 0)])
	for row in range(grid_size):
		for col in range(grid_size):
			var tile := Polygon2D.new()
			tile.polygon = shape
			tile.color = color_of.call(col, row)
			tile.position = Vector2((col - row) * hw, (col + row) * hh)
			tile.material = LitReceiver.shared_material()
			ground.add_child(tile)
	return ground
