extends RefCounted
## Tileset provisório da região (Story 5.1), montado em código: losangos 64x32
## com 2 ou 3 tons por tipo, desenhados por pixel sem sorteio. A arte final é do
## Epic 9. O layout DIAMOND_DOWN faz a célula (col, row) do TileMapLayer cair
## onde o IsoGrid.to_world a põe (a camada só precisa descontar o meio tile).

const MapData := preload("res://resources/region/region_map_data.gd")

const SOURCE_ID := 0
const TILE := Vector2i(64, 32)
## Cópias de cada tipo, escolhidas pela posição, para o chão não parecer carimbado.
const VARIANTS := 3

## Tipos de chão, na ordem das linhas do atlas. Casa, pedra e árvore usam o
## chão de baixo delas; o objeto é desenhado por um nó próprio.
const GROUND_ORDER: Array[String] = [
	MapData.SEA, MapData.SAND, MapData.BUSH, MapData.GRASS, MapData.PATH, MapData.PLAZA,
	MapData.PIER, MapData.BRIDGE, MapData.CANYON,
]
const GROUND_UNDER := {MapData.HOUSE: MapData.PATH, MapData.ROCK: MapData.GRASS, MapData.TREE: MapData.GRASS}
## Bloqueados pelo próprio chão (os demais obstáculos têm nó com colisão).
const SOLID_GROUND: Array[String] = [MapData.SEA, MapData.BRIDGE, MapData.CANYON]

## Base, sombra e brilho de cada tipo.
const TONES := {
	MapData.SEA: [Color("#2f79b0"), Color("#2a6c9e"), Color("#8cc4e0")],
	MapData.SAND: [Color("#e6d29a"), Color("#d8c085"), Color("#f2e2b4")],
	MapData.BUSH: [Color("#3f7a3a"), Color("#2b5a2a"), Color("#7fb457")],
	MapData.GRASS: [Color("#66a857"), Color("#5a9a4d"), Color("#7cbb68")],
	MapData.PATH: [Color("#c29a68"), Color("#ae875a"), Color("#d4b082")],
	MapData.PLAZA: [Color("#b7ab98"), Color("#9c907f"), Color("#cbc1b0")],
	MapData.PIER: [Color("#a5774a"), Color("#7a5433"), Color("#bd8f5e")],
	MapData.BRIDGE: [Color("#7d5636"), Color("#3a2718"), Color("#976a44")],
	MapData.CANYON: [Color("#3a2a33"), Color("#2a1d27"), Color("#5a4048")],
}

## Névoa: coluna 0 cheia, coluna 1 a borda (meio transparente) em volta do aluno.
const FOG_FULL := Vector2i(0, 0)
const FOG_EDGE := Vector2i(1, 0)
const FOG_COLOR := Color(0.13, 0.15, 0.23, 0.97)
const FOG_SHADE := Color(0.15, 0.17, 0.26, 0.97)
const FOG_EDGE_ALPHA := 0.55


## Linha do atlas do chão da letra `kind` do mapa.
static func ground_row(kind: String) -> int:
	return GROUND_ORDER.find(GROUND_UNDER.get(kind, kind))


static func variant_for(cell: Vector2i) -> int:
	return posmod(cell.x * 5 + cell.y * 3 + (cell.x * cell.y) % 7, VARIANTS)


static func build() -> TileSet:
	var image := Image.create_empty(TILE.x * VARIANTS, TILE.y * GROUND_ORDER.size(), false, Image.FORMAT_RGBA8)
	for row in GROUND_ORDER.size():
		for variant in VARIANTS:
			_paint_ground(image, Vector2i(variant * TILE.x, row * TILE.y), GROUND_ORDER[row], variant)
	var tile_set := _new_tile_set()
	tile_set.add_physics_layer()
	var source := _new_source(image)
	tile_set.add_source(source, SOURCE_ID)
	var half := Vector2(TILE) / 2.0
	var diamond := PackedVector2Array([Vector2(0, -half.y), Vector2(half.x, 0), Vector2(0, half.y), Vector2(-half.x, 0)])
	for row in GROUND_ORDER.size():
		for variant in VARIANTS:
			var coords := Vector2i(variant, row)
			source.create_tile(coords)
			if SOLID_GROUND.has(GROUND_ORDER[row]):
				var tile := source.get_tile_data(coords, 0)
				tile.add_collision_polygon(0)
				tile.set_collision_polygon_points(0, 0, diamond)
	return tile_set


