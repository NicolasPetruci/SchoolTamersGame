extends GdUnitTestSuite
## Revelar uma área com o item de mapa (Story 5.1).

var _revealed: Array[StringName] = []


func before_test() -> void:
	_revealed = []
	GameEvents.area_revealed.connect(_on_area_revealed)


func after_test() -> void:
	GameEvents.area_revealed.disconnect(_on_area_revealed)


func _on_area_revealed(area: StringName) -> void:
	_revealed.append(area)


func _map_item() -> ItemData:
	return ContentDB.item(&"mapa_vila_allegria")


func _owner_of_the_map() -> PlayerData:
	var data := PlayerData.new()
	data.inventory.add_item(_map_item())
	return data


func test_the_allegria_map_reveals_the_coast() -> void:
	assert_str(String(AreaMap.area_of(_map_item()))).is_equal("litoral")
	assert_str(String(AreaMap.area_of(ContentDB.item(&"tocha")))).is_equal("")


func test_using_the_map_reveals_emits_and_keeps_the_item() -> void:
	var data := _owner_of_the_map()
	assert_bool(AreaMap.use(data, _map_item())).is_true()
	assert_bool(AreaMap.is_revealed(data, &"litoral")).is_true()
	assert_array(_revealed).is_equal([&"litoral"])
	assert_int(data.inventory.count_of(_map_item())).is_equal(1)


func test_using_it_twice_changes_nothing() -> void:
	var data := _owner_of_the_map()
	AreaMap.use(data, _map_item())
	assert_bool(AreaMap.use(data, _map_item())).is_false()
	assert_array(data.revealed_areas).is_equal([&"litoral"])
	assert_int(_revealed.size()).is_equal(1)


func test_without_the_item_or_with_another_item_nothing_happens() -> void:
	assert_bool(AreaMap.use(PlayerData.new(), _map_item())).is_false()
	assert_bool(AreaMap.use(_owner_of_the_map(), ContentDB.item(&"tocha"))).is_false()
	assert_bool(AreaMap.use(null, _map_item())).is_false()
	assert_int(_revealed.size()).is_equal(0)
