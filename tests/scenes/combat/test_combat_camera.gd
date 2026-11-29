extends GdUnitTestSuite
## Câmera do combate (Story 1.5): o zoom fica entre 0,6× e 3×. A câmera é da
## cena (view), por isso o teste mora em tests/scenes/.

const CombatScript := preload("res://scenes/combat/combat.gd")


func test_zoom_is_clamped() -> void:
	assert_float(CombatScript.clamp_zoom(0.1)).is_equal(0.6)
	assert_float(CombatScript.clamp_zoom(5.0)).is_equal(3.0)
	assert_float(CombatScript.clamp_zoom(1.5)).is_equal(1.5)
