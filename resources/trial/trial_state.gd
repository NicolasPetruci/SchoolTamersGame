class_name TrialState
extends Resource
## O que as Provações deixam no save (Story 7.2): os pontos e quais já foram
## vencidas com maestria, mais o dia da última tentativa de cada uma (7.3). Só
## dado; as regras são do TrialService (maestria e tentativas) e do TrialPoints
## (gastos).

@export var points: int = 0
## Ids das Provações (TrialData) vencidas com maestria: não são mais oferecidas.
@export var mastered: Array[StringName] = []
## Id da Provação -> dia do calendário em que a última luta começou. Sem a
## chave, nunca foi tentada.
@export var last_attempt_days: Dictionary = {}
