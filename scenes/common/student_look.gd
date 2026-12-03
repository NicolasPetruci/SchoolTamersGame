extends RefCounted
## Aparência provisória do aluno (presets da Story 2.1) até a arte do Epic 9.
## Usada pela criação do aluno e pelo retrato do painel no combate (Story 2.3).
## Entra por preload (sem class_name), como as outras classes de cena.

## Uma cor por preset de StudentData.APPEARANCE_COUNT.
const APPEARANCE_COLORS: Array[Color] = [Color("#e8b04a"), Color("#6fb3d2"), Color("#b07cc6"), Color("#7cc68a")]


## Cor do preset; índice fora da faixa cai no primeiro (save estranho não quebra).
static func appearance_color(index: int) -> Color:
	if index < 0 or index >= APPEARANCE_COLORS.size():
		return APPEARANCE_COLORS[0]
	return APPEARANCE_COLORS[index]
