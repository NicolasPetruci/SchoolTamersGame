extends Node2D
## O palco de uma cena (Story 10.1): chão isométrico, objetos e céu próprios,
## montados do CutsceneData. A "câmera" é a posição e a ampliação deste nó, então
## a câmera, a luz e o mapa do jogo ficam como estavam. Nada usa o Lit: o
## ambiente do mapa é global e pintaria o palco.

const ArtLibrary := preload("res://common/art_library.gd")
const MapLight := preload("res://scenes/common/map_light.gd")

const NIGHT_LIFT := 0.3
## Faixa em volta do palco para a câmera não achar o vazio.
const BORDER := 8
const StudentArt := preload("res://common/student_art.gd")
## A cor do objeto sem espécie conhecida.
const UNTINTED := preload("res://resources/ui/ui_tokens.gd").PAPER_SHADE

var actors: Node2D
var _data: CutsceneData


## `tint`: a cor dos objetos marcados com "tint" (o ninho do ovo que sumiu).
func setup(data: CutsceneData, tint: Variant = null) -> void:
	_data = data
	modulate = stage_light(data.period) * data.light_tint
	var box := Rect2i(0, 0, data.ground_size, data.ground_size)
	if data.sky:
		_build_sky(box)
	var tile_of := func(col: int, row: int) -> String:
		for patch: Dictionary in _data.patches:
			var from: Vector2i = patch["from"]
			var to: Vector2i = patch["to"]
			if col >= from.x and col <= to.x and row >= from.y and row <= to.y:
				return patch["tile"]
		return _data.ground
	IsoMap.build_ground(self, data.ground_size, tile_of).material = null
	actors = Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	add_child(actors)
	for entry: Dictionary in data.props:
		var texture := ArtLibrary.prop(StringName(entry["prop"]))
		if texture == null:
			continue
		if entry.get("tint", false):
			texture = _painted(texture, tint if tint is Color else UNTINTED)
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
		sprite.scale = Vector2.ONE * ArtLibrary.SCALE
		var cell: Vector2i = entry["cell"]
		sprite.position = IsoGrid.to_world(cell.x, cell.y)
		actors.add_child(sprite)


## Troca o magenta do desenho pela cor, como nas ilustrações.
static func _painted(texture: Texture2D, color: Color) -> Texture2D:
	var image := texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	StudentArt.paint(image, color)
	return ImageTexture.create_from_image(image)


func _build_sky(box: Rect2i) -> void:
	var cliff_set := IsoMap.new_tile_set()
	IsoMap.add_source(cliff_set, 0, "escola_penhasco", Vector2i(32, 32), Vector2i(0, -8))
	var cliff := IsoMap.new_layer(self, "Cliff", -101, cliff_set)
	cliff.material = null
	for i in box.size.x:
		cliff.set_cell(Vector2i(i, box.size.x - 1), 0, Vector2i(0, 0))
		cliff.set_cell(Vector2i(box.size.x - 1, i), 0, Vector2i(1, 0))
	cliff.set_cell(box.size - Vector2i.ONE, 0, Vector2i(2, 0))
	var sky_set := IsoMap.new_tile_set()
	IsoMap.add_source(sky_set, 0, "escola_ceu")
	var sky := IsoMap.new_layer(self, "Sky", -103, sky_set)
	sky.material = null
	var cloud := ArtLibrary.prop(&"escola_nuvem")
	for row in range(-BORDER, box.size.y + BORDER):
		for col in range(-BORDER, box.size.x + BORDER):
			var cell := Vector2i(col, row)
			if box.has_point(cell):
				continue
			var pick := posmod(col * 7 + row * 13 + col * row, 11)
			sky.set_cell(cell, 0, Vector2i(1 if pick == 0 else (2 if pick == 1 else 0), 0))
			if cloud != null and posmod(col * 31 + row * 17 + col * row * 3, 23) == 0:
				var sprite := Sprite2D.new()
				sprite.texture = cloud
				sprite.scale = Vector2.ONE * ArtLibrary.SCALE
				sprite.position = IsoGrid.to_world(col, row)
				sprite.z_index = -102
				add_child(sprite)


## A luz do período, um pouco aberta: o palco não tem os lampiões do mapa, e de
## noite os rostos sumiam (Story 10.2).
static func stage_light(period: int) -> Color:
	var ambient: Color = MapLight.profile(period)["ambient"]
	return ambient.lerp(Color.WHITE, NIGHT_LIFT) if period == CalendarState.Period.NOITE else ambient