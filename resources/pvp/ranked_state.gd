class_name RankedState
extends Resource
## O ranking do PvP no save (Story 8.2): liga, pontos e vitórias seguidas. Só
## dado; quem o altera é a RankedRules.apply_result (Story 8.6). O save sem a
## chave abre em Ferro, 0 e 0.

## Id da liga (ver RankedRules.LEAGUES): texto estável no save.
@export var league: StringName = &"ferro"
@export var points: int = 0
## Vitórias seguidas.
@export var streak: int = 0
## A pontuação ainda não chegou ao leaderboard do Steam (Story 8.6): a cópia do
## save vale e o envio é refeito na próxima abertura do PvP.
@export var upload_pending: bool = false
