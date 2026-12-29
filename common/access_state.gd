extends RefCounted
## O estado das opções de acessibilidade (Story 9.9, UX-DR20) e as cores que
## carregam sentido. Só dado estático: quem lê e grava o settings.cfg é o
## autoload Access. Fica fora dele porque peças do combate compilam antes de os
## autoloads existirem (as fumaças) e entram por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const Palettes := preload("res://resources/ui/access_palettes.gd")

enum Colorblind { OFF, PROTANOPIA, DEUTERANOPIA, TRITANOPIA }
enum TextSize { NORMAL, MEDIUM, LARGE }
enum DiceSpeed { NORMAL, FAST, INSTANT }
## Ritmo da luta (Story 9.12): os tempos de cada um ficam no hud_timing.gd.
enum Rhythm { SLOW, MEDIUM, FAST }
## "Tempo para reagir" no solo (Story 9.13): os segundos ficam no BalanceConfig.
enum ReactionTime { NORMAL, LONG, UNLIMITED }

## Quanto cada velocidade encurta a apresentação do dado. Só o que se vê: a
## rolagem, a ordem e o RNG são os mesmos.
const DICE_FACTORS: Array[float] = [1.0, 0.65, 0.4]

static var colorblind := Colorblind.OFF
static var text_size := TextSize.NORMAL
static var reduce_effects := false
static var dice_speed := DiceSpeed.NORMAL
static var rhythm := Rhythm.MEDIUM
static var reaction_time := ReactionTime.NORMAL
static var captions := false
static var hold_toggle := false
static var auto_dialogue := false
## A letra alta na largura de sempre, para grades que não têm como alargar (o
## Access a monta e ajusta).
static var narrow_font: Font
## Tema só de fontes com a `narrow_font`, para as colunas laterais do combate.
static var narrow_theme: Theme
## A letra sem crescer, para a última saída do popup do dado.
static var plain_font: Font

## Sem daltonismo valem as cores de sempre. Os modos trocam só o que carrega
## sentido, com cores que continuam separadas na simulação de cada tipo
## (tests/ui/test_palettes.gd confere o contraste por cálculo).
const DEFAULT_PALETTE := {
	&"health": T.HEALTH, &"health_low": T.HEALTH_LOW, &"vigor": T.VIGOR, &"energy": T.ENERGY,
	## Times na grade (losango), no anel da unidade e na barra de iniciativa.
	&"cell_mine": Color(0.45, 0.7, 1.0), &"cell_other": Color(1.0, 0.45, 0.45), &"cell_ally": Color(1.0, 0.85, 0.35),
	&"unit_mine": Color(0.15, 0.4, 0.95), &"unit_other": Color(0.85, 0.15, 0.15), &"unit_ally": Color(0.95, 0.68, 0.0),
	&"ally_base": Color(1.0, 0.97, 0.82),
	&"frame_mine": T.ENERGY, &"frame_other": T.HEALTH_LOW, &"frame_ally": T.VIGOR,
	## Andar, alcance do golpe e alvo.
	&"move": Color(0.25, 0.55, 1.0, 0.55), &"range": Color(1.0, 0.3, 0.25, 0.45), &"target": Color(0.9, 0.05, 0.05, 0.72),
	&"crit": T.CRIT_SUCCESS, &"fumble": T.CRIT_FAIL,
}
static func palette(mode: int) -> Dictionary:
	match mode:
		Colorblind.PROTANOPIA, Colorblind.DEUTERANOPIA:
			return Palettes.RED_GREEN
		Colorblind.TRITANOPIA:
			return Palettes.BLUE_YELLOW
	return DEFAULT_PALETTE


static func color(role: StringName) -> Color:
	return palette(colorblind)[role]


static func dice_factor() -> float:
	return DICE_FACTORS[dice_speed]


## Quanto a fonte de texto cresce nos níveis médio e grande, para a janela de
## escala `scale`: o maior fator até 1,5 que põe cada pixel da fonte num número
## inteiro de pixels da tela. Na janela 1× não há inteiro no meio: vale 1,5.
static func text_factor(scale: int) -> float:
	return 1.5 if scale <= 1 else floorf(scale * 1.5) / scale
