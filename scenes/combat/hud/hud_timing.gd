extends RefCounted
## Tempos da apresentação da HUD de combate (Story 9.5), num lugar só: a 9.9
## troca por "reduzir efeitos" e "velocidade do dado" sem caçar número pelo
## código. Nada daqui segura a resolução da luta.

## Barra de Vida/Vigor/Energia indo até o valor novo.
const BAR_SECONDS := 0.3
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
