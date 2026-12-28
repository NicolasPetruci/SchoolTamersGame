class_name IsoMap
extends RefCounted
## Chão iso comum aos mapas e à arena (Story 4.3; em tiles desde a 9.3):
## camadas de TileMapLayer com os PNGs de assets/art/tiles/. O tile de 32x16
## entra ampliado em ArtLibrary.SCALE e cobre a célula de 64x32, na mesma
## posição do IsoGrid.to_world. Só a apresentação usa isto.

const LitReceiver := preload("res://common/lit_receiver.gd")
const ArtLibrary := preload("res://common/art_library.gd")

const TILE := Vector2i(32, 16)
## Variações de cada chão, lado a lado no PNG.
const VARIANTS := 3

## Os 4 lados da célula, na ordem dos bits das folhas de transição (nordeste,
## sudeste, sudoeste, noroeste).
const SIDES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func new_tile_set() -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	## DIAMOND_DOWN faz a célula (col, row) cair onde o IsoGrid.to_world a põe.
	tile_set.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	tile_set.tile_size = TILE
	return tile_set


## Junta o PNG `tile_name` ao TileSet como a fonte `source_id`, com um tile por
## coluna. `region` maior que 32x16 (mato alto, penhasco) usa `origin` para
## encostar o losango na célula. `frames` > 1 = animado, um quadro por linha.
static func add_source(tile_set: TileSet, source_id: int, tile_name: String, region: Vector2i = TILE,
		origin: Vector2i = Vector2i.ZERO, frames: int = 1) -> TileSetAtlasSource:
	var source := TileSetAtlasSource.new()
	source.texture = ArtLibrary.tile(tile_name)
	source.texture_region_size = region
	tile_set.add_source(source, source_id)
	if source.texture == null:
		return source
	for column in source.texture.get_width() / region.x:
		var coords := Vector2i(column, 0)
		source.create_tile(coords)
		if frames > 1:
			## Uma coluna de quadros: o mar anda devagar.
			source.set_tile_animation_columns(coords, 1)
			source.set_tile_animation_frames_count(coords, frames)
			for frame in frames:
				source.set_tile_animation_frame_duration(coords, frame, 0.6)
		source.get_tile_data(coords, 0).texture_origin = origin
	return source


## Uma camada vazia alinhada à grade do mundo; `shift` é o centro da célula
## (0, 0) em `parent` (zero no mapa, a origem do tabuleiro no combate).
static func new_layer(parent: Node, layer_name: String, z: int, tile_set: TileSet, shift: Vector2 = Vector2.ZERO) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.z_index = z
	layer.material = LitReceiver.shared_material()
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.tile_set = tile_set
	layer.scale = Vector2.ONE * ArtLibrary.SCALE
	layer.position = shift - layer.map_to_local(Vector2i.ZERO) * ArtLibrary.SCALE
	parent.add_child(layer)
	return layer


## Variação do chão pela célula: estável, sem sorteio e sem tocar no RNG do jogo.
static func variant_for(cell: Vector2i) -> int:
	return posmod(cell.x * 5 + cell.y * 3 + (cell.x * cell.y) % 7, VARIANTS)


## Os lados em que `over` (func(vizinho) -> bool) é verdade: a coluna da folha.
static func side_mask(cell: Vector2i, over: Callable) -> int:
	var mask := 0
	for i in SIDES.size():
		if over.call(cell + SIDES[i]):
			mask |= 1 << i
	return mask


## Camada de transição: em cada célula de `cells` que aceita (`under`), a franja
## dos lados em que o vizinho é "de cima" (`over`).
static func build_fringe(parent: Node, layer_name: String, z: int, tile_name: String, cells: Array[Vector2i],
		under: Callable, over: Callable, shift: Vector2 = Vector2.ZERO) -> TileMapLayer:
	var tile_set := new_tile_set()
	add_source(tile_set, 0, tile_name)
	var layer := new_layer(parent, layer_name, z, tile_set, shift)
	for cell in cells:
		if not under.call(cell):
			continue
		var mask := side_mask(cell, over)
		if mask != 0:
			layer.set_cell(cell, 0, Vector2i(mask, 0))
	return layer


## Cria o nó "Ground" (z -100) filho de `parent`, uma célula por quadrado do
## mapa. `tile_of` é `func(col, row) -> String` (nome do PNG do chão) e
## `variant_of`, se vier, `func(col, row) -> int`.
static func build_ground(parent: Node2D, grid_size: int, tile_of: Callable, variant_of: Callable = Callable()) -> TileMapLayer:
	var tile_set := new_tile_set()
	var ids := {}
	var ground := new_layer(parent, "Ground", -100, tile_set)
	for row in grid_size:
		for col in grid_size:
			var tile_name: String = tile_of.call(col, row)
			if not ids.has(tile_name):
				ids[tile_name] = ids.size()
				add_source(tile_set, ids[tile_name], tile_name)
			var cell := Vector2i(col, row)
			var variant: int = variant_of.call(col, row) if variant_of.is_valid() else variant_for(cell)
			ground.set_cell(cell, ids[tile_name], Vector2i(variant, 0))
	return ground
