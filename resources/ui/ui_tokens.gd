extends RefCounted
## Tokens do DESIGN.md (Story 9.1): o único lugar com cor hexadecimal, tamanho de
## letra, espaço e margem da UI. As telas não repetem número nem cor, e o tema
## (resources/ui/theme.tres e paper_theme.tres) é gerado a partir daqui por
## tools/build_theme.gd. Mudou um valor: rode a ferramenta de novo, senão o teste
## do tema acusa. Sem class_name de propósito: entra por preload.

# --- Cores (tabela Colors do DESIGN.md) ---
const NIGHT_900 := Color("#141a2e")
const NIGHT_700 := Color("#222b47")
const NIGHT_500 := Color("#3a4466")
const PAPER := Color("#efe4c8")
const PAPER_SHADE := Color("#d9caa3")
const INK := Color("#2b2118")
const INK_SOFT := Color("#5a4a3a")
const TEXT_LIGHT := Color("#f2ecdd")
const MUTED := Color("#9aa3bf")
const STAR_GOLD := Color("#f2c14e")
const STAR_GOLD_DEEP := Color("#c8952a")
## Só do vilão. Erro e aviso usam HEALTH_LOW ou VIGOR.
const SERPENT_RED := Color("#c8343e")
const HEALTH := Color("#5fbf5a")
const HEALTH_LOW := Color("#e0574f")
const VIGOR := Color("#e8a33d")
const ENERGY := Color("#5b8def")
const REACTION := Color("#7fe3ff")
const CRIT_SUCCESS := Color("#ffe066")
const CRIT_FAIL := Color("#8b5cf6")

# --- Derivadas, fora da tabela: papel sob o mouse e o dia com aula ---
const PAPER_HOVER := Color("#e6dab8")
const PAPER_LESSON := Color("#f7d98a")

# --- Couro da mochila (Story 9.6, DESIGN.md: a bolsa é uma mochila de couro): os
## tons de madeira da arte, o pesponto e a fivela em star-gold ---
const LEATHER := Color("#7a4f32")
const LEATHER_DEEP := Color("#4a3326")
const LEATHER_LIGHT := Color("#8f6040")
const STITCH := Color("#d9b77a")

# --- Tipografia (px na resolução base) ---
## Departure Mono (corpo, rótulo, numérico, dado) só fica nítida em múltiplos de
## 11 e a Pixelify Sans (título) também: daí três desvios do DESIGN.md, rótulo 11
## no lugar de 9 (a diferença fica na cor apagada), título 22 no lugar de 16 e
## dado 22 no lugar de 24.
const FONT_BODY := 11
const FONT_LABEL := 11
const FONT_TITLE := 22
const FONT_NUMERIC := 11
const FONT_DICE := 22

# --- Grade de 4 px, cantos e margem ---
const SPACE_1 := 2
const SPACE_2 := 4
const SPACE_3 := 8
const SPACE_4 := 12
const SPACE_5 := 16
const SAFE_MARGIN := 16
const RADIUS := 2
const FOCUS_WIDTH := 2
const BUTTON_MIN_HEIGHT := 20

# --- Resolução ---
## Resolução base do jogo; a janela escala por inteiros a partir dela.
const BASE_SIZE := Vector2i(640, 360)
## O mundo (mapas e arena) mantém a área visível de antes da 9.1, quando a base
## era 1152x648: é a escala aplicada às câmeras. Sai daqui quando os tiles 32x16
## chegarem (9.3).
const WORLD_SCALE := 640.0 / 1152.0


## Escurecimento atrás de uma tela por cima de outra.
static func scrim(alpha: float) -> Color:
	return Color(0, 0, 0, alpha)
