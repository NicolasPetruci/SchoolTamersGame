extends RefCounted
## As âncoras da HUD de combate (UX-DR3) a partir do tamanho da tela: cada peça
## tem a sua zona, e as zonas não se sobrepõem. A câmera usa as mesmas zonas para
## não deixar a criatura da vez embaixo de um painel.

const T := preload("res://resources/ui/ui_tokens.gd")

## Largura dos painéis e da coluna do log.
const SIDE_WIDTH := 180.0
## Folga entre as colunas e o miolo.
const GAP := 6.0
const INITIATIVE_HEIGHT := 28.0
## Distâncias do topo, no miolo: a linha do turno e o popup do dado.
const TURN_TOP := T.SAFE_MARGIN + INITIATIVE_HEIGHT + 2.0
const POPUP_TOP := TURN_TOP + 36.0
## Alturas máximas do que cresce.
const ACTION_MAX_HEIGHT := 112.0
const STUDENT_MENU_LIST_HEIGHT := 80.0
## Altura da criatura da vez com a janela de reação aberta.
const REACTION_FOCUS_Y := 134.0
const LOG_COLLAPSED_HEIGHT := 64.0
## Com o texto maior o log fechado encolhe: a coluna da esquerda é a mesma.
const LOG_COLLAPSED_SMALL := 36.0
const State := preload("res://common/access_state.gd")
## Quanto abaixo do meio a câmera põe a criatura da vez: abaixo do popup do dado
## e acima do menu de ações.
const FOCUS_SHIFT := Vector2(0, 20)


static func log_collapsed_height() -> float:
	return LOG_COLLAPSED_HEIGHT if State.text_size == State.TextSize.NORMAL else LOG_COLLAPSED_SMALL


## O miolo livre entre as duas colunas.
static func center_left() -> float:
	return T.SAFE_MARGIN + SIDE_WIDTH + GAP


static func center_width(screen: Vector2) -> float:
	return screen.x - 2.0 * center_left()


## Zonas que os painéis podem ocupar (tamanhos máximos), para a câmera.
static func obstacles(screen: Vector2, with_student: bool) -> Array[Rect2]:
	var m := float(T.SAFE_MARGIN)
	var right := screen.x - m - SIDE_WIDTH
	## A linha do turno cresce com o texto.
	var turn := 36.0 if State.text_size == State.TextSize.NORMAL else 52.0
	var out: Array[Rect2] = [
		Rect2(m, m, SIDE_WIDTH, 96),
		Rect2(m, screen.y - m - 170, SIDE_WIDTH, 170),
		Rect2(right, m, SIDE_WIDTH, 180),
		Rect2(center_left(), m, center_width(screen), TURN_TOP - m + turn),
		Rect2(center_left(), screen.y - m - ACTION_MAX_HEIGHT, center_width(screen), ACTION_MAX_HEIGHT),
	]
	if with_student:
		out.append(Rect2(right, screen.y - m - 112, SIDE_WIDTH, 112))
	return out
