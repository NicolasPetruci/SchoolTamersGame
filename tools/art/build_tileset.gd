extends SceneTree
## Monta o TileSet de exemplo (Story 9.2) em resources/tilesets/. Ele aponta para
## o PNG (não copia os pixels), então trocar o PNG muda o chão sem rodar isto de
## novo. Só é preciso rodar ao mudar a QUANTIDADE de variações. Depois do import:
##   godot --headless --path . -s tools/art/build_tileset.gd

const TEXTURE := "res://assets/art/tiles/litoral_areia.png"
const OUTPUT := "res://resources/tilesets/litoral.tres"


func _init() -> void:
	var tile_set := TileSet.new()
	tile_set.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	## O mesmo layout da região (region_tileset.gd), para a 9.3 trocar direto.
	tile_set.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	tile_set.tile_size = Vector2i(32, 16)
	var source := TileSetAtlasSource.new()
	source.texture = load(TEXTURE)
	source.texture_region_size = Vector2i(32, 16)
	for column in source.texture.get_width() / 32:
		source.create_tile(Vector2i(column, 0))
	tile_set.add_source(source, 0)
	DirAccess.make_dir_recursive_absolute(OUTPUT.get_base_dir())
	var error := ResourceSaver.save(tile_set, OUTPUT)
	assert(error == OK)
	print("gravado ", OUTPUT)
	quit()
