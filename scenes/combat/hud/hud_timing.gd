extends RefCounted
## Tempos da apresentação da HUD de combate (Story 9.5), num lugar só: a 9.9
## troca por "reduzir efeitos" e "velocidade do dado" sem caçar número pelo
## código. Nada daqui muda a regra: o "ritmo da luta" (Story 9.12) só decide
## quanto a apresentação espera antes de o inimigo agir de novo.

const State := preload("res://common/access_state.gd")

## Os vetores abaixo seguem State.Rhythm: Lento, Médio, Rápido.
## Quanto a rolagem fica parada e legível depois de o dado assentar.
const READ_SECONDS: Array[float] = [2.5, 1.5, 0.8]
## Pausa de uma ação sem rolagem (andar, defender, esperar).
const STEP_PAUSE_SECONDS: Array[float] = [0.9, 0.6, 0.4]
## Deslize por célula andada e o teto de um caminho longo.
const CELL_SECONDS: Array[float] = [0.28, 0.2, 0.12]
const WALK_MAX_SECONDS: Array[float] = [1.4, 1.0, 0.6]
## Quanto o número fica sobre a criatura, a subida dele e o sumiço.
const MARK_SECONDS: Array[float] = [2.8, 1.9, 1.2]
const MARK_RISE_SECONDS := 0.35
const MARK_RISE_PIXELS := 8.0
const MARK_FADE_SECONDS := 0.25
## Barras, faixas e legendas: quanto os tempos de sempre esticam.
const BAR_FACTORS: Array[float] = [1.7, 1.35, 1.0]
const BANNER_FACTORS: Array[float] = [1.7, 1.35, 1.0]
const CAPTION_FACTORS: Array[float] = [1.6, 1.3, 1.0]
## A iniciativa são várias rolagens de uma vez, sem nada a decidir: cada uma é
## lida na metade do tempo, para a luta não demorar a começar.
const INITIATIVE_READ_FACTOR := 0.5
## Fila atrasada (PvP, ou muitas rolagens de uma vez): cada leitura encurta.
const CATCH_UP_FACTOR := 0.5

## Barra de Vida/Vigor/Energia indo até o valor novo, no ritmo Rápido.
const BAR_SECONDS := 0.3


static func read_seconds() -> float:
	return READ_SECONDS[State.rhythm]


static func step_pause() -> float:
	return STEP_PAUSE_SECONDS[State.rhythm]


static func walk_seconds(cells: int) -> float:
	return minf(CELL_SECONDS[State.rhythm] * cells, WALK_MAX_SECONDS[State.rhythm])


static func mark_seconds() -> float:
	return MARK_SECONDS[State.rhythm]


static func bar_seconds() -> float:
	return BAR_SECONDS * BAR_FACTORS[State.rhythm]


static func banner_seconds(base: float) -> float:
	return base * BANNER_FACTORS[State.rhythm]


static func caption_seconds(base: float) -> float:
	return base * CAPTION_FACTORS[State.rhythm]

## Ciclo do "piscar devagar" da Vida baixa e o brilho mínimo dele.
const LOW_PULSE_SECONDS := 1.6
const LOW_PULSE_MIN := 0.55

## O d20 girando antes de assentar, e a troca de quadro durante o giro.
const DIE_SPIN_SECONDS := 0.8
const DIE_FRAME_SECONDS := 0.07
## 20 natural: a parada antes do flash e do tremor.
const CRIT_STOP_SECONDS := 0.08
## Flash único e curto; outro só depois deste intervalo (nada de piscar repetido:
## segurança para quem é fotossensível).
const FLASH_SECONDS := 0.3
const FLASH_ALPHA := 0.3
const FLASH_MIN_INTERVAL_MSEC := 1500
const SHAKE_SECONDS := 0.2
const SHAKE_PIXELS := 2.0
## Inclinação do d20 no 1 natural (radianos).
const FUMBLE_TILT := 0.26
