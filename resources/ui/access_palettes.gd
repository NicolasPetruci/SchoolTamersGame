extends RefCounted
## As cores dos modos de daltonismo (Story 9.9), com os mesmos papéis de
## AccessState.DEFAULT_PALETTE. Ficam aqui, junto das outras cores da interface.
## Entra por preload.

## Protanopia e deuteranopia confundem verde e vermelho: o par vira azul e laranja.
const RED_GREEN := {
	&"health": Color("#3fb8c9"), &"health_low": Color("#cf7a3a"), &"vigor": Color("#ffe14a"), &"energy": Color("#8a7cf0"),
	&"cell_mine": Color("#4fa8ff"), &"cell_other": Color("#e69f00"), &"cell_ally": Color("#fffbe0"),
	&"unit_mine": Color("#4fa8ff"), &"unit_other": Color("#e69f00"), &"unit_ally": Color("#fffbe0"),
	&"ally_base": Color("#ffffff"),
	&"frame_mine": Color("#4fa8ff"), &"frame_other": Color("#e69f00"), &"frame_ally": Color("#fffbe0"),
	&"move": Color(0.24, 0.55, 1.0, 0.55), &"range": Color(0.9, 0.62, 0.0, 0.45), &"target": Color(0.95, 0.55, 0.0, 0.75),
	&"crit": Color("#ffe066"), &"fumble": Color("#8f78ff"),
}
## Tritanopia confunde azul e amarelo: valem vermelho, ciano e rosa.
const BLUE_YELLOW := {
	&"health": Color("#8af0d0"), &"health_low": Color("#ff5c7a"), &"vigor": Color("#ffc4cc"), &"energy": Color("#5a8ac0"),
	&"cell_mine": Color("#5ae0e0"), &"cell_other": Color("#ff5a5a"), &"cell_ally": Color("#f2c6e8"),
	&"unit_mine": Color("#5ae0e0"), &"unit_other": Color("#ff5a5a"), &"unit_ally": Color("#f2c6e8"),
	&"ally_base": Color("#ffffff"),
	&"frame_mine": Color("#5ae0e0"), &"frame_other": Color("#ff5a5a"), &"frame_ally": Color("#f2c6e8"),
	&"move": Color(0.19, 0.82, 0.85, 0.55), &"range": Color(1.0, 0.35, 0.44, 0.45), &"target": Color(1.0, 0.2, 0.3, 0.75),
	&"crit": Color("#ff9ec4"), &"fumble": Color("#3f98a8"),
}