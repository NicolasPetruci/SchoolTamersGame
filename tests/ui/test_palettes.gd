extends GdUnitTestSuite
## Story 9.9: nas paletas de daltonismo, o que tem sentidos diferentes continua
## diferente para quem tem cada tipo, e tudo se lê no fundo escuro. A simulação é
## a de Machado, Oliveira e Fernandes (2009), severidade 1; a distância é a
## ΔE76 (CIELAB) e o contraste é o da WCAG.

const AccessState := preload("res://common/access_state.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const MIN_DISTANCE := 30.0
const MIN_CONTRAST := 4.5
## Cores que se comparam entre si.
const GROUPS := [[&"health", &"health_low", &"vigor", &"energy"], [&"cell_mine", &"cell_other", &"cell_ally"],
		[&"unit_mine", &"unit_other", &"unit_ally"], [&"frame_mine", &"frame_other", &"frame_ally"],
		[&"move", &"range"], [&"crit", &"fumble"]]
const SIMULATIONS := {
	AccessState.Colorblind.PROTANOPIA: [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998],
	AccessState.Colorblind.DEUTERANOPIA: [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881],
	AccessState.Colorblind.TRITANOPIA: [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.303900],
}


func _simulate(color: Color, m: Array) -> Vector3:
	var c := color.srgb_to_linear()
	return Vector3(
			clampf(m[0] * c.r + m[1] * c.g + m[2] * c.b, 0.0, 1.0),
			clampf(m[3] * c.r + m[4] * c.g + m[5] * c.b, 0.0, 1.0),
			clampf(m[6] * c.r + m[7] * c.g + m[8] * c.b, 0.0, 1.0))


func _lab(linear: Vector3) -> Vector3:
	var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	var x: float = f.call((0.4124 * linear.x + 0.3576 * linear.y + 0.1805 * linear.z) / 0.95047)
	var y: float = f.call(0.2126 * linear.x + 0.7152 * linear.y + 0.0722 * linear.z)
	var z: float = f.call((0.0193 * linear.x + 0.1192 * linear.y + 0.9505 * linear.z) / 1.08883)
	return Vector3(116.0 * y - 16.0, 500.0 * (x - y), 200.0 * (y - z))


func _luminance(linear: Vector3) -> float:
	return 0.2126 * linear.x + 0.7152 * linear.y + 0.0722 * linear.z


func test_meanings_stay_apart_and_readable_in_each_kind_of_colorblindness() -> void:
	var problems: Array[String] = []
	for mode: int in SIMULATIONS:
		var palette: Dictionary = AccessState.palette(mode)
		var matrix: Array = SIMULATIONS[mode]
		var background := _luminance(_simulate(T.NIGHT_900, matrix))
		for group: Array in GROUPS:
			for i in group.size():
				var color := _simulate(palette[group[i]], matrix)
				var contrast := (_luminance(color) + 0.05) / (background + 0.05)
				## As áreas da grade são translúcidas e têm forma própria.
				if not group[i] in [&"move", &"range"] and contrast < MIN_CONTRAST:
					problems.append("modo %d: %s contraste %.1f" % [mode, group[i], contrast])
				for j in range(i + 1, group.size()):
					var distance := _lab(color).distance_to(_lab(_simulate(palette[group[j]], matrix)))
					if distance < MIN_DISTANCE:
						problems.append("modo %d: %s e %s a %.0f" % [mode, group[i], group[j], distance])
	assert_array(problems).is_empty()


func test_every_palette_has_every_role() -> void:
	for mode in AccessState.Colorblind.values():
		assert_array(AccessState.palette(mode).keys()).contains_exactly_in_any_order(AccessState.DEFAULT_PALETTE.keys())
