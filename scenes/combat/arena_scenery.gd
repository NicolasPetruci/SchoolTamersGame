extends RefCounted
## O cenário do tabuleiro em pixel art (Story 9.3): o chão do lugar onde a luta
## começou, a grade tática, os buracos (células fora da arena) e o que muda a
## regra, cada um com a sua forma: pedra é um bloco que sobe, árvore fica em pé,
## árvore caída é um tronco. Só desenho: quem decide o que há em cada célula é o
## CombatState, e os destaques continuam com o combate, por cima disto.

const ArtLibrary := preload("res://common/art_library.gd")
const LitReceiver := preload("res://common/lit_receiver.gd")

## Lugar -> [chão, buraco, quadros do buraco, borda].
const THEMES := {
	&"arena": ["arena_terra", "arena_abismo", 1, "escola_beira"],
	&"escola": ["escola_pedra", "arena_abismo", 1, "escola_beira"],
	&"provacao": ["arena_provacao", "arena_abismo", 1, "escola_beira"],
	&"confronto": ["arena_confronto", "arena_abismo", 1, "escola_beira"],
	&"campo": ["litoral_grama", "litoral_mar", 3, "litoral_borda_canion"],
	&"praia": ["litoral_areia", "litoral_mar", 3, "vila_borda"],
	&"vila": ["vila_calcamento", "litoral_mar", 3, "vila_borda"],
}
const DEFAULT_THEME := &"arena"

var floor_layer: TileMapLayer
## Célula do buraco -> sombra por cima (a névoa do tabuleiro).
var hole_shades: Dictionary = {}

var _container: Node
var _blocks: Dictionary = {}
var _stands: Dictionary = {}


## Monta as camadas como primeiros filhos de `container`. `origin` é o centro da
## célula (0, 0).
func build(container: Node, place: StringName, valid_cells: Dictionary, grid_size: Vector2i, origin: Vector2) -> void:
	_container = container
	var theme: Array = THEMES.get(place, THEMES[DEFAULT_THEME])
	var cells: Array[Vector2i] = []
	cells.assign(valid_cells.keys())
	var holes := interior_holes(valid_cells, grid_size)

	var tile_set := IsoMap.new_tile_set()
	IsoMap.add_source(tile_set, 0, theme[0])
	IsoMap.add_source(tile_set, 1, theme[1], IsoMap.TILE, Vector2i.ZERO, theme[2])
	floor_layer = IsoMap.new_layer(container, "Floor", 0, tile_set, origin)
	for cell in cells:
		floor_layer.set_cell(cell, 0, Vector2i(IsoMap.variant_for(cell), 0))
	for cell in holes:
		## O abismo tem um desenho só; o mar, três.
		var column := IsoMap.variant_for(cell) if theme[2] > 1 else 0
		floor_layer.set_cell(cell, 1, Vector2i(column, 0))

	var grid_set := IsoMap.new_tile_set()
	IsoMap.add_source(grid_set, 0, "arena_grade")
	var grid := IsoMap.new_layer(container, "Grid", 0, grid_set, origin)
	for cell in cells:
		grid.set_cell(cell, 0, Vector2i.ZERO)

	## A beirada: no lado em que a arena acaba.
	IsoMap.build_fringe(container, "ArenaRim", 0, theme[3], cells,
			func(_cell: Vector2i) -> bool: return true,
			func(cell: Vector2i) -> bool: return not valid_cells.has(cell) and not holes.has(cell), origin)

	for cell in holes:
		var shade := Polygon2D.new()
		shade.polygon = PackedVector2Array([Vector2(0, -16), Vector2(32, 0), Vector2(0, 16), Vector2(-32, 0)])
		shade.position = origin + IsoGrid.to_world(cell.x, cell.y)
		shade.color = Color(0, 0, 0, 0)
		container.add_child(shade)
		hole_shades[cell] = shade


## Células fora da arena cercadas por ela (os buracos), sem contar os cantos
## cortados: o que se alcança de fora da caixa não é buraco.
static func interior_holes(valid_cells: Dictionary, grid_size: Vector2i) -> Array[Vector2i]:
	var box := Rect2i(Vector2i(-1, -1), grid_size + Vector2i(2, 2))
	var outside := {box.position: true}
	var queue: Array[Vector2i] = [box.position]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side in IsoMap.SIDES:
			var next := cell + side
			if box.has_point(next) and not outside.has(next) and not valid_cells.has(next):
				outside[next] = true
				queue.append(next)
	var holes: Array[Vector2i] = []
	for y in grid_size.y:
		for x in grid_size.x:
			var cell := Vector2i(x, y)
			if not valid_cells.has(cell) and not outside.has(cell):
				holes.append(cell)
	return holes


## Qual PNG fica embaixo do destaque (bloco) e qual fica em cima (em pé) para o
## terreno da célula; vazio = nenhum.
static func art_for(terrain: String, fallen: bool) -> Array[StringName]:
	match terrain:
		"pedra":
			return [&"arena_pedra", &""]
		"arvore":
			return [&"", &"arena_arvore_caida" if fallen else &"litoral_arvore"]
		"arvore_caida":
			return [&"", &"arena_tronco"]
	return [&"", &""]


## Atualiza o terreno de uma célula. `under` é o destaque dela: o bloco da pedra
## vai logo antes (o destaque aparece no tampo) e o que está em pé logo depois.
## `center` já vem levantado pela altura; `shade` é a visão (1 = clara).
func set_obstacle(pos: Vector2i, terrain: String, fallen: bool, under: Node, center: Vector2, shade: float) -> void:
	## Quase toda célula é chão liso e nunca teve desenho: nada a fazer (Story 10.8).
	if terrain.is_empty() and not _blocks.has(pos) and not _stands.has(pos):
		return
	var names := art_for(terrain, fallen)
	_set_sprite(_blocks, pos, names[0], under, true, center - Vector2(IsoMap.TILE.x, IsoMap.TILE.y) * ArtLibrary.SCALE / 2.0, shade)
	var texture := ArtLibrary.prop(names[1]) if names[1] != &"" else null
	var corner := center
	if texture != null:
		var size := texture.get_size() * ArtLibrary.SCALE
		corner = center + Vector2(-size.x / 2.0, 8.0 - size.y)
	_set_sprite(_stands, pos, names[1], under, false, corner, shade)


func block_at(pos: Vector2i) -> Sprite2D:
	return _blocks.get(pos)


func stand_at(pos: Vector2i) -> Sprite2D:
	return _stands.get(pos)


func _set_sprite(store: Dictionary, pos: Vector2i, art: StringName, under: Node, before: bool, corner: Vector2, shade: float) -> void:
	var sprite: Sprite2D = store.get(pos)
	if art == &"":
		if sprite != null:
			sprite.visible = false
		return
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.centered = false
		sprite.scale = Vector2.ONE * ArtLibrary.SCALE
		sprite.material = LitReceiver.shared_material()
		_container.add_child(sprite)
		_container.move_child(sprite, under.get_index() + (0 if before else 1))
		store[pos] = sprite
	sprite.texture = ArtLibrary.prop(art)
	sprite.position = corner
	sprite.modulate = Color(shade, shade, shade)
	sprite.visible = true
