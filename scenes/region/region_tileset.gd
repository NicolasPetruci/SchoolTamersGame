extends RefCounted
## Tileset da região (Story 5.1; em pixel art desde a 9.3): uma fonte por tipo
## de chão, tirada de assets/art/tiles/, com a colisão nos bloqueados. A névoa é
## outro TileSet, sem física.

const MapData := preload("res://resources/region/region_map_data.gd")

const SOURCE_ID := 0

## Tipos de chão; a posição na lista é o id da fonte no TileSet. Casa, pedra e
## árvore usam o chão de baixo delas; o objeto é desenhado por um nó próprio.
const GROUND_ORDER: Array[String] = [
	MapData.SEA, MapData.SAND, MapData.BUSH, MapData.GRASS, MapData.PATH, MapData.PLAZA,
	MapData.PIER, MapData.BRIDGE, MapData.CANYON,
]
const TILE_NAMES: Array[String] = [
	"litoral_mar", "litoral_areia", "litoral_mato", "litoral_grama", "litoral_caminho", "vila_calcamento",
	"litoral_cais", "litoral_ponte", "litoral_canion",
]
const GROUND_UNDER := {MapData.HOUSE: MapData.PATH, MapData.ROCK: MapData.GRASS, MapData.TREE: MapData.GRASS}
## Bloqueados pelo próprio chão (os demais obstáculos têm nó com colisão).
const SOLID_GROUND: Array[String] = [MapData.SEA, MapData.BRIDGE, MapData.CANYON]
const SEA_FRAMES := 3

## Névoa: coluna 0 cheia, coluna 1 a borda (meio transparente) em volta do aluno.
const FOG_FULL := Vector2i(0, 0)
const FOG_EDGE := Vector2i(1, 0)


## Fonte do chão da letra `kind` do mapa.
static func ground_row(kind: String) -> int:
	return GROUND_ORDER.find(GROUND_UNDER.get(kind, kind))


static func build() -> TileSet:
	var tile_set := IsoMap.new_tile_set()
	tile_set.add_physics_layer()
	## O losango em pixels do tile: a camada o amplia junto com o desenho.
	var half := Vector2(IsoMap.TILE) / 2.0
	var diamond := PackedVector2Array([Vector2(0, -half.y), Vector2(half.x, 0), Vector2(0, half.y), Vector2(-half.x, 0)])
	for row in GROUND_ORDER.size():
		var frames := SEA_FRAMES if GROUND_ORDER[row] == MapData.SEA else 1
		var source := IsoMap.add_source(tile_set, row, TILE_NAMES[row], IsoMap.TILE, Vector2i.ZERO, frames)
		if SOLID_GROUND.has(GROUND_ORDER[row]):
			for index in source.get_tiles_count():
				var tile := source.get_tile_data(source.get_tile_id(index), 0)
				tile.add_collision_polygon(0)
				tile.set_collision_polygon_points(0, 0, diamond)
	return tile_set


## Tileset da névoa: sem física, para nunca bloquear o passo nem o clique.
static func build_fog() -> TileSet:
	var tile_set := IsoMap.new_tile_set()
	IsoMap.add_source(tile_set, SOURCE_ID, "litoral_nevoa")
	return tile_set
