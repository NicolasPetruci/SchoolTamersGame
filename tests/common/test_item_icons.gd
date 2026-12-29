extends GdUnitTestSuite
## Story 9.6: cada item (e adorno, ovo, incubadora, moedas) tem desenho próprio,
## no tamanho certo, sem dois iguais; item sem PNG mostra a reserva, sem erro.

const ItemIcon := preload("res://common/item_icon.gd")
const ArtLibrary := preload("res://common/art_library.gd")
## Os ovos que o jogo mostra: os iniciais, os da loja e o da missão.
const EGGS: Array[StringName] = [&"dragao_do_fim_filhote", &"lobo_negro_do_mar", &"serpente_basilisco",
		&"tartaruga_de_cristal", &"litoral_qualquer_1", &"litoral_qualquer_2", &"litoral_qualquer_3"]


func _items() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for folder: String in ["res://data/items/", "res://data/adornments/"]:
		for file_name in ResourceLoader.list_directory(folder):
			if file_name.ends_with(".tres"):
				result.append(load(folder + file_name) as ItemData)
	return result


## Os pontos opacos: a FORMA do desenho, sem as cores.
func _shape(texture: Texture2D) -> Array[int]:
	var image := texture.get_image()
	var result: Array[int] = []
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				result.append(y * image.get_width() + x)
	return result


func test_every_item_has_its_own_drawing_in_the_right_size() -> void:
	assert_int(_items().size()).is_greater(40)
	var problems: Array[String] = []
	var seen := {}
	for item in _items():
		var art := ArtLibrary.item_art(item.id)
		if art == null:
			problems.append("%s: sem assets/art/items/%s.png" % [item.id, item.id])
			continue
		if art.get_size() != Vector2(ItemIcon.SIZE, ItemIcon.SIZE):
			problems.append("%s: tamanho %s" % [item.id, art.get_size()])
		var key := art.get_image().get_data().hex_encode()
		if seen.has(key):
			problems.append("%s: mesmo desenho de %s" % [item.id, seen[key]])
		seen[key] = item.id
		assert_object(ItemIcon.of(item)).is_same(art)
		assert_object(ItemIcon.of_id(item.id)).is_same(art)
	assert_array(problems).is_empty()


func test_eggs_incubator_coins_and_reserve_are_drawn_and_differ() -> void:
	var textures: Array[Texture2D] = [ItemIcon.coins(), ItemIcon.incubator(), ItemIcon.of(null), ItemIcon.egg(&"sem_casca")]
	for species in EGGS:
		textures.append(ItemIcon.egg(species))
	var seen := {}
	for texture in textures:
		assert_object(texture).is_not_null()
		assert_vector(texture.get_size()).is_equal(Vector2(ItemIcon.SIZE, ItemIcon.SIZE))
		seen[texture.get_image().get_data().hex_encode()] = true
	assert_int(seen.size()).is_equal(textures.size())


func test_the_three_potions_differ_in_shape_not_only_in_color() -> void:
	var shapes := []
	for id: StringName in [&"pocao_pequena", &"pocao_de_vigor", &"pocao_de_energia"]:
		shapes.append(_shape(ItemIcon.of_id(id)))
	assert_bool(shapes[0] != shapes[1] and shapes[0] != shapes[2] and shapes[1] != shapes[2]).is_true()


func test_a_new_item_without_drawing_shows_the_reserve() -> void:
	var item := ItemData.new()
	item.id = &"item_que_ainda_nao_tem_arte"
	var reserve := ArtLibrary.item_art(ItemIcon.RESERVE)
	assert_object(ItemIcon.of(item)).is_same(reserve)
	assert_object(ItemIcon.of_id(&"id_de_outra_versao")).is_same(reserve)
	item.icon = PlaceholderTexture2D.new()
	assert_object(ItemIcon.of(item)).is_same(item.icon)