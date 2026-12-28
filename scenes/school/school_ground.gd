extends RefCounted
## O chão da ilha-escola (Story 9.3): pedra, madeira perto das salas, gramado no
## pátio e, em volta da grade, o céu com nuvens e o penhasco, porque a ilha voa.
## Tudo sai da célula, sem sorteio; nada disso colide (a borda continua sendo o
## IsoGrid.clamp_to_bounds).

const SchoolLayout := preload("res://resources/school/school_layout.gd")
const LitReceiver := preload("res://common/lit_receiver.gd")
const ArtLibrary := preload("res://common/art_library.gd")

const STONE := "escola_pedra"
const WOOD := "escola_madeira"
const LAWN := "escola_gramado"
## Faixa de céu desenhada em volta: a câmera nunca chega ao vazio.
const BORDER := 12
## Lugares com assoalho de madeira em volta.
const INDOOR: Array[StringName] = [&"classrooms", &"library", &"dorm", &"principal", &"canteen", &"shop"]


static func tile_of(col: int, row: int) -> String:
	var cell := Vector2i(col, row)
	for id in INDOOR:
		if _reach(cell, SchoolLayout.PLACES[id]) <= 1:
			return WOOD
	## O pátio: gramado em volta do chafariz, cortado por dois passeios de pedra.
	var court: Vector2i = SchoolLayout.PLACES[&"courtyard"]
	if _reach(cell, court) <= 4 and cell.x != court.x and cell.y != court.y:
		return LAWN
	if _reach(cell, SchoolLayout.PLACES[&"stable"]) <= 2:
		return LAWN
	return STONE


static func _reach(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func build(parent: Node2D) -> void:
	var size := SchoolLayout.GRID_SIZE
	var box := Rect2i(0, 0, size, size)
	var inside: Array[Vector2i] = []
	var outside: Array[Vector2i] = []
	for row in range(-BORDER, size + BORDER):
		for col in range(-BORDER, size + BORDER):
			var cell := Vector2i(col, row)
			(inside if box.has_point(cell) else outside).append(cell)

	var sky_set := IsoMap.new_tile_set()
	IsoMap.add_source(sky_set, 0, "escola_ceu")
	var sky := IsoMap.new_layer(parent, "Sky", -103, sky_set)
	for cell in outside:
		var pick := posmod(cell.x * 7 + cell.y * 13 + cell.x * cell.y, 11)
		sky.set_cell(cell, 0, Vector2i(1 if pick == 0 else (2 if pick == 1 else 0), 0))
	_clouds(parent, outside)

	var cliff_set := IsoMap.new_tile_set()
	IsoMap.add_source(cliff_set, 0, "escola_penhasco", Vector2i(32, 32), Vector2i(0, -8))
	var cliff := IsoMap.new_layer(parent, "Cliff", -101, cliff_set)
	for i in size:
		## Só as duas beiradas da frente aparecem: coluna 0 esquerda, 1 direita.
		cliff.set_cell(Vector2i(i, size - 1), 0, Vector2i(0, 0))
		cliff.set_cell(Vector2i(size - 1, i), 0, Vector2i(1, 0))
	cliff.set_cell(Vector2i(size - 1, size - 1), 0, Vector2i(2, 0))

	IsoMap.build_ground(parent, size, tile_of)
	IsoMap.build_fringe(parent, "LawnEdge", -99, "escola_borda_gramado", inside,
			func(cell: Vector2i) -> bool: return tile_of(cell.x, cell.y) != LAWN,
			func(cell: Vector2i) -> bool: return box.has_point(cell) and tile_of(cell.x, cell.y) == LAWN)
	IsoMap.build_fringe(parent, "Rim", -98, "escola_beira", inside,
			func(_cell: Vector2i) -> bool: return true,
			func(cell: Vector2i) -> bool: return not box.has_point(cell))


## Algumas nuvens paradas no céu, escolhidas pela posição.
static func _clouds(parent: Node2D, outside: Array[Vector2i]) -> void:
	var texture := ArtLibrary.prop(&"escola_nuvem")
	if texture == null:
		return
	var clouds := Node2D.new()
	clouds.name = "Clouds"
	clouds.z_index = -102
	parent.add_child(clouds)
	for cell in outside:
		if posmod(cell.x * 31 + cell.y * 17 + cell.x * cell.y * 3, 29) != 0:
			continue
		var cloud := Sprite2D.new()
		cloud.texture = texture
		cloud.scale = Vector2.ONE * ArtLibrary.SCALE
		cloud.position = IsoGrid.to_world(cell.x, cell.y)
		cloud.material = LitReceiver.shared_material()
		clouds.add_child(cloud)