## Tileset da névoa: sem física, para nunca bloquear o passo nem o clique.
static func build_fog() -> TileSet:
	var image := Image.create_empty(TILE.x * 2, TILE.y, false, Image.FORMAT_RGBA8)
	for y in TILE.y:
		for x in TILE.x:
			if not _inside(x, y):
				continue
			## Grão fino, sem desenho que se repita aos olhos.
			var color := FOG_SHADE if posmod((x / 2) * 7 + (y / 2) * 13, 17) == 0 else FOG_COLOR
			image.set_pixel(x, y, color)
			image.set_pixel(x + TILE.x, y, Color(color, FOG_EDGE_ALPHA))
	var tile_set := _new_tile_set()
	var source := _new_source(image)
	tile_set.add_source(source, SOURCE_ID)
	source.create_tile(FOG_FULL)
	source.create_tile(FOG_EDGE)
	return tile_set


static func _new_tile_set() -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	tile_set.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	tile_set.tile_size = TILE
	return tile_set


static func _new_source(image: Image) -> TileSetAtlasSource:
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = TILE
	return source


## O losango pelo centro de cada pixel: os vizinhos se completam sem fresta.
static func _inside(x: int, y: int) -> bool:
	return absf(x + 0.5 - TILE.x / 2.0) / (TILE.x / 2.0) + absf(y + 0.5 - TILE.y / 2.0) / (TILE.y / 2.0) <= 1.0


static func _paint_ground(image: Image, origin: Vector2i, kind: String, variant: int) -> void:
	var tones: Array = TONES[kind]
	for y in TILE.y:
		for x in TILE.x:
			if _inside(x, y):
				image.set_pixel(origin.x + x, origin.y + y, tones[_tone(kind, x, y, variant)])


## Qual dos 3 tons o pixel usa. Só contas com a posição: nada de sorteio.
static func _tone(kind: String, x: int, y: int, variant: int) -> int:
	## Grão: blocos de 2x2 px espalhados.
	var gx := x / 2 + variant * 11
	var gy := y / 2 + variant * 5
	var grain := posmod(gx * gx * 7 + gy * gy * 13 + gx * gy * 3, 41)
	## Coordenadas ao longo das duas arestas do losango.
	var u := x / 2 + y
	var v := y - x / 2 + 32
	match kind:
		MapData.SEA:
			if posmod(y + variant * 3, 10) == 4 and posmod(x + variant * 17 + y, 32) < 9:
				return 2
			return 1 if grain < 6 else 0
		MapData.BUSH:
			## Tufos: capim em V sobre o fundo escuro.
			var tx := posmod(x + variant * 7 + (y / 8) * 6, 12)
			var ty := posmod(y + variant * 2, 8)
			if (tx == ty - 1 or tx == 9 - ty) and ty >= 2:
				return 2
			return 1 if ty >= 5 or grain < 8 else 0
		MapData.PLAZA:
			## Lajotas grandes e discretas.
			if (posmod(u, 16) == 0 or posmod(v, 16) == 0) and posmod(x, 4) < 3:
				return 1
			return 2 if grain > 37 else 0
		MapData.PIER, MapData.BRIDGE:
			if posmod(v, 6) == 0:
				return 1
			return 2 if posmod(v / 6 + variant, 3) == 0 else 0
		MapData.CANYON:
			if posmod(y + x / 6 + variant * 4, 9) < 2:
				return 1
			return 2 if grain == 3 else 0
	if grain < 4:
		return 1
	return 2 if grain > 37 else 0
