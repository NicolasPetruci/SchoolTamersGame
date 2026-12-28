extends GdUnitTestSuite
## Câmera do combate (Story 1.5 e 9.3): o zoom anda em níveis que dão um número
## inteiro de pixels da base por pixel da arte. A câmera é da cena (view), por
## isso o teste mora em tests/scenes/.

const CombatScript := preload("res://scenes/combat/combat.gd")


func test_zoom_is_clamped_to_the_levels() -> void:
	assert_float(CombatScript.clamp_zoom(0.1)).is_equal(0.5)
	assert_float(CombatScript.clamp_zoom(5.0)).is_equal(2.0)
	assert_float(CombatScript.clamp_zoom(1.4)).is_equal(1.5)
	assert_float(CombatScript.clamp_zoom(0.9)).is_equal(1.0)


func test_every_level_gives_whole_pixels_per_art_pixel() -> void:
	for level: float in CombatScript.ZOOM_LEVELS:
		var pixels: float = level * 2.0
		assert_float(pixels).is_equal(roundf(pixels))
